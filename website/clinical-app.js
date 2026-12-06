/* ═══════════════════════════════════════════════════════════════════════════
   SwasthyaSetu AI — Clinical Web Workstation Controller (clinical-app.js)
   Orchestrates 3D Hardware Twin, live SSD1306 OLED mirror, ESP32 Web Bluetooth,
   high-DPI clinical oscilloscopes, Poincaré plot, 1D-CNN Edge AI, Heat/Air/Flood
   Guardians, Overnight Dip/ODI analysis, multilingual UI & English record store.
   ═══════════════════════════════════════════════════════════════════════════ */
(function (global) {
  'use strict';

  const STORAGE_KEY = 'ssai_screenings_v1';
  const ECG_BUF_MAX = 1000; // 4 seconds @ 250 Hz
  const PPG_BUF_MAX = 250;

  const I18N = {
    en: {
      subtitle: 'Offline-First Screening · Web Bluetooth + 3D Twin',
      connectEsp32: 'Connect ESP32',
      backHome: 'Project Overview',
      disclaimer: '⚠️ Screening & triage support only — NOT a medical device or diagnosis. Demo simulation readings carry an immutable DEMO tag and can never pass as clinical measurements. Never measure ECG while charging via USB.',
      tabScreening: '1. Screening & 3D Hardware',
      tabAi: '2. Edge AI (1D-CNN)',
      tabEnv: '3. Heat, Air & Flood',
      tabSleep: '4. Overnight Sleep',
      tabRecords: '5. Saved Records & Print',
      liveTelemetry: '📡 Live Vitals & Stream Control',
      patientContext: '🩺 Patient Profile, Symptoms & Deterministic Triage',
      saveRecord: 'Save Screening Record (English Schema)',
      bands: { GREEN: '🟢 ROUTINE — Normal', YELLOW: '🟡 ATTENTION — Review Today', RED: '🔴 URGENT — Refer Promptly' },
    },
    hi: {
      subtitle: 'ऑफ़लाइन स्वास्थ्य जांच · Web Bluetooth + 3D हार्डवेयर',
      connectEsp32: 'ESP32 जोड़ें',
      backHome: 'प्रोजेक्ट होम',
      disclaimer: '⚠️ यह केवल प्रारंभिक जांच (स्क्रीनिंग) सहायता उपकरण है — चिकित्सा निदान नहीं। DEMO रीडिंग कभी वास्तविक माप नहीं मानी जाती। USB चार्जिंग के समय ECG न लें।',
      tabScreening: '1. जांच और 3D हार्डवेयर',
      tabAi: '2. Edge AI (1D-CNN)',
      tabEnv: '3. गर्मी, वायु और बाढ़',
      tabSleep: '4. रात की नींद जांच',
      tabRecords: '5. सहेजे गए रिकॉर्ड और प्रिंट',
      liveTelemetry: '📡 लाइव वाइटल्स और स्ट्रीम नियंत्रण',
      patientContext: '🩺 रोगी प्रोफ़ाइल, लक्षण और निश्चित ट्राइएज',
      saveRecord: 'रिकॉर्ड सहेजें (अंग्रेज़ी डेटा प्रारूप)',
      bands: { GREEN: '🟢 सामान्य (ROUTINE)', YELLOW: '🟡 ध्यान दें — आज जांच कराएं', RED: '🔴 आपातकालीन — तुरंत रेफर करें' },
    },
    bn: {
      subtitle: 'অফলাইন স্বাস্থ্য স্ক্রিনিং · Web Bluetooth + 3D হার্ডওয়্যার',
      connectEsp32: 'ESP32 সংযোগ',
      backHome: 'প্রজেক্ট হোম',
      disclaimer: '⚠️ এটি শুধুমাত্র প্রাথমিক স্ক্রিনিং সহায়ক — রোগ নির্ণয় নয়। DEMO ডেটা কখনো আসল পরিমাপ হিসেবে সংরক্ষিত হয় না। USB চার্জে থাকা অবস্থায় ECG নেবেন না।',
      tabScreening: '১. স্ক্রিনিং ও 3D হার্ডওয়্যার',
      tabAi: '২. Edge AI (1D-CNN)',
      tabEnv: '৩. তাপ, বায়ু ও বন্যা',
      tabSleep: '৪. রাতের ঘুম বিশ্লেষণ',
      tabRecords: '৫. সংরক্ষিত রেকর্ড ও প্রিন্ট',
      liveTelemetry: '📡 লাইভ ভাইটালস ও স্ট্রিম নিয়ন্ত্রণ',
      patientContext: '🩺 রোগীর তথ্য, উপসর্গ ও নির্ধারিত ট্রায়াজ',
      saveRecord: 'স্ক্রিনিং সেভ করুন (ইংরেজি ফরম্যাট)',
      bands: { GREEN: '🟢 স্বাভাবিক (ROUTINE)', YELLOW: '🟡 সতর্কতা — আজই দেখান', RED: '🔴 জরুরি — দ্রুত রেফার করুন' },
    },
  };

  function $(id) { return document.getElementById(id); }

  const state = {
    lang: 'en',
    isLiveBle: false,
    ecgSamples: [],
    ppgSamples: [],
    rrHistory: [],
    ecgHrHistory: [],
    ppgHrHistory: [],
    latestVitals: {
      hr: 0, ecgHr: 0, spo2Hr: 0, spo2: 0, tempC: 0,
      rrMs: 0, quality: 0, pttMs: 215, battery: 88,
      fingerOff: false, leadOff: false, chargerPlugged: false, dualConcordance: 4, isDemo: true,
    },
    latestTriage: null,
    selectedPart: null,
    rawCapturing: false,
    rawCaptureRows: [],
    rawCaptureStartMs: 0,
    hydrationSeconds: 900,
    hydrationTimerId: null,
    breathingActive: false,
    breathingTimerId: null,
    breathingProgress: 0,
    breathingCycles: 0,
    audioMutedForCoach: false,
  };

  /* ── Canvas Helpers ────────────────────────────────────────────────────── */
  function syncCanvasSize(canvas) {
    if (!canvas) return null;
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    const w = Math.max(200, Math.floor(canvas.clientWidth * dpr));
    const h = Math.max(120, Math.floor(canvas.clientHeight * dpr));
    if (canvas.width !== w || canvas.height !== h) {
      canvas.width = w;
      canvas.height = h;
    }
    return canvas.getContext('2d');
  }

  function drawGrid(ctx, w, h, majorPx = 40, minorPx = 10) {
    ctx.strokeStyle = 'rgba(6, 182, 212, 0.06)';
    ctx.lineWidth = 1;
    ctx.beginPath();
    for (let x = 0; x < w; x += minorPx) { ctx.moveTo(x, 0); ctx.lineTo(x, h); }
    for (let y = 0; y < h; y += minorPx) { ctx.moveTo(0, y); ctx.lineTo(w, y); }
    ctx.stroke();

    ctx.strokeStyle = 'rgba(6, 182, 212, 0.14)';
    ctx.beginPath();
    for (let x = 0; x < w; x += majorPx) { ctx.moveTo(x, 0); ctx.lineTo(x, h); }
    for (let y = 0; y < h; y += majorPx) { ctx.moveTo(0, y); ctx.lineTo(w, y); }
    ctx.stroke();
  }

  function renderEcgOscilloscope() {
    const canvas = $('ecgLiveCanvas');
    const ctx = syncCanvasSize(canvas);
    if (!ctx) return;
    const { width: w, height: h } = canvas;
    ctx.clearRect(0, 0, w, h);
    drawGrid(ctx, w, h);

    if (state.latestVitals.chargerPlugged) {
      ctx.fillStyle = '#fca5a5';
      ctx.font = 'bold 14px Inter, sans-serif';
      ctx.textAlign = 'center';
      ctx.fillText('USB CHARGER SAFETY INTERLOCK ACTIVE (GPIO4) — ECG LOCKED', w / 2, h / 2);
      return;
    }
    if (state.latestVitals.leadOff) {
      ctx.fillStyle = '#fbbf24';
      ctx.font = 'bold 14px Inter, sans-serif';
      ctx.textAlign = 'center';
      ctx.fillText('ELECTRODE LEAD OFF — REATTACH RIGHT/LEFT ARM LEADS', w / 2, h / 2);
      return;
    }

    const buf = state.ecgSamples;
    if (buf.length < 4) {
      ctx.fillStyle = '#64748b';
      ctx.font = '13px Inter, sans-serif';
      ctx.textAlign = 'center';
      ctx.fillText('Waiting for 250 Hz ECG frames (Click Measure ECG or Dual)...', w / 2, h / 2);
      return;
    }

    let lo = Infinity, hi = -Infinity;
    for (let i = 0; i < buf.length; i++) {
      if (buf[i] < lo) lo = buf[i];
      if (buf[i] > hi) hi = buf[i];
    }
    const span = Math.max(250, hi - lo);
    const mid = (hi + lo) / 2;
    const pad = h * 0.14;

    ctx.beginPath();
    ctx.strokeStyle = state.isLiveBle ? '#10b981' : '#06b6d4';
    ctx.lineWidth = 2;
    ctx.lineJoin = 'round';
    for (let i = 0; i < buf.length; i++) {
      const x = (i / Math.max(1, ECG_BUF_MAX - 1)) * w;
      const y = h / 2 - ((buf[i] - mid) / (span / 2)) * (h / 2 - pad);
      if (i === 0) ctx.moveTo(x, y);
      else ctx.lineTo(x, y);
    }
    ctx.stroke();
  }

  function renderPpgGraph() {
    const canvas = $('ppgLiveCanvas');
    const ctx = syncCanvasSize(canvas);
    if (!ctx) return;
    const { width: w, height: h } = canvas;
    ctx.clearRect(0, 0, w, h);
    drawGrid(ctx, w, h, 36, 12);

    if (state.latestVitals.fingerOff) {
      ctx.fillStyle = '#f59e0b';
      ctx.font = 'bold 13px Inter, sans-serif';
      ctx.textAlign = 'center';
      ctx.fillText('NO FINGER DETECTED ON MAX30102', w / 2, h / 2);
      return;
    }

    const pts = state.ppgSamples;
    if (pts.length < 3) return;
    ctx.beginPath();
    ctx.strokeStyle = '#fb7185';
    ctx.lineWidth = 2.2;
    for (let i = 0; i < pts.length; i++) {
      const x = (i / Math.max(1, PPG_BUF_MAX - 1)) * w;
      const y = h * 0.84 - pts[i] * (h * 0.68);
      if (i === 0) ctx.moveTo(x, y);
      else ctx.lineTo(x, y);
    }
    ctx.stroke();
  }

  function renderPoincarePlot() {
    const canvas = $('poincareCanvas');
    const ctx = syncCanvasSize(canvas);
    if (!ctx) return;
    const { width: w, height: h } = canvas;
    ctx.clearRect(0, 0, w, h);

    const pad = 26;
    const plotW = w - pad * 2, plotH = h - pad * 2;
    ctx.strokeStyle = 'rgba(148, 163, 184, 0.25)';
    ctx.strokeRect(pad, pad, plotW, plotH);
    ctx.beginPath();
    ctx.setLineDash([4, 4]);
    ctx.moveTo(pad, h - pad);
    ctx.lineTo(w - pad, pad);
    ctx.stroke();
    ctx.setLineDash([]);

    const minRr = 350, maxRr = 1400;
    const mapX = (rr) => pad + ((Math.max(minRr, Math.min(maxRr, rr)) - minRr) / (maxRr - minRr)) * plotW;
    const mapY = (rr) => h - pad - ((Math.max(minRr, Math.min(maxRr, rr)) - minRr) / (maxRr - minRr)) * plotH;

    const rr = state.rrHistory;
    if ($('poincareCount')) $('poincareCount').textContent = `${rr.length} beats`;
    for (let i = 1; i < rr.length; i++) {
      const alpha = 0.25 + (i / rr.length) * 0.75;
      ctx.fillStyle = `rgba(34, 211, 238, ${alpha.toFixed(2)})`;
      ctx.beginPath();
      ctx.arc(mapX(rr[i - 1]), mapY(rr[i]), 4, 0, Math.PI * 2);
      ctx.fill();
    }
  }

  /* ── Triage & KPI Updates (Mandates 2.1, 2.3, 2.4) ────────────────────── */
  function computeBmi(heightCm, weightKg) {
    if (!(heightCm > 0 && weightKg > 0)) return null;
    const m = heightCm / 100.0;
    return Number((weightKg / (m * m)).toFixed(1));
  }

  function bmiBandFor(bmi) {
    if (bmi == null) return null;
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 23.0) return 'Normal';
    if (bmi < 25.0) return 'Overweight (South Asian)';
    return 'Obese (South Asian)';
  }

  function getPatientInputs() {
    const age = Number($('ptAge')?.value || 35);
    const heightRaw = Number($('ptHeight')?.value || 0);
    const weightRaw = Number($('ptWeight')?.value || 0);
    const heightCm = (heightRaw >= 40 && heightRaw <= 260) ? heightRaw : null;
    const weightKg = (weightRaw >= 2 && weightRaw <= 400) ? weightRaw : null;
    const bmi = computeBmi(heightCm, weightKg);
    const bmiBand = bmiBandFor(bmi);
    const problems = ($('ptProblems')?.value || '').trim();
    const flags = [...document.querySelectorAll('.vuln-chk:checked')].map(c => c.value);
    const symptoms = [...document.querySelectorAll('.sym-chk:checked')].map(c => c.value);
    const calSys = Number($('calSys')?.value || 0);
    const calDia = Number($('calDia')?.value || 0);
    const calSpo2Scale = Number($('calSpo2Scale')?.value ?? 1.0);
    const calSpo2Offset = Number($('calSpo2Offset')?.value ?? 0.0);
    return {
      name: ($('ptName')?.value || '').trim() || 'Anonymous',
      age, sex: $('ptSex')?.value || 'Female',
      heightCm, weightKg, bmi, bmiBand, problems,
      flags, symptoms, calSys, calDia, calSpo2Scale, calSpo2Offset,
    };
  }

  function refreshTriageAndKpis() {
    const v = state.latestVitals;
    const pt = getPatientInputs();
    const isDemo = !state.isLiveBle;

    const prov = $('provenanceBadge');
    const triProv = $('triageProvLbl');
    if (isDemo) {
      prov.className = 'pill pill-demo';
      prov.textContent = '● DEMO SIMULATION';
      triProv.className = 'pill pill-demo';
      triProv.textContent = 'DEMO ONLY';
    } else {
      prov.className = 'pill pill-live';
      prov.textContent = '● ESP32 MEASURED';
      triProv.className = 'pill pill-live';
      triProv.textContent = 'MEASURED BLE';
    }

    // Mandate 2.3: Missing or disconnected values MUST render as "—"
    const validHr = v.hr > 0 && !(v.leadOff && v.fingerOff) ? v.hr : 0;
    const rawSpo2 = v.spo2 > 0 && !v.fingerOff ? v.spo2 : 0;
    const spo2Cal = global.SSAIClinicalEngine.applySpo2Calibration(rawSpo2, pt.calSpo2Scale, pt.calSpo2Offset);
    const validSpo2 = spo2Cal.value;
    const validTemp = v.tempC > 25 ? v.tempC : 0;

    $('kpiHr').textContent = validHr > 0 ? `${validHr} bpm` : '—';
    $('kpiHrSub').textContent = v.ecgHr > 0 ? `ECG:${v.ecgHr} | PPG:${v.spo2Hr || '—'}` : (isDemo ? 'Simulated signal' : 'Awaiting pulse');
    $('kpiSpo2').textContent = validSpo2 > 0 ? `${validSpo2}%` : '—';
    $('kpiSpo2Sub').textContent = v.fingerOff
      ? 'Finger removed'
      : (spo2Cal.isCalibrated && validSpo2 > 0
          ? `Calibrated (raw ${spo2Cal.raw}%)`
          : 'Factory Maxim curve (uncalibrated)');
    $('kpiTemp').textContent = validTemp > 0 ? `${validTemp.toFixed(1)} °C` : '—';

    const calBadge = $('spo2CalibBadge');
    if (calBadge) {
      const hasCustomSpo2Cal = Math.abs(pt.calSpo2Scale - 1.0) > 1e-4 || Math.abs(pt.calSpo2Offset) > 1e-4;
      calBadge.textContent = hasCustomSpo2Cal ? 'User Offset Applied' : 'Factory Curve (Uncalibrated)';
      calBadge.className = `pill ${hasCustomSpo2Cal ? 'pill-live' : ''}`;
    }

    // Signal morphology & HRV
    const morph = global.SSAIClinicalEngine.analyzeMorphology(state.ecgSamples, 250, v.rrMs);
    const rhythm = global.SSAIClinicalEngine.classifyRhythm(state.rrHistory, state.ecgHrHistory, state.ppgHrHistory);
    const lowSqiWarn = morph.sqi > 0 && morph.noiseWarning && state.ecgSamples.length >= 120;
    const concNoise = v.dualConcordance === 2 || v.dualConcordance === 3;
    $('ecgSqiPill').textContent = morph.sqi > 0
      ? `SQI: ${morph.sqi}%${lowSqiWarn ? ' · HOLD STILL' : ''}`
      : 'SQI: —';
    $('ecgSqiPill').className = `pill ${lowSqiWarn ? 'pill-err' : (morph.sqi >= 75 ? 'pill-live' : '')}`;
    const noiseBanner = $('noiseWarningBanner');
    if (noiseBanner) {
      if (concNoise || lowSqiWarn) {
        noiseBanner.style.display = 'block';
        noiseBanner.textContent = v.dualConcordance === 2
          ? '⚠️ Electrical Motion / 50 Hz Noise Detected (ECG) — Hold still and check electrode leads'
          : (v.dualConcordance === 3
              ? '⚠️ Optical Motion Noise Detected (MAX30102 PPG) — Keep finger steady and shield bright light'
              : `⚠️ Low ECG Signal Quality (SQI ${morph.sqi}%, κ=${morph.kurtosis}) — Hold still before recording`);
      } else {
        noiseBanner.style.display = 'none';
      }
    }
    $('metQrs').textContent = morph.qrsWidthMs ? `${morph.qrsWidthMs} ms` : '—';
    $('metQtc').textContent = morph.qtcMs ? `${morph.qtcMs} ms` : '—';
    $('metPr').textContent = morph.prMs ? `${morph.prMs} ms` : '—';
    $('metSdnn').textContent = rhythm.sdnn ? `${rhythm.sdnn} ms` : '—';
    $('metRhythm').textContent = rhythm.rhythm;
    $('kpiRmssd').textContent = rhythm.rmssd ? `${rhythm.rmssd} ms` : '—';
    $('kpiConcordance').textContent = v.dualConcordance === 1
      ? 'Dual Conc: OK'
      : (v.dualConcordance === 2
          ? 'NOISE (ECG) — HOLD STILL'
          : (v.dualConcordance === 3
              ? 'NOISE (PPG) — HOLD STILL'
              : (v.dualConcordance === 4 ? 'Dual Conc: DIVERGENCE' : 'Concordance: —')));

    // Experimental calibrated PTT BP (strictly violet & requires calibration)
    const bp = global.SSAIClinicalEngine.estimateBpPtt({
      pttMs: v.pttMs,
      heartRate: validHr,
      age: pt.age,
      calibratedSys: pt.calSys || null,
      calibratedDia: pt.calDia || null,
    });
    if (bp.systolic && bp.diastolic) {
      $('kpiBp').textContent = `${bp.systolic}/${bp.diastolic} mmHg`;
      $('kpiBpSub').textContent = 'Calibrated trend · verify with cuff';
    } else {
      $('kpiBp').textContent = '—';
      $('kpiBpSub').textContent = 'Enter cuff calibration (mmHg)';
    }

    const bmiBadge = $('ptBmiBadge');
    if (bmiBadge) {
      bmiBadge.textContent = pt.bmi != null ? `BMI: ${pt.bmi} (${pt.bmiBand})` : 'BMI: —';
      bmiBadge.className = `pill ${pt.bmi != null && (pt.bmi >= 25 || pt.bmi < 18.5) ? 'pill-demo' : ''}`;
    }

    // Deterministic Risk Engine (Mandates 2.2, 2.5)
    const irregular = rhythm.severity === 'err' || (rhythm.rmssd > 80 && state.rrHistory.length >= 6);
    const res = global.SwasthyaRisk.assess({
      sample: {
        heartRateBpm: validHr,
        spo2Percent: validSpo2,
        temperatureC: validTemp,
        rrIntervalMs: v.rrMs || 0,
        rPeakDetected: v.rPeak !== undefined ? !!v.rPeak : true,
        ecgSignalQuality: morph.sqi > 0 ? morph.sqi / 100 : 0,
        estimatedGlucose: 0, // Excluded per safety invariant
        isDemo,
      },
      age: pt.age,
      flags: pt.flags,
      symptoms: pt.symptoms,
      rrIntervals: state.rrHistory.slice(),
      rhythmIrregular: irregular,
    });
    state.latestTriage = res;
    state.latestMorph = morph;
    state.latestRhythm = rhythm;
    state.latestBp = bp;

    const aiPill = $('aiContextPill');
    if (aiPill) {
      const hasBody = pt.heightCm || pt.weightKg;
      const hasProb = pt.problems.length > 0;
      aiPill.textContent = `Grounded: ${res.band} · ${hasBody ? `BMI ${pt.bmi ?? '—'}` : 'No BMI'} · ${hasProb ? 'History loaded' : 'No history'}`;
    }

    const banner = $('triageBanner');
    banner.className = `triage-card ${res.band}`;
    const langPack = I18N[state.lang] || I18N.en;
    $('triageBandText').textContent = langPack.bands[res.band] || res.bandLabel;
    $('triageActionText').textContent = res.recommendedAction;
    $('triageScoreText').textContent = `${res.score} / 100`;

    const rulesEl = $('triageRulesList');
    if (res.firedRules.length === 0) {
      rulesEl.innerHTML = '<div class="rule-item">No risk rules triggered for current inputs.</div>';
    } else {
      rulesEl.innerHTML = res.firedRules.map(r =>
        `<div class="rule-item"><strong>[${r.severity.toUpperCase()} +${r.points}] ${r.title}</strong><div style="color:var(--muted);margin-top:2px;">${r.detail}</div></div>`
      ).join('');
    }

    // BM25 Offline Guidelines
    const ruleIds = res.firedRules.map(r => r.id);
    const query = `${pt.symptoms.join(' ')} ${pt.problems} ${pt.bmi != null && pt.bmi >= 23 ? 'bmi' : ''} ${res.band} ${validSpo2 > 0 && validSpo2 < 95 ? 'spo2' : ''} ${validTemp >= 37.8 ? 'fever' : ''}`;
    const chunks = global.SSAIClinicalEngine.retrieveGuidelines(ruleIds, query, 3);
    $('guidelineCards').innerHTML = chunks.map(({ chunk, matchedRule }) =>
      `<div class="rule-item"><strong>${chunk.source} — ${chunk.title}</strong> ${matchedRule ? '<span class="pill pill-live" style="padding:1px 6px;font-size:0.62rem;">MATCHED RULE</span>' : ''}<div style="color:var(--muted);margin-top:3px;">${chunk.body}</div></div>`
    ).join('');

    updateEnvModules();
  }

  function answerClinicalQuestion(rawQ) {
    const out = $('aiChatAnswer');
    if (!out) return;
    const q = String(rawQ || '').trim();
    const pt = getPatientInputs();
    const v = state.latestVitals;
    const validHr = v.hr > 0 && !(v.leadOff && v.fingerOff) ? v.hr : 0;
    const spo2Cal = global.SSAIClinicalEngine.applySpo2Calibration(
      v.spo2 > 0 && !v.fingerOff ? v.spo2 : 0, pt.calSpo2Scale, pt.calSpo2Offset
    );
    const validSpo2 = spo2Cal.value;
    const validTemp = v.tempC > 25 ? v.tempC : 0;
    const bp = state.latestBp || { systolic: 0, diastolic: 0 };
    const morph = state.latestMorph || { sqi: 0 };
    const rhythm = state.latestRhythm || { rhythm: 'Unknown' };
    const t = state.latestTriage || { band: 'GREEN', score: 0, firedRules: [], recommendedAction: '' };

    const lines = [];
    lines.push(`📋 Profile: ${pt.name} (${pt.age}y ${pt.sex})` +
      (pt.heightCm ? `, ${pt.heightCm} cm` : '') +
      (pt.weightKg ? `, ${pt.weightKg} kg` : '') +
      (pt.bmi != null ? ` · BMI ${pt.bmi} (${pt.bmiBand})` : '') +
      (pt.flags.length ? ` · Risks: ${pt.flags.join(', ')}` : ''));
    if (pt.problems) lines.push(`📝 Reported Problem/History: ${pt.problems}`);
    lines.push(`🩺 Current Readings (${state.isLiveBle ? 'MEASURED BLE' : 'DEMO SIMULATION'}): ` +
      `HR ${validHr > 0 ? validHr + ' bpm' : '—'}, ` +
      `SpO₂ ${validSpo2 > 0 ? validSpo2 + '%' : '—'}, ` +
      `Temp ${validTemp > 0 ? validTemp.toFixed(1) + '°C' : '—'}, ` +
      `BP ${bp.systolic && bp.diastolic ? bp.systolic + '/' + bp.diastolic + ' mmHg (cal trend)' : '—'}, ` +
      `ECG ${morph.sqi > 0 ? rhythm.rhythm + ' (SQI ' + morph.sqi + '%)' : '—'}.`);
    lines.push(`⚖️ Deterministic Triage: ${t.band} (${t.score}/100) — ${t.recommendedAction}`);
    if (t.firedRules.length) {
      lines.push(`🔎 Active Rule Findings:\n` + t.firedRules.map(r => `  • [${r.severity.toUpperCase()}] ${r.title}: ${r.detail}`).join('\n'));
    }
    const ruleIds = t.firedRules.map(r => r.id);
    const chunks = global.SSAIClinicalEngine.retrieveGuidelines(
      ruleIds, `${q} ${pt.problems} ${pt.symptoms.join(' ')} ${pt.bmi != null && pt.bmi >= 23 ? 'bmi' : ''}`, 2
    );
    if (chunks.length) {
      lines.push(`📚 Relevant Field Guidance:\n` + chunks.map(({ chunk }) => `  • ${chunk.title} (${chunk.source}): ${chunk.body}`).join('\n'));
    }
    lines.push('⚠️ Screening aid only, not a medical diagnosis. Missing sensors show as — and never count as normal.');
    out.textContent = lines.join('\n\n');
    out.style.display = 'block';
  }

  /* ── Edge AI Tab ───────────────────────────────────────────────────────── */
  function runAiAnalysis(profile) {
    const benchmarks = global.SSAIClinicalEngine.buildSyntheticAiBenchmarks();
    let samples;
    if (profile === 'live') {
      samples = state.ecgSamples.length >= 32
        ? state.ecgSamples.slice()
        : benchmarks.nsr.samples;
    } else {
      samples = benchmarks[profile].samples;
    }
    const evalRes = global.SSAIClinicalEngine.evaluateEdgeAi(samples);
    $('aiMseVal').textContent = evalRes.mse.toFixed(4);
    $('aiStatusVal').textContent = evalRes.isAnomaly ? '⚠️ ATYPICAL MORPHOLOGY' : '✓ NORMAL SINUS PATTERN';
    $('aiStatusVal').style.color = evalRes.isAnomaly ? 'var(--amber)' : 'var(--teal)';
    $('aiAdvisoryTxt').textContent = evalRes.advisoryMessage;
    $('aiLatencyVal').textContent = `${evalRes.latencyMs} ms`;

    // Render Input vs Reconstructed
    const c1 = $('aiReconCanvas');
    const ctx1 = syncCanvasSize(c1);
    if (ctx1) {
      const { width: w, height: h } = c1;
      ctx1.clearRect(0, 0, w, h);
      drawGrid(ctx1, w, h, 40, 10);
      const drawSeries = (arr, color, dash) => {
        let lo = Math.min(...arr), hi = Math.max(...arr);
        const span = Math.max(1, hi - lo), mid = (hi + lo) / 2;
        ctx1.save();
        ctx1.setLineDash(dash);
        ctx1.strokeStyle = color;
        ctx1.lineWidth = 2;
        ctx1.beginPath();
        arr.forEach((v, i) => {
          const x = (i / (arr.length - 1)) * w;
          const y = h / 2 - ((v - mid) / (span / 2)) * (h * 0.36);
          if (i === 0) ctx1.moveTo(x, y); else ctx1.lineTo(x, y);
        });
        ctx1.stroke();
        ctx1.restore();
      };
      drawSeries(evalRes.inputNormalized, '#06b6d4', []);
      drawSeries(evalRes.reconstructed, '#f59e0b', [6, 4]);
    }

    // Render Residual Bar Chart
    const c2 = $('aiResidualCanvas');
    const ctx2 = syncCanvasSize(c2);
    if (ctx2) {
      const { width: w, height: h } = c2;
      ctx2.clearRect(0, 0, w, h);
      drawGrid(ctx2, w, h, 40, 10);
      const res = evalRes.perSampleResidual;
      const maxR = Math.max(0.25, ...res);
      const barW = Math.max(2, w / res.length);
      res.forEach((v, i) => {
        const bh = (v / maxR) * (h * 0.85);
        ctx2.fillStyle = v > global.SSAIClinicalEngine.AI_THRESHOLD ? '#ef4444' : '#10b981';
        ctx2.fillRect(i * barW, h - bh, Math.max(1, barW - 1), bh);
      });
    }
  }

  /* ── Environment Guardians (Heat, Air, Flood) ──────────────────────────── */
  function updateEnvModules() {
    const heatC = Number($('envHeatC')?.value || 39.5);
    const coreC = Number($('envCoreC')?.value || 37.4);
    const baseHr = Number($('envBaseHr')?.value || 72);
    const aqi = Number($('envAqi')?.value || 185);
    const respRate = Number($('envRespRate')?.value || 18);
    const rainMm = Number($('envRainMm')?.value || 0);
    const windKmh = Number($('envWindKmh')?.value || 14);
    const baroDelta = Number($('envBaroDelta')?.value || 0);
    const pt = getPatientInputs();
    const curHr = state.latestVitals.hr > 40 ? state.latestVitals.hr : 0;
    const curSpo2 = state.latestVitals.spo2 > 50 ? state.latestVitals.spo2 : 0;

    if (curHr > 40 && coreC > 30) {
      const psi = global.SSAIClinicalEngine.calculateMoranPsi({
        currentHr: curHr, restingBaselineHr: baseHr, coreTempC: coreC, ambientTempC: heatC,
      });
      $('psiBadge').textContent = `PSI: ${psi.band}`;
      $('psiBadge').className = `pill ${psi.psiScore >= 8 ? 'pill-err' : (psi.psiScore >= 6 ? 'pill-demo' : 'pill-live')}`;
      $('psiScoreLbl').textContent = `${psi.psiScore.toFixed(1)} / 10`;
      $('psiBarFill').style.width = `${Math.round(psi.psiScore * 10)}%`;
      $('psiBarFill').style.background = psi.psiScore >= 8 ? 'var(--red)' : (psi.psiScore >= 6 ? 'var(--amber)' : 'var(--teal)');
      $('psiDescTxt').textContent = `${psi.loadDescription} · ${psi.autonomicTone} · ${psi.hydrationStatus}`;
    } else {
      $('psiBadge').textContent = 'HEAT MONITOR';
      $('psiBadge').className = 'pill';
      $('psiScoreLbl').textContent = '— / 10';
      $('psiBarFill').style.width = '0%';
      $('psiDescTxt').textContent = 'Awaiting measured heart rate & core temperature for Moran PSI.';
    }

    const cdi = global.SSAIClinicalEngine.calculateAirCdi({
      aqi, spo2: curSpo2 > 0 ? curSpo2 : 98, hr: curHr > 0 ? curHr : 75, respRate, vulnerable: pt.flags.length > 0,
    });
    $('cdiBadge').textContent = `CDI: ${cdi.cdi} (${cdi.label})`;
    $('cdiBadge').className = `pill ${cdi.severity === 'err' ? 'pill-err' : (cdi.severity === 'warn' ? 'pill-demo' : 'pill-live')}`;
    $('cdiGuidance').textContent = cdi.guidance;

    const hazards = global.SSAIClinicalEngine.assessDisasterHazards({
      apparentTempC: heatC, aqi, rainMm, windKmh, baroDeltaHpa: baroDelta, vulnerable: pt.flags.length > 0,
    });
    const worst = hazards.some(a => a.severity === 'RED') ? 'RED' : (hazards.some(a => a.severity === 'YELLOW') ? 'YELLOW' : 'GREEN');
    $('disasterImdBadge').textContent = `IMD: ${worst}`;
    $('disasterImdBadge').className = `pill ${worst === 'RED' ? 'pill-err' : (worst === 'YELLOW' ? 'pill-demo' : 'pill-live')}`;
    $('disasterAlertsContainer').innerHTML = hazards.map(h =>
      `<div class="rule-item"><strong>[${h.severity}] ${h.type}: ${h.title}</strong><ul style="margin:4px 0 0 18px;color:var(--muted);">${h.actions.map(a => `<li>${a}</li>`).join('')}</ul></div>`
    ).join('');
  }

  /* ── Overnight Sleep Chart & Analysis ──────────────────────────────────── */
  let currentSleepSeries = [];
  function refreshSleepTab() {
    const profile = $('sleepProfileSelect')?.value || 'normal';
    currentSleepSeries = global.SSAIClinicalEngine.generateSyntheticOvernightSeries(profile, Number($('envBaseHr')?.value || 74));
    const rep = global.SSAIClinicalEngine.analyzeOvernightSeries(currentSleepSeries, Number($('envBaseHr')?.value || 74));
    if (!rep) return;

    $('sleepDipVal').textContent = `${rep.dipPercent}%`;
    $('sleepDipCat').textContent = rep.dipCategory;
    $('sleepOdiVal').textContent = `${rep.odiScore} /hr`;
    $('sleepOdiSev').textContent = rep.odiSeverity;
    $('sleepLowestSpo2').textContent = `${rep.lowestSpo2}%`;
    $('sleepHypoxiaMins').textContent = `Time <90%: ${rep.hypoxiaMins} min`;
    $('sleepVerdictTxt').textContent = `${rep.verdict} (Synthetic Overnight Demo Trace)`;
    $('sleepEventsList').innerHTML = rep.events.length
      ? rep.events.slice(0, 8).map(e => `<div class="rule-item"><strong>[${e.time}] ${e.title}</strong> — SpO₂ nadir ${e.value}%</div>`).join('')
      : '<div class="rule-item">No desaturation events >=3% flagged during overnight trace.</div>';

    const c = $('sleepChartCanvas');
    const ctx = syncCanvasSize(c);
    if (!ctx) return;
    const { width: w, height: h } = c;
    ctx.clearRect(0, 0, w, h);
    drawGrid(ctx, w, h, 48, 12);

    const drawLine = (vals, minV, maxV, color) => {
      ctx.beginPath();
      ctx.strokeStyle = color;
      ctx.lineWidth = 2;
      vals.forEach((v, i) => {
        const x = (i / Math.max(1, vals.length - 1)) * w;
        const y = h - 18 - ((v - minV) / Math.max(1, maxV - minV)) * (h - 36);
        if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
      });
      ctx.stroke();
    };
    drawLine(currentSleepSeries.map(p => p.spo2), 80, 100, '#06b6d4');
    drawLine(currentSleepSeries.map(p => p.heartRate), 40, 120, '#fb7185');
    ctx.fillStyle = '#94a3b8';
    ctx.font = '11px Inter, sans-serif';
    ctx.fillText('Cyan: SpO₂ (80-100%)   |   Coral: Heart Rate (40-120 bpm)', 12, 16);
  }

  /* ── Local English Storage (Mandates 2.1 & 2.2) ────────────────────────── */
  function loadRecords() {
    try { return JSON.parse(localStorage.getItem(STORAGE_KEY) || '[]'); } catch (_) { return []; }
  }

  function renderRecords() {
    const list = loadRecords();
    const el = $('savedRecordsList');
    if (!el) return;
    if (!list.length) {
      el.innerHTML = '<div class="rule-item">No screenings saved yet. Use "Save Screening Record" on Tab 1.</div>';
      return;
    }
    el.innerHTML = list.map(r => `
      <div class="record-row ${r.band}">
        <div>
          <strong>${r.patientName}</strong> (${r.ageYears}y ${r.sex}${r.bmi != null ? ` · BMI ${r.bmi}` : ''}) · <span style="font-family:var(--mono);">${r.band} (${r.score}/100)</span>
          <div style="font-size:0.75rem;color:var(--muted);">${new Date(r.timestamp).toLocaleString()} · ${r.isDemo ? 'DEMO SIMULATION' : 'MEASURED BLE'}${r.problems ? ` · ${r.problems}` : ''}</div>
        </div>
        <div style="font-family:var(--mono);font-size:0.82rem;">
          HR: <b>${r.heartRate || '—'}</b> · SpO₂: <b>${r.spo2 || '—'}%</b> · Temp: <b>${r.temperatureC ? r.temperatureC.toFixed(1) : '—'}°C</b>
        </div>
      </div>`).join('');
  }

  function saveCurrentRecord() {
    const pt = getPatientInputs();
    const v = state.latestVitals;
    const t = state.latestTriage || { band: 'GREEN', score: 0, firedRules: [] };
    // Mandate 2.1: immutable isDemo cannot be downgraded when not connected over real BLE
    const isDemo = !state.isLiveBle;
    const rec = {
      id: `ssai_${Date.now()}`,
      timestamp: new Date().toISOString(),
      patientName: pt.name,
      ageYears: pt.age,
      sex: pt.sex,
      heightCm: pt.heightCm,
      weightKg: pt.weightKg,
      bmi: pt.bmi,
      problems: pt.problems || null,
      vulnerabilityFlags: pt.flags,
      symptoms: pt.symptoms,
      heartRate: v.hr > 0 ? v.hr : null,
      spo2: v.spo2 > 0 ? global.SSAIClinicalEngine.applySpo2Calibration(v.spo2, pt.calSpo2Scale, pt.calSpo2Offset).value : null,
      spo2Raw: v.spo2 > 0 ? v.spo2 : null,
      temperatureC: v.tempC > 25 ? v.tempC : null,
      band: t.band,
      score: t.score,
      firedRules: t.firedRules.map(r => r.id),
      isDemo,
    };
    const arr = loadRecords();
    arr.unshift(rec);
    localStorage.setItem(STORAGE_KEY, JSON.stringify(arr.slice(0, 100)));
    renderRecords();
    $('saveMsg').textContent = `Saved (${isDemo ? 'DEMO' : 'MEASURED'}, English schema)`;
    setTimeout(() => { if ($('saveMsg')) $('saveMsg').textContent = ''; }, 3000);
  }

  function downloadBlob(filename, mime, content) {
    const a = document.createElement('a');
    a.href = URL.createObjectURL(new Blob([content], { type: mime }));
    a.download = filename;
    a.click();
  }

  /* ── Web Speech Audio Coach ────────────────────────────────────────────── */
  function speakGuidance() {
    if (typeof speechSynthesis === 'undefined') return;
    const t = state.latestTriage;
    const msg = t
      ? `Triage level ${t.band}, score ${t.score} out of 100. ${t.recommendedAction}`
      : 'SwasthyaSetu screening ready. Select a sensor mode to begin.';
    const utt = new SpeechSynthesisUtterance(msg);
    utt.lang = state.lang === 'hi' ? 'hi-IN' : (state.lang === 'bn' ? 'bn-IN' : 'en-IN');
    speechSynthesis.cancel();
    speechSynthesis.speak(utt);
  }

  /* ── Language Switcher (UI Labels Only — Storage Stays English) ────────── */
  function applyLanguage(lang) {
    state.lang = I18N[lang] ? lang : 'en';
    const pack = I18N[state.lang];
    document.querySelectorAll('[data-i18n]').forEach(el => {
      const k = el.getAttribute('data-i18n');
      if (pack[k]) el.textContent = pack[k];
    });
    refreshTriageAndKpis();
  }

  /* ── Raw 250 Hz Capture Logger & Local Calibration Profile ─────────────── */
  const CALIB_KEY = 'ssai_calib_v1';
  const MAX_RAW_CAPTURE_SAMPLES = 30000;

  function loadCalibProfile() {
    try {
      const c = JSON.parse(localStorage.getItem(CALIB_KEY) || '{}');
      if (c && typeof c.spo2Scale === 'number' && $('calSpo2Scale')) $('calSpo2Scale').value = String(c.spo2Scale.toFixed(2));
      if (c && typeof c.spo2Offset === 'number' && $('calSpo2Offset')) $('calSpo2Offset').value = String(c.spo2Offset);
      if (c && c.calSys && $('calSys')) $('calSys').value = String(c.calSys);
      if (c && c.calDia && $('calDia')) $('calDia').value = String(c.calDia);
      if (c && c.ptHeight && $('ptHeight')) $('ptHeight').value = String(c.ptHeight);
      if (c && c.ptWeight && $('ptWeight')) $('ptWeight').value = String(c.ptWeight);
      if (c && c.ptProblems && $('ptProblems')) $('ptProblems').value = String(c.ptProblems);
      if (c && c.ptName && $('ptName')) $('ptName').value = String(c.ptName);
      if (c && c.ptAge && $('ptAge')) $('ptAge').value = String(c.ptAge);
      if (c && c.ptSex && $('ptSex')) $('ptSex').value = String(c.ptSex);
    } catch (_) {}
  }

  function saveCalibProfile() {
    const pt = getPatientInputs();
    localStorage.setItem(CALIB_KEY, JSON.stringify({
      spo2Scale: pt.calSpo2Scale,
      spo2Offset: pt.calSpo2Offset,
      calSys: pt.calSys || null,
      calDia: pt.calDia || null,
      ptName: pt.name,
      ptAge: pt.age,
      ptSex: pt.sex,
      ptHeight: pt.heightCm,
      ptWeight: pt.weightKg,
      ptProblems: pt.problems,
    }));
  }

  function stopAndDownloadRawCsv() {
    state.rawCapturing = false;
    const btn = $('btnRecordRawCsv');
    if (btn) {
      btn.textContent = '⏺ Record 250 Hz CSV';
      btn.classList.remove('btn-danger');
    }
    if (!state.rawCaptureRows.length) return;
    const csv = global.SSAIClinicalEngine.formatRawCaptureCsv(state.rawCaptureRows);
    const stamp = new Date().toISOString().replace(/[:.]/g, '-').slice(0, 19);
    downloadBlob(`swasthyasetu_raw_250hz_${stamp}.csv`, 'text/csv', csv);
  }

  function pushRawCaptureSamples(samples, ppgVal, isDemo) {
    if (!state.rawCapturing || !samples || !samples.length) return;
    const v = state.latestVitals;
    const baseIdx = state.rawCaptureRows.length;
    const morphSqi = v.quality || 0;
    for (let i = 0; i < samples.length; i++) {
      if (state.rawCaptureRows.length >= MAX_RAW_CAPTURE_SAMPLES) {
        stopAndDownloadRawCsv();
        return;
      }
      const idx = baseIdx + i;
      state.rawCaptureRows.push({
        idx,
        tMs: state.rawCaptureStartMs + idx * 4,
        ecg: samples[i],
        ppg: typeof ppgVal === 'number' ? Number(ppgVal.toFixed(4)) : '',
        hr: v.hr > 0 ? v.hr : 0,
        spo2: v.spo2 > 0 ? v.spo2 : 0,
        pttMs: v.pttMs > 0 ? v.pttMs : 0,
        sqi: morphSqi,
        isDemo: isDemo ? 'true' : 'false',
      });
    }
    const btn = $('btnRecordRawCsv');
    if (btn) btn.textContent = `⏹ Stop & Save CSV (${state.rawCaptureRows.length})`;
  }

  /* ── Bootstrap Application ─────────────────────────────────────────────── */
  function init() {
    loadCalibProfile();
    // 1. Initialize OLED Twin + 250 Hz Simulator Engine
    const oledTwin = new global.SSAIOledTwin.OledTwinEngine({
      canvas: $('oledCanvas2D'),
      fastBoot: true,
      onBootComplete: () => {
        if (!state.isLiveBle && oledTwin.sysState === global.SSAIOledTwin.SYS_IDLE && !oledTwin.chargerConnected) {
          oledTwin.startMode(global.SSAIOledTwin.MEASURE_DUAL, 0);
        }
      },
      onSampleBatch: ({ ecgSamples, ppgValue, rPeakFired, rrMs }) => {
        if (state.isLiveBle) return;
        for (let i = 0; i < ecgSamples.length; i++) state.ecgSamples.push(ecgSamples[i]);
        if (state.ecgSamples.length > ECG_BUF_MAX) state.ecgSamples.splice(0, state.ecgSamples.length - ECG_BUF_MAX);
        state.ppgSamples.push(ppgValue);
        if (state.ppgSamples.length > PPG_BUF_MAX) state.ppgSamples.shift();
        if (rPeakFired && rrMs >= 300 && rrMs <= 2500) {
          state.rrHistory.push(rrMs);
          if (state.rrHistory.length > 60) state.rrHistory.shift();
        }
        pushRawCaptureSamples(ecgSamples, ppgValue, true);
      },
      onTelemetry: (pkt) => {
        if (state.isLiveBle) return;
        state.latestVitals = { ...state.latestVitals, ...pkt, isDemo: true };
        if (pkt.ecgHr > 0) { state.ecgHrHistory.push(pkt.ecgHr); if (state.ecgHrHistory.length > 20) state.ecgHrHistory.shift(); }
        if (pkt.spo2Hr > 0) { state.ppgHrHistory.push(pkt.spo2Hr); if (state.ppgHrHistory.length > 20) state.ppgHrHistory.shift(); }
        refreshTriageAndKpis();
      },
      onStateChange: (snap) => {
        $('simBtnFinger').textContent = `Finger: ${snap.fingerPresent ? 'ON' : 'OFF'}`;
        $('simBtnFinger').classList.toggle('active', snap.fingerPresent);
        $('simBtnLeads').textContent = `ECG Leads: ${snap.leadOff ? 'OFF' : 'OK'}`;
        $('simBtnLeads').classList.toggle('active', !snap.leadOff);
        $('simBtnCharger').textContent = `USB Charger: ${snap.chargerConnected ? 'PLUGGED (LOCK)' : 'UNPLUGGED'}`;
        $('simBtnCharger').classList.toggle('btn-danger', snap.chargerConnected);
        if ($('simBtnMlx')) {
          $('simBtnMlx').textContent = `IR Temp: ${snap.mlxFound ? 'FITTED' : 'NOT FITTED'}`;
          $('simBtnMlx').classList.toggle('active', !!snap.mlxFound);
        }
      },
    });
    oledTwin.startLoop();

    // 2. Initialize Interactive 3D Hardware Viewer
    const viewer3d = new global.SSAIHardware3D.Hardware3DViewer({
      container: $('hw3dStage'),
      oledTwin,
      onSelectPart: (info) => {
        state.selectedPart = info;
        const box = $('partInspector');
        if (!box) return;
        box.innerHTML = `
          <h4>${info.name}</h4>
          <div class="inspector-meta">${info.bus}<br>${info.pins}</div>
          <p style="margin-bottom:8px;color:var(--muted);">${info.role}</p>
          <button class="btn btn-sm btn-primary" id="btnInspectorAction" type="button">${info.actionLabel}</button>`;
        $('btnInspectorAction').addEventListener('click', () => triggerPartAction(info.actionType));
      },
    });

    function triggerPartAction(type) {
      if (type === 'reboot') oledTwin.reboot();
      else if (type === 'nextPage') oledTwin.pressButton('btn2');
      else if (type === 'toggleLeads') { oledTwin.leadOff = !oledTwin.leadOff; oledTwin._emitState(); }
      else if (type === 'toggleFinger') { oledTwin.fingerPresent = !oledTwin.fingerPresent; oledTwin._emitState(); }
      else if (type === 'toggleCharger') oledTwin.setChargerConnected(!oledTwin.chargerConnected);
      else if (type === 'toggleMlx') { oledTwin.mlxFound = !oledTwin.mlxFound; oledTwin._emitState(); }
      else if (type === 'startTemp') oledTwin.startMode(global.SSAIOledTwin.MEASURE_TEMP, 5000);
      else if (type === 'pressBtn1') oledTwin.pressButton('btn1');
      else if (type === 'pressBtn2') oledTwin.pressButton('btn2');
      else if (type === 'pressBtn3') oledTwin.pressButton('btn3');
      else if (type === 'pressBtn4') oledTwin.pressButton('btn4');
    }
    if ($('btnInspectorAction')) {
      $('btnInspectorAction').addEventListener('click', () => oledTwin.pressButton('btn2'));
    }

    // 3. Web Bluetooth Client wired to BOTH live graphs & 3D OLED mirror
    const bleClient = new global.SSAIBle.SSAIBluetoothClient({
      onStatus: (st, meta) => {
        const b = $('bleConnBadge');
        b.textContent = meta.deviceName ? `BLE: ${st} (${meta.deviceName})` : `BLE: ${st}`;
        b.className = `pill ${st === 'CONNECTED' ? 'pill-live' : (st === 'PAIRING' || st === 'CONNECTING' ? 'pill-demo' : '')}`;
        $('btnBleConnect').textContent = st === 'CONNECTED' ? 'Disconnect ESP32' : 'Connect ESP32';
        if (st === 'CONNECTED') {
          state.isLiveBle = true;
          state.ecgSamples = [];
          state.ppgSamples = [];
          state.rrHistory = [];
          state.ecgHrHistory = [];
          state.ppgHrHistory = [];
          state.rawCaptureRows = [];
          state.latestVitals = {
            hr: 0, ecgHr: 0, spo2Hr: 0, spo2: 0, tempC: 0,
            rrMs: 0, quality: 0, pttMs: 0, battery: 0,
            fingerOff: false, leadOff: false, chargerPlugged: false,
            dualConcordance: 0, isDemo: false,
          };
          oledTwin.setBleStatus(true, true);
          refreshTriageAndKpis();
        }
      },
      onTelemetry: (pkt) => {
        oledTwin.ingestExternalTelemetry(pkt);
        state.latestVitals = { ...state.latestVitals, ...pkt, isDemo: false };
        if (pkt.rrMs >= 300 && pkt.rrMs <= 2500 && state.rrHistory[state.rrHistory.length - 1] !== pkt.rrMs) {
          state.rrHistory.push(pkt.rrMs);
          if (state.rrHistory.length > 60) state.rrHistory.shift();
        }
        refreshTriageAndKpis();
      },
      onStatusFrame: (st) => {
        oledTwin.ingestExternalStatus(st);
        state.latestVitals = {
          ...state.latestVitals,
          mlxFound: st.mlxFound,
          chargerPlugged: st.chargerPlugged,
          dualConcordance: st.dualConcordance,
          ecgHr: st.ecgHr,
          spo2Hr: st.spo2Hr,
        };
        if (st.ecgHr > 0) { state.ecgHrHistory.push(st.ecgHr); if (state.ecgHrHistory.length > 20) state.ecgHrHistory.shift(); }
        if (st.spo2Hr > 0) { state.ppgHrHistory.push(st.spo2Hr); if (state.ppgHrHistory.length > 20) state.ppgHrHistory.shift(); }
        refreshTriageAndKpis();
      },
      onWaveform: (frame) => {
        oledTwin.pushExternalEcgSamples(frame.samples);
        for (const s of frame.samples) state.ecgSamples.push(s);
        if (state.ecgSamples.length > ECG_BUF_MAX) state.ecgSamples.splice(0, state.ecgSamples.length - ECG_BUF_MAX);
        pushRawCaptureSamples(frame.samples, state.ppgSamples[state.ppgSamples.length - 1] ?? '', false);
      },
      onDisconnect: () => {
        state.isLiveBle = false;
        oledTwin.setBleStatus(false, false);
        refreshTriageAndKpis();
      },
    });

    $('btnBleConnect').addEventListener('click', async () => {
      if (bleClient.connected) {
        await bleClient.disconnect();
        return;
      }
      try {
        await bleClient.connect();
        await bleClient.sendCommand(global.SSAIBle.OPCODE.DUAL, 0);
      } catch (err) {
        alert(`Web Bluetooth notice: ${err.message}`);
      }
    });

    // Mode Buttons (work on real ESP32 via BLE OR simulated hardware twin)
    const MODE_MAP = {
      spo2: { fw: global.SSAIOledTwin.MEASURE_SPO2, op: global.SSAIBle.OPCODE.SPO2, sec: 30 },
      ecg:  { fw: global.SSAIOledTwin.MEASURE_ECG,  op: global.SSAIBle.OPCODE.ECG,  sec: 30 },
      temp: { fw: global.SSAIOledTwin.MEASURE_TEMP, op: global.SSAIBle.OPCODE.TEMP, sec: 5 },
      dual: { fw: global.SSAIOledTwin.MEASURE_DUAL, op: global.SSAIBle.OPCODE.DUAL, sec: 0 },
      idle: { fw: global.SSAIOledTwin.SYS_IDLE,     op: global.SSAIBle.OPCODE.IDLE, sec: 0 },
    };
    document.querySelectorAll('.cmd-mode').forEach(btn => {
      btn.addEventListener('click', async () => {
        const m = MODE_MAP[btn.dataset.mode];
        if (!m) return;
        if (state.isLiveBle && bleClient.connected) {
          await bleClient.sendCommand(m.op, m.sec);
        } else {
          if (m.fw === global.SSAIOledTwin.SYS_IDLE) oledTwin.finishMeasurement(true);
          else oledTwin.startMode(m.fw, m.sec * 1000);
        }
      });
    });

    // 3D Stage & OLED Buttons
    $('chkAutoRotate').addEventListener('change', (e) => viewer3d.setAutoRotate(e.target.checked));
    document.querySelectorAll('.cam-preset').forEach(btn => {
      btn.addEventListener('click', () => viewer3d.setCameraPreset(btn.dataset.preset));
    });
    $('btnToggleXray').addEventListener('click', () => {
      viewer3d.setXray(!viewer3d.xrayMode);
      $('btnToggleXray').classList.toggle('active', viewer3d.xrayMode);
    });
    $('explodeSlider').addEventListener('input', (e) => {
      const val = Number(e.target.value);
      $('explodeValLbl').textContent = `${val}%`;
      viewer3d.setExplode(val / 100);
    });

    $('hwBtn1').addEventListener('click', () => { oledTwin.pressButton('btn1'); viewer3d._animateTouchPress('touch1'); });
    $('hwBtn2').addEventListener('click', () => { oledTwin.pressButton('btn2'); viewer3d._animateTouchPress('touch2'); });
    $('hwBtn3').addEventListener('click', () => { oledTwin.pressButton('btn3'); viewer3d._animateTouchPress('touch3'); });
    $('hwBtn4').addEventListener('click', () => { oledTwin.pressButton('btn4'); viewer3d._animateTouchPress('touch4'); });
    $('hwBtnReboot').addEventListener('click', () => oledTwin.reboot());
    $('hwBtnAudio').addEventListener('click', () => {
      const next = !oledTwin.audioEnabled;
      oledTwin.enableAudio(next);
      $('hwBtnAudio').textContent = next ? '🔊 Buzzer ON' : '🔊 Buzzer Off';
      $('hwBtnAudio').classList.toggle('active', next);
    });

    $('simBtnFinger').addEventListener('click', () => { oledTwin.fingerPresent = !oledTwin.fingerPresent; oledTwin._emitState(); });
    $('simBtnLeads').addEventListener('click', () => { oledTwin.leadOff = !oledTwin.leadOff; oledTwin._emitState(); });
    $('simBtnCharger').addEventListener('click', () => oledTwin.setChargerConnected(!oledTwin.chargerConnected));
    if ($('simBtnMlx')) {
      $('simBtnMlx').addEventListener('click', () => { oledTwin.mlxFound = !oledTwin.mlxFound; oledTwin._emitState(); refreshTriageAndKpis(); });
    }

    $('demoScenarioSelect').addEventListener('change', (e) => {
      const s = e.target.value;
      if (s === 'nsr') { oledTwin.ecgProfile = 'nsr'; oledTwin.targetHr = 74; oledTwin.targetSpo2 = 98; oledTwin.bodyTemp = 36.8; }
      else if (s === 'feverTachy') { oledTwin.ecgProfile = 'nsr'; oledTwin.targetHr = 118; oledTwin.targetSpo2 = 92; oledTwin.bodyTemp = 39.2; }
      else if (s === 'pvc') { oledTwin.ecgProfile = 'pvc'; oledTwin.targetHr = 78; oledTwin.targetSpo2 = 97; oledTwin.bodyTemp = 36.8; }
      else if (s === 'afib') { oledTwin.ecgProfile = 'afib'; oledTwin.targetHr = 104; oledTwin.targetSpo2 = 95; oledTwin.bodyTemp = 37.0; }
      else if (s === 'hypoxia') { oledTwin.ecgProfile = 'nsr'; oledTwin.targetHr = 98; oledTwin.targetSpo2 = 87; oledTwin.bodyTemp = 37.1; }
      else if (s === 'mains50') { oledTwin.ecgProfile = 'mains50'; oledTwin.targetHr = 76; oledTwin.targetSpo2 = 97; oledTwin.bodyTemp = 36.7; }
      oledTwin.startMode(global.SSAIOledTwin.MEASURE_DUAL, 0);
    });

    // Tabs Navigation
    document.querySelectorAll('.tab-btn').forEach(btn => {
      btn.addEventListener('click', () => {
        document.querySelectorAll('.tab-btn').forEach(b => b.classList.remove('active'));
        document.querySelectorAll('.tab-panel').forEach(p => p.classList.remove('active'));
        btn.classList.add('active');
        const panel = $(`tab-${btn.dataset.tab}`);
        if (panel) panel.classList.add('active');
        if (btn.dataset.tab === 'screening') viewer3d.resize();
        if (btn.dataset.tab === 'edgeai') runAiAnalysis('nsr');
        if (btn.dataset.tab === 'env') updateEnvModules();
        if (btn.dataset.tab === 'sleep') refreshSleepTab();
        if (btn.dataset.tab === 'records') renderRecords();
      });
    });

    // Forms & Triage Inputs
    document.querySelectorAll('#ptName, #ptAge, #ptSex, #ptHeight, #ptWeight, #ptProblems, #calSys, #calDia, #calSpo2Scale, #calSpo2Offset, .vuln-chk, .sym-chk').forEach(el => {
      el.addEventListener('change', () => { saveCalibProfile(); refreshTriageAndKpis(); });
      el.addEventListener('input', () => { saveCalibProfile(); refreshTriageAndKpis(); });
    });
    if ($('btnAskClinicalAi')) {
      $('btnAskClinicalAi').addEventListener('click', () => answerClinicalQuestion($('aiChatQuestion')?.value));
    }
    if ($('aiChatQuestion')) {
      $('aiChatQuestion').addEventListener('keydown', (e) => {
        if (e.key === 'Enter') {
          e.preventDefault();
          answerClinicalQuestion($('aiChatQuestion').value);
        }
      });
    }
    if ($('btnResetCalib')) {
      $('btnResetCalib').addEventListener('click', () => {
        if ($('calSpo2Scale')) $('calSpo2Scale').value = '1.00';
        if ($('calSpo2Offset')) $('calSpo2Offset').value = '0';
        if ($('calSys')) $('calSys').value = '';
        if ($('calDia')) $('calDia').value = '';
        saveCalibProfile();
        refreshTriageAndKpis();
      });
    }
    if ($('btnRecordRawCsv')) {
      $('btnRecordRawCsv').addEventListener('click', () => {
        if (state.rawCapturing) {
          stopAndDownloadRawCsv();
        } else {
          state.rawCaptureRows = [];
          state.rawCaptureStartMs = Date.now();
          state.rawCapturing = true;
          $('btnRecordRawCsv').textContent = '⏹ Stop & Save CSV (0)';
          $('btnRecordRawCsv').classList.add('btn-danger');
        }
      });
    }
    $('btnSnapshotVitals').addEventListener('click', refreshTriageAndKpis);
    $('btnSaveScreening').addEventListener('click', saveCurrentRecord);
    $('btnSpeakCoach').addEventListener('click', speakGuidance);
    $('langSelect').addEventListener('change', (e) => applyLanguage(e.target.value));

    // Edge AI Benchmark buttons
    document.querySelectorAll('.ai-bench').forEach(btn => {
      btn.addEventListener('click', () => runAiAnalysis(btn.dataset.profile));
    });

    // Environment Guardian inputs + timers
    document.querySelectorAll('#envHeatC, #envCoreC, #envBaseHr, #envAqi, #envRespRate, #envRainMm, #envWindKmh, #envBaroDelta').forEach(el => {
      el.addEventListener('input', updateEnvModules);
    });

    $('btnHydrationTimer').addEventListener('click', () => {
      if (state.hydrationTimerId) {
        clearInterval(state.hydrationTimerId);
        state.hydrationTimerId = null;
        $('btnHydrationTimer').textContent = 'Resume Hydration Timer';
        return;
      }
      $('btnHydrationTimer').textContent = 'Pause Hydration Timer';
      state.hydrationTimerId = setInterval(() => {
        state.hydrationSeconds = Math.max(0, state.hydrationSeconds - 1);
        const mm = String(Math.floor(state.hydrationSeconds / 60)).padStart(2, '0');
        const ss = String(state.hydrationSeconds % 60).padStart(2, '0');
        $('hydrationClock').textContent = `${mm}:${ss}`;
        if (state.hydrationSeconds === 0) {
          state.hydrationSeconds = 900;
          oledTwin.sndPlay('READY');
        }
      }, 1000);
    });

    $('btnBreathToggle').addEventListener('click', () => {
      state.breathingActive = !state.breathingActive;
      if (state.breathingActive) {
        $('btnBreathToggle').textContent = 'Pause Metronome';
        state.breathingProgress = 0;
        state.breathingTimerId = setInterval(() => {
          state.breathingProgress += 0.05 / 10.0; // 10s cycle (0..0.4 inhale, 0.4..1.0 exhale)
          if (state.breathingProgress >= 1.0) {
            state.breathingProgress = 0;
            state.breathingCycles++;
            $('breathCycles').textContent = `Cycles: ${state.breathingCycles}`;
          }
          const circle = $('breathCircle');
          if (state.breathingProgress < 0.4) {
            const k = state.breathingProgress / 0.4;
            circle.style.transform = `scale(${(0.85 + 0.35 * k).toFixed(2)})`;
            circle.style.borderColor = '#06b6d4';
            circle.innerHTML = 'INHALE<br><span style="font-size:0.7rem;font-weight:500;">Nose (4s)</span>';
          } else {
            const k = (state.breathingProgress - 0.4) / 0.6;
            circle.style.transform = `scale(${(1.20 - 0.35 * k).toFixed(2)})`;
            circle.style.borderColor = '#10b981';
            circle.innerHTML = 'EXHALE<br><span style="font-size:0.7rem;font-weight:500;">Pursed Lips (6s)</span>';
          }
        }, 50);
      } else {
        clearInterval(state.breathingTimerId);
        $('btnBreathToggle').textContent = 'Start Pursed-Lip Coach';
        $('breathCircle').style.transform = 'scale(1)';
        $('breathCircle').innerHTML = 'PAUSED<br><span style="font-size:0.7rem;font-weight:500;">4s In / 6s Out</span>';
      }
    });

    // Sleep & Records buttons
    $('sleepProfileSelect').addEventListener('change', refreshSleepTab);
    $('btnExportSleepCsv').addEventListener('click', () => {
      const header = 'Timestamp,HeartRate_BPM,SpO2_Percent,IsDemo\n';
      const rows = currentSleepSeries.map(p => `${p.timestamp},${p.heartRate},${p.spo2},${p.isDemo}`).join('\n');
      downloadBlob('swasthyasetu_sleep_demo.csv', 'text/csv', header + rows);
    });
    $('btnExportAllJson').addEventListener('click', () => {
      downloadBlob('swasthyasetu_screenings.json', 'application/json', JSON.stringify(loadRecords(), null, 2));
    });
    $('btnExportAllCsv').addEventListener('click', () => {
      const recs = loadRecords();
      const hdr = 'ID,Timestamp,PatientName,Age,Sex,HeightCm,WeightKg,BMI,Problems,HR,SpO2,TempC,Band,Score,IsDemo\n';
      const rows = recs.map(r => `${r.id},${r.timestamp},"${r.patientName}",${r.ageYears},${r.sex},${r.heightCm ?? ''},${r.weightKg ?? ''},${r.bmi ?? ''},"${String(r.problems || '').replace(/"/g, '""')}",${r.heartRate ?? ''},${r.spo2 ?? ''},${r.temperatureC ?? ''},${r.band},${r.score},${r.isDemo}`).join('\n');
      downloadBlob('swasthyasetu_screenings.csv', 'text/csv', hdr + rows);
    });
    $('btnPrintReport').addEventListener('click', () => window.print());
    $('btnClearRecords').addEventListener('click', () => { localStorage.removeItem(STORAGE_KEY); renderRecords(); });

    // Animation loop for high-FPS clinical graphs
    function drawGraphsLoop() {
      renderEcgOscilloscope();
      renderPpgGraph();
      renderPoincarePlot();
      requestAnimationFrame(drawGraphsLoop);
    }
    requestAnimationFrame(drawGraphsLoop);

    refreshTriageAndKpis();
    renderRecords();

    if ('serviceWorker' in navigator && (location.protocol === 'https:' || location.hostname === 'localhost' || location.hostname === '127.0.0.1')) {
      navigator.serviceWorker.register('sw.js').catch(() => {});
    }
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', init);
  else init();
})(window);
