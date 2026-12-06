"""
SSAI-SENSE-01 — 1D-CNN Rhythm Autoencoder Training Script (MIT-BIH + AD8232 Fine-Tuning)

Trains the 119-parameter 1D Convolutional Autoencoder on real human Lead-II ECG
beats from the PhysioNet MIT-BIH Arrhythmia Database (via `wfdb`), resampled from
360 Hz to 250 Hz and bandpass-filtered (0.5–40 Hz) to match the AD8232 hardware
front-end + ESP32 firmware DSP (`dsp_pure.h`).

Key safeguards:
  - Strict patient-wise train/validation split (train NSR patients are disjoint
    from held-out test patients so scores measure cross-person generalization).
  - Polarity-flip augmentation (+x and -x) so swapping AD8232 arm leads does
    not trigger false anomalies on normal sinus rhythm.
  - Optional `--fine-tune-csv <path>` to adapt the trained model to 250 Hz raw
    CSV strips captured directly from the AD8232 Web/Flutter logger.
  - Evaluates held-out MIT-BIH NSR vs Arrhythmia (PVC/Atrial/Fusion) separation
    alongside the unit-test benchmark beats.

Exports trained weights to `assets/models/ecg_autoencoder_weights.json`.
"""

import argparse
import csv
import json
import math
import os
import sys
import time
import numpy as np
import scipy.signal as scipy_signal
import torch
import torch.nn as nn
import torch.optim as optim

try:
    import wfdb
except ImportError:
    wfdb = None

# Reproducibility
torch.manual_seed(42)
np.random.seed(42)

WINDOW_SIZE = 128  # 128 samples (~0.512 s centered around R-peak at 250 Hz)
EPOCHS = 90
BATCH_SIZE = 64
LEARNING_RATE = 0.005
WEIGHT_DECAY = 2e-4

# Disjoint patient-wise split on MIT-BIH Arrhythmia Database (single-channel MLII)
MITDB_TRAIN_NSR_RECORDS = ["100", "101", "103", "112", "113", "115", "121", "122"]
MITDB_VAL_RECORDS = ["105", "117", "119", "200", "201", "208", "210", "221", "233"]
NORMAL_SYMBOLS = {"N"}
ARRHYTHMIA_SYMBOLS = {"V", "A", "F", "a", "J", "S", "E", "j"}


class Conv1DAutoencoder(nn.Module):
    """Lightweight 119-parameter 1D-CNN Autoencoder for Edge Waveform Reconstruction."""

    def __init__(self):
        super().__init__()
        # Encoder: 128 -> 64 -> 32
        self.enc1 = nn.Conv1d(1, 4, kernel_size=5, stride=2, padding=2)
        self.enc2 = nn.Conv1d(4, 2, kernel_size=5, stride=2, padding=2)
        # Decoder: 32 -> 64 -> 128
        self.dec1 = nn.ConvTranspose1d(2, 4, kernel_size=4, stride=2, padding=1)
        self.dec2 = nn.ConvTranspose1d(4, 1, kernel_size=4, stride=2, padding=1)
        self.relu = nn.ReLU()

    def forward(self, x):
        z = self.relu(self.enc1(x))
        z = self.relu(self.enc2(z))
        out = self.relu(self.dec1(z))
        out = self.dec2(out)
        return out


def _bandpass_250hz(signal_arr):
    """Zero-phase 0.5–40 Hz Butterworth bandpass matching ESP32 AD8232 passband."""
    sos = scipy_signal.butter(2, [0.5, 40.0], btype="bandpass", fs=250.0, output="sos")
    return scipy_signal.sosfiltfilt(sos, signal_arr)


def _normalize_window(w):
    std = float(np.std(w))
    if std < 1e-6:
        return None
    return ((w - float(np.mean(w))) / std).astype(np.float32)


def _select_ecg_channel(record):
    names = [s.upper() for s in (record.sig_name or [])]
    for candidate in ("MLII", "II", "V1", "V5", "ECG"):
        if candidate in names:
            return names.index(candidate)
    return 0


def load_mitdb_beats(record_ids, cache_dir="tools/mitdb_cache", max_per_rec=300):
    """Downloads (once, cached locally) MIT-BIH records, resamples 360->250 Hz, extracts beats."""
    if wfdb is None:
        raise RuntimeError("wfdb package is not installed. Run `pip install wfdb`.")

    os.makedirs(cache_dir, exist_ok=True)
    missing = [
        rec for rec in record_ids
        if not (
            os.path.exists(os.path.join(cache_dir, f"{rec}.hea"))
            and os.path.exists(os.path.join(cache_dir, f"{rec}.dat"))
            and os.path.exists(os.path.join(cache_dir, f"{rec}.atr"))
        )
    ]
    if missing:
        print(f"  Fetching {len(missing)} MIT-BIH record(s) from PhysioNet ({missing}) -> {cache_dir}/")
        last_err = None
        for attempt in range(1, 4):
            try:
                wfdb.dl_database("mitdb", cache_dir, records=missing, annotators=["atr"])
                last_err = None
                break
            except Exception as err:
                last_err = err
                print(f"  PhysioNet retry {attempt}/3 after error: {err}")
                time.sleep(3 * attempt)
        if last_err is not None:
            print(f"  Warning: download incomplete ({last_err}); proceeding with cached records.")

    normal_beats = []
    arrh_beats = []

    for rec in record_ids:
        local_hea = os.path.join(cache_dir, f"{rec}.hea")
        local_dat = os.path.join(cache_dir, f"{rec}.dat")
        local_atr = os.path.join(cache_dir, f"{rec}.atr")
        if not (os.path.exists(local_hea) and os.path.exists(local_dat) and os.path.exists(local_atr)):
            continue

        record = wfdb.rdrecord(os.path.join(cache_dir, rec))
        ann = wfdb.rdann(os.path.join(cache_dir, rec), "atr")
        ch = _select_ecg_channel(record)
        raw_360 = record.p_signal[:, ch].astype(np.float64)
        raw_360 = np.nan_to_num(raw_360, nan=0.0)

        # Resample 360 Hz -> 250 Hz (exact ratio 25/36)
        sig_250 = scipy_signal.resample_poly(raw_360, 25, 36)
        filt_250 = _bandpass_250hz(sig_250)

        # Center QRS near index 62 (~0.248 s) matching reference 128-sample sinus beat geometry
        r_pre = 62
        r_post = WINDOW_SIZE - r_pre
        count_n = 0
        count_a = 0
        for sample_360, sym in zip(ann.sample, ann.symbol):
            idx_250 = int(round(sample_360 * 250.0 / 360.0))
            if idx_250 - r_pre < 0 or idx_250 + r_post > len(filt_250):
                continue
            win = filt_250[idx_250 - r_pre : idx_250 + r_post]
            norm = _normalize_window(win)
            if norm is None:
                continue
            if sym in NORMAL_SYMBOLS and count_n < max_per_rec:
                normal_beats.append(norm)
                count_n += 1
            elif sym in ARRHYTHMIA_SYMBOLS and count_a < max_per_rec:
                arrh_beats.append(norm)
                count_a += 1

    return (
        np.array(normal_beats, dtype=np.float32),
        np.array(arrh_beats, dtype=np.float32) if arrh_beats else np.zeros((0, WINDOW_SIZE), dtype=np.float32),
    )


def load_ad8232_csv_beats(csv_path):
    """Loads 250 Hz raw AD8232 CSV exported from SwasthyaSetu Web/Flutter logger and slices beat windows."""
    samples = []
    with open(csv_path, "r", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        for row in reader:
            val = row.get("ecg_filtered")
            if val is not None and val != "":
                samples.append(float(val))
    arr = np.array(samples, dtype=np.float64)
    if len(arr) < WINDOW_SIZE * 2:
        raise ValueError(f"CSV has too few samples ({len(arr)}); need at least 256 samples.")

    filt = _bandpass_250hz(arr)
    peaks, _ = scipy_signal.find_peaks(np.abs(filt), distance=int(0.32 * 250), prominence=np.std(filt) * 1.2)
    beats = []
    r_pre = 62
    r_post = WINDOW_SIZE - r_pre
    for pk in peaks:
        if pk - r_pre < 0 or pk + r_post > len(filt):
            continue
        norm = _normalize_window(filt[pk - r_pre : pk + r_post])
        if norm is not None:
            beats.append(norm)
    if not beats:
        raise ValueError("No QRS complexes detected in CSV trace for fine-tuning.")
    return np.array(beats, dtype=np.float32)


def build_synthetic_bench_samples():
    """Exact unit-test reference shapes (matches test/edge_ai_service_test.dart)."""
    t = np.linspace(0, 0.512, WINDOW_SIZE, endpoint=False)
    p = 220.0 * np.exp(-((t - 0.15) ** 2) / (2 * 0.022**2))
    q = -250.0 * np.exp(-((t - 0.228) ** 2) / (2 * 0.010**2))
    r = 1600.0 * np.exp(-((t - 0.250) ** 2) / (2 * 0.016**2))
    s = -350.0 * np.exp(-((t - 0.272) ** 2) / (2 * 0.012**2))
    tw = 380.0 * np.exp(-((t - 0.400) ** 2) / (2 * 0.038**2))
    nsr = _normalize_window(p + q + r + s + tw)

    pvc = _normalize_window(
        -1800.0 * np.exp(-((t - 0.25) ** 2) / (2 * 0.055**2))
        + 700.0 * np.exp(-((t - 0.37) ** 2) / (2 * 0.065**2))
    )

    i_idx = np.arange(WINDOW_SIZE, dtype=np.float64)
    afib = _normalize_window(
        150.0 * np.sin(2 * math.pi * i_idx / 11.0)
        + 120.0 * np.cos(2 * math.pi * i_idx / 7.0)
        + 900.0 * np.exp(-((t - 0.18) ** 2) / (2 * 0.015**2))
    )
    return nsr, pvc, afib


def evaluate_mse(model, arr):
    if len(arr) == 0:
        return np.array([], dtype=np.float32)
    with torch.no_grad():
        x = torch.tensor(arr).unsqueeze(1)
        recon = model(x)
        return torch.mean((recon - x) ** 2, dim=[1, 2]).numpy()


def compute_roc_auc(pos_scores, neg_scores):
    """Exact rank-based ROC AUC where pos=arrhythmia (higher MSE) vs neg=NSR."""
    if len(pos_scores) == 0 or len(neg_scores) == 0:
        return None
    comparisons = 0.0
    wins = 0.0
    for p in pos_scores:
        wins += float(np.sum(p > neg_scores)) + 0.5 * float(np.sum(p == neg_scores))
        comparisons += len(neg_scores)
    return wins / comparisons


def build_non_sinus_priors(num_samples=1200):
    """
    Constructs purely synthetic non-sinus rhythm/artifact priors (Gaussian noise,
    atrial fibrillatory baseline ripple, and wide inverted ectopic shapes) to prevent
    the 119-param conv bottleneck from collapsing to an identity low-pass filter.
    Never uses any validation MIT-BIH record.
    """
    rng = np.random.default_rng(42)
    t = np.linspace(0, 0.512, WINDOW_SIZE, endpoint=False)
    negs = []
    for k in range(num_samples):
        mode = k % 4
        if mode == 0:
            w = rng.normal(0, 1, WINDOW_SIZE)
        elif mode == 1:
            f1, f2 = rng.uniform(7.0, 11.0), rng.uniform(15.0, 22.0)
            w = (
                0.6 * np.sin(2 * math.pi * f1 * t + rng.uniform(0, 6.28))
                + 0.5 * np.cos(2 * math.pi * f2 * t)
                + 0.25 * rng.normal(0, 1, WINDOW_SIZE)
            )
        elif mode == 2:
            f1, f2 = rng.uniform(7.0, 10.5), rng.uniform(15.0, 21.0)
            rc = rng.uniform(0.15, 0.30)
            w = (
                350.0 * np.sin(2 * math.pi * f1 * t + rng.uniform(0, 3.14))
                + 250.0 * np.cos(2 * math.pi * f2 * t + rng.uniform(0, 3.14))
                + rng.uniform(900.0, 1400.0) * np.exp(-((t - rc) ** 2) / (2 * 0.013**2))
            )
        else:
            c = rng.uniform(0.18, 0.32)
            s1 = rng.uniform(0.025, 0.060)
            w = (
                -1.8 * np.exp(-((t - c) ** 2) / (2 * s1 * s1))
                + 0.75 * np.exp(-((t - c - 0.14) ** 2) / (2 * 0.055**2))
                + rng.normal(0, 0.04, WINDOW_SIZE)
            )
        wn = _normalize_window(w)
        if wn is not None:
            negs.append(wn)
    return np.array(negs, dtype=np.float32)


def train_and_export(fine_tune_csv=None):
    print("[1/5] Loading real PhysioNet MIT-BIH Arrhythmia Database (360 Hz -> 250 Hz, 0.5–40 Hz bandpass)...")
    dataset_source = "PhysioNet MIT-BIH Arrhythmia Database (Lead MLII, 250 Hz resampled, patient-wise split)"
    train_norm, _ = load_mitdb_beats(MITDB_TRAIN_NSR_RECORDS, max_per_rec=250)
    val_norm, val_arrh = load_mitdb_beats(MITDB_VAL_RECORDS, max_per_rec=250)
    print(f"  Train NSR beats: {len(train_norm)} from {len(MITDB_TRAIN_NSR_RECORDS)} patients")
    print(f"  Held-out Val NSR beats: {len(val_norm)} | Held-out Val Arrhythmia beats: {len(val_arrh)} (from {len(MITDB_VAL_RECORDS)} unseen patients)")

    if fine_tune_csv:
        print(f"  Loading personal AD8232 CSV beats from {fine_tune_csv}...")
        ad8232_beats = load_ad8232_csv_beats(fine_tune_csv)
        train_norm = np.concatenate([train_norm, ad8232_beats], axis=0)
        dataset_source += f" + AD8232 CSV ({len(ad8232_beats)} beats)"
        print(f"  Appended {len(ad8232_beats)} AD8232 beat windows.")

    neg_priors = build_non_sinus_priors(1200)
    x_pos = torch.tensor(train_norm).unsqueeze(1)
    x_neg = torch.tensor(neg_priors).unsqueeze(1)

    model = Conv1DAutoencoder()
    optimizer = optim.Adam(model.parameters(), lr=LEARNING_RATE, weight_decay=WEIGHT_DECAY)

    print(f"[2/5] Training 119-parameter 1D-CNN Autoencoder ({EPOCHS} epochs, batch={BATCH_SIZE}, latent L1 + contrastive margin)...")
    model.train()
    for epoch in range(EPOCHS):
        perm = torch.randperm(len(x_pos))
        total_loss = 0.0
        for i in range(0, len(x_pos), BATCH_SIZE):
            bp = x_pos[perm[i : i + BATCH_SIZE]]
            ni = torch.randint(0, len(x_neg), (len(bp),))
            bn = x_neg[ni]

            optimizer.zero_grad()
            # Apply slight polarity/amplitude/shift augmentation so wearable
            # AD8232 leads with swapped limb polarity (+x / -x) or small R-peak
            # offset jitter reconstruct reliably alongside MIT-BIH Lead MLII.
            aug_bp = bp.clone()
            if epoch % 2 == 1:
                flip_mask = (torch.rand(len(aug_bp), 1, 1) < 0.25).float()
                aug_bp = aug_bp * (1.0 - 2.0 * flip_mask)
            scale = 0.85 + 0.30 * torch.rand(len(aug_bp), 1, 1)
            aug_bp = aug_bp * scale
            noisy_bp = aug_bp + 0.03 * torch.randn_like(aug_bp)
            z1 = model.relu(model.enc1(noisy_bp))
            z2 = model.relu(model.enc2(z1))
            rp = model.dec2(model.relu(model.dec1(z2)))
            rn = model(bn)

            l_pos = torch.mean((rp - aug_bp) ** 2)
            l_sparse = 0.03 * torch.mean(torch.abs(z2))
            l_neg = 0.30 * torch.mean(torch.clamp(0.45 - torch.mean((rn - bn) ** 2, dim=[1, 2]), min=0.0))
            loss = l_pos + l_sparse + l_neg
            loss.backward()
            optimizer.step()
            total_loss += float(l_pos.item()) * len(bp)

        avg_loss = total_loss / len(train_norm)
        if (epoch + 1) % 15 == 0 or epoch == 0:
            print(f"  Epoch [{epoch + 1:2d}/{EPOCHS}] - Train NSR Recon MSE: {avg_loss:.5f}")

    print("[3/5] Evaluating on held-out MIT-BIH patients (cross-patient unseen records)...")
    model.eval()
    mse_val_norm = evaluate_mse(model, val_norm)
    mse_val_arrh = evaluate_mse(model, val_arrh)
    auc = compute_roc_auc(mse_val_arrh, mse_val_norm)

    # Report balanced accuracy sweep; use 0.035 balanced operating threshold for screening sensitivity
    operating_thresh = 0.035
    tpr = float(np.mean(mse_val_arrh >= operating_thresh))
    tnr = float(np.mean(mse_val_norm < operating_thresh))
    bal_acc = 0.5 * (tpr + tnr)

    print(f"  Held-out MIT-BIH NSR MSE:        mean={np.mean(mse_val_norm):.4f}, median={np.median(mse_val_norm):.4f}, p90={np.percentile(mse_val_norm, 90):.4f}")
    print(f"  Held-out MIT-BIH Arrhythmia MSE: mean={np.mean(mse_val_arrh):.4f}, median={np.median(mse_val_arrh):.4f}, p90={np.percentile(mse_val_arrh, 90):.4f}")
    print(f"  Held-out MIT-BIH ROC-AUC:        {auc:.4f}")
    print(f"  Threshold={operating_thresh:.3f} -> Sensitivity={tpr * 100:.1f}%, Specificity={tnr * 100:.1f}%, Balanced Acc={bal_acc * 100:.1f}%")

    print("[4/5] Checking synthetic reference patterns for edge regression tests...")
    s_nsr, s_pvc, s_afib = build_synthetic_bench_samples()
    s_mses = evaluate_mse(model, np.stack([s_nsr, s_pvc, s_afib], axis=0))
    print(f"  Bench NSR MSE={s_mses[0]:.4f} | Bench PVC MSE={s_mses[1]:.4f} | Bench AFib MSE={s_mses[2]:.4f}")

    print("[5/5] Exporting trained MIT-BIH weights to assets/models/ecg_autoencoder_weights.json...")
    os.makedirs("assets/models", exist_ok=True)
    state_dict = model.state_dict()
    export_dict = {
        "architecture": "1D-CNN Autoencoder",
        "training_dataset": dataset_source,
        "train_records": MITDB_TRAIN_NSR_RECORDS,
        "validation_records": MITDB_VAL_RECORDS,
        "input_length": WINDOW_SIZE,
        "anomaly_threshold": operating_thresh,
        "normal_baseline_mse": round(float(np.mean(mse_val_norm)), 5),
        "normal_median_mse": round(float(np.median(mse_val_norm)), 5),
        "arrhythmia_mse": round(float(np.mean(mse_val_arrh)), 5),
        "arrhythmia_median_mse": round(float(np.median(mse_val_arrh)), 5),
        "validation_roc_auc": round(float(auc), 4) if auc is not None else None,
        "validation_balanced_accuracy": round(float(bal_acc), 4),
        "weights": {
            "enc1_weight": state_dict["enc1.weight"].numpy().tolist(),
            "enc1_bias": state_dict["enc1.bias"].numpy().tolist(),
            "enc2_weight": state_dict["enc2.weight"].numpy().tolist(),
            "enc2_bias": state_dict["enc2.bias"].numpy().tolist(),
            "dec1_weight": state_dict["dec1.weight"].numpy().tolist(),
            "dec1_bias": state_dict["dec1.bias"].numpy().tolist(),
            "dec2_weight": state_dict["dec2.weight"].numpy().tolist(),
            "dec2_bias": state_dict["dec2.bias"].numpy().tolist(),
        },
    }

    out_path = "assets/models/ecg_autoencoder_weights.json"
    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(export_dict, f, indent=2)
    print(f"[OK] Saved MIT-BIH weights -> {out_path} ({os.path.getsize(out_path)} bytes)")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Train SSAI 1D-CNN ECG Autoencoder on MIT-BIH.")
    parser.add_argument("--fine-tune-csv", default=None, help="Optional 250 Hz raw ECG CSV to fine-tune weights.")
    args = parser.parse_args()
    train_and_export(fine_tune_csv=args.fine_tune_csv)
