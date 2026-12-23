#!/system/bin/sh
# Sound_And_Emoji_IOS — device_detect.sh
# 100% Precision Hardware, Manufacturer, Device, and ROM Classifier
# Supports output modes: json, text, prop

MODDIR="${0%/*}"
[ "$MODDIR" = "$0" ] || [ -z "$MODDIR" ] && MODDIR="."

# ── 1. HARDWARE & REAL MANUFACTURER DETECTION ──
raw_manuf=$(getprop ro.product.manufacturer 2>/dev/null | tr '[:upper:]' '[:lower:]')
raw_brand=$(getprop ro.product.brand 2>/dev/null | tr '[:upper:]' '[:lower:]')
vendor_manuf=$(getprop ro.product.vendor.manufacturer 2>/dev/null | tr '[:upper:]' '[:lower:]')
odm_manuf=$(getprop ro.product.odm.manufacturer 2>/dev/null | tr '[:upper:]' '[:lower:]')
board=$(getprop ro.board.platform 2>/dev/null | tr '[:upper:]' '[:lower:]')
hardware=$(getprop ro.hardware 2>/dev/null | tr '[:upper:]' '[:lower:]')
boot_hw=$(getprop ro.boot.hardware 2>/dev/null | tr '[:upper:]' '[:lower:]')
soc_manuf=$(getprop ro.soc.manufacturer 2>/dev/null | tr '[:upper:]' '[:lower:]')

# Determine Real Manufacturer (immune to Google Photos / Play Integrity spoofing)
REAL_MANUF="Generic (AOSP)"
BRAND_DISPLAY="Android"

if [ -d "/my_product" ] || [ -d "/system/my_product" ] || [ -n "$(getprop ro.oplus.image.my_manifest 2>/dev/null)" ] || echo "$raw_manuf $raw_brand $vendor_manuf $odm_manuf" | grep -qiE "oppo|realme|oneplus|oplus"; then
  case "$raw_brand" in
    realme) REAL_MANUF="Realme"; BRAND_DISPLAY="Realme (Oplus)" ;;
    oneplus) REAL_MANUF="OnePlus"; BRAND_DISPLAY="OnePlus (Oplus)" ;;
    *) REAL_MANUF="OPPO"; BRAND_DISPLAY="OPPO (Oplus)" ;;
  esac
elif [ -d "/omc" ] || [ -d "/prism" ] || [ -d "/optics" ] || [ -n "$(getprop ro.build.version.oneui 2>/dev/null)" ] || echo "$raw_manuf $raw_brand $vendor_manuf $odm_manuf" | grep -qi "samsung"; then
  REAL_MANUF="Samsung"
  BRAND_DISPLAY="Samsung"
elif [ -f "/system/etc/device_features" ] || [ -d "/cust" ] || [ -n "$(getprop ro.miui.ui.version.name 2>/dev/null)" ] || [ -n "$(getprop ro.mi.os.version.name 2>/dev/null)" ] || echo "$raw_manuf $raw_brand $vendor_manuf $odm_manuf" | grep -qiE "xiaomi|redmi|poco"; then
  case "$raw_brand" in
    poco) REAL_MANUF="POCO"; BRAND_DISPLAY="POCO (Xiaomi)" ;;
    redmi) REAL_MANUF="Redmi"; BRAND_DISPLAY="Redmi (Xiaomi)" ;;
    *) REAL_MANUF="Xiaomi"; BRAND_DISPLAY="Xiaomi" ;;
  esac
elif [ -n "$(getprop ro.vivo.os.version 2>/dev/null)" ] || [ -n "$(getprop ro.vivo.product.release 2>/dev/null)" ] || echo "$raw_manuf $raw_brand $vendor_manuf $odm_manuf" | grep -qiE "vivo|iqoo"; then
  case "$raw_brand" in
    iqoo) REAL_MANUF="iQOO"; BRAND_DISPLAY="iQOO (Vivo)" ;;
    *) REAL_MANUF="Vivo"; BRAND_DISPLAY="Vivo" ;;
  esac
elif [ -n "$(getprop ro.mot.build.customerid 2>/dev/null)" ] || echo "$raw_manuf $raw_brand $vendor_manuf $odm_manuf" | grep -qi "motorola"; then
  REAL_MANUF="Motorola"
  BRAND_DISPLAY="Motorola"
elif [ -n "$(getprop ro.nothing.build.os.version 2>/dev/null)" ] || echo "$raw_manuf $raw_brand $vendor_manuf $odm_manuf" | grep -qi "nothing"; then
  REAL_MANUF="Nothing"
  BRAND_DISPLAY="Nothing"
elif [ -d "/vgc" ] || [ -n "$(getprop ro.oem.key1 2>/dev/null)" ] || echo "$raw_manuf $raw_brand $vendor_manuf $odm_manuf" | grep -qiE "tecno|infinix|itel|transsion"; then
  case "$raw_brand" in
    infinix) REAL_MANUF="Infinix"; BRAND_DISPLAY="Infinix (Transsion)" ;;
    itel) REAL_MANUF="Itel"; BRAND_DISPLAY="Itel (Transsion)" ;;
    *) REAL_MANUF="Tecno"; BRAND_DISPLAY="Tecno (Transsion)" ;;
  esac
elif [ -n "$(getprop ro.asus.ui.version 2>/dev/null)" ] || echo "$raw_manuf $raw_brand $vendor_manuf $odm_manuf" | grep -qiE "asus|rog"; then
  REAL_MANUF="ASUS"
  BRAND_DISPLAY="ASUS"
elif [ -n "$(getprop ro.sony.ircc.model 2>/dev/null)" ] || echo "$raw_manuf $raw_brand $vendor_manuf $odm_manuf" | grep -qi "sony"; then
  REAL_MANUF="Sony"
  BRAND_DISPLAY="Sony"
elif [ -n "$(getprop ro.honor.build.os 2>/dev/null)" ] || echo "$raw_manuf $raw_brand $vendor_manuf $odm_manuf" | grep -qi "honor"; then
  REAL_MANUF="Honor"
  BRAND_DISPLAY="Honor"
elif [ -n "$(getprop ro.build.version.emui 2>/dev/null)" ] || echo "$raw_manuf $raw_brand $vendor_manuf $odm_manuf" | grep -qi "huawei"; then
  REAL_MANUF="Huawei"
  BRAND_DISPLAY="Huawei"
elif [ "$boot_hw" = "google" ] || echo "$hardware $board" | grep -qiE "cheetah|panther|lynx|tangorpro|felix|shiba|husky|akita|caiman|komodo|tokay" || { echo "$raw_manuf $raw_brand" | grep -qi "google" && [ -z "$vendor_manuf" ]; }; then
  REAL_MANUF="Google"
  BRAND_DISPLAY="Google Pixel"
elif [ -n "$raw_manuf" ]; then
  # Title-case raw manufacturer
  first_char=$(echo "$raw_manuf" | cut -c1 | tr '[:lower:]' '[:upper:]')
  rest_chars=$(echo "$raw_manuf" | cut -c2-)
  REAL_MANUF="${first_char}${rest_chars}"
  BRAND_DISPLAY="$REAL_MANUF"
fi

# ── 2. MODEL & CODENAME DETECTION ──
MODEL=$(getprop ro.product.model 2>/dev/null)
[ -z "$MODEL" ] && MODEL=$(getprop ro.product.vendor.model 2>/dev/null)
[ -z "$MODEL" ] && MODEL=$(getprop ro.product.odm.model 2>/dev/null)
[ -z "$MODEL" ] && MODEL="Unknown Device"

MARKET_NAME=$(getprop ro.product.marketname 2>/dev/null)
[ -z "$MARKET_NAME" ] && MARKET_NAME=$(getprop ro.vendor.product.marketname 2>/dev/null)
[ -z "$MARKET_NAME" ] && MARKET_NAME=$(getprop ro.product.odm.marketname 2>/dev/null)

DEVICE_CODE=$(getprop ro.product.device 2>/dev/null)
[ -z "$DEVICE_CODE" ] && DEVICE_CODE=$(getprop ro.build.product 2>/dev/null)

FULL_DEVICE_NAME="$MODEL"
if [ -n "$MARKET_NAME" ] && [ "$MARKET_NAME" != "$MODEL" ]; then
  FULL_DEVICE_NAME="$MARKET_NAME ($MODEL)"
elif [ -n "$DEVICE_CODE" ] && [ "$DEVICE_CODE" != "$MODEL" ]; then
  FULL_DEVICE_NAME="$MODEL ($DEVICE_CODE)"
fi

ANDROID_VER=$(getprop ro.build.version.release 2>/dev/null)
[ -z "$ANDROID_VER" ] && ANDROID_VER="?"
API_LEVEL=$(getprop ro.build.version.sdk 2>/dev/null)
[ -z "$API_LEVEL" ] && API_LEVEL="?"

# ── 3. ROM CLASSIFICATION & VERSION DETECTION ──
BUILD_DISPLAY=$(getprop ro.build.display.id 2>/dev/null)
MOD_VER_PROP=$(getprop ro.modversion 2>/dev/null)
BUILD_DESC=$(getprop ro.build.description 2>/dev/null)
BUILD_FLAVOR=$(getprop ro.build.flavor 2>/dev/null)
all_search="$BUILD_DISPLAY $MOD_VER_PROP $BUILD_DESC $BUILD_FLAVOR"

BUILD_PROP_FILES="/system/build.prop /system/etc/build.prop /system_ext/build.prop /system_ext/etc/build.prop /product/build.prop /product/etc/build.prop /vendor/build.prop /odm/etc/build.prop /system/system/build.prop"

ROM_NAME=""
ROM_TYPE="Stock OEM" # Default assumption

# ── A. Check Known Custom AOSP ROMs (5 Layers) ──

# Layer 1: System Properties via getprop
crd_v=$(getprop ro.crdroid.display.version 2>/dev/null)
[ -z "$crd_v" ] && crd_v=$(getprop ro.crdroid.version 2>/dev/null)
[ -z "$crd_v" ] && crd_v=$(getprop ro.crdroid.build.version 2>/dev/null)
[ -z "$crd_v" ] && crd_v=$(getprop ro.cr.version 2>/dev/null)
crd_v="${crd_v#v}"
crd_v="${crd_v#V}"

lin_v=$(getprop ro.lineage.display.version 2>/dev/null)
[ -z "$lin_v" ] && lin_v=$(getprop ro.lineage.version 2>/dev/null)
[ -z "$lin_v" ] && lin_v=$(getprop ro.lineage.build.version 2>/dev/null)
lin_v="${lin_v#v}"
lin_v="${lin_v#V}"

axi_v=$(getprop ro.axion.display.version 2>/dev/null)
[ -z "$axi_v" ] && axi_v=$(getprop ro.axion.version 2>/dev/null)
axi_v="${axi_v#v}"
axi_v="${axi_v#V}"

evo_v=$(getprop ro.evolution.display.version 2>/dev/null)
[ -z "$evo_v" ] && evo_v=$(getprop ro.evolution.version 2>/dev/null)
evo_v="${evo_v#v}"
evo_v="${evo_v#V}"

pix_v=$(getprop ro.pixelos.version 2>/dev/null)
ris_v=$(getprop ro.rising.version 2>/dev/null)
mat_v=$(getprop ro.matrixx.version 2>/dev/null)
drp_v=$(getprop ro.derpfest.version 2>/dev/null)
[ -z "$drp_v" ] && drp_v=$(getprop ro.derp.version 2>/dev/null)
pa_v=$(getprop ro.aospa.version 2>/dev/null)
arr_v=$(getprop ro.arrow.version 2>/dev/null)
cal_v=$(getprop ro.calyxos.version 2>/dev/null)
gra_v=$(getprop ro.grapheneos.version 2>/dev/null)

if [ -n "$crd_v" ] || [ -n "$(getprop ro.crdroid.device 2>/dev/null)" ] || echo "$all_search" | grep -qi "crdroid"; then
  ROM_NAME="crDroid${crd_v:+ (v$crd_v)}"
  ROM_TYPE="Custom AOSP"
elif [ -n "$lin_v" ] || [ -n "$(getprop ro.lineage.device 2>/dev/null)" ] || echo "$all_search" | grep -qi "lineage"; then
  ROM_NAME="LineageOS${lin_v:+ (v$lin_v)}"
  ROM_TYPE="Custom AOSP"
elif [ -n "$axi_v" ] || echo "$all_search" | grep -qi "axion"; then
  ROM_NAME="Axion OS${axi_v:+ (v$axi_v)}"
  ROM_TYPE="Custom AOSP"
elif [ -n "$evo_v" ] || echo "$all_search" | grep -qi "evolution"; then
  ROM_NAME="Evolution X${evo_v:+ (v$evo_v)}"
  ROM_TYPE="Custom AOSP"
elif [ -n "$pix_v" ] || echo "$all_search" | grep -qi "pixelos"; then
  ROM_NAME="PixelOS"
  ROM_TYPE="Custom AOSP"
elif [ -n "$mat_v" ] || echo "$all_search" | grep -qi "matrixx"; then
  ROM_NAME="Project Matrixx"
  ROM_TYPE="Custom AOSP"
elif [ -n "$ris_v" ] || echo "$all_search" | grep -qi "rising"; then
  ROM_NAME="RisingOS"
  ROM_TYPE="Custom AOSP"
elif [ -n "$drp_v" ] || echo "$all_search" | grep -qi "derpfest"; then
  ROM_NAME="DerpFest"
  ROM_TYPE="Custom AOSP"
elif [ -n "$pa_v" ] || echo "$all_search" | grep -qi "aospa"; then
  ROM_NAME="Paranoid Android (AOSPA)"
  ROM_TYPE="Custom AOSP"
elif [ -n "$cal_v" ] || echo "$all_search" | grep -qi "calyx"; then
  ROM_NAME="CalyxOS"
  ROM_TYPE="Custom AOSP"
elif [ -n "$gra_v" ] || echo "$all_search" | grep -qi "graphene"; then
  ROM_NAME="GrapheneOS"
  ROM_TYPE="Custom AOSP"
elif [ -n "$arr_v" ] || echo "$all_search" | grep -qiE "arrowos|arrow"; then
  ROM_NAME="ArrowOS"
  ROM_TYPE="Custom AOSP"
fi

# Layer 2: build.prop direct file search (bypasses SELinux property context restrictions)
if [ -z "$ROM_NAME" ]; then
  raw_crd=$(grep -m1 -h -iE "^ro\.crdroid\.(display\.)?version=" $BUILD_PROP_FILES 2>/dev/null | head -n1 | cut -d= -f2)
  if [ -n "$raw_crd" ]; then
    raw_crd="${raw_crd#v}"
    raw_crd="${raw_crd#V}"
    ROM_NAME="crDroid (v$raw_crd)"
    ROM_TYPE="Custom AOSP"
  elif grep -q -m1 -iE "ro\.crdroid|crdroid" $BUILD_PROP_FILES 2>/dev/null; then
    ROM_NAME="crDroid"
    ROM_TYPE="Custom AOSP"
  fi

  if [ -z "$ROM_NAME" ]; then
    raw_lin=$(grep -m1 -h -iE "^ro\.lineage\.(display\.)?version=" $BUILD_PROP_FILES 2>/dev/null | head -n1 | cut -d= -f2)
    if [ -n "$raw_lin" ]; then
      raw_lin="${raw_lin#v}"
      raw_lin="${raw_lin#V}"
      ROM_NAME="LineageOS (v$raw_lin)"
      ROM_TYPE="Custom AOSP"
    elif grep -q -m1 -i "lineage" $BUILD_PROP_FILES 2>/dev/null; then
      ROM_NAME="LineageOS"
      ROM_TYPE="Custom AOSP"
    fi
  fi

  if [ -z "$ROM_NAME" ]; then
    raw_axi=$(grep -m1 -h -iE "^ro\.axion\.(display\.)?version=" $BUILD_PROP_FILES 2>/dev/null | head -n1 | cut -d= -f2)
    if [ -n "$raw_axi" ]; then
      raw_axi="${raw_axi#v}"
      raw_axi="${raw_axi#V}"
      ROM_NAME="Axion OS (v$raw_axi)"
      ROM_TYPE="Custom AOSP"
    elif grep -q -m1 -i "axion" $BUILD_PROP_FILES 2>/dev/null; then
      ROM_NAME="Axion OS"
      ROM_TYPE="Custom AOSP"
    fi
  fi

  if [ -z "$ROM_NAME" ]; then
    raw_evo=$(grep -m1 -h -iE "^ro\.evolution\.(display\.)?version=" $BUILD_PROP_FILES 2>/dev/null | head -n1 | cut -d= -f2)
    if [ -n "$raw_evo" ]; then
      raw_evo="${raw_evo#v}"
      raw_evo="${raw_evo#V}"
      ROM_NAME="Evolution X (v$raw_evo)"
      ROM_TYPE="Custom AOSP"
    elif grep -q -m1 -i "evolution" $BUILD_PROP_FILES 2>/dev/null; then
      ROM_NAME="Evolution X"
      ROM_TYPE="Custom AOSP"
    fi
  fi
fi

# Layer 3: Filesystem package / priv-app directory inspection
if [ -z "$ROM_NAME" ]; then
  for p in /system /system_ext /product /system/system_ext /system/product; do
    if [ -d "$p/priv-app/crDroidSettings" ] || [ -d "$p/app/crDroidSettings" ] || [ -d "$p/priv-app/crDroid" ] || [ -d "$p/priv-app/crDroidParts" ] || [ -f "$p/etc/permissions/org.crdroid.xml" ]; then
      ROM_NAME="crDroid"
      ROM_TYPE="Custom AOSP"
      break
    elif [ -d "$p/priv-app/LineageParts" ] || [ -d "$p/priv-app/LineageSettings" ] || [ -f "$p/etc/permissions/org.lineageos.xml" ]; then
      ROM_NAME="LineageOS"
      ROM_TYPE="Custom AOSP"
      break
    elif [ -d "$p/priv-app/AxionSettings" ] || [ -d "$p/priv-app/AxionParts" ] || [ -f "$p/etc/permissions/org.axion.xml" ]; then
      ROM_NAME="Axion OS"
      ROM_TYPE="Custom AOSP"
      break
    elif [ -d "$p/priv-app/Evolver" ] || [ -d "$p/priv-app/EvolutionSettings" ]; then
      ROM_NAME="Evolution X"
      ROM_TYPE="Custom AOSP"
      break
    fi
  done
fi

# Layer 4: Android Package Manager (pm list packages)
if [ -z "$ROM_NAME" ] && command -v pm >/dev/null 2>&1; then
  pkgs=$(pm list packages 2>/dev/null)
  if echo "$pkgs" | grep -qiE "org\.crdroid|com\.crdroid|crdroid"; then
    ROM_NAME="crDroid"; ROM_TYPE="Custom AOSP"
  elif echo "$pkgs" | grep -qi "org.lineageos"; then
    ROM_NAME="LineageOS"; ROM_TYPE="Custom AOSP"
  elif echo "$pkgs" | grep -qi "org.axion"; then
    ROM_NAME="Axion OS"; ROM_TYPE="Custom AOSP"
  elif echo "$pkgs" | grep -qi "com.evolution"; then
    ROM_NAME="Evolution X"; ROM_TYPE="Custom AOSP"
  elif echo "$pkgs" | grep -qi "org.pixelos"; then
    ROM_NAME="PixelOS"; ROM_TYPE="Custom AOSP"
  elif echo "$pkgs" | grep -qi "org.derpfest"; then
    ROM_NAME="DerpFest"; ROM_TYPE="Custom AOSP"
  elif echo "$pkgs" | grep -qi "org.rising"; then
    ROM_NAME="RisingOS"; ROM_TYPE="Custom AOSP"
  elif echo "$pkgs" | grep -qi "org.matrixx"; then
    ROM_NAME="Project Matrixx"; ROM_TYPE="Custom AOSP"
  fi
fi

# Check Generic AOSP / GSI
if [ -z "$ROM_NAME" ]; then
  if echo "$all_search" | grep -qiE "aosp|vanilla|gsi"; then
    ROM_NAME="AOSP Puro / GSI"
    ROM_TYPE="Custom AOSP"
  elif [ "$REAL_MANUF" = "Xiaomi" ] || [ "$REAL_MANUF" = "Redmi" ] || [ "$REAL_MANUF" = "POCO" ]; then
    if [ -z "$(getprop ro.miui.ui.version.name 2>/dev/null)" ] && [ -z "$(getprop ro.mi.os.version.name 2>/dev/null)" ] && [ ! -d "/system/priv-app/MiuiSystemUI" ] && [ ! -d "/product/priv-app/MiuiSystemUI" ]; then
      ROM_NAME="AOSP Custom / GSI"
      ROM_TYPE="Custom AOSP"
    fi
  elif [ "$REAL_MANUF" = "Samsung" ]; then
    if [ -z "$(getprop ro.build.version.oneui 2>/dev/null)" ] && [ ! -d "/system/priv-app/SecSettings" ]; then
      ROM_NAME="AOSP Custom / GSI"
      ROM_TYPE="Custom AOSP"
    fi
  fi
fi

# ── B. Check Stock OEM or Custom Stock Port ──
if [ -z "$ROM_NAME" ]; then
  # 1. Samsung OneUI
  oneui_ver=$(getprop ro.build.version.oneui 2>/dev/null)
  if [ -n "$oneui_ver" ] || [ -d "/system/priv-app/SecSettings" ] || [ -f "/system/etc/floating_feature.xml" ]; then
    # Calculate OneUI major.minor from hex if needed
    formatted_oneui=""
    if [ -n "$oneui_ver" ]; then
      if [ "$oneui_ver" -ge 10000 ] 2>/dev/null; then
        oneui_major=$((oneui_ver / 10000))
        oneui_minor=$(((oneui_ver % 10000) / 100))
        formatted_oneui=" $oneui_major.$oneui_minor"
      else
        formatted_oneui=" $oneui_ver"
      fi
    fi
    ROM_NAME="Samsung OneUI${formatted_oneui}"

    # Check if it is a Port / Custom Stock
    if [ "$REAL_MANUF" != "Samsung" ] || echo "$BUILD_DISPLAY" | grep -qiE "noble|unica|lemonui|floyd|beyond"; then
      ROM_TYPE="Custom Stock (Port)"
    else
      ROM_TYPE="Stock OEM"
    fi

  # 2. Xiaomi HyperOS / MIUI
  elif [ -n "$(getprop ro.mi.os.version.name 2>/dev/null)" ]; then
    hyper_ver=$(getprop ro.mi.os.version.name 2>/dev/null)
    ROM_NAME="Xiaomi HyperOS ($hyper_ver)"
    if echo "$BUILD_DISPLAY $BUILD_DESC" | grep -qiE "xiaomi\.eu|eliterom|globe|hellas"; then
      ROM_TYPE="Custom Stock (Modificada)"
    elif [ "$REAL_MANUF" != "Xiaomi" ] && [ "$REAL_MANUF" != "Redmi" ] && [ "$REAL_MANUF" != "POCO" ]; then
      ROM_TYPE="Custom Stock (Port)"
    else
      ROM_TYPE="Stock OEM"
    fi

  elif [ -n "$(getprop ro.miui.ui.version.name 2>/dev/null)" ] || [ -d "/system/priv-app/MiuiSystemUI" ]; then
    miui_ver=$(getprop ro.miui.ui.version.name 2>/dev/null)
    ROM_NAME="Xiaomi MIUI (${miui_ver:-Stock})"
    if echo "$BUILD_DISPLAY $BUILD_DESC" | grep -qiE "xiaomi\.eu|eliterom|globe|hellas"; then
      ROM_TYPE="Custom Stock (Modificada)"
    elif [ "$REAL_MANUF" != "Xiaomi" ] && [ "$REAL_MANUF" != "Redmi" ] && [ "$REAL_MANUF" != "POCO" ]; then
      ROM_TYPE="Custom Stock (Port)"
    else
      ROM_TYPE="Stock OEM"
    fi

  # 3. Realme UI / ColorOS / OxygenOS
  elif [ -n "$(getprop ro.oplus.image.my_manifest 2>/dev/null)" ] || [ -d "/my_product" ] || echo "$raw_manuf" | grep -qiE "oppo|realme|oneplus|oplus"; then
    color_ver=$(getprop ro.build.version.opporom 2>/dev/null)
    [ -z "$color_ver" ] && color_ver=$(getprop ro.rom.version 2>/dev/null)
    
    if [ "$REAL_MANUF" = "Realme" ] || echo "$raw_brand" | grep -qi "realme"; then
      realme_ver=$(getprop ro.realme.version 2>/dev/null)
      ROM_NAME="Realme UI${realme_ver:+ $realme_ver}${color_ver:+ ($color_ver)}"
    elif [ "$REAL_MANUF" = "OnePlus" ] || echo "$raw_brand" | grep -qi "oneplus"; then
      oxy_ver=$(getprop ro.oxygen.version 2>/dev/null)
      ROM_NAME="OxygenOS${oxy_ver:+ $oxy_ver}${color_ver:+ ($color_ver)}"
    else
      ROM_NAME="ColorOS${color_ver:+ $color_ver}"
    fi

    if [ "$REAL_MANUF" != "Realme" ] && [ "$REAL_MANUF" != "OPPO" ] && [ "$REAL_MANUF" != "OnePlus" ]; then
      ROM_TYPE="Custom Stock (Port)"
    else
      ROM_TYPE="Stock OEM"
    fi

  # 4. Motorola Hello UI / MyUX
  elif [ "$REAL_MANUF" = "Motorola" ] || [ -n "$(getprop ro.mot.build.customerid 2>/dev/null)" ]; then
    if [ "${API_LEVEL:-0}" -ge 34 ] 2>/dev/null; then
      ROM_NAME="Motorola Hello UI"
    else
      ROM_NAME="Motorola MyUX"
    fi
    ROM_TYPE="Stock OEM"

  # 5. Google Pixel Stock
  elif [ "$REAL_MANUF" = "Google" ]; then
    ROM_NAME="Pixel Stock Experience"
    ROM_TYPE="Stock OEM"

  # 6. Vivo OriginOS / Funtouch OS
  elif [ -n "$(getprop ro.vivo.os.version 2>/dev/null)" ] || [ "$REAL_MANUF" = "Vivo" ] || [ "$REAL_MANUF" = "iQOO" ]; then
    vivo_os=$(getprop ro.vivo.os.version 2>/dev/null)
    [ -z "$vivo_os" ] && vivo_os=$(getprop ro.vivo.product.release 2>/dev/null)
    ROM_NAME="Vivo Funtouch/OriginOS (${vivo_os:-Stock})"
    ROM_TYPE="Stock OEM"

  # 7. Transsion HiOS / XOS
  elif [ -n "$(getprop ro.os.version.release 2>/dev/null)" ] || [ "$REAL_MANUF" = "Tecno" ] || [ "$REAL_MANUF" = "Infinix" ]; then
    hi_ver=$(getprop ro.os.version.release 2>/dev/null)
    ROM_NAME="Transsion HiOS/XOS (${hi_ver:-Stock})"
    ROM_TYPE="Stock OEM"

  # 8. Nothing OS
  elif [ -n "$(getprop ro.nothing.build.os.version 2>/dev/null)" ]; then
    n_ver=$(getprop ro.nothing.build.os.version 2>/dev/null)
    ROM_NAME="Nothing OS (${n_ver})"
    ROM_TYPE="Stock OEM"

  # 9. Asus ZenUI / ROG UI
  elif [ -n "$(getprop ro.asus.ui.version 2>/dev/null)" ] || [ "$REAL_MANUF" = "ASUS" ]; then
    asus_ver=$(getprop ro.asus.ui.version 2>/dev/null)
    ROM_NAME="ASUS ZenUI/ROG UI (${asus_ver:-Stock})"
    ROM_TYPE="Stock OEM"

  # 10. Sony Xperia UI
  elif [ "$REAL_MANUF" = "Sony" ]; then
    ROM_NAME="Sony Xperia UI"
    ROM_TYPE="Stock OEM"

  # 11. Huawei EMUI / HarmonyOS & Honor MagicOS
  elif [ -n "$(getprop ro.honor.build.os 2>/dev/null)" ]; then
    ROM_NAME="Honor MagicOS ($(getprop ro.honor.build.os 2>/dev/null))"
    ROM_TYPE="Stock OEM"
  elif [ -n "$(getprop ro.build.version.emui 2>/dev/null)" ]; then
    ROM_NAME="Huawei EMUI ($(getprop ro.build.version.emui 2>/dev/null))"
    ROM_TYPE="Stock OEM"
  else
    ROM_NAME="Android Stock / AOSP"
    ROM_TYPE="Stock OEM"
  fi
fi

# ── 4. ROOT MANAGER & MOUNT STRATEGY ──
ROOT_MGR="Unknown Root"
ROOT_VER=""

# Determine active root manager: runtime env vars > running daemon > /data/adb/ files
_ACTIVE_ROOT=""
if [ "$KSU" = "true" ] || [ -n "$KSU_VER_CODE" ] || [ -n "$KSU_VER" ]; then
  _ACTIVE_ROOT="ksu"
elif [ "$APATCH" = "true" ] || [ -n "$APATCH_VER_CODE" ] || [ -n "$APATCH_VER" ]; then
  _ACTIVE_ROOT="apatch"
elif [ -n "$MAGISK_VER_CODE" ] || [ -n "$MAGISK_VER" ]; then
  _ACTIVE_ROOT="magisk"
elif pidof ksud >/dev/null 2>&1; then
  _ACTIVE_ROOT="ksu"
elif pidof apd >/dev/null 2>&1; then
  _ACTIVE_ROOT="apatch"
elif pidof magiskd >/dev/null 2>&1; then
  _ACTIVE_ROOT="magisk"
elif [ -d "/data/adb/ksu" ] || [ -f "/data/adb/ksud" ]; then
  _ACTIVE_ROOT="ksu"
elif [ -d "/data/adb/ap" ] || [ -f "/data/adb/apd" ]; then
  _ACTIVE_ROOT="apatch"
elif [ -d "/data/adb/magisk" ] || command -v magisk >/dev/null 2>&1; then
  _ACTIVE_ROOT="magisk"
fi

if [ "$_ACTIVE_ROOT" = "ksu" ]; then
  ksu_code=$(getprop ro.kernelsu.version 2>/dev/null)
  [ -z "$ksu_code" ] && [ -n "$KSU_VER" ] && ksu_code="$KSU_VER"
  [ -z "$ksu_code" ] && [ -x "/data/adb/ksud" ] && ksu_code=$(/data/adb/ksud -V 2>/dev/null | head -n1)
  [ -z "$ksu_code" ] && [ -f "/data/adb/ksu/version" ] && ksu_code=$(cat /data/adb/ksu/version 2>/dev/null)

  ksu_pkgs=""
  if command -v pm >/dev/null 2>&1; then
    ksu_pkgs=$(pm list packages 2>/dev/null | grep -iE "kernelsu|ksunext|sukisu|bakasu|resukisu|kowsu|wild|mksu")
  fi
  ksu_info=$(echo "$ksu_code $KSU_VER $ksu_pkgs" | tr '[:upper:]' '[:lower:]')

  if echo "$ksu_info" | grep -qiE "sukisu\.nova|sukisu.*nova" || [ -d "/data/data/com.sukisu.nova" ] || [ -d "/data/user/0/com.sukisu.nova" ] || [ -d "/data/user_de/0/com.sukisu.nova" ]; then
    ROOT_MGR="SukiSU Nova"
  elif echo "$ksu_info" | grep -qiE "sukisu\.ultra|sukisu.*ultra" || [ -d "/data/data/com.sukisu.ultra" ] || [ -d "/data/user/0/com.sukisu.ultra" ] || [ -d "/data/user_de/0/com.sukisu.ultra" ]; then
    ROOT_MGR="SukiSU Ultra"
  elif echo "$ksu_info" | grep -qiE "resukisu"; then
    ROOT_MGR="ReSukiSU"
  elif echo "$ksu_info" | grep -qiE "bakasu"; then
    ROOT_MGR="BakaSU"
  elif echo "$ksu_info" | grep -qiE "kowsu"; then
    ROOT_MGR="KowSU"
  elif echo "$ksu_info" | grep -qiE "sukisu"; then
    ROOT_MGR="SukiSU"
  elif echo "$ksu_info" | grep -qiE "ksunext|kernelsu.*next" || [ -d "/data/data/com.rifsxd.ksunext" ] || [ -d "/data/user/0/com.rifsxd.ksunext" ] || [ -d "/data/user_de/0/com.rifsxd.ksunext" ]; then
    ROOT_MGR="KernelSU Next"
  elif echo "$ksu_info" | grep -qiE "wild"; then
    ROOT_MGR="Wild KSU"
  elif echo "$ksu_info" | grep -qiE "mksu"; then
    ROOT_MGR="MKSU"
  else
    ROOT_MGR="KernelSU"
  fi
  ROOT_VER="${ksu_code:-${KSU_VER_CODE:-v1.0.0}}"
elif [ "$_ACTIVE_ROOT" = "apatch" ]; then
  ROOT_MGR="APatch"
  ap_v="$APATCH_VER"
  [ -z "$ap_v" ] && [ -x "/data/adb/apd" ] && ap_v=$(/data/adb/apd -V 2>/dev/null | head -n1)
  [ -z "$ap_v" ] && [ -f "/data/adb/ap/version" ] && ap_v=$(cat /data/adb/ap/version 2>/dev/null)
  [ -z "$ap_v" ] && [ -n "$APATCH_VER_CODE" ] && ap_v="v$APATCH_VER_CODE"
  ROOT_VER="${ap_v:-APatch}"
elif [ "$_ACTIVE_ROOT" = "magisk" ]; then
  mag_v=$(magisk -V 2>/dev/null)
  [ -z "$mag_v" ] && mag_v="$MAGISK_VER_CODE"
  mag_str=$(magisk -v 2>/dev/null)
  [ -z "$mag_str" ] && mag_str="$MAGISK_VER"
  if echo "$mag_str" | grep -qiE "kitsune|delta"; then
    ROOT_MGR="Kitsune Mask"
  elif echo "$mag_str" | grep -qi "alpha"; then
    ROOT_MGR="Magisk Alpha"
  elif [ -d "/data/data/io.github.huskydg.magisk" ] || [ -d "/data/user/0/io.github.huskydg.magisk" ]; then
    ROOT_MGR="Kitsune Mask"
  elif [ -d "/data/data/io.github.vvb2060.magisk" ] || [ -d "/data/user/0/io.github.vvb2060.magisk" ]; then
    ROOT_MGR="Magisk Alpha"
  else
    ROOT_MGR="Magisk"
  fi
  ROOT_VER="${mag_v:+v$mag_v}"
fi

# Mount Strategy
MOUNT_STRAT="Magic Mount"
if [ -d "/data/adb/modules/meta-hybrid_mount" ] && [ ! -f "/data/adb/modules/meta-hybrid_mount/disable" ]; then
  MOUNT_STRAT="Hybrid Mount"
elif [ -d "/data/adb/modules/hybrid_mount" ] && [ ! -f "/data/adb/modules/hybrid_mount/disable" ]; then
  MOUNT_STRAT="Hybrid Mount"
elif [ -d "/data/adb/modules/meta-magic_mount" ] && [ ! -f "/data/adb/modules/meta-magic_mount/disable" ]; then
  MOUNT_STRAT="Magic Mount (Metamodule)"
elif [ -d "/data/adb/modules/meta-nanomount" ] && [ ! -f "/data/adb/modules/meta-nanomount/disable" ]; then
  MOUNT_STRAT="NanoMount"
elif [ -d "/data/adb/modules/magisk_overlayfs" ] && [ ! -f "/data/adb/modules/magisk_overlayfs/disable" ]; then
  MOUNT_STRAT="OverlayFS (Magisk)"
elif grep -qE " (/system|/product|/system_ext|/vendor) overlay " /proc/mounts 2>/dev/null; then
  MOUNT_STRAT="OverlayFS"
elif [ "$_ACTIVE_ROOT" = "ksu" ] || [ "$_ACTIVE_ROOT" = "apatch" ]; then
  if [ -d "/data/adb/modules/meta-overlayfsx" ] || [ -d "/data/adb/modules/meta-overlayfs" ]; then
    MOUNT_STRAT="OverlayFS"
  fi
fi

# ── OUTPUT ──
case "$1" in
  json)
    cat <<EOF
{
  "manufacturer": "$REAL_MANUF",
  "brand_display": "$BRAND_DISPLAY",
  "model": "$MODEL",
  "device_code": "$DEVICE_CODE",
  "full_device_name": "$FULL_DEVICE_NAME",
  "android_version": "$ANDROID_VER",
  "api_level": "$API_LEVEL",
  "rom_name": "$ROM_NAME",
  "rom_type": "$ROM_TYPE",
  "root_manager": "$ROOT_MGR",
  "root_version": "$ROOT_VER",
  "mount_strategy": "$MOUNT_STRAT"
}
EOF
    ;;

  prop)
    cat <<EOF
DETECT_MANUFACTURER="$REAL_MANUF"
DETECT_BRAND="$BRAND_DISPLAY"
DETECT_MODEL="$MODEL"
DETECT_DEVICE_CODE="$DEVICE_CODE"
DETECT_FULL_NAME="$FULL_DEVICE_NAME"
DETECT_ANDROID_VER="$ANDROID_VER"
DETECT_API_LEVEL="$API_LEVEL"
DETECT_ROM_NAME="$ROM_NAME"
DETECT_ROM_TYPE="$ROM_TYPE"
DETECT_ROOT_MGR="$ROOT_MGR"
DETECT_ROOT_VER="$ROOT_VER"
DETECT_MOUNT_STRAT="$MOUNT_STRAT"
EOF
    ;;

  text|*)
    echo "╔════════════════════════════════════════════╗"
    echo "║     HARDWARE & SYSTEM DIAGNOSTICS          ║"
    echo "╠════════════════════════════════════════════╣"
    echo "  • Device       : $FULL_DEVICE_NAME"
    echo "  • Manufacturer : $BRAND_DISPLAY ($REAL_MANUF)"
    echo "  • OS Version   : Android $ANDROID_VER (API $API_LEVEL)"
    echo "  • ROM System   : $ROM_NAME ($ROM_TYPE)"
    echo "  • Root Manager : $ROOT_MGR $ROOT_VER ($MOUNT_STRAT)"
    echo "╚════════════════════════════════════════════╝"
    ;;
esac
exit 0
