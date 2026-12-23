#!/system/bin/sh
# Sound_And_Emoji_IOS — customize.sh
# Universal installer for Magisk, KernelSU, KernelSU Next & APatch
#
# This script is SOURCED (not executed) by the module installer
# after files are extracted and default permissions are applied.

# ─── Helper Functions ────────────────────────────────────────────────

# Check if a package is installed
package_installed() {
  pm list packages 2>/dev/null | grep -q "^package:${1}$"
}

# Detect the root environment
detect_environment() {
  IS_KSU=false
  IS_APATCH=false
  IS_MAGISK=false

  local _active_root=""
  if [ "$KSU" = "true" ] || [ -n "$KSU_VER_CODE" ] || [ -n "$KSU_VER" ]; then
    _active_root="ksu"
  elif [ "$APATCH" = "true" ] || [ -n "$APATCH_VER_CODE" ] || [ -n "$APATCH_VER" ]; then
    _active_root="apatch"
  elif [ -n "$MAGISK_VER_CODE" ] || [ -n "$MAGISK_VER" ]; then
    _active_root="magisk"
  elif pidof ksud >/dev/null 2>&1; then
    _active_root="ksu"
  elif pidof apd >/dev/null 2>&1; then
    _active_root="apatch"
  elif pidof magiskd >/dev/null 2>&1; then
    _active_root="magisk"
  elif [ -d "/data/adb/ksu" ] || [ -f "/data/adb/ksud" ]; then
    _active_root="ksu"
  elif [ -d "/data/adb/ap" ] || [ -f "/data/adb/apd" ]; then
    _active_root="apatch"
  else
    _active_root="magisk"
  fi

  if [ "$_active_root" = "ksu" ]; then
    ksu_pkgs=""
    if command -v pm >/dev/null 2>&1; then
      ksu_pkgs=$(pm list packages 2>/dev/null | grep -iE "kernelsu|ksunext|sukisu|bakasu|resukisu|kowsu|wild|mksu")
    fi
    ksu_ver_str="$KSU_VER"
    [ -z "$ksu_ver_str" ] && [ -x "/data/adb/ksud" ] && ksu_ver_str=$(/data/adb/ksud -V 2>/dev/null | head -n1)
    ksu_info=$(echo "$ksu_ver_str $ksu_pkgs" | tr '[:upper:]' '[:lower:]')
    if echo "$ksu_info" | grep -qiE "sukisu\.nova|sukisu.*nova" || [ -d "/data/data/com.sukisu.nova" ] || [ -d "/data/user/0/com.sukisu.nova" ] || [ -d "/data/user_de/0/com.sukisu.nova" ]; then
      ENV_NAME="SukiSU Nova"
    elif echo "$ksu_info" | grep -qiE "sukisu\.ultra|sukisu.*ultra" || [ -d "/data/data/com.sukisu.ultra" ] || [ -d "/data/user/0/com.sukisu.ultra" ] || [ -d "/data/user_de/0/com.sukisu.ultra" ]; then
      ENV_NAME="SukiSU Ultra"
    elif echo "$ksu_info" | grep -qiE "resukisu"; then
      ENV_NAME="ReSukiSU"
    elif echo "$ksu_info" | grep -qiE "bakasu"; then
      ENV_NAME="BakaSU"
    elif echo "$ksu_info" | grep -qiE "kowsu"; then
      ENV_NAME="KowSU"
    elif echo "$ksu_info" | grep -qiE "sukisu"; then
      ENV_NAME="SukiSU"
    elif echo "$ksu_info" | grep -qiE "ksunext|kernelsu.*next" || [ -d "/data/data/com.rifsxd.ksunext" ] || [ -d "/data/user/0/com.rifsxd.ksunext" ] || [ -d "/data/user_de/0/com.rifsxd.ksunext" ]; then
      ENV_NAME="KernelSU Next"
    elif echo "$ksu_info" | grep -qiE "wild"; then
      ENV_NAME="Wild KSU"
    elif echo "$ksu_info" | grep -qiE "mksu"; then
      ENV_NAME="MKSU"
    else
      ENV_NAME="KernelSU"
    fi
    ENV_VER="$KSU_VER"
    ENV_VER_CODE="$KSU_VER_CODE"
    IS_KSU=true
  elif [ "$_active_root" = "apatch" ]; then
    ENV_NAME="APatch"
    ENV_VER="$APATCH_VER"
    [ -z "$ENV_VER" ] && [ -x "/data/adb/apd" ] && ENV_VER=$(/data/adb/apd -V 2>/dev/null | head -n1)
    ENV_VER_CODE="$APATCH_VER_CODE"
    IS_APATCH=true
  else
    ENV_NAME="Magisk"
    ENV_VER="$MAGISK_VER"
    ENV_VER_CODE="$MAGISK_VER_CODE"
    IS_MAGISK=true
  fi
}

# Read version dynamically from module.prop to avoid hardcoded version mismatches
MOD_VER=$(grep "^version=" "$MODPATH/module.prop" | cut -d= -f2)
[ -z "$MOD_VER" ] && MOD_VER="unknown"

# ─── Installation Logging ───────────────────────────────────────────
INSTALL_LOG="$MODPATH/install.log"
CURRENT_STAGE="INSTALL"
if [ -f "$MODPATH/log_utils.sh" ]; then
  . "$MODPATH/log_utils.sh"
fi

if ! command -v mod_log >/dev/null 2>&1; then
  mod_log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') [INSTALL] [$2] $3" >> "$INSTALL_LOG" 2>/dev/null
    echo "$(date '+%Y-%m-%d %H:%M:%S') [INSTALL] [$2] $3" >> "$MODPATH/module.log" 2>/dev/null
  }
  mod_log_banner() { echo "=== STAGE: $1 ===" >> "$INSTALL_LOG" 2>/dev/null; }
  mod_log_device_info() { :; }
  mod_log_end() { echo "=== END: $1 ===" >> "$INSTALL_LOG" 2>/dev/null; }
fi

log_inst() {
  mod_log "INSTALL" "INFO" "$1"
}

mod_log_banner "INSTALLATION"
mod_log_device_info

# ── 1. Detect Root Environment & Hardware Diagnostics ──
detect_environment
log_inst "Root Manager: $ENV_NAME ($ENV_VER, code: $ENV_VER_CODE)"

# Carregar diagnóstico preciso de hardware, fabricante e ROM
if [ -f "$MODPATH/device_detect.sh" ]; then
  eval "$(sh "$MODPATH/device_detect.sh" prop 2>/dev/null)"
fi
[ -z "$DETECT_FULL_NAME" ] && DETECT_FULL_NAME="$(getprop ro.product.model 2>/dev/null)"
[ -z "$DETECT_FULL_NAME" ] && DETECT_FULL_NAME="Dispositivo Android"
[ -z "$DETECT_BRAND" ] && DETECT_BRAND="$(getprop ro.product.brand 2>/dev/null)"
[ -z "$DETECT_MANUFACTURER" ] && DETECT_MANUFACTURER="$(getprop ro.product.manufacturer 2>/dev/null)"
[ -z "$DETECT_ANDROID_VER" ] && DETECT_ANDROID_VER="$(getprop ro.build.version.release 2>/dev/null)"
[ -z "$DETECT_API_LEVEL" ] && DETECT_API_LEVEL="$(getprop ro.build.version.sdk 2>/dev/null)"
[ -z "$DETECT_ROM_NAME" ] && DETECT_ROM_NAME="Android Stock / AOSP"
[ -z "$DETECT_ROM_TYPE" ] && DETECT_ROM_TYPE="Stock OEM"
[ -z "$DETECT_ROOT_MGR" ] && DETECT_ROOT_MGR="$ENV_NAME"
[ -z "$DETECT_ROOT_VER" ] && DETECT_ROOT_VER="$ENV_VER"
[ -z "$DETECT_MOUNT_STRAT" ] && DETECT_MOUNT_STRAT="OverlayFS"

# Metamodule Detection
METAMODULE_FOUND=false
DETECTED_META=""
if [ "$IS_KSU" = true ] || [ "$IS_APATCH" = true ]; then
  if [ -d "/data/adb/modules/meta-overlayfs" ] && [ ! -f "/data/adb/modules/meta-overlayfs/disable" ]; then
    METAMODULE_FOUND=true
    DETECTED_META="meta-overlayfs"
  elif [ -d "/data/adb/modules/meta-hybrid_mount" ] && [ ! -f "/data/adb/modules/meta-hybrid_mount/disable" ]; then
    METAMODULE_FOUND=true
    DETECTED_META="meta-hybrid_mount (Hybrid Mount)"
  else
    for meta_dir in /data/adb/modules/*/; do
      if [ -f "${meta_dir}module.prop" ]; then
        if grep -q "metamodule=1" "${meta_dir}module.prop" 2>/dev/null; then
          if [ ! -f "${meta_dir}disable" ]; then
            METAMODULE_FOUND=true
            DETECTED_META=$(grep "^name=" "${meta_dir}module.prop" 2>/dev/null | cut -d= -f2)
            break
          fi
        fi
      fi
    done
  fi
fi

# Detect Android version for sound path strategy
if [ -z "$API" ]; then
  API=$(getprop ro.build.version.sdk 2>/dev/null)
fi
[ -z "$API" ] && API=0
ANDROID_VER=$(getprop ro.build.version.release 2>/dev/null)

# ─── Robust OEM/Manufacturer Detection ──────────────────────────────
# Detect manufacturer/ROM using MULTIPLE sources to handle custom ROMs
# that strip or rename standard properties.

MANUFACTURER=$(getprop ro.product.manufacturer 2>/dev/null | tr '[:upper:]' '[:lower:]')
BRAND=$(getprop ro.product.brand 2>/dev/null | tr '[:upper:]' '[:lower:]')
FINGERPRINT=$(getprop ro.build.fingerprint 2>/dev/null | tr '[:upper:]' '[:lower:]')
BUILD_DISPLAY=$(getprop ro.build.display.id 2>/dev/null | tr '[:upper:]' '[:lower:]')
BUILD_DISPLAY_RAW=$(getprop ro.build.display.id 2>/dev/null)
MOD_VER_PROP=$(getprop ro.modversion 2>/dev/null)
BOARD=$(getprop ro.board.platform 2>/dev/null | tr '[:upper:]' '[:lower:]')

# ROM-specific properties
ONEUI_VER=$(getprop ro.build.version.oneui 2>/dev/null)
MIUI_VER=$(getprop ro.miui.ui.version.name 2>/dev/null)
HYPEROS_VER=$(getprop ro.mi.os.version.name 2>/dev/null)
OPPO_ROM=$(getprop ro.oplus.image.my_manifest 2>/dev/null)
LG_ROM=$(getprop ro.lge.build.target_operator 2>/dev/null)
EMUI_VER=$(getprop ro.build.version.emui 2>/dev/null)
MAGIC_UI=$(getprop ro.build.version.magic 2>/dev/null)
NOTHING_VER=$(getprop ro.nothing.build.os.version 2>/dev/null)
VIVO_VER=$(getprop ro.vivo.os.version 2>/dev/null)
FUNTOUCH_VER=$(getprop ro.vivo.product.release 2>/dev/null)
SONY_VER=$(getprop ro.sony.ircc.model 2>/dev/null)
ASUS_VER=$(getprop ro.asus.ui.version 2>/dev/null)
TRANSSION_VER=$(getprop ro.oem.key1 2>/dev/null)
HIOS_VER=$(getprop ro.os.version.release 2>/dev/null)
HONOR_OS=$(getprop ro.honor.build.os 2>/dev/null)
NOKIA_HMD=$(getprop ro.hmd.version 2>/dev/null)

# Composite detection flags
IS_SAMSUNG=false
IS_XIAOMI=false
IS_OPPO=false
IS_LG=false
IS_HTC=false
IS_HUAWEI=false
IS_HONOR=false
IS_NOTHING=false
IS_VIVO=false
IS_MOTOROLA=false
IS_GOOGLE=false
IS_SONY=false
IS_ASUS=false
IS_LENOVO=false
IS_ZTE=false
IS_TRANSSION=false
IS_NOKIA=false
IS_MEIZU=false
IS_TCL=false
IS_FAIRPHONE=false

# ── Detect Custom AOSP ROMs (crDroid, LineageOS, Axion OS, Evolution X, PixelOS, etc.) ──
# Multi-layered inspection across:
#   1. System properties (getprop)
#   2. build.prop files on disk (bypasses SELinux property context restrictions)
#   3. ROM-specific priv-app / app packages on filesystem
#   4. Android Package Manager (pm list packages)
#   5. Hardware vs Framework absence (fallback)
IS_CUSTOM_AOSP=false
AOSP_ROM_NAME=""
if [ "$DETECT_ROM_TYPE" = "Custom AOSP" ]; then
  IS_CUSTOM_AOSP=true
  AOSP_ROM_NAME="$DETECT_ROM_NAME"
fi

# Layer 1: System Properties via getprop
CRDROID_VER=$(getprop ro.crdroid.display.version 2>/dev/null)
[ -z "$CRDROID_VER" ] && CRDROID_VER=$(getprop ro.crdroid.version 2>/dev/null)
[ -z "$CRDROID_VER" ] && CRDROID_VER=$(getprop ro.crdroid.build.version 2>/dev/null)
[ -z "$CRDROID_VER" ] && CRDROID_VER=$(getprop ro.cr.version 2>/dev/null)
CRDROID_VER="${CRDROID_VER#v}"
CRDROID_VER="${CRDROID_VER#V}"

AXION_VER=$(getprop ro.axion.display.version 2>/dev/null)
[ -z "$AXION_VER" ] && AXION_VER=$(getprop ro.axion.version 2>/dev/null)
AXION_VER="${AXION_VER#v}"
AXION_VER="${AXION_VER#V}"

LINEAGE_VER=$(getprop ro.lineage.display.version 2>/dev/null)
[ -z "$LINEAGE_VER" ] && LINEAGE_VER=$(getprop ro.lineage.version 2>/dev/null)
[ -z "$LINEAGE_VER" ] && LINEAGE_VER=$(getprop ro.lineage.build.version 2>/dev/null)
LINEAGE_VER="${LINEAGE_VER#v}"
LINEAGE_VER="${LINEAGE_VER#V}"

EVO_VER=$(getprop ro.evolution.display.version 2>/dev/null)
[ -z "$EVO_VER" ] && EVO_VER=$(getprop ro.evolution.version 2>/dev/null)
EVO_VER="${EVO_VER#v}"
EVO_VER="${EVO_VER#V}"

PIXELOS_VER=$(getprop ro.pixelos.version 2>/dev/null)
RISING_VER=$(getprop ro.rising.version 2>/dev/null)
MATRIXX_VER=$(getprop ro.matrixx.version 2>/dev/null)
DERP_VER=$(getprop ro.derpfest.version 2>/dev/null)
[ -z "$DERP_VER" ] && DERP_VER=$(getprop ro.derp.version 2>/dev/null)
AOSPA_VER=$(getprop ro.aospa.version 2>/dev/null)
ARROW_VER=$(getprop ro.arrow.version 2>/dev/null)
HAVOC_VER=$(getprop ro.havoc.version 2>/dev/null)
SPARK_VER=$(getprop ro.spark.version 2>/dev/null)
CALYX_VER=$(getprop ro.calyxos.version 2>/dev/null)
GRAPHENE_VER=$(getprop ro.grapheneos.version 2>/dev/null)
AOSP_VERSION=$(getprop ro.rom.version 2>/dev/null)

BUILD_PROP_FILES="/system/build.prop /system/etc/build.prop /system_ext/build.prop /system_ext/etc/build.prop /product/build.prop /product/etc/build.prop /vendor/build.prop /odm/etc/build.prop /system/system/build.prop"

# Custom AOSP fallback detection (runs only if not already detected by device_detect.sh)
if [ "$IS_CUSTOM_AOSP" = false ]; then

# Match Layer 1 (getprop)
if [ -n "$CRDROID_VER" ] || [ -n "$(getprop ro.crdroid.device 2>/dev/null)" ] || echo "$MOD_VER_PROP $BUILD_DISPLAY" | grep -qi "crdroid"; then
  IS_CUSTOM_AOSP=true
  AOSP_ROM_NAME="crDroid${CRDROID_VER:+ (v$CRDROID_VER)}"
elif [ -n "$LINEAGE_VER" ] || echo "$MOD_VER_PROP $BUILD_DISPLAY" | grep -qi "lineage"; then
  IS_CUSTOM_AOSP=true
  AOSP_ROM_NAME="LineageOS${LINEAGE_VER:+ (v$LINEAGE_VER)}"
elif [ -n "$AXION_VER" ] || echo "$MOD_VER_PROP $BUILD_DISPLAY" | grep -qi "axion"; then
  IS_CUSTOM_AOSP=true
  AOSP_ROM_NAME="Axion OS${AXION_VER:+ (v$AXION_VER)}"
elif [ -n "$EVO_VER" ] || echo "$MOD_VER_PROP $BUILD_DISPLAY" | grep -qi "evolution"; then
  IS_CUSTOM_AOSP=true
  AOSP_ROM_NAME="Evolution X${EVO_VER:+ (v$EVO_VER)}"
elif [ -n "$PIXELOS_VER" ] || echo "$MOD_VER_PROP $BUILD_DISPLAY" | grep -qi "pixelos"; then
  IS_CUSTOM_AOSP=true
  AOSP_ROM_NAME="PixelOS"
elif [ -n "$RISING_VER" ] || echo "$MOD_VER_PROP $BUILD_DISPLAY" | grep -qi "rising"; then
  IS_CUSTOM_AOSP=true
  AOSP_ROM_NAME="RisingOS"
elif [ -n "$MATRIXX_VER" ] || echo "$MOD_VER_PROP $BUILD_DISPLAY" | grep -qi "matrixx"; then
  IS_CUSTOM_AOSP=true
  AOSP_ROM_NAME="Project Matrixx"
elif [ -n "$DERP_VER" ] || echo "$MOD_VER_PROP $BUILD_DISPLAY" | grep -qi "derp"; then
  IS_CUSTOM_AOSP=true
  AOSP_ROM_NAME="DerpFest"
elif [ -n "$AOSPA_VER" ] || echo "$MOD_VER_PROP $BUILD_DISPLAY" | grep -qi "aospa"; then
  IS_CUSTOM_AOSP=true
  AOSP_ROM_NAME="Paranoid Android (AOSPA)"
elif [ -n "$ARROW_VER" ] || echo "$MOD_VER_PROP $BUILD_DISPLAY" | grep -qi "arrow"; then
  IS_CUSTOM_AOSP=true
  AOSP_ROM_NAME="ArrowOS"
elif [ -n "$HAVOC_VER" ] || echo "$MOD_VER_PROP $BUILD_DISPLAY" | grep -qi "havoc"; then
  IS_CUSTOM_AOSP=true
  AOSP_ROM_NAME="Havoc-OS"
elif [ -n "$SPARK_VER" ] || echo "$MOD_VER_PROP $BUILD_DISPLAY" | grep -qi "spark"; then
  IS_CUSTOM_AOSP=true
  AOSP_ROM_NAME="SparkOS"
elif [ -n "$CALYX_VER" ] || echo "$MOD_VER_PROP $BUILD_DISPLAY" | grep -qi "calyx"; then
  IS_CUSTOM_AOSP=true
  AOSP_ROM_NAME="CalyxOS"
elif [ -n "$GRAPHENE_VER" ] || echo "$MOD_VER_PROP $BUILD_DISPLAY" | grep -qi "graphene"; then
  IS_CUSTOM_AOSP=true
  AOSP_ROM_NAME="GrapheneOS"
fi

# Layer 2: build.prop direct file search (if getprop was filtered by property_contexts)
if [ -z "$AOSP_ROM_NAME" ]; then
  raw_crd=$(grep -m1 -h -iE "^ro\.crdroid\.(display\.)?version=" $BUILD_PROP_FILES 2>/dev/null | head -n1 | cut -d= -f2)
  if [ -n "$raw_crd" ]; then
    raw_crd="${raw_crd#v}"
    raw_crd="${raw_crd#V}"
    IS_CUSTOM_AOSP=true
    AOSP_ROM_NAME="crDroid (v$raw_crd)"
  elif grep -q -m1 -iE "ro\.crdroid|crdroid" $BUILD_PROP_FILES 2>/dev/null; then
    IS_CUSTOM_AOSP=true
    AOSP_ROM_NAME="crDroid"
  fi

  if [ -z "$AOSP_ROM_NAME" ]; then
    raw_lin=$(grep -m1 -h -iE "^ro\.lineage\.(display\.)?version=" $BUILD_PROP_FILES 2>/dev/null | head -n1 | cut -d= -f2)
    if [ -n "$raw_lin" ]; then
      raw_lin="${raw_lin#v}"
      raw_lin="${raw_lin#V}"
      IS_CUSTOM_AOSP=true
      AOSP_ROM_NAME="LineageOS (v$raw_lin)"
    elif grep -q -m1 -i "lineage" $BUILD_PROP_FILES 2>/dev/null; then
      IS_CUSTOM_AOSP=true
      AOSP_ROM_NAME="LineageOS"
    fi
  fi

  if [ -z "$AOSP_ROM_NAME" ]; then
    raw_axi=$(grep -m1 -h -iE "^ro\.axion\.(display\.)?version=" $BUILD_PROP_FILES 2>/dev/null | head -n1 | cut -d= -f2)
    if [ -n "$raw_axi" ]; then
      raw_axi="${raw_axi#v}"
      raw_axi="${raw_axi#V}"
      IS_CUSTOM_AOSP=true
      AOSP_ROM_NAME="Axion OS (v$raw_axi)"
    elif grep -q -m1 -i "axion" $BUILD_PROP_FILES 2>/dev/null; then
      IS_CUSTOM_AOSP=true
      AOSP_ROM_NAME="Axion OS"
    fi
  fi

  if [ -z "$AOSP_ROM_NAME" ]; then
    raw_evo=$(grep -m1 -h -iE "^ro\.evolution\.(display\.)?version=" $BUILD_PROP_FILES 2>/dev/null | head -n1 | cut -d= -f2)
    if [ -n "$raw_evo" ]; then
      raw_evo="${raw_evo#v}"
      raw_evo="${raw_evo#V}"
      IS_CUSTOM_AOSP=true
      AOSP_ROM_NAME="Evolution X (v$raw_evo)"
    elif grep -q -m1 -i "evolution" $BUILD_PROP_FILES 2>/dev/null; then
      IS_CUSTOM_AOSP=true
      AOSP_ROM_NAME="Evolution X"
    fi
  fi
fi

# Layer 3: Filesystem package / priv-app directory inspection
if [ -z "$AOSP_ROM_NAME" ]; then
  for p in /system /system_ext /product /system/system_ext /system/product; do
    if [ -d "$p/priv-app/crDroidSettings" ] || [ -d "$p/app/crDroidSettings" ] || [ -d "$p/priv-app/crDroid" ] || [ -d "$p/priv-app/crDroidParts" ] || [ -f "$p/etc/permissions/org.crdroid.xml" ]; then
      IS_CUSTOM_AOSP=true
      AOSP_ROM_NAME="crDroid"
      break
    elif [ -d "$p/priv-app/LineageParts" ] || [ -d "$p/priv-app/LineageSettings" ] || [ -f "$p/etc/permissions/org.lineageos.xml" ]; then
      IS_CUSTOM_AOSP=true
      AOSP_ROM_NAME="LineageOS"
      break
    elif [ -d "$p/priv-app/AxionSettings" ] || [ -d "$p/priv-app/AxionParts" ] || [ -f "$p/etc/permissions/org.axion.xml" ]; then
      IS_CUSTOM_AOSP=true
      AOSP_ROM_NAME="Axion OS"
      break
    elif [ -d "$p/priv-app/Evolver" ] || [ -d "$p/priv-app/EvolutionSettings" ]; then
      IS_CUSTOM_AOSP=true
      AOSP_ROM_NAME="Evolution X"
      break
    fi
  done
fi

# Layer 4: Android Package Manager (pm list packages)
if [ -z "$AOSP_ROM_NAME" ]; then
  all_pkgs=$(pm list packages 2>/dev/null)
  if echo "$all_pkgs" | grep -qiE "org\.crdroid|com\.crdroid"; then
    IS_CUSTOM_AOSP=true
    AOSP_ROM_NAME="crDroid"
  elif echo "$all_pkgs" | grep -qiE "org\.lineageos"; then
    IS_CUSTOM_AOSP=true
    AOSP_ROM_NAME="LineageOS"
  elif echo "$all_pkgs" | grep -qiE "org\.axion"; then
    IS_CUSTOM_AOSP=true
    AOSP_ROM_NAME="Axion OS"
  elif echo "$all_pkgs" | grep -qiE "com\.evolution|org\.evolution"; then
    IS_CUSTOM_AOSP=true
    AOSP_ROM_NAME="Evolution X"
  elif echo "$all_pkgs" | grep -qiE "org\.pixelos"; then
    IS_CUSTOM_AOSP=true
    AOSP_ROM_NAME="PixelOS"
  elif echo "$all_pkgs" | grep -qiE "org\.derpfest"; then
    IS_CUSTOM_AOSP=true
    AOSP_ROM_NAME="DerpFest"
  elif echo "$all_pkgs" | grep -qiE "org\.rising"; then
    IS_CUSTOM_AOSP=true
    AOSP_ROM_NAME="RisingOS"
  elif echo "$all_pkgs" | grep -qiE "org\.matrixx"; then
    IS_CUSTOM_AOSP=true
    AOSP_ROM_NAME="Project Matrixx"
  fi
fi

# Layer 5: Fallbacks for Generic / Pure AOSP builds
if [ -z "$AOSP_ROM_NAME" ]; then
  if [ -n "$AOSP_VERSION" ]; then
    IS_CUSTOM_AOSP=true
    AOSP_ROM_NAME="Custom AOSP (v$AOSP_VERSION)"
  elif echo "$BUILD_DISPLAY" | grep -qiE "aosp|vanilla|resurrection"; then
    IS_CUSTOM_AOSP=true
    AOSP_ROM_NAME="AOSP Vanilla"
  elif [ "$MANUFACTURER" = "xiaomi" ] || [ "$BRAND" = "xiaomi" ] || [ "$BRAND" = "poco" ] || [ "$BRAND" = "redmi" ]; then
    if [ -z "$MIUI_VER" ] && [ -z "$HYPEROS_VER" ] && [ ! -d "/system/priv-app/MiuiSystemUI" ] && [ ! -d "/product/priv-app/MiuiSystemUI" ]; then
      IS_CUSTOM_AOSP=true
      AOSP_ROM_NAME="AOSP Custom / Pure AOSP"
    fi
  elif [ "$MANUFACTURER" = "samsung" ] || [ "$BRAND" = "samsung" ]; then
    if [ -z "$ONEUI_VER" ] && ! pm list packages 2>/dev/null | grep -q "com.sec.android.app"; then
      IS_CUSTOM_AOSP=true
      AOSP_ROM_NAME="AOSP Custom / Pure AOSP"
    fi
  fi
fi

fi # end if [ "$IS_CUSTOM_AOSP" = false ]

[ -z "$AOSP_ROM_NAME" ] && [ "$IS_CUSTOM_AOSP" = true ] && AOSP_ROM_NAME="AOSP Custom"

# Samsung detection — only if genuinely OneUI and NOT an AOSP custom ROM
if [ "$IS_CUSTOM_AOSP" = false ]; then
  if [ -n "$ONEUI_VER" ]; then
    IS_SAMSUNG=true
  elif [ "$MANUFACTURER" = "samsung" ] || [ "$BRAND" = "samsung" ]; then
    if pm list packages 2>/dev/null | grep -q "com.sec.android.app"; then
      IS_SAMSUNG=true
    fi
  fi
fi

# Xiaomi/MIUI/HyperOS detection — ONLY if genuinely MIUI/HyperOS, NEVER for AOSP ROMs on Xiaomi!
if [ "$IS_CUSTOM_AOSP" = false ]; then
  if [ -n "$MIUI_VER" ] || [ -n "$HYPEROS_VER" ]; then
    IS_XIAOMI=true
  elif [ -f "/system/etc/device_features" ] || [ -d "/system/priv-app/MiuiSystemUI" ] || [ -d "/product/priv-app/MiuiSystemUI" ]; then
    IS_XIAOMI=true
  fi
fi

# OPPO/OnePlus/Realme detection — only if NOT Custom AOSP
if [ "$IS_CUSTOM_AOSP" = false ]; then
  if [ -n "$OPPO_ROM" ]; then
    IS_OPPO=true
  elif [ "$MANUFACTURER" = "oppo" ] || [ "$BRAND" = "oneplus" ] || [ "$BRAND" = "realme" ]; then
    IS_OPPO=true
  elif [ "$MANUFACTURER" = "oplus" ]; then
    IS_OPPO=true
  fi
fi

# LG detection — only if NOT Custom AOSP
if [ "$IS_CUSTOM_AOSP" = false ]; then
  if [ -n "$LG_ROM" ]; then
    IS_LG=true
  elif [ "$MANUFACTURER" = "lge" ] || [ "$MANUFACTURER" = "lg" ]; then
    IS_LG=true
  fi
fi

# Huawei detection (now separate from Honor) — only if NOT Custom AOSP
if [ "$IS_CUSTOM_AOSP" = false ]; then
  if [ -n "$EMUI_VER" ] || [ -n "$MAGIC_UI" ]; then
    if [ "$BRAND" = "honor" ] || [ -n "$HONOR_OS" ]; then
      IS_HONOR=true
    else
      IS_HUAWEI=true
    fi
  elif [ "$MANUFACTURER" = "huawei" ] || [ "$BRAND" = "huawei" ]; then
    IS_HUAWEI=true
  fi
fi

# Honor detection (independent since 2021) — only if NOT Custom AOSP
if [ "$IS_CUSTOM_AOSP" = false ]; then
  if [ -n "$HONOR_OS" ]; then
    IS_HONOR=true
  elif [ "$MANUFACTURER" = "honor" ] || [ "$BRAND" = "honor" ]; then
    IS_HONOR=true
  fi
fi

# Nothing Phone detection — only if NOT Custom AOSP
if [ "$IS_CUSTOM_AOSP" = false ]; then
  if [ -n "$NOTHING_VER" ]; then
    IS_NOTHING=true
  elif [ "$MANUFACTURER" = "nothing" ] || [ "$BRAND" = "nothing" ]; then
    IS_NOTHING=true
  fi
fi

# Vivo/iQOO detection — only if NOT Custom AOSP
if [ "$IS_CUSTOM_AOSP" = false ]; then
  if [ -n "$VIVO_VER" ] || [ -n "$FUNTOUCH_VER" ]; then
    IS_VIVO=true
  elif [ "$MANUFACTURER" = "vivo" ] || [ "$BRAND" = "vivo" ] || [ "$BRAND" = "iqoo" ]; then
    IS_VIVO=true
  fi
fi

# Motorola detection — only if NOT Custom AOSP
if [ "$IS_CUSTOM_AOSP" = false ]; then
  if [ "$MANUFACTURER" = "motorola" ] || [ "$BRAND" = "motorola" ]; then
    IS_MOTOROLA=true
  fi
fi

# Google/Pixel detection
if [ "$MANUFACTURER" = "google" ] || [ "$BRAND" = "google" ]; then
  IS_GOOGLE=true
elif echo "$FINGERPRINT" | grep -q "google"; then
  IS_GOOGLE=true
fi

# Sony/Xperia detection — only if NOT Custom AOSP
if [ "$IS_CUSTOM_AOSP" = false ]; then
  if [ -n "$SONY_VER" ]; then
    IS_SONY=true
  elif [ "$MANUFACTURER" = "sony" ] || [ "$BRAND" = "sony" ]; then
    IS_SONY=true
  elif echo "$FINGERPRINT" | grep -q "sony"; then
    IS_SONY=true
  fi
fi

# ASUS/ROG detection — only if NOT Custom AOSP
if [ "$IS_CUSTOM_AOSP" = false ]; then
  if [ -n "$ASUS_VER" ]; then
    IS_ASUS=true
  elif [ "$MANUFACTURER" = "asus" ] || [ "$BRAND" = "asus" ]; then
    IS_ASUS=true
  fi
fi

# Lenovo detection — only if NOT Custom AOSP
if [ "$IS_CUSTOM_AOSP" = false ]; then
  if [ "$MANUFACTURER" = "lenovo" ] || [ "$BRAND" = "lenovo" ]; then
    IS_LENOVO=true
  fi
fi

# ZTE/Nubia detection — only if NOT Custom AOSP
if [ "$IS_CUSTOM_AOSP" = false ]; then
  if [ "$MANUFACTURER" = "zte" ] || [ "$BRAND" = "zte" ] || [ "$BRAND" = "nubia" ] || [ "$MANUFACTURER" = "nubia" ]; then
    IS_ZTE=true
  fi
fi

# Tecno/Infinix/Itel (Transsion Holdings) detection — only if NOT Custom AOSP
if [ "$IS_CUSTOM_AOSP" = false ]; then
  if [ -n "$TRANSSION_VER" ] || [ -n "$HIOS_VER" ]; then
    IS_TRANSSION=true
  fi
  if [ "$MANUFACTURER" = "tecno" ] || [ "$BRAND" = "tecno" ] || \
     [ "$MANUFACTURER" = "infinix" ] || [ "$BRAND" = "infinix" ] || \
     [ "$MANUFACTURER" = "itel" ] || [ "$BRAND" = "itel" ]; then
    IS_TRANSSION=true
  fi
fi

# Nokia/HMD Global detection — only if NOT Custom AOSP
if [ "$IS_CUSTOM_AOSP" = false ]; then
  if [ -n "$NOKIA_HMD" ]; then
    IS_NOKIA=true
  elif [ "$MANUFACTURER" = "hmd global" ] || [ "$MANUFACTURER" = "nokia" ] || [ "$BRAND" = "nokia" ]; then
    IS_NOKIA=true
  fi
fi

# Meizu detection — only if NOT Custom AOSP
if [ "$IS_CUSTOM_AOSP" = false ]; then
  if echo "$BUILD_DISPLAY" | grep -qi "flyme"; then
    IS_MEIZU=true
  elif [ "$MANUFACTURER" = "meizu" ] || [ "$BRAND" = "meizu" ]; then
    IS_MEIZU=true
  fi
fi

# TCL/Alcatel detection — only if NOT Custom AOSP
if [ "$IS_CUSTOM_AOSP" = false ]; then
  if [ "$MANUFACTURER" = "tcl" ] || [ "$BRAND" = "tcl" ] || \
     [ "$MANUFACTURER" = "alcatel" ] || [ "$BRAND" = "alcatel" ]; then
    IS_TCL=true
  fi
fi

# Fairphone detection — only if NOT Custom AOSP
if [ "$IS_CUSTOM_AOSP" = false ]; then
  if [ "$MANUFACTURER" = "fairphone" ] || [ "$BRAND" = "fairphone" ]; then
    IS_FAIRPHONE=true
  fi
fi

# HTC detection — only if NOT Custom AOSP
if [ "$IS_CUSTOM_AOSP" = false ]; then
  if [ "$MANUFACTURER" = "htc" ] || [ "$BRAND" = "htc" ]; then
    IS_HTC=true
  fi
fi

[ "$IS_CUSTOM_AOSP" = true ] && log_inst "Detected: [✓] Custom AOSP ROM detected: $AOSP_ROM_NAME"
[ "$IS_SAMSUNG" = true ] && log_inst "Detected: [✓] Samsung/OneUI detected"
[ "$IS_XIAOMI" = true ] && log_inst "Detected: [✓] Xiaomi/MIUI/HyperOS detected"
[ "$IS_OPPO" = true ] && log_inst "Detected: [✓] OPPO/OnePlus/Realme detected"
[ "$IS_LG" = true ] && log_inst "Detected: [✓] LG detected"
[ "$IS_HTC" = true ] && log_inst "Detected: [✓] HTC detected"
[ "$IS_HUAWEI" = true ] && log_inst "Detected: [✓] Huawei/EMUI detected"
[ "$IS_HONOR" = true ] && log_inst "Detected: [✓] Honor/MagicOS detected"
[ "$IS_NOTHING" = true ] && log_inst "Detected: [✓] Nothing Phone detected"
[ "$IS_VIVO" = true ] && log_inst "Detected: [✓] Vivo/iQOO detected"
[ "$IS_MOTOROLA" = true ] && log_inst "Detected: [✓] Motorola detected"
[ "$IS_GOOGLE" = true ] && log_inst "Detected: [✓] Google/Pixel detected"
[ "$IS_SONY" = true ] && log_inst "Detected: [✓] Sony/Xperia detected"
[ "$IS_ASUS" = true ] && log_inst "Detected: [✓] ASUS/ROG detected"
[ "$IS_LENOVO" = true ] && log_inst "Detected: [✓] Lenovo detected"
[ "$IS_ZTE" = true ] && log_inst "Detected: [✓] ZTE/Nubia detected"
[ "$IS_TRANSSION" = true ] && log_inst "Detected: [✓] Tecno/Infinix/Itel detected"
[ "$IS_NOKIA" = true ] && log_inst "Detected: [✓] Nokia/HMD detected"
[ "$IS_MEIZU" = true ] && log_inst "Detected: [✓] Meizu/Flyme detected"
[ "$IS_TCL" = true ] && log_inst "Detected: [✓] TCL/Alcatel detected"
[ "$IS_FAIRPHONE" = true ] && log_inst "Detected: [✓] Fairphone detected"

# ── Xiaomi HyperOS: Detecção de DisableMiFontOverlay ──
# O HyperOS tem um serviço proprietário (MiFontOverlay) que opera no nível
# do Zygote e FORÇA fontes originais em memória, ignorando substituições no
# filesystem. Sem desabilitar esse serviço, emojis iOS NÃO serão exibidos.
# O módulo DisableMiFontOverlay (por YuKongA) intercepta e desabilita esse mecanismo.
if [ "$IS_XIAOMI" = true ]; then
  MIFONT_OVERLAY_DISABLED=false

  # Verificar se DisableMiFontOverlay está instalado e ativo
  if [ -d "/data/adb/modules/DisableMiFontOverlay" ] && [ ! -f "/data/adb/modules/DisableMiFontOverlay/disable" ]; then
    MIFONT_OVERLAY_DISABLED=true
  fi

  # Verificar variantes de nome (caso o módulo tenha nome diferente)
  if [ "$MIFONT_OVERLAY_DISABLED" = false ]; then
    for mifont_dir in /data/adb/modules/*/; do
      if [ -f "${mifont_dir}module.prop" ] && [ ! -f "${mifont_dir}disable" ]; then
        if grep -qiE "DisableMiFontOverlay|MiFontOverlay|disable.*mi.*font.*overlay" "${mifont_dir}module.prop" 2>/dev/null; then
          MIFONT_OVERLAY_DISABLED=true
          mifont_name=$(grep "^name=" "${mifont_dir}module.prop" 2>/dev/null | cut -d= -f2)
          break
        fi
      fi
    done
  fi

  if [ "$MIFONT_OVERLAY_DISABLED" = false ]; then
    log_inst "WARNING: DisableMiFontOverlay not found — system-wide emoji replacement may not work on HyperOS"
  else
    log_inst "DisableMiFontOverlay companion detected; runtime Zygisk status cannot be verified by this installer"
  fi
fi

# ── Detecção de gbl_root_canoe / Fake Locked Bootloader ──
# gbl_root_canoe é uma ferramenta EDK2 para Snapdragon 8 Gen5/Elite que
# simula bootloader travado via exploit no ABL/GBL da Qualcomm. Isso pode
# afetar como OverlayFS monta os arquivos do módulo.
IS_CANOE=false
CANOE_REASONS=""

# Método 1: Verificar partição efisp (específica do canoe)
for efisp_path in \
  /dev/block/by-name/efisp \
  /dev/block/bootdevice/by-name/efisp \
  /dev/block/platform/soc/*/by-name/efisp; do
  if [ -e "$efisp_path" ]; then
    IS_CANOE=true
    CANOE_REASONS="efisp partition"
    break
  fi
done

# Método 2: Verificar módulo canoe instalado
for canoe_dir in /data/adb/modules/gbl_root_canoe /data/adb/modules/canoe /data/adb/modules/*canoe*; do
  if [ -d "$canoe_dir" ] 2>/dev/null; then
    IS_CANOE=true
    CANOE_REASONS="${CANOE_REASONS:+$CANOE_REASONS; }canoe module dir"
    break
  fi
done

# Método 3: Boot state heuristic (DIAGNOSTIC ONLY — not used for IS_CANOE)
# green + root is normal on KernelSU NEXT which preserves verified boot chain.
# Only log this for diagnostics, do NOT set IS_CANOE — causes false positives
# on AOSP ROMs with KernelSU NEXT (e.g., POCO X6 Pro).
if [ "$IS_CANOE" = false ]; then
  VERIFIED_STATE=$(getprop ro.boot.verifiedbootstate 2>/dev/null)
  FLASH_LOCKED=$(getprop ro.boot.flash.locked 2>/dev/null)
  if [ "$VERIFIED_STATE" = "green" ] && { [ "$IS_KSU" = true ] || [ "$IS_MAGISK" = true ] || [ "$IS_APATCH" = true ]; }; then
    log_inst "NOTE: green boot state + root detected (normal for KernelSU NEXT, NOT necessarily canoe)"
  fi
fi

if [ "$IS_CANOE" = true ]; then
  log_inst "CANOE environment detected: $CANOE_REASONS"

  # Verificar suporte a OverlayFS no kernel
  OVERLAYFS_SUPPORTED=false
  if grep -q "overlay" /proc/filesystems 2>/dev/null; then
    OVERLAYFS_SUPPORTED=true
  else
    log_inst "WARNING: Kernel lacks CONFIG_OVERLAY_FS — module may not work"
  fi

  # Verificar metamodule (necessário para KSU com canoe)
  if [ "$IS_KSU" = true ] && [ "$METAMODULE_FOUND" = false ]; then
    log_inst "WARNING: canoe + KSU without metamodule — module likely won't work"
    sleep 2
  fi
fi

# ══════════════════════════════════════════════════════════════════════
# [1/5] DIAGNÓSTICO DO DISPOSITIVO & AMBIENTE
# ══════════════════════════════════════════════════════════════════════
ui_print " "
ui_print "══════════════════════════════════════════════"
ui_print "         SOUND & EMOJI IOS — ${MOD_VER}       "
ui_print "             by SentinelData                  "
ui_print "══════════════════════════════════════════════"
ui_print " "
ui_print "[1/5] Device & Environment Diagnostics"
ui_print "  • Device       : ${DETECT_FULL_NAME}"
ui_print "  • System       : ${DETECT_ROM_NAME} (Android ${DETECT_ANDROID_VER}, API ${DETECT_API_LEVEL})"
ui_print "  • Manufacturer : ${DETECT_BRAND} (Hardware: ${DETECT_MANUFACTURER})"
ui_print "  • Root Manager : ${DETECT_ROOT_MGR} ${DETECT_ROOT_VER} (${DETECT_MOUNT_STRAT})"

if [ "$IS_KSU" = true ] || [ "$IS_APATCH" = true ]; then
  if [ "$METAMODULE_FOUND" = true ]; then
    ui_print "  • Metamodule   : Detected (${DETECTED_META})"
    log_inst "Metamodule found: $DETECTED_META"
  elif [ "$IS_KSU" = true ]; then
    # KernelSU v3+ / KSU Next 20000+ requires a metamodule for system mounting
    if [ "${KSU_VER_CODE:-0}" -ge 20000 ] 2>/dev/null || [ -z "$KSU_VER_CODE" ]; then
      ui_print "  ! WARNING: Metamodule not detected in KernelSU!"
      ui_print "    (Install meta-overlayfs / meta-hybrid_mount before rebooting)"
      log_inst "WARNING: Metamodule not found for KernelSU"
    else
      ui_print "  • Mount Engine : KernelSU built-in OverlayFS"
      log_inst "Using KernelSU legacy built-in OverlayFS (KSU_VER_CODE=$KSU_VER_CODE)"
    fi
  else
    ui_print "  • Mount Engine : APatch built-in OverlayFS"
    log_inst "APatch detected without metamodule — using built-in OverlayFS"
  fi
fi

if [ "$IS_XIAOMI" = true ]; then
  if [ "$MIFONT_OVERLAY_DISABLED" = true ]; then
    ui_print "  • HyperOS      : DisableMiFontOverlay companion detected"
    ui_print "    (Enable Zygisk/ZygiskNext; installer cannot verify runtime status)"
    log_inst "HyperOS: DisableMiFontOverlay companion detected; runtime status unverified"
  else
    ui_print "  ! WARNING HyperOS: system-wide iOS emojis may not work"
    ui_print "    Install DisableMiFontOverlay and enable Zygisk/ZygiskNext"
    log_inst "WARNING: DisableMiFontOverlay not found on HyperOS"
  fi
fi

if [ "$IS_CANOE" = true ]; then
  ui_print "  • Bootloader   : gbl_root_canoe detected"
  log_inst "CANOE environment detected: $CANOE_REASONS"
fi

# ══════════════════════════════════════════════════════════════════════
# [2/5] IOS AUDIO CONFIGURATION
# ══════════════════════════════════════════════════════════════════════
ui_print " "
ui_print "[2/5] iOS Audio Configuration"

# ─── Universal Audio Path Detection ─────────────────────────────────
# Detect ALL possible audio base paths on the device. Different OEMs
# and custom ROMs place audio files in different partitions:
#   - /system/product/media/audio  (AOSP Android 12+, most ROMs)
#   - /product/media/audio         (separate product partition)
#   - /system_ext/media/audio      (system extension partition)
#   - /vendor/media/audio          (vendor/OEM partition)
#   - /odm/media/audio             (ODM partition)
#   - /system/media/audio          (legacy AOSP path)
#   - /omc/media/audio             (Samsung CSC)
#   - /system/omc/media/audio      (Samsung CSC alt)
#   - /system/prism/media/audio    (Samsung regional)

SYSTEM_AUDIO_PATHS=""
SYSTEM_AUDIO_COUNT=0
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
  if [ -d "$candidate" ]; then
    SYSTEM_AUDIO_PATHS="$SYSTEM_AUDIO_PATHS $candidate"
    SYSTEM_AUDIO_COUNT=$((SYSTEM_AUDIO_COUNT + 1))
    log_inst "Audio path detected on device: $candidate"
  fi
done

if [ "$SYSTEM_AUDIO_COUNT" -eq 0 ]; then
  log_inst "No system audio paths found, falling back to AOSP defaults"
  SYSTEM_AUDIO_PATHS="/product/media/audio /system/media/audio /system/product/media/audio"
fi

# ── Set up primary module audio directory ──
# By default, the installer extracts to system/product/media/audio as defined in the ZIP.
SOUND_DIR_PROD="$MODPATH/system/product/media/audio"
SOUND_DIR_LEGACY="$MODPATH/system/media/audio"
SOUND_DIR="$SOUND_DIR_PROD"

# Ensure legacy /system/media/audio mirrors all sounds for AOSP MediaActionSound compatibility
if [ -d "$SOUND_DIR_PROD" ]; then
  mkdir -p "$SOUND_DIR_LEGACY/ui" "$SOUND_DIR_LEGACY/alarms" "$SOUND_DIR_LEGACY/notifications" "$SOUND_DIR_LEGACY/ringtones" 2>/dev/null
  cp -rf "$SOUND_DIR_PROD/"* "$SOUND_DIR_LEGACY/" 2>/dev/null
  log_inst "Mirrored product audio to system audio for framework camera/sound compatibility"
fi

UI_COUNT=$(find "$SOUND_DIR/ui" -type f -name "*.ogg" 2>/dev/null | wc -l)
ui_print "  • Loading Apple sound library (${UI_COUNT} files)..."

# ── Capture & Preserve ROM Original Audio Library ──
# When a user disables an audio category via WebUI, the module restores the ROM's
# authentic original audio file into the overlay. This prevents silence on partitions
# where the ROM has no lowerdir files, avoids OverlayFS whiteout masking, and ensures
# exact stock audio behavior without relying on generic fallbacks.
GLOBAL_ROM_BACKUP="/data/adb/sound_and_emoji_rom_backup"
mkdir -p "$MODPATH/rom_backup/ui" \
         "$MODPATH/rom_backup/alarms" \
         "$MODPATH/rom_backup/notifications" \
         "$MODPATH/rom_backup/ringtones" 2>/dev/null
mkdir -p "$GLOBAL_ROM_BACKUP/ui" \
         "$GLOBAL_ROM_BACKUP/alarms" \
         "$GLOBAL_ROM_BACKUP/notifications" \
         "$GLOBAL_ROM_BACKUP/ringtones" 2>/dev/null

# 1. Sanitize existing global backup: purge any file byte-for-byte identical to iOS master
for bk_sub in ui alarms notifications ringtones; do
  [ ! -d "$GLOBAL_ROM_BACKUP/$bk_sub" ] && continue
  for bk_f in "$GLOBAL_ROM_BACKUP/$bk_sub/"*.ogg; do
    [ ! -f "$bk_f" ] && continue
    fname="${bk_f##*/}"
    if [ -f "$SOUND_DIR_PROD/$bk_sub/$fname" ] && cmp -s "$bk_f" "$SOUND_DIR_PROD/$bk_sub/$fname"; then
      log_inst "Purged contaminated file from ROM backup: $bk_sub/$fname (matches iOS sound)"
      rm -f "$bk_f" 2>/dev/null
    fi
  done
done

# 2. Discover lowerdirs from OverlayFS to access untouched ROM files if overlay is currently active
LOWER_AUDIO_PATHS=""
for mnt_point in /system /product /system_ext; do
  raw_ldirs=$(grep -E "[[:space:]]${mnt_point}[[:space:]]" /proc/mounts 2>/dev/null | grep "lowerdir=" | head -1 | sed -n 's/.*lowerdir=\([^, ]*\).*/\1/p')
  if [ -n "$raw_ldirs" ]; then
    old_ifs="$IFS"; IFS=':'
    for l_sub in $raw_ldirs; do
      case "$l_sub" in
        */data/adb/*|*/magisk/*|*/modules/*) ;;
        *)
          if [ -d "$l_sub/media/audio" ]; then
            LOWER_AUDIO_PATHS="$LOWER_AUDIO_PATHS $l_sub/media/audio"
          fi
          ;;
      esac
    done
    IFS="$old_ifs"
  fi
done

# 3. Capture ROM original audio files from lowerdir, device paths, and /system_root
for rom_cand in $LOWER_AUDIO_PATHS $SYSTEM_AUDIO_PATHS /system_root/system/media/audio /system_root/product/media/audio; do
  [ ! -d "$rom_cand" ] && continue
  for bk_sub in ui alarms notifications ringtones; do
    [ ! -d "$rom_cand/$bk_sub" ] && continue
    for orig_f in "$rom_cand/$bk_sub/"*.ogg; do
      [ ! -f "$orig_f" ] && continue
      fname="${orig_f##*/}"
      [ -f "$GLOBAL_ROM_BACKUP/$bk_sub/$fname" ] && continue
      # Verify: MUST NOT match the iOS sound from our ZIP
      if [ -f "$SOUND_DIR_PROD/$bk_sub/$fname" ] && cmp -s "$orig_f" "$SOUND_DIR_PROD/$bk_sub/$fname"; then
        continue
      fi
      cp -f "$orig_f" "$GLOBAL_ROM_BACKUP/$bk_sub/$fname" 2>/dev/null
      log_inst "Captured ROM original audio: $bk_sub/$fname (from $rom_cand)"
    done
  done
done

# 4. Synchronize global backup into current module package
cp -rf "$GLOBAL_ROM_BACKUP/"* "$MODPATH/rom_backup/" 2>/dev/null
ROM_BACKUP_UI_COUNT=$(find "$MODPATH/rom_backup/ui" -type f -name "*.ogg" 2>/dev/null | wc -l)
log_inst "ROM original audio backup complete ($ROM_BACKUP_UI_COUNT UI files secured)"
ui_print "  • ROM original audio backup ($ROM_BACKUP_UI_COUNT UI files secured)... OK"

OEM_LABEL="AOSP Default"
if [ "$IS_CUSTOM_AOSP" = true ]; then
  OEM_LABEL="AOSP ($AOSP_ROM_NAME)"
elif [ "$IS_SAMSUNG" = true ]; then
  OEM_LABEL="Samsung / One UI"
elif [ "$IS_XIAOMI" = true ]; then
  OEM_LABEL="Xiaomi / HyperOS / MIUI"
elif [ "$IS_OPPO" = true ]; then
  OEM_LABEL="OPPO / OnePlus / Realme (ColorOS)"
elif [ "$IS_MOTOROLA" = true ]; then
  OEM_LABEL="Motorola / HelloUI"
elif [ "$IS_VIVO" = true ]; then
  OEM_LABEL="Vivo / OriginOS / Funtouch"
elif [ "$IS_HONOR" = true ]; then
  OEM_LABEL="Honor / MagicOS"
elif [ "$IS_HUAWEI" = true ]; then
  OEM_LABEL="Huawei / EMUI"
elif [ "$IS_SONY" = true ]; then
  OEM_LABEL="Sony / Xperia"
elif [ "$IS_ASUS" = true ]; then
  OEM_LABEL="ASUS / ROG Phone"
elif [ "$IS_TRANSSION" = true ]; then
  OEM_LABEL="Tecno / Infinix / Itel"
elif [ "$IS_ZTE" = true ]; then
  OEM_LABEL="ZTE / Nubia / RedMagic"
elif [ "$IS_MEIZU" = true ]; then
  OEM_LABEL="Meizu / Flyme"
fi
ui_print "  • Active OEM mapping: ${OEM_LABEL}"

# ── Mapeamento Inteligente de Áudios OEM ──
# UNCONDITIONAL: We always create OEM-named copies based on the detected
# manufacturer. This ensures audio works regardless of which partition
# path the ROM actually reads from. Extra files that the ROM doesn't
# look for are simply ignored — no side effects.

# Helper: create a hardlink/copy of a source audio file with a target name in all module audio trees
link_audio() {
  local target="$1"
  local source="$2"

  for sdir in "$SOUND_DIR_PROD/ui" "$SOUND_DIR_LEGACY/ui"; do
    if [ -f "$sdir/$source" ] && [ ! -f "$sdir/$target" ]; then
      ln "$sdir/$source" "$sdir/$target" 2>/dev/null || \
        cp -f "$sdir/$source" "$sdir/$target" 2>/dev/null
    fi
  done
  log_inst "Audio alias: $source -> $target"
}

# ── Universal AOSP sounds (dock, undock, wireless charging) ──
link_audio "Dock.ogg" "Effect_Tick.ogg"
link_audio "Undock.ogg" "Effect_Tick.ogg"
link_audio "dock.ogg" "Effect_Tick.ogg"
link_audio "undock.ogg" "Effect_Tick.ogg"
link_audio "WirelessChargingStarted.ogg" "ChargingStarted.ogg"

# ── Universal Camera aliases (AOSP MediaActionSound, Leica Camera, GCam, Samsung, Moto) ──
link_audio "Shutter.ogg" "camera_click.ogg"
link_audio "shutter.ogg" "camera_click.ogg"
link_audio "cam_st_flanger.ogg" "camera_focus.ogg"
link_audio "focus.ogg" "camera_focus.ogg"
link_audio "camera_click_fast.ogg" "camera_click.ogg"
link_audio "camera_fast_burst.ogg" "camera_click.ogg"
link_audio "camera_fast_burst_end.ogg" "camera_click.ogg"
link_audio "videorecord.ogg" "VideoRecord.ogg"
link_audio "videostop.ogg" "VideoStop.ogg"

# ── Samsung sounds ──
if [ "$IS_SAMSUNG" = true ]; then
  log_inst "[*] Criando mapeamentos Samsung/OneUI..."
  link_audio "TW_Touch.ogg" "Effect_Tick.ogg"
  link_audio "S_HW_Touch.ogg" "Effect_Tick.ogg"
  link_audio "OneUI_Touch.ogg" "Effect_Tick.ogg"
  link_audio "TW_Screen_Lock.ogg" "Lock.ogg"
  link_audio "TW_Screen_Unlock.ogg" "Unlock.ogg"
  link_audio "TW_Low_Battery.ogg" "LowBattery.ogg"
  link_audio "TW_Battery_caution.ogg" "LowBattery.ogg"
  link_audio "TW_Volume_control.ogg" "VolumeIncremental.ogg"
  link_audio "Shutter.ogg" "camera_click.ogg"
  link_audio "cam_st_flanger.ogg" "camera_focus.ogg"
  link_audio "TW_SIP.ogg" "Effect_Tick.ogg"
  link_audio "TW_Pickup.ogg" "Effect_Tick.ogg"
  link_audio "TW_Hangup.ogg" "Effect_Tick.ogg"
  link_audio "TW_Noti.ogg" "Effect_Tick.ogg"
  link_audio "S_HW_Lock.ogg" "Lock.ogg"
  link_audio "S_HW_Unlock.ogg" "Unlock.ogg"
  link_audio "sec_charger_connection.ogg" "ChargingStarted.ogg"
  link_audio "sec_low_battery.ogg" "LowBattery.ogg"
fi

# ── Xiaomi / HyperOS / MIUI sounds ──
if [ "$IS_XIAOMI" = true ]; then
  log_inst "[*] Criando mapeamentos Xiaomi/MIUI/HyperOS..."
  link_audio "MiTouch.ogg" "Effect_Tick.ogg"
  link_audio "MiLock.ogg" "Lock.ogg"
  link_audio "MiUnlock.ogg" "Unlock.ogg"
  link_audio "folder_open.ogg" "Effect_Tick.ogg"
fi

# ── OPPO/OnePlus/Realme sounds ──
if [ "$IS_OPPO" = true ]; then
  log_inst "[*] Criando mapeamentos OPPO/OnePlus/Realme..."
  # OPPO ColorOS
  link_audio "OppoTouch.ogg" "Effect_Tick.ogg"
  link_audio "OppoLock.ogg" "Lock.ogg"
  link_audio "OppoUnlock.ogg" "Unlock.ogg"
  link_audio "ColorOS_Touch.ogg" "Effect_Tick.ogg"
  link_audio "ColorOS_Lock.ogg" "Lock.ogg"
  link_audio "ColorOS_Unlock.ogg" "Unlock.ogg"
  # OnePlus OxygenOS/ColorOS
  link_audio "op_touch.ogg" "Effect_Tick.ogg"
  link_audio "op_lock.ogg" "Lock.ogg"
  link_audio "op_unlock.ogg" "Unlock.ogg"
  link_audio "OnePlus_Touch.ogg" "Effect_Tick.ogg"
  link_audio "OnePlus_Lock.ogg" "Lock.ogg"
  link_audio "OnePlus_Unlock.ogg" "Unlock.ogg"
  # Realme UI
  link_audio "realme_touch.ogg" "Effect_Tick.ogg"
  link_audio "realme_lock.ogg" "Lock.ogg"
  link_audio "realme_unlock.ogg" "Unlock.ogg"
fi

# ── Huawei/EMUI sounds ──
if [ "$IS_HUAWEI" = true ]; then
  log_inst "[*] Criando mapeamentos Huawei/EMUI..."
  link_audio "HwTouch.ogg" "Effect_Tick.ogg"
  link_audio "HwLock.ogg" "Lock.ogg"
  link_audio "HwUnlock.ogg" "Unlock.ogg"
  link_audio "HuaweiTouch.ogg" "Effect_Tick.ogg"
  link_audio "HuaweiLock.ogg" "Lock.ogg"
  link_audio "HuaweiUnlock.ogg" "Unlock.ogg"
fi

# ── Honor/MagicOS sounds (independent from Huawei since 2021) ──
if [ "$IS_HONOR" = true ]; then
  log_inst "[*] Criando mapeamentos Honor/MagicOS..."
  link_audio "HwTouch.ogg" "Effect_Tick.ogg"
  link_audio "HwLock.ogg" "Lock.ogg"
  link_audio "HwUnlock.ogg" "Unlock.ogg"
  link_audio "HonorTouch.ogg" "Effect_Tick.ogg"
  link_audio "HonorLock.ogg" "Lock.ogg"
  link_audio "HonorUnlock.ogg" "Unlock.ogg"
  link_audio "honor_touch.ogg" "Effect_Tick.ogg"
  link_audio "honor_lock.ogg" "Lock.ogg"
  link_audio "honor_unlock.ogg" "Unlock.ogg"
fi

# ── Vivo sounds ──
if [ "$IS_VIVO" = true ]; then
  log_inst "[*] Criando mapeamentos Vivo/iQOO..."
  link_audio "VivoTouch.ogg" "Effect_Tick.ogg"
  link_audio "VivoLock.ogg" "Lock.ogg"
  link_audio "VivoUnlock.ogg" "Unlock.ogg"
  link_audio "vivo_touch.ogg" "Effect_Tick.ogg"
  link_audio "vivo_lock.ogg" "Lock.ogg"
  link_audio "vivo_unlock.ogg" "Unlock.ogg"
fi

# ── Motorola sounds ──
if [ "$IS_MOTOROLA" = true ]; then
  log_inst "[*] Criando mapeamentos Motorola..."
  link_audio "MotoTouch.ogg" "Effect_Tick.ogg"
  link_audio "MotoLock.ogg" "Lock.ogg"
  link_audio "MotoUnlock.ogg" "Unlock.ogg"
  link_audio "moto_touch.ogg" "Effect_Tick.ogg"
  link_audio "moto_lock.ogg" "Lock.ogg"
  link_audio "moto_unlock.ogg" "Unlock.ogg"
fi

# ── Sony/Xperia sounds ──
if [ "$IS_SONY" = true ]; then
  log_inst "[*] Criando mapeamentos Sony/Xperia..."
  link_audio "SonyTouch.ogg" "Effect_Tick.ogg"
  link_audio "SonyLock.ogg" "Lock.ogg"
  link_audio "SonyUnlock.ogg" "Unlock.ogg"
  link_audio "sony_touch.ogg" "Effect_Tick.ogg"
  link_audio "sony_lock.ogg" "Lock.ogg"
  link_audio "sony_unlock.ogg" "Unlock.ogg"
  link_audio "xperia_touch.ogg" "Effect_Tick.ogg"
  link_audio "xperia_lock.ogg" "Lock.ogg"
  link_audio "xperia_unlock.ogg" "Unlock.ogg"
fi

# ── ASUS/ROG sounds ──
if [ "$IS_ASUS" = true ]; then
  log_inst "[*] Criando mapeamentos ASUS/ROG..."
  link_audio "AsusTouch.ogg" "Effect_Tick.ogg"
  link_audio "AsusLock.ogg" "Lock.ogg"
  link_audio "AsusUnlock.ogg" "Unlock.ogg"
  link_audio "asus_touch.ogg" "Effect_Tick.ogg"
  link_audio "asus_lock.ogg" "Lock.ogg"
  link_audio "asus_unlock.ogg" "Unlock.ogg"
fi

# ── ZTE/Nubia sounds ──
if [ "$IS_ZTE" = true ]; then
  log_inst "[*] Criando mapeamentos ZTE/Nubia..."
  link_audio "zte_touch.ogg" "Effect_Tick.ogg"
  link_audio "zte_lock.ogg" "Lock.ogg"
  link_audio "zte_unlock.ogg" "Unlock.ogg"
  link_audio "nubia_touch.ogg" "Effect_Tick.ogg"
  link_audio "nubia_lock.ogg" "Lock.ogg"
  link_audio "nubia_unlock.ogg" "Unlock.ogg"
fi

# ── Tecno/Infinix/Itel (Transsion) sounds ──
if [ "$IS_TRANSSION" = true ]; then
  log_inst "[*] Criando mapeamentos Tecno/Infinix/Itel..."
  link_audio "tecno_touch.ogg" "Effect_Tick.ogg"
  link_audio "tecno_lock.ogg" "Lock.ogg"
  link_audio "tecno_unlock.ogg" "Unlock.ogg"
  link_audio "infinix_touch.ogg" "Effect_Tick.ogg"
  link_audio "infinix_lock.ogg" "Lock.ogg"
  link_audio "infinix_unlock.ogg" "Unlock.ogg"
  link_audio "HiOS_Touch.ogg" "Effect_Tick.ogg"
  link_audio "XOS_Touch.ogg" "Effect_Tick.ogg"
fi

# ── Meizu/Flyme sounds ──
if [ "$IS_MEIZU" = true ]; then
  log_inst "[*] Criando mapeamentos Meizu/Flyme..."
  link_audio "flyme_touch.ogg" "Effect_Tick.ogg"
  link_audio "flyme_lock.ogg" "Lock.ogg"
  link_audio "flyme_unlock.ogg" "Unlock.ogg"
  link_audio "MeizuTouch.ogg" "Effect_Tick.ogg"
  link_audio "MeizuLock.ogg" "Lock.ogg"
  link_audio "MeizuUnlock.ogg" "Unlock.ogg"
fi

log_inst "Audio mapping phase complete."

# ── Espelhamento Universal de Áudios para Todas as Partições ──
# Executado APÓS todos os links OEM e universais serem criados em SOUND_DIR_PROD.

# 1. Standalone product partition (KernelSU / APatch / meta-overlayfs)
mkdir -p "$MODPATH/product/media/audio" 2>/dev/null
cp -rf "$SOUND_DIR_PROD/"* "$MODPATH/product/media/audio/" 2>/dev/null
log_inst "Mirrored audio to: /product/media/audio"

# 2. Legacy /system/media/audio (Android <= 11 e fallback AOSP)
mkdir -p "$MODPATH/system/media/audio" 2>/dev/null
cp -rf "$SOUND_DIR_PROD/"* "$MODPATH/system/media/audio/" 2>/dev/null
log_inst "Mirrored audio to: /system/media/audio"

# 3. system_ext partition (ambos: standalone e sob /system)
mkdir -p "$MODPATH/system_ext/media/audio" 2>/dev/null
cp -rf "$SOUND_DIR_PROD/"* "$MODPATH/system_ext/media/audio/" 2>/dev/null
mkdir -p "$MODPATH/system/system_ext/media/audio" 2>/dev/null
cp -rf "$SOUND_DIR_PROD/"* "$MODPATH/system/system_ext/media/audio/" 2>/dev/null
log_inst "Mirrored audio to: /system_ext/media/audio"

# 4. Outros caminhos de áudio detectados no dispositivo
for audio_path in $SYSTEM_AUDIO_PATHS; do
  rel_path="$audio_path"
  case "$rel_path" in
    /system/*) rel_path="${rel_path#/system/}" ;;
    /*) rel_path="${rel_path#/}" ;;
  esac
  [ "$rel_path" = "media/audio" ] && continue
  case "$rel_path" in
    product/*|system_ext/*|vendor/*|odm/*|omc/*|prism/*|optics/*|my_*/*|vgc/*|cust/*) ;;
    *) continue ;;
  esac

  mod_dest="$MODPATH/system/$rel_path"
  if [ "$mod_dest" != "$SOUND_DIR_PROD" ] && [ "$mod_dest" != "$MODPATH/system/media/audio" ]; then
    mkdir -p "$mod_dest" 2>/dev/null
    cp -rf "$SOUND_DIR_PROD/"* "$mod_dest/" 2>/dev/null
    log_inst "Mirrored audio to: /system/$rel_path"
  fi

  # Espelhar também para partição standalone direta (KernelSU / APatch / OverlayFS)
  mod_root_dest="$MODPATH/$rel_path"
  if [ -d "/$rel_path" ] && [ "$mod_root_dest" != "$MODPATH/product/media/audio" ] && [ "$mod_root_dest" != "$MODPATH/system_ext/media/audio" ] && [ "$mod_root_dest" != "$SOUND_DIR_PROD" ]; then
    mkdir -p "$mod_root_dest" 2>/dev/null
    cp -rf "$SOUND_DIR_PROD/"* "$mod_root_dest/" 2>/dev/null
    log_inst "Mirrored audio to: /$rel_path"
  fi
done

ui_print "  • Mirroring audio across all system partitions... OK"

# ══════════════════════════════════════════════════════════════════════
# [3/5] APPLE TYPOGRAPHY & EMOJIS
# ══════════════════════════════════════════════════════════════════════
ui_print " "
ui_print "[3/5] Apple Typography & Emojis"
ui_print "  • Setting up NotoColorEmoji (iOS Apple Emojis)..."

# ─── OEM Emoji Detection (Inteligente) ──────────────────────────────
# Two detection modes:
#   1. UPDATE MODE: Old module overlay pollutes /system/fonts with fake fonts.
#      We use ROM properties AND manufacturer detection to determine which
#      emoji fonts the ROM REALLY uses.
#   2. FRESH INSTALL MODE: /system/fonts is clean. Scan it directly.
#
# NotoColorEmoji.ttf is ALWAYS included (covers AOSP/Pixel and any ROM
# that uses the standard Android emoji font).

FONT_FILE="$MODPATH/system/fonts/NotoColorEmoji.ttf"
OEM_FOUND=false

# Helper: create a hardlink (or copy) of the iOS emoji font with a given name
link_emoji() {
  local font_name="$1"
  [ "$font_name" = "NotoColorEmoji.ttf" ] && return
  # Skip if already exists
  [ -f "$MODPATH/system/fonts/$font_name" ] && return
  ln "$FONT_FILE" "$MODPATH/system/fonts/$font_name" 2>/dev/null || \
    cp "$FONT_FILE" "$MODPATH/system/fonts/$font_name" 2>/dev/null
  log_inst "Mapped emoji font: $font_name"
  OEM_FOUND=true
}

# Standard AOSP companions (used on Android 12 and newer)
link_emoji "NotoColorEmojiFlags.ttf"
link_emoji "NotoColorEmojiLegacy.ttf"

# Check if we are updating over an existing version of this module
OLD_MODULE="/data/adb/modules/Sound_And_Emoji_IOS"
IS_MODULE_UPDATE=false
if [ -d "$OLD_MODULE/system/fonts" ]; then
  IS_MODULE_UPDATE=true
fi

if [ "$IS_MODULE_UPDATE" = true ]; then
  # ── UPDATE MODE ──
  # Old module overlay is still active; /system/fonts contains our fake files.
  # Detect the REAL ROM via system properties AND manufacturer flags.
  log_inst "Module update detected — detecting OEM emoji via properties"

  # Samsung — use robust detection (handles custom ROMs like LemonUI)
  if [ "$IS_SAMSUNG" = true ]; then
  log_inst "[*] ROM detected: Samsung/OneUI"
    link_emoji "SamsungColorEmoji.ttf"
  elif [ "$IS_CUSTOM_AOSP" = false ] && { [ "$MANUFACTURER" = "samsung" ] || [ "$BRAND" = "samsung" ]; }; then
  log_inst "[*] Samsung hardware detected (mapping OEM fonts for compatibility)"
    link_emoji "SamsungColorEmoji.ttf"
  fi

  # Xiaomi / MIUI / HyperOS
  if [ "$IS_XIAOMI" = true ]; then
  log_inst "[*] ROM detected: Xiaomi/MIUI/HyperOS"
    link_emoji "MiuiColorEmoji.ttf"
    link_emoji "MiuiEmoji.ttf"
  elif [ "$IS_CUSTOM_AOSP" = false ] && { [ "$MANUFACTURER" = "xiaomi" ] || [ "$BRAND" = "xiaomi" ] || [ "$BRAND" = "redmi" ] || [ "$BRAND" = "poco" ]; }; then
  log_inst "[*] Xiaomi/Redmi/POCO hardware detected (mapping OEM fonts for compatibility)"
    link_emoji "MiuiColorEmoji.ttf"
    link_emoji "MiuiEmoji.ttf"
  fi

  # OPPO/OnePlus/Realme
  if [ "$IS_OPPO" = true ]; then
  log_inst "[*] ROM detected: OPPO/OnePlus/Realme (ColorOS/OxygenOS)"
    link_emoji "OPFontEmoji.ttf"
    link_emoji "OnePlusColorEmoji.ttf"
    link_emoji "OnePlusEmoji.ttf"
  elif [ "$IS_CUSTOM_AOSP" = false ] && { [ "$MANUFACTURER" = "oppo" ] || [ "$MANUFACTURER" = "oneplus" ] || [ "$MANUFACTURER" = "realme" ] || [ "$BRAND" = "oppo" ] || [ "$BRAND" = "oneplus" ] || [ "$BRAND" = "realme" ]; }; then
  log_inst "[*] OPPO/OnePlus/Realme hardware detected (mapping OEM fonts for compatibility)"
    link_emoji "OPFontEmoji.ttf"
    link_emoji "OnePlusColorEmoji.ttf"
    link_emoji "OnePlusEmoji.ttf"
  fi

  # LG
  if [ "$IS_LG" = true ]; then
  log_inst "[*] ROM detected: LG"
    link_emoji "LGColorEmoji.ttf"
    link_emoji "LGNotoColorEmoji.ttf"
  fi

  # HTC
  if [ "$IS_HTC" = true ] || [ "$MANUFACTURER" = "htc" ] || [ "$BRAND" = "htc" ]; then
  log_inst "[*] ROM detected: HTC"
    link_emoji "HTC_ColorEmoji.ttf"
  fi

  # Huawei
  if [ "$IS_HUAWEI" = true ]; then
  log_inst "[*] ROM detected: Huawei/EMUI"
    link_emoji "HwColorEmoji.ttf"
    link_emoji "HuaweiColorEmoji.ttf"
  fi

  # Honor (independent — still uses HwColorEmoji.ttf in some builds)
  if [ "$IS_HONOR" = true ]; then
  log_inst "[*] ROM detected: Honor/MagicOS"
    link_emoji "HwColorEmoji.ttf"
    link_emoji "HuaweiColorEmoji.ttf"
    link_emoji "HonorColorEmoji.ttf"
  fi

  # Meizu (some Flyme builds use custom emoji)
  if [ "$IS_MEIZU" = true ]; then
  log_inst "[*] ROM detected: Meizu/Flyme"
    link_emoji "MeizuColorEmoji.ttf"
    link_emoji "FlymeEmoji.ttf"
  fi

else
  # ── FRESH INSTALL MODE ──
  # No previous module overlay exists; /system/fonts is the real system.
  # Scan ALL possible font directories for emoji font files.
  log_inst "Fresh install — scanning system font directories"

  for font_dir in /system/fonts /system_ext/fonts /product/fonts /vendor/fonts; do
    if [ -d "$font_dir" ]; then
      for sys_font in $(ls "$font_dir/" 2>/dev/null | grep -iE "emoji" | grep -iE '\.ttf$'); do
        link_emoji "$sys_font"
      done
    fi
  done

  # Fallback OEM mappings — only on Stock ROMs (Custom AOSP uses only NotoColorEmoji)
  if [ "$IS_CUSTOM_AOSP" = false ]; then
    if [ "$IS_XIAOMI" = true ] || [ "$MANUFACTURER" = "xiaomi" ] || [ "$BRAND" = "xiaomi" ] || [ "$BRAND" = "redmi" ] || [ "$BRAND" = "poco" ]; then
      link_emoji "MiuiColorEmoji.ttf"
      link_emoji "MiuiEmoji.ttf"
    fi
    if [ "$IS_SAMSUNG" = true ] || [ "$MANUFACTURER" = "samsung" ] || [ "$BRAND" = "samsung" ]; then
      link_emoji "SamsungColorEmoji.ttf"
    fi
    if [ "$IS_OPPO" = true ] || [ "$MANUFACTURER" = "oppo" ] || [ "$MANUFACTURER" = "oneplus" ] || [ "$MANUFACTURER" = "realme" ]; then
      link_emoji "OPFontEmoji.ttf"
      link_emoji "OnePlusColorEmoji.ttf"
      link_emoji "OnePlusEmoji.ttf"
    fi
    if [ "$IS_HTC" = true ] || [ "$MANUFACTURER" = "htc" ] || [ "$BRAND" = "htc" ]; then
      link_emoji "HTC_ColorEmoji.ttf"
    fi
  fi
fi

if [ "$OEM_FOUND" = false ]; then
  log_inst "No custom OEM emoji found — standard AOSP NotoColorEmoji active"
fi
OEM_EMOJI_LABEL="AOSP Default (NotoColorEmoji)"
if [ "$IS_SAMSUNG" = true ]; then
  OEM_EMOJI_LABEL="SamsungColorEmoji"
elif [ "$IS_XIAOMI" = true ]; then
  OEM_EMOJI_LABEL="MiuiColorEmoji & MiuiEmoji"
elif [ "$IS_OPPO" = true ]; then
  OEM_EMOJI_LABEL="OPFontEmoji & OnePlusColorEmoji"
elif [ "$IS_HUAWEI" = true ] || [ "$IS_HONOR" = true ]; then
  OEM_EMOJI_LABEL="HwColorEmoji & HonorColorEmoji"
elif [ "$IS_LG" = true ]; then
  OEM_EMOJI_LABEL="LGColorEmoji"
elif [ "$IS_HTC" = true ]; then
  OEM_EMOJI_LABEL="HTC_ColorEmoji"
elif [ "$IS_MEIZU" = true ]; then
  OEM_EMOJI_LABEL="MeizuColorEmoji & FlymeEmoji"
fi
ui_print "  • OEM emoji mapping: ${OEM_EMOJI_LABEL}"
ui_print "  • Official SF Pro Display font integrated (system font weights)"

# Helper: hardlink when possible (same filesystem), fallback cleanly to cp -f.
# Always removes target first so an existing shared inode is never overwritten in place.
hl_copy() {
  local src="$1" dst="$2"
  [ ! -f "$src" ] && return 1
  [ "$src" = "$dst" ] && return 0
  mkdir -p "${dst%/*}" 2>/dev/null
  [ -f "$dst" ] && [ "$src" -ef "$dst" ] 2>/dev/null && return 0
  rm -f "$dst" 2>/dev/null
  ln -f "$src" "$dst" 2>/dev/null || cp -f "$src" "$dst" 2>/dev/null
}

hl_copy_dir() {
  local sdir="$1" ddir="$2"
  [ ! -d "$sdir" ] && return 1
  [ "$sdir" = "$ddir" ] && return 0
  mkdir -p "$ddir" 2>/dev/null
  for _hf in "$sdir"/*; do
    [ -f "$_hf" ] || continue
    hl_copy "$_hf" "$ddir/${_hf##*/}"
  done
}

# Mirror emoji & SF Pro fonts using hardlinks (0 extra disk space on same filesystem)
mkdir -p "$MODPATH/product/fonts" "$MODPATH/system/product/fonts" "$MODPATH/system_ext/fonts" "$MODPATH/system/system_ext/fonts" 2>/dev/null
hl_copy_dir "$MODPATH/system/fonts" "$MODPATH/product/fonts"
hl_copy_dir "$MODPATH/system/fonts" "$MODPATH/system/product/fonts"
hl_copy_dir "$MODPATH/system/fonts" "$MODPATH/system_ext/fonts"
hl_copy_dir "$MODPATH/system/fonts" "$MODPATH/system/system_ext/fonts"
log_inst "Mirrored emoji fonts to product and system_ext (hardlink-deduplicated)"

# ─── Organização Inteligente de Partições (Anti-Colisão OverlayFS / Hybrid Mount) ───
# No KernelSU / APatch / Meta-OverlayFS / Hybrid Mount (Kasumi):
# As partições /system, /product e /system_ext são montadas de forma independente na raiz.
# Não podemos manter diretórios aninhados $MODPATH/system/product ou $MODPATH/system/system_ext,
# pois causam erro de colisão de camadas (EINVAL / os error 22 / path conflict no Hybrid Mount).
if [ "$IS_KSU" = true ] || [ "$IS_APATCH" = true ] || [ "$METAMODULE_FOUND" = true ]; then
  # Garantir payload completo em /product
  mkdir -p "$MODPATH/product/media/audio" "$MODPATH/product/fonts" 2>/dev/null
  hl_copy_dir "$MODPATH/system/fonts" "$MODPATH/product/fonts"
  if [ -d "$SOUND_DIR_PROD" ]; then
    cp -rf "$SOUND_DIR_PROD/"* "$MODPATH/product/media/audio/" 2>/dev/null
  fi

  # Garantir payload completo em /system_ext se aplicável
  if [ -d "/system_ext" ] || [ -d "$MODPATH/system_ext" ]; then
    mkdir -p "$MODPATH/system_ext/media/audio" "$MODPATH/system_ext/fonts" 2>/dev/null
    hl_copy_dir "$MODPATH/system/fonts" "$MODPATH/system_ext/fonts"
    if [ -d "$SOUND_DIR_PROD" ]; then
      cp -rf "$SOUND_DIR_PROD/"* "$MODPATH/system_ext/media/audio/" 2>/dev/null
    fi
  fi

  # Mirror audio into OEM dynamic partitions that actually contain media/audio/ui
  # (e.g. ColorOS/RealmeUI/OxygenOS: /my_product, /my_stock; Samsung: /omc, /prism, /optics)
  for _oem_part in my_product my_stock my_heytap my_region my_carrier omc prism optics cust vgc; do
    if [ -d "/$_oem_part/media/audio/ui" ] && [ -d "$SOUND_DIR_PROD" ]; then
      mkdir -p "$MODPATH/$_oem_part/media/audio" 2>/dev/null
      cp -rf "$SOUND_DIR_PROD/"* "$MODPATH/$_oem_part/media/audio/" 2>/dev/null
      log_inst "Mirrored audio payload to OEM partition /$_oem_part/media/audio"
    fi
  done

  # Eliminar conflitos: remover subpastas aninhadas em system/ quando a partição existe na raiz
  for _part in product system_ext vendor odm my_product my_region my_stock my_heytap my_carrier omc prism optics cust vgc; do
    if [ -d "/$_part" ] && [ -d "$MODPATH/system/$_part" ]; then
      rm -rf "$MODPATH/system/$_part" 2>/dev/null
    fi
  done

  # Atualizar SOUND_DIR_PROD para o novo local ativo
  SOUND_DIR_PROD="$MODPATH/product/media/audio"
else
  # No Magisk tradicional:
  # O Magisk monta a árvore sob $MODPATH/system e mapeia system/product para /product.
  # Garantir que system/product e system/system_ext existam e remover pastas soltas na raiz.
  mkdir -p "$MODPATH/system/product/fonts" "$MODPATH/system/product/media/audio" 2>/dev/null
  hl_copy_dir "$MODPATH/system/fonts" "$MODPATH/system/product/fonts"
  if [ -d "$SOUND_DIR_PROD" ] && [ "$SOUND_DIR_PROD" != "$MODPATH/system/product/media/audio" ]; then
    cp -rf "$SOUND_DIR_PROD/"* "$MODPATH/system/product/media/audio/" 2>/dev/null
  fi

  if [ -d "/system_ext" ] || [ -d "$MODPATH/system_ext" ]; then
    mkdir -p "$MODPATH/system/system_ext/fonts" "$MODPATH/system/system_ext/media/audio" 2>/dev/null
    hl_copy_dir "$MODPATH/system/fonts" "$MODPATH/system/system_ext/fonts"
    if [ -d "$SOUND_DIR_PROD" ]; then
      cp -rf "$SOUND_DIR_PROD/"* "$MODPATH/system/system_ext/media/audio/" 2>/dev/null
    fi
  fi

  rm -rf "$MODPATH/product" 2>/dev/null
  rm -rf "$MODPATH/system_ext" 2>/dev/null
fi

if [ "$IS_KSU" = true ] || [ "$IS_APATCH" = true ] || [ "$METAMODULE_FOUND" = true ]; then
  ui_print "  • Partition tree optimized (OverlayFS Anti-Collision)"
else
  ui_print "  • Unified partition tree under /system (Magisk Mount)"
fi

# Xiaomi HyperOS XML Patch
FONT_XML_MODIFIED=false
# ─── Xiaomi HyperOS: Overlay do fonts_customization.xml ─────────────
# O HyperOS usa /product/etc/fonts_customization.xml para definir a cadeia
# de fallback de fontes. Este XML aponta para MiuiColorEmoji.ttf como fonte
# de emojis prioritária. Mesmo substituindo o ARQUIVO, o FontManagerService
# usa o XML para resolver qual arquivo carregar. Precisamos redirecionar
# a referência no XML para apontar para NotoColorEmoji.ttf (nosso emoji iOS).
#
# SEGURANÇA: 6 camadas de proteção implementadas:
#   1. Só executa em dispositivos Xiaomi genuínos
#   2. Só se o arquivo XML original existir
#   3. Copia o original INTACTO (preserva toda a estrutura)
#   4. sed faz substituição cirúrgica (só nome de arquivo, sem alterar XML)
#   5. Valida que o resultado não está vazio
#   6. Verifica que tags XML essenciais estão presentes
#   Fallback: Se qualquer validação falhar, remove o overlay (sistema usa original)
if [ "$IS_XIAOMI" = true ]; then

  FONT_XML_CANDIDATES=""
  for xml_candidate in \
    /product/etc/fonts_customization.xml \
    /system/product/etc/fonts_customization.xml \
    /system_ext/etc/fonts_customization.xml \
    /system/etc/fonts_customization.xml \
    /product/etc/font_fallback.xml \
    /system/product/etc/font_fallback.xml \
    /system_ext/etc/font_fallback.xml \
    /system/etc/font_fallback.xml; do
    if [ -f "$xml_candidate" ]; then
      FONT_XML_CANDIDATES="$FONT_XML_CANDIDATES $xml_candidate"
    fi
  done

  for FONT_CUSTOM_XML in $FONT_XML_CANDIDATES; do
    log_inst "Inspecting font XML: $FONT_CUSTOM_XML"

    # Determinar destino no módulo baseado no root manager
    DEST_XML=""
    if [ "$IS_KSU" = true ] || [ "$IS_APATCH" = true ] || [ "$METAMODULE_FOUND" = true ]; then
      # KernelSU/APatch: partições independentes na raiz
      case "$FONT_CUSTOM_XML" in
        /product/*) DEST_XML="$MODPATH${FONT_CUSTOM_XML}" ;;
        /system/product/*) DEST_XML="$MODPATH/product/${FONT_CUSTOM_XML#/system/product/}" ;;
        /system_ext/*) DEST_XML="$MODPATH${FONT_CUSTOM_XML}" ;;
        /system/system_ext/*) DEST_XML="$MODPATH/system_ext/${FONT_CUSTOM_XML#/system/system_ext/}" ;;
        *) DEST_XML="$MODPATH${FONT_CUSTOM_XML}" ;;
      esac
    else
      # Magisk: tudo sob /system
      case "$FONT_CUSTOM_XML" in
        /system/*) DEST_XML="$MODPATH${FONT_CUSTOM_XML}" ;;
        /product/*) DEST_XML="$MODPATH/system${FONT_CUSTOM_XML}" ;;
        /system_ext/*) DEST_XML="$MODPATH/system${FONT_CUSTOM_XML}" ;;
        *) DEST_XML="$MODPATH/system${FONT_CUSTOM_XML}" ;;
      esac
    fi

    # PROTEÇÃO 2: Criar diretório e copiar original INTACTO
    mkdir -p "$(dirname "$DEST_XML")" 2>/dev/null
    cp -f "$FONT_CUSTOM_XML" "$DEST_XML" 2>/dev/null

    if [ -f "$DEST_XML" ]; then
      _xml_changed=false

      # PROTEÇÃO 4: Substituições cirúrgicas — APENAS nome de arquivo, sem alterar XML
      if grep -q "MiuiColorEmoji" "$DEST_XML" 2>/dev/null; then
        sed -i 's/MiuiColorEmoji\.ttf/NotoColorEmoji.ttf/g' "$DEST_XML" 2>/dev/null
        _xml_changed=true
        FONT_XML_MODIFIED=true
        log_inst "Patched $FONT_CUSTOM_XML: MiuiColorEmoji -> NotoColorEmoji"
      fi

      if grep -q "MiuiEmoji" "$DEST_XML" 2>/dev/null; then
        sed -i 's/MiuiEmoji\.ttf/NotoColorEmoji.ttf/g' "$DEST_XML" 2>/dev/null
        _xml_changed=true
        FONT_XML_MODIFIED=true
        log_inst "Patched $FONT_CUSTOM_XML: MiuiEmoji -> NotoColorEmoji"
      fi

      if [ "$_xml_changed" = true ]; then
        # PROTEÇÃO 5: Validar que o arquivo resultante não está vazio
        if [ ! -s "$DEST_XML" ]; then
          rm -f "$DEST_XML" 2>/dev/null
          log_inst "ERROR: $DEST_XML empty after patch — removed overlay"
        # PROTEÇÃO 6: Verificar que tags XML essenciais existem
        elif ! grep -q "<" "$DEST_XML" 2>/dev/null; then
          rm -f "$DEST_XML" 2>/dev/null
          log_inst "ERROR: $DEST_XML has no XML tags after patch — removed overlay"
        else
          log_inst "Font XML overlay OK at: $DEST_XML"
        fi
      else
        # Nenhuma referência Miui encontrada no XML — não precisamos do overlay
        rm -f "$DEST_XML" 2>/dev/null
        rmdir "$(dirname "$DEST_XML")" 2>/dev/null
        log_inst "$FONT_CUSTOM_XML has no MIUI emoji refs — no overlay needed"
      fi
    else
      log_inst "WARNING: Failed to copy $FONT_CUSTOM_XML"
    fi
  done
  [ -z "$FONT_XML_CANDIDATES" ] && log_inst "fonts_customization.xml / font_fallback.xml not found on device — AOSP fallback"
fi
if [ "$IS_XIAOMI" = true ] && [ "$FONT_XML_MODIFIED" = true ]; then
  ui_print "  • Surgical patch applied to fonts_customization.xml"
fi

# ══════════════════════════════════════════════════════════════════════
# [4/5] SYSTEM OPTIMIZATION & CACHES
# ══════════════════════════════════════════════════════════════════════
ui_print " "
ui_print "[4/5] System Optimization & Caches"

# ── Clear dynamic font caches & Gboard emoji cache (ONE TIME, only during module installation) ──
rm -rf /data/fonts/files/* 2>/dev/null
rm -rf /data/system/font_config.xml 2>/dev/null
if [ -d /data/fonts ]; then
  chmod 771 /data/fonts 2>/dev/null
  chown system:system /data/fonts 2>/dev/null
  chcon u:object_r:font_data_file:s0 /data/fonts 2>/dev/null
fi

# ── Clean Xiaomi HyperOS/MIUI theme font cache if present ──
for theme_font in /data/system/theme/fonts /data/system/theme_magic/fonts; do
  if [ -d "$theme_font" ]; then
    rm -rf "$theme_font"/*emoji* 2>/dev/null
    rm -rf "$theme_font"/NotoColorEmoji* 2>/dev/null
    rm -rf "$theme_font"/MiuiColorEmoji* 2>/dev/null
    rm -rf "$theme_font"/MiuiEmoji* 2>/dev/null
  fi
done

# ── Limpeza Segura dos Caches e Banco de Emojis do Gboard (ONE TIME, na Instalação) ──
# Limpa cirurgicamente o banco de dados de emojis (bundled_emoji_provider.db), caches de renderização
# e superpacks de emoji, PRESERVANDO preferências do usuário, permissões de microfone,
# histórico, temas, dicionário pessoal e modelos neurais de voz (Faster Voice Typing).
for gboard_dir in /data/data/com.google.android.inputmethod.latin \
                  /data/user/*/com.google.android.inputmethod.latin \
                  /data/user_de/*/com.google.android.inputmethod.latin; do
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
    rm -rf "$gboard_dir/files/fonts"/* 2>/dev/null
    rm -rf "$gboard_dir/no_backup"/*emoji* 2>/dev/null
    rm -rf "$gboard_dir/no_backup"/*Emoji* 2>/dev/null
    rm -rf "$gboard_dir/files/emoji_metadata"* 2>/dev/null
  fi
done
am force-stop com.google.android.inputmethod.latin 2>/dev/null
killall com.google.android.inputmethod.latin 2>/dev/null

# ── Limpar cache do Google Messages ──
for msg_dir in /data/data/com.google.android.apps.messaging \
               /data/user/*/com.google.android.apps.messaging; do
  if [ -d "$msg_dir" ]; then
    rm -rf "$msg_dir/cache"/* 2>/dev/null
    rm -rf "$msg_dir/code_cache"/* 2>/dev/null
  fi
done
am force-stop com.google.android.apps.messaging 2>/dev/null

# ── Clean EmojiCompat / emoji2 font caches across ALL installed apps (Issue #12) ──
# Apps like Snapchat, Messages, etc. use EmojiCompat which downloads stock Google
# emoji fonts from GMS into files/fonts/. Clearing these forces apps to use our
# iOS emoji font from /system/fonts/ on next launch.
COMPAT_CLEANED=0
for fonts_dir in /data/data/*/files/fonts /data/user/*/*/files/fonts; do
  if [ -d "$fonts_dir" ]; then
    app_dir="${fonts_dir%/files/fonts}"
    pkg_name="${app_dir##*/}"
    case "$pkg_name" in
      com.google.android.gms) continue ;;
      com.google.android.inputmethod.latin) continue ;;
    esac
    fcount=$(ls -1A "$fonts_dir" 2>/dev/null | wc -l)
    if [ "$fcount" -gt 0 ]; then
      rm -rf "$fonts_dir"/* 2>/dev/null
      COMPAT_CLEANED=$((COMPAT_CLEANED + 1))
    fi
  fi
done
for nobackup_dir in /data/data/*/no_backup /data/user/*/*/no_backup; do
  if [ -d "$nobackup_dir" ]; then
    rm -rf "$nobackup_dir"/*emoji* 2>/dev/null
    rm -rf "$nobackup_dir"/*Emoji* 2>/dev/null
  fi
done
# Force-stop apps known to cache EmojiCompat fonts
am force-stop com.snapchat.android 2>/dev/null

ui_print "  • Android dynamic font cache cleared"
ui_print "  • Gboard emoji caches & database reset"
ui_print "  • Google Messages rendering cache cleared"
if [ "$COMPAT_CLEANED" -gt 0 ]; then
  ui_print "  • EmojiCompat caches cleared in ${COMPAT_CLEANED} app(s)"
fi

# ══════════════════════════════════════════════════════════════════════
# [5/5] CONFIGURATION & WEBUI DASHBOARD
# ══════════════════════════════════════════════════════════════════════
ui_print " "
ui_print "[5/5] Configuration & WebUI Dashboard"

# Garantir repositório mestre de áudio em audio_source/
mkdir -p "$MODPATH/audio_source" 2>/dev/null
if [ -d "$MODPATH/product/media/audio" ]; then
  cp -rf "$MODPATH/product/media/audio/"* "$MODPATH/audio_source/" 2>/dev/null
elif [ -d "$SOUND_DIR_PROD" ]; then
  cp -rf "$SOUND_DIR_PROD/"* "$MODPATH/audio_source/" 2>/dev/null
fi

# Persist audio_source to /data/adb/ so apply_config.sh always finds the master iOS sounds
# even when metamodule stores content inside modules.img and metadata dir is separate
mkdir -p "/data/adb/sound_and_emoji_audio_source" 2>/dev/null
cp -rf "$MODPATH/audio_source/"* "/data/adb/sound_and_emoji_audio_source/" 2>/dev/null
log_inst "Master audio source persisted to /data/adb/sound_and_emoji_audio_source/"

# Garantir repositório mestre de fontes em font_source/ (hardlink-deduplicado)
if [ ! -d "$MODPATH/font_source" ] && [ -d "$MODPATH/system/fonts" ]; then
  hl_copy_dir "$MODPATH/system/fonts" "$MODPATH/font_source"
fi

# Persist font_source to /data/adb/ (hardlink if same fs, cp fallback otherwise)
if [ -d "$MODPATH/font_source" ]; then
  hl_copy_dir "$MODPATH/font_source" "/data/adb/sound_and_emoji_font_source"
fi
log_inst "Master font source persisted to /data/adb/sound_and_emoji_font_source/"

# Persist rom_backup to /data/adb/
if [ -d "$MODPATH/rom_backup" ]; then
  mkdir -p "/data/adb/sound_and_emoji_rom_backup" 2>/dev/null
  cp -rf "$MODPATH/rom_backup/"* "/data/adb/sound_and_emoji_rom_backup/" 2>/dev/null
  log_inst "ROM backup persisted to /data/adb/sound_and_emoji_rom_backup/"
fi
log_inst "Master source repositories prepared in audio_source/ and font_source/"

# Restaurar ou inicializar configurações do usuário
if [ -f "/data/adb/sound_and_emoji_config.json" ]; then
  cp -f "/data/adb/sound_and_emoji_config.json" "$MODPATH/config.json" 2>/dev/null
  log_inst "Restored user configuration from /data/adb/sound_and_emoji_config.json"
  ui_print "  • Saved user preferences restored"
else
  [ -f "$MODPATH/config.json" ] && cp -f "$MODPATH/config.json" "/data/adb/sound_and_emoji_config.json" 2>/dev/null
  log_inst "Initialized default configuration into /data/adb/sound_and_emoji_config.json"
  ui_print "  • Initial default configuration established (all enabled)"
fi

# Sincronizar configurações ativas (WebUI / config.json) ANTES do magisk_overlayfs
if [ -f "$MODPATH/config_manager.sh" ]; then
  export SKIP_SYSTEMUI_RESTART=1
  sh "$MODPATH/config_manager.sh" apply >/dev/null 2>&1
  unset SKIP_SYSTEMUI_RESTART
  log_inst "Applied configuration overlay sync via config_manager.sh"
fi

# ── OverlayFS support (for Magisk with magic_overlayfs module) ──
if [ -f "/data/adb/modules/magisk_overlayfs/util_functions.sh" ] && \
  /data/adb/modules/magisk_overlayfs/overlayfs_system --test 2>/dev/null; then
  . /data/adb/modules/magisk_overlayfs/util_functions.sh
  support_overlayfs && rm -rf "$MODPATH/system"
fi

# Pre-cache device detection metadata for lightning-fast WebUI loading
if [ -f "$MODPATH/device_detect.sh" ]; then
  sh "$MODPATH/device_detect.sh" prop > "$MODPATH/device_info.prop" 2>/dev/null
  sh "$MODPATH/device_detect.sh" json > "$MODPATH/device_info.json" 2>/dev/null
  log_inst "Pre-cached device_info.prop and device_info.json for instant WebUI execution"
fi
ui_print "  • WebUI interface ready for KernelSU / APatch / MMRL"

# Set permissions
set_perm_recursive $MODPATH 0 0 0755 0644 u:object_r:system_file:s0

for sh_file in "$MODPATH"/*.sh; do
  [ -f "$sh_file" ] && set_perm "$sh_file" 0 0 0755 u:object_r:system_file:s0
done
log_inst "Permissions and SELinux contexts applied successfully"
ui_print "  • SELinux contexts and execution permissions applied"

# ══════════════════════════════════════════════════════════════════════
# CONCLUSÃO & RESUMO DA INSTALAÇÃO
# ══════════════════════════════════════════════════════════════════════
sleep 1
log_inst "Installation completed successfully."
mod_log_end "INSTALLATION"

ui_print " "
ui_print "══════════════════════════════════════════════"
ui_print "             INSTALLATION COMPLETED!          "
ui_print "                                              "
ui_print "  ✓ iOS System Sounds Active (${UI_COUNT} sounds)      "
ui_print "  ✓ Apple Emojis & SF Pro Font Installed       "
ui_print "  ✓ WebUI Dashboard Available in Root Manager  "
ui_print "                                              "
ui_print "  ⚡ REBOOT YOUR DEVICE TO APPLY CHANGES!      "
ui_print "══════════════════════════════════════════════"
if [ "$IS_XIAOMI" = true ] && [ "$MIFONT_OVERLAY_DISABLED" = false ]; then
  ui_print "  * HyperOS requirement: DisableMiFontOverlay + enabled Zygisk/ZygiskNext"
fi
ui_print " "
