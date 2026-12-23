#!/system/bin/sh
# Sound_And_Emoji_IOS — service.sh
# Executed in late_start service mode (NON-BLOCKING).
#
# This script handles:
# 1. Force-setting ro.config.* properties via resetprop (all environments)
# 2. Replacing ALL emoji font files across ALL apps (all environments)
# 3. Disabling GMS font provider that re-downloads stock emojis
# 4. Facebook/Meta emoji lock + cache cleanup
# 5. Gboard cache cleanup
# 6. Media scanning (all environments)

MODDIR="${0%/*}"
[ "$MODDIR" = "$0" ] || [ -z "$MODDIR" ] && MODDIR="."

# ─── Unified Logging Engine ──────────────────────────────────────────
CURRENT_STAGE="SERVICE"
if [ -f "$MODDIR/log_utils.sh" ]; then
  . "$MODDIR/log_utils.sh"
fi

if ! command -v mod_log >/dev/null 2>&1; then
  mod_log() { echo "$(date '+%Y-%m-%d %H:%M:%S') [SERVICE] [$2] $3" >> "$MODDIR/service.log" 2>/dev/null; }
  log_info() { mod_log "SERVICE" "INFO" "$1"; }
  log_warn() { mod_log "SERVICE" "WARN" "$1"; }
  log_error() { mod_log "SERVICE" "ERROR" "$1"; }
  log_success() { mod_log "SERVICE" "SUCCESS" "$1"; }
  mod_log_banner() { echo "=== STAGE: $1 ===" >> "$MODDIR/service.log" 2>/dev/null; }
  mod_log_device_info() { :; }
  mod_log_phase() { echo "--- [$1] $2 ---" >> "$MODDIR/service.log" 2>/dev/null; }
  mod_log_end() { echo "=== END: $1 ===" >> "$MODDIR/service.log" 2>/dev/null; }
fi

log() {
  case "$1" in
    INFO:\ *)    log_info "${1#INFO: }" ;;
    WARN:\ *)    log_warn "${1#WARN: }" ;;
    ERROR:\ *)   log_error "${1#ERROR: }" ;;
    DIAG:\ *)    mod_log "SERVICE" "DIAG" "${1#DIAG: }" ;;
    WATCHER:\ *) mod_log "WATCHER" "INFO" "${1#WATCHER: }" ;;
    *)           log_info "$1" ;;
  esac
}

mod_log_banner "SERVICE RUNTIME"
mod_log_device_info

# ─── Detect environment ─────────────────────────────────────────────
# Detection priority: runtime env vars > running daemon > /data/adb/ files
IS_KSU=false
IS_APATCH=false
IS_MAGISK=false
if [ "$KSU" = "true" ] || [ -n "$KSU_VER_CODE" ] || [ -n "$KSU_VER" ]; then
  IS_KSU=true
  ROOT_MGR="KernelSU"
elif [ "$APATCH" = "true" ] || [ -n "$APATCH_VER_CODE" ] || [ -n "$APATCH_VER" ]; then
  IS_APATCH=true
  ROOT_MGR="APatch"
elif [ -n "$MAGISK_VER_CODE" ] || [ -n "$MAGISK_VER" ]; then
  IS_MAGISK=true
  ROOT_MGR="Magisk"
elif pidof ksud >/dev/null 2>&1; then
  IS_KSU=true
  ROOT_MGR="KernelSU"
elif pidof apd >/dev/null 2>&1; then
  IS_APATCH=true
  ROOT_MGR="APatch"
elif pidof magiskd >/dev/null 2>&1; then
  IS_MAGISK=true
  ROOT_MGR="Magisk"
elif [ -d "/data/adb/ksu" ] || [ -f "/data/adb/ksud" ]; then
  IS_KSU=true
  ROOT_MGR="KernelSU"
elif [ -d "/data/adb/ap" ] || [ -f "/data/adb/apd" ]; then
  IS_APATCH=true
  ROOT_MGR="APatch"
elif [ -d "/data/adb/magisk" ] || command -v magisk >/dev/null 2>&1; then
  IS_MAGISK=true
  ROOT_MGR="Magisk"
else
  ROOT_MGR="Unknown"
fi
log "INFO: Root manager detected: $ROOT_MGR"

# ─── Device Detection via device_detect.sh ──────────────────────────
# Unified detection: loads DETECT_MANUFACTURER, DETECT_ROM_TYPE, DETECT_ROM_NAME etc.
DETECT_ROM_TYPE="Stock OEM"
DETECT_MANUFACTURER="Generic (AOSP)"
DETECT_ROM_NAME="Android Stock / AOSP"
if [ -f "$MODDIR/device_detect.sh" ]; then
  eval "$(sh "$MODDIR/device_detect.sh" prop 2>/dev/null)"
  [ -n "$DETECT_ROOT_MGR" ] && [ "$DETECT_ROOT_MGR" != "Unknown Root" ] && ROOT_MGR="$DETECT_ROOT_MGR"
fi
log "INFO: Root manager updated: $ROOT_MGR"

# OPPO/OnePlus/Realme: OxygenOS/ColorOS camera app (OplusCamera) breaks when camera
# sound properties are overridden via resetprop. Only flag IS_OPPO on actual Stock OEM.
IS_OPPO=false
if [ "$DETECT_ROM_TYPE" != "Custom AOSP" ]; then
  case "$DETECT_MANUFACTURER" in
    OPPO|OnePlus|Realme) IS_OPPO=true ;;
  esac
fi
log "INFO: OPPO/OnePlus/Realme detected: $IS_OPPO"

# ─── Custom AOSP ROM Detection (via device_detect.sh) ────────────
# All ROM detection is now centralized in device_detect.sh
# Variables DETECT_ROM_TYPE, DETECT_MANUFACTURER, DETECT_ROM_NAME
# were already loaded above.
AOSP_ROM_NAME="None (OEM Stock)"
if [ "$DETECT_ROM_TYPE" = "Custom AOSP" ]; then
  AOSP_ROM_NAME="$DETECT_ROM_NAME"
fi
log "INFO: Custom AOSP ROM detected: $AOSP_ROM_NAME"

# ─── Universal Audio Base Path Detection ─────────────────────────────
# Scan ALL possible audio locations to find where this device stores sounds.
# This handles Samsung, Xiaomi, OPPO, and custom ROMs that use non-standard paths.
detect_audio_base() {
  AUDIO_BASE=""
  AUDIO_BASES_ALL=""
  for candidate in \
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
    if [ -d "$candidate/ui" ]; then
      if [ -z "$AUDIO_BASE" ]; then
        AUDIO_BASE="$candidate"
      fi
      AUDIO_BASES_ALL="$AUDIO_BASES_ALL $candidate"
      log "INFO: Audio path found: $candidate"
    fi
  done

  if [ -z "$AUDIO_BASE" ]; then
    log "WARN: No audio base path found on device!"
  else
    log "INFO: Primary audio base: $AUDIO_BASE"
  fi
}

detect_audio_base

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

# ─── GMS Font Services Definitions ──────────────────────────────────
GMS_FONT_PROVIDER="com.google.android.gms/com.google.android.gms.fonts.provider.FontsProvider"
GMS_FONT_UPDATER="com.google.android.gms/com.google.android.gms.fonts.update.UpdateSchedulerService"

# ─── Load Module Configuration ──────────────────────────────────────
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
log "INFO: Configuration loaded (charging=${CONFIG_SOUNDS_CHARGING}, lock=${CONFIG_SOUNDS_LOCK_UNLOCK}, kb=${CONFIG_SOUNDS_KEYBOARD}, cam=${CONFIG_SOUNDS_CAMERA}, emojis=${CONFIG_VISUAL_EMOJIS})"

# ─── Clean Dynamic System Font Caches ─────────────────────────────────
# Remove ALL downloaded Google font updates and LOCK the directory so GMS
# cannot re-download stock emoji fonts. Our module overlay in /system/fonts/
# already contains NotoColorEmoji.ttf and NotoColorEmojiFlags.ttf with iOS
# flag bitmaps — clearing /data/fonts/files/ ensures the overlay wins.
if [ "${CONFIG_VISUAL_EMOJIS:-1}" = "1" ]; then
  log "INFO: Cleaning dynamic font caches..."
  if [ -d /data/fonts/files ]; then
    chattr -i /data/fonts/files 2>/dev/null
    rm -rf /data/fonts/files/* 2>/dev/null
    chattr +i /data/fonts/files 2>/dev/null
    log "INFO: /data/fonts/files/ cleaned and locked (chattr +i)"
  fi
  rm -f /data/system/font_config.xml 2>/dev/null
  if [ -d /data/fonts ]; then
    chmod 771 /data/fonts 2>/dev/null
    chown system:system /data/fonts 2>/dev/null
    chcon u:object_r:font_data_file:s0 /data/fonts 2>/dev/null
  fi

  # ─── Clean GMS font caches ───────────────────────────────────────────
  for gms_dir in /data/data/com.google.android.gms/files/fonts /data/user/*/com.google.android.gms/files/fonts; do
    if [ -d "$gms_dir" ]; then
      rm -rf "$gms_dir"/* 2>/dev/null
    fi
  done
else
  if [ -d /data/fonts/files ]; then
    chattr -i /data/fonts/files 2>/dev/null
    log "INFO: Emojis disabled — /data/fonts/files/ unlocked"
  fi
fi

# ─── Force Sound Properties via resetprop ────────────────────────────
set_sound_props_for_base() {
  local base="$1"
  log "INFO: Setting sound properties (checking active user configuration)..."

  # Ringtones, Notifications, Alarms
  if [ "$CONFIG_SOUNDS_RINGTONES" = "1" ]; then
    resetprop ro.config.ringtone IOSDefaultRingtone.ogg
  elif [ "$(getprop ro.config.ringtone 2>/dev/null)" = "IOSDefaultRingtone.ogg" ]; then
    resetprop -d ro.config.ringtone 2>/dev/null
  fi

  if [ "$CONFIG_SOUNDS_NOTIFICATIONS" = "1" ]; then
    resetprop ro.config.notification_sound IOSDefaultMessageNotification.ogg
  elif [ "$(getprop ro.config.notification_sound 2>/dev/null)" = "IOSDefaultMessageNotification.ogg" ]; then
    resetprop -d ro.config.notification_sound 2>/dev/null
  fi

  if [ "$CONFIG_SOUNDS_ALARMS" = "1" ]; then
    resetprop ro.config.alarm_alert IOSDefaultAlarm.ogg
  elif [ "$(getprop ro.config.alarm_alert 2>/dev/null)" = "IOSDefaultAlarm.ogg" ]; then
    resetprop -d ro.config.alarm_alert 2>/dev/null
  fi

  # Lock & Unlock
  if [ "$CONFIG_SOUNDS_LOCK_UNLOCK" = "1" ]; then
    local lock_p=$(resolve_audio_file "ui/Lock.ogg" "ui/lock.ogg" "ui/MiLock.ogg")
    local unlock_p=$(resolve_audio_file "ui/Unlock.ogg" "ui/unlock.ogg" "ui/MiUnlock.ogg")
    local trust_p=$(resolve_audio_file "ui/Trusted.ogg" "ui/trusted.ogg")
    [ -n "$lock_p" ] && resetprop ro.config.lock_sound "$lock_p" 2>/dev/null
    [ -n "$unlock_p" ] && resetprop ro.config.unlock_sound "$unlock_p" 2>/dev/null
    [ -n "$trust_p" ] && resetprop ro.config.trusted_sound "$trust_p" 2>/dev/null
  else
    local rom_lock_p=$(resolve_audio_file "ui/Lock.ogg" "ui/lock.ogg" "ui/MiLock.ogg")
    local rom_unlock_p=$(resolve_audio_file "ui/Unlock.ogg" "ui/unlock.ogg" "ui/MiUnlock.ogg")
    if [ -n "$rom_lock_p" ]; then
      resetprop ro.config.lock_sound "$rom_lock_p" 2>/dev/null
    else
      resetprop -d ro.config.lock_sound 2>/dev/null
    fi
    if [ -n "$rom_unlock_p" ]; then
      resetprop ro.config.unlock_sound "$rom_unlock_p" 2>/dev/null
    else
      resetprop -d ro.config.unlock_sound 2>/dev/null
    fi
    resetprop -d ro.config.trusted_sound 2>/dev/null
  fi

  # Keyboard
  if [ "$CONFIG_SOUNDS_KEYBOARD" = "1" ]; then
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

  # Camera & Recorder — skip on OPPO/OnePlus/Realme (breaks OplusCamera)
  if [ "$IS_OPPO" != true ]; then
    if [ "$CONFIG_SOUNDS_CAMERA" = "1" ]; then
      local cam_f=$(resolve_audio_file "ui/camera_click.ogg" "ui/Shutter.ogg" "ui/shutter.ogg")
      local foc_f=$(resolve_audio_file "ui/camera_focus.ogg" "ui/cam_st_flanger.ogg" "ui/focus.ogg")
      local rec_s=$(resolve_audio_file "ui/VideoRecord.ogg" "ui/videorecord.ogg")
      local rec_e=$(resolve_audio_file "ui/VideoStop.ogg" "ui/videostop.ogg")
      [ -n "$cam_f" ] && resetprop ro.config.camera_sound "$cam_f" 2>/dev/null && resetprop ro.config.shutter_sound "$cam_f" 2>/dev/null
      [ -n "$foc_f" ] && resetprop ro.config.camera_focus_sound "$foc_f" 2>/dev/null
      [ -n "$rec_s" ] && resetprop ro.config.camera_record_start "$rec_s" 2>/dev/null
      [ -n "$rec_e" ] && resetprop ro.config.camera_record_stop "$rec_e" 2>/dev/null
      settings put system camera_sounds_enabled 1 2>/dev/null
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

  # Battery & Charging
  if [ "$CONFIG_SOUNDS_CHARGING" = "1" ]; then
    local charge_p=$(resolve_audio_file "ui/ChargingStarted.ogg" "ui/charging_started.ogg" "ui/sec_charger_connection.ogg")
    local low_p=$(resolve_audio_file "ui/LowBattery.ogg" "ui/low_battery.ogg" "ui/sec_low_battery.ogg")
    if [ -n "$charge_p" ]; then
      resetprop ro.config.charging_started_sound "$charge_p" 2>/dev/null
      resetprop ro.config.wireless_charging_started_sound "$charge_p" 2>/dev/null
    fi
    [ -n "$low_p" ] && resetprop ro.config.low_battery_sound "$low_p" 2>/dev/null
  else
    local rom_charge_p=$(resolve_audio_file "ui/ChargingStarted.ogg" "ui/charging_started.ogg" "ui/sec_charger_connection.ogg")
    local rom_low_p=$(resolve_audio_file "ui/LowBattery.ogg" "ui/low_battery.ogg" "ui/sec_low_battery.ogg")
    if [ -n "$rom_charge_p" ]; then
      resetprop ro.config.charging_started_sound "$rom_charge_p" 2>/dev/null
      resetprop ro.config.wireless_charging_started_sound "$rom_charge_p" 2>/dev/null
    else
      resetprop -d ro.config.charging_started_sound 2>/dev/null
      resetprop -d ro.config.wireless_charging_started_sound 2>/dev/null
    fi
    if [ -n "$rom_low_p" ]; then
      resetprop ro.config.low_battery_sound "$rom_low_p" 2>/dev/null
    else
      resetprop -d ro.config.low_battery_sound 2>/dev/null
    fi
  fi
}

if [ -n "$AUDIO_BASE" ]; then
  set_sound_props_for_base "$AUDIO_BASE"
fi
log "INFO: Sound properties set."

# ─── Wait for boot before SettingsProvider and app-level tasks ──────
# Safety timeout: max 120s for boot_completed, max 60s for storage
boot_wait=0
while [ "$(getprop sys.boot_completed 2>/dev/null)" != "1" ] && [ "$boot_wait" -lt 120 ]; do
  sleep 2
  boot_wait=$((boot_wait + 2))
done

sd_wait=0
while [ ! -d /sdcard ] && [ ! -d /storage/emulated/0 ] && [ "$sd_wait" -lt 60 ]; do
  sleep 2
  sd_wait=$((sd_wait + 2))
done
log "INFO: Boot completed, executing post-boot configuration."

# ─── Synchronize Audio & Emoji Overlay Files ────────────────────────
# This is the CORRECT place to call apply_config.sh because service.sh
# runs AFTER OverlayFS Enhanced has mounted the module overlay. File
# modifications here properly go through the overlay's upperdir layer.
if [ -f "$MODDIR/apply_config.sh" ]; then
  log "INFO: Executing apply_config.sh to enforce user sound/emoji selections..."
  SKIP_SYSTEMUI_RESTART=1 sh "$MODDIR/apply_config.sh" >> "$MODDIR/config_manager.log" 2>&1
  log "INFO: apply_config.sh finished with exit code: $?"
fi

# On Magisk (which does not execute boot-completed.sh natively), trigger it in background
if [ "$IS_MAGISK" = true ] && [ -f "$MODDIR/boot-completed.sh" ]; then
  sh "$MODDIR/boot-completed.sh" >/dev/null 2>&1 &
fi

# ─── Re-apply Sound Properties & SettingsProvider injection ─────────
set_sound_props_for_base "$AUDIO_BASE"

# SettingsProvider configuration
if [ "$CONFIG_SOUNDS_LOCK_UNLOCK" = "1" ]; then
  lock_p=$(resolve_audio_file "ui/Lock.ogg" "ui/lock.ogg" "ui/MiLock.ogg")
  unlock_p=$(resolve_audio_file "ui/Unlock.ogg" "ui/unlock.ogg" "ui/MiUnlock.ogg")
  trust_p=$(resolve_audio_file "ui/Trusted.ogg" "ui/trusted.ogg")
  settings put system lockscreen_sounds_enabled 1 2>/dev/null
  [ -n "$lock_p" ] && settings put global lock_sound "$lock_p" 2>/dev/null && settings put system lock_sound "$lock_p" 2>/dev/null
  [ -n "$unlock_p" ] && settings put global unlock_sound "$unlock_p" 2>/dev/null && settings put system unlock_sound "$unlock_p" 2>/dev/null
  [ -n "$trust_p" ] && settings put global trusted_sound "$trust_p" 2>/dev/null
else
  rom_lock_p=$(resolve_audio_file "ui/Lock.ogg" "ui/lock.ogg" "ui/MiLock.ogg")
  rom_unlock_p=$(resolve_audio_file "ui/Unlock.ogg" "ui/unlock.ogg" "ui/MiUnlock.ogg")
  if [ -n "$rom_lock_p" ]; then
    settings put global lock_sound "$rom_lock_p" 2>/dev/null
    settings put system lock_sound "$rom_lock_p" 2>/dev/null
  else
    settings delete global lock_sound 2>/dev/null
    settings delete system lock_sound 2>/dev/null
  fi
  if [ -n "$rom_unlock_p" ]; then
    settings put global unlock_sound "$rom_unlock_p" 2>/dev/null
    settings put system unlock_sound "$rom_unlock_p" 2>/dev/null
  else
    settings delete global unlock_sound 2>/dev/null
    settings delete system unlock_sound 2>/dev/null
  fi
  settings delete global trusted_sound 2>/dev/null
fi

if [ "$CONFIG_SOUNDS_CHARGING" = "1" ]; then
  settings put global charging_sounds_enabled 1 2>/dev/null
  charge_p=$(resolve_audio_file "ui/ChargingStarted.ogg" "ui/charging_started.ogg" "ui/sec_charger_connection.ogg")
  low_p=$(resolve_audio_file "ui/LowBattery.ogg" "ui/low_battery.ogg" "ui/sec_low_battery.ogg")
  if [ -n "$charge_p" ]; then
    settings put global charging_started_sound "$charge_p" 2>/dev/null
    settings put global wireless_charging_started_sound "$charge_p" 2>/dev/null
  fi
  [ -n "$low_p" ] && settings put global low_battery_sound "$low_p" 2>/dev/null
else
  rom_charge_p=$(resolve_audio_file "ui/ChargingStarted.ogg" "ui/charging_started.ogg" "ui/sec_charger_connection.ogg")
  rom_low_p=$(resolve_audio_file "ui/LowBattery.ogg" "ui/low_battery.ogg" "ui/sec_low_battery.ogg")
  if [ -n "$rom_charge_p" ]; then
    settings put global charging_started_sound "$rom_charge_p" 2>/dev/null
    settings put global wireless_charging_started_sound "$rom_charge_p" 2>/dev/null
  else
    settings delete global charging_started_sound 2>/dev/null
    settings delete global wireless_charging_started_sound 2>/dev/null
  fi
  if [ -n "$rom_low_p" ]; then
    settings put global low_battery_sound "$rom_low_p" 2>/dev/null
  else
    settings delete global low_battery_sound 2>/dev/null
  fi
fi

if [ "$CONFIG_SOUNDS_TOUCH" = "1" ]; then
  dock_file=$(resolve_audio_file "ui/Dock.ogg" "ui/dock.ogg")
  undock_file=$(resolve_audio_file "ui/Undock.ogg" "ui/undock.ogg")
  if [ -n "$dock_file" ]; then
    settings put global desk_dock_sound "$dock_file" 2>/dev/null
    settings put global car_dock_sound "$dock_file" 2>/dev/null
  fi
  if [ -n "$undock_file" ]; then
    settings put global desk_undock_sound "$undock_file" 2>/dev/null
    settings put global car_undock_sound "$undock_file" 2>/dev/null
  fi
else
  rom_dock_file=$(resolve_audio_file "ui/Dock.ogg" "ui/dock.ogg")
  rom_undock_file=$(resolve_audio_file "ui/Undock.ogg" "ui/undock.ogg")
  if [ -n "$rom_dock_file" ]; then
    settings put global desk_dock_sound "$rom_dock_file" 2>/dev/null
    settings put global car_dock_sound "$rom_dock_file" 2>/dev/null
  else
    settings delete global desk_dock_sound 2>/dev/null
    settings delete global car_dock_sound 2>/dev/null
  fi
  if [ -n "$rom_undock_file" ]; then
    settings put global desk_undock_sound "$rom_undock_file" 2>/dev/null
    settings put global car_undock_sound "$rom_undock_file" 2>/dev/null
  else
    settings delete global desk_undock_sound 2>/dev/null
    settings delete global car_undock_sound 2>/dev/null
  fi
fi

log "INFO: SettingsProvider updated with configured sound paths."


# ─── Diagnostic: Full device report for issue troubleshooting ─────────
log "INFO: ══════════════════════════════════════════════════════"
log "INFO: ══ DIAGNOSTIC REPORT — paste this in GitHub Issues ══"
log "INFO: ══════════════════════════════════════════════════════"

# ── Section 1: Partition layout ──
log "DIAG: ── 1. Partition Layout ──"
for part in /product /system_ext /vendor /odm /oem; do
  real_path=$(readlink -f "$part" 2>/dev/null)
  if [ -L "$part" ]; then
    log "DIAG: $part → SYMLINK → $real_path"
  elif [ -d "$part" ]; then
    log "DIAG: $part → REAL PARTITION"
  else
    log "DIAG: $part → NOT FOUND"
  fi
done

# ── Section 2: Mount points (overlay detection) ──
log "DIAG: ── 2. Overlay / Mount Status ──"
for mnt in /system /product /system_ext; do
  mount_info=$(mount 2>/dev/null | grep " $mnt " | head -1)
  if [ -n "$mount_info" ]; then
    log "DIAG: MOUNT $mnt → $mount_info"
  else
    log "DIAG: MOUNT $mnt → no dedicated mount entry"
  fi
done
# Check if overlay is active
overlay_count=$(mount 2>/dev/null | grep -c "overlay" || echo "0")
log "DIAG: Active overlay mounts: $overlay_count"
mount 2>/dev/null | grep "overlay" | while read -r line; do
  log "DIAG:   $line"
done

# ── Section 3: Metamodule detection ──
log "DIAG: ── 3. Metamodule Detection ──"
meta_found_diag=false
for meta_dir in /data/adb/modules/*/; do
  if [ -f "${meta_dir}module.prop" ]; then
    is_meta=false
    case "$(basename "$meta_dir")" in
      meta-*|*metamount*|*NanoMount*|*Mountify*|*overlayfs*) is_meta=true ;;
    esac
    if grep -q "metamodule=1" "${meta_dir}module.prop" 2>/dev/null; then
      is_meta=true
    fi
    if [ "$is_meta" = true ]; then
      meta_ver=$(grep "^version=" "${meta_dir}module.prop" 2>/dev/null | cut -d= -f2)
      meta_pname=$(grep "^name=" "${meta_dir}module.prop" 2>/dev/null | cut -d= -f2)
      meta_disabled=""
      [ -f "${meta_dir}disable" ] && meta_disabled=" [DISABLED]"
      log "DIAG: METAMODULE FOUND: $(basename "$meta_dir") (${meta_pname:-Metamodule} v${meta_ver})${meta_disabled}"
      meta_found_diag=true
    fi
  fi
done
[ "$meta_found_diag" = false ] && log "DIAG: Metamodule: None detected"

# KernelSU version
ksu_ver=$(getprop ro.kernelsu.version 2>/dev/null)
[ -z "$ksu_ver" ] && ksu_ver=$(cat /data/adb/ksu/version 2>/dev/null)
[ -n "$ksu_ver" ] && log "DIAG: KernelSU version: $ksu_ver"
# Magisk version
magisk_ver=$(magisk -V 2>/dev/null)
[ -n "$magisk_ver" ] && log "DIAG: Magisk version: $magisk_ver"

# ── Section 4: Font configuration files ──
log "DIAG: ── 4. Font Configuration Files ──"
for xml_file in \
  "/system/etc/fonts.xml" \
  "/system/etc/font_fallback.xml" \
  "/product/etc/fonts_customization.xml" \
  "/system_ext/etc/fonts_customization.xml" \
  "/vendor/etc/fonts_customization.xml"; do
  if [ -f "$xml_file" ]; then
    xml_size=$(wc -c < "$xml_file" 2>/dev/null | tr -d ' ')
    log "DIAG: EXISTS: $xml_file ($xml_size bytes)"
    # Extract emoji-related lines (case insensitive)
    grep -inE "emoji|MiuiColor|und-Zsye|Zsye|NotoColor" "$xml_file" 2>/dev/null | head -10 | while read -r match; do
      log "DIAG:   → $match"
    done
  else
    log "DIAG: NOT FOUND: $xml_file"
  fi
done

# ── Section 5: Emoji font files — size comparison ──
log "DIAG: ── 5. Emoji Font Files ──"
# Our iOS font is ~33MB. Stock Xiaomi MiuiColorEmoji is typically ~10-16MB.
# If the file size matches our font, the overlay is working.
IOS_FONT_SIZE=""
if [ -f "$MODDIR/system/fonts/NotoColorEmoji.ttf" ]; then
  IOS_FONT_SIZE=$(wc -c < "$MODDIR/system/fonts/NotoColorEmoji.ttf" 2>/dev/null | tr -d ' ')
  log "DIAG: MODULE iOS font size: $IOS_FONT_SIZE bytes"
fi

for emoji_file in \
  "/system/fonts/NotoColorEmoji.ttf" \
  "/system/fonts/NotoColorEmojiFlags.ttf" \
  "/system/fonts/NotoColorEmojiLegacy.ttf" \
  "/system/fonts/MiuiColorEmoji.ttf" \
  "/system/fonts/MiuiEmoji.ttf" \
  "/system/fonts/SamsungColorEmoji.ttf" \
  "/system/fonts/OPFontEmoji.ttf" \
  "/system/fonts/HwColorEmoji.ttf" \
  "/product/fonts/NotoColorEmoji.ttf" \
  "/product/fonts/MiuiColorEmoji.ttf" \
  "/product/fonts/MiuiEmoji.ttf" \
  "/product/fonts/SamsungColorEmoji.ttf" \
  "/system_ext/fonts/NotoColorEmoji.ttf" \
  "/system_ext/fonts/MiuiColorEmoji.ttf"; do
  if [ -f "$emoji_file" ]; then
    fsize=$(wc -c < "$emoji_file" 2>/dev/null | tr -d ' ')
    if [ -n "$IOS_FONT_SIZE" ] && [ "$fsize" = "$IOS_FONT_SIZE" ]; then
      log "DIAG: ✅ $emoji_file ($fsize bytes) — MATCHES iOS font"
    else
      log "DIAG: ❌ $emoji_file ($fsize bytes) — STOCK/DIFFERENT (expected $IOS_FONT_SIZE)"
    fi
  else
    log "DIAG: ── $emoji_file — not present"
  fi
done

# ── Section 6: Module directory structure ──
log "DIAG: ── 6. Module Directory Structure ──"
for mod_dir in \
  "$MODDIR/system/fonts" \
  "$MODDIR/product/fonts" \
  "$MODDIR/system_ext/fonts" \
  "$MODDIR/system/product/fonts"; do
  if [ -d "$mod_dir" ]; then
    mcount=$(ls "$mod_dir" 2>/dev/null | wc -l)
    log "DIAG: EXISTS: $mod_dir ($mcount files)"
  else
    log "DIAG: ABSENT: $mod_dir"
  fi
done

# ── Section 7: Audio paths verification ──
log "DIAG: ── 7. Audio Paths ──"
for audio_check in \
  "/system/product/media/audio/ui/Lock.ogg" \
  "/product/media/audio/ui/Lock.ogg" \
  "/system/media/audio/ui/Lock.ogg" \
  "/system_ext/media/audio/ui/Lock.ogg"; do
  if [ -f "$audio_check" ]; then
    asize=$(wc -c < "$audio_check" 2>/dev/null | tr -d ' ')
    log "DIAG: ✅ $audio_check ($asize bytes)"
  fi
done

# ── Section 8: Dynamic font delivery status ──
log "DIAG: ── 8. Dynamic Font Delivery ──"
if [ -d "/data/fonts/files" ]; then
  dfont_count=$(ls /data/fonts/files/ 2>/dev/null | wc -l)
  dfont_immutable=$(lsattr -d /data/fonts/files 2>/dev/null | grep -c "i" || echo "?")
  log "DIAG: /data/fonts/files/ — $dfont_count files, immutable=$dfont_immutable"
else
  log "DIAG: /data/fonts/files/ — directory not found"
fi
[ -f "/data/system/font_config.xml" ] && log "DIAG: ⚠️ font_config.xml EXISTS (should be deleted)" || log "DIAG: font_config.xml cleaned ✅"
[ -f "/data/fonts/config/config.xml" ] && log "DIAG: ⚠️ /data/fonts/config/config.xml EXISTS" || log "DIAG: /data/fonts/config/config.xml not present"

# ── Section 9: Xiaomi-specific checks ──
log "DIAG: ── 9. Xiaomi / HyperOS Specific ──"
miui_ver=$(getprop ro.miui.ui.version.name 2>/dev/null)
hyperos_ver=$(getprop ro.mi.os.version.name 2>/dev/null)
[ -n "$miui_ver" ] && log "DIAG: MIUI version: $miui_ver"
[ -n "$hyperos_ver" ] && log "DIAG: HyperOS version: $hyperos_ver"
for theme_path in /data/system/theme/fonts /data/system/theme_magic/fonts; do
  if [ -d "$theme_path" ]; then
    tcontent=$(ls "$theme_path" 2>/dev/null)
    if [ -n "$tcontent" ]; then
      log "DIAG: ⚠️ Theme fonts active: $theme_path"
      ls "$theme_path" 2>/dev/null | while read -r tf; do
        log "DIAG:   → $tf"
      done
    else
      log "DIAG: Theme cache clean: $theme_path (empty)"
    fi
  fi
done

# MiFontOverlay bypass detection (HyperOS/MIUI only)
if [ -n "$miui_ver" ] || [ -n "$hyperos_ver" ]; then
  mifont_active="NOT FOUND (⚠ emojis may not work on HyperOS without DisableMiFontOverlay)"
  if [ -d "/data/adb/modules/DisableMiFontOverlay" ] && [ ! -f "/data/adb/modules/DisableMiFontOverlay/disable" ]; then
    mifont_active="COMPANION FOUND (runtime Zygisk status not verified)"
  else
    for mfd in /data/adb/modules/*/; do
      if [ -f "${mfd}module.prop" ] && [ ! -f "${mfd}disable" ]; then
        if grep -qi "MiFontOverlay" "${mfd}module.prop" 2>/dev/null; then
          mf_name=$(grep "^name=" "${mfd}module.prop" 2>/dev/null | cut -d= -f2)
          mifont_active="COMPANION FOUND: $mf_name (runtime Zygisk status not verified)"
          break
        fi
      fi
    done
  fi
  log "DIAG: MiFontOverlay status: $mifont_active"
else
  log "DIAG: MiFontOverlay status: N/A (AOSP / Not HyperOS — not required)"
fi

# fonts_customization.xml status
for fcxml in /product/etc/fonts_customization.xml /system/product/etc/fonts_customization.xml; do
  if [ -f "$fcxml" ]; then
    fcxml_has_miui=$(grep -cE "MiuiColorEmoji|MiuiEmoji" "$fcxml" 2>/dev/null || echo "0")
    if [ "$fcxml_has_miui" -gt 0 ]; then
      log "DIAG: ⚠️ $fcxml still references MIUI emoji ($fcxml_has_miui refs) — overlay may not be active"
    else
      log "DIAG: ✅ $fcxml has NO MIUI emoji references — overlay working or AOSP"
    fi
  fi
done

# ── Section 9b: gbl_root_canoe / Fake Lock Detection ──
log "DIAG: ── 9b. gbl_root_canoe / Bootloader Status ──"
vb_state=$(getprop ro.boot.verifiedbootstate 2>/dev/null)
flash_lock=$(getprop ro.boot.flash.locked 2>/dev/null)
log "DIAG: Verified boot state: ${vb_state:-unknown}"
log "DIAG: Flash locked: ${flash_lock:-unknown}"

canoe_detected="NO"
if [ -e "/dev/block/by-name/efisp" ] || [ -e "/dev/block/bootdevice/by-name/efisp" ]; then
  canoe_detected="YES (efisp partition found)"
fi
for cd in /data/adb/modules/gbl_root_canoe /data/adb/modules/canoe; do
  [ -d "$cd" ] && canoe_detected="YES (module dir: $cd)"
done
if [ "$vb_state" = "green" ] && [ "$ROOT_MGR" != "Unknown" ]; then
  # green + root is normal on KernelSU NEXT — only note it, don't flag as canoe
  if [ "$canoe_detected" = "NO" ]; then
    canoe_detected="NO (green+root is normal for KernelSU NEXT)"
  fi
fi
log "DIAG: gbl_root_canoe: $canoe_detected"

# OverlayFS kernel support
if grep -q "overlay" /proc/filesystems 2>/dev/null; then
  log "DIAG: ✅ Kernel OverlayFS: supported"
else
  log "DIAG: ❌ Kernel OverlayFS: NOT supported (CONFIG_OVERLAY_FS missing)"
fi

# /data/fonts/config/ status
if [ -d "/data/fonts/config" ]; then
  dfc_count=$(ls -1A /data/fonts/config/ 2>/dev/null | wc -l)
  log "DIAG: /data/fonts/config/ — $dfc_count files"
else
  log "DIAG: /data/fonts/config/ — not present"
fi

# ── Section 10: Gboard emoji cache status ──
log "DIAG: ── 10. Gboard Status ──"
for gboard_dir in /data/data/com.google.android.inputmethod.latin /data/user/0/com.google.android.inputmethod.latin; do
  if [ -d "$gboard_dir" ]; then
    bundled_db=$(ls "$gboard_dir/databases/bundled_emoji_provider"* 2>/dev/null | wc -l)
    emoji_files=$(ls "$gboard_dir/files/emoji"* 2>/dev/null | wc -l)
    speech_models=$(ls "$gboard_dir/files/superpacks/speech"* 2>/dev/null | wc -l)
    compat_fonts=$(ls "$gboard_dir/files/fonts/"* 2>/dev/null | wc -l)
    log "DIAG: Gboard ($gboard_dir): emoji_db=$bundled_db, emoji_files=$emoji_files, compat_fonts=$compat_fonts, speech_models=$speech_models"
  fi
done

log "INFO: ══════════════════════════════════════════════════════"
log "INFO: ══ END DIAGNOSTIC REPORT                           ══"
log "INFO: ══════════════════════════════════════════════════════"

# ═════════════════════════════════════════════════════════════════════
# EMOJI FIX — UNIVERSAL SCAN APPROACH
# Instead of a hardcoded list of Meta packages, we scan ALL installed
# apps for the presence of app_ras_blobs/ (Meta's emoji storage).
# This covers: Facebook, Instagram, Messenger, all Lite variants,
# AND all modded APKs (InstaPro, AeroInsta, GBInsta, InstaUltra, etc.)
# ═════════════════════════════════════════════════════════════════════

EMOJI_SOURCE="$MODDIR/system/fonts/NotoColorEmoji.ttf"

# ─── Universal: Replace FacebookEmoji.ttf with Dummy Font ──────
replace_meta_emoji_universal() {
  log "INFO: Starting universal Meta emoji scan (Dummy Font)..."
  local count=0

  for userpath in /data/data /data/user/*; do
    [ ! -d "$userpath" ] && continue

    # Find ALL app directories that contain app_ras_blobs
    for ras_dir in "$userpath"/*/app_ras_blobs; do
      [ ! -d "$ras_dir" ] && continue

      local pkg_dir="${ras_dir%/app_ras_blobs}"
      local pkg_name="${pkg_dir##*/}"
      local target="$ras_dir/FacebookEmoji.ttf"

      # SKIP Instagram entirely — its story reply emoji picker uses a
      # proprietary font renderer that crashes if FacebookEmoji.ttf is
      # replaced with ANY non-Facebook font.
      case "$pkg_name" in
        com.instagram.*|com.instapro.*|com.aeroinsta.*|com.gbinsta.*) continue ;;
      esac

      # Remove directory lock Se houver do script antigo
      if [ -d "$target" ]; then
        chmod 777 "$target" 2>/dev/null
        rm -rf "$target" 2>/dev/null
      fi
      
      # Remove arquivo imutável antigo se houver (para não quebrar atualizações da Play Store)
      if [ -e "$target" ] || [ -L "$target" ]; then
        chattr -i "$target" 2>/dev/null
        rm -f "$target" 2>/dev/null
      fi

      # Substitui com EMOJI iOS e protege com chattr +i (APENAS no arquivo, nunca no diretório)
      # Sem chattr +i, o Messenger consegue fazer unlink+rename porque é dono de app_ras_blobs/.
      if [ ! -e "$target" ]; then
        if [ -f "/system/fonts/NotoColorEmoji.ttf" ]; then
          cp -f "/system/fonts/NotoColorEmoji.ttf" "$target" 2>/dev/null
        elif [ -f "$MODDIR/system/fonts/NotoColorEmoji.ttf" ]; then
          cp -f "$MODDIR/system/fonts/NotoColorEmoji.ttf" "$target" 2>/dev/null
        fi
        chown 0:0 "$target" 2>/dev/null
        chmod 444 "$target" 2>/dev/null
        restorecon "$target" 2>/dev/null
        chattr +i "$target" 2>/dev/null

        log "INFO: [UNIVERSAL] iOS Emoji applied & locked to: $pkg_name"
        count=$((count + 1))
      fi
    done
  done

  # Also proactively create app_ras_blobs for known Meta apps that
  # haven't downloaded the font yet (first boot after install)
  for pkg in com.facebook.katana com.facebook.orca com.facebook.lite com.facebook.mlite; do
    for userpath in /data/data /data/user/*; do
      if [ -d "$userpath/$pkg" ] && [ ! -e "$userpath/$pkg/app_ras_blobs/FacebookEmoji.ttf" ]; then
        mkdir -p "$userpath/$pkg/app_ras_blobs" 2>/dev/null
        target="$userpath/$pkg/app_ras_blobs/FacebookEmoji.ttf"
        
        if [ -f "/system/fonts/NotoColorEmoji.ttf" ]; then
          cp -f "/system/fonts/NotoColorEmoji.ttf" "$target" 2>/dev/null
        elif [ -f "$MODDIR/system/fonts/NotoColorEmoji.ttf" ]; then
          cp -f "$MODDIR/system/fonts/NotoColorEmoji.ttf" "$target" 2>/dev/null
        fi
        local owner=$(stat -c '%u:%g' "$userpath/$pkg" 2>/dev/null)
        [ -n "$owner" ] && chown -R "$owner" "$userpath/$pkg/app_ras_blobs" 2>/dev/null
        chown 0:0 "$target" 2>/dev/null
        chmod 444 "$target" 2>/dev/null
        restorecon "$target" 2>/dev/null
        chattr +i "$target" 2>/dev/null

        log "INFO: [PROACTIVE] iOS Emoji applied & locked to: $pkg"
        count=$((count + 1))
      fi
    done
  done

  log "INFO: Universal scan complete. Processed $count app(s)."
}

if [ "$CONFIG_VISUAL_EMOJIS" = "1" ]; then
  replace_meta_emoji_universal

  # ─── Universal: Clean and block Messenger font caches ─────────────────
  log "INFO: Cleaning Messenger-style font caches (universal)..."
  for userpath in /data/data /data/user/*; do
    [ ! -d "$userpath" ] && continue
    for fonts_dir in "$userpath"/*/files/fonts; do
      [ ! -d "$fonts_dir" ] && continue
      pkg_dir="${fonts_dir%/files/fonts}"
      pkg_name="${pkg_dir##*/}"
      # Only target Facebook/Messenger apps (NOT Instagram — its story reply
      # emoji picker needs files/fonts/ resources or the keyboard crashes).
      case "$pkg_name" in
        com.facebook.*)
          rm -rf "$fonts_dir"/* 2>/dev/null
          log "INFO: Cleaned font cache: $pkg_name"
          ;;
      esac
    done
  done

  # ─── Universal: Force-stop all detected Meta apps ────────────────────
  log "INFO: Force-stopping Meta-based apps..."
  for userpath in /data/data /data/user/0; do
    [ ! -d "$userpath" ] && continue
    for ras_dir in "$userpath"/*/app_ras_blobs; do
      [ ! -d "$ras_dir" ] && continue
      pkg_dir="${ras_dir%/app_ras_blobs}"
      pkg_name="${pkg_dir##*/}"
      case "$pkg_name" in
        com.instagram.*|com.instapro.*|com.aeroinsta.*|com.gbinsta.*) continue ;;
      esac
      am force-stop "$pkg_name" 2>/dev/null
      log "INFO: Force-stopped: $pkg_name"
    done
  done
  sleep 2
else
  log "INFO: Emojis disabled in config — skipping Meta emoji replacement"
fi

# ─── Configure GMS Font Services ──────────────────────────────────
# Disable FontsProvider and UpdateSchedulerService so Google Play Services
# does NOT override system emoji fonts or serve stock Android fonts/metadata to Gboard.
configure_gms_fonts() {
  log "INFO: Disabling GMS font services (FontsProvider + UpdateSchedulerService)..."
  pm disable "$GMS_FONT_PROVIDER" >/dev/null 2>&1
  pm disable "$GMS_FONT_UPDATER" >/dev/null 2>&1
  for userpath in /data/user/*; do
    USERID=${userpath##*/}
    pm disable --user "$USERID" "$GMS_FONT_PROVIDER" >/dev/null 2>&1
    pm disable --user "$USERID" "$GMS_FONT_UPDATER" >/dev/null 2>&1
  done
  log "INFO: GMS FontsProvider and UpdateSchedulerService disabled."
}

if [ "$CONFIG_VISUAL_EMOJIS" = "1" ]; then
  configure_gms_fonts
else
  log "INFO: Emojis disabled in config — re-enabling GMS font services"
  pm enable "$GMS_FONT_PROVIDER" >/dev/null 2>&1
  pm enable "$GMS_FONT_UPDATER" >/dev/null 2>&1
  for userpath in /data/user/*; do
    USERID=${userpath##*/}
    pm enable --user "$USERID" "$GMS_FONT_PROVIDER" >/dev/null 2>&1
    pm enable --user "$USERID" "$GMS_FONT_UPDATER" >/dev/null 2>&1
  done
fi

# ─── Clear Gboard Caches on Boot ────────────────────────────────────
# Clears Gboard's emoji layout cache, emoji superpacks, expression cache, and
# emoji database so it re-indexes the freshly mounted iOS emoji font from /system/fonts/.
# NOTE: Preserves speech models (superpacks/speech, ondevice_recognizer)
# and delight5 language models so Faster Voice Typing works continuously.
clear_gboard_cache() {
  log "INFO: Cleaning Gboard emoji caches..."
  for gboard_dir in /data/data/com.google.android.inputmethod.latin /data/user/*/com.google.android.inputmethod.latin /data/user_de/*/com.google.android.inputmethod.latin; do
    if [ -d "$gboard_dir" ]; then
      rm -rf "$gboard_dir/cache"/* 2>/dev/null
      rm -rf "$gboard_dir/code_cache"/* 2>/dev/null
      rm -rf "$gboard_dir/files/GCache"/* 2>/dev/null
      rm -rf "$gboard_dir/files/emoji"* 2>/dev/null
      rm -rf "$gboard_dir/files/superpacks/emoji"* 2>/dev/null
      rm -rf "$gboard_dir/app_textures"* 2>/dev/null
      rm -rf "$gboard_dir/files/expression"* 2>/dev/null
      rm -rf "$gboard_dir/databases/bundled_emoji_provider"* 2>/dev/null
      # EmojiCompat / emoji2 downloaded font cache (Issue #12 fix)
      # Gboard downloads a stock NotoColorEmoji via GMS EmojiCompat into files/fonts/.
      # If this cache persists, Gboard's emoji keyboard panel renders Google stock emojis
      # instead of our iOS font from /system/fonts/.
      rm -rf "$gboard_dir/files/fonts"/* 2>/dev/null
      rm -rf "$gboard_dir/no_backup"/*emoji* 2>/dev/null
      rm -rf "$gboard_dir/no_backup"/*Emoji* 2>/dev/null
      rm -rf "$gboard_dir/files/emoji_metadata"* 2>/dev/null
      log "INFO: Cleaned Gboard cache in $gboard_dir (including EmojiCompat fonts)"
    fi
  done
  am force-stop com.google.android.inputmethod.latin 2>/dev/null
  log "INFO: Gboard force-stopped to reload font and emoji layout."
}

[ "$CONFIG_VISUAL_EMOJIS" = "1" ] && clear_gboard_cache

# ─── Clear Google Messages & Xiaomi Theme Emoji Caches on Boot ────────
clean_system_emoji_caches() {
  log "INFO: Cleaning Google Messages caches..."
  for msg_dir in /data/data/com.google.android.apps.messaging /data/user/*/com.google.android.apps.messaging; do
    if [ -d "$msg_dir" ]; then
      rm -rf "$msg_dir/cache"/* 2>/dev/null
      rm -rf "$msg_dir/code_cache"/* 2>/dev/null
    fi
  done
  am force-stop com.google.android.apps.messaging 2>/dev/null

  log "INFO: Checking Xiaomi Theme font cache..."
  for theme_font in /data/system/theme/fonts /data/system/theme_magic/fonts; do
    if [ -d "$theme_font" ]; then
      rm -rf "$theme_font"/*emoji* 2>/dev/null
      rm -rf "$theme_font"/NotoColorEmoji* 2>/dev/null
      rm -rf "$theme_font"/MiuiColorEmoji* 2>/dev/null
      rm -rf "$theme_font"/MiuiEmoji* 2>/dev/null
    fi
  done
}

[ "$CONFIG_VISUAL_EMOJIS" = "1" ] && clean_system_emoji_caches

# ─── Extended HyperOS/MIUI Font Cache Cleanup (Boot-time) ────────────
# Runs on Xiaomi devices only. Extends the standard cleanup above with
# Theme Manager app cache, /data/fonts/config/, and APEX caches.
clean_hyperos_extended_caches() {
  local hyperos_ver=$(getprop ro.mi.os.version.name 2>/dev/null)
  local miui_ver=$(getprop ro.miui.ui.version.name 2>/dev/null)

  if [ -z "$hyperos_ver" ] && [ -z "$miui_ver" ]; then
    return
  fi

  log "INFO: HyperOS/MIUI extended font cache cleanup..."

  # 1. FontManagerService runtime config
  if [ -d "/data/fonts/config" ]; then
    rm -rf /data/fonts/config/* 2>/dev/null
    log "INFO: Cleaned /data/fonts/config/"
  fi

  # 2. Theme Manager app cache
  for tmgr_dir in /data/data/com.android.thememanager/cache \
                  /data/data/com.android.thememanager/code_cache \
                  /data/user/*/com.android.thememanager/cache \
                  /data/user/*/com.android.thememanager/code_cache; do
    if [ -d "$tmgr_dir" ]; then
      rm -rf "$tmgr_dir"/* 2>/dev/null
    fi
  done

  # 3. Theme default directory emoji caches
  for tdefault in /data/system/theme/default; do
    if [ -d "$tdefault" ]; then
      rm -rf "$tdefault"/*emoji* 2>/dev/null
      rm -rf "$tdefault"/*Emoji* 2>/dev/null
    fi
  done

  # 4. APEX font module caches (Android 14+)
  for apex_dir in /data/misc/apexdata/com.android.i18n; do
    if [ -d "$apex_dir" ]; then
      local apex_emoji=$(find "$apex_dir" -iname "*emoji*" 2>/dev/null | wc -l)
      if [ "$apex_emoji" -gt 0 ]; then
        find "$apex_dir" -iname "*emoji*" -delete 2>/dev/null
        log "INFO: Cleaned $apex_emoji APEX emoji font(s) from $apex_dir"
      fi
    fi
  done

  log "INFO: HyperOS extended cleanup complete."
}

[ "$CONFIG_VISUAL_EMOJIS" = "1" ] && clean_hyperos_extended_caches

# ─── Global Emoji Font Replacement (ALL environments) ────────────────
# Runs on ALL root managers: Magisk, KernelSU, KernelSU Next, and APatch.
# Excludes: Meta apps (handled above),
# Keyboards (SwiftKey/Gboard — replacing causes emoji panel crashes).
replace_global_emoji() {
  log "INFO: Starting global emoji font replacement in /data/data..."
  local emoji_source="/system/fonts/NotoColorEmoji.ttf"
  local emoji_source_prod="/product/fonts/NotoColorEmoji.ttf"
  local emoji_source_mod="$MODDIR/system/fonts/NotoColorEmoji.ttf"
  local source=""

  if [ -f "$emoji_source" ]; then
    source="$emoji_source"
  elif [ -f "$emoji_source_prod" ]; then
    source="$emoji_source_prod"
  elif [ -f "$emoji_source_mod" ]; then
    source="$emoji_source_mod"
  fi

  if [ -z "$source" ]; then
    log "WARN: No emoji source found, skipping global replacement."
    return
  fi

  local replaced=0
  EMOJI_FONTS=$(find /data/data /data/user/* -iname "*emoji*.ttf" 2>/dev/null \
    | grep -v -E "com\.facebook\.|com\.instagram\.|com\.instapro\.|com\.aeroinsta\.|com\.gbinsta\.|com\.touchtype\.swiftkey|com\.google\.android\.inputmethod")
  for font in $EMOJI_FONTS; do
    local fowner=$(stat -c '%u:%g' "$(dirname "$font")" 2>/dev/null)
    cp -f "$source" "$font" 2>/dev/null
    [ -n "$fowner" ] && chown "$fowner" "$font" 2>/dev/null
    chmod 644 "$font" 2>/dev/null
    replaced=$((replaced + 1))
  done

  # Also scan and replace any emoji fonts in /data/system/theme/
  for theme_dir in /data/system/theme /data/system/theme_magic; do
    if [ -d "$theme_dir" ]; then
      for tfont in $(find "$theme_dir" -iname "*emoji*.ttf" 2>/dev/null); do
        cp -f "$source" "$tfont" 2>/dev/null
        chmod 644 "$tfont" 2>/dev/null
        replaced=$((replaced + 1))
      done
    fi
  done

  log "INFO: Global emoji replacement complete. Replaced $replaced font(s)."
}

[ "$CONFIG_VISUAL_EMOJIS" = "1" ] && replace_global_emoji

# ─── Universal: Media Scanner ─────────────────────────────────────
# Áudios montados nas partições de sistema (/system, /product, /vendor) são
# indexados diretamente pelo MediaProvider nativo do Android em INTERNAL_CONTENT_URI.
log "INFO: Audio mounted in system paths - indexed natively by Android MediaProvider."

# ─── EmojiCompat / emoji2 Cache Cleanup (ALL apps) ────────────────────
# Modern Android apps (Snapchat, Gboard, Messages, etc.) use the EmojiCompat /
# androidx.emoji2 library which downloads stock Google emoji fonts from GMS into
# each app's files/fonts/ directory. If these caches persist, apps render Google
# stock emojis from the cached font instead of our iOS font from /system/fonts/.
# This cleanup forces apps to re-query the system font on next launch.
# (Issue #12 — Snapchat + Gboard emoji panel not showing iOS emojis)
clean_emojicompat_caches() {
  log "INFO: Cleaning EmojiCompat/emoji2 font caches across all apps..."
  local cleaned=0

  # 1. Clean files/fonts/ in ALL app directories (EmojiCompat font cache)
  for fonts_dir in /data/data/*/files/fonts /data/user/*/*/files/fonts; do
    if [ -d "$fonts_dir" ]; then
      local app_dir="${fonts_dir%/files/fonts}"
      local pkg_name="${app_dir##*/}"
      # Skip GMS itself — its fonts dir serves the provider, not app rendering
      case "$pkg_name" in
        com.google.android.gms) continue ;;
      esac
      local fcount=$(ls -1A "$fonts_dir" 2>/dev/null | wc -l)
      if [ "$fcount" -gt 0 ]; then
        rm -rf "$fonts_dir"/* 2>/dev/null
        cleaned=$((cleaned + 1))
        log "INFO: Cleaned EmojiCompat font cache in $pkg_name ($fcount files)"
      fi
    fi
  done

  # 2. Clean no_backup emoji metadata in ALL app directories
  for nobackup_dir in /data/data/*/no_backup /data/user/*/*/no_backup; do
    if [ -d "$nobackup_dir" ]; then
      local emoji_nb=$(ls "$nobackup_dir" 2>/dev/null | grep -i emoji | wc -l)
      if [ "$emoji_nb" -gt 0 ]; then
        rm -rf "$nobackup_dir"/*emoji* 2>/dev/null
        rm -rf "$nobackup_dir"/*Emoji* 2>/dev/null
      fi
    fi
  done

  # 3. Force-stop known apps with EmojiCompat issues to reload system font
  for compat_pkg in com.snapchat.android com.google.android.apps.messaging; do
    if [ -d "/data/data/$compat_pkg" ]; then
      am force-stop "$compat_pkg" 2>/dev/null
      log "INFO: Force-stopped $compat_pkg to reload emoji font"
    fi
  done

  log "INFO: EmojiCompat cleanup complete. Cleaned $cleaned app(s)."
}

[ "$CONFIG_VISUAL_EMOJIS" = "1" ] && clean_emojicompat_caches

# ─── Universal Emoji Watcher Daemon ───────────────────────────────────
# Monitors apps with app_ras_blobs/ for emoji font changes without draining battery.
# Uses lightweight file size check (0% CPU, no 31MB flash disk reads) instead of md5sum.
WATCHER_PIDFILE="$MODDIR/watcher.pid"

start_emoji_watcher() {
  log "INFO: Starting Universal Emoji Watcher Daemon..."

  # Kill any existing watcher from a previous boot (with safety cmdline check)
  if [ -f "$WATCHER_PIDFILE" ]; then
    old_pid=$(cat "$WATCHER_PIDFILE" 2>/dev/null)
    if [ -n "$old_pid" ] && kill -0 "$old_pid" 2>/dev/null; then
      old_cmd=$(cat "/proc/$old_pid/cmdline" 2>/dev/null | tr '\0' ' ')
      case "$old_cmd" in
        *service.sh*|*watcher*|*Sound_And_Emoji*)
          kill "$old_pid" 2>/dev/null
          log "INFO: Killed old watcher daemon (PID $old_pid)"
          ;;
        *)
          log "INFO: Stale PID $old_pid not matched to watcher; removing pidfile."
          ;;
      esac
    fi
    rm -f "$WATCHER_PIDFILE"
  fi

  (
    IOS_EMOJI_PATH=""
    if [ -f "/system/fonts/NotoColorEmoji.ttf" ]; then
      IOS_EMOJI_PATH="/system/fonts/NotoColorEmoji.ttf"
    elif [ -f "/product/fonts/NotoColorEmoji.ttf" ]; then
      IOS_EMOJI_PATH="/product/fonts/NotoColorEmoji.ttf"
    elif [ -f "$MODDIR/system/fonts/NotoColorEmoji.ttf" ]; then
      IOS_EMOJI_PATH="$MODDIR/system/fonts/NotoColorEmoji.ttf"
    fi

    if [ -z "$IOS_EMOJI_PATH" ]; then
      log "WATCHER: No iOS emoji source found. Watcher exiting."
      exit 0
    fi

    IOS_SIZE=$(wc -c < "$IOS_EMOJI_PATH" 2>/dev/null | tr -d ' ')

    while true; do
      # ── 1. Monitor Meta apps (FacebookEmoji.ttf in app_ras_blobs) ──
      for userpath in /data/data /data/user/*; do
        [ ! -d "$userpath" ] && continue
        for ras_dir in "$userpath"/*/app_ras_blobs; do
          [ ! -d "$ras_dir" ] && continue
          local pkg_dir="${ras_dir%/app_ras_blobs}"
          local pkg_name="${pkg_dir##*/}"

          # Skip Instagram & modded Instagram variants
          case "$pkg_name" in
            com.instagram.*|com.instapro.*|com.aeroinsta.*|com.gbinsta.*) continue ;;
          esac

          target="$ras_dir/FacebookEmoji.ttf"
          
          # Remove directory locks from old script versions
          if [ -d "$target" ]; then
             chmod 777 "$target" 2>/dev/null
             rm -rf "$target" 2>/dev/null
          fi
          
          if [ -f "$target" ]; then
            CUR_SIZE=$(wc -c < "$target" 2>/dev/null | tr -d ' ')
            [ -z "$CUR_SIZE" ] && CUR_SIZE=$(stat -c '%s' "$target" 2>/dev/null | tr -d ' ')
            if [ -n "$IOS_SIZE" ] && [ "$CUR_SIZE" != "$IOS_SIZE" ]; then
              log "WATCHER: Font replacement detected in $pkg_name. Reapplying iOS Emoji..."
              chattr -i "$target" 2>/dev/null
              rm -f "$target" 2>/dev/null
              cp -f "$IOS_EMOJI_PATH" "$target" 2>/dev/null
              chown 0:0 "$target" 2>/dev/null
              chmod 444 "$target" 2>/dev/null
              restorecon "$target" 2>/dev/null
              chattr +i "$target" 2>/dev/null
            fi
          fi

          # Also clean any repopulated Messenger/Facebook files/fonts caches
          if [ -d "$pkg_dir/files/fonts" ]; then
            case "$pkg_name" in
              com.facebook.*)
                if [ -n "$(ls -A "$pkg_dir/files/fonts" 2>/dev/null)" ]; then
                  rm -rf "$pkg_dir/files/fonts"/* 2>/dev/null
                  log "WATCHER: Cleaned repopulated font cache in $pkg_name"
                fi
                ;;
            esac
          fi
        done
      done

      # ── 2. Protect overlay fonts — keep /data/fonts/files/ clean & locked ──
      # If GMS re-downloaded stock fonts, clean them out so our module overlay wins.
      if [ -d "/data/fonts/files" ]; then
        chattr -i /data/fonts/files 2>/dev/null
        local dyn_count=$(ls -1A /data/fonts/files/ 2>/dev/null | wc -l)
        if [ "$dyn_count" -gt 0 ]; then
          log "WATCHER: GMS font re-download detected ($dyn_count files). Cleaning..."
          rm -rf /data/fonts/files/* 2>/dev/null
          rm -f /data/system/font_config.xml 2>/dev/null
        fi
        chattr +i /data/fonts/files 2>/dev/null
      fi

      # ── 3. Clean GMS font caches (Google Play Services emoji re-fetch) ──
      for gms_dir in /data/data/com.google.android.gms/files/fonts /data/user/*/com.google.android.gms/files/fonts; do
        if [ -d "$gms_dir" ]; then
          local gms_count=$(ls -1A "$gms_dir" 2>/dev/null | wc -l)
          if [ "$gms_count" -gt 0 ]; then
            log "WATCHER: GMS font cache repopulated ($gms_count files). Cleaning..."
            rm -rf "$gms_dir"/* 2>/dev/null
          fi
        fi
      done

      # ── 4. Clean APEX font caches (Android 14+ Mainline font delivery) ──
      for apex_font_dir in \
        /data/misc/apexdata/com.android.i18n \
        /data/misc/apexdata/com.google.android.tts; do
        if [ -d "$apex_font_dir" ]; then
          local apex_count=$(find "$apex_font_dir" -iname "*emoji*" 2>/dev/null | wc -l)
          if [ "$apex_count" -gt 0 ]; then
            find "$apex_font_dir" -iname "*emoji*" -delete 2>/dev/null
            log "WATCHER: Cleaned $apex_count APEX emoji font(s) from $apex_font_dir"
          fi
        fi
      done

      # ── 5. Re-apply global emoji replacement for all apps ──
      # Scan for emoji fonts that apps may have re-downloaded since boot.
      local g_replaced=0
      EMOJI_FONTS_W=$(find /data/data /data/user/* -iname "*emoji*.ttf" 2>/dev/null \
        | grep -v -E "com\.facebook\.|com\.instagram\.|com\.instapro\.|com\.aeroinsta\.|com\.gbinsta\.|com\.touchtype\.swiftkey|com\.google\.android\.inputmethod")
      for font in $EMOJI_FONTS_W; do
        if [ -f "$font" ]; then
          local cur_sz=$(wc -c < "$font" 2>/dev/null | tr -d ' ')
          if [ -n "$IOS_SIZE" ] && [ "$cur_sz" != "$IOS_SIZE" ]; then
            local fowner=$(stat -c '%u:%g' "$(dirname "$font")" 2>/dev/null)
            cp -f "$IOS_EMOJI_PATH" "$font" 2>/dev/null
            [ -n "$fowner" ] && chown "$fowner" "$font" 2>/dev/null
            chmod 644 "$font" 2>/dev/null
            g_replaced=$((g_replaced + 1))
          fi
        fi
      done
      if [ "$g_replaced" -gt 0 ]; then
        log "WATCHER: Re-applied iOS emoji to $g_replaced global app font(s)."
      fi

      sleep 45
    done
  ) &
  echo $! > "$WATCHER_PIDFILE"
  log "INFO: Watcher daemon started (PID $(cat "$WATCHER_PIDFILE"))"
}

if [ "$CONFIG_VISUAL_EMOJIS" = "1" ]; then
  start_emoji_watcher
else
  # Kill watcher if running
  if [ -f "$WATCHER_PIDFILE" ]; then
    old_pid=$(cat "$WATCHER_PIDFILE" 2>/dev/null)
    [ -n "$old_pid" ] && kill "$old_pid" 2>/dev/null
    rm -f "$WATCHER_PIDFILE"
  fi
fi

# ─── Diagnostic Bundle Generator ──────────────────────────────────────
generate_diagnostic_report() {
  local report_file="$MODDIR/diagnostic_report.log"
  local sd_report="/sdcard/Download/Sound_And_Emoji_IOS_diagnostic.log"
  local sd_fallback="/sdcard/Sound_And_Emoji_IOS_diagnostic.log"

  log "INFO: Generating Diagnostic Bundle..."

  {
    echo "================================================================================"
    echo "       SOUND_AND_EMOJI_IOS — DIAGNOSTIC BUNDLE"
    echo "       Generated: $(date '+%Y-%m-%d %H:%M:%S')"
    echo "       Module Version: $(grep '^version=' "$MODDIR/module.prop" 2>/dev/null | cut -d= -f2) ($(grep '^versionCode=' "$MODDIR/module.prop" 2>/dev/null | cut -d= -f2))"
    echo "       Issue Tracker: https://github.com/antoniomalheirs/Sound_And_Emoji_IOS/issues"
    echo "================================================================================"
    echo ""
    echo "─── [1. EXECUTIVE HEALTH SUMMARY] ──────────────────────────────────────────"
    echo "Device Model      : $(getprop ro.product.model 2>/dev/null)"
    echo "Manufacturer      : $(getprop ro.product.manufacturer 2>/dev/null)"
    echo "Brand             : $(getprop ro.product.brand 2>/dev/null)"
    echo "Android OS        : $(getprop ro.build.version.release 2>/dev/null) (API $(getprop ro.build.version.sdk 2>/dev/null))"
    echo "Security Patch    : $(getprop ro.build.version.security_patch 2>/dev/null)"
    echo "Fingerprint       : $(getprop ro.build.fingerprint 2>/dev/null)"
    echo "Custom ROM        : $AOSP_ROM_NAME"
    echo "ROM Skin          : MIUI=$(getprop ro.miui.ui.version.name 2>/dev/null) | HyperOS=$(getprop ro.mi.os.version.name 2>/dev/null) | OneUI=$(getprop ro.build.version.oneui 2>/dev/null)"
    echo "Root Manager      : $ROOT_MGR"
    echo ""
    echo "─── [1b. ROM IDENTIFICATION AUDIT] ─────────────────────────────────────────"
    echo "Detected Custom ROM: $AOSP_ROM_NAME"
    echo "crDroid props      : display=$(getprop ro.crdroid.display.version 2>/dev/null) | ver=$(getprop ro.crdroid.version 2>/dev/null) | build=$(getprop ro.crdroid.build.version 2>/dev/null) | device=$(getprop ro.crdroid.device 2>/dev/null)"
    echo "Lineage props      : display=$(getprop ro.lineage.display.version 2>/dev/null) | ver=$(getprop ro.lineage.version 2>/dev/null)"
    echo "Axion props        : display=$(getprop ro.axion.display.version 2>/dev/null) | ver=$(getprop ro.axion.version 2>/dev/null)"
    echo "Build Display ID   : $(getprop ro.build.display.id 2>/dev/null)"
    echo "Build Description  : $(getprop ro.build.description 2>/dev/null)"
    echo "Mod Version        : $(getprop ro.modversion 2>/dev/null)"
    echo "build.prop matches : $(grep -h -m1 -iE "^ro\.(crdroid|lineage|axion|evolution)\." /system/build.prop /system_ext/build.prop /product/build.prop 2>/dev/null | tr '\n' ' ')"
    echo "Custom ROM pkgs    : $(pm list packages 2>/dev/null | grep -iE "crdroid|lineage|axion|evolution" | tr '\n' ' ')"
    echo "Priv-app dirs      : $(ls -d /system/priv-app/*crdroid* /system_ext/priv-app/*crdroid* /product/priv-app/*crdroid* /system/priv-app/*crDroid* /system_ext/priv-app/*crDroid* /product/priv-app/*crDroid* 2>/dev/null | tr '\n' ' ')"

    local meta_name="None detected"
    for mdir in /data/adb/modules/*/; do
      if [ -f "${mdir}module.prop" ] && [ ! -f "${mdir}disable" ]; then
        local is_meta=false
        case "$(basename "$mdir")" in
          meta-*|*metamount*|*NanoMount*|*Mountify*|*overlayfs*) is_meta=true ;;
        esac
        if grep -q "metamodule=1" "${mdir}module.prop" 2>/dev/null; then
          is_meta=true
        fi
        if [ "$is_meta" = true ]; then
          local m_pname=$(grep "^name=" "${mdir}module.prop" 2>/dev/null | cut -d= -f2)
          local m_ver=$(grep "^version=" "${mdir}module.prop" 2>/dev/null | cut -d= -f2)
          meta_name="${m_pname:-$(basename "$mdir")} v${m_ver}"
          break
        fi
      fi
    done
    echo "Active Metamodule : $meta_name"

    local mod_ios_size=""
    [ -f "$MODDIR/system/fonts/NotoColorEmoji.ttf" ] && mod_ios_size=$(wc -c < "$MODDIR/system/fonts/NotoColorEmoji.ttf" 2>/dev/null | tr -d ' ')

    local sys_emoji_health="[FAIL] Not present"
    if [ -f "/system/fonts/NotoColorEmoji.ttf" ]; then
      local se_size=$(wc -c < "/system/fonts/NotoColorEmoji.ttf" 2>/dev/null | tr -d ' ')
      [ "$se_size" = "$mod_ios_size" ] && sys_emoji_health="[PASS] Matches iOS font ($se_size bytes)" || sys_emoji_health="[WARN] Stock size ($se_size bytes vs expected $mod_ios_size)"
    fi

    local prod_emoji_health="[N/A] Partition absent"
    if [ -d "/product/fonts" ]; then
      local pe_check="/product/fonts/MiuiColorEmoji.ttf"
      [ ! -f "$pe_check" ] && pe_check="/product/fonts/NotoColorEmoji.ttf"
      if [ -f "$pe_check" ]; then
        local pe_size=$(wc -c < "$pe_check" 2>/dev/null | tr -d ' ')
        [ "$pe_size" = "$mod_ios_size" ] && prod_emoji_health="[PASS] Matches iOS font ($pe_size bytes)" || prod_emoji_health="[WARN] Stock size ($pe_size bytes vs expected $mod_ios_size)"
      else
        prod_emoji_health="[INFO] No emoji font file in /product/fonts"
      fi
    fi
    echo "System Emoji (/system)  : $sys_emoji_health"
    echo "Product Emoji (/product): $prod_emoji_health"

    local audio_health="[FAIL] No audio base path found"
    if [ -n "$AUDIO_BASE" ] && [ -f "$AUDIO_BASE/ui/Lock.ogg" ]; then
      audio_health="[PASS] Active at $AUDIO_BASE"
    fi
    echo "Audio System            : $audio_health"

    local gb_health="[N/A] Gboard not installed"
    for gb in /data/data/com.google.android.inputmethod.latin /data/user/0/com.google.android.inputmethod.latin; do
      if [ -d "$gb" ]; then
        local b_db=$(ls "$gb/databases/bundled_emoji_provider"* 2>/dev/null | wc -l)
        local sp_speech=$(ls "$gb/files/superpacks/speech"* 2>/dev/null | wc -l)
        gb_health="[PASS] DB cleaned (active dbs: $b_db) | Voice models preserved ($sp_speech models)"
        [ "$b_db" -gt 0 ] && gb_health="[WARN] DB re-indexed (dbs: $b_db) | Voice models: $sp_speech"
        break
      fi
    done
    echo "Gboard & Faster Voice   : $gb_health"
    echo ""
    echo "─── [2. PARTITION ARCHITECTURE & SYMLINKS] ───────────────────────────────"
    for p in /system /product /system_ext /vendor /odm /oem; do
      if [ -L "$p" ]; then
        echo "$p → SYMLINK to $(readlink -f "$p" 2>/dev/null)"
      elif [ -d "$p" ]; then
        echo "$p → REAL DIRECTORY / PARTITION"
      else
        echo "$p → NOT PRESENT"
      fi
    done
    echo ""
    echo "─── [3. OVERLAYFS & MOUNT SUBSYSTEM] ─────────────────────────────────────"
    mount 2>/dev/null | grep -E "overlay|modules|Sound_And_Emoji" || echo "No direct overlay/module mounts found via grep."
    echo ""
    echo "─── [4. FONT XML CONFIGURATIONS] ─────────────────────────────────────────"
    for x in /system/etc/fonts.xml /system/etc/font_fallback.xml /product/etc/fonts_customization.xml /system_ext/etc/fonts_customization.xml; do
      if [ -f "$x" ]; then
        echo "FILE: $x ($(wc -c < "$x" 2>/dev/null | tr -d ' ') bytes)"
        grep -inE "emoji|MiuiColor|und-Zsye|Zsye|NotoColor" "$x" 2>/dev/null | head -15 | while read -r mline; do
          echo "   $mline"
        done
      fi
    done
    echo ""
    echo "─── [5. FONT ASSET SIZE COMPARISON AUDIT] ─────────────────────────────────"
    echo "Reference iOS font in module: $mod_ios_size bytes"
    for f in \
      /system/fonts/NotoColorEmoji.ttf \
      /system/fonts/NotoColorEmojiFlags.ttf \
      /system/fonts/MiuiColorEmoji.ttf \
      /system/fonts/MiuiEmoji.ttf \
      /system/fonts/SamsungColorEmoji.ttf \
      /product/fonts/NotoColorEmoji.ttf \
      /product/fonts/MiuiColorEmoji.ttf \
      /product/fonts/MiuiEmoji.ttf \
      /system_ext/fonts/NotoColorEmoji.ttf \
      /system_ext/fonts/MiuiColorEmoji.ttf; do
      if [ -f "$f" ]; then
        local fs=$(wc -c < "$f" 2>/dev/null | tr -d ' ')
        if [ "$fs" = "$mod_ios_size" ]; then
          echo "  [MATCH] $f ($fs bytes)"
        else
          echo "  [DIFF ] $f ($fs bytes)"
        fi
      fi
    done
    echo ""
    echo "─── [6. AUDIO RESOLUTION & PROPERTIES AUDIT] ─────────────────────────────"
    echo "Audio base detected : $AUDIO_BASE"
    echo "All audio bases     :$AUDIO_BASES_ALL"
    for prop in \
      ro.config.ringtone \
      ro.config.notification_sound \
      ro.config.alarm_alert \
      ro.config.lock_sound \
      ro.config.unlock_sound \
      ro.config.sound_fx_key; do
      echo "  $prop = $(getprop "$prop" 2>/dev/null)"
    done
    echo ""
    echo "─── [7. STAGE LOG: INSTALLATION (install.log)] ───────────────────────────"
    if [ -f "$MODDIR/install.log" ]; then
      cat "$MODDIR/install.log" 2>/dev/null
    else
      echo "install.log not found."
    fi
    echo ""
    echo "─── [8. STAGE LOG: PRE-MOUNT (post-fs-data.log)] ─────────────────────────"
    if [ -f "$MODDIR/post-fs-data.log" ]; then
      cat "$MODDIR/post-fs-data.log" 2>/dev/null
    else
      echo "post-fs-data.log not found."
    fi
    echo ""
    echo "─── [9. STAGE LOG: POST-MOUNT (post-mount.log)] ───────────────────────────"
    if [ -f "$MODDIR/post-mount.log" ]; then
      cat "$MODDIR/post-mount.log" 2>/dev/null
    else
      echo "post-mount.log not found."
    fi
    echo ""
    echo "─── [10. STAGE LOG: BOOT-COMPLETED (boot-completed.log)] ──────────────────"
    if [ -f "$MODDIR/boot-completed.log" ]; then
      cat "$MODDIR/boot-completed.log" 2>/dev/null
    else
      echo "boot-completed.log not found."
    fi
    echo ""
    echo "─── [11. STAGE LOG: SERVICE RUNTIME (service.log - tail 120)] ─────────────"
    if [ -f "$MODDIR/service.log" ]; then
      tail -n 120 "$MODDIR/service.log" 2>/dev/null
    else
      echo "service.log not found."
    fi
    echo ""
    echo "─── [12. UNIFIED MODULE TIMELINE (module.log - tail 150)] ──────────────────"
    if [ -f "$MODDIR/module.log" ]; then
      tail -n 150 "$MODDIR/module.log" 2>/dev/null
    else
      echo "module.log not found."
    fi
    echo ""
    echo "================================================================================"
    echo "                  END OF DIAGNOSTIC BUNDLE"
    echo "================================================================================"
  } > "$report_file" 2>/dev/null

  # Export to user-accessible storage
  local exported=false
  if [ -d "/sdcard/Download" ]; then
    cp -f "$report_file" "$sd_report" 2>/dev/null && chmod 644 "$sd_report" 2>/dev/null
    log_info "Exported diagnostic bundle to: $sd_report"
    exported=true
  fi
  if [ -d "/sdcard" ]; then
    cp -f "$report_file" "$sd_fallback" 2>/dev/null && chmod 644 "$sd_fallback" 2>/dev/null
    [ "$exported" = false ] && log_info "Exported diagnostic bundle to: $sd_fallback"
  fi
  log_success "Diagnostic Bundle generated successfully at $report_file"
}

generate_diagnostic_report

log_success "Service completed successfully."
mod_log_end "SERVICE RUNTIME"
