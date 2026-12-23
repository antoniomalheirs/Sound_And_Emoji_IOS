#!/system/bin/sh
# Sound_And_Emoji_IOS — post-mount.sh
# Executed AFTER module files are mounted (pre-boot).
# RULES: Keep it simple and safe to avoid boot loops.

MODDIR="${0%/*}"
[ "$MODDIR" = "$0" ] || [ -z "$MODDIR" ] && MODDIR="."

# ─── Unified Logging Engine ──────────────────────────────────────────
CURRENT_STAGE="POST-MNT"
if [ -f "$MODDIR/log_utils.sh" ]; then
  . "$MODDIR/log_utils.sh"
fi

if ! command -v mod_log >/dev/null 2>&1; then
  mod_log() { echo "$(date '+%Y-%m-%d %H:%M:%S') [POST-MNT] [$2] $3" >> "$MODDIR/post-mount.log" 2>/dev/null; }
  log_info() { mod_log "POST-MNT" "INFO" "$1"; }
  log_warn() { mod_log "POST-MNT" "WARN" "$1"; }
  log_error() { mod_log "POST-MNT" "ERROR" "$1"; }
  log_success() { mod_log "POST-MNT" "SUCCESS" "$1"; }
  mod_log_banner() { echo "=== STAGE: $1 ===" >> "$MODDIR/post-mount.log" 2>/dev/null; }
  mod_log_phase() { echo "--- [$1] $2 ---" >> "$MODDIR/post-mount.log" 2>/dev/null; }
  mod_log_end() { echo "=== END: $1 ===" >> "$MODDIR/post-mount.log" 2>/dev/null; }
fi

mod_log_banner "POST-MOUNT"

# ─── [1/1] SELinux Contexts & Partitions Refresh ───
mod_log_phase "1/2" "SELinux Contexts & Partitions Refresh"

for part in system product system_ext vendor odm my_product my_stock my_heytap my_carrier my_region omc prism optics cust vgc; do
  if [ -d "$MODDIR/$part" ]; then
    chcon -R u:object_r:system_file:s0 "$MODDIR/$part" 2>/dev/null || \
      find "$MODDIR/$part" -exec chcon u:object_r:system_file:s0 {} + 2>/dev/null
    log_info "SELinux contexts refreshed: $MODDIR/$part"
  fi
  if [ -d "$MODDIR/system/$part" ]; then
    chcon -R u:object_r:system_file:s0 "$MODDIR/system/$part" 2>/dev/null || \
      find "$MODDIR/system/$part" -exec chcon u:object_r:system_file:s0 {} + 2>/dev/null
  fi
done


# ─── [2/2] Synchronize Audio & Emoji Overlay Files ─────────────────
# post-mount.sh runs AFTER OverlayFS Enhanced has mounted the module
# overlay, so file modifications here properly go through the overlay's
# upperdir layer. This is the earliest correct place to sync files.
mod_log_phase "2/2" "Synchronizing Audio & Emojis with User Settings"

if [ -f "$MODDIR/apply_config.sh" ]; then
  log_info "Executing apply_config.sh to enforce user sound selections..."
  SKIP_SYSTEMUI_RESTART=1 sh "$MODDIR/apply_config.sh" >> "$MODDIR/config_manager.log" 2>&1
  log_success "apply_config.sh finished (exit: $?)"
fi

log_success "Post-mount stage completed."
mod_log_end "POST-MOUNT"
