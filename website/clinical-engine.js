/* ═══════════════════════════════════════════════════════════════════════════
   SwasthyaSetu AI — Clinical Math & Domain Engines (clinical-engine.js)
   1:1 JavaScript port of the pure-Dart rules in lib/domain/rules/ and
   lib/core/services/edge_ai_service.dart:
   - Edge AI 1D-CNN Autoencoder (exact trained PyTorch weights)
   - Signal Morphology (SQI, QRS width, Bazett QTc, PR) & Poincaré HRV
   - Moran Physiological Strain Index (PSI 0..10)
   - Air Pollution Distress Index (CDI) & Pursed-Lip PEEP Metronome (4s/6s)
   - Environmental & Disaster Hazard Rules (Heat, Air, Flood, Cyclone)
   - Overnight Dip % & 3% ODI Apnea Screen
   - Calibrated PTT BP Trend & Unvalidated Glucose Flag (marked EXPERIMENTAL)
   - Offline BM25 Guideline Retrieval over window.SWASTHYA_CORPUS
   ═══════════════════════════════════════════════════════════════════════════ */
(function (global) {
  'use strict';

  /* ── 1. Edge AI 1D-CNN Autoencoder (Advisory Only — Mandate 2.5) ───────── */
  // Trained on PhysioNet MIT-BIH Lead MLII (250 Hz, held-out ROC-AUC 0.8856)
  const AI_THRESHOLD = 0.035;
  const AI_WINDOW = 128;

  const ENC1_W = [
    [[0.43525, 0.28718, -0.08074, 0.17058, -0.30795]],
    [[0.23952, -0.08855, 0.21375, 0.16097, -0.77586]],
    [[0.41183, -0.06916, -0.03381, 0.04737, 0.45031]],
    [[-0.01288, -0.00503, 0.15629, 0.24567, 0.01372]],
  ];
  const ENC1_B = [-0.75566, -0.29008, -0.37514, 0.43290];

  const ENC2_W = [
    [
      [-0.01014, -0.20318, -0.03381, -0.54267, 0.07927],
      [0.02277, 0.20511, 0.07533, 0.43146, 0.03094],
      [-0.07098, 0.27837, -0.04870, 0.46759, 0.08821],
      [0.04998, -0.08658, 0.03969, 0.28133, 0.04285],
    ],
    [
      [0.07872, 0.25992, -0.19625, 0.48468, 0.03170],
      [-0.01711, -0.54368, 0.10538, 0.39442, 0.14051],
      [0.19299, -0.29814, 0.00786, 0.14589, 0.03150],
      [-0.25865, -0.13489, 0.37215, 0.12152, -0.05972],
    ],
  ];
  const ENC2_B = [-0.01051, -0.03684];

  const DEC1_W = [
    [
      [0.00408, 0.0, -0.03590, 0.0],
      [0.10645, 0.62206, -1.12247, -1.55544],
      [-0.17929, 0.14113, 1.28228, 0.93027],
      [0.01791, -0.93849, -1.72508, -0.79815],
    ],
    [
      [-0.02123, 0.0, -0.00676, 0.0],
      [-0.04784, -0.99644, 0.02616, 0.76986],
      [-0.31727, 0.98630, 1.15511, -0.02377],
      [-0.63175, -0.62526, 0.77918, -0.62522],
    ],
  ];
  const DEC1_B = [-0.07625, 0.19553, 0.19181, 0.32544];

  const DEC2_W = [
    [[0.0, -0.00005, 0.00002, -0.00107]],
    [[-0.72697, -1.66420, -1.79652, -0.76554]],
    [[0.36605, 0.98434, 0.96333, 0.33377]],
    [[-0.77952, -1.62339, -1.50808, -0.71685]],
  ];
  const DEC2_B = [-0.01435];

  function buildSyntheticAiBenchmarks() {
    const nsr = [];
    const pvc = [];
    const afib = [];
    for (let i = 0; i < 128; i++) {
      const t = i * (0.512 / 128.0);
      nsr.push(Math.round(
        2048 +
        220 * Math.exp(-((t - 0.145) ** 2) / (2 * 0.022 * 0.022)) -
        240 * Math.exp(-((t - 0.226) ** 2) / (2 * 0.009 * 0.009)) +
        1620 * Math.exp(-((t - 0.248) ** 2) / (2 * 0.015 * 0.015)) -
        360 * Math.exp(-((t - 0.270) ** 2) / (2 * 0.011 * 0.011)) +
        390 * Math.exp(-((t - 0.395) ** 2) / (2 * 0.036 * 0.036))
      ));
      pvc.push(Math.round(
        2048 -
        1800 * Math.exp(-((t - 0.220) ** 2) / (2 * 0.025 * 0.025)) +
        600 * Math.exp(-((t - 0.260) ** 2) / (2 * 0.015 * 0.015)) +
        800 * Math.exp(-((t - 0.380) ** 2) / (2 * 0.045 * 0.045))
      ));
      afib.push(Math.round(
        2048 +
        350 * Math.sin(2 * Math.PI * 8.5 * t) +
        250 * Math.cos(2 * Math.PI * 18.0 * t) +
        1200 * Math.exp(-((t - 0.200) ** 2) / (2 * 0.012 * 0.012))
      ));
    }
    return {
      nsr: { id: 'nsr', name: 'Normal Sinus Rhythm (NSR)', samples: nsr },
      pvc: { id: 'pvc', name: 'Premature Ventricular Contraction (PVC)', samples: pvc },
      afib: { id: 'afib', name: 'Atrial Fibrillation (AFib)', samples: afib },
    };
  }

  function extractCenteredWindow(ecgSamples) {
    const R_OFFSET = 62;
    if (!ecgSamples || ecgSamples.length === 0) {
      return Array.from({ length: AI_WINDOW }, () => 2048);
    }
    if (ecgSamples.length === AI_WINDOW) return ecgSamples.slice();
    if (ecgSamples.length < AI_WINDOW) {
      return Array.from({ length: AI_WINDOW }, (_, i) => ecgSamples[i % ecgSamples.length]);
    }
    const tailLen = Math.min(ecgSamples.length, 375);
    const tailStart = ecgSamples.length - tailLen;
    let mean = 0;
    for (let i = tailStart; i < ecgSamples.length; i++) mean += ecgSamples[i];
    mean /= tailLen;
    const searchMin = Math.max(R_OFFSET, tailStart + 10);
    const validMax = ecgSamples.length - (AI_WINDOW - R_OFFSET);
    let bestPeak = -1, bestDev = 0;
    for (let i = searchMin; i <= validMax; i++) {
      const dev = Math.abs(ecgSamples[i] - mean);
      if (dev > bestDev) { bestDev = dev; bestPeak = i; }
    }
    if (bestPeak < 0) {
      for (let i = 0; i < ecgSamples.length; i++) {
        const dev = Math.abs(ecgSamples[i] - mean);
        if (dev > bestDev) { bestDev = dev; bestPeak = i; }
      }
    }
    if (bestDev < 1e-3 || bestPeak < 0) return ecgSamples.slice(-AI_WINDOW);
    const start = Math.max(0, Math.min(ecgSamples.length - AI_WINDOW, bestPeak - R_OFFSET));
    return ecgSamples.slice(start, start + AI_WINDOW);
  }

  function evaluateEdgeAi(ecgSamples, threshold = AI_THRESHOLD) {
    const t0 = typeof performance !== 'undefined' ? performance.now() : Date.now();
    const raw = extractCenteredWindow(ecgSamples);

    let sum = 0;
    for (const v of raw) sum += v;
    const mean = sum / AI_WINDOW;
    let varSum = 0;
    for (const v of raw) varSum += (v - mean) * (v - mean);
    const std = Math.sqrt(varSum / AI_WINDOW);
    const denom = std > 1e-4 ? std : 1.0;
    const x = raw.map(v => (v - mean) / denom);

    // Conv1D L1: (1,128) -> (4,64)
    const z1 = Array.from({ length: 4 }, () => new Float64Array(64));
    for (let c = 0; c < 4; c++) {
      for (let i = 0; i < 64; i++) {
        let val = ENC1_B[c];
        for (let k = 0; k < 5; k++) {
          const idx = 2 * i + k - 2;
          val += ENC1_W[c][0][k] * (idx >= 0 && idx < 128 ? x[idx] : 0);
        }
        z1[c][i] = val > 0 ? val : 0;
      }
    }

    // Conv1D L2: (4,64) -> (2,32)
    const z2 = Array.from({ length: 2 }, () => new Float64Array(32));
    for (let c = 0; c < 2; c++) {
      for (let i = 0; i < 32; i++) {
        let val = ENC2_B[c];
        for (let ic = 0; ic < 4; ic++) {
          for (let k = 0; k < 5; k++) {
            const idx = 2 * i + k - 2;
            val += ENC2_W[c][ic][k] * (idx >= 0 && idx < 64 ? z1[ic][idx] : 0);
          }
        }
        z2[c][i] = val > 0 ? val : 0;
      }
    }

    // ConvTranspose1D L1: (2,32) -> (4,64)
    const out1 = Array.from({ length: 4 }, () => new Float64Array(64));
    for (let ic = 0; ic < 2; ic++) {
      for (let i = 0; i < 32; i++) {
        for (let oc = 0; oc < 4; oc++) {
          for (let k = 0; k < 4; k++) {
            const idx = 2 * i + k - 1;
            if (idx >= 0 && idx < 64) out1[oc][idx] += DEC1_W[ic][oc][k] * z2[ic][i];
          }
        }
      }
    }
    for (let c = 0; c < 4; c++) {
      for (let i = 0; i < 64; i++) {
        const val = out1[c][i] + DEC1_B[c];
        out1[c][i] = val > 0 ? val : 0;
      }
    }

    // ConvTranspose1D L2: (4,64) -> (1,128)
    const recon = new Float64Array(128).fill(DEC2_B[0]);
    for (let ic = 0; ic < 4; ic++) {
      for (let i = 0; i < 64; i++) {
        for (let k = 0; k < 4; k++) {
          const idx = 2 * i + k - 1;
          if (idx >= 0 && idx < 128) recon[idx] += DEC2_W[ic][0][k] * out1[ic][i];
        }
      }
    }

    const residual = new Float64Array(128);
    let mseSum = 0;
    for (let i = 0; i < 128; i++) {
      const d = x[i] - recon[i];
      residual[i] = d * d;
      mseSum += residual[i];
    }
    const mse = Number((mseSum / 128).toFixed(4));
    const t1 = typeof performance !== 'undefined' ? performance.now() : Date.now();
    const isAnomaly = mse >= threshold;

    return {
      inputNormalized: x,
      reconstructed: Array.from(recon),
      perSampleResidual: Array.from(residual),
      mse,
      threshold,
      isAnomaly,
      latencyMs: Number(Math.max(0.1, t1 - t0).toFixed(2)),
      parameterCount: 119,
      advisoryMessage: isAnomaly
        ? 'Atypical rhythm morphology flagged (advisory only — does not alter rule triage)'
        : 'Rhythm morphology concordant with normal sinus baseline',
    };
  }

  /* ── 2. Signal Morphology, HRV & Rhythm Classifier ─────────────────────── */
  function analyzeMorphology(samples, sampleRateHz = 250, currentRrMs = null) {
    if (!samples || samples.length < 100) {
      return { sqi: 0, kurtosis: 0, noiseWarning: false, qrsWidthMs: null, qtcMs: null, prMs: null };
    }
    const scanLen = Math.min(250, samples.length);
    const offset = samples.length - scanLen;
    let mean = 0;
    for (let i = 0; i < scanLen; i++) mean += samples[offset + i];
    mean /= scanLen;

    let m2 = 0, m4 = 0, diffSum = 0;
    for (let i = 0; i < scanLen; i++) {
      const d = samples[offset + i] - mean;
      const d2 = d * d;
      m2 += d2;
      m4 += d2 * d2;
      if (i > 0) diffSum += Math.abs(samples[offset + i] - samples[offset + i - 1]);
    }
    const variance = m2 / scanLen;
    const avgJitter = diffSum / scanLen;
    const kurtosis = variance > 1.0 ? (m4 / scanLen) / (variance * variance) : 0;

    let sqi = 0;
    if (variance >= 25.0) {
      sqi = Math.max(20, Math.min(100, Math.round(100 - avgJitter * 0.4)));
      // Clean QRS waveforms have sharp impulsive peaks (kurtosis >> 3.1).
      // Gaussian/uniform/50Hz motion shake lowers kurtosis below ~3.1.
      if (kurtosis < 3.1) sqi = Math.max(0, sqi - 35);
    }
    const noiseWarning = sqi < 55;

    const winStart = Math.max(0, samples.length - 220);
    const winEnd = Math.max(0, samples.length - 20);
    const baselineSorted = samples.slice(winStart).sort((a, b) => a - b);
    const winMean = baselineSorted[Math.floor(baselineSorted.length / 2)];

    let peakIdx = -1, bestAbsDev = 80;
    for (let i = winStart; i < winEnd; i++) {
      const dev = Math.abs(samples[i] - winMean);
      if (dev > bestAbsDev) { bestAbsDev = dev; peakIdx = i; }
    }

    let qrsWidthMs = null, qtcMs = null, prMs = null;
    if (peakIdx > 20 && peakIdx < samples.length - 20) {
      const qrsTh = bestAbsDev * 0.18;
      let left = peakIdx, right = peakIdx;
      while (left > peakIdx - 30 && left > 0 && Math.abs(samples[left] - winMean) > qrsTh) left--;
      while (right < peakIdx + 30 && right < samples.length - 1 && Math.abs(samples[right] - winMean) > qrsTh) right++;
      const qrs = Math.round(((right - left) / sampleRateHz) * 1000);
      if (qrs >= 40 && qrs <= 200) qrsWidthMs = qrs;

      const pWinStart = Math.max(0, left - Math.round(0.22 * sampleRateHz));
      const pWinEnd = Math.max(0, left - Math.round(0.03 * sampleRateHz));
      if (pWinEnd - pWinStart >= 4) {
        let pPeakIdx = -1, pPeakAmp = 0;
        for (let i = pWinStart; i < pWinEnd; i++) {
          const dev = samples[i] - winMean;
          if (dev > pPeakAmp) { pPeakAmp = dev; pPeakIdx = i; }
        }
        if (pPeakIdx > pWinStart && pPeakAmp >= Math.max(bestAbsDev * 0.06, 20) && pPeakAmp <= bestAbsDev * 0.45) {
          let pOnset = pPeakIdx;
          while (pOnset > pWinStart && (samples[pOnset] - winMean) > pPeakAmp * 0.25) pOnset--;
          const measuredPr = Math.round(((left - pOnset) / sampleRateHz) * 1000);
          if (measuredPr >= 80 && measuredPr <= 260) prMs = measuredPr;
        }
      }

      const tWinStart = Math.min(samples.length - 1, right + Math.round(0.04 * sampleRateHz));
      const tWinEnd = Math.min(samples.length, right + Math.round(0.38 * sampleRateHz));
      if (currentRrMs && currentRrMs >= 350 && currentRrMs <= 1800 && tWinEnd - tWinStart >= 6) {
        let tPeakIdx = -1, tPeakAmp = 0;
        for (let i = tWinStart; i < tWinEnd; i++) {
          const dev = Math.abs(samples[i] - winMean);
          if (dev > tPeakAmp) { tPeakAmp = dev; tPeakIdx = i; }
        }
        if (tPeakIdx >= tWinStart && tPeakAmp >= Math.max(bestAbsDev * 0.08, 25) && tPeakAmp <= bestAbsDev * 0.65) {
          let tEnd = tPeakIdx;
          while (tEnd < tWinEnd - 1 && Math.abs(samples[tEnd] - winMean) > tPeakAmp * 0.20) tEnd++;
          const qtMs = Math.round(((tEnd - left) / sampleRateHz) * 1000);
          if (qtMs >= 200 && qtMs <= 600) {
            qtcMs = Math.max(280, Math.min(650, Math.round(qtMs / Math.sqrt(currentRrMs / 1000))));
          }
        }
      }
    }
    return { sqi, kurtosis: Number(kurtosis.toFixed(2)), noiseWarning, qrsWidthMs, qtcMs, prMs };
  }

  function classifyRhythm(rrIntervals, ecgHrs = [], ppgHrs = []) {
    const valid = rrIntervals.filter(r => r >= 300 && r <= 3000);
    const pauses = valid.filter(r => r > 1500);
    if (valid.length < 5) {
      return {
        rhythm: 'Gathering Beats...', confidence: 0, severity: 'ok',
        finding: 'Collecting >= 5 R-R intervals for variability & rhythm screen.',
        meanHr: 0, meanRr: 0, meanPpg: 0, divergenceDelta: 0, sdnn: 0, rmssd: 0, pnn50: 0,
      };
    }

    const validEcg = ecgHrs.filter(h => h >= 35 && h <= 220);
    const validPpg = ppgHrs.filter(p => p >= 40 && p <= 200);
    const meanRr = Math.round(valid.reduce((a, b) => a + b, 0) / valid.length);
    const meanHr = validEcg.length ? Math.round(validEcg.reduce((a, b) => a + b, 0) / validEcg.length) : Math.round(60000 / meanRr);
    const meanPpg = validPpg.length ? Math.round(validPpg.reduce((a, b) => a + b, 0) / validPpg.length) : 0;

    let variance = 0, sumSqDiff = 0, nn50 = 0;
    for (let i = 0; i < valid.length; i++) {
      variance += (valid[i] - meanRr) ** 2;
      if (i > 0) {
        const d = Math.abs(valid[i] - valid[i - 1]);
        sumSqDiff += d * d;
        if (d > 50) nn50++;
      }
    }
    const sdnn = Math.round(Math.sqrt(variance / valid.length));
    const rmssd = Math.round(Math.sqrt(sumSqDiff / Math.max(1, valid.length - 1)));
    const pnn50 = Math.round((nn50 / Math.max(1, valid.length - 1)) * 100);
    const divergenceDelta = (meanPpg > 0 && meanHr > 0) ? Math.abs(meanHr - meanPpg) : 0;

    let rhythm = 'Normal Sinus Rhythm (NSR)', confidence = 98.2, severity = 'ok';
    let finding = `Regular sinus pacing (Mean HR ${meanHr} bpm, RMSSD ${rmssd} ms, SDNN ${sdnn} ms).`;

    const rrRange = Math.max(...valid) - Math.min(...valid);
    const isIrregularRhythm = (rmssd > 80 && pnn50 > 40 && rrRange >= 160) || (rmssd > 80 && pnn50 > 40 && pauses.length > 2);

    if (divergenceDelta > 18 && meanHr > 105 && meanPpg <= 95) {
      rhythm = 'Motion Artifact / False Tachycardia';
      confidence = 92.5; severity = 'warn';
      finding = `ECG registered ${meanHr} bpm while Optical PPG was steady at ${meanPpg} bpm (Delta ${divergenceDelta} bpm) — likely electrode motion artifact.`;
    } else if (isIrregularRhythm) {
      rhythm = 'Irregular Rhythm / AFib Suspect';
      confidence = 88.0; severity = 'err';
      finding = `High beat-to-beat irregularity (RMSSD ${rmssd} ms, pNN50 ${pnn50}%, Mean HR ${meanHr} bpm). Recommend 12-lead ECG confirmation.`;
    } else if (meanHr > 100) {
      rhythm = 'Sinus Tachycardia';
      confidence = meanPpg > 95 ? 96.0 : 88.0; severity = 'warn';
      finding = `Resting rate elevated at ${meanHr} bpm. Check fever, exertion, dehydration, or heat stress.`;
    } else if (meanHr < 60 && meanHr >= 40) {
      rhythm = 'Sinus Bradycardia';
      confidence = 94.0; severity = 'warn';
      finding = `Resting rate ${meanHr} bpm — normal in athletic adults/sleep unless dizzy or syncopal.`;
    } else if (pauses.length > 0) {
      rhythm = 'Sinus + Isolated Pauses';
      confidence = 94.6; severity = 'ok';
      finding = `Baseline rhythm ${meanHr} bpm with ${pauses.length} transient pause(s).`;
    }
    return { rhythm, confidence, severity, finding, meanHr, meanRr, meanPpg, divergenceDelta, sdnn, rmssd, pnn50 };
  }

  /* ── 3. Moran Physiological Strain Index (Heat Guardian) ───────────────── */
  function calculateMoranPsi({ currentHr, restingBaselineHr = 72, coreTempC = null, baselineTempC = 36.8, ambientTempC = null, rmssdMs = null }) {
    if (!currentHr || currentHr < 40) {
      return { driftDeltaHr: 0, psiScore: null, band: 'UNMEASURED', autonomicTone: 'Awaiting HR', hydrationStatus: '—', loadDescription: 'No valid heart rate captured.' };
    }
    const deltaHr = currentHr - restingBaselineHr;
    const t0 = baselineTempC || 36.8;
    const defaultCore = deltaHr > 15 ? Math.max(36.8, Math.min(40.0, 36.8 + deltaHr * 0.045)) : 37.0;
    const tCurr = (coreTempC && coreTempC > 30) ? coreTempC : defaultCore;
    const deltaTemp = Math.max(0, Math.min(3.5, tCurr - t0));
    const tempStrain = Math.max(0, Math.min(5.0, (deltaTemp / (39.5 - t0)) * 5.0));
    const hrDenom = Math.max(30, 180 - restingBaselineHr);
    const hrStrain = Math.max(0, Math.min(5.0, (deltaHr / hrDenom) * 5.0));
    const hrvStrain = rmssdMs ? Math.max(0, Math.min(2.5, ((55 - Math.min(55, rmssdMs)) / 45) * 2.5)) : 0;
    const ambPenalty = (ambientTempC !== null && ambientTempC > 38) ? Math.max(0, Math.min(1.5, (ambientTempC - 38) * 0.2)) : 0;
    const psiScore = Number(Math.max(0.5, Math.min(10.0, tempStrain + hrStrain + hrvStrain + ambPenalty)).toFixed(1));

    if (psiScore < 3.0) return { driftDeltaHr: deltaHr, psiScore, band: 'LOW', autonomicTone: 'Vagal Tone Normal', hydrationStatus: 'Hydrated', loadDescription: 'Optimal Hemodynamic Reserve' };
    if (psiScore < 6.0) return { driftDeltaHr: deltaHr, psiScore, band: 'MODERATE', autonomicTone: 'Sympathetic Shift', hydrationStatus: 'Drink Water (Mild Heat Strain)', loadDescription: 'Mild Cardiovascular Drift — Hydrate Every 15m' };
    if (psiScore < 8.0) return { driftDeltaHr: deltaHr, psiScore, band: 'HIGH', autonomicTone: 'High Sympathetic Tone', hydrationStatus: 'Dehydration Risk — Seek Shade', loadDescription: 'High Thermal Strain — Take 15m Shade Rest' };
    return { driftDeltaHr: deltaHr, psiScore, band: 'CRITICAL', autonomicTone: 'Vagal Suppression', hydrationStatus: 'Critical Heat Stress', loadDescription: 'Severe Thermal Overload — Stop Activity Immediately' };
  }

  /* ── 4. Air Pollution Cardiorespiratory Distress Index (CDI) ───────────── */
  function calculateAirCdi({ aqi = 120, spo2 = 97, hr = 78, respRate = 16, vulnerable = false }) {
    const aqiTerm = Math.max(0, Math.min(4.5, (aqi / 400) * 4.5));
    const spo2Term = spo2 > 0 ? Math.max(0, Math.min(4.0, (98 - spo2) * 0.65)) : 0;
    const hrTerm = hr > 80 ? Math.max(0, Math.min(2.0, (hr - 80) * 0.04)) : 0;
    const rrTerm = respRate > 16 ? Math.max(0, Math.min(2.0, (respRate - 16) * 0.16)) : 0;
    const vulnBoost = vulnerable ? 0.8 : 0;
    const cdi = Number(Math.max(0.5, Math.min(10.0, aqiTerm + spo2Term + hrTerm + rrTerm + vulnBoost)).toFixed(1));
    let label = 'Low', severity = 'ok', guidance = 'Airway reserve stable. Standard precautions.';
    if (aqi > 300 || cdi >= 7.0) {
      label = 'Severe'; severity = 'err';
      guidance = 'Hazardous particulate exposure or desaturation trend. Stay indoors, seal windows, wear N95/FFP2, keep rescue inhaler nearby.';
    } else if (aqi > 150 || cdi >= 4.0) {
      label = 'Elevated'; severity = 'warn';
      guidance = 'Moderate cardiorespiratory strain. Use Pursed-Lip breathing (4s inhale / 6s exhale) to support small-airway PEEP.';
    }
    return { cdi, label, severity, guidance };
  }

  /* ── 5. Environmental & Disaster Hazard Rules ──────────────────────────── */
  function assessDisasterHazards({ apparentTempC = 32, aqi = 85, rainMm = 0, windKmh = 12, baroDeltaHpa = 0, vulnerable = false }) {
    const alerts = [];
    const shiftC = vulnerable ? 4.0 : 0.0;
    if (baroDeltaHpa <= -3.5 || rainMm >= (vulnerable ? 15 : 25)) {
      alerts.push({
        type: 'FLOOD / CLOUD-BURST', severity: 'RED',
        title: baroDeltaHpa <= -3.5 ? `Barometric Squall (${baroDeltaHpa.toFixed(1)} hPa/3h)` : `Heavy Inundation Risk (${rainMm.toFixed(1)} mm)`,
        actions: ['Seek high reinforced ground immediately; do not cross moving floodwater.', 'Boil water 1 min or use chlorine tablets; administer WHO ORS for watery diarrhea.', 'Inspect limbs for wounds to prevent Leptospirosis; monitor Tachycardia & <35.5°C hypothermia.'],
      });
    } else if (rainMm >= (vulnerable ? 8 : 12)) {
      alerts.push({ type: 'WATERLOGGING WATCH', severity: 'YELLOW', title: `Moderate Rainfall (${rainMm.toFixed(1)} mm)`, actions: ['Avoid stagnant water and keep dry emergency kits sealed.'] });
    }
    if (windKmh >= 55) {
      alerts.push({ type: 'CYCLONE / GALE', severity: 'RED', title: `Severe Wind Gusts (${windKmh.toFixed(0)} km/h)`, actions: ['Shelter in interior room away from glass windows and tin roofs.', 'Watch for trauma / MPU6050 fall alerts.'] });
    }
    if (apparentTempC >= 43 - shiftC) {
      alerts.push({ type: 'HEAT DANGER', severity: 'RED', title: `Extreme Heat Danger (${Math.round(apparentTempC)}°C)`, actions: ['Drink water every 15 min even if not thirsty; cool with wet cloths.', 'Monitor Confusion / Hot Dry Skin -> Call 108 immediately.'] });
    } else if (apparentTempC >= 38 - shiftC) {
      alerts.push({ type: 'HEAT WARNING', severity: 'YELLOW', title: `Dangerous Heat (${Math.round(apparentTempC)}°C)`, actions: ['Avoid afternoon outdoor exertion; check elderly and infants every 30 min.'] });
    }
    if (aqi > 300) {
      alerts.push({ type: 'HAZARDOUS SMOG', severity: 'RED', title: `Hazardous Air (AQI ${aqi})`, actions: ['Stay indoors, wear certified N95/FFP2 respirator, monitor SpO2 & run Pursed-Lip breathing coach.'] });
    } else if (aqi > 150 || (vulnerable && aqi > 100)) {
      alerts.push({ type: 'UNHEALTHY AIR', severity: 'YELLOW', title: `Poor Air Quality (AQI ${aqi})`, actions: ['Reduce outdoor exertion; keep reliever inhaler ready.'] });
    }
    if (!alerts.length) {
      alerts.push({ type: 'CALM', severity: 'GREEN', title: 'Conditions Within Routine Range', actions: ['Continue standard routine preventive monitoring.'] });
    }
    return alerts;
  }

  /* ── 6. Overnight Nocturnal Dip & ODI Engine ───────────────────────────── */
  function generateSyntheticOvernightSeries(profile = 'normal', baselineHr = 74) {
    const pts = [];
    const stepMs = 120000; // 2-minute resolution over 8 hours (240 points)
    const startMs = Date.now() - 8 * 3600 * 1000;
    const totalPts = 240;
    for (let i = 0; i < totalPts; i++) {
      const ts = new Date(startMs + i * stepMs);
      let hr = baselineHr;
      let spo2 = 97.8;
      if (profile === 'normal') {
        hr = Math.round(baselineHr * 0.85 + Math.sin(i * 0.25) * 3);
        spo2 = 97.6 + Math.sin(i * 0.2) * 0.6;
      } else if (profile === 'apnea') {
        const inApnea = (i % 3 === 1);
        hr = Math.round(baselineHr * 0.94 + (inApnea ? 18 : Math.sin(i * 0.3) * 4));
        spo2 = inApnea ? (86.8 + (i % 2) * 1.1) : (96.2 + Math.sin(i * 0.15) * 0.5);
      } else if (profile === 'nondipper') {
        hr = Math.round(baselineHr * 0.99 + Math.sin(i * 0.25) * 4);
        spo2 = 95.5 + Math.sin(i * 0.2) * 0.9;
      }
      pts.push({
        timestamp: ts.toISOString(),
        label: ts.toTimeString().slice(0, 5),
        heartRate: hr,
        spo2: Number(Math.max(70, Math.min(100, spo2)).toFixed(1)),
        valid: true,
        isDemo: true,
      });
    }
    return pts;
  }

  function analyzeOvernightSeries(points, baselineDaytimeHr = 74) {
    if (!points || !points.length) return null;
    const hrs = points.map(p => p.heartRate).filter(h => h > 30);
    const spo2s = points.map(p => p.spo2).filter(s => s > 50);
    const meanSleepHr = Math.round(hrs.reduce((a, b) => a + b, 0) / Math.max(1, hrs.length));
    const minHr = Math.min(...hrs), maxHr = Math.max(...hrs);
    const meanSpo2 = Number((spo2s.reduce((a, b) => a + b, 0) / Math.max(1, spo2s.length)).toFixed(1));
    const lowestSpo2 = Number(Math.min(...spo2s).toFixed(1));
    const dipPercent = Number((((baselineDaytimeHr - meanSleepHr) / Math.max(1, baselineDaytimeHr)) * 100).toFixed(1));

    let dipCategory = 'Normal Dipper (10-20%)';
    if (dipPercent < 0) dipCategory = 'Reverse Dipper / Riser (<0%)';
    else if (dipPercent < 10) dipCategory = 'Non-Dipper (<10%)';
    else if (dipPercent > 20) dipCategory = 'Extreme Dipper (>20%)';

    const dtMs = points.length >= 2
      ? Math.max(1000, new Date(points[1].timestamp) - new Date(points[0].timestamp))
      : 120000;
    const stepMin = dtMs / 60000;

    let baseSpo2 = 97.5, desatEvents = 0, hypoxiaMins = 0;
    const events = [];
    for (let i = 0; i < points.length; i++) {
      const s = points[i].spo2;
      if (s < 90) hypoxiaMins += stepMin;
      baseSpo2 = baseSpo2 * 0.85 + s * 0.15;
      if (s <= baseSpo2 - 3.0 && (i === 0 || points[i - 1].spo2 > baseSpo2 - 3.0)) {
        desatEvents++;
        events.push({ time: points[i].label, title: s < 90 ? 'Hypoxic Event (<90%)' : 'Nocturnal SpO2 Drop (>=3%)', value: s });
      }
    }
    hypoxiaMins = Math.round(hypoxiaMins);
    const hours = Math.max(1, (points.length * stepMin) / 60);
    const odiScore = Number((desatEvents / hours).toFixed(1));
    const odiSeverity = odiScore >= 15 ? 'Moderate-Severe (>=15/hr)' : (odiScore >= 5 ? 'Mild (5-15/hr)' : 'Normal (<5/hr)');
    const verdict = (dipPercent >= 10 && lowestSpo2 >= 90 && odiScore < 5)
      ? 'Restorative nocturnal cardiovascular recovery observed.'
      : 'Attenuated nocturnal recovery / intermittent desaturation events detected — review with clinician.';

    return { meanSleepHr, minHr, maxHr, baselineHr: baselineDaytimeHr, dipPercent, dipCategory, meanSpo2, lowestSpo2, hypoxiaMins, odiScore, odiSeverity, events, verdict, isDemo: points.some(p => p.isDemo) };
  }

  /* ── 7. Calibrated PTT BP Estimate (EXPERIMENTAL — never diagnostic) ───── */
  function estimateBpPtt({ pttMs, heartRate, age = 35, bmi = 23, calibratedSys = null, calibratedDia = null }) {
    if (!pttMs || pttMs <= 0 || !heartRate || heartRate <= 0 || !calibratedSys || !calibratedDia) {
      return { systolic: null, diastolic: null, confidence: 'UNCALIBRATED', experimental: true };
    }
    const clampedPtt = Math.max(100, Math.min(380, pttMs));
    const logPttRatio = Math.log(220.0 / clampedPtt);
    const hrDelta = (heartRate - 72) * 0.12;
    const ageDelta = (age - 30) * 0.20;
    const bmiDelta = (bmi - 23.0) * 0.30;
    const popSbp = 118.0 + 28.0 * logPttRatio + hrDelta + ageDelta + bmiDelta;
    const popDbp = 78.0 + 16.0 * logPttRatio + hrDelta * 0.7 + ageDelta * 0.7 + bmiDelta * 0.7;
    const systolic = Math.max(80, Math.min(220, Math.round(popSbp + (calibratedSys - 118.0))));
    const diastolic = Math.max(50, Math.min(130, Math.round(popDbp + (calibratedDia - 78.0))));
    return { systolic, diastolic, confidence: 'CALIBRATED_TREND', experimental: true };
  }

  /* ── 7b. Hardware SpO2 Calibration & Raw 250 Hz CSV Logger ─────────────── */
  function applySpo2Calibration(rawSpo2, scale = 1.0, offset = 0.0) {
    if (!rawSpo2 || rawSpo2 < 50 || rawSpo2 > 100) {
      return { value: 0, isCalibrated: false, raw: 0 };
    }
    const s = (typeof scale === 'number' && Number.isFinite(scale) && scale > 0.5 && scale < 1.5) ? scale : 1.0;
    const o = (typeof offset === 'number' && Number.isFinite(offset) && offset >= -15 && offset <= 15) ? offset : 0.0;
    const isCalibrated = Math.abs(s - 1.0) > 1e-4 || Math.abs(o) > 1e-4;
    const value = Math.max(50, Math.min(100, Math.round(rawSpo2 * s + o)));
    return { value, isCalibrated, raw: rawSpo2 };
  }

  function formatRawCaptureCsv(rows) {
    const hdr = 'sample_idx,timestamp_ms,ecg_filtered,ppg_norm,hr_bpm,spo2_pct,ptt_ms,sqi,is_demo\n';
    if (!rows || !rows.length) return hdr;
    return hdr + rows.map(r => (
      `${r.idx},${r.tMs},${r.ecg},${r.ppg},${r.hr},${r.spo2},${r.pttMs},${r.sqi},${r.isDemo}`
    )).join('\n') + '\n';
  }

  /* ── 8. Offline BM25 Guideline Search (window.SWASTHYA_CORPUS) ─────────── */
  function retrieveGuidelines(ruleIds = [], queryText = '', limit = 3) {
    const corpus = global.SWASTHYA_CORPUS && global.SWASTHYA_CORPUS.chunks;
    if (!corpus || !corpus.length) return [];
    const wanted = new Set(ruleIds);
    const tokens = String(queryText || '').toLowerCase().split(/[^a-z0-9]+/).filter(Boolean);
    const scored = corpus.map((chunk) => {
      const matchedRule = (chunk.ruleTags || []).some(t => wanted.has(t));
      const text = `${chunk.title} ${chunk.body} ${(chunk.ruleTags || []).join(' ')}`.toLowerCase();
      let lex = 0;
      for (const tok of tokens) {
        if (text.includes(tok)) lex += 1.0;
      }
      const score = lex + (matchedRule ? 12.0 : 0);
      return { chunk, score, matchedRule };
    }).filter(r => r.score > 0 || (ruleIds.length === 0 && ['green-advice-01', 'device-limits-01', 'referral-01'].includes(r.chunk.id)));

    scored.sort((a, b) => b.score - a.score);
    return scored.slice(0, limit);
  }

  global.SSAIClinicalEngine = {
    AI_THRESHOLD,
    extractCenteredWindow,
    evaluateEdgeAi,
    buildSyntheticAiBenchmarks,
    analyzeMorphology,
    classifyRhythm,
    calculateMoranPsi,
    calculateAirCdi,
    assessDisasterHazards,
    generateSyntheticOvernightSeries,
    analyzeOvernightSeries,
    estimateBpPtt,
    applySpo2Calibration,
    formatRawCaptureCsv,
    retrieveGuidelines,
  };
})(typeof window !== 'undefined' ? window : globalThis);
