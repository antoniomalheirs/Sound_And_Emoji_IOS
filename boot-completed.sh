#!/system/bin/sh
# Sound_And_Emoji_IOS — boot-completed.sh
# Executed AFTER sys.boot_completed=1 (system fully booted).
#
# SUPPORTED BY: KernelSU, KernelSU Next, APatch
# NOT SUPPORTED BY: Magisk (fallback is in service.sh)
#
# This script:
# 1. Force-sets ro.config.* properties via resetprop (KSU environment)
# 2. Forces Android's MediaStore to re-index custom audio files

MODDIR="${0%/*}"
[ "$MODDIR" = "$0" ] || [ -z "$MODDIR" ] && MODDIR="."

# ─── Unified Logging Engine ──────────────────────────────────────────
CURRENT_STAGE="BOOT-CMP"
if [ -f "$MODDIR/log_utils.sh" ]; then
  . "$MODDIR/log_utils.sh"
fi

if ! command -v mod_log >/dev/null 2>&1; then
  mod_log() { echo "$(date '+%Y-%m-%d %H:%M:%S') [BOOT-CMP] [$2] $3" >> "$MODDIR/boot-completed.log" 2>/dev/null; }
  log_info() { mod_log "BOOT-CMP" "INFO" "$1"; }
  log_warn() { mod_log "BOOT-CMP" "WARN" "$1"; }
  log_error() { mod_log "BOOT-CMP" "ERROR" "$1"; }
  log_success() { mod_log "BOOT-CMP" "SUCCESS" "$1"; }
  mod_log_banner() { echo "=== STAGE: $1 ===" >> "$MODDIR/boot-completed.log" 2>/dev/null; }
  mod_log_device_info() { :; }
  mod_log_phase() { echo "--- [$1] $2 ---" >> "$MODDIR/boot-completed.log" 2>/dev/null; }
  mod_log_end() { echo "=== END: $1 ===" >> "$MODDIR/boot-completed.log" 2>/dev/null; }
fi

log() {
  log_info "$1"
}

mod_log_banner "BOOT-COMPLETED"
mod_log_device_info

# ─── [1/3] Environment & Hardware Detection ───────────────────────────
mod_log_phase "1/3" "Environment & Hardware Detection"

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
log_info "Root manager: $ROOT_MGR"

# ─── Device Detection via device_detect.sh ──────────────────────────
DETECT_ROM_TYPE="Stock OEM"
DETECT_MANUFACTURER="Generic (AOSP)"
DETECT_ROM_NAME="Android Stock / AOSP"
if [ -f "$MODDIR/device_detect.sh" ]; then
  eval "$(sh "$MODDIR/device_detect.sh" prop 2>/dev/null)"
  [ -n "$DETECT_ROOT_MGR" ] && [ "$DETECT_ROOT_MGR" != "Unknown Root" ] && ROOT_MGR="$DETECT_ROOT_MGR"
fi

# OPPO/OnePlus/Realme Detection — only on Stock OEM (camera prop workaround)
IS_OPPO=false
if [ "$DETECT_ROM_TYPE" != "Custom AOSP" ]; then
  case "$DETECT_MANUFACTURER" in
    OPPO|OnePlus|Realme) IS_OPPO=true ;;
  esac
fi
log_info "OPPO/OnePlus/Realme detected: $IS_OPPO"

# Universal Audio Base Path Detection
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
  fi
done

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

# Load Module Configuration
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
log_info "Configuration loaded (charging=${CONFIG_SOUNDS_CHARGING}, lock=${CONFIG_SOUNDS_LOCK_UNLOCK}, kb=${CONFIG_SOUNDS_KEYBOARD}, cam=${CONFIG_SOUNDS_CAMERA})"

# ─── [2/3] Audio Properties & SettingsProvider Configuration ──────
mod_log_phase "2/3" "Audio Properties & SettingsProvider Configuration"

# Default ringtone, notification, alarm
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
log_info "Default sound properties configured."

# Essential UI Sounds & SettingsProvider
if [ "$CONFIG_SOUNDS_LOCK_UNLOCK" = "1" ]; then
  lock_p=$(resolve_audio_file "ui/Lock.ogg" "ui/lock.ogg" "ui/MiLock.ogg")
  unlock_p=$(resolve_audio_file "ui/Unlock.ogg" "ui/unlock.ogg" "ui/MiUnlock.ogg")
  trust_p=$(resolve_audio_file "ui/Trusted.ogg" "ui/trusted.ogg")
  settings put system lockscreen_sounds_enabled 1 2>/dev/null
  if [ -n "$lock_p" ]; then
    resetprop ro.config.lock_sound "$lock_p" 2>/dev/null
    settings put global lock_sound "$lock_p" 2>/dev/null
    settings put system lock_sound "$lock_p" 2>/dev/null
  fi
  if [ -n "$unlock_p" ]; then
    resetprop ro.config.unlock_sound "$unlock_p" 2>/dev/null
    settings put global unlock_sound "$unlock_p" 2>/dev/null
    settings put system unlock_sound "$unlock_p" 2>/dev/null
  fi
  if [ -n "$trust_p" ]; then
    resetprop ro.config.trusted_sound "$trust_p" 2>/dev/null
    settings put global trusted_sound "$trust_p" 2>/dev/null
  fi
else
  rom_lock_p=$(resolve_audio_file "ui/Lock.ogg" "ui/lock.ogg" "ui/MiLock.ogg")
  rom_unlock_p=$(resolve_audio_file "ui/Unlock.ogg" "ui/unlock.ogg" "ui/MiUnlock.ogg")
  if [ -n "$rom_lock_p" ]; then
    resetprop ro.config.lock_sound "$rom_lock_p" 2>/dev/null
    settings put global lock_sound "$rom_lock_p" 2>/dev/null
    settings put system lock_sound "$rom_lock_p" 2>/dev/null
  else
    resetprop -d ro.config.lock_sound 2>/dev/null
    settings delete global lock_sound 2>/dev/null
    settings delete system lock_sound 2>/dev/null
  fi
  if [ -n "$rom_unlock_p" ]; then
    resetprop ro.config.unlock_sound "$rom_unlock_p" 2>/dev/null
    settings put global unlock_sound "$rom_unlock_p" 2>/dev/null
    settings put system unlock_sound "$rom_unlock_p" 2>/dev/null
  else
    resetprop -d ro.config.unlock_sound 2>/dev/null
    settings delete global unlock_sound 2>/dev/null
    settings delete system unlock_sound 2>/dev/null
  fi
  resetprop -d ro.config.trusted_sound 2>/dev/null
  settings delete global trusted_sound 2>/dev/null
fi

# Keyboard Sounds
if [ "$CONFIG_SOUNDS_KEYBOARD" = "1" ]; then
  key_std=$(resolve_audio_file "ui/KeypressStandard.ogg" "ui/keypressstandard.ogg" "ui/keypress_standard.ogg")
  key_spc=$(resolve_audio_file "ui/KeypressSpacebar.ogg" "ui/keypressspacebar.ogg" "ui/keypress_spacebar.ogg")
  key_del=$(resolve_audio_file "ui/KeypressDelete.ogg" "ui/keypressdelete.ogg" "ui/keypress_delete.ogg")
  key_ret=$(resolve_audio_file "ui/KeypressReturn.ogg" "ui/keypressreturn.ogg" "ui/keypress_return.ogg")
  key_inv=$(resolve_audio_file "ui/KeypressInvalid.ogg" "ui/keypressinvalid.ogg" "ui/keypress_invalid.ogg")
  if [ -n "$key_std" ]; then
    resetprop ro.config.sound_fx_key "$key_std" 2>/dev/null
    resetprop ro.config.sound_fx_keypress_standard "$key_std" 2>/dev/null
    [ -n "$key_spc" ] && resetprop ro.config.sound_fx_keypress_spacebar "$key_spc" 2>/dev/null
    [ -n "$key_del" ] && resetprop ro.config.sound_fx_keypress_delete "$key_del" 2>/dev/null
    [ -n "$key_ret" ] && resetprop ro.config.sound_fx_keypress_return "$key_ret" 2>/dev/null
    [ -n "$key_inv" ] && resetprop ro.config.sound_fx_keypress_invalid "$key_inv" 2>/dev/null
  fi
else
  rom_key_std=$(resolve_audio_file "ui/KeypressStandard.ogg" "ui/keypressstandard.ogg" "ui/keypress_standard.ogg")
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
    cam_f=$(resolve_audio_file "ui/camera_click.ogg" "ui/Shutter.ogg" "ui/shutter.ogg")
    foc_f=$(resolve_audio_file "ui/camera_focus.ogg" "ui/cam_st_flanger.ogg" "ui/focus.ogg")
    rec_s=$(resolve_audio_file "ui/VideoRecord.ogg" "ui/videorecord.ogg")
    rec_e=$(resolve_audio_file "ui/VideoStop.ogg" "ui/videostop.ogg")
    [ -n "$cam_f" ] && resetprop ro.config.camera_sound "$cam_f" 2>/dev/null && resetprop ro.config.shutter_sound "$cam_f" 2>/dev/null
    [ -n "$foc_f" ] && resetprop ro.config.camera_focus_sound "$foc_f" 2>/dev/null
    [ -n "$rec_s" ] && resetprop ro.config.camera_record_start "$rec_s" 2>/dev/null
    [ -n "$rec_e" ] && resetprop ro.config.camera_record_stop "$rec_e" 2>/dev/null
    settings put system camera_sounds_enabled 1 2>/dev/null
  else
    rom_cam=$(resolve_audio_file "ui/camera_click.ogg" "ui/Shutter.ogg" "ui/shutter.ogg")
    rom_foc=$(resolve_audio_file "ui/camera_focus.ogg" "ui/cam_st_flanger.ogg" "ui/focus.ogg")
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
  settings put global charging_sounds_enabled 1 2>/dev/null
  charge_p=$(resolve_audio_file "ui/ChargingStarted.ogg" "ui/charging_started.ogg" "ui/sec_charger_connection.ogg")
  low_p=$(resolve_audio_file "ui/LowBattery.ogg" "ui/low_battery.ogg" "ui/sec_low_battery.ogg")
  if [ -n "$charge_p" ]; then
    resetprop ro.config.charging_started_sound "$charge_p" 2>/dev/null
    resetprop ro.config.wireless_charging_started_sound "$charge_p" 2>/dev/null
    settings put global charging_started_sound "$charge_p" 2>/dev/null
    settings put global wireless_charging_started_sound "$charge_p" 2>/dev/null
  fi
  if [ -n "$low_p" ]; then
    resetprop ro.config.low_battery_sound "$low_p" 2>/dev/null
    settings put global low_battery_sound "$low_p" 2>/dev/null
  fi
else
  rom_charge_p=$(resolve_audio_file "ui/ChargingStarted.ogg" "ui/charging_started.ogg" "ui/sec_charger_connection.ogg")
  rom_low_p=$(resolve_audio_file "ui/LowBattery.ogg" "ui/low_battery.ogg" "ui/sec_low_battery.ogg")
  if [ -n "$rom_charge_p" ]; then
    resetprop ro.config.charging_started_sound "$rom_charge_p" 2>/dev/null
    resetprop ro.config.wireless_charging_started_sound "$rom_charge_p" 2>/dev/null
    settings put global charging_started_sound "$rom_charge_p" 2>/dev/null
    settings put global wireless_charging_started_sound "$rom_charge_p" 2>/dev/null
  else
    resetprop -d ro.config.charging_started_sound 2>/dev/null
    resetprop -d ro.config.wireless_charging_started_sound 2>/dev/null
    settings delete global charging_started_sound 2>/dev/null
    settings delete global wireless_charging_started_sound 2>/dev/null
  fi
  if [ -n "$rom_low_p" ]; then
    resetprop ro.config.low_battery_sound "$rom_low_p" 2>/dev/null
    settings put global low_battery_sound "$rom_low_p" 2>/dev/null
  else
    resetprop -d ro.config.low_battery_sound 2>/dev/null
    settings delete global low_battery_sound 2>/dev/null
  fi
fi

# Dock & Undock (Touch / Interface)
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

log_success "Sound properties and SettingsProvider updated."

# ─── [3/3] Android MediaProvider Indexing ───────────────────────────
mod_log_phase "3/3" "Android MediaProvider Indexing"
log_info "Audio mounted in system paths - indexed natively by Android MediaProvider."

mod_log_end "BOOT-COMPLETED"
