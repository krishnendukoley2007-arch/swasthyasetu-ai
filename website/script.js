/* ═══════════════════════════════════════════════════════
   SwasthyaSetu AI — Landing Page Scripts
   Particle system · ECG animation · Scroll effects
   ═══════════════════════════════════════════════════════ */

// ── NAVBAR SCROLL EFFECT ───────────────────────────────
const navbar = document.getElementById('navbar');
const navToggle = document.getElementById('navToggle');
const navLinks = document.getElementById('navLinks');

window.addEventListener('scroll', () => {
    navbar.classList.toggle('scrolled', window.scrollY > 50);
});

navToggle.addEventListener('click', () => {
    navLinks.classList.toggle('open');
    navToggle.classList.toggle('active');
});

// Close mobile menu on link click
navLinks.querySelectorAll('a').forEach(link => {
    link.addEventListener('click', () => {
        navLinks.classList.remove('open');
        navToggle.classList.remove('active');
    });
});

// ── NORMAL NATIVE ANCHOR SCROLL ─────────────────────────
document.querySelectorAll('a[href^="#"]').forEach(anchor => {
    anchor.addEventListener('click', function (e) {
        e.preventDefault();
        const target = document.querySelector(this.getAttribute('href'));
        if (target) {
            target.scrollIntoView({ behavior: 'auto', block: 'start' });
        }
    });
});

// ── ANIMATED COUNTERS ──────────────────────────────────
function animateCounter(el) {
    const target = parseInt(el.dataset.target);
    if (!target) return;
    
    const duration = 2000;
    const start = performance.now();
    
    function update(now) {
        const elapsed = now - start;
        const progress = Math.min(elapsed / duration, 1);
        // Ease out cubic
        const eased = 1 - Math.pow(1 - progress, 3);
        el.textContent = Math.round(eased * target);
        if (progress < 1) requestAnimationFrame(update);
    }
    
    requestAnimationFrame(update);
}

// ── INTERSECTION OBSERVER FOR ANIMATIONS ───────────────
const observerOptions = { threshold: 0.15, rootMargin: '0px 0px -50px 0px' };

const observer = new IntersectionObserver((entries) => {
    entries.forEach(entry => {
        if (entry.isIntersecting) {
            entry.target.classList.add('visible');
            
            // Animate counters when hero stats come into view
            if (entry.target.closest('.hero-stats')) {
                entry.target.querySelectorAll('.stat-number[data-target]').forEach(animateCounter);
            }
            
            observer.unobserve(entry.target);
        }
    });
}, observerOptions);

// Observe all cards and sections for animate-in
document.querySelectorAll(
    '.problem-card, .feature-card, .flow-step, .spec-card, .principle-card, .triage-band, .triage-feature, .download-card, .perm-row, .app-feature-item'
).forEach(el => {
    el.classList.add('animate-in');
    observer.observe(el);
});

// Observe hero stats
const heroStats = document.querySelector('.hero-stats');
if (heroStats) {
    heroStats.classList.add('animate-in');
    observer.observe(heroStats);
}

// ── PARTICLE SYSTEM ────────────────────────────────────
class ParticleSystem {
    constructor(canvas) {
        this.canvas = canvas;
        this.ctx = canvas.getContext('2d');
        this.particles = [];
        this.resize();
        window.addEventListener('resize', () => this.resize());
    }

    resize() {
        this.canvas.width = this.canvas.parentElement.offsetWidth;
        this.canvas.height = this.canvas.parentElement.offsetHeight;
        this.init();
    }

    init() {
        this.particles = [];
        const count = Math.min(Math.floor(this.canvas.width * this.canvas.height / 15000), 80);
        for (let i = 0; i < count; i++) {
            this.particles.push({
                x: Math.random() * this.canvas.width,
                y: Math.random() * this.canvas.height,
                vx: (Math.random() - 0.5) * 0.3,
                vy: (Math.random() - 0.5) * 0.3,
                r: Math.random() * 2 + 0.5,
                alpha: Math.random() * 0.5 + 0.1
            });
        }
    }

    draw() {
        this.ctx.clearRect(0, 0, this.canvas.width, this.canvas.height);

        this.particles.forEach((p, i) => {
            p.x += p.vx;
            p.y += p.vy;

            if (p.x < 0 || p.x > this.canvas.width) p.vx *= -1;
            if (p.y < 0 || p.y > this.canvas.height) p.vy *= -1;

            this.ctx.beginPath();
            this.ctx.arc(p.x, p.y, p.r, 0, Math.PI * 2);
            this.ctx.fillStyle = `rgba(6, 182, 212, ${p.alpha})`;
            this.ctx.fill();

            // Draw connections
            for (let j = i + 1; j < this.particles.length; j++) {
                const p2 = this.particles[j];
                const dx = p.x - p2.x;
                const dy = p.y - p2.y;
                const dist = Math.sqrt(dx * dx + dy * dy);

                if (dist < 120) {
                    this.ctx.beginPath();
                    this.ctx.moveTo(p.x, p.y);
                    this.ctx.lineTo(p2.x, p2.y);
                    this.ctx.strokeStyle = `rgba(6, 182, 212, ${0.08 * (1 - dist / 120)})`;
                    this.ctx.lineWidth = 0.5;
                    this.ctx.stroke();
                }
            }
        });

        requestAnimationFrame(() => this.draw());
    }
}

const particleCanvas = document.getElementById('particleCanvas');
if (particleCanvas) {
    const ps = new ParticleSystem(particleCanvas);
    ps.draw();
}

// ── HERO ECG WAVEFORM ──────────────────────────────────
class ECGWaveform {
    constructor(canvas, color = 'rgba(6, 182, 212, 0.6)', lineWidth = 2) {
        this.canvas = canvas;
        this.ctx = canvas.getContext('2d');
        this.color = color;
        this.lineWidth = lineWidth;
        this.offset = 0;
        this.resize();
        window.addEventListener('resize', () => this.resize());
    }

    resize() {
        const parent = this.canvas.parentElement;
        this.canvas.width = parent.offsetWidth;
        this.canvas.height = parent.offsetHeight;
    }

    // Generate a single ECG-like beat pattern
    ecgSample(t) {
        // Normalised t in [0, 1] for one beat
        t = ((t % 1) + 1) % 1;

        // P wave
        if (t > 0.05 && t < 0.15) {
            return 0.12 * Math.sin((t - 0.05) / 0.1 * Math.PI);
        }
        // QRS complex
        if (t > 0.18 && t < 0.22) {
            return -0.15 * Math.sin((t - 0.18) / 0.04 * Math.PI);
        }
        if (t > 0.22 && t < 0.28) {
            return 0.85 * Math.sin((t - 0.22) / 0.06 * Math.PI);
        }
        if (t > 0.28 && t < 0.32) {
            return -0.25 * Math.sin((t - 0.28) / 0.04 * Math.PI);
        }
        // T wave
        if (t > 0.38 && t < 0.52) {
            return 0.18 * Math.sin((t - 0.38) / 0.14 * Math.PI);
        }

        return 0;
    }

    draw() {
        const { ctx, canvas } = this;
        ctx.clearRect(0, 0, canvas.width, canvas.height);

        const midY = canvas.height / 2;
        const amplitude = canvas.height * 0.35;
        const beatsVisible = 4;
        const pointsPerBeat = canvas.width / beatsVisible;

        ctx.beginPath();
        ctx.strokeStyle = this.color;
        ctx.lineWidth = this.lineWidth;
        ctx.lineJoin = 'round';

        for (let x = 0; x < canvas.width; x++) {
            const t = (x + this.offset) / pointsPerBeat;
            const y = midY - this.ecgSample(t) * amplitude;

            if (x === 0) ctx.moveTo(x, y);
            else ctx.lineTo(x, y);
        }

        ctx.stroke();

        // Glow effect
        ctx.strokeStyle = this.color.replace(/[\d.]+\)$/, '0.2)');
        ctx.lineWidth = this.lineWidth + 4;
        ctx.stroke();

        this.offset += 1.5;
        requestAnimationFrame(() => this.draw());
    }
}

// Hero ECG
const ecgCanvas = document.getElementById('ecgCanvas');
if (ecgCanvas) {
    const heroEcg = new ECGWaveform(ecgCanvas, 'rgba(6, 182, 212, 0.5)', 2);
    heroEcg.draw();
}

// ── INTERACTIVE 3D HARDWARE + LIVE OLED + PHONE DEMO + REAL WEB BLE ────
const demoEcgCanvas = document.getElementById('demoEcgCanvas');
const demoHR = document.getElementById('demoHR');
const demoSpo2 = document.getElementById('demoSpo2');
const demoTemp = document.getElementById('demoTemp');
const demoTriageBadge = document.getElementById('demoTriageBadge');
const demoTriageScore = document.getElementById('demoTriageScore');
const demoQualityFill = document.getElementById('demoQualityFill');
const demoQualityText = document.getElementById('demoQualityText');
const demoProvenance = document.getElementById('demoProvenance');

const showcaseOledCanvas = document.getElementById('showcaseOledCanvas');
const showcase3dStage = document.getElementById('showcase3dStage');
const webConnectBtn = document.getElementById('webConnectBtn');
const webConnectStatus = document.getElementById('webConnectStatus');

const realSamples = [];
const SAMPLE_HZ = 250;
const WINDOW_S = 4;
let isBleStreaming = false;
let showcaseDemoEcg = null;

if (demoEcgCanvas) {
    showcaseDemoEcg = new ECGWaveform(demoEcgCanvas, 'rgba(16, 185, 129, 0.85)', 1.7);
    showcaseDemoEcg.draw();
}

function updatePhoneDemoUI({ hr, spo2, tempC, quality, isDemo, leadOff, fingerOff }) {
    if (demoProvenance) {
        demoProvenance.textContent = isDemo ? '● DEMO' : '● ESP32 LIVE';
    }
    const cleanHr = hr > 0 && !(leadOff && fingerOff) ? hr : 0;
    const cleanSpo2 = spo2 > 0 && !fingerOff ? spo2 : 0;
    const cleanTemp = tempC > 25 ? tempC : 0;

    if (demoHR) demoHR.textContent = cleanHr > 0 ? String(cleanHr) : '—';
    if (demoSpo2) demoSpo2.textContent = cleanSpo2 > 0 ? String(cleanSpo2) : '—';
    if (demoTemp) demoTemp.textContent = cleanTemp > 25 ? cleanTemp.toFixed(1) : '—';

    const sqiPct = Math.max(0, Math.min(100, Math.round(quality || 0)));
    if (demoQualityFill) demoQualityFill.style.width = `${sqiPct}%`;
    if (demoQualityText) demoQualityText.textContent = `Signal Quality: ${sqiPct > 0 ? sqiPct + '%' : '—'}`;

    if (window.SwasthyaRisk && demoTriageBadge && demoTriageScore) {
        const res = window.SwasthyaRisk.assess({
            sample: {
                heartRateBpm: cleanHr,
                spo2Percent: cleanSpo2,
                temperatureC: cleanTemp,
                ecgSignalQuality: sqiPct / 100,
                isDemo,
            },
            ageYears: 35,
            flags: [],
            symptoms: [],
        });
        const icons = { GREEN: '🟢', YELLOW: '🟡', RED: '🔴' };
        demoTriageBadge.textContent = `${icons[res.band] || '🟢'} ${res.bandLabel.toUpperCase()}`;
        demoTriageScore.textContent = `Score: ${res.score}/100`;
    }
}

// Mount Interactive 3D Hardware Twin + OLED Mirror on showcase
let showcaseOledTwin = null;
let showcaseViewer3d = null;

if (window.SSAIOledTwin && showcaseOledCanvas) {
    showcaseOledTwin = new window.SSAIOledTwin.OledTwinEngine({
        canvas: showcaseOledCanvas,
        fastBoot: true,
        onBootComplete: () => {
            if (!isBleStreaming && showcaseOledTwin && showcaseOledTwin.sysState === 0 && !showcaseOledTwin.chargerConnected) {
                showcaseOledTwin.startMode(window.SSAIOledTwin.MEASURE_DUAL, 0);
            }
        },
        onSampleBatch: ({ ecgSamples }) => {
            if (isBleStreaming) return;
            for (const s of ecgSamples) realSamples.push(s);
            const keep = SAMPLE_HZ * WINDOW_S;
            if (realSamples.length > keep) realSamples.splice(0, realSamples.length - keep);
        },
        onTelemetry: (pkt) => {
            if (isBleStreaming) return;
            updatePhoneDemoUI({
                hr: pkt.hr || 74,
                spo2: pkt.spo2 || (pkt.fingerOff ? 0 : 98),
                tempC: pkt.tempC || 0,
                quality: pkt.quality || (pkt.leadOff ? 0 : 92),
                isDemo: true,
                leadOff: pkt.leadOff,
                fingerOff: pkt.fingerOff,
            });
        },
    });
    showcaseOledTwin.startLoop();
}

if (window.SSAIHardware3D && showcase3dStage) {
    showcaseViewer3d = new window.SSAIHardware3D.Hardware3DViewer({
        container: showcase3dStage,
        oledTwin: showcaseOledTwin,
        onSelectPart: (info) => {
            const box = document.getElementById('showcaseInspector');
            if (!box) return;
            box.innerHTML = `
                <h4>${info.name}</h4>
                <div style="font-family:monospace;font-size:0.72rem;color:#34d399;margin-bottom:4px;">${info.bus} · ${info.pins}</div>
                <p style="margin-bottom:6px;color:var(--text-secondary);">${info.role}</p>
                <button class="hw-chip-btn active" type="button" id="showcaseInspectorAct">${info.actionLabel}</button>`;
            const actBtn = document.getElementById('showcaseInspectorAct');
            if (actBtn && showcaseOledTwin) {
                actBtn.addEventListener('click', () => {
                    if (info.actionType === 'reboot') showcaseOledTwin.reboot();
                    else if (info.actionType === 'nextPage') showcaseOledTwin.pressButton('btn2');
                    else if (info.actionType === 'toggleLeads') { showcaseOledTwin.leadOff = !showcaseOledTwin.leadOff; }
                    else if (info.actionType === 'toggleFinger') { showcaseOledTwin.fingerPresent = !showcaseOledTwin.fingerPresent; }
                    else if (info.actionType === 'toggleCharger') showcaseOledTwin.setChargerConnected(!showcaseOledTwin.chargerConnected);
                    else if (info.actionType === 'toggleMlx') { showcaseOledTwin.mlxFound = !showcaseOledTwin.mlxFound; }
                    else if (info.actionType === 'startTemp') showcaseOledTwin.startMode(3, 5000);
                    else if (info.actionType === 'pressBtn1') showcaseOledTwin.pressButton('btn1');
                    else if (info.actionType === 'pressBtn2') showcaseOledTwin.pressButton('btn2');
                    else if (info.actionType === 'pressBtn3') showcaseOledTwin.pressButton('btn3');
                    else if (info.actionType === 'pressBtn4') showcaseOledTwin.pressButton('btn4');
                });
            }
        },
    });

    document.querySelectorAll('.sc-cam').forEach(btn => {
        btn.addEventListener('click', () => showcaseViewer3d.setCameraPreset(btn.dataset.preset));
    });
    const scXray = document.getElementById('scBtnXray');
    if (scXray) {
        scXray.addEventListener('click', () => {
            showcaseViewer3d.setXray(!showcaseViewer3d.xrayMode);
            scXray.classList.toggle('active', showcaseViewer3d.xrayMode);
        });
    }
    const scExplode = document.getElementById('scExplodeSlider');
    if (scExplode) {
        scExplode.addEventListener('input', (e) => {
            const pct = Number(e.target.value);
            const lbl = document.getElementById('scExplodePct');
            if (lbl) lbl.textContent = `${pct}%`;
            showcaseViewer3d.setExplode(pct / 100);
        });
    }
    const scOrbit = document.getElementById('scAutoOrbit');
    if (scOrbit) {
        scOrbit.addEventListener('change', (e) => showcaseViewer3d.setAutoRotate(e.target.checked));
    }
}

document.querySelectorAll('.sc-hw-btn').forEach(btn => {
    btn.addEventListener('click', () => {
        if (!showcaseOledTwin) return;
        const b = btn.dataset.btn;
        if (b === 'audio') {
            const on = !showcaseOledTwin.audioEnabled;
            showcaseOledTwin.enableAudio(on);
            btn.textContent = on ? '🔊 Buzzer ON' : '🔊 Buzzer';
            btn.classList.toggle('active', on);
        } else if (b === 'charger') {
            showcaseOledTwin.setChargerConnected(!showcaseOledTwin.chargerConnected);
            btn.classList.toggle('active', showcaseOledTwin.chargerConnected);
            btn.textContent = showcaseOledTwin.chargerConnected ? '🔌 USB Plugged' : '🔌 USB Safe';
        } else {
            showcaseOledTwin.pressButton(b);
            if (showcaseViewer3d) showcaseViewer3d._animateTouchPress(b.replace('btn', 'touch'));
        }
    });
});

function drawRealEcg() {
    if (!isBleStreaming || !this || !this.canvas) return;
    requestAnimationFrame(() => drawRealEcg.call(this));
    const { ctx, canvas } = this;
    ctx.clearRect(0, 0, canvas.width, canvas.height);
    if (realSamples.length < 2) return;

    let lo = Infinity, hi = -Infinity;
    for (const s of realSamples) { if (s < lo) lo = s; if (s > hi) hi = s; }
    const span = Math.max(200, hi - lo);
    const mid = (hi + lo) / 2;
    const yPad = canvas.height * 0.15;
    const h = canvas.height, w = canvas.width;

    ctx.beginPath();
    ctx.strokeStyle = this.color;
    ctx.lineWidth = this.lineWidth;
    ctx.lineJoin = 'round';
    for (let i = 0; i < realSamples.length; i++) {
        const x = (i / (SAMPLE_HZ * WINDOW_S - 1)) * w;
        const y = h / 2 - ((realSamples[i] - mid) / (span / 2)) * (h / 2 - yPad);
        if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
    }
    ctx.stroke();
}

// Unified ESP32 Web Bluetooth connection (exact 0x01..0x04/0x00 protocol)
if (webConnectBtn && window.SSAIBle) {
    const ble = new window.SSAIBle.SSAIBluetoothClient({
        onStatus: (st) => {
            if (st === 'CONNECTED') {
                isBleStreaming = true;
                realSamples.length = 0;
                webConnectBtn.textContent = 'Disconnect ESP32';
                webConnectStatus.textContent = 'LIVE STREAMING';
                webConnectStatus.style.color = 'var(--accent-green)';
                if (showcaseOledTwin) showcaseOledTwin.setBleStatus(true, true);
                if (showcaseDemoEcg) showcaseDemoEcg.draw = drawRealEcg.bind(showcaseDemoEcg);
            } else if (st === 'PAIRING' || st === 'CONNECTING') {
                webConnectStatus.textContent = st;
                webConnectStatus.style.color = 'var(--accent-amber)';
            }
        },
        onTelemetry: (pkt) => {
            if (showcaseOledTwin) showcaseOledTwin.ingestExternalTelemetry(pkt);
            updatePhoneDemoUI({
                hr: pkt.hr, spo2: pkt.spo2, tempC: pkt.tempC,
                quality: pkt.quality, isDemo: false, leadOff: pkt.leadOff, fingerOff: pkt.fingerOff,
            });
        },
        onStatusFrame: (st) => {
            if (showcaseOledTwin) showcaseOledTwin.ingestExternalStatus(st);
        },
        onWaveform: (frame) => {
            if (showcaseOledTwin) showcaseOledTwin.pushExternalEcgSamples(frame.samples);
            for (const s of frame.samples) realSamples.push(s);
            const keep = SAMPLE_HZ * WINDOW_S;
            if (realSamples.length > keep) realSamples.splice(0, realSamples.length - keep);
        },
        onDisconnect: () => {
            isBleStreaming = false;
            webConnectBtn.textContent = 'Connect ESP32';
            webConnectStatus.textContent = 'DISCONNECTED';
            webConnectStatus.style.color = 'var(--text-muted)';
            if (showcaseOledTwin) showcaseOledTwin.setBleStatus(false, false);
            if (demoProvenance) demoProvenance.textContent = '● DEMO';
            if (showcaseDemoEcg) {
                showcaseDemoEcg.draw = ECGWaveform.prototype.draw.bind(showcaseDemoEcg);
                showcaseDemoEcg.draw();
            }
        },
    });

    webConnectBtn.addEventListener('click', async () => {
        if (ble.connected) {
            await ble.disconnect();
            return;
        }
        try {
            await ble.connect();
            await ble.sendCommand(window.SSAIBle.OPCODE.DUAL, 0);
        } catch (err) {
            console.error('Bluetooth error:', err);
            alert('Web Bluetooth: ' + err.message);
        }
    });
}

// Stagger animations on feature cards
document.querySelectorAll('.features-grid .feature-card').forEach((card, i) => {
    card.style.transitionDelay = `${i * 0.08}s`;
});
document.querySelectorAll('.hardware-specs .spec-card').forEach((card, i) => {
    card.style.transitionDelay = `${i * 0.1}s`;
});
document.querySelectorAll('.permissions-table .perm-row').forEach((row, i) => {
    row.style.transitionDelay = `${i * 0.1}s`;
});
// Ensure deep-linked or scrolled elements never get stuck invisible at opacity:0
function revealVisibleElements() {
    document.querySelectorAll('.animate-in:not(.visible)').forEach(el => {
        const r = el.getBoundingClientRect();
        if (r.top < window.innerHeight + 60 && r.bottom > -200) {
            el.classList.add('visible');
        }
    });
}
window.addEventListener('scroll', revealVisibleElements, { passive: true });
setTimeout(revealVisibleElements, 120);

document.querySelectorAll('.section-header').forEach(header => {
    header.classList.add('animate-in');
    observer.observe(header);
});

console.log('🏥 SwasthyaSetu AI — Website loaded successfully');

// ── HERO ENTRANCE ANIMATION ──────────────────────────────
try {
    if (typeof gsap !== 'undefined') {
        gsap.from('#hero .hero-badges', { opacity: 0, y: -20, duration: 0.7, ease: 'power2.out' });
        gsap.from('#hero h1', { opacity: 0, y: 30, duration: 0.8, delay: 0.15, ease: 'power2.out' });
        gsap.from('#hero .hero-subtitle', { opacity: 0, y: 20, duration: 0.7, delay: 0.3, ease: 'power2.out' });
        gsap.from('#hero .hero-actions', { opacity: 0, y: 20, duration: 0.7, delay: 0.45, ease: 'power2.out' });
    }
} catch (e) {
    console.warn('GSAP initialization skipped:', e);
}

