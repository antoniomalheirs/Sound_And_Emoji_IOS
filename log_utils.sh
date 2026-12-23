#!/system/bin/sh
# Sound_And_Emoji_IOS — log_utils.sh
# Unified Professional Logging Engine for Magisk / KernelSU / KernelSU Next / APatch
# Provides standardized 46-col formatting, dual logging, auto-rotation, and stage management.

# ─── Ensure Root Binaries & BusyBox in PATH ───
for _bin_dir in /data/adb/ksu/bin /data/adb/ap/bin /data/adb/magisk; do
  if [ -d "$_bin_dir" ]; then
    case ":$PATH:" in
      *":$_bin_dir:"*) ;;
      *) PATH="$_bin_dir:$PATH" ;;
    esac
  fi
done
export PATH

# Ensure resetprop is available even if Magisk only exposes `magisk resetprop`
if ! command -v resetprop >/dev/null 2>&1 && command -v magisk >/dev/null 2>&1; then
  resetprop() { magisk resetprop "$@"; }
fi

# ─── Locate Module Directory ───
if [ -z "$MODDIR" ]; then
  MODDIR="${0%/*}"
  [ "$MODDIR" = "$0" ] || [ -z "$MODDIR" ] && MODDIR="."
fi
[ -n "$MODPATH" ] && MODDIR="$MODPATH"

# ─── Module Metadata ───
MODULE_PROP="$MODDIR/module.prop"
MOD_VERSION="v2.0.22"
if [ -f "$MODULE_PROP" ]; then
  p_ver=$(grep '^version=' "$MODULE_PROP" 2>/dev/null | cut -d= -f2)
  p_ver=$(echo "$p_ver" | sed 's/^[vV]//')
  [ -n "$p_ver" ] && MOD_VERSION="v${p_ver}"
fi

# ─── Log Files & Rotation Limits ───
MASTER_LOG="$MODDIR/module.log"
MAX_LOG_SIZE=262144 # 256 KB max per log file before automatic rotation

mod_log_rotate() {
  target_file="$1"
  max_bytes="${2:-$MAX_LOG_SIZE}"
  if [ -f "$target_file" ]; then
    cur_bytes=$(wc -c < "$target_file" 2>/dev/null | tr -d ' ')
    if [ -n "$cur_bytes" ] && [ "$cur_bytes" -gt "$max_bytes" ]; then
      mv -f "$target_file" "${target_file}.old" 2>/dev/null
    fi
  fi
}

# ─── Core Logging Function ───
# Usage: mod_log <STAGE> <LEVEL> <MESSAGE>
# e.g.: mod_log "SERVICE" "INFO" "Disabling GMS font services..."
# STAGES: INSTALL, POST-FS, SERVICE, BOOT-CMP, CONFIG, APPLY, WATCHER, DIAG
# LEVELS: INFO, WARN, ERROR, SUCCESS, DEBUG
mod_log() {
  m_stage="${1:-MOD}"
  m_level="${2:-INFO}"
  m_msg="$3"

  # Standard ISO-like timestamp
  m_time=$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null)
  [ -z "$m_time" ] && m_time=$(date 2>/dev/null)

  m_formatted="${m_time} [${m_stage}] [${m_level}] ${m_msg}"

  # 1. Master Log (Chronological unified timeline)
  mod_log_rotate "$MASTER_LOG"
  echo "$m_formatted" >> "$MASTER_LOG" 2>/dev/null

  # 2. Stage-Specific File (Preserves granular forensics & tool compatibility)
  m_stage_file=""
  case "$m_stage" in
    INSTALL)          m_stage_file="$MODDIR/install.log" ;;
    POST-FS)          m_stage_file="$MODDIR/post-fs-data.log" ;;
    POST-MNT)         m_stage_file="$MODDIR/post-mount.log" ;;
    SERVICE|WATCHER)  m_stage_file="$MODDIR/service.log" ;;
    BOOT-CMP)         m_stage_file="$MODDIR/boot-completed.log" ;;
    CONFIG|APPLY)     m_stage_file="$MODDIR/config_manager.log" ;;
    DIAG)             m_stage_file="$MODDIR/diagnostic_report.log" ;;
    *)                m_stage_file="" ;;
  esac

  if [ -n "$m_stage_file" ] && [ "$m_stage_file" != "$MASTER_LOG" ]; then
    mod_log_rotate "$m_stage_file"
    echo "$m_formatted" >> "$m_stage_file" 2>/dev/null
  fi
}

# ─── Convenience Shortcuts ───
log_info()    { mod_log "${CURRENT_STAGE:-MOD}" "INFO" "$1"; }
log_warn()    { mod_log "${CURRENT_STAGE:-MOD}" "WARN" "$1"; }
log_error()   { mod_log "${CURRENT_STAGE:-MOD}" "ERROR" "$1"; }
log_success() { mod_log "${CURRENT_STAGE:-MOD}" "SUCCESS" "$1"; }
log_debug()   { mod_log "${CURRENT_STAGE:-MOD}" "DEBUG" "$1"; }

# ─── 46-Column Unified Banner ───
# Usage: mod_log_banner "STAGE NAME"
mod_log_banner() {
  b_stage_name="$1"
  b_stage_tag="${CURRENT_STAGE:-MOD}"
  b_line="══════════════════════════════════════════════"

  mod_log_raw "$b_stage_tag" "$b_line"
  mod_log_raw "$b_stage_tag" "         SOUND & EMOJI IOS — ${MOD_VERSION}       "
  mod_log_raw "$b_stage_tag" "             by SentinelData                  "
  mod_log_raw "$b_stage_tag" "              STAGE: ${b_stage_name}         "
  mod_log_raw "$b_stage_tag" "$b_line"
}

# ─── Unified Device & Hardware Diagnostic Header ───
mod_log_device_info() {
  d_stage_tag="${CURRENT_STAGE:-MOD}"
  d_model=$(getprop ro.product.model 2>/dev/null)
  d_brand=$(getprop ro.product.brand 2>/dev/null)
  d_manuf=$(getprop ro.product.manufacturer 2>/dev/null)
  d_android=$(getprop ro.build.version.release 2>/dev/null)
  d_sdk=$(getprop ro.build.version.sdk 2>/dev/null)

  mod_log "$d_stage_tag" "INFO" "[DEVICE & HARDWARE DIAGNOSTICS]"
  mod_log "$d_stage_tag" "INFO" "  • Device       : ${d_model:-Unknown}"
  mod_log "$d_stage_tag" "INFO" "  • Manufacturer : ${d_brand:-Android} (Hardware: ${d_manuf})"
  mod_log "$d_stage_tag" "INFO" "  • System       : Android ${d_android} (API ${d_sdk})"

  if [ -f "$MODDIR/device_detect.sh" ]; then
    eval "$(sh "$MODDIR/device_detect.sh" prop 2>/dev/null)"
    [ -n "$DETECT_ROM_NAME" ] && mod_log "$d_stage_tag" "INFO" "  • ROM          : ${DETECT_ROM_NAME} (${DETECT_ROM_TYPE})"
    [ -n "$DETECT_ROOT_MGR" ] && mod_log "$d_stage_tag" "INFO" "  • Root Manager : ${DETECT_ROOT_MGR} ${DETECT_ROOT_VER} (${DETECT_MOUNT_STRAT})"
  fi
}

# ─── Unified Phase Separator ───
# Usage: mod_log_phase "1/3" "Phase Title"
mod_log_phase() {
  p_stage_tag="${CURRENT_STAGE:-MOD}"
  p_num="$1"
  p_title="$2"
  mod_log "$p_stage_tag" "INFO" "─── [${p_num}] ${p_title} ───"
}

# ─── Unified Stage Completion Banner ───
mod_log_end() {
  e_stage_name="$1"
  e_stage_tag="${CURRENT_STAGE:-MOD}"
  e_line="══════════════════════════════════════════════"
  mod_log_raw "$e_stage_tag" "$e_line"
  mod_log_raw "$e_stage_tag" "        STAGE ${e_stage_name} COMPLETED       "
  mod_log_raw "$e_stage_tag" "$e_line"
}

# ─── Helper for Raw Banner Lines ───
mod_log_raw() {
  r_stage="$1"
  r_line="$2"
  r_time=$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null)
  [ -z "$r_time" ] && r_time=$(date 2>/dev/null)

  echo "${r_time} [${r_stage}] ${r_line}" >> "$MASTER_LOG" 2>/dev/null

  case "$r_stage" in
    INSTALL)          echo "$r_line" >> "$MODDIR/install.log" 2>/dev/null ;;
    POST-FS)          echo "$r_line" >> "$MODDIR/post-fs-data.log" 2>/dev/null ;;
    POST-MNT)         echo "$r_line" >> "$MODDIR/post-mount.log" 2>/dev/null ;;
    SERVICE|WATCHER)  echo "$r_line" >> "$MODDIR/service.log" 2>/dev/null ;;
    BOOT-CMP)         echo "$r_line" >> "$MODDIR/boot-completed.log" 2>/dev/null ;;
    CONFIG|APPLY)     echo "$r_line" >> "$MODDIR/config_manager.log" 2>/dev/null ;;
    DIAG)             echo "$r_line" >> "$MODDIR/diagnostic_report.log" 2>/dev/null ;;
  esac
}
