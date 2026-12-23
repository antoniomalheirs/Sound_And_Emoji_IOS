#!/system/bin/sh
# Sound_And_Emoji_IOS — apply_config.sh
# Synchronizes module overlay files with user settings in config.prop / config.json.
# Can be called during boot (post-fs-data), installation (customize.sh), or by WebUI.
#
# DESIGN PRINCIPLE:
#   When a category is ENABLED  → copy iOS sound from audio_source into the overlay.
#   When a category is DISABLED → DELETE the file from the overlay so the ROM's
#                                  original built-in sound shows through naturally.
#   No stock_fallback needed: the overlay simply stops masking the real system file.

MODDIR="${0%/*}"
if [ "$MODDIR" = "$0" ] || [ -z "$MODDIR" ]; then
  MODDIR="."
fi

AUDIO_SRC=""
for cand_as in \
  "/data/adb/sound_and_emoji_audio_source" \
  "$MODDIR/audio_source" \
  "/data/adb/modules/Sound_And_Emoji_IOS/audio_source"; do
  if [ -d "$cand_as/ui" ]; then
    AUDIO_SRC="$cand_as"
    break
  fi
done

ROM_BACKUP="/data/adb/sound_and_emoji_rom_backup"
if [ ! -d "$ROM_BACKUP/ui" ] && [ -d "$MODDIR/rom_backup/ui" ]; then
  ROM_BACKUP="$MODDIR/rom_backup"
fi

CURRENT_STAGE="APPLY"
if [ -f "$MODDIR/log_utils.sh" ]; then
  . "$MODDIR/log_utils.sh"
fi

if ! command -v mod_log >/dev/null 2>&1; then
  mod_log() { echo "$(date '+%Y-%m-%d %H:%M:%S') [APPLY] [$2] $3" >> "$MODDIR/config_manager.log" 2>/dev/null; }
  log_info() { mod_log "APPLY" "INFO" "$1"; }
  log_warn() { mod_log "APPLY" "WARN" "$1"; }
  log_error() { mod_log "APPLY" "ERROR" "$1"; }
  log_success() { mod_log "APPLY" "SUCCESS" "$1"; }
  mod_log_banner() { echo "=== STAGE: $1 ===" >> "$MODDIR/config_manager.log" 2>/dev/null; }
  mod_log_phase() { echo "--- [$1] $2 ---" >> "$MODDIR/config_manager.log" 2>/dev/null; }
  mod_log_end() { echo "=== END: $1 ===" >> "$MODDIR/config_manager.log" 2>/dev/null; }
fi

log() {
  log_info "$1"
}

mod_log_banner "APPLY CONFIG"

# ── Device Detection: Load ROM type and manufacturer ──
DETECT_ROM_TYPE="Stock OEM"
DETECT_MANUFACTURER="Generic (AOSP)"
if [ -f "$MODDIR/device_info.prop" ]; then
  . "$MODDIR/device_info.prop"
elif [ -f "$MODDIR/device_detect.sh" ]; then
  eval "$(sh "$MODDIR/device_detect.sh" prop 2>/dev/null)"
  sh "$MODDIR/device_detect.sh" prop > "$MODDIR/device_info.prop" 2>/dev/null
  sh "$MODDIR/device_detect.sh" json > "$MODDIR/device_info.json" 2>/dev/null
fi
log_info "Device: $DETECT_MANUFACTURER | ROM Type: $DETECT_ROM_TYPE"

# ── Discover ALL Module Roots Across System & Metamodules ──
# Handles standard Magisk/KernelSU/APatch directories, metamodules (OverlayFS Enhanced / meta-overlayfsx,
# meta-overlayfs, meta-hybrid_mount, Kasumi), active loop mounts, and ext4 loop images (modules.img).
MODULE_ROOTS=""
_add_module_root() {
  local d="$1"
  [ -z "$d" ] && return
  [ ! -d "$d" ] && return
  case " $MODULE_ROOTS " in
    *" $d "*) ;;
    *) MODULE_ROOTS="$MODULE_ROOTS $d" ;;
  esac
}

# 1. Base caller directories
_add_module_root "$MODDIR"
_add_module_root "/data/adb/modules/Sound_And_Emoji_IOS"
_add_module_root "/data/adb/modules_update/Sound_And_Emoji_IOS"

# 2. KernelSU / APatch metamodule environment variable
if [ -n "$MODULE_CONTENT_DIR" ]; then
  _add_module_root "$MODULE_CONTENT_DIR/Sound_And_Emoji_IOS"
  _add_module_root "$MODULE_CONTENT_DIR"
fi

# 3. Metamodule mount locations (OverlayFS Enhanced, meta-overlayfs, meta-hybrid_mount, Kasumi)
for cand in \
  /data/adb/modules/meta-overlayfsx/mnt/Sound_And_Emoji_IOS \
  /data/adb/modules/meta-overlayfs/mnt/Sound_And_Emoji_IOS \
  /data/adb/modules/meta-hybrid_mount/mnt/Sound_And_Emoji_IOS \
  /data/adb/metamodule/mnt/Sound_And_Emoji_IOS \
  /data/adb/modules/*/mnt/Sound_And_Emoji_IOS \
  /data/adb/*/mnt/Sound_And_Emoji_IOS \
  /data/adb/modules/.rw/Sound_And_Emoji_IOS \
  /data/adb/modules/*/upper/Sound_And_Emoji_IOS; do
  [ -d "$cand" ] && _add_module_root "$cand"
done

# 4. Check active mounts in /proc/mounts
for mnt in $(awk '{print $2}' /proc/mounts 2>/dev/null | grep -E 'mnt|metamodule|meta-'); do
  [ -d "$mnt/Sound_And_Emoji_IOS" ] && _add_module_root "$mnt/Sound_And_Emoji_IOS"
done

# 5. Check metamodule mounted staging directories
for cand_mnt in \
  /data/adb/modules/meta-overlayfsx/mnt/Sound_And_Emoji_IOS \
  /data/adb/modules/meta-overlayfs/mnt/Sound_And_Emoji_IOS \
  /data/adb/modules/meta-hybrid_mount/mnt/Sound_And_Emoji_IOS \
  /data/adb/metamodule/mnt/Sound_And_Emoji_IOS \
  /data/adb/modules/*/mnt/Sound_And_Emoji_IOS; do
  [ -d "$cand_mnt" ] && _add_module_root "$cand_mnt"
done

log_info "Active module roots: $MODULE_ROOTS"
log_info "MODDIR=$MODDIR"
log_info "AUDIO_SRC=$AUDIO_SRC"
log_info "ROM_BACKUP=$ROM_BACKUP"
log_info "FONT_SRC=$FONT_SRC"

# ── Pre-flight Safety: Guarantee Master Source Directories ──
if [ -z "$AUDIO_SRC" ]; then
  for root in $MODULE_ROOTS; do
    if [ -d "$root/audio_source/ui" ]; then
      AUDIO_SRC="$root/audio_source"
      break
    fi
  done
fi
if [ -z "$AUDIO_SRC" ]; then
  for root in $MODULE_ROOTS; do
    for cand_src in "$root/product/media/audio" "$root/system/product/media/audio" "$root/system/media/audio"; do
      if [ -d "$cand_src/ui" ]; then
        AUDIO_SRC="$cand_src"
        break 2
      fi
    done
  done
fi

if [ -n "$AUDIO_SRC" ] && [ -d "$AUDIO_SRC/ui" ]; then
  if [ ! -d "/data/adb/sound_and_emoji_audio_source/ui" ]; then
    mkdir -p "/data/adb/sound_and_emoji_audio_source" 2>/dev/null
    cp -rf "$AUDIO_SRC/"* "/data/adb/sound_and_emoji_audio_source/" 2>/dev/null
  fi
  for root in $MODULE_ROOTS; do
    if [ ! -d "$root/audio_source/ui" ]; then
      mkdir -p "$root/audio_source" 2>/dev/null
      cp -rf "$AUDIO_SRC/"* "$root/audio_source/" 2>/dev/null
    fi
  done
fi

# Font source guarantee
FONT_SRC=""
for cand_fs in \
  "/data/adb/sound_and_emoji_font_source" \
  "$MODDIR/font_source" \
  "/data/adb/modules/Sound_And_Emoji_IOS/font_source"; do
  if [ -d "$cand_fs" ]; then
    FONT_SRC="$cand_fs"
    break
  fi
done
if [ -z "$FONT_SRC" ]; then
  for root in $MODULE_ROOTS; do
    if [ -d "$root/font_source" ]; then
      FONT_SRC="$root/font_source"
      break
    fi
  done
fi
if [ -z "$FONT_SRC" ]; then
  for root in $MODULE_ROOTS; do
    if [ -f "$root/system/fonts/NotoColorEmoji.ttf" ]; then
      FONT_SRC="$root/system/fonts"
      break
    fi
  done
fi

if [ -n "$FONT_SRC" ] && [ -d "$FONT_SRC" ]; then
  if [ ! -d "/data/adb/sound_and_emoji_font_source" ]; then
    mkdir -p "/data/adb/sound_and_emoji_font_source" 2>/dev/null
    cp -rf "$FONT_SRC/"* "/data/adb/sound_and_emoji_font_source/" 2>/dev/null
  fi
  for root in $MODULE_ROOTS; do
    if [ ! -d "$root/font_source" ]; then
      mkdir -p "$root/font_source" 2>/dev/null
      cp -rf "$FONT_SRC/"* "$root/font_source/" 2>/dev/null
    fi
  done
fi

# ── Load Configuration Properties ──
if [ -f "/data/adb/sound_and_emoji_config.prop" ]; then
  . "/data/adb/sound_and_emoji_config.prop"
elif [ -f "$MODDIR/config.prop" ]; then
  . "$MODDIR/config.prop"
else
  CONFIG_SOUNDS_CHARGING=1
  CONFIG_SOUNDS_LOCK_UNLOCK=1
  CONFIG_SOUNDS_KEYBOARD=1
  CONFIG_SOUNDS_CAMERA=1
  CONFIG_SOUNDS_TOUCH=1
  CONFIG_SOUNDS_RINGTONES=1
  CONFIG_SOUNDS_NOTIFICATIONS=1
  CONFIG_SOUNDS_ALARMS=1
  CONFIG_VISUAL_EMOJIS=1
  CONFIG_VISUAL_FONTS=1
fi

log "Applying configuration: charging=$CONFIG_SOUNDS_CHARGING, lock=$CONFIG_SOUNDS_LOCK_UNLOCK, kb=$CONFIG_SOUNDS_KEYBOARD, cam=$CONFIG_SOUNDS_CAMERA, emojis=$CONFIG_VISUAL_EMOJIS, fonts=$CONFIG_VISUAL_FONTS"

# ── Discover ALL Media Audio Directories Across ALL Module Roots ──
AUDIO_TARGETS=""
for root in $MODULE_ROOTS; do
  for c in \
    "$root/product/media/audio" \
    "$root/system/product/media/audio" \
    "$root/system/media/audio" \
    "$root/system_ext/media/audio" \
    "$root/system/system_ext/media/audio" \
    "$root/system/my_product/media/audio" \
    "$root/my_product/media/audio" \
    "$root/system/my_stock/media/audio" \
    "$root/my_stock/media/audio" \
    "$root/system/my_heytap/media/audio" \
    "$root/my_heytap/media/audio" \
    "$root/system/my_carrier/media/audio" \
    "$root/my_carrier/media/audio" \
    "$root/system/my_region/media/audio" \
    "$root/my_region/media/audio" \
    "$root/system/omc/media/audio" \
    "$root/omc/media/audio" \
    "$root/system/prism/media/audio" \
    "$root/prism/media/audio" \
    "$root/system/optics/media/audio" \
    "$root/optics/media/audio" \
    "$root/system/vgc/media/audio" \
    "$root/vgc/media/audio" \
    "$root/system/cust/media/audio" \
    "$root/cust/media/audio"; do
    if [ -d "$c" ]; then
      case " $AUDIO_TARGETS " in
        *" $c "*) ;;
        *) AUDIO_TARGETS="$AUDIO_TARGETS $c" ;;
      esac
    fi
  done

  # Also discover any existing directory named "ui" inside this root (excluding source/backup repos)
  for uidir in $(find "$root" -type d -name "ui" 2>/dev/null); do
    case "$uidir" in
      */audio_source/*|*/stock_fallback/*|*/webroot/*|*/font_source/*|*/rom_backup/*) continue ;;
      *)
        adir="${uidir%/ui}"
        case " $AUDIO_TARGETS " in
          *" $adir "*) ;;
          *) AUDIO_TARGETS="$AUDIO_TARGETS $adir" ;;
        esac
        ;;
    esac
  done
done

if [ -z "$AUDIO_TARGETS" ]; then
  for root in $MODULE_ROOTS; do
    AUDIO_TARGETS="$AUDIO_TARGETS $root/product/media/audio $root/system/media/audio"
  done
fi

# Do NOT modify live mounted read-only system partitions directly;
# changes must go through module roots / metamodule upper dirs only.
# (Modifying live partitions fails silently or creates unintended overlay whiteouts.)

log_info "Audio targets discovered: $AUDIO_TARGETS"

for target in $AUDIO_TARGETS; do
  mkdir -p "$target/ui" "$target/alarms" "$target/notifications" "$target/ringtones" 2>/dev/null
done

# ── Universal Audio Base Detection ──
AUDIO_BASE=""
for cand_base in \
  /system/media/audio \
  /product/media/audio \
  /system/product/media/audio \
  /system_ext/media/audio \
  /system/system_ext/media/audio \
  /vendor/media/audio \
  /odm/media/audio \
  /omc/media/audio \
  /system/omc/media/audio \
  /system/prism/media/audio \
  /optics/media/audio \
  /system/optics/media/audio \
  /my_product/media/audio \
  /my_region/media/audio \
  /my_stock/media/audio \
  /my_heytap/media/audio \
  /my_carrier/media/audio \
  /vgc/media/audio \
  /cust/media/audio; do
  if [ -d "$cand_base/ui" ]; then
    AUDIO_BASE="$cand_base"
    break
  fi
done
[ -z "$AUDIO_BASE" ] && [ -d "/system/media/audio/ui" ] && AUDIO_BASE="/system/media/audio"
[ -z "$AUDIO_BASE" ] && AUDIO_BASE="/product/media/audio"

# ── Dynamic File Resolver: Finds the actual physical sound file on the device ──
resolve_audio_file() {
  local rel1="$1"
  local rel2="$2"
  local rel3="$3"

  for base in /system/media/audio /product/media/audio /system/product/media/audio /system_ext/media/audio /system/system_ext/media/audio /odm/media/audio /vendor/media/audio /omc/media/audio /system/omc/media/audio /system/prism/media/audio /optics/media/audio /system/optics/media/audio /my_product/media/audio /my_region/media/audio /my_stock/media/audio /my_heytap/media/audio /my_carrier/media/audio /vgc/media/audio /cust/media/audio; do
    if [ -n "$rel1" ] && [ -f "$base/$rel1" ]; then
      echo "$base/$rel1"
      return 0
    fi
    if [ -n "$rel2" ] && [ -f "$base/$rel2" ]; then
      echo "$base/$rel2"
      return 0
    fi
    if [ -n "$rel3" ] && [ -f "$base/$rel3" ]; then
      echo "$base/$rel3"
      return 0
    fi
  done
  return 1
}

# ── Helper: Hardlink (same fs) or Copy iOS Audio File into Overlay ──
link_or_cp() {
  local src="$1"
  local dst="$2"
  [ ! -f "$src" ] && return
  [ "$src" = "$dst" ] && return
  if [ -f "$dst" ] && { [ "$src" -ef "$dst" ] 2>/dev/null || cmp -s "$src" "$dst" 2>/dev/null; }; then
    return
  fi
  mkdir -p "$(dirname "$dst")" 2>/dev/null
  rm -f "$dst" 2>/dev/null
  ln -f "$src" "$dst" 2>/dev/null || cp -f "$src" "$dst" 2>/dev/null
  chown 0:0 "$dst" 2>/dev/null
  chmod 644 "$dst" 2>/dev/null
  chcon u:object_r:system_file:s0 "$dst" 2>/dev/null
}

# ── Helper: Restore ROM Original File into Overlay (or remove if no ROM file exists) ──
restore_original() {
  local dst="$1"
  local filename="${dst##*/}"
  local category="${dst%/*}"
  category="${category##*/}"

  local stock_file=""
  if [ -f "$ROM_BACKUP/$category/$filename" ]; then
    stock_file="$ROM_BACKUP/$category/$filename"
  elif [ -f "/data/adb/sound_and_emoji_rom_backup/$category/$filename" ]; then
    stock_file="/data/adb/sound_and_emoji_rom_backup/$category/$filename"
  fi

  if [ -n "$stock_file" ] && [ -f "$stock_file" ]; then
    if [ -f "$dst" ] && cmp -s "$stock_file" "$dst" 2>/dev/null; then
      return
    fi
    mkdir -p "$(dirname "$dst")" 2>/dev/null
    rm -f "$dst" 2>/dev/null
    cp -f "$stock_file" "$dst" 2>/dev/null
    chown 0:0 "$dst" 2>/dev/null
    chmod 644 "$dst" 2>/dev/null
    chcon u:object_r:system_file:s0 "$dst" 2>/dev/null
  else
    rm -f "$dst" 2>/dev/null
  fi
}

# Check if Android is currently booted and the SettingsProvider Binder service is reachable
IS_BOOTED=0
SETTINGS_READY=0
if [ "$(getprop sys.boot_completed 2>/dev/null)" = "1" ]; then
  IS_BOOTED=1
  if command -v settings >/dev/null 2>&1 && settings get global device_provisioned >/dev/null 2>&1; then
    SETTINGS_READY=1
  else
    log_info "SettingsProvider Binder service unavailable in this context — skipping settings updates (will apply on boot-completed.sh)."
  fi
fi

safe_settings() {
  [ "$SETTINGS_READY" = "1" ] && settings "$@" >/dev/null 2>&1
}

# ═════════════════════════════════════════════════════════════════════
# 1. CHARGING & BATTERY
# ═════════════════════════════════════════════════════════════════════
sync_charging() {
  local enabled="$1"
  local masters="ChargingStarted.ogg LowBattery.ogg WirelessChargingStarted.ogg"
  local aliases_charge="charging_started.ogg charging.ogg Charging.ogg charge_sound.ogg charger_connection.ogg power_connect.ogg"
  local aliases_wire="wireless_charging_started.ogg"
  local aliases_low="low_battery.ogg"

  for target in $AUDIO_TARGETS; do
    if [ "$enabled" = "1" ]; then
      for f in $masters; do
        link_or_cp "$AUDIO_SRC/ui/$f" "$target/ui/$f"
      done
      for a in $aliases_charge; do
        link_or_cp "$AUDIO_SRC/ui/ChargingStarted.ogg" "$target/ui/$a"
      done
      for a in $aliases_wire; do
        link_or_cp "$AUDIO_SRC/ui/WirelessChargingStarted.ogg" "$target/ui/$a"
      done
      for a in $aliases_low; do
        link_or_cp "$AUDIO_SRC/ui/LowBattery.ogg" "$target/ui/$a"
      done
      # OEM-specific aliases (only on matching Stock ROM)
      if [ "$DETECT_ROM_TYPE" != "Custom AOSP" ]; then
        case "$DETECT_MANUFACTURER" in
          Samsung)
            link_or_cp "$AUDIO_SRC/ui/ChargingStarted.ogg" "$target/ui/sec_charger_connection.ogg"
            link_or_cp "$AUDIO_SRC/ui/LowBattery.ogg" "$target/ui/sec_low_battery.ogg"
            link_or_cp "$AUDIO_SRC/ui/LowBattery.ogg" "$target/ui/TW_Low_Battery.ogg"
            link_or_cp "$AUDIO_SRC/ui/LowBattery.ogg" "$target/ui/TW_Battery_caution.ogg"
            ;;
          OPPO|OnePlus|Realme)
            for a in oplus_charge.ogg oppo_charge.ogg realme_charge.ogg oplus_charging_started.ogg oppo_charging_started.ogg realme_charging_started.ogg charge.ogg charge_full.ogg ChargingPlugged.ogg ChargerConnection.ogg BatteryCharging.ogg usb_in.ogg; do
              link_or_cp "$AUDIO_SRC/ui/ChargingStarted.ogg" "$target/ui/$a"
            done
            for a in wireless_charging.ogg WirelessCharging.ogg oplus_wireless_charging.ogg; do
              link_or_cp "$AUDIO_SRC/ui/WirelessChargingStarted.ogg" "$target/ui/$a"
            done
            link_or_cp "$AUDIO_SRC/ui/LowBattery.ogg" "$target/ui/battery_low.ogg"
            ;;
        esac
      fi
    else
      # DISABLED: Restore ROM original files
      for f in $masters $aliases_charge $aliases_wire $aliases_low; do
        restore_original "$target/ui/$f"
      done
      if [ "$DETECT_ROM_TYPE" != "Custom AOSP" ]; then
        case "$DETECT_MANUFACTURER" in
          Samsung)
            for a in sec_charger_connection.ogg sec_low_battery.ogg TW_Low_Battery.ogg TW_Battery_caution.ogg; do
              restore_original "$target/ui/$a"
            done
            ;;
          OPPO|OnePlus|Realme)
            for a in oplus_charge.ogg oppo_charge.ogg realme_charge.ogg oplus_charging_started.ogg oppo_charging_started.ogg realme_charging_started.ogg charge.ogg charge_full.ogg ChargingPlugged.ogg ChargerConnection.ogg BatteryCharging.ogg usb_in.ogg wireless_charging.ogg WirelessCharging.ogg oplus_wireless_charging.ogg battery_low.ogg; do
              restore_original "$target/ui/$a"
            done
            ;;
        esac
      fi
    fi
  done

  if [ "$IS_BOOTED" = "1" ]; then
    if [ "$enabled" = "1" ]; then
      safe_settings put global charging_sounds_enabled 1
      local charge_f=$(resolve_audio_file "ui/ChargingStarted.ogg" "ui/charging_started.ogg" "ui/sec_charger_connection.ogg")
      local wire_f=$(resolve_audio_file "ui/WirelessChargingStarted.ogg" "ui/wireless_charging_started.ogg")
      local low_f=$(resolve_audio_file "ui/LowBattery.ogg" "ui/low_battery.ogg" "ui/sec_low_battery.ogg")

      if [ -n "$charge_f" ]; then
        resetprop ro.config.charging_started_sound "$charge_f" 2>/dev/null
        resetprop ro.config.wireless_charging_started_sound "$charge_f" 2>/dev/null
        safe_settings put global charging_started_sound "$charge_f"
        safe_settings put global wireless_charging_started_sound "$charge_f"
      fi
      if [ -n "$wire_f" ]; then
        resetprop ro.config.wireless_charging_started_sound "$wire_f" 2>/dev/null
        safe_settings put global wireless_charging_started_sound "$wire_f"
      fi
      if [ -n "$low_f" ]; then
        resetprop ro.config.low_battery_sound "$low_f" 2>/dev/null
        safe_settings put global low_battery_sound "$low_f"
      fi
    else
      # DISABLED: Restore ROM audio settings or clean up to avoid pointing to missing overlay
      local rom_charge=$(resolve_audio_file "ui/ChargingStarted.ogg" "ui/charging_started.ogg" "ui/sec_charger_connection.ogg")
      local rom_wire=$(resolve_audio_file "ui/WirelessChargingStarted.ogg" "ui/wireless_charging_started.ogg")
      local rom_low=$(resolve_audio_file "ui/LowBattery.ogg" "ui/low_battery.ogg" "ui/sec_low_battery.ogg")

      if [ -n "$rom_charge" ]; then
        resetprop ro.config.charging_started_sound "$rom_charge" 2>/dev/null
        resetprop ro.config.wireless_charging_started_sound "$rom_charge" 2>/dev/null
        safe_settings put global charging_started_sound "$rom_charge"
        safe_settings put global wireless_charging_started_sound "$rom_charge"
      else
        resetprop -d ro.config.charging_started_sound 2>/dev/null
        resetprop -d ro.config.wireless_charging_started_sound 2>/dev/null
        safe_settings delete global charging_started_sound
        safe_settings delete global wireless_charging_started_sound
      fi
      if [ -n "$rom_wire" ]; then
        safe_settings put global wireless_charging_started_sound "$rom_wire"
      fi
      if [ -n "$rom_low" ]; then
        resetprop ro.config.low_battery_sound "$rom_low" 2>/dev/null
        safe_settings put global low_battery_sound "$rom_low"
      else
        resetprop -d ro.config.low_battery_sound 2>/dev/null
        safe_settings delete global low_battery_sound
      fi
    fi
  fi
}

# ═════════════════════════════════════════════════════════════════════
# 2. LOCK & UNLOCK
# ═════════════════════════════════════════════════════════════════════
sync_lock_unlock() {
  local enabled="$1"
  local masters="Lock.ogg Unlock.ogg Trusted.ogg"

  for target in $AUDIO_TARGETS; do
    if [ "$enabled" = "1" ]; then
      for f in $masters; do
        link_or_cp "$AUDIO_SRC/ui/$f" "$target/ui/$f"
      done
      # OEM-specific aliases (only on matching Stock ROM)
      if [ "$DETECT_ROM_TYPE" != "Custom AOSP" ]; then
        case "$DETECT_MANUFACTURER" in
          Samsung)
            for a in TW_Screen_Lock.ogg S_HW_Lock.ogg; do link_or_cp "$AUDIO_SRC/ui/Lock.ogg" "$target/ui/$a"; done
            for a in TW_Screen_Unlock.ogg S_HW_Unlock.ogg; do link_or_cp "$AUDIO_SRC/ui/Unlock.ogg" "$target/ui/$a"; done
            ;;
          Xiaomi|Redmi|POCO)
            link_or_cp "$AUDIO_SRC/ui/Lock.ogg" "$target/ui/MiLock.ogg"
            link_or_cp "$AUDIO_SRC/ui/Unlock.ogg" "$target/ui/MiUnlock.ogg"
            ;;
          OPPO|OnePlus|Realme)
            for a in OppoLock.ogg ColorOS_Lock.ogg op_lock.ogg OnePlus_Lock.ogg realme_lock.ogg; do link_or_cp "$AUDIO_SRC/ui/Lock.ogg" "$target/ui/$a"; done
            for a in OppoUnlock.ogg ColorOS_Unlock.ogg op_unlock.ogg OnePlus_Unlock.ogg realme_unlock.ogg; do link_or_cp "$AUDIO_SRC/ui/Unlock.ogg" "$target/ui/$a"; done
            ;;
          Huawei)
            for a in HwLock.ogg HuaweiLock.ogg; do link_or_cp "$AUDIO_SRC/ui/Lock.ogg" "$target/ui/$a"; done
            for a in HwUnlock.ogg HuaweiUnlock.ogg; do link_or_cp "$AUDIO_SRC/ui/Unlock.ogg" "$target/ui/$a"; done
            ;;
          Honor)
            for a in HwLock.ogg HonorLock.ogg honor_lock.ogg; do link_or_cp "$AUDIO_SRC/ui/Lock.ogg" "$target/ui/$a"; done
            for a in HwUnlock.ogg HonorUnlock.ogg honor_unlock.ogg; do link_or_cp "$AUDIO_SRC/ui/Unlock.ogg" "$target/ui/$a"; done
            ;;
          Vivo|iQOO)
            for a in VivoLock.ogg vivo_lock.ogg; do link_or_cp "$AUDIO_SRC/ui/Lock.ogg" "$target/ui/$a"; done
            for a in VivoUnlock.ogg vivo_unlock.ogg; do link_or_cp "$AUDIO_SRC/ui/Unlock.ogg" "$target/ui/$a"; done
            ;;
          Motorola)
            for a in MotoLock.ogg moto_lock.ogg; do link_or_cp "$AUDIO_SRC/ui/Lock.ogg" "$target/ui/$a"; done
            for a in MotoUnlock.ogg moto_unlock.ogg; do link_or_cp "$AUDIO_SRC/ui/Unlock.ogg" "$target/ui/$a"; done
            ;;
          Sony)
            for a in SonyLock.ogg sony_lock.ogg xperia_lock.ogg; do link_or_cp "$AUDIO_SRC/ui/Lock.ogg" "$target/ui/$a"; done
            for a in SonyUnlock.ogg sony_unlock.ogg xperia_unlock.ogg; do link_or_cp "$AUDIO_SRC/ui/Unlock.ogg" "$target/ui/$a"; done
            ;;
          ASUS)
            for a in AsusLock.ogg asus_lock.ogg; do link_or_cp "$AUDIO_SRC/ui/Lock.ogg" "$target/ui/$a"; done
            for a in AsusUnlock.ogg asus_unlock.ogg; do link_or_cp "$AUDIO_SRC/ui/Unlock.ogg" "$target/ui/$a"; done
            ;;
          Tecno|Infinix|Itel)
            for a in tecno_lock.ogg infinix_lock.ogg; do link_or_cp "$AUDIO_SRC/ui/Lock.ogg" "$target/ui/$a"; done
            for a in tecno_unlock.ogg infinix_unlock.ogg; do link_or_cp "$AUDIO_SRC/ui/Unlock.ogg" "$target/ui/$a"; done
            ;;
          Meizu)
            for a in flyme_lock.ogg MeizuLock.ogg; do link_or_cp "$AUDIO_SRC/ui/Lock.ogg" "$target/ui/$a"; done
            for a in flyme_unlock.ogg MeizuUnlock.ogg; do link_or_cp "$AUDIO_SRC/ui/Unlock.ogg" "$target/ui/$a"; done
            ;;
        esac
      fi
    else
      # DISABLED: Restore ROM original files
      for f in $masters; do
        restore_original "$target/ui/$f"
      done
      if [ "$DETECT_ROM_TYPE" != "Custom AOSP" ]; then
        case "$DETECT_MANUFACTURER" in
          Samsung)
            for a in TW_Screen_Lock.ogg S_HW_Lock.ogg TW_Screen_Unlock.ogg S_HW_Unlock.ogg; do restore_original "$target/ui/$a"; done
            ;;
          Xiaomi|Redmi|POCO)
            for a in MiLock.ogg MiUnlock.ogg; do restore_original "$target/ui/$a"; done
            ;;
          OPPO|OnePlus|Realme)
            for a in OppoLock.ogg ColorOS_Lock.ogg op_lock.ogg OnePlus_Lock.ogg realme_lock.ogg OppoUnlock.ogg ColorOS_Unlock.ogg op_unlock.ogg OnePlus_Unlock.ogg realme_unlock.ogg; do restore_original "$target/ui/$a"; done
            ;;
          Huawei)
            for a in HwLock.ogg HuaweiLock.ogg HwUnlock.ogg HuaweiUnlock.ogg; do restore_original "$target/ui/$a"; done
            ;;
          Honor)
            for a in HwLock.ogg HonorLock.ogg honor_lock.ogg HwUnlock.ogg HonorUnlock.ogg honor_unlock.ogg; do restore_original "$target/ui/$a"; done
            ;;
          Vivo|iQOO)
            for a in VivoLock.ogg vivo_lock.ogg VivoUnlock.ogg vivo_unlock.ogg; do restore_original "$target/ui/$a"; done
            ;;
          Motorola)
            for a in MotoLock.ogg moto_lock.ogg MotoUnlock.ogg moto_unlock.ogg; do restore_original "$target/ui/$a"; done
            ;;
          Sony)
            for a in SonyLock.ogg sony_lock.ogg xperia_lock.ogg SonyUnlock.ogg sony_unlock.ogg xperia_unlock.ogg; do restore_original "$target/ui/$a"; done
            ;;
          ASUS)
            for a in AsusLock.ogg asus_lock.ogg AsusUnlock.ogg asus_unlock.ogg; do restore_original "$target/ui/$a"; done
            ;;
          Tecno|Infinix|Itel)
            for a in tecno_lock.ogg infinix_lock.ogg tecno_unlock.ogg infinix_unlock.ogg; do restore_original "$target/ui/$a"; done
            ;;
          Meizu)
            for a in flyme_lock.ogg MeizuLock.ogg flyme_unlock.ogg MeizuUnlock.ogg; do restore_original "$target/ui/$a"; done
            ;;
        esac
      fi
    fi
  done

  if [ "$IS_BOOTED" = "1" ]; then
    if [ "$enabled" = "1" ]; then
      local lock_f=$(resolve_audio_file "ui/Lock.ogg" "ui/lock.ogg" "ui/MiLock.ogg")
      local unlock_f=$(resolve_audio_file "ui/Unlock.ogg" "ui/unlock.ogg" "ui/MiUnlock.ogg")
      local trust_f=$(resolve_audio_file "ui/Trusted.ogg" "ui/trusted.ogg")

      if [ "$DETECT_ROM_TYPE" != "Custom AOSP" ]; then
        case "$DETECT_MANUFACTURER" in
          Samsung)
            [ -f "${AUDIO_BASE}/ui/TW_Screen_Lock.ogg" ] && lock_f="${AUDIO_BASE}/ui/TW_Screen_Lock.ogg"
            [ -f "${AUDIO_BASE}/ui/TW_Screen_Unlock.ogg" ] && unlock_f="${AUDIO_BASE}/ui/TW_Screen_Unlock.ogg"
            ;;
          Xiaomi|Redmi|POCO)
            [ -f "${AUDIO_BASE}/ui/MiLock.ogg" ] && lock_f="${AUDIO_BASE}/ui/MiLock.ogg"
            [ -f "${AUDIO_BASE}/ui/MiUnlock.ogg" ] && unlock_f="${AUDIO_BASE}/ui/MiUnlock.ogg"
            ;;
          OPPO|OnePlus|Realme)
            [ -f "${AUDIO_BASE}/ui/OppoLock.ogg" ] && lock_f="${AUDIO_BASE}/ui/OppoLock.ogg"
            [ -f "${AUDIO_BASE}/ui/OppoUnlock.ogg" ] && unlock_f="${AUDIO_BASE}/ui/OppoUnlock.ogg"
            ;;
        esac
      fi

      if [ -n "$lock_f" ]; then
        resetprop ro.config.lock_sound "$lock_f" 2>/dev/null
        safe_settings put global lock_sound "$lock_f"
        safe_settings put system lock_sound "$lock_f"
      fi
      if [ -n "$unlock_f" ]; then
        resetprop ro.config.unlock_sound "$unlock_f" 2>/dev/null
        safe_settings put global unlock_sound "$unlock_f"
        safe_settings put system unlock_sound "$unlock_f"
      fi
      if [ -n "$trust_f" ]; then
        resetprop ro.config.trusted_sound "$trust_f" 2>/dev/null
        safe_settings put global trusted_sound "$trust_f"
      fi
      safe_settings put system lockscreen_sounds_enabled 1
    else
      # DISABLED: Restore original ROM settings or clean up
      local rom_lock=$(resolve_audio_file "ui/Lock.ogg" "ui/lock.ogg" "ui/MiLock.ogg")
      local rom_unlock=$(resolve_audio_file "ui/Unlock.ogg" "ui/unlock.ogg" "ui/MiUnlock.ogg")

      if [ -n "$rom_lock" ]; then
        resetprop ro.config.lock_sound "$rom_lock" 2>/dev/null
        safe_settings put global lock_sound "$rom_lock"
        safe_settings put system lock_sound "$rom_lock"
      else
        resetprop -d ro.config.lock_sound 2>/dev/null
        safe_settings delete global lock_sound
        safe_settings delete system lock_sound
      fi
      if [ -n "$rom_unlock" ]; then
        resetprop ro.config.unlock_sound "$rom_unlock" 2>/dev/null
        safe_settings put global unlock_sound "$rom_unlock"
        safe_settings put system unlock_sound "$rom_unlock"
      else
        resetprop -d ro.config.unlock_sound 2>/dev/null
        safe_settings delete global unlock_sound
        safe_settings delete system unlock_sound
      fi
      resetprop -d ro.config.trusted_sound 2>/dev/null
      safe_settings delete global trusted_sound
    fi
  fi
}

# ═════════════════════════════════════════════════════════════════════
# 3. KEYBOARD
# ═════════════════════════════════════════════════════════════════════
sync_keyboard() {
  local enabled="$1"
  local masters="KeypressStandard.ogg KeypressSpacebar.ogg KeypressDelete.ogg KeypressReturn.ogg KeypressInvalid.ogg"

  for target in $AUDIO_TARGETS; do
    if [ "$enabled" = "1" ]; then
      for f in $masters; do
        link_or_cp "$AUDIO_SRC/ui/$f" "$target/ui/$f"
      done
    else
      for f in $masters; do
        restore_original "$target/ui/$f"
      done
    fi
  done

  if [ "$IS_BOOTED" = "1" ]; then
    if [ "$enabled" = "1" ]; then
      local key_std=$(resolve_audio_file "ui/KeypressStandard.ogg" "ui/keypressstandard.ogg" "ui/keypress_standard.ogg")
      local key_spc=$(resolve_audio_file "ui/KeypressSpacebar.ogg" "ui/keypressspacebar.ogg" "ui/keypress_spacebar.ogg")
      local key_del=$(resolve_audio_file "ui/KeypressDelete.ogg" "ui/keypressdelete.ogg" "ui/keypress_delete.ogg")
      local key_ret=$(resolve_audio_file "ui/KeypressReturn.ogg" "ui/keypressreturn.ogg" "ui/keypress_return.ogg")
      local key_inv=$(resolve_audio_file "ui/KeypressInvalid.ogg" "ui/keypressinvalid.ogg" "ui/keypress_invalid.ogg")

      if [ -n "$key_std" ]; then
        resetprop ro.config.sound_fx_key "$key_std" 2>/dev/null
        resetprop ro.config.sound_fx_keypress_standard "$key_std" 2>/dev/null
        [ -n "$key_spc" ] && resetprop ro.config.sound_fx_keypress_spacebar "$key_spc" 2>/dev/null
        [ -n "$key_del" ] && resetprop ro.config.sound_fx_keypress_delete "$key_del" 2>/dev/null
        [ -n "$key_ret" ] && resetprop ro.config.sound_fx_keypress_return "$key_ret" 2>/dev/null
        [ -n "$key_inv" ] && resetprop ro.config.sound_fx_keypress_invalid "$key_inv" 2>/dev/null
      fi
    else
      # DISABLED: Restore original ROM settings or clean up
      local rom_key_std=$(resolve_audio_file "ui/KeypressStandard.ogg" "ui/keypressstandard.ogg" "ui/keypress_standard.ogg")
      if [ -n "$rom_key_std" ]; then
        resetprop ro.config.sound_fx_key "$rom_key_std" 2>/dev/null
        resetprop ro.config.sound_fx_keypress_standard "$rom_key_std" 2>/dev/null
      else
        resetprop -d ro.config.sound_fx_key 2>/dev/null
        resetprop -d ro.config.sound_fx_keypress_standard 2>/dev/null
        resetprop -d ro.config.sound_fx_keypress_spacebar 2>/dev/null
        resetprop -d ro.config.sound_fx_keypress_delete 2>/dev/null
        resetprop -d ro.config.sound_fx_keypress_return 2>/dev/null
        resetprop -d ro.config.sound_fx_keypress_invalid 2>/dev/null
      fi
    fi
  fi
}

# ═════════════════════════════════════════════════════════════════════
# 4. CAMERA & RECORDING
# ═════════════════════════════════════════════════════════════════════
sync_camera() {
  local enabled="$1"
  local masters="camera_click.ogg camera_focus.ogg screenshot.ogg VideoRecord.ogg VideoStop.ogg"
  local aliases_click="Shutter.ogg shutter.ogg camera_click_fast.ogg camera_fast_burst.ogg camera_fast_burst_end.ogg camera_shutter.ogg shutter_sound.ogg camera_shutter_sound.ogg oplus_camera_click.ogg oppo_camera_click.ogg realme_camera_click.ogg"
  local aliases_focus="cam_st_flanger.ogg focus.ogg"
  local aliases_video="videorecord.ogg videostop.ogg"

  for target in $AUDIO_TARGETS; do
    if [ "$enabled" = "1" ]; then
      for f in $masters; do
        link_or_cp "$AUDIO_SRC/ui/$f" "$target/ui/$f"
      done
      link_or_cp "$AUDIO_SRC/ui/screenshot.ogg" "$target/ui/Screenshot.ogg"
      # Universal camera click/shutter aliases (covers AOSP, Leica/MIUI, Samsung, GCam ports)
      for a in $aliases_click; do
        link_or_cp "$AUDIO_SRC/ui/camera_click.ogg" "$target/ui/$a"
      done
      # Universal camera focus aliases
      for a in $aliases_focus; do
        link_or_cp "$AUDIO_SRC/ui/camera_focus.ogg" "$target/ui/$a"
      done
      link_or_cp "$AUDIO_SRC/ui/VideoRecord.ogg" "$target/ui/videorecord.ogg"
      link_or_cp "$AUDIO_SRC/ui/VideoStop.ogg" "$target/ui/videostop.ogg"
    else
      for f in $masters; do
        restore_original "$target/ui/$f"
      done
      restore_original "$target/ui/Screenshot.ogg"
      for a in $aliases_click; do
        restore_original "$target/ui/$a"
      done
      for a in $aliases_focus; do
        restore_original "$target/ui/$a"
      done
      restore_original "$target/ui/videorecord.ogg"
      restore_original "$target/ui/videostop.ogg"
    fi
  done

  if [ "$IS_BOOTED" = "1" ]; then
    if [ "$DETECT_ROM_TYPE" = "Custom AOSP" ] || { [ "$DETECT_MANUFACTURER" != "OPPO" ] && [ "$DETECT_MANUFACTURER" != "OnePlus" ] && [ "$DETECT_MANUFACTURER" != "Realme" ]; }; then
      if [ "$enabled" = "1" ]; then
        local cam_f=$(resolve_audio_file "ui/camera_click.ogg" "ui/Shutter.ogg" "ui/shutter.ogg")
        local foc_f=$(resolve_audio_file "ui/camera_focus.ogg" "ui/cam_st_flanger.ogg" "ui/focus.ogg")
        local rec_s=$(resolve_audio_file "ui/VideoRecord.ogg" "ui/videorecord.ogg")
        local rec_e=$(resolve_audio_file "ui/VideoStop.ogg" "ui/videostop.ogg")
        [ -n "$cam_f" ] && resetprop ro.config.camera_sound "$cam_f" 2>/dev/null && resetprop ro.config.shutter_sound "$cam_f" 2>/dev/null
        [ -n "$foc_f" ] && resetprop ro.config.camera_focus_sound "$foc_f" 2>/dev/null
        [ -n "$rec_s" ] && resetprop ro.config.camera_record_start "$rec_s" 2>/dev/null
        [ -n "$rec_e" ] && resetprop ro.config.camera_record_stop "$rec_e" 2>/dev/null
        safe_settings put system camera_sounds_enabled 1
      else
        local rom_cam=$(resolve_audio_file "ui/camera_click.ogg" "ui/Shutter.ogg" "ui/shutter.ogg")
        local rom_foc=$(resolve_audio_file "ui/camera_focus.ogg" "ui/cam_st_flanger.ogg" "ui/focus.ogg")
        if [ -n "$rom_cam" ]; then
          resetprop ro.config.camera_sound "$rom_cam" 2>/dev/null
          resetprop ro.config.shutter_sound "$rom_cam" 2>/dev/null
        else
          resetprop -d ro.config.camera_sound 2>/dev/null
          resetprop -d ro.config.shutter_sound 2>/dev/null
        fi
        if [ -n "$rom_foc" ]; then
          resetprop ro.config.camera_focus_sound "$rom_foc" 2>/dev/null
        else
          resetprop -d ro.config.camera_focus_sound 2>/dev/null
        fi
        resetprop -d ro.config.camera_record_start 2>/dev/null
        resetprop -d ro.config.camera_record_stop 2>/dev/null
      fi
    fi
  fi
}

# ═════════════════════════════════════════════════════════════════════
# 5. TOUCH & INTERFACE
# ═════════════════════════════════════════════════════════════════════
sync_touch() {
  local enabled="$1"
  local masters="Effect_Tick.ogg VolumeIncremental.ogg InCallNotification.ogg Dock.ogg Undock.ogg"

  for target in $AUDIO_TARGETS; do
    if [ "$enabled" = "1" ]; then
      for f in $masters; do
        link_or_cp "$AUDIO_SRC/ui/$f" "$target/ui/$f"
      done
      link_or_cp "$AUDIO_SRC/ui/Effect_Tick.ogg" "$target/ui/effect_tick.ogg"
      link_or_cp "$AUDIO_SRC/ui/InCallNotification.ogg" "$target/ui/incallnotification.ogg"
      for a in volume_incremental.ogg Volume_Incremental.ogg volume_control.ogg; do
        link_or_cp "$AUDIO_SRC/ui/VolumeIncremental.ogg" "$target/ui/$a"
      done
      for a in dock.ogg undock.ogg; do
        link_or_cp "$AUDIO_SRC/ui/Effect_Tick.ogg" "$target/ui/$a"
      done
      # OEM-specific aliases (only on matching Stock ROM)
      if [ "$DETECT_ROM_TYPE" != "Custom AOSP" ]; then
        case "$DETECT_MANUFACTURER" in
          Samsung)
            for a in TW_Touch.ogg S_HW_Touch.ogg OneUI_Touch.ogg TW_SIP.ogg TW_Pickup.ogg TW_Hangup.ogg TW_Noti.ogg; do
              link_or_cp "$AUDIO_SRC/ui/Effect_Tick.ogg" "$target/ui/$a"
            done
            link_or_cp "$AUDIO_SRC/ui/VolumeIncremental.ogg" "$target/ui/TW_Volume_control.ogg"
            link_or_cp "$AUDIO_SRC/ui/VolumeIncremental.ogg" "$target/ui/Media_Volume.ogg"
            ;;
          Xiaomi|Redmi|POCO)
            link_or_cp "$AUDIO_SRC/ui/Effect_Tick.ogg" "$target/ui/MiTouch.ogg"
            link_or_cp "$AUDIO_SRC/ui/Effect_Tick.ogg" "$target/ui/folder_open.ogg"
            ;;
          OPPO|OnePlus|Realme)
            for a in OppoTouch.ogg ColorOS_Touch.ogg op_touch.ogg OnePlus_Touch.ogg realme_touch.ogg oplus_touch.ogg; do
              link_or_cp "$AUDIO_SRC/ui/Effect_Tick.ogg" "$target/ui/$a"
            done
            for a in oplus_volume.ogg OppoVolume.ogg ColorOS_Volume.ogg realme_volume.ogg; do
              link_or_cp "$AUDIO_SRC/ui/VolumeIncremental.ogg" "$target/ui/$a"
            done
            ;;
          Huawei)
            for a in HwTouch.ogg HuaweiTouch.ogg; do
              link_or_cp "$AUDIO_SRC/ui/Effect_Tick.ogg" "$target/ui/$a"
            done
            ;;
          Honor)
            for a in HwTouch.ogg HonorTouch.ogg honor_touch.ogg; do
              link_or_cp "$AUDIO_SRC/ui/Effect_Tick.ogg" "$target/ui/$a"
            done
            ;;
          Vivo|iQOO)
            for a in VivoTouch.ogg vivo_touch.ogg; do
              link_or_cp "$AUDIO_SRC/ui/Effect_Tick.ogg" "$target/ui/$a"
            done
            ;;
          Motorola)
            for a in MotoTouch.ogg moto_touch.ogg; do
              link_or_cp "$AUDIO_SRC/ui/Effect_Tick.ogg" "$target/ui/$a"
            done
            ;;
          Sony)
            for a in SonyTouch.ogg sony_touch.ogg xperia_touch.ogg; do
              link_or_cp "$AUDIO_SRC/ui/Effect_Tick.ogg" "$target/ui/$a"
            done
            ;;
          ASUS)
            for a in AsusTouch.ogg asus_touch.ogg; do
              link_or_cp "$AUDIO_SRC/ui/Effect_Tick.ogg" "$target/ui/$a"
            done
            ;;
          Tecno|Infinix|Itel)
            for a in tecno_touch.ogg infinix_touch.ogg HiOS_Touch.ogg XOS_Touch.ogg; do
              link_or_cp "$AUDIO_SRC/ui/Effect_Tick.ogg" "$target/ui/$a"
            done
            ;;
          Meizu)
            for a in flyme_touch.ogg MeizuTouch.ogg; do
              link_or_cp "$AUDIO_SRC/ui/Effect_Tick.ogg" "$target/ui/$a"
            done
            ;;
        esac
      fi
    else
      # DISABLED: Restore ROM original files
      for f in $masters; do
        restore_original "$target/ui/$f"
      done
      for a in effect_tick.ogg incallnotification.ogg volume_incremental.ogg Volume_Incremental.ogg volume_control.ogg dock.ogg undock.ogg; do
        restore_original "$target/ui/$a"
      done
      if [ "$DETECT_ROM_TYPE" != "Custom AOSP" ]; then
        case "$DETECT_MANUFACTURER" in
          Samsung)
            for a in TW_Touch.ogg S_HW_Touch.ogg OneUI_Touch.ogg TW_SIP.ogg TW_Pickup.ogg TW_Hangup.ogg TW_Noti.ogg TW_Volume_control.ogg Media_Volume.ogg; do
              restore_original "$target/ui/$a"
            done
            ;;
          Xiaomi|Redmi|POCO)
            for a in MiTouch.ogg folder_open.ogg; do restore_original "$target/ui/$a"; done
            ;;
          OPPO|OnePlus|Realme)
            for a in OppoTouch.ogg ColorOS_Touch.ogg op_touch.ogg OnePlus_Touch.ogg realme_touch.ogg oplus_touch.ogg oplus_volume.ogg OppoVolume.ogg ColorOS_Volume.ogg realme_volume.ogg; do restore_original "$target/ui/$a"; done
            ;;
          Huawei)
            for a in HwTouch.ogg HuaweiTouch.ogg; do restore_original "$target/ui/$a"; done
            ;;
          Honor)
            for a in HwTouch.ogg HonorTouch.ogg honor_touch.ogg; do restore_original "$target/ui/$a"; done
            ;;
          Vivo|iQOO)
            for a in VivoTouch.ogg vivo_touch.ogg; do restore_original "$target/ui/$a"; done
            ;;
          Motorola)
            for a in MotoTouch.ogg moto_touch.ogg; do restore_original "$target/ui/$a"; done
            ;;
          Sony)
            for a in SonyTouch.ogg sony_touch.ogg xperia_touch.ogg; do restore_original "$target/ui/$a"; done
            ;;
          ASUS)
            for a in AsusTouch.ogg asus_touch.ogg; do restore_original "$target/ui/$a"; done
            ;;
          Tecno|Infinix|Itel)
            for a in tecno_touch.ogg infinix_touch.ogg HiOS_Touch.ogg XOS_Touch.ogg; do restore_original "$target/ui/$a"; done
            ;;
          Meizu)
            for a in flyme_touch.ogg MeizuTouch.ogg; do restore_original "$target/ui/$a"; done
            ;;
        esac
      fi
    fi
  done

  if [ "$IS_BOOTED" = "1" ]; then
    if [ "$enabled" = "1" ]; then
      local dock_f=$(resolve_audio_file "ui/Dock.ogg" "ui/dock.ogg")
      local undock_f=$(resolve_audio_file "ui/Undock.ogg" "ui/undock.ogg")

      if [ -n "$dock_f" ]; then
        safe_settings put global desk_dock_sound "$dock_f"
        safe_settings put global car_dock_sound "$dock_f"
      fi
      if [ -n "$undock_f" ]; then
        safe_settings put global desk_undock_sound "$undock_f"
        safe_settings put global car_undock_sound "$undock_f"
      fi
    else
      local rom_dock=$(resolve_audio_file "ui/Dock.ogg" "ui/dock.ogg")
      local rom_undock=$(resolve_audio_file "ui/Undock.ogg" "ui/undock.ogg")

      if [ -n "$rom_dock" ]; then
        safe_settings put global desk_dock_sound "$rom_dock"
        safe_settings put global car_dock_sound "$rom_dock"
      else
        safe_settings delete global desk_dock_sound
        safe_settings delete global car_dock_sound
      fi
      if [ -n "$rom_undock" ]; then
        safe_settings put global desk_undock_sound "$rom_undock"
        safe_settings put global car_undock_sound "$rom_undock"
      else
        safe_settings delete global desk_undock_sound
        safe_settings delete global car_undock_sound
      fi
    fi
  fi
}

# ═════════════════════════════════════════════════════════════════════
# 6. RINGTONES, NOTIFICATIONS, ALARMS
# ═════════════════════════════════════════════════════════════════════
sync_ringtones() {
  local enabled="$1"
  local files="IOSDefaultRingtone.ogg IOSReflection.ogg IOSSashimi.ogg"
  for target in $AUDIO_TARGETS; do
    if [ "$enabled" = "1" ]; then
      for f in $files; do
        link_or_cp "$AUDIO_SRC/ringtones/$f" "$target/ringtones/$f"
      done
    else
      rm -f "$target/ringtones/"* 2>/dev/null
    fi
  done

  if [ "$IS_BOOTED" = "1" ]; then
    if [ "$enabled" = "1" ]; then
      resetprop ro.config.ringtone IOSDefaultRingtone.ogg 2>/dev/null
    elif [ "$(getprop ro.config.ringtone 2>/dev/null)" = "IOSDefaultRingtone.ogg" ]; then
      resetprop -d ro.config.ringtone 2>/dev/null
    fi
  fi
}

sync_notifications() {
  local enabled="$1"
  local files="IOSCalendarAlert.ogg IOSDefaultMessageNotification.ogg IOSNewMail.ogg IOSNotification0.ogg IOSNotification1.ogg IOSReminderAlert.ogg IOSSentMessage.ogg"
  for target in $AUDIO_TARGETS; do
    if [ "$enabled" = "1" ]; then
      for f in $files; do
        link_or_cp "$AUDIO_SRC/notifications/$f" "$target/notifications/$f"
      done
    else
      rm -f "$target/notifications/"* 2>/dev/null
    fi
  done

  if [ "$IS_BOOTED" = "1" ]; then
    if [ "$enabled" = "1" ]; then
      resetprop ro.config.notification_sound IOSDefaultMessageNotification.ogg 2>/dev/null
    elif [ "$(getprop ro.config.notification_sound 2>/dev/null)" = "IOSDefaultMessageNotification.ogg" ]; then
      resetprop -d ro.config.notification_sound 2>/dev/null
    fi
  fi
}

sync_alarms() {
  local enabled="$1"
  local files="IOSBedtimeAlarm.ogg IOSDefaultAlarm.ogg IOSNightstandAlarm.ogg"
  for target in $AUDIO_TARGETS; do
    if [ "$enabled" = "1" ]; then
      for f in $files; do
        link_or_cp "$AUDIO_SRC/alarms/$f" "$target/alarms/$f"
      done
    else
      rm -f "$target/alarms/"* 2>/dev/null
    fi
  done

  if [ "$IS_BOOTED" = "1" ]; then
    if [ "$enabled" = "1" ]; then
      resetprop ro.config.alarm_alert IOSDefaultAlarm.ogg 2>/dev/null
    elif [ "$(getprop ro.config.alarm_alert 2>/dev/null)" = "IOSDefaultAlarm.ogg" ]; then
      resetprop -d ro.config.alarm_alert 2>/dev/null
    fi
  fi
}

# ═════════════════════════════════════════════════════════════════════
# 7. VISUAL (EMOJIS & FONTS)
# ═════════════════════════════════════════════════════════════════════
FONT_TARGETS=""
for root in $MODULE_ROOTS; do
  for cand in \
    "$root/system/fonts" \
    "$root/product/fonts" \
    "$root/system/product/fonts" \
    "$root/system_ext/fonts" \
    "$root/system/system_ext/fonts"; do
    if [ -d "$cand" ]; then
      case " $FONT_TARGETS " in
        *" $cand "*) ;;
        *) FONT_TARGETS="$FONT_TARGETS $cand" ;;
      esac
    fi
  done
done
[ -z "$FONT_TARGETS" ] && FONT_TARGETS="$MODDIR/system/fonts"

# Also include live system fonts targets if writable/mounted
for live_f in /system/fonts /product/fonts /system_ext/fonts; do
  if [ -d "$live_f" ]; then
    case " $FONT_TARGETS " in
      *" $live_f "*) ;;
      *) FONT_TARGETS="$FONT_TARGETS $live_f" ;;
    esac
  fi
done

log_info "Font targets discovered: $FONT_TARGETS"

sync_emojis() {
  local enabled="$1"
  local src_font=""
  for cand_f in \
    "$FONT_SRC/NotoColorEmoji.ttf" \
    "$MODDIR/font_source/NotoColorEmoji.ttf" \
    "/data/adb/sound_and_emoji_font_source/NotoColorEmoji.ttf" \
    "$MODDIR/system/fonts/NotoColorEmoji.ttf" \
    "$MODDIR/product/fonts/NotoColorEmoji.ttf"; do
    if [ -f "$cand_f" ]; then
      src_font="$cand_f"
      break
    fi
  done

  _link_emoji_alias() {
    rm -f "$1/$2" 2>/dev/null
    ln "$1/NotoColorEmoji.ttf" "$1/$2" 2>/dev/null || cp -f "$1/NotoColorEmoji.ttf" "$1/$2" 2>/dev/null
  }

  for fdir in $FONT_TARGETS; do
    if [ "$enabled" = "1" ]; then
      if [ -f "$src_font" ]; then
        if [ ! -f "$fdir/NotoColorEmoji.ttf" ] || { ! [ "$src_font" -ef "$fdir/NotoColorEmoji.ttf" ] 2>/dev/null && ! cmp -s "$src_font" "$fdir/NotoColorEmoji.ttf" 2>/dev/null; }; then
          rm -f "$fdir/NotoColorEmoji.ttf" 2>/dev/null
          ln -f "$src_font" "$fdir/NotoColorEmoji.ttf" 2>/dev/null || cp -f "$src_font" "$fdir/NotoColorEmoji.ttf" 2>/dev/null
        fi
        # AOSP standard companions (used on Android 12 and newer)
        _link_emoji_alias "$fdir" "NotoColorEmojiFlags.ttf"
        _link_emoji_alias "$fdir" "NotoColorEmojiLegacy.ttf"
        # OEM-specific emoji aliases (only on matching Stock ROM)
        if [ "$DETECT_ROM_TYPE" != "Custom AOSP" ]; then
          case "$DETECT_MANUFACTURER" in
            Samsung)
              _link_emoji_alias "$fdir" "SamsungColorEmoji.ttf" ;;
            Xiaomi|Redmi|POCO)
              _link_emoji_alias "$fdir" "MiuiColorEmoji.ttf"
              _link_emoji_alias "$fdir" "MiuiEmoji.ttf" ;;
            OPPO|OnePlus|Realme)
              _link_emoji_alias "$fdir" "OPFontEmoji.ttf"
              _link_emoji_alias "$fdir" "OnePlusColorEmoji.ttf"
              _link_emoji_alias "$fdir" "OnePlusEmoji.ttf" ;;
            Huawei)
              _link_emoji_alias "$fdir" "HwColorEmoji.ttf"
              _link_emoji_alias "$fdir" "HuaweiColorEmoji.ttf" ;;
            Honor)
              _link_emoji_alias "$fdir" "HwColorEmoji.ttf"
              _link_emoji_alias "$fdir" "HuaweiColorEmoji.ttf"
              _link_emoji_alias "$fdir" "HonorColorEmoji.ttf" ;;
            Lge|LG)
              _link_emoji_alias "$fdir" "LGColorEmoji.ttf"
              _link_emoji_alias "$fdir" "LGNotoColorEmoji.ttf" ;;
            Htc|HTC)
              _link_emoji_alias "$fdir" "HTC_ColorEmoji.ttf" ;;
            Meizu)
              _link_emoji_alias "$fdir" "MeizuColorEmoji.ttf"
              _link_emoji_alias "$fdir" "FlymeEmoji.ttf" ;;
          esac
        fi
      fi
    else
      rm -f "$fdir/"*[Ee]moji*.ttf 2>/dev/null
    fi
  done
}

sync_fonts() {
  local enabled="$1"
  local sdir="$FONT_SRC"
  [ ! -d "$sdir" ] && sdir="$MODDIR/font_source"
  [ ! -d "$sdir" ] && sdir="/data/adb/sound_and_emoji_font_source"
  for fdir in $FONT_TARGETS; do
    if [ "$enabled" = "1" ]; then
      if [ -d "$sdir" ]; then
        for f in "$sdir"/SF-Pro-Display-*.ttf; do
          if [ -f "$f" ]; then
            fname="${f##*/}"
            if [ ! -s "$fdir/$fname" ]; then
              rm -f "$fdir/$fname" 2>/dev/null
              ln -f "$f" "$fdir/$fname" 2>/dev/null || cp -f "$f" "$fdir/$fname" 2>/dev/null
            fi
          fi
        done
      fi
    else
      rm -f "$fdir"/SF-Pro-Display-*.ttf 2>/dev/null
    fi
  done
}

# ── Execute All Synchronizations ──
sync_charging "${CONFIG_SOUNDS_CHARGING:-1}"
sync_lock_unlock "${CONFIG_SOUNDS_LOCK_UNLOCK:-1}"
sync_keyboard "${CONFIG_SOUNDS_KEYBOARD:-1}"
sync_camera "${CONFIG_SOUNDS_CAMERA:-1}"
sync_touch "${CONFIG_SOUNDS_TOUCH:-1}"
sync_ringtones "${CONFIG_SOUNDS_RINGTONES:-1}"
sync_notifications "${CONFIG_SOUNDS_NOTIFICATIONS:-1}"
sync_alarms "${CONFIG_SOUNDS_ALARMS:-1}"
sync_emojis "${CONFIG_VISUAL_EMOJIS:-1}"
sync_fonts "${CONFIG_VISUAL_FONTS:-1}"

# Refresh permissions and SELinux contexts across all module trees
for root in $MODULE_ROOTS; do
  for target in $AUDIO_TARGETS; do
    case "$target" in
      "$root"/*)
        chown -R 0:0 "$target" 2>/dev/null
        chmod -R 644 "$target"/* 2>/dev/null
        chmod 755 "$target" "$target/ui" "$target/alarms" "$target/notifications" "$target/ringtones" 2>/dev/null
        ;;
    esac
  done

  for p in system product system_ext my_product my_stock my_heytap my_carrier my_region omc prism optics cust vgc; do
    [ -d "$root/$p" ] && chcon -R u:object_r:system_file:s0 "$root/$p" 2>/dev/null
    [ -d "$root/system/$p" ] && chcon -R u:object_r:system_file:s0 "$root/system/$p" 2>/dev/null
  done

  # Synchronize config.json and config.prop across all module roots
  [ -f "/data/adb/sound_and_emoji_config.json" ] && cp -f "/data/adb/sound_and_emoji_config.json" "$root/config.json" 2>/dev/null
  [ -f "/data/adb/sound_and_emoji_config.prop" ] && cp -f "/data/adb/sound_and_emoji_config.prop" "$root/config.prop" 2>/dev/null
done

# Sync filesystem writes to disk and ext4 loop image
sync 2>/dev/null

# NOTE: Do NOT write to /proc/sys/vm/drop_caches here — dropping the entire
# VFS pagecache freezes Android WebView / KernelSU UI while the user is interacting.

# Live runtime reload notes:
# Do NOT crash or kill com.android.systemui while user is inside root manager / WebUI.
# Killing SystemUI breaks the active WebView IPC connection, freezes touch inputs,
# and crashes root manager windows on modern Android 14/15/16.
# The user restarts the device cleanly when ready, or the changes take effect naturally.

log_success "Configuration applied successfully to all active targets across all module roots."
mod_log_end "APPLY CONFIG"
exit 0
