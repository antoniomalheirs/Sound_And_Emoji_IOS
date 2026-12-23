#!/system/bin/sh
# Sound_And_Emoji_IOS — action.sh
# Interactive action script for Magisk (v28+), KernelSU, KernelSU Next, SukiSU & APatch.
# Runs when the user taps the "Action" button on the module card.

MODDIR="${0%/*}"
[ "$MODDIR" = "$0" ] || [ -z "$MODDIR" ] && MODDIR="."

if [ -f "$MODDIR/log_utils.sh" ]; then
  . "$MODDIR/log_utils.sh"
fi

echo "=============================================="
echo "      Sound_And_Emoji_IOS — Quick Action      "
echo "=============================================="
echo ""

if [ -f "$MODDIR/device_detect.sh" ]; then
  sh "$MODDIR/device_detect.sh" text
  echo ""
fi

echo "[*] Syncing active configuration..."
if [ -f "$MODDIR/config_manager.sh" ]; then
  sh "$MODDIR/config_manager.sh" apply >/dev/null 2>&1
  echo "  • Overlay configuration synced."
fi

echo "[*] Checking /data/fonts/files immutability..."
if [ -d "/data/fonts/files" ]; then
  if lsattr -d /data/fonts/files 2>/dev/null | grep -q "i"; then
    echo "  • /data/fonts/files: Locked (+i) — GMS override blocked."
  else
    echo "  • /data/fonts/files: Unlocked."
  fi
else
  echo "  • /data/fonts/files: Not present on this ROM."
fi

echo "[*] Checking Emoji Watcher status..."
if [ -f "$MODDIR/watcher.pid" ]; then
  w_pid=$(cat "$MODDIR/watcher.pid" 2>/dev/null)
  if [ -n "$w_pid" ] && kill -0 "$w_pid" 2>/dev/null; then
    echo "  • Watcher Daemon: Active (PID $w_pid)"
  else
    echo "  • Watcher Daemon: Inactive (stale PID)"
  fi
else
  echo "  • Watcher Daemon: Inactive"
fi

if [ -f "$MODDIR/dump_logs.sh" ]; then
  echo ""
  echo "[*] Generating fresh diagnostic bundle..."
  sh "$MODDIR/dump_logs.sh" >/dev/null 2>&1
  echo "  • Saved to /sdcard/Download/Sound_And_Emoji_IOS_diagnostic.log"
fi

echo ""
echo "[✓] Done! Use WebUI (KSU / APatch / MMRL / WebUI X) to customize toggles."
exit 0
