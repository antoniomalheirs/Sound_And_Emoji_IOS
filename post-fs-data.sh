#!/system/bin/sh
# Sound_And_Emoji_IOS — post-fs-data.sh
# Executed on every boot BEFORE modules are mounted (pre-mount stage).
#
# RULES: Do NOT mount here. Keep it FAST — 10s timeout.
# Only safe /data/ cleanup.

MODDIR="${0%/*}"
[ "$MODDIR" = "$0" ] || [ -z "$MODDIR" ] && MODDIR="."

# ─── Unified Logging Engine ──────────────────────────────────────────
CURRENT_STAGE="POST-FS"
if [ -f "$MODDIR/log_utils.sh" ]; then
  . "$MODDIR/log_utils.sh"
fi

if ! command -v mod_log >/dev/null 2>&1; then
  mod_log() { echo "$(date '+%Y-%m-%d %H:%M:%S') [POST-FS] [$2] $3" >> "$MODDIR/post-fs-data.log" 2>/dev/null; }
  log_info() { mod_log "POST-FS" "INFO" "$1"; }
  log_warn() { mod_log "POST-FS" "WARN" "$1"; }
  log_error() { mod_log "POST-FS" "ERROR" "$1"; }
  log_success() { mod_log "POST-FS" "SUCCESS" "$1"; }
  mod_log_banner() { echo "=== STAGE: $1 ===" >> "$MODDIR/post-fs-data.log" 2>/dev/null; }
  mod_log_device_info() { :; }
  mod_log_phase() { echo "--- [$1] $2 ---" >> "$MODDIR/post-fs-data.log" 2>/dev/null; }
  mod_log_end() { echo "=== END: $1 ===" >> "$MODDIR/post-fs-data.log" 2>/dev/null; }
fi

log() {
  log_info "$1"
}

mod_log_banner "PRE-MOUNT"
mod_log_device_info

# Load Module Configuration
if [ -f "/data/adb/sound_and_emoji_config.prop" ]; then
  . "/data/adb/sound_and_emoji_config.prop"
elif [ -f "$MODDIR/config.prop" ]; then
  . "$MODDIR/config.prop"
else
  CONFIG_VISUAL_EMOJIS=1
fi

if [ "${CONFIG_VISUAL_EMOJIS:-1}" != "1" ]; then
  if [ -d /data/fonts/files ]; then
    chattr -i /data/fonts/files 2>/dev/null
    log_info "Emojis disabled in config — unlocked /data/fonts/files/"
  fi
  mod_log_end "PRE-MOUNT"
  exit 0
fi

# ─── [1/3] OTA & GMS Font Cache Purge ─────────────────────
mod_log_phase "1/3" "OTA & GMS Font Cache Purge"

# Remove ALL downloaded Google font updates so the system falls back to
# module overlay fonts in /system/fonts/. Then LOCK the directory to
# prevent GMS from re-downloading stock emoji fonts.
if [ -d /data/fonts/files ]; then
  chattr -i /data/fonts/files 2>/dev/null
  fcount=$(ls -1A /data/fonts/files 2>/dev/null | wc -l)
  rm -rf /data/fonts/files/* 2>/dev/null
  chattr +i /data/fonts/files 2>/dev/null
  log_success "Cleaned /data/fonts/files/ ($fcount files) and locked with chattr +i"
fi
if [ -f /data/system/font_config.xml ]; then
  rm -f /data/system/font_config.xml 2>/dev/null
  log_info "Removed /data/system/font_config.xml"
fi

# Clean GMS font caches
gms_cleaned=0
for gms_dir in /data/data/com.google.android.gms/files/fonts /data/user/*/com.google.android.gms/files/fonts; do
  if [ -d "$gms_dir" ]; then
    rm -rf "$gms_dir"/* 2>/dev/null
    gms_cleaned=$((gms_cleaned + 1))
  fi
done
[ "$gms_cleaned" -gt 0 ] && log_info "Cleaned $gms_cleaned GMS font cache directory(ies)"

# Clean Messenger font cache
orca_cleaned=0
for dir in /data/data/com.facebook.orca/files/fonts /data/user/*/com.facebook.orca/files/fonts; do
  if [ -d "$dir" ]; then
    rm -rf "$dir"/* 2>/dev/null
    orca_cleaned=$((orca_cleaned + 1))
  fi
done
[ "$orca_cleaned" -gt 0 ] && log_info "Cleaned $orca_cleaned Messenger font cache directory(ies)"

# ─── [2/3] Gboard & OEM Theme Emoji Optimization ─────────────────
mod_log_phase "2/3" "Gboard & OEM Theme Emoji Optimization"

# Surgical: Removes emoji databases & caches so Gboard compiles its palette
# from the newly mounted iOS font, while PRESERVING speech/voice typing models.
gb_db_cleaned=0
for gboard_dir in /data/data/com.google.android.inputmethod.latin \
                  /data/user/*/com.google.android.inputmethod.latin \
                  /data/user_de/*/com.google.android.inputmethod.latin; do
  if [ -d "$gboard_dir" ]; then
    rm -rf "$gboard_dir/databases/bundled_emoji_provider"* 2>/dev/null
    rm -rf "$gboard_dir/files/emoji"* 2>/dev/null
    rm -rf "$gboard_dir/files/superpacks/emoji"* 2>/dev/null
    rm -rf "$gboard_dir/app_textures"* 2>/dev/null
    rm -rf "$gboard_dir/files/expression"* 2>/dev/null
    # EmojiCompat downloaded font & metadata cleanup (early boot defense)
    rm -rf "$gboard_dir/files/fonts"/* 2>/dev/null
    rm -rf "$gboard_dir/no_backup"/*emoji* 2>/dev/null
    rm -rf "$gboard_dir/no_backup"/*Emoji* 2>/dev/null
    rm -rf "$gboard_dir/files/emoji_metadata"* 2>/dev/null
    gb_db_cleaned=$((gb_db_cleaned + 1))
  fi
done
[ "$gb_db_cleaned" -gt 0 ] && log_success "Cleaned Gboard emoji caches & databases across $gb_db_cleaned user profile(s) [speech models preserved]"

# Clean Xiaomi HyperOS/MIUI theme emoji cache
theme_cleaned=0
for theme_font in /data/system/theme/fonts /data/system/theme_magic/fonts; do
  if [ -d "$theme_font" ]; then
    rm -rf "$theme_font"/*emoji* 2>/dev/null
    rm -rf "$theme_font"/NotoColorEmoji* 2>/dev/null
    rm -rf "$theme_font"/MiuiColorEmoji* 2>/dev/null
    rm -rf "$theme_font"/MiuiEmoji* 2>/dev/null
    theme_cleaned=$((theme_cleaned + 1))
  fi
done
[ "$theme_cleaned" -gt 0 ] && log_info "Cleaned Xiaomi theme emoji font cache(s)"

# Extended HyperOS/MIUI Font Cache Cleanup
HYPEROS_VER_PFD=$(getprop ro.mi.os.version.name 2>/dev/null)
MIUI_VER_PFD=$(getprop ro.miui.ui.version.name 2>/dev/null)
if [ -n "$HYPEROS_VER_PFD" ] || [ -n "$MIUI_VER_PFD" ]; then
  log_info "HyperOS/MIUI detected — performing extended font cache cleanup"

  # 1. FontManagerService runtime config (forces re-read of fonts.xml on boot)
  if [ -d "/data/fonts/config" ]; then
    rm -rf /data/fonts/config/* 2>/dev/null
    log_info "Cleaned /data/fonts/config/"
  fi

  # 2. Theme Manager app cache (prevents stale emoji from Themes app)
  theme_mgr_cleaned=0
  for tmgr_dir in /data/data/com.android.thememanager/cache \
                  /data/data/com.android.thememanager/code_cache \
                  /data/user/*/com.android.thememanager/cache \
                  /data/user/*/com.android.thememanager/code_cache; do
    if [ -d "$tmgr_dir" ]; then
      rm -rf "$tmgr_dir"/* 2>/dev/null
      theme_mgr_cleaned=$((theme_mgr_cleaned + 1))
    fi
  done
  [ "$theme_mgr_cleaned" -gt 0 ] && log_info "Cleaned $theme_mgr_cleaned Theme Manager cache dir(s)"

  # 3. HyperOS theme default directory (can contain cached emoji)
  if [ -d "/data/system/theme/default" ]; then
    rm -rf /data/system/theme/default/*emoji* 2>/dev/null
    rm -rf /data/system/theme/default/*Emoji* 2>/dev/null
    log_info "Cleaned /data/system/theme/default/ emoji caches"
  fi

  # 4. APEX font module caches (Android 14+ Mainline font delivery)
  for apex_dir in /data/misc/apexdata/com.android.i18n; do
    if [ -d "$apex_dir" ]; then
      apex_emoji=$(find "$apex_dir" -iname "*emoji*" 2>/dev/null | wc -l)
      if [ "$apex_emoji" -gt 0 ]; then
        find "$apex_dir" -iname "*emoji*" -delete 2>/dev/null
        log_info "Cleaned $apex_emoji APEX emoji font(s) from $apex_dir"
      fi
    fi
  done
fi

# ─── NOTE: Audio/Emoji sync moved to service.sh ─────────────────────
# apply_config.sh is NOT called here because post-fs-data.sh runs
# BEFORE OverlayFS Enhanced mounts the module overlay. Any file
# modifications at this stage would be overwritten by metamount.sh.
# The sync is now done in service.sh which runs AFTER the overlay
# is mounted and can properly modify files via the upperdir layer.

mod_log_end "PRE-MOUNT"
