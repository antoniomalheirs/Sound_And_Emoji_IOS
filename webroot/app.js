// Sound_And_Emoji_IOS — WebUI Application Logic
// Compatible with KernelSU, APatch, MMRL, and standalone browser preview

const DEFAULT_CONFIG = {
  version: 1,
  sounds: {
    charging: {
      enabled: true,
      name: "Carregamento & Bateria",
      description: "Conexão do carregador e bateria",
      iconClass: "icon-charging",
      icon: "⚡"
    },
    lock_unlock: {
      enabled: true,
      name: "Bloqueio & Desbloqueio",
      description: "Bloqueio e desbloqueio de tela",
      iconClass: "icon-lock",
      icon: "🔒"
    },
    keyboard: {
      enabled: true,
      name: "Teclado & Digitação",
      description: "Cliques de teclas e digitação",
      iconClass: "icon-keyboard",
      icon: "⌨️"
    },
    camera: {
      enabled: true,
      name: "Câmera & Gravação",
      description: "Obturador, foco e capturas de tela",
      iconClass: "icon-camera",
      icon: "📸"
    },
    touch: {
      enabled: true,
      name: "Toque & Interface",
      description: "Cliques do sistema e volume",
      iconClass: "icon-touch",
      icon: "👆"
    },
    ringtones: {
      enabled: true,
      name: "Toques de Chamada",
      description: "Reflection e toques oficiais iOS",
      iconClass: "icon-ringtone",
      icon: "📞"
    },
    notifications: {
      enabled: true,
      name: "Notificações",
      description: "Alertas de mensagens e avisos",
      iconClass: "icon-notification",
      icon: "💬"
    },
    alarms: {
      enabled: true,
      name: "Alarmes",
      description: "Alarmes clássicos e Bedtime",
      iconClass: "icon-alarm",
      icon: "⏰"
    }
  },
  visual: {
    emojis: {
      enabled: true,
      name: "Emojis iOS",
      description: "Emojis Apple oficiais e bandeiras",
      iconClass: "icon-emoji",
      icon: "😀"
    },
    fonts: {
      enabled: true,
      name: "Fonte SF Pro Display",
      description: "Tipografia oficial em 9 pesos",
      iconClass: "icon-font",
      icon: "🔤"
    }
  }
};

let currentConfig = JSON.parse(JSON.stringify(DEFAULT_CONFIG));
let isDemoMode = false;
let cachedDeviceInfo = null;
let cachedStatusData = null;
let isConnected = false;
let immutabilityState = "unverified";

// ── Sound Category SVG Icons ──
const SOUND_SVGS = {
  charging: '<svg viewBox="0 0 24 24" width="18" height="18" fill="currentColor"><path d="M11 21h-1l1-7H7.5c-.88 0-.33-.75-.31-.78C8.48 10.94 10.42 7.54 13.01 3h1l-1 7h3.51c.4 0 .62.19.4.66C12.97 17.55 11 21 11 21z"/></svg>',
  lock_unlock: '<svg viewBox="0 0 24 24" width="18" height="18" fill="currentColor"><path d="M18 8h-1V6c0-2.76-2.24-5-5-5S7 3.24 7 6v2H6c-1.1 0-2 .9-2 2v10c0 1.1.9 2 2 2h12c1.1 0 2-.9 2-2V10c0-1.1-.9-2-2-2zm-6 9c-1.1 0-2-.9-2-2s.9-2 2-2 2 .9 2 2-.9 2-2 2zm3.1-9H8.9V6c0-1.71 1.39-3.1 3.1-3.1 1.71 0 3.1 1.39 3.1 3.1v2z"/></svg>',
  keyboard: '<svg viewBox="0 0 24 24" width="18" height="18" fill="currentColor"><path d="M20 5H4c-1.1 0-1.99.9-1.99 2L2 17c0 1.1.9 2 2 2h16c1.1 0 2-.9 2-2V7c0-1.1-.9-2-2-2zm-9 3h2v2h-2V8zm0 3h2v2h-2v-2zM8 8h2v2H8V8zm0 3h2v2H8v-2zM5 11h2v2H5v-2zm0-3h2v2H5V8zm3 7v-2h8v2H8zm6-4h2v2h-2v-2zm0-3h2v2h-2V8zm3 3h2v2h-2v-2zm0-3h2v2h-2V8z"/></svg>',
  camera: '<svg viewBox="0 0 24 24" width="18" height="18" fill="currentColor"><path d="M12 15.2a3.2 3.2 0 100-6.4 3.2 3.2 0 000 6.4z"/><path d="M9 2L7.17 4H4c-1.1 0-2 .9-2 2v12c0 1.1.9 2 2 2h16c1.1 0 2-.9 2-2V6c0-1.1-.9-2-2-2h-3.17L15 2H9zm3 15c-2.76 0-5-2.24-5-5s2.24-5 5-5 5 2.24 5 5-2.24 5-5 5z"/></svg>',
  touch: '<svg viewBox="0 0 24 24" width="18" height="18" fill="currentColor"><path d="M9 11.24V7.5a2.5 2.5 0 015 0v3.74c1.21-.81 2-2.18 2-3.74C16 5.01 13.99 3 11.5 3S7 5.01 7 7.5c0 1.56.79 2.93 2 3.74zm9.84 4.63l-4.54-2.26c-.17-.07-.35-.11-.54-.11H13v-6a1.5 1.5 0 00-3 0v10.74l-3.43-.72c-.08-.01-.15-.03-.24-.03-.31 0-.59.13-.79.33l-.79.8 4.94 4.94c.27.27.65.44 1.06.44h6.79c.75 0 1.33-.55 1.44-1.28l.75-5.27c.01-.07.02-.14.02-.2 0-.62-.38-1.16-.91-1.38z"/></svg>',
  ringtones: '<svg viewBox="0 0 24 24" width="18" height="18" fill="currentColor"><path d="M20.01 15.38c-1.23 0-2.42-.2-3.53-.56a.977.977 0 00-1.01.24l-1.57 1.97c-2.83-1.35-5.48-3.9-6.89-6.83l1.95-1.66c.27-.28.35-.67.24-1.02-.37-1.11-.56-2.3-.56-3.53 0-.54-.45-.99-.99-.99H4.19C3.65 3 3 3.24 3 3.99 3 13.28 10.73 21 20.01 21c.71 0 .99-.63.99-1.18v-3.45c0-.54-.45-.99-.99-.99z"/></svg>',
  notifications: '<svg viewBox="0 0 24 24" width="18" height="18" fill="currentColor"><path d="M12 22c1.1 0 2-.9 2-2h-4c0 1.1.89 2 2 2zm6-6v-5c0-3.07-1.64-5.64-4.5-6.32V4c0-.83-.67-1.5-1.5-1.5s-1.5.67-1.5 1.5v.68C7.63 5.36 6 7.92 6 11v5l-2 2v1h16v-1l-2-2z"/></svg>',
  alarms: '<svg viewBox="0 0 24 24" width="18" height="18" fill="currentColor"><path d="M22 5.72l-4.6-3.86-1.29 1.53 4.6 3.86L22 5.72zM7.88 3.39L6.6 1.86 2 5.71l1.29 1.53 4.59-3.85zM12.5 8H11v6l4.75 2.85.75-1.23-4-2.37V8zM12 4c-4.97 0-9 4.03-9 9s4.03 9 9 9 9-4.03 9-9-4.03-9-9-9zm0 16c-3.87 0-7-3.13-7-7s3.13-7 7-7 7 3.13 7 7-3.13 7-7 7z"/></svg>'
};

// ── Root Command Execution Bridge ──
let callbackCounter = 0;
function getUniqueCallbackName(prefix) {
  return `${prefix}_callback_${Date.now()}_${callbackCounter++}`;
}

function execRoot(command, options = {}) {
  if (isDemoMode) {
    console.log("[DEMO EXEC]", command);
    return Promise.resolve({ errno: 0, stdout: "", stderr: "" });
  }

  const timeoutMs = (options && options.timeout) || 10000;

  // 1. MMRL Bridge
  if (window.mmrl && typeof window.mmrl.exec === "function") {
    try {
      const p = window.mmrl.exec(command);
      if (p && typeof p.then === "function") {
        return Promise.race([
          p.then((res) => (typeof res === "object" ? res : { errno: 0, stdout: String(res || ""), stderr: "" })),
          new Promise((resolve) => setTimeout(() => resolve({ errno: -1, stdout: "", stderr: "timeout" }), timeoutMs))
        ]);
      }
    } catch (e) {
      console.warn("mmrl.exec error:", e);
    }
  }

  // 2. KernelSU / APatch / WebUI X Bridge
  const ksuObj = window.ksu || window.$Sound_And_Emoji_IOS || (typeof ksu !== "undefined" ? ksu : null);
  if (ksuObj && typeof ksuObj.exec === "function") {
    return new Promise((resolve) => {
      const cbName = getUniqueCallbackName("exec");
      let finished = false;

      const finish = (result) => {
        if (!finished) {
          finished = true;
          clearTimeout(timer);
          try { delete window[cbName]; } catch (e) {}
          resolve(result);
        }
      };

      const timer = setTimeout(() => {
        finish({ errno: -1, stdout: "", stderr: "timeout" });
      }, timeoutMs);

      // Register callback on window in case native callback style is invoked
      window[cbName] = (errno, stdout, stderr) => {
        finish({ errno: typeof errno === "number" ? errno : 0, stdout: stdout || "", stderr: stderr || "" });
      };

      try {
        let ret;
        try {
          // 1. Native 3-arg: (command, optionsJson, cbName)
          ret = ksuObj.exec(command, JSON.stringify(options || {}), cbName);
        } catch (callErr1) {
          try {
            // 2. Native 2-arg: (command, cbName)
            ret = ksuObj.exec(command, cbName);
          } catch (callErr2) {
            try {
              // 3. Wrapper returning promise: (command, options)
              ret = ksuObj.exec(command, options || {});
            } catch (callErr3) {
              ret = ksuObj.exec(command);
            }
          }
        }

        // If exec returned a Promise (modern KernelSU wrapper), await resolution
        if (ret && typeof ret.then === "function") {
          ret.then((res) => {
            if (res && typeof res === "object") {
              finish({ errno: res.errno || 0, stdout: res.stdout || "", stderr: res.stderr || "" });
            } else {
              finish({ errno: 0, stdout: String(ret || ""), stderr: "" });
            }
          }).catch((err) => {
            finish({ errno: -1, stdout: "", stderr: String(err) });
          });
        }
      } catch (err) {
        finish({ errno: -1, stdout: "", stderr: String(err) });
      }
    });
  }

  return Promise.resolve({ errno: -1, stdout: "", stderr: "No root manager detected." });
}

// ── UTF-8 Safe Base64 Helper ──
function toBase64(str) {
  return btoa(
    encodeURIComponent(str).replace(/%([0-9A-F]{2})/g, function (match, p1) {
      return String.fromCharCode("0x" + p1);
    })
  );
}

// ── Toast Notification Helper ──
let toastTimer = null;

function dismissToast() {
  const toast = document.getElementById("toast");
  if (!toast) return;
  toast.classList.remove("show");
  if (toastTimer) {
    clearTimeout(toastTimer);
    toastTimer = null;
  }
}

function showToast(message, icon = "✓", duration = 2000) {
  const toast = document.getElementById("toast");
  if (!toast) return;
  const toastMsg = document.getElementById("toast-message");
  const toastIcon = document.getElementById("toast-icon");
  if (toastIcon) toastIcon.textContent = icon;
  if (toastMsg) toastMsg.textContent = message;

  if (toastTimer) {
    clearTimeout(toastTimer);
    toastTimer = null;
  }

  // Force reflow so rapid-fire notifications restart animation immediately
  toast.classList.remove("show");
  void toast.offsetWidth;
  toast.classList.add("show");

  toastTimer = setTimeout(() => {
    dismissToast();
  }, duration);
}

// ── Render Toggles ──
function renderUI() {
  const soundsContainer = document.getElementById("sounds-container");
  const visualContainer = document.getElementById("visual-container");

  soundsContainer.innerHTML = "";
  visualContainer.innerHTML = "";

  // Render Sound Items
  Object.keys(currentConfig.sounds).forEach((key) => {
    const item = currentConfig.sounds[key];
    const row = document.createElement("div");
    row.className = "item-row";
    const soundName = typeof t === "function" ? t("sound_" + key + "_name", item.name) : item.name;
    const soundDesc = typeof t === "function" ? t("sound_" + key + "_desc", item.description) : item.description;
    row.innerHTML = `
      <div class="icon-box ${item.iconClass || "icon-touch"}">${SOUND_SVGS[key] || item.icon || "🔊"}</div>
      <div class="item-meta">
        <div class="item-title">${soundName}</div>
        <div class="item-desc">${soundDesc}</div>
      </div>
      <label class="switch">
        <input type="checkbox" id="sound_${key}" ${item.enabled ? "checked" : ""}>
        <span class="slider"></span>
      </label>
    `;

    const input = row.querySelector("input");
    const meta = row.querySelector(".item-meta");
    const icon = row.querySelector(".icon-box");

    const toggle = () => {
      input.checked = !input.checked;
      item.enabled = input.checked;
      updateCounters();
      markUnsavedChanges();
    };

    meta.addEventListener("click", toggle);
    icon.addEventListener("click", toggle);

    input.addEventListener("change", () => {
      item.enabled = input.checked;
      updateCounters();
      markUnsavedChanges();
    });

    soundsContainer.appendChild(row);
  });

  // Render Visual Items
  Object.keys(currentConfig.visual).forEach((key) => {
    const item = currentConfig.visual[key];
    const row = document.createElement("div");
    row.className = "item-row";
    const visualName = typeof t === "function" ? t("visual_" + key + "_name", item.name) : item.name;
    const visualDesc = typeof t === "function" ? t("visual_" + key + "_desc", item.description) : item.description;
    row.innerHTML = `
      <div class="icon-box ${item.iconClass || "icon-font"}">${item.icon || "🎨"}</div>
      <div class="item-meta">
        <div class="item-title">${visualName}</div>
        <div class="item-desc">${visualDesc}</div>
      </div>
      <label class="switch">
        <input type="checkbox" id="visual_${key}" ${item.enabled ? "checked" : ""}>
        <span class="slider"></span>
      </label>
    `;

    const input = row.querySelector("input");
    const meta = row.querySelector(".item-meta");
    const icon = row.querySelector(".icon-box");

    const toggle = () => {
      input.checked = !input.checked;
      item.enabled = input.checked;
      updateCounters();
      markUnsavedChanges();
    };

    meta.addEventListener("click", toggle);
    icon.addEventListener("click", toggle);

    input.addEventListener("change", () => {
      item.enabled = input.checked;
      updateCounters();
      markUnsavedChanges();
    });

    visualContainer.appendChild(row);
  });

  updateCounters();
}

function updateCounters() {
  const activeLabel = typeof t === "function" ? t("badge_active", "ATIVOS") : "ATIVOS";
  const soundKeys = Object.keys(currentConfig.sounds);
  const activeSounds = soundKeys.filter((k) => currentConfig.sounds[k].enabled).length;
  const soundCounter = document.getElementById("sounds-counter");
  if (soundCounter) soundCounter.textContent = `${activeSounds}/${soundKeys.length} ${activeLabel}`;
  const badgeSounds = document.getElementById("badge-sounds");
  if (badgeSounds) badgeSounds.textContent = `${activeSounds}/${soundKeys.length}`;

  const visualKeys = Object.keys(currentConfig.visual);
  const activeVisual = visualKeys.filter((k) => currentConfig.visual[k].enabled).length;
  const visualCounter = document.getElementById("visual-counter");
  if (visualCounter) visualCounter.textContent = `${activeVisual}/${visualKeys.length} ${activeLabel}`;
  const badgeVisual = document.getElementById("badge-visual");
  if (badgeVisual) badgeVisual.textContent = `${activeVisual}/${visualKeys.length}`;
}

// ── Device & Environment Information ──
function renderDeviceInfo() {
  const modelEl = document.getElementById("device-model");
  const manufEl = document.getElementById("device-manuf");
  const romEl = document.getElementById("rom-name");
  const typeEl = document.getElementById("rom-type");
  const verEl = document.getElementById("android-ver");
  const mountEl = document.getElementById("mount-strat");
  const envBadge = document.getElementById("env-badge");

  if (isDemoMode) {
    if (envBadge) envBadge.textContent = typeof t === "function" ? t("env_demo", "Modo Demonstração (PC)") : "Modo Demonstração (PC)";
    if (modelEl) modelEl.textContent = "Realme GT Neo 3 (RMX3560)";
    if (manufEl) manufEl.textContent = "Realme (Oplus)";
    if (romEl) romEl.textContent = "Realme UI 5.0";
    if (typeEl) typeEl.textContent = "Stock OEM";
    if (verEl) verEl.textContent = "Android 14 (API 34)";
    if (mountEl) mountEl.textContent = "OverlayFS";
    return;
  }

  if (cachedDeviceInfo) {
    const d = cachedDeviceInfo;
    if (d.full_device_name && modelEl) modelEl.textContent = d.full_device_name;
    if (d.brand_display && manufEl) manufEl.textContent = d.brand_display;
    if (d.rom_name && romEl) romEl.textContent = d.rom_name;
    if (d.rom_type && typeEl) {
      typeEl.textContent = d.rom_type;
      if (d.rom_type.includes("AOSP")) {
        typeEl.style.color = "var(--accent-blue)";
        typeEl.style.background = "rgba(10, 132, 255, 0.12)";
        typeEl.style.borderColor = "rgba(10, 132, 255, 0.25)";
      } else if (d.rom_type.includes("Port") || d.rom_type.includes("Mod")) {
        typeEl.style.color = "var(--accent-orange)";
        typeEl.style.background = "rgba(255, 159, 10, 0.12)";
        typeEl.style.borderColor = "rgba(255, 159, 10, 0.25)";
      }
    }
    if (d.android_version && verEl) verEl.textContent = `Android ${d.android_version} (API ${d.api_level || "?"})`;
    if (d.mount_strategy && mountEl) mountEl.textContent = d.mount_strategy;
    if (d.root_manager && d.root_manager !== "Unknown Root" && d.root_manager !== "Root Desconhecido" && envBadge) {
      envBadge.textContent = `${d.root_manager} ${d.root_version || ""}`.trim();
    }
  } else if (!isConnected) {
    if (envBadge) envBadge.textContent = typeof t === "function" ? t("env_connecting", "Conectando...") : "Conectando...";
    if (modelEl) modelEl.textContent = typeof t === "function" ? t("chip_device", "Dispositivo") : "Dispositivo";
    if (manufEl) manufEl.textContent = typeof t === "function" ? t("chip_manuf", "Fabricante") : "Fabricante";
    if (romEl) romEl.textContent = typeof t === "function" ? t("chip_rom", "ROM") : "ROM";
  }
}

// ── Service Status Badges ──
function renderStatusBadges() {
  const s = cachedStatusData;
  const isAct = s && s.watcher ? (s.watcher.includes("Active") || s.watcher.includes("Ativo")) : true;
  const wBadge = document.getElementById("stat-watcher");
  if (wBadge) {
    wBadge.textContent = isAct
      ? (typeof t === "function" ? t("status_active", "Ativo") : "Ativo")
      : (typeof t === "function" ? t("status_inactive", "Inativo") : "Inativo");
    wBadge.className = isAct ? "status-badge badge-success" : "status-badge badge-neutral";
  }

  const updateBadge = (id, ok) => {
    const el = document.getElementById(id);
    if (!el) return;
    el.textContent = ok
      ? (typeof t === "function" ? t("status_ok", "✓ OK") : "✓ OK")
      : (typeof t === "function" ? t("status_pending", "Pendente") : "Pendente");
    el.className = ok ? "status-badge badge-success" : "status-badge badge-neutral";
  };

  updateBadge("stat-install", s ? !!s.install : true);
  updateBadge("stat-postfs", s ? !!s.premount : true);
  updateBadge("stat-postmount", s ? !!s.postmount : true);
  updateBadge("stat-service", s ? !!s.service : true);
  updateBadge("stat-boot", s ? !!s.boot : true);
}

// ── Immutability State ──
function renderImmutabilityState() {
  const btnLock = document.getElementById("btn-verify-immutability");
  const lockDesc = document.getElementById("immutability-desc");
  if (!btnLock) return;

  if (immutabilityState === "locked") {
    btnLock.setAttribute("data-state", "locked");
    btnLock.className = "btn-action-trigger action-success";
    btnLock.innerHTML = `<span>${typeof t === "function" ? t("btn_locked", "✓ Protegido") : "✓ Protegido"}</span>`;
    if (lockDesc) lockDesc.textContent = typeof t === "function" ? t("toast_lock_confirmed", "Trava (+i) ativa!") : "Trava (+i) ativa!";
  } else if (immutabilityState === "unlocked") {
    btnLock.setAttribute("data-state", "unlocked");
    btnLock.className = "btn-action-trigger action-warn";
    btnLock.innerHTML = `<span>${typeof t === "function" ? t("btn_lock_action", "Proteger (+i)") : "Proteger (+i)"}</span>`;
    if (lockDesc) lockDesc.textContent = typeof t === "function" ? t("toast_lock_warn", "Diretório destravado!") : "Diretório destravado!";
  } else {
    btnLock.removeAttribute("data-state");
    btnLock.className = "btn-action-trigger";
    btnLock.innerHTML = `<span>${typeof t === "function" ? t("btn_verify", "Verificar") : "Verificar"}</span>`;
    if (lockDesc) lockDesc.textContent = typeof t === "function" ? t("action_lock_desc", "Impede o Google de sobrescrever fontes") : "Impede o Google de sobrescrever fontes";
  }
}

// ── Save State & Changes Tracking ──
let isSaving = false;
let hasPendingSave = false;
let hasUnsavedChanges = false;

function markUnsavedChanges() {
  hasUnsavedChanges = true;
  const saveBtn = document.getElementById("btn-save");
  if (saveBtn && !saveBtn.disabled) {
    saveBtn.classList.add("btn-has-changes");
  }
}

// ── Load Settings from System ──
async function loadConfig() {
  // Detect Environment (supports both window properties and global variables)
  const hasKsu = typeof ksu !== "undefined" || !!window.ksu;
  const hasMmrl = typeof mmrl !== "undefined" || !!window.mmrl;

  if (!hasKsu && !hasMmrl) {
    isDemoMode = true;
    isConnected = true;
    cachedDeviceInfo = {
      full_device_name: "Realme GT Neo 3 (RMX3560)",
      brand_display: "Realme (Oplus)",
      rom_name: "Realme UI 5.0",
      rom_type: "Stock OEM",
      android_version: "14",
      api_level: "34",
      mount_strategy: "OverlayFS",
      root_manager: "Demo"
    };
    renderDeviceInfo();
    renderUI();
    return;
  }

  // Live Environment
  if (hasKsu) {
    document.getElementById("env-badge").textContent = "KernelSU / APatch";
  } else if (hasMmrl) {
    document.getElementById("env-badge").textContent = "MMRL / Magisk";
  }

  try {
    // 1. Fetch user configuration FIRST with top priority (ultra-fast, instant UI state sync)
    const confRes = await execRoot("sh /data/adb/modules/Sound_And_Emoji_IOS/config_manager.sh get || cat /data/adb/sound_and_emoji_config.json");
    if (confRes && confRes.stdout && confRes.stdout.trim()) {
      try {
        const parsed = JSON.parse(confRes.stdout.trim());
        if (parsed && parsed.sounds) {
          Object.keys(parsed.sounds).forEach((k) => {
            if (currentConfig.sounds[k]) {
              currentConfig.sounds[k].enabled = !!parsed.sounds[k].enabled;
            }
          });
        }
        if (parsed && parsed.visual) {
          Object.keys(parsed.visual).forEach((k) => {
            if (currentConfig.visual[k]) {
              currentConfig.visual[k].enabled = !!parsed.visual[k].enabled;
            }
          });
        }
      } catch (errParse) {
        console.warn("Falha no parse do config.json:", errParse);
      }
    }
  } catch (err) {
    console.error("Falha ao carregar configurações do sistema:", err);
  }

  // Render UI immediately with authentic user toggle selections
  renderUI();

  // 2. Fetch device diagnostics asynchronously so it never blocks or delays toggle rendering
  execRoot("sh /data/adb/modules/Sound_And_Emoji_IOS/config_manager.sh detect").then((detectRes) => {
    if (detectRes && detectRes.stdout && detectRes.stdout.trim()) {
      try {
        const d = JSON.parse(detectRes.stdout.trim());
        if (d) {
          isConnected = true;
          cachedDeviceInfo = d;
          renderDeviceInfo();
        }
      } catch (errDetect) {
        console.warn("Falha no parse do diagnóstico:", errDetect);
      }
    }
  }).catch((e) => console.warn("Detect failed:", e));
}

// ── Save Settings ──
async function saveConfig(silent = false) {
  if (typeof silent !== "boolean") silent = false;

  // Concurrency guard: avoid overlapping root commands
  if (isSaving) {
    hasPendingSave = true;
    return;
  }
  isSaving = true;

  const saveBtn = document.getElementById("btn-save");
  if (!silent && saveBtn && saveBtn.disabled) {
    isSaving = false;
    return;
  }

  const originalText = saveBtn ? saveBtn.innerHTML : "";
  if (!silent && saveBtn) {
    saveBtn.innerHTML = `<span>${typeof t === "function" ? t("btn_saving", "Salvando...") : "Salvando..."}</span>`;
    saveBtn.disabled = true;
  }

  try {
    // Construct clean payload directly from DOM checkboxes
    const payload = {
      version: 1,
      sounds: {},
      visual: {}
    };

    Object.keys(currentConfig.sounds).forEach((k) => {
      const el = document.getElementById("sound_" + k);
      const isChecked = el ? el.checked : !!currentConfig.sounds[k].enabled;
      currentConfig.sounds[k].enabled = isChecked;
      payload.sounds[k] = {
        enabled: isChecked,
        name: currentConfig.sounds[k].name,
        description: currentConfig.sounds[k].description
      };
    });

    Object.keys(currentConfig.visual).forEach((k) => {
      const el = document.getElementById("visual_" + k);
      const isChecked = el ? el.checked : !!currentConfig.visual[k].enabled;
      currentConfig.visual[k].enabled = isChecked;
      payload.visual[k] = {
        enabled: isChecked,
        name: currentConfig.visual[k].name,
        description: currentConfig.visual[k].description
      };
    });

    const jsonStr = JSON.stringify(payload, null, 2);
    const b64 = toBase64(jsonStr);

    if (isDemoMode) {
      console.log("Salvo com sucesso (Modo Demo):", jsonStr);
      if (!silent) {
        showToast(typeof t === "function" ? t("toast_saved", "Configurações salvas!") : "Configurações salvas!", "✓");
        setTimeout(() => openRebootModal(), 200);
      }
    } else {
      const res = await execRoot(`sh /data/adb/modules/Sound_And_Emoji_IOS/config_manager.sh save_b64 "${b64}"`, { timeout: 15000 });
      if (res && res.errno === 0) {
        hasUnsavedChanges = false;
      }
      if (!silent) {
        if (res && res.errno === 0) {
          showToast(typeof t === "function" ? t("toast_saved", "Configurações salvas!") : "Configurações salvas!", "✓");
          setTimeout(() => openRebootModal(), 200);
        } else {
          showToast(typeof t === "function" ? t("toast_error_generic", "Erro ao salvar") : "Erro ao salvar", "✕");
        }
      }
    }

    if (!silent && saveBtn) {
      const savedLabel = typeof t === "function" ? t("btn_saved", "✓ Salvo") : "✓ Salvo";
      saveBtn.innerHTML = `<span>${savedLabel}</span>`;
      saveBtn.style.backgroundColor = "var(--accent-green)";
      saveBtn.classList.remove("btn-has-changes");
    }
  } catch (err) {
    console.error("Erro ao salvar:", err);
    if (!silent) {
      showToast(typeof t === "function" ? t("toast_error_generic", "Erro ao processar dados") : "Erro ao processar dados", "✕");
    }
  } finally {
    isSaving = false;
    if (!silent && saveBtn) {
      setTimeout(() => {
        saveBtn.innerHTML = originalText;
        saveBtn.style.backgroundColor = "";
        saveBtn.disabled = false;
      }, 600);
    }
    if (hasPendingSave) {
      hasPendingSave = false;
      saveConfig(false);
    }
  }
}

// ── Quick Toolbar Actions ──
function setAllState(enabled) {
  Object.keys(currentConfig.sounds).forEach((k) => {
    currentConfig.sounds[k].enabled = enabled;
  });
  Object.keys(currentConfig.visual).forEach((k) => {
    currentConfig.visual[k].enabled = enabled;
  });
  renderUI();
  markUnsavedChanges();
  const msg = enabled
    ? (typeof t === "function" ? t("toast_all_enabled", "Todos os itens foram ativados") : "Todos os itens foram ativados")
    : (typeof t === "function" ? t("toast_all_disabled", "Todos os itens foram desativados") : "Todos os itens foram desativados");
  showToast(msg, enabled ? "✓" : "○");
}

function resetDefaults() {
  currentConfig = JSON.parse(JSON.stringify(DEFAULT_CONFIG));
  renderUI();
  markUnsavedChanges();
  showToast(typeof t === "function" ? t("toast_defaults", "Configurações restauradas para o padrão") : "Configurações restauradas para o padrão", "↺");
}

// ── Reboot Modal ──
function openRebootModal() {
  document.getElementById("reboot-modal").classList.add("show");
}

function closeRebootModal() {
  document.getElementById("reboot-modal").classList.remove("show");
}

// ── Star Modal ──
function openStarModal() {
  document.getElementById("star-modal").classList.add("show");
}

function closeStarModal() {
  document.getElementById("star-modal").classList.remove("show");
}

function openStarRepo() {
  closeStarModal();
  const url = "https://github.com/antoniomalheirs/Sound_And_Emoji_IOS";
  if (!isDemoMode) {
    execRoot(`am start -a android.intent.action.VIEW -d "${url}" 2>/dev/null`, { timeout: 3000 })
      .catch(() => { try { window.open(url, "_blank"); } catch (e) { /* noop */ } });
  } else {
    window.open(url, "_blank");
  }
}

async function confirmReboot() {
  const confirmBtn = document.getElementById("modal-confirm");
  if (confirmBtn) confirmBtn.disabled = true;
  closeRebootModal();
  showToast(typeof t === "function" ? t("toast_rebooting", "Reiniciando dispositivo...") : "Reiniciando dispositivo...", "!");
  // Persist configuration first only if there are unsaved changes (avoid redundant blocking save)
  if (hasUnsavedChanges) {
    try {
      await saveConfig(true);
    } catch (e) {}
  }

  if (isDemoMode) {
    if (confirmBtn) confirmBtn.disabled = false;
    setTimeout(() => {
      alert("[Modo Demo] Comando de reinicialização simulado com sucesso!");
    }, 500);
  } else {
    execRoot("sh /data/adb/modules/Sound_And_Emoji_IOS/config_manager.sh reboot", { timeout: 5000 }).catch(() => {});
  }
}

// ── Live Font Sandbox (Playground de Emojis & Tipografia) ──
const SF_PRO_WEIGHTS = {
  100: "Ultralight",
  200: "Thin",
  300: "Light",
  400: "Regular",
  500: "Medium",
  600: "Semibold",
  700: "Bold",
  800: "Heavy",
  900: "Black"
};

function initSandbox() {
  // 1. Tab Switching
  const tabEmoji = document.getElementById("tab-btn-emoji");
  const tabTypo = document.getElementById("tab-btn-typo");
  const paneEmoji = document.getElementById("pane-emoji");
  const paneTypo = document.getElementById("pane-typo");

  if (tabEmoji && tabTypo && paneEmoji && paneTypo) {
    tabEmoji.addEventListener("click", () => {
      tabEmoji.classList.add("active");
      tabTypo.classList.remove("active");
      paneEmoji.classList.add("active");
      paneTypo.classList.remove("active");
    });
    tabTypo.addEventListener("click", () => {
      tabTypo.classList.add("active");
      tabEmoji.classList.remove("active");
      paneTypo.classList.add("active");
      paneEmoji.classList.remove("active");
    });
  }

  // 2. Emoji Chips Click-to-Insert
  const emojiInput = document.getElementById("emoji-sandbox-input");
  document.querySelectorAll(".emoji-chip").forEach((chip) => {
    chip.addEventListener("click", () => {
      const char = chip.textContent.trim();
      if (!emojiInput) return;
      const start = emojiInput.selectionStart || 0;
      const end = emojiInput.selectionEnd || 0;
      const val = emojiInput.value;
      emojiInput.value = val.substring(0, start) + char + val.substring(end);
      emojiInput.focus();
      emojiInput.selectionStart = emojiInput.selectionEnd = start + char.length;
    });
  });

  // 3. Emoji Copy & Clear
  const btnCopyEmoji = document.getElementById("btn-copy-emojis");
  if (btnCopyEmoji) {
    btnCopyEmoji.addEventListener("click", () => {
      if (!emojiInput || !emojiInput.value.trim()) {
        showToast(typeof t === "function" ? t("toast_emoji_input_warn", "Digite ou selecione emojis primeiro") : "Digite ou selecione emojis primeiro", "!");
        return;
      }
      if (navigator.clipboard && navigator.clipboard.writeText) {
        navigator.clipboard.writeText(emojiInput.value).then(() => {
          showToast(typeof t === "function" ? t("toast_copied", "Copiado com sucesso!") : "Emojis copiados para a área de transferência!", "✓");
        }).catch(() => fallbackCopy(emojiInput.value));
      } else {
        fallbackCopy(emojiInput.value);
      }
    });
  }

  const btnClearEmoji = document.getElementById("btn-clear-emojis");
  if (btnClearEmoji) {
    btnClearEmoji.addEventListener("click", () => {
      if (emojiInput) {
        emojiInput.value = "";
        emojiInput.focus();
      }
    });
  }

  // 4. SF Pro Weight Slider
  const slider = document.getElementById("font-weight-slider");
  const weightInd = document.getElementById("weight-indicator");
  const sliderValDisp = document.getElementById("slider-weight-display");
  const typoPreview = document.getElementById("typo-preview");

  if (slider && typoPreview) {
    const updateWeight = (val) => {
      const weightNum = parseInt(val, 10) || 400;
      const weightName = SF_PRO_WEIGHTS[weightNum] || "Regular";
      if (weightInd) weightInd.textContent = `${weightNum} — ${weightName}`;
      if (sliderValDisp) sliderValDisp.textContent = weightNum;
      typoPreview.style.fontWeight = weightNum;
    };

    slider.addEventListener("input", (e) => updateWeight(e.target.value));
    updateWeight(slider.value);
  }

  // 5. Size Pills
  document.querySelectorAll(".size-pill").forEach((pill) => {
    pill.addEventListener("click", () => {
      document.querySelectorAll(".size-pill").forEach((p) => p.classList.remove("active"));
      pill.classList.add("active");
      const size = pill.getAttribute("data-size") || "18";
      if (typoPreview) typoPreview.style.fontSize = `${size}px`;
    });
  });
}

// ── Quick System Actions (Ações Rápidas de Manutenção) ──
function initQuickActions() {
  // 1. Limpar Caches do Gboard
  const btnGboard = document.getElementById("btn-clean-gboard");
  if (btnGboard) {
    btnGboard.addEventListener("click", async () => {
      btnGboard.disabled = true;
      const originalText = `<span>${typeof t === "function" ? t("btn_execute", "Limpar") : "Limpar"}</span>`;
      btnGboard.innerHTML = `<span>${typeof t === "function" ? t("btn_cleaning", "Limpando...") : "Limpando..."}</span>`;
      showToast(typeof t === "function" ? t("btn_cleaning", "Limpando...") : "Limpando...", "...");

      try {
        if (isDemoMode) {
          await new Promise((r) => setTimeout(r, 150));
        } else {
          await execRoot("sh /data/adb/modules/Sound_And_Emoji_IOS/config_manager.sh clean_gboard");
        }
        btnGboard.classList.add("action-success");
        btnGboard.innerHTML = `<span>${typeof t === "function" ? t("btn_cleaned", "✓ Limpo") : "✓ Limpo"}</span>`;
        showToast(typeof t === "function" ? t("toast_gboard_clean", "Cache do Gboard limpo!") : "Cache do Gboard limpo!", "✓");
      } catch (err) {
        showToast(typeof t === "function" ? t("toast_gboard_failed", "Falha ao limpar Gboard") : "Falha ao limpar Gboard", "✕");
      } finally {
        setTimeout(() => {
          btnGboard.innerHTML = originalText;
          btnGboard.classList.remove("action-success");
          btnGboard.disabled = false;
        }, 1200);
      }
    });
  }

  // 2. Reindexar Toques e Alarmes
  const btnMedia = document.getElementById("btn-reindex-media");
  if (btnMedia) {
    btnMedia.addEventListener("click", async () => {
      btnMedia.disabled = true;
      const originalText = `<span>${typeof t === "function" ? t("btn_reindex", "Reindexar") : "Reindexar"}</span>`;
      btnMedia.innerHTML = `<span>${typeof t === "function" ? t("btn_indexing", "Indexando...") : "Indexando..."}</span>`;
      showToast(typeof t === "function" ? t("btn_indexing", "Indexando...") : "Indexando...", "...");

      try {
        if (isDemoMode) {
          await new Promise((r) => setTimeout(r, 150));
        } else {
          await execRoot("sh /data/adb/modules/Sound_And_Emoji_IOS/config_manager.sh reindex_media");
        }
        btnMedia.classList.add("action-success");
        btnMedia.innerHTML = `<span>${typeof t === "function" ? t("btn_indexed", "✓ Concluído") : "✓ Concluído"}</span>`;
        showToast(typeof t === "function" ? t("toast_media_reindexed", "Sons reindexados!") : "Sons reindexados!", "✓");
      } catch (err) {
        showToast(typeof t === "function" ? t("toast_media_failed", "Falha ao reindexar mídia") : "Falha ao reindexar mídia", "✕");
      } finally {
        setTimeout(() => {
          btnMedia.innerHTML = originalText;
          btnMedia.classList.remove("action-success");
          btnMedia.disabled = false;
        }, 1200);
      }
    });
  }

  // 3. Trava Imutável de Fontes
  const btnLock = document.getElementById("btn-verify-immutability");

  if (btnLock) {
    btnLock.addEventListener("click", async () => {
      btnLock.disabled = true;

      if (immutabilityState === "unlocked" || btnLock.getAttribute("data-state") === "unlocked") {
        btnLock.innerHTML = `<span>${typeof t === "function" ? t("btn_locking", "Protegendo...") : "Protegendo..."}</span>`;
        showToast(typeof t === "function" ? t("btn_locking", "Protegendo...") : "Protegendo...", "...");

        try {
          if (isDemoMode) {
            await new Promise((r) => setTimeout(r, 150));
          } else {
            await execRoot("sh /data/adb/modules/Sound_And_Emoji_IOS/config_manager.sh lock_immutability");
          }
          immutabilityState = "locked";
          renderImmutabilityState();
          showToast(typeof t === "function" ? t("toast_lock_applied", "Trava (+i) aplicada!") : "Trava (+i) aplicada!", "✓");
        } catch (e) {
          showToast(typeof t === "function" ? t("toast_lock_failed", "Erro ao travar diretório") : "Erro ao travar diretório", "✕");
        } finally {
          btnLock.disabled = false;
        }
        return;
      }

      btnLock.innerHTML = `<span>${typeof t === "function" ? t("btn_verifying", "Verificando...") : "Verificando..."}</span>`;
      try {
        let isLocked = true;

        if (isDemoMode) {
          await new Promise((r) => setTimeout(r, 150));
          isLocked = true;
        } else {
          const res = await execRoot("sh /data/adb/modules/Sound_And_Emoji_IOS/config_manager.sh verify_immutability");
          if (res && res.stdout) {
            try {
              const parsed = JSON.parse(res.stdout.trim());
              isLocked = !!parsed.locked;
            } catch (ep) {
              isLocked = res.stdout.includes("locked");
            }
          }
        }

        immutabilityState = isLocked ? "locked" : "unlocked";
        renderImmutabilityState();

        if (isLocked) {
          showToast(typeof t === "function" ? t("toast_lock_confirmed", "Trava (+i) ativa!") : "Trava (+i) ativa!", "✓");
        } else {
          showToast(typeof t === "function" ? t("toast_lock_warn", "Diretório destravado!") : "Diretório destravado!", "!");
        }
      } catch (err) {
        showToast(typeof t === "function" ? t("toast_lock_check_failed", "Erro ao verificar trava") : "Erro ao verificar trava", "✕");
        immutabilityState = "unverified";
        renderImmutabilityState();
      } finally {
        btnLock.disabled = false;
      }
    });
  }
}

// ── Central de Logs & Diagnóstico ──
let currentLogStage = "all";
let cachedRawLogs = "";
let currentSearchQuery = "";

function formatLogText(rawText, query = "") {
  if (!rawText || !rawText.trim()) {
    const statsEl = document.getElementById("log-search-stats");
    if (statsEl) statsEl.textContent = `0 ${typeof t === "function" ? t("lines_count", "linhas") : "linhas"}`;
    return `<div class="terminal-placeholder">${typeof t === "function" ? t("terminal_empty", "Nenhum registro encontrado para este estágio.") : "Nenhum registro encontrado para este estágio."}</div>`;
  }

  const lines = rawText.split("\n");
  const cleanQuery = (query || "").trim().toLowerCase();
  let matchedCount = 0;
  const formattedLines = [];

  for (let i = 0; i < lines.length; i++) {
    const line = lines[i];
    if (cleanQuery && !line.toLowerCase().includes(cleanQuery)) {
      continue;
    }
    matchedCount++;

    let escaped = line
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;");

    // Banner & section headers
    if (escaped.includes("════════") || escaped.includes("─── [") || escaped.includes("SOUND & EMOJI IOS")) {
      formattedLines.push(`<div class="log-line-banner">${escaped}</div>`);
      continue;
    }

    // Stage tags
    escaped = escaped.replace(/\[(INSTALL|POST-FS|POST-MNT|SERVICE|BOOT-CMP|CONFIG|APPLY|WATCHER|DIAG)\]/g, '<span class="log-tag-stage">[$1]</span>');

    // Level tags
    escaped = escaped.replace(/\[INFO\]/g, '<span class="log-tag-info">[INFO]</span>');
    escaped = escaped.replace(/\[WARN\]/g, '<span class="log-tag-warn">[WARN]</span>');
    escaped = escaped.replace(/\[ERROR\]/g, '<span class="log-tag-error">[ERROR]</span>');
    escaped = escaped.replace(/\[SUCCESS\]/g, '<span class="log-tag-success">[SUCCESS]</span>');
    escaped = escaped.replace(/\[DIAG\]/g, '<span class="log-tag-diag">[DIAG]</span>');
    escaped = escaped.replace(/\[DEBUG\]/g, '<span class="log-tag-debug">[DEBUG]</span>');

    // Highlight search query matches
    if (cleanQuery) {
      const regex = new RegExp(`(${cleanQuery.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")})`, "gi");
      escaped = escaped.replace(regex, '<mark class="log-match-highlight">$1</mark>');
    }

    formattedLines.push(`<div class="log-line-item">${escaped}</div>`);
  }

  const statsEl = document.getElementById("log-search-stats");
  if (statsEl) {
    if (cleanQuery) {
      statsEl.textContent = `${matchedCount} ${typeof t === "function" ? t("showing_lines", "de") : "de"} ${lines.length} ${typeof t === "function" ? t("lines_count", "linhas") : "linhas"}`;
    } else {
      statsEl.textContent = `${lines.length} ${typeof t === "function" ? t("lines_count", "linhas") : "linhas"}`;
    }
  }

  if (formattedLines.length === 0) {
    return `<div class="terminal-placeholder">${typeof t === "function" ? t("terminal_no_match", "Nenhum resultado para") : "Nenhum resultado para"} "${cleanQuery}".</div>`;
  }

  return formattedLines.join("");
}

function updateLogDisplay() {
  const terminal = document.getElementById("log-terminal-content");
  if (!terminal) return;
  terminal.innerHTML = formatLogText(cachedRawLogs, currentSearchQuery);
}

function copyGithubIssue() {
  if (!cachedRawLogs) {
    showToast(typeof t === "function" ? t("toast_empty_logs_export", "Nenhum log para exportar") : "Nenhum log para exportar", "✕");
    return;
  }

  const getTxt = (id) => {
    const el = document.getElementById(id);
    return el ? el.textContent.trim() : "N/A";
  };

  const devModel = getTxt("device-model");
  const devManuf = getTxt("device-manuf");
  const romName = getTxt("rom-name");
  const romType = getTxt("rom-type");
  const androidVer = getTxt("android-ver");
  const mountStrat = getTxt("mount-strat");
  const envBadge = getTxt("env-badge");
  const time = new Date().toISOString().replace("T", " ").substring(0, 19);

  const markdownIssue = `### 📱 Device Information
- **Module:** Sound & Emoji iOS v2.0.62
- **Device Model:** ${devModel}
- **Manufacturer:** ${devManuf}
- **ROM / System:** ${romName} (${romType})
- **Android Version:** ${androidVer}
- **Mount Strategy:** ${mountStrat}
- **Root Environment:** ${envBadge}
- **Capture Timestamp:** ${time} UTC

### 📜 Module Logs (${currentLogStage.toUpperCase()})
<details>
<summary>Click to expand complete log transcript</summary>

\`\`\`text
${cachedRawLogs}
\`\`\`
</details>
`;

  if (navigator.clipboard && navigator.clipboard.writeText) {
    navigator.clipboard.writeText(markdownIssue).then(() => {
      showToast(typeof t === "function" ? t("toast_github_copied", "Relatório para GitHub copiado!") : "Relatório para GitHub copiado!", "✓");
    }).catch(() => fallbackCopy(markdownIssue));
  } else {
    fallbackCopy(markdownIssue);
  }
}

// ── Main Tab Navigation ──
function switchMainTab(paneId) {
  document.querySelectorAll(".segment-tab").forEach((tab) => {
    const isTarget = tab.getAttribute("data-pane") === paneId;
    tab.classList.toggle("active", isTarget);
  });

  document.querySelectorAll(".main-tab-pane").forEach((pane) => {
    const isTarget = pane.id === paneId;
    pane.classList.toggle("active", isTarget);
  });

  if (paneId === "pane-logs") {
    if (!cachedRawLogs) {
      loadLogs(currentLogStage);
    }
  } else if (paneId === "pane-maintenance") {
    refreshComponentStatus();
  }

  window.scrollTo({ top: 0, behavior: "instant" });
}

function initMainNavigation() {
  document.querySelectorAll(".segment-tab").forEach((tab) => {
    tab.addEventListener("click", () => {
      const paneId = tab.getAttribute("data-pane");
      if (paneId) switchMainTab(paneId);
    });
  });
}

function getMockLogs(stage) {
  const time = new Date().toISOString().replace("T", " ").substring(0, 19);
  const banner = "══════════════════════════════════════════════";

  if (stage === "post-mount") {
    return `${time} [POST-MNT] ${banner}\n${time} [POST-MNT]          SOUND & EMOJI IOS — v2.0.62       \n${time} [POST-MNT]              STAGE: POST-MOUNT         \n${time} [POST-MNT] ${banner}\n${time} [POST-MNT] [INFO] ─── [1/1] SELinux Contexts & Partitions Refresh ───\n${time} [POST-MNT] [INFO] SELinux contexts refreshed: /data/adb/modules/Sound_And_Emoji_IOS/system\n${time} [POST-MNT] [INFO] SELinux contexts refreshed: /data/adb/modules/Sound_And_Emoji_IOS/product\n${time} [POST-MNT] [INFO] SELinux contexts refreshed: /data/adb/modules/Sound_And_Emoji_IOS/system_ext\n${time} [POST-MNT] [SUCCESS] Post-mount stage completed.\n${time} [POST-MNT] ${banner}\n${time} [POST-MNT]        STAGE POST-MOUNT COMPLETED        \n${time} [POST-MNT] ${banner}`;
  }

  if (stage === "install") {
    return `${time} [INSTALL] ${banner}\n${time} [INSTALL]          SOUND & EMOJI IOS — v2.0.62       \n${time} [INSTALL]              STAGE: INSTALLATION       \n${time} [INSTALL] ${banner}\n${time} [INSTALL] [INFO] [DEVICE & HARDWARE DIAGNOSTICS]\n${time} [INSTALL] [INFO]   • Device       : Realme GT Neo 3 (RMX3560)\n${time} [INSTALL] [INFO]   • Manufacturer : Realme (Hardware: oplus)\n${time} [INSTALL] [INFO]   • System       : Android 14 (API 34)\n${time} [INSTALL] [INFO]   • Root Manager : KernelSU NEXT 1.0.4 (Meta-OverlayFS)\n${time} [INSTALL] [INFO] ─── [1/5] Device & Environment Diagnostics ───\n${time} [INSTALL] [INFO] Metamodule found: meta-overlayfs\n${time} [INSTALL] [INFO] ─── [2/5] iOS Audio Configuration ───\n${time} [INSTALL] [SUCCESS] Loading Apple sound library (34 files)...\n${time} [INSTALL] [INFO] Active OEM mapping: OPPO / OnePlus / Realme (ColorOS)\n${time} [INSTALL] [SUCCESS] Mirrored audio to: /system/product/media/audio\n${time} [INSTALL] [INFO] ─── [3/5] Apple Typography & Emojis ───\n${time} [INSTALL] [INFO] OEM emoji mapping: OPFontEmoji & OnePlusColorEmoji\n${time} [INSTALL] [SUCCESS] Mirrored emoji fonts to product and system_ext\n${time} [INSTALL] [INFO] ─── [4/5] System Optimization & Caches ───\n${time} [INSTALL] [SUCCESS] Dynamic font cache cleared\n${time} [INSTALL] [SUCCESS] Gboard emoji cache surgically reset\n${time} [INSTALL] [INFO] ─── [5/5] Configuration & WebUI Dashboard ───\n${time} [INSTALL] [SUCCESS] Master source repositories prepared in audio_source/ and font_source/\n${time} [INSTALL] [SUCCESS] WebUI interface ready for KernelSU / APatch / MMRL\n${time} [INSTALL] [SUCCESS] Installation completed successfully.\n${time} [INSTALL] ${banner}\n${time} [INSTALL]        STAGE INSTALLATION COMPLETED      \n${time} [INSTALL] ${banner}`;
  }

  return `${time} [INSTALL] ${banner}\n${time} [INSTALL]          SOUND & EMOJI IOS — v2.0.62       \n${time} [INSTALL]              STAGE: INSTALLATION       \n${time} [INSTALL] ${banner}\n${time} [INSTALL] [SUCCESS] Installation completed successfully.\n${time} [POST-FS] ${banner}\n${time} [POST-FS]          SOUND & EMOJI IOS — v2.0.62       \n${time} [POST-FS]              STAGE: PRE-MOUNT          \n${time} [POST-FS] ${banner}\n${time} [POST-FS] [INFO] ─── [1/3] OTA & GMS Font Cache Purge ───\n${time} [POST-FS] [SUCCESS] Cleaned /data/fonts/files/ (2 files) and locked with chattr +i\n${time} [POST-FS] [INFO] ─── [2/3] Gboard & OEM Theme Emoji Optimization ───\n${time} [POST-FS] [SUCCESS] Cleaned Gboard emoji caches & databases across 1 user profile(s)\n${time} [POST-FS] [INFO] ─── [3/3] Synchronizing Audio & Emojis with User Settings ───\n${time} [POST-FS] [SUCCESS] apply_config.sh finished\n${time} [SERVICE] ${banner}\n${time} [SERVICE]          SOUND & EMOJI IOS — v2.0.62       \n${time} [SERVICE]              STAGE: SERVICE RUNTIME    \n${time} [SERVICE] ${banner}\n${time} [SERVICE] [INFO] Root manager detected: KernelSU\n${time} [SERVICE] [SUCCESS] GMS FontsProvider and UpdateSchedulerService disabled.\n${time} [SERVICE] [SUCCESS] Global emoji replacement complete. Replaced 4 font(s).\n${time} [SERVICE] [INFO] Watcher daemon started (PID 1420)\n${time} [BOOT-CMP] ${banner}\n${time} [BOOT-CMP]          SOUND & EMOJI IOS — v2.0.62       \n${time} [BOOT-CMP]              STAGE: BOOT-COMPLETED     \n${time} [BOOT-CMP] ${banner}\n${time} [BOOT-CMP] [INFO] Sound properties and SettingsProvider updated.\n${time} [BOOT-CMP] [SUCCESS] Audio mounted in system paths - indexed natively by Android MediaProvider.\n${time} [CONFIG] [INFO] WebUI connection established via KernelSU Bridge.\n${time} [CONFIG] [SUCCESS] All 5 system modules operational.`;
}

async function refreshComponentStatus() {
  if (isDemoMode) {
    cachedStatusData = { install: true, premount: true, postmount: true, service: true, boot: true, watcher: "Active" };
    renderStatusBadges();
    return;
  }
  try {
    const statusRes = await execRoot("sh /data/adb/modules/Sound_And_Emoji_IOS/config_manager.sh status");
    if (statusRes && statusRes.stdout) {
      try {
        const s = JSON.parse(statusRes.stdout.trim());
        if (s) {
          cachedStatusData = s;
          renderStatusBadges();
        }
      } catch (e) {}
    }
  } catch (err) {}
}

async function loadLogs(stage = "all", updateStatus = false) {
  currentLogStage = stage;
  const terminal = document.getElementById("log-terminal-content");
  if (terminal && !cachedRawLogs) {
    terminal.innerHTML = `<div class="terminal-placeholder">${typeof t === "function" ? t("terminal_loading", "Carregando logs do módulo...") : "Carregando logs do módulo..."}</div>`;
  }

  if (isDemoMode) {
    setTimeout(() => {
      cachedRawLogs = getMockLogs(stage);
      updateLogDisplay();
      if (terminal) terminal.scrollTop = terminal.scrollHeight;
    }, 50);
    return;
  }

  try {
    const promises = [
      execRoot(`sh /data/adb/modules/Sound_And_Emoji_IOS/config_manager.sh logs ${stage} 150`)
    ];
    if (updateStatus) {
      promises.push(execRoot("sh /data/adb/modules/Sound_And_Emoji_IOS/config_manager.sh status"));
    }

    const [res, statusRes] = await Promise.all(promises);

    cachedRawLogs = res && res.stdout ? res.stdout.trim() : "";
    updateLogDisplay();
    if (terminal) terminal.scrollTop = terminal.scrollHeight;

    if (statusRes && statusRes.stdout) {
      try {
        const s = JSON.parse(statusRes.stdout.trim());
        if (s) {
          cachedStatusData = s;
          renderStatusBadges();
        }
      } catch (e) {}
    }
  } catch (err) {
    if (terminal) {
      terminal.innerHTML = `<div class="terminal-placeholder" style="color: var(--accent-red);">Erro ao carregar logs: ${String(err)}</div>`;
    }
  }
}

function copyLogs() {
  if (!cachedRawLogs) {
    showToast(typeof t === "function" ? t("toast_empty_logs_copy", "Nenhum log para copiar") : "Nenhum log para copiar", "✕");
    return;
  }
  if (navigator.clipboard && navigator.clipboard.writeText) {
    navigator.clipboard.writeText(cachedRawLogs).then(() => {
      showToast(typeof t === "function" ? t("toast_copy_logs", "Logs copiados para a área de transferência!") : "Logs copiados para a área de transferência!", "✓");
    }).catch(() => {
      fallbackCopy(cachedRawLogs);
    });
  } else {
    fallbackCopy(cachedRawLogs);
  }
}

function fallbackCopy(text) {
  const ta = document.createElement("textarea");
  ta.value = text;
  ta.style.position = "fixed";
  ta.style.opacity = "0";
  document.body.appendChild(ta);
  ta.select();
  try {
    document.execCommand("copy");
    showToast(typeof t === "function" ? t("toast_copied", "Copiado com sucesso!") : "Copiado com sucesso!", "✓");
  } catch (e) {
    showToast(typeof t === "function" ? t("toast_copy_failed", "Falha ao copiar") : "Falha ao copiar", "✕");
  }
  document.body.removeChild(ta);
}

async function exportLogs() {
  showToast(typeof t === "function" ? t("toast_exporting", "Exportando diagnóstico...") : "Exportando diagnóstico...", "...");
  if (isDemoMode) {
    setTimeout(() => {
      showToast(`${typeof t === "function" ? t("toast_exported", "Exportado:") : "Exportado:"} /sdcard/Download/Sound_And_Emoji_IOS_diagnostic.txt`, "✓");
    }, 300);
    return;
  }

  try {
    const res = await execRoot("sh /data/adb/modules/Sound_And_Emoji_IOS/config_manager.sh export_log");
    if (res && res.stdout) {
      try {
        const data = JSON.parse(res.stdout.trim());
        if (data && data.path) {
          showToast(`${typeof t === "function" ? t("toast_exported", "Exportado:") : "Exportado:"} ${data.path}`, "✓");
          return;
        }
      } catch (e) {}
    }
    showToast(typeof t === "function" ? t("toast_exported", "Diagnóstico exportado para /sdcard/Download!") : "Diagnóstico exportado para /sdcard/Download!", "✓");
  } catch (err) {
    showToast(typeof t === "function" ? t("toast_export_failed", "Erro ao exportar diagnóstico") : "Erro ao exportar diagnóstico", "✕");
  }
}

// ── i18n Language Change Hook ──
window.onLanguageChanged = function (newLang) {
  renderUI();
  updateCounters();
  renderDeviceInfo();
  renderStatusBadges();
  renderImmutabilityState();

  const typoPreview = document.getElementById("typo-preview");
  if (typoPreview && typeof t === "function") {
    typoPreview.textContent = t("typo_preview_text");
  }
  if (cachedRawLogs) {
    updateLogDisplay();
  }
};

// ── Event Listeners ──
document.addEventListener("DOMContentLoaded", () => {
  if (typeof initI18n === "function") initI18n();
  renderDeviceInfo();
  renderStatusBadges();
  renderImmutabilityState();
  loadConfig();
  refreshComponentStatus();

  // Toast tap to dismiss
  const toastEl = document.getElementById("toast");
  if (toastEl) {
    toastEl.addEventListener("click", dismissToast);
  }

  // Main tabs
  initMainNavigation();

  document.getElementById("btn-save").addEventListener("click", () => saveConfig(false));
  document.getElementById("btn-enable-all").addEventListener("click", () => setAllState(true));
  document.getElementById("btn-disable-all").addEventListener("click", () => setAllState(false));
  document.getElementById("btn-reset").addEventListener("click", resetDefaults);

  // Reboot modal
  document.getElementById("btn-reboot").addEventListener("click", openRebootModal);
  document.getElementById("modal-cancel").addEventListener("click", closeRebootModal);
  document.getElementById("modal-confirm").addEventListener("click", confirmReboot);

  // Star modal & GitHub repo button
  const starBtn = document.getElementById("star-btn");
  if (starBtn) starBtn.addEventListener("click", openStarModal);
  const githubRepoBtn = document.getElementById("btn-github-repo");
  if (githubRepoBtn) githubRepoBtn.addEventListener("click", openStarRepo);
  const starCancel = document.getElementById("star-modal-cancel");
  if (starCancel) starCancel.addEventListener("click", closeStarModal);
  const starConfirm = document.getElementById("star-modal-confirm");
  if (starConfirm) starConfirm.addEventListener("click", openStarRepo);

  // Log tools
  const btnRefresh = document.getElementById("btn-refresh-logs");
  if (btnRefresh) btnRefresh.addEventListener("click", () => loadLogs(currentLogStage, true));
  const btnCopy = document.getElementById("btn-copy-logs");
  if (btnCopy) btnCopy.addEventListener("click", copyLogs);
  const btnExport = document.getElementById("btn-export-logs");
  if (btnExport) btnExport.addEventListener("click", exportLogs);
  const btnGithub = document.getElementById("btn-github-export");
  if (btnGithub) btnGithub.addEventListener("click", copyGithubIssue);

  // Search input inside logs modal (debounced 80ms for 60fps responsiveness)
  const searchInput = document.getElementById("log-search-input");
  const clearSearchBtn = document.getElementById("btn-clear-log-search");
  let searchDebounceTimer = null;

  if (searchInput) {
    searchInput.addEventListener("input", (e) => {
      currentSearchQuery = e.target.value;
      if (clearSearchBtn) {
        clearSearchBtn.style.display = currentSearchQuery ? "block" : "none";
      }
      clearTimeout(searchDebounceTimer);
      searchDebounceTimer = setTimeout(() => {
        updateLogDisplay();
      }, 80);
    });
  }

  if (clearSearchBtn && searchInput) {
    clearSearchBtn.addEventListener("click", () => {
      searchInput.value = "";
      currentSearchQuery = "";
      clearSearchBtn.style.display = "none";
      updateLogDisplay();
      searchInput.focus();
    });
  }

  // Tab switching inside Logs
  document.querySelectorAll(".log-tab").forEach((tab) => {
    tab.addEventListener("click", () => {
      document.querySelectorAll(".log-tab").forEach((t) => t.classList.remove("active"));
      tab.classList.add("active");
      const stage = tab.getAttribute("data-stage") || "all";
      loadLogs(stage);
    });
  });

  // Close modals on backdrop click
  window.addEventListener("click", (e) => {
    const rebootModal = document.getElementById("reboot-modal");
    if (e.target === rebootModal) closeRebootModal();
    const starModal = document.getElementById("star-modal");
    if (e.target === starModal) closeStarModal();
  });

  // Initialize features
  initSandbox();
  initQuickActions();
});
