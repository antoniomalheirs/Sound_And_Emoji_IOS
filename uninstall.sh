#!/system/bin/sh
# Sound_And_Emoji_IOS — uninstall.sh
# Cleanup script executed when the module is removed.
# Magisk/KSU automatically removes the module directory after this runs.

MODDIR="${0%/*}"

# ─── Kill the emoji watcher daemon if running ────────────────────────
WATCHER_PIDFILE="$MODDIR/watcher.pid"
if [ -f "$WATCHER_PIDFILE" ]; then
  old_pid=$(cat "$WATCHER_PIDFILE" 2>/dev/null)
  if [ -n "$old_pid" ] && kill -0 "$old_pid" 2>/dev/null; then
    kill "$old_pid" 2>/dev/null
  fi
  rm -f "$WATCHER_PIDFILE"
fi

# ─── Remove immutable locks from FacebookEmoji.ttf ──────────────────
# The module sets chattr +i on dummy font files. We must remove the
# immutable flag before uninstalling, or the apps will be unable to
# re-download their real emoji fonts.
# NOTE: Only touch app_ras_blobs/FacebookEmoji.ttf (Meta apps) — do NOT
# chmod or modify files/fonts across unrelated system/OEM apps.
for userpath in /data/data /data/user/*; do
  [ ! -d "$userpath" ] && continue
  for ras_dir in "$userpath"/*/app_ras_blobs; do
    [ ! -d "$ras_dir" ] && continue
    target="$ras_dir/FacebookEmoji.ttf"
    if [ -f "$target" ]; then
      chattr -i "$target" 2>/dev/null
      rm -f "$target" 2>/dev/null
    fi
  done
done

# ─── Clean up module caches and restore font permissions ─────────────
# Remove the immutable lock on /data/fonts/files/ so the system can
# re-download fonts normally after the module is removed.
if [ -d /data/fonts/files ]; then
  chattr -i /data/fonts/files 2>/dev/null
  rm -rf /data/fonts/files/* 2>/dev/null
fi
if [ -d /data/fonts ]; then
  chmod 771 /data/fonts 2>/dev/null
  chown system:system /data/fonts 2>/dev/null
  chcon u:object_r:font_data_file:s0 /data/fonts 2>/dev/null
fi
rm -f /data/system/font_config.xml 2>/dev/null

# ─── Remove persistent module configuration & temp files ─────────────
rm -f /data/adb/sound_and_emoji_config.json 2>/dev/null
rm -f /data/adb/sound_and_emoji_config.prop 2>/dev/null
rm -f /data/local/tmp/se_config_tmp.json 2>/dev/null
rm -rf /data/adb/Sound_And_Emoji_IOS_stock_backup 2>/dev/null
rm -rf /data/adb/sound_and_emoji_rom_backup 2>/dev/null
rm -rf /data/adb/sound_and_emoji_audio_source 2>/dev/null
rm -rf /data/adb/sound_and_emoji_font_source 2>/dev/null

# ─── Re-enable GMS font services ─────────────────────────────────────
GMS_FONT_PROVIDER="com.google.android.gms/com.google.android.gms.fonts.provider.FontsProvider"
GMS_FONT_UPDATER="com.google.android.gms/com.google.android.gms.fonts.update.UpdateSchedulerService"
pm enable "$GMS_FONT_PROVIDER" >/dev/null 2>&1
pm enable "$GMS_FONT_UPDATER" >/dev/null 2>&1
for userpath in /data/user/*; do
  [ ! -d "$userpath" ] && continue
  USERID=${userpath##*/}
  case "$USERID" in
    ''|*[!0-9]*) continue ;;
  esac
  pm enable --user "$USERID" "$GMS_FONT_PROVIDER" >/dev/null 2>&1
  pm enable --user "$USERID" "$GMS_FONT_UPDATER" >/dev/null 2>&1
done
