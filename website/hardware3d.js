/* ═══════════════════════════════════════════════════════════════════════════
   SwasthyaSetu AI — Interactive 3D Hardware Twin (hardware3d.js)
   Procedural Three.js (r128) assembly matching the SSAI-SENSE-01 cross-shaped
   Fusion 360 enclosure and Rev-B components (hardware/HARDWARE.md):
   - Matte grey pocketed cross enclosure + blue "ECG" & amber "Band-Aid" tags
   - Center ESP32-WROOM-32 DevKit (shield, PCB antenna, pins, CP2102, micro-USB)
   - Live 128x64 SSD1306 OLED CanvasTexture synced in real time with oled-twin.js
   - 4 clickable translucent "TOUCH" button modules (Start/Select, Next, Back, Dual)
   - Front-left AD8232 SparkFun ECG breakout + 3.5 mm TRS jack (GPIO36/39/34/18)
   - Front-right MLX90614 blue IR thermometer breakout + TO-39 barrel (Wire0)
   - Back-left purple GY-MAX30102 optical PPG sensor + glowing Red/IR LEDs (Wire1)
   - Back-right 503450 1000mAh Li-Po cell + TP4056 micro-USB charger (GPIO4 CHRG)
   - Orbit/pinch/drag manipulation, camera presets, explode slider & X-ray toggle.
   ═══════════════════════════════════════════════════════════════════════════ */
(function (global) {
  'use strict';

  const PARTS_CATALOG = {
    esp32: {
      id: 'esp32',
      name: 'ESP32-WROOM-32 DevKit',
      bus: 'Dual-Core Xtensa 240 MHz · BLE 4.2 GATT Server',
      pins: '250 Hz Timer ISR -> AD8232 (ADC1_CH0), Wire0 100 kHz, Wire1 400 kHz',
      role: 'Captures Lead-I ECG @ 250 Hz, computes R-peak HRV & SpO2, updates 4 Hz OLED, and streams 20-byte telemetry frames to Web Bluetooth / Flutter.',
      actionLabel: 'Power-Cycle ESP32',
      actionType: 'reboot',
    },
    oled: {
      id: 'oled',
      name: 'SSD1306 0.96" OLED (128x64)',
      bus: 'I2C0 (Wire0) @ 0x3C · GPIO21 (SDA) / GPIO22 (SCL)',
      pins: 'VCC -> 3.3V | GND -> GND | SDA -> GPIO21 | SCL -> GPIO22',
      role: 'Renders the collision-free 3-zone medical UI (Header y=0..11, Auto-scaled ECG/Vitals y=12..53, Progress/Toast y=54..63) mirrored live onto this 3D canvas.',
      actionLabel: 'Cycle OLED Page',
      actionType: 'nextPage',
    },
    ad8232: {
      id: 'ad8232',
      name: 'SparkFun AD8232 Single-Lead ECG',
      bus: 'Analog ADC + Lead-Off Comparators',
      pins: 'OUT -> GPIO36 | LO+ -> GPIO39 | LO- -> GPIO34 | SDN -> GPIO18',
      role: 'Instrumentation front-end with 0.5 Hz HPF / 40 Hz LPF & RLD feedback. Automatically locked LOW (shutdown) whenever USB charger is plugged on GPIO4.',
      actionLabel: 'Toggle ECG Electrode Leads',
      actionType: 'toggleLeads',
    },
    max30102: {
      id: 'max30102',
      name: 'GY-MAX30102 Pulse Oximeter (PPG)',
      bus: 'Isolated I2C1 (Wire1) @ 0x57 · 1.8V safe pull-ups',
      pins: 'SDA -> GPIO26 | SCL -> GPIO27 | INT -> GPIO19 | VIN -> 3.3V',
      role: 'Dual 660 nm Red & 880 nm IR reflectance optical sensor on separate Wire1 bus to prevent 1.8V/3.3V pull-up back-powering. Measures SpO2 & optical pulse.',
      actionLabel: 'Toggle Finger on Sensor',
      actionType: 'toggleFinger',
    },
    mlx90614: {
      id: 'mlx90614',
      name: 'MLX90614 Contactless IR Thermometer',
      bus: 'SMBus on Wire0 @ 0x5A (<= 100 kHz)',
      pins: 'SDA -> GPIO21 | SCL -> GPIO22 | VDD -> 3.3V',
      role: 'Optional future upgrade slot (not fitted on your 5-part kit yet): SMBus infrared thermometer for contactless skin temperature. Click below to preview or hide.',
      actionLabel: 'Toggle MLX90614 Fitted',
      actionType: 'toggleMlx',
    },
    power: {
      id: 'power',
      name: '503450 Li-Po + TP4056 USB Charger',
      bus: 'Charger Detect -> GPIO4 (CHRG open-drain LOW = charging)',
      pins: 'CHRG -> GPIO4 | VBAT_ADC -> 100k/100k divider | Polyfuse 1.5A',
      role: '1000 mAh pouch cell with TP4056 protection. Safety interlock: plugging USB triggers GPIO4 LOW and shuts down AD8232 so patient electrodes never share earth with mains chargers.',
      actionLabel: 'Toggle USB Charger Interlock',
      actionType: 'toggleCharger',
    },
    touch1: {
      id: 'touch1',
      name: 'BTN1 — START / STOP (Rev-B Tactile Switch)',
      bus: 'GPIO12 -> GND (Internal Pull-Up Active-LOW)',
      pins: 'SIG -> GPIO12 (No External Pull-Up)',
      role: 'Starts or stops the active measurement on the selected OLED page (SpO2, ECG, Temp). Long-press triggers SOS banner.',
      actionLabel: 'Press BTN1 (Start/Stop)',
      actionType: 'pressBtn1',
    },
    touch2: {
      id: 'touch2',
      name: 'BTN2 — NEXT PAGE (Rev-B Tactile Switch)',
      bus: 'GPIO13 / RTC_GPIO14 -> GND (Active-LOW)',
      pins: 'SIG -> GPIO13',
      role: 'Switches between Home, SpO2, ECG, Temp, and System pages with crisp buzzer confirmation.',
      actionLabel: 'Press BTN2 (Next)',
      actionType: 'pressBtn2',
    },
    touch3: {
      id: 'touch3',
      name: 'BTN3 — BACK / MUTE (Rev-B Tactile Switch)',
      bus: 'GPIO14 -> GND (Active-LOW)',
      pins: 'SIG -> GPIO14',
      role: 'Returns to previous page, aborts active stream, or toggles piezo buzzer mute on SYS page.',
      actionLabel: 'Press BTN3 (Back/Mute)',
      actionType: 'pressBtn3',
    },
    touch4: {
      id: 'touch4',
      name: 'DUAL SYNC TRIGGER (BLE / Virtual Switch)',
      bus: 'BLE Control Opcode 0x04',
      pins: 'Software-triggered simultaneous ECG + SpO2 capture',
      role: 'Launches simultaneous ECG + MAX30102 Dual Concordance stream to compute Pulse Transit Time (PTT) & reject motion false-tachycardia.',
      actionLabel: 'Start Dual ECG + SpO2 Mode',
      actionType: 'pressBtn4',
    },
  };

  function makeLabelTexture(text, bg, fg, border, fontSize = 56, width = 512, height = 160) {
    const c = document.createElement('canvas');
    c.width = width;
    c.height = height;
    const ctx = c.getContext('2d');
    ctx.fillStyle = bg;
    ctx.fillRect(0, 0, width, height);
    if (border) {
      ctx.strokeStyle = border;
      ctx.lineWidth = 8;
      ctx.strokeRect(4, 4, width - 8, height - 8);
    }
    ctx.fillStyle = fg;
    ctx.font = `800 ${fontSize}px Inter, system-ui, sans-serif`;
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillText(text, width / 2, height / 2);
    const tex = new global.THREE.CanvasTexture(c);
    tex.anisotropy = 4;
    return tex;
  }

  class Hardware3DViewer {
    /**
     * @param {Object} opts
     * @param {HTMLElement} opts.container
     * @param {Object} [opts.oledTwin] Instance of OledTwinEngine
     * @param {Function} [opts.onSelectPart]
     * @param {Function} [opts.onPartAction]
     */
    constructor(opts) {
      this.container = opts.container;
      this.oledTwin = opts.oledTwin || null;
      this.onSelectPart = opts.onSelectPart || null;
      this.onPartAction = opts.onPartAction || null;

      this.explodeFactor = 0;
      this.xrayMode = false;
      this.autoRotate = false;
      this.selectedPartId = 'oled';
      this.webglAvailable = false;

      // Spherical camera orbit state
      this.spherical = { theta: 0.72, phi: 0.86, radius: 17.2 };
      this.targetSpherical = { theta: 0.72, phi: 0.86, radius: 17.2 };
      this.panOffset = { x: 0, y: 0, z: 0 };
      this.targetPan = { x: 0, y: 0, z: 0 };

      this._parts = new Map();
      this._explodeTargets = [];
      this._shellMeshes = [];
      this._touchCaps = {};
      this._interactables = [];
      this._rafId = null;

      this._init();
    }

    _init() {
      if (!this.container) return;
      if (typeof global.THREE === 'undefined') {
        this._renderFallback('Three.js not loaded yet — check network or offline cache.');
        return;
      }
      const THREE = global.THREE;
      const w = Math.max(260, this.container.clientWidth || 540);
      const h = Math.max(260, this.container.clientHeight || 420);

      try {
        this.renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true, powerPreference: 'high-performance' });
      } catch (err) {
        this._renderFallback('WebGL context unavailable on this browser/driver; using 2D schematic fallback.');
        return;
      }

      this.webglAvailable = true;
      this.renderer.setSize(w, h);
      this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
      this.renderer.shadowMap.enabled = true;
      this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;
      this.renderer.outputEncoding = THREE.sRGBEncoding;

      this.container.innerHTML = '';
      this.renderer.domElement.style.display = 'block';
      this.renderer.domElement.style.width = '100%';
      this.renderer.domElement.style.height = '100%';
      this.renderer.domElement.style.touchAction = 'none';
      this.renderer.domElement.style.cursor = 'grab';
      this.container.appendChild(this.renderer.domElement);

      this.scene = new THREE.Scene();
      this.camera = new THREE.PerspectiveCamera(36, w / h, 0.1, 120);

      this._setupLights();
      this._buildEnclosureAndComponents();
      this._bindPointerControls();
      this._startLoop();

      if (typeof ResizeObserver !== 'undefined') {
        this._resizeObs = new ResizeObserver(() => this.resize());
        this._resizeObs.observe(this.container);
      } else {
        window.addEventListener('resize', () => this.resize());
      }
    }

    _renderFallback(message) {
      this.webglAvailable = false;
      this.container.innerHTML = `
        <div class="hw3d-fallback" style="display:flex;flex-direction:column;align-items:center;justify-content:center;height:100%;padding:20px;text-align:center;color:#94a3b8;background:rgba(15,23,42,0.75);border-radius:14px;">
          <img src="assets/3d-enclosure-render.jpg" alt="SSAI-SENSE-01 3D Enclosure Render" style="max-height:240px;border-radius:10px;margin-bottom:12px;border:1px solid rgba(6,182,212,0.3);">
          <p style="font-size:0.85rem;margin:0;color:#cbd5e1;">${message}</p>
        </div>`;
    }

    _setupLights() {
      const THREE = global.THREE;
      this.scene.add(new THREE.AmbientLight(0xdbeafe, 0.52));

      const keyLight = new THREE.DirectionalLight(0xffffff, 0.72);
      keyLight.position.set(10, 15, 11);
      keyLight.castShadow = true;
      keyLight.shadow.mapSize.width = 1024;
      keyLight.shadow.mapSize.height = 1024;
      this.scene.add(keyLight);

      const rimCyan = new THREE.DirectionalLight(0x22d3ee, 0.42);
      rimCyan.position.set(-12, 7, -10);
      this.scene.add(rimCyan);

      const fillWarm = new THREE.PointLight(0xfbbf24, 0.25, 28);
      fillWarm.position.set(8, 5, -8);
      this.scene.add(fillWarm);

      // Subtle CAD grid floor matching Fusion 360 aesthetic
      const grid = new THREE.GridHelper(28, 28, 0x1e3a5f, 0x111c33);
      grid.position.y = -1.65;
      this.scene.add(grid);
    }

    _tagInteractive(obj, partId) {
      obj.traverse((child) => {
        if (child.isMesh) {
          child.userData.partId = partId;
          child.castShadow = true;
          child.receiveShadow = true;
          this._interactables.push(child);
        }
      });
    }

    _registerExplode(obj, dx, dy, dz) {
      this._explodeTargets.push({
        obj,
        base: obj.position.clone(),
        delta: new global.THREE.Vector3(dx, dy, dz),
      });
    }

    _buildEnclosureAndComponents() {
      const THREE = global.THREE;
      const root = new THREE.Group();
      this.rootGroup = root;
      this.scene.add(root);

      const shellMat = new THREE.MeshStandardMaterial({
        color: 0x9aa3ae,
        roughness: 0.62,
        metalness: 0.08,
        transparent: false,
        opacity: 1.0,
      });
      const floorMat = new THREE.MeshStandardMaterial({
        color: 0x86909c,
        roughness: 0.72,
        metalness: 0.05,
        transparent: false,
        opacity: 1.0,
      });
      const edgeLineMat = new THREE.LineBasicMaterial({ color: 0x334155, transparent: true, opacity: 0.55 });
      const goldMat = new THREE.MeshStandardMaterial({ color: 0xf59e0b, roughness: 0.25, metalness: 0.85 });
      const silverMat = new THREE.MeshStandardMaterial({ color: 0xe2e8f0, roughness: 0.22, metalness: 0.90 });
      const blackChipMat = new THREE.MeshStandardMaterial({ color: 0x0f172a, roughness: 0.38, metalness: 0.25 });

      const addShellPiece = (w, h, d, x, y, z, mat = shellMat, targetGroup = root) => {
        const geo = new THREE.BoxGeometry(w, h, d);
        const m = new THREE.Mesh(geo, mat);
        m.position.set(x, y, z);
        m.castShadow = true;
        m.receiveShadow = true;
        m.add(new THREE.LineSegments(new THREE.EdgesGeometry(geo), edgeLineMat));
        this._shellMeshes.push(m);
        targetGroup.add(m);
        return m;
      };

      // Cross geometry: arms extend along +/-X and +/-Z (overall ~12 x 12 units)
      // Base cross floors
      addShellPiece(11.6, 0.28, 3.6, 0, -1.25, 0, floorMat);
      addShellPiece(3.6, 0.28, 11.6, 0, -1.25, 0, floorMat);

      // Outer end walls of the 4 cross arms (height 2.05)
      const wallH = 2.05;
      const wallY = -0.22;
      const T = 0.28;
      addShellPiece(3.6, wallH, T, 0, wallY, 5.66);
      addShellPiece(3.6, wallH, T, 0, wallY, -5.66);
      addShellPiece(T, wallH, 3.6, 5.66, wallY, 0);
      addShellPiece(T, wallH, 3.6, -5.66, wallY, 0);

      // 8 side walls forming the cross corners (each arm from +/-1.8 to +/-5.8)
      addShellPiece(T, wallH, 3.9, -1.66, wallY, 3.8);
      addShellPiece(T, wallH, 3.9,  1.66, wallY, 3.8);
      addShellPiece(T, wallH, 3.9, -1.66, wallY, -3.8);
      addShellPiece(T, wallH, 3.9,  1.66, wallY, -3.8);
      addShellPiece(3.9, wallH, T,  3.8, wallY, -1.66);
      addShellPiece(3.9, wallH, T,  3.8, wallY,  1.66);
      addShellPiece(3.9, wallH, T, -3.8, wallY, -1.66);
      addShellPiece(3.9, wallH, T, -3.8, wallY,  1.66);

      // Complete continuous cross-perimeter upper CAD bezel rim
      const rimGroup = new THREE.Group();
      const rimH = 0.22, rimY = 0.91, rimW = 0.34;
      addShellPiece(3.6, rimH, rimW, 0, rimY, 5.63, shellMat, rimGroup);
      addShellPiece(3.6, rimH, rimW, 0, rimY, -5.63, shellMat, rimGroup);
      addShellPiece(rimW, rimH, 3.6, 5.63, rimY, 0, shellMat, rimGroup);
      addShellPiece(rimW, rimH, 3.6, -5.63, rimY, 0, shellMat, rimGroup);
      addShellPiece(rimW, rimH, 3.95, -1.66, rimY, 3.8, shellMat, rimGroup);
      addShellPiece(rimW, rimH, 3.95,  1.66, rimY, 3.8, shellMat, rimGroup);
      addShellPiece(rimW, rimH, 3.95, -1.66, rimY, -3.8, shellMat, rimGroup);
      addShellPiece(rimW, rimH, 3.95,  1.66, rimY, -3.8, shellMat, rimGroup);
      addShellPiece(3.95, rimH, rimW,  3.8, rimY, -1.66, shellMat, rimGroup);
      addShellPiece(3.95, rimH, rimW,  3.8, rimY,  1.66, shellMat, rimGroup);
      addShellPiece(3.95, rimH, rimW, -3.8, rimY, -1.66, shellMat, rimGroup);
      addShellPiece(3.95, rimH, rimW, -3.8, rimY,  1.66, shellMat, rimGroup);
      root.add(rimGroup);
      this._registerExplode(rimGroup, 0, 2.4, 0);

      // Front labels matching CAD render:
      // +Z arm outer face = Blue "ECG" placard
      const ecgBadge = new THREE.Mesh(
        new THREE.BoxGeometry(2.7, 1.05, 0.08),
        new THREE.MeshStandardMaterial({
          map: makeLabelTexture('ECG', '#1e3a8a', '#93c5fd', '#60a5fa', 68, 512, 192),
          roughness: 0.4,
        })
      );
      ecgBadge.position.set(0, -0.22, 5.82);
      root.add(ecgBadge);

      // +X arm outer face = Amber/Orange "Band-Aid" placard
      const bandaidBadge = new THREE.Mesh(
        new THREE.BoxGeometry(0.08, 1.05, 2.7),
        new THREE.MeshStandardMaterial({
          map: makeLabelTexture('Band-Aid', '#d97706', '#1e293b', '#fde68a', 58, 512, 192),
          roughness: 0.4,
        })
      );
      bandaidBadge.position.set(5.82, -0.22, 0);
      root.add(bandaidBadge);

      // Optical inner window plate inside -X arm wall (reddish translucent aperture in top-left of CAD render)
      const opticalAperture = new THREE.Mesh(
        new THREE.BoxGeometry(0.10, 0.95, 2.1),
        new THREE.MeshStandardMaterial({ color: 0x991b1b, roughness: 0.35 })
      );
      opticalAperture.position.set(-5.48, -0.1, 0);
      root.add(opticalAperture);

      // 1. CENTER ESP32-WROOM-32 DEVKIT (running along X axis, antenna toward -X)
      const espGroup = new THREE.Group();
      espGroup.position.set(-0.2, -0.45, 0);
      const espPcb = new THREE.Mesh(
        new THREE.BoxGeometry(5.1, 0.16, 2.55),
        new THREE.MeshStandardMaterial({ color: 0x161e2e, roughness: 0.5, metalness: 0.15 })
      );
      espGroup.add(espPcb);

      // Metallic ESP-WROOM-32 RF shield
      const shield = new THREE.Mesh(
        new THREE.BoxGeometry(1.55, 0.28, 1.65),
        new THREE.MeshStandardMaterial({
          map: makeLabelTexture('ESP-WROOM-32', '#cbd5e1', '#1e293b', '#94a3b8', 32, 320, 320),
          roughness: 0.28,
          metalness: 0.85,
        })
      );
      shield.position.set(-1.15, 0.22, 0);
      espGroup.add(shield);

      // PCB Meander Antenna trace block
      const antPcb = new THREE.Mesh(
        new THREE.BoxGeometry(0.65, 0.14, 1.62),
        new THREE.MeshStandardMaterial({ color: 0x111827, roughness: 0.4 })
      );
      antPcb.position.set(-2.22, 0.08, 0);
      espGroup.add(antPcb);
      for (let i = 0; i < 4; i++) {
        const trace = new THREE.Mesh(new THREE.BoxGeometry(0.42, 0.02, 0.11), goldMat);
        trace.position.set(-2.24, 0.16, -0.48 + i * 0.32);
        espGroup.add(trace);
      }

      // CP2102, LDO, micro-USB, EN/BOOT buttons
      const cp2102 = new THREE.Mesh(new THREE.BoxGeometry(0.45, 0.10, 0.45), blackChipMat);
      cp2102.position.set(1.55, 0.13, -0.2);
      espGroup.add(cp2102);

      const espUsb = new THREE.Mesh(new THREE.BoxGeometry(0.55, 0.24, 0.72), silverMat);
      espUsb.position.set(2.38, 0.18, 0);
      espGroup.add(espUsb);

      // Gold header pins along both long edges
      for (let i = 0; i < 15; i++) {
        const px = -2.1 + i * 0.30;
        const p1 = new THREE.Mesh(new THREE.CylinderGeometry(0.035, 0.035, 0.55, 6), goldMat);
        p1.position.set(px, -0.15, 1.12);
        const p2 = p1.clone();
        p2.position.set(px, -0.15, -1.12);
        espGroup.add(p1, p2);
      }
      this._tagInteractive(espGroup, 'esp32');
      root.add(espGroup);
      this._parts.set('esp32', espGroup);
      this._registerExplode(espGroup, 0, 0.85, 0);

      // 2. CENTRAL 128x64 SSD1306 OLED WITH LIVE CANVAS TEXTURE
      const oledGroup = new THREE.Group();
      oledGroup.position.set(-0.05, 0.34, 0);
      const oledPcb = new THREE.Mesh(
        new THREE.BoxGeometry(2.55, 0.12, 2.35),
        new THREE.MeshStandardMaterial({ color: 0x0f172a, roughness: 0.45 })
      );
      oledGroup.add(oledPcb);

      const oledBezel = new THREE.Mesh(
        new THREE.BoxGeometry(2.35, 0.10, 1.48),
        new THREE.MeshStandardMaterial({ color: 0x04070c, roughness: 0.2, metalness: 0.3 })
      );
      oledBezel.position.set(0, 0.10, 0);
      oledGroup.add(oledBezel);

      // Ribbon flex cable
      const flexCable = new THREE.Mesh(
        new THREE.BoxGeometry(0.95, 0.04, 0.35),
        new THREE.MeshStandardMaterial({ color: 0xb45309, roughness: 0.4 })
      );
      flexCable.position.set(-1.35, 0.03, 0);
      oledGroup.add(flexCable);

      // Live canvas texture bound to OledTwinEngine.canvas
      const oledCanvas = (this.oledTwin && this.oledTwin.canvas) || this._createFallbackOledCanvas();
      this.oledTexture = new THREE.CanvasTexture(oledCanvas);
      this.oledTexture.minFilter = THREE.NearestFilter;
      this.oledTexture.magFilter = THREE.NearestFilter;

      const oledScreen = new THREE.Mesh(
        new THREE.PlaneGeometry(2.12, 1.16),
        new THREE.MeshBasicMaterial({ map: this.oledTexture })
      );
      oledScreen.rotation.x = -Math.PI / 2;
      oledScreen.position.set(0, 0.16, 0);
      oledGroup.add(oledScreen);

      for (let i = 0; i < 4; i++) {
        const pad = new THREE.Mesh(new THREE.CylinderGeometry(0.05, 0.05, 0.15, 8), goldMat);
        pad.position.set(-0.54 + i * 0.36, 0.08, 0.98);
        oledGroup.add(pad);
      }

      this._tagInteractive(oledGroup, 'oled');
      root.add(oledGroup);
      this._parts.set('oled', oledGroup);
      this._registerExplode(oledGroup, 0, 2.3, 0);

      // 3. FOUR TRANSLUCENT CAPACITIVE TOUCH MODULES AT CENTER CORNERS
      const touchTex = makeLabelTexture('TOUCH', 'rgba(180, 100, 90, 0.25)', '#1e1b18', '#57534e', 72, 256, 256);
      const touchPositions = [
        { id: 'touch1', x: 1.55, z: 1.65, label: 'BTN1' },
        { id: 'touch2', x: -1.65, z: 1.65, label: 'BTN2' },
        { id: 'touch3', x: -1.65, z: -1.65, label: 'BTN3' },
        { id: 'touch4', x: 1.55, z: -1.65, label: 'BTN4' },
      ];
      touchPositions.forEach((tp) => {
        const tg = new THREE.Group();
        tg.position.set(tp.x, -0.02, tp.z);

        const baseBoard = new THREE.Mesh(
          new THREE.BoxGeometry(1.02, 0.10, 1.02),
          new THREE.MeshStandardMaterial({ color: 0x7c2d12, roughness: 0.45 })
        );
        tg.add(baseBoard);

        for (let k = 0; k < 3; k++) {
          const pin = new THREE.Mesh(new THREE.CylinderGeometry(0.03, 0.03, 0.32, 6), goldMat);
          pin.position.set(-0.28 + k * 0.28, -0.14, 0.42);
          tg.add(pin);
        }

        const cap = new THREE.Mesh(
          new THREE.CylinderGeometry(0.42, 0.44, 0.24, 24),
          new THREE.MeshStandardMaterial({
            map: touchTex,
            color: 0xf8fafc,
            transparent: true,
            opacity: 0.72,
            roughness: 0.15,
            metalness: 0.05,
          })
        );
        cap.position.set(0, 0.17, 0);
        tg.add(cap);
        this._touchCaps[tp.id] = { cap, baseY: 0.17 };

        this._tagInteractive(tg, tp.id);
        root.add(tg);
        this._parts.set(tp.id, tg);
        this._registerExplode(tg, tp.x * 0.25, 1.65, tp.z * 0.25);
      });

      // 4. FRONT-LEFT ARM (+Z): RED SPARKFUN AD8232 ECG + 3.5 MM TRS JACK
      const adGroup = new THREE.Group();
      adGroup.position.set(0, -0.78, 3.65);
      const adPcb = new THREE.Mesh(
        new THREE.BoxGeometry(2.35, 0.14, 2.35),
        new THREE.MeshStandardMaterial({
          map: makeLabelTexture('sparkfun AD8232', '#b91c1c', '#fee2e2', '#fca5a5', 42, 384, 384),
          roughness: 0.42,
        })
      );
      adGroup.add(adPcb);

      const adChip = new THREE.Mesh(new THREE.BoxGeometry(0.46, 0.10, 0.46), blackChipMat);
      adChip.position.set(0, 0.12, -0.15);
      adGroup.add(adChip);

      // 3.5 mm black audio jack facing outer end
      const trsBody = new THREE.Mesh(
        new THREE.BoxGeometry(0.85, 0.56, 1.15),
        new THREE.MeshStandardMaterial({ color: 0x1e293b, roughness: 0.4 })
      );
      trsBody.position.set(0, 0.30, 1.05);
      const trsRing = new THREE.Mesh(
        new THREE.CylinderGeometry(0.24, 0.24, 0.18, 16),
        silverMat
      );
      trsRing.rotation.x = Math.PI / 2;
      trsRing.position.set(0, 0.30, 1.63);
      adGroup.add(trsBody, trsRing);

      // Lead status LED on AD8232
      this.ecgLedMat = new THREE.MeshStandardMaterial({
        color: 0x10b981,
        emissive: 0x10b981,
        emissiveIntensity: 0.6,
      });
      const ecgLed = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.08, 0.14), this.ecgLedMat);
      ecgLed.position.set(-0.7, 0.11, -0.6);
      adGroup.add(ecgLed);

      this._tagInteractive(adGroup, 'ad8232');
      root.add(adGroup);
      this._parts.set('ad8232', adGroup);
      this._registerExplode(adGroup, 0, 1.0, 0.85);

      // 5. FRONT-RIGHT ARM (+X): BLUE MLX90614 INFRARED THERMOMETER
      const mlxGroup = new THREE.Group();
      mlxGroup.position.set(4.15, -0.78, 0);
      const mlxPcb = new THREE.Mesh(
        new THREE.BoxGeometry(1.75, 0.14, 1.75),
        new THREE.MeshStandardMaterial({ color: 0x1d4ed8, roughness: 0.38 })
      );
      mlxGroup.add(mlxPcb);

      const to39Base = new THREE.Mesh(new THREE.CylinderGeometry(0.46, 0.46, 0.14, 24), silverMat);
      to39Base.position.set(0.1, 0.14, 0);
      const to39Cap = new THREE.Mesh(new THREE.CylinderGeometry(0.36, 0.36, 0.34, 24), silverMat);
      to39Cap.position.set(0.1, 0.36, 0);
      const irLens = new THREE.Mesh(
        new THREE.CylinderGeometry(0.22, 0.22, 0.06, 20),
        new THREE.MeshStandardMaterial({ color: 0x312e81, roughness: 0.15, metalness: 0.7 })
      );
      irLens.position.set(0.1, 0.54, 0);
      mlxGroup.add(to39Base, to39Cap, irLens);

      for (let i = 0; i < 4; i++) {
        const pin = new THREE.Mesh(new THREE.CylinderGeometry(0.04, 0.04, 0.42, 8), silverMat);
        pin.position.set(-0.66, 0.06, -0.54 + i * 0.36);
        mlxGroup.add(pin);
      }

      this._tagInteractive(mlxGroup, 'mlx90614');
      root.add(mlxGroup);
      this._parts.set('mlx90614', mlxGroup);
      this._registerExplode(mlxGroup, 0.85, 1.0, 0);

      // 6. BACK-LEFT ARM (-X): PURPLE GY-MAX30102 OPTICAL PPG SENSOR
      const maxGroup = new THREE.Group();
      maxGroup.position.set(-3.95, -0.82, 0);
      const maxPcb = new THREE.Mesh(
        new THREE.BoxGeometry(1.55, 0.14, 1.55),
        new THREE.MeshStandardMaterial({ color: 0x6d28d9, roughness: 0.36 })
      );
      maxGroup.add(maxPcb);

      const maxWindow = new THREE.Mesh(new THREE.BoxGeometry(0.58, 0.14, 0.38), blackChipMat);
      maxWindow.position.set(0, 0.14, 0);
      maxGroup.add(maxWindow);

      this.ppgRedMat = new THREE.MeshStandardMaterial({
        color: 0xff2244,
        emissive: 0xff1133,
        emissiveIntensity: 1.4,
      });
      this.ppgIrMat = new THREE.MeshStandardMaterial({
        color: 0xc026d3,
        emissive: 0xa21caf,
        emissiveIntensity: 0.9,
      });
      const ledRed = new THREE.Mesh(new THREE.SphereGeometry(0.11, 12, 12), this.ppgRedMat);
      ledRed.position.set(-0.12, 0.22, 0);
      const ledIr = new THREE.Mesh(new THREE.SphereGeometry(0.11, 12, 12), this.ppgIrMat);
      ledIr.position.set(0.12, 0.22, 0);
      maxGroup.add(ledRed, ledIr);

      // Translucent fingertip target indicator
      this.fingerIndicator = new THREE.Mesh(
        new THREE.SphereGeometry(0.36, 16, 12),
        new THREE.MeshStandardMaterial({
          color: 0xfda4af,
          transparent: true,
          opacity: 0.35,
          roughness: 0.4,
        })
      );
      this.fingerIndicator.scale.set(1.2, 0.55, 0.95);
      this.fingerIndicator.position.set(0, 0.46, 0);
      maxGroup.add(this.fingerIndicator);

      this._tagInteractive(maxGroup, 'max30102');
      root.add(maxGroup);
      this._parts.set('max30102', maxGroup);
      this._registerExplode(maxGroup, -0.85, 1.0, 0);

      // 7. BACK-RIGHT ARM (-Z): 503450 1000MAH LIPO + TP4056 MICRO-USB CHARGER
      const pwrGroup = new THREE.Group();
      pwrGroup.position.set(0, -0.82, -3.75);

      const lipo = new THREE.Mesh(
        new THREE.BoxGeometry(2.35, 0.42, 2.35),
        new THREE.MeshStandardMaterial({
          map: makeLabelTexture('503450 1000mAh HKYC', '#e2e8f0', '#0f172a', '#94a3b8', 36, 512, 384),
          roughness: 0.32,
          metalness: 0.55,
        })
      );
      lipo.position.set(0, 0.05, 0.22);
      pwrGroup.add(lipo);

      const tp4056 = new THREE.Mesh(
        new THREE.BoxGeometry(1.55, 0.14, 1.65),
        new THREE.MeshStandardMaterial({ color: 0x1e293b, roughness: 0.42 })
      );
      tp4056.position.set(0, 0.32, -0.92);
      pwrGroup.add(tp4056);

      const usbPort = new THREE.Mesh(new THREE.BoxGeometry(0.68, 0.26, 0.48), silverMat);
      usbPort.position.set(0, 0.48, -1.62);
      pwrGroup.add(usbPort);

      this.chrgLedMat = new THREE.MeshStandardMaterial({
        color: 0x334155,
        emissive: 0xef4444,
        emissiveIntensity: 0.0,
      });
      const chrgLed = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.08, 0.14), this.chrgLedMat);
      chrgLed.position.set(-0.45, 0.42, -1.25);
      pwrGroup.add(chrgLed);

      this._tagInteractive(pwrGroup, 'power');
      root.add(pwrGroup);
      this._parts.set('power', pwrGroup);
      this._registerExplode(pwrGroup, 0, 1.0, -0.85);
    }

    _createFallbackOledCanvas() {
      const c = document.createElement('canvas');
      c.width = 128;
      c.height = 64;
      const ctx = c.getContext('2d');
      ctx.fillStyle = '#03080d';
      ctx.fillRect(0, 0, 128, 64);
      ctx.fillStyle = '#d9f7ff';
      ctx.font = 'bold 10px monospace';
      ctx.fillText('SWASTHYASETU AI', 12, 24);
      ctx.fillText('SSAI-SENSE-01', 18, 42);
      return c;
    }

    _bindPointerControls() {
      const dom = this.renderer.domElement;
      const THREE = global.THREE;
      const raycaster = new THREE.Raycaster();
      const pointer = new THREE.Vector2();

      let pointers = new Map();
      let isDragging = false;
      let dragButton = 0;
      let startX = 0, startY = 0;
      let prevX = 0, prevY = 0;
      let movedDist = 0;
      let lastPinchDist = null;

      const getPinchDist = () => {
        const pts = [...pointers.values()];
        if (pts.length < 2) return null;
        return Math.hypot(pts[0].x - pts[1].x, pts[0].y - pts[1].y);
      };

      dom.tabIndex = 0;
      dom.style.outline = 'none';
      dom.addEventListener('pointerdown', (e) => {
        dom.focus({ preventScroll: true });
        dom.setPointerCapture(e.pointerId);
        pointers.set(e.pointerId, { x: e.clientX, y: e.clientY });
        isDragging = true;
        dragButton = e.button;
        startX = prevX = e.clientX;
        startY = prevY = e.clientY;
        movedDist = 0;
        lastPinchDist = getPinchDist();
        dom.style.cursor = 'grabbing';
      });

      dom.addEventListener('pointermove', (e) => {
        if (pointers.has(e.pointerId)) {
          pointers.set(e.pointerId, { x: e.clientX, y: e.clientY });
        }

        if (pointers.size === 2) {
          const d = getPinchDist();
          if (d !== null && lastPinchDist !== null) {
            const delta = lastPinchDist - d;
            this.targetSpherical.radius = Math.max(8, Math.min(28, this.targetSpherical.radius + delta * 0.04));
          }
          lastPinchDist = d;
          return;
        }

        if (!isDragging) return;
        const dx = e.clientX - prevX;
        const dy = e.clientY - prevY;
        prevX = e.clientX;
        prevY = e.clientY;
        movedDist += Math.hypot(dx, dy);

        if (dragButton === 2 || e.shiftKey) {
          this.targetPan.x = Math.max(-4, Math.min(4, this.targetPan.x - dx * 0.015));
          this.targetPan.z = Math.max(-4, Math.min(4, this.targetPan.z - dy * 0.015));
        } else {
          this.targetSpherical.theta -= dx * 0.0085;
          this.targetSpherical.phi = Math.max(0.18, Math.min(1.48, this.targetSpherical.phi - dy * 0.0075));
        }
      });

      const endPointer = (e) => {
        pointers.delete(e.pointerId);
        lastPinchDist = null;
        if (pointers.size === 0) {
          if (isDragging && movedDist < 7 && dragButton === 0) {
            const rect = dom.getBoundingClientRect();
            pointer.x = ((e.clientX - rect.left) / rect.width) * 2 - 1;
            pointer.y = -((e.clientY - rect.top) / rect.height) * 2 + 1;
            raycaster.setFromCamera(pointer, this.camera);
            const hits = raycaster.intersectObjects(this._interactables, false);
            if (hits.length > 0) {
              const partId = hits[0].object.userData.partId;
              if (partId) this._handlePartClick(partId);
            }
          }
          isDragging = false;
          dom.style.cursor = 'grab';
        }
      };

      dom.addEventListener('pointerup', endPointer);
      dom.addEventListener('pointercancel', endPointer);
      dom.addEventListener('contextmenu', (e) => e.preventDefault());

      dom.addEventListener('pointerleave', () => {
        if (!isDragging && dom === document.activeElement) dom.blur();
      });

      dom.addEventListener('wheel', (e) => {
        // Only intercept wheel zoom when canvas is actively focused or Ctrl/Cmd held,
        // so normal scrolling past the 3D panel on index.html never gets trapped.
        if (dom !== document.activeElement && !e.ctrlKey && !e.metaKey) return;
        e.preventDefault();
        this.targetSpherical.radius = Math.max(8, Math.min(28, this.targetSpherical.radius + e.deltaY * 0.01));
      }, { passive: false });

      dom.addEventListener('dblclick', () => this.setCameraPreset('iso'));
    }

    _handlePartClick(partId) {
      this.selectPart(partId);
      // Instant physical button press on TOUCH pads
      if (partId === 'touch1' || partId === 'touch2' || partId === 'touch3' || partId === 'touch4') {
        this._animateTouchPress(partId);
        if (this.oledTwin) this.oledTwin.pressButton(partId.replace('touch', 'btn'));
        if (this.onPartAction) this.onPartAction('touch', partId);
      }
    }

    _animateTouchPress(partId) {
      const entry = this._touchCaps[partId];
      if (!entry) return;
      entry.cap.position.y = entry.baseY - 0.09;
      setTimeout(() => {
        entry.cap.position.y = entry.baseY;
      }, 150);
    }

    selectPart(partId) {
      this.selectedPartId = partId;
      const info = PARTS_CATALOG[partId] || PARTS_CATALOG.esp32;
      if (this.onSelectPart) this.onSelectPart(info);
    }

    setCameraPreset(preset) {
      this.targetPan = { x: 0, y: 0, z: 0 };
      if (preset === 'iso') {
        this.targetSpherical = { theta: 0.72, phi: 0.86, radius: 17.2 };
      } else if (preset === 'top') {
        this.targetSpherical = { theta: 0.01, phi: 0.20, radius: 16.0 };
      } else if (preset === 'oled') {
        this.targetSpherical = { theta: 0.45, phi: 0.55, radius: 9.8 };
      } else if (preset === 'ecg') {
        this.targetSpherical = { theta: 0.25, phi: 0.78, radius: 12.2 };
        this.targetPan = { x: 0, y: 0, z: 2.2 };
      } else if (preset === 'optical') {
        this.targetSpherical = { theta: -0.95, phi: 0.80, radius: 12.5 };
        this.targetPan = { x: -1.5, y: 0, z: -1.0 };
      }
    }

    setExplode(factor01) {
      this.explodeFactor = Math.max(0, Math.min(1, Number(factor01) || 0));
      for (const item of this._explodeTargets) {
        item.obj.position.set(
          item.base.x + item.delta.x * this.explodeFactor,
          item.base.y + item.delta.y * this.explodeFactor,
          item.base.z + item.delta.z * this.explodeFactor
        );
      }
    }

    setXray(enabled) {
      this.xrayMode = !!enabled;
      for (const m of this._shellMeshes) {
        m.material.transparent = this.xrayMode;
        m.material.opacity = this.xrayMode ? 0.24 : 1.0;
        m.material.needsUpdate = true;
      }
    }

    setAutoRotate(enabled) {
      this.autoRotate = !!enabled;
    }

    resize() {
      if (!this.webglAvailable || !this.container || !this.renderer) return;
      const w = Math.max(240, this.container.clientWidth || 540);
      const h = Math.max(240, this.container.clientHeight || 420);
      this.camera.aspect = w / h;
      this.camera.updateProjectionMatrix();
      this.renderer.setSize(w, h);
    }

    _syncHardwareVisuals() {
      if (this.oledTexture) this.oledTexture.needsUpdate = true;
      if (!this.oledTwin) return;

      const s = this.oledTwin;
      const mlxPart = this._parts.get('mlx90614');
      if (mlxPart) {
        mlxPart.traverse((c) => {
          if (c.isMesh && c.material) {
            c.material.transparent = !s.mlxFound;
            c.material.opacity = s.mlxFound ? 1.0 : 0.22;
          }
        });
      }
      const ppgOn = (s.sysState === 1 || s.sysState === 4) && s.maxFound;
      if (this.ppgRedMat) this.ppgRedMat.emissiveIntensity = ppgOn ? 2.4 : 0.25;
      if (this.ppgIrMat) this.ppgIrMat.emissiveIntensity = ppgOn ? 1.5 : 0.15;
      if (this.fingerIndicator) this.fingerIndicator.visible = !!s.fingerPresent;

      if (this.chrgLedMat) {
        this.chrgLedMat.emissiveIntensity = s.chargerConnected ? 2.2 : 0.0;
      }
      if (this.ecgLedMat) {
        if (s.chargerConnected || s.leadOff) {
          this.ecgLedMat.color.setHex(0xef4444);
          this.ecgLedMat.emissive.setHex(0xef4444);
        } else {
          this.ecgLedMat.color.setHex(0x10b981);
          this.ecgLedMat.emissive.setHex(0x10b981);
        }
      }
    }

    _startLoop() {
      const tick = () => {
        if (!this.webglAvailable) return;
        if (this.autoRotate) this.targetSpherical.theta += 0.004;

        // Smooth damping
        const k = 0.14;
        this.spherical.theta += (this.targetSpherical.theta - this.spherical.theta) * k;
        this.spherical.phi += (this.targetSpherical.phi - this.spherical.phi) * k;
        this.spherical.radius += (this.targetSpherical.radius - this.spherical.radius) * k;
        this.panOffset.x += (this.targetPan.x - this.panOffset.x) * k;
        this.panOffset.z += (this.targetPan.z - this.panOffset.z) * k;

        const r = this.spherical.radius;
        const sinPhi = Math.sin(this.spherical.phi);
        this.camera.position.set(
          this.panOffset.x + r * sinPhi * Math.sin(this.spherical.theta),
          r * Math.cos(this.spherical.phi),
          this.panOffset.z + r * sinPhi * Math.cos(this.spherical.theta)
        );
        this.camera.lookAt(this.panOffset.x, 0, this.panOffset.z);

        this._syncHardwareVisuals();
        this.renderer.render(this.scene, this.camera);
        this._rafId = requestAnimationFrame(tick);
      };
      this._rafId = requestAnimationFrame(tick);
    }

    dispose() {
      if (this._rafId) cancelAnimationFrame(this._rafId);
      if (this._resizeObs) this._resizeObs.disconnect();
      if (this.renderer) this.renderer.dispose();
    }
  }

  global.SSAIHardware3D = { Hardware3DViewer, PARTS_CATALOG };
})(typeof window !== 'undefined' ? window : globalThis);
