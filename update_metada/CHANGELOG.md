## Magisk, KernelSU, KernelSU Next & APatch — Sound_And_Emoji_IOS

*  Systemlessly replaces Emoji and Sounds with iOS Style. Compatible with Magisk, KernelSU, KernelSU Next, and APatch.

# Changelogs

#### V2.0.62 — WebUI Overhaul, Fixes for Issues #10–#14, Android 17 / One UI 9 & Slim Hardlink Build
- **FIX (WebUI — Save & Reboot Freezes):** `config_manager.sh save_b64` now flushes `config.json`/`config.prop` immediately and launches `apply_config.sh` detached in the background; `confirmReboot()` skips redundant saves when no changes are pending; `reboot` runs asynchronously; removed `drop_caches` write that stalled Android WebView.
- **FIX (WebUI — Issue #10 Logs Tab Overflow):** Switched `.main-segmented-nav` to a 4-column CSS Grid with compact mobile styling (`<= 440px`) so all 4 tabs (`Sounds`, `Visual`, `Actions`, `Logs`) fit cleanly inside the container across PT/EN/ES/ZH.
- **FIX (Issue #10 — SukiSU Nova & KernelSU Fork Detection):** Replaced BRE `\|` alternation with POSIX `grep -qiE` across `device_detect.sh`, `customize.sh`, `dump_logs.sh`, and `service.sh` so `toybox grep` accurately detects `SukiSU Nova`, `SukiSU Ultra`, `ReSukiSU`, `BakaSU`, `KowSU`, `Wild KSU`, `MKSU`, and `KernelSU Next`.
- **FIX (Issue #10 — Messenger Emojis Reverting):** Re-enabled `chattr +i` strictly on `app_ras_blobs/FacebookEmoji.ttf` (file only, never directory) after `restorecon` in `service.sh` and its watcher daemon so Messenger cannot unlink/replace the iOS font.
- **FIX (Issue #10 — Realme / OPPO / OnePlus Audio):** Added automatic mirroring to OEM dynamic partitions (`/my_product`, `/my_stock`, `/my_heytap`, `/my_region`, `/my_carrier`, `/omc`, `/prism`, `/optics`) in `customize.sh`, removed live read-only partitions from `AUDIO_TARGETS`, and added ColorOS/RealmeUI/OxygenOS charging/wireless/camera aliases.
- **FIX (Issues #11 & #12 — HyperOS / Gboard / Snapchat):** Preserved `grep -qiE` for `DisableMiFontOverlay` and `fonts.xml` diagnostics, Gboard speech model preservation, and EmojiCompat/emoji2 cache cleanup.
- **COMPATIBILITY (Issue #13 — Android 17 / One UI 9):** Verified API-independent partition discovery and Samsung One UI 9.0 detection (`ro.build.version.oneui=90000`, API 37).
- **FIX (Issue #14 — Safe Uninstall on One UI 9):** Removed unrelated `chmod 755` on all apps' `files/fonts`, validated numeric `USERID` before `pm enable --user`, and kept safe `/data/fonts/files/*` cleanup without deleting `/data/fonts`.
- **FIX (Clean Logs):** Guarded all 40 `settings put/delete` calls in `apply_config.sh` behind a `SettingsProvider` Binder availability check (`safe_settings()`), eliminating `Failed transaction (2147483646)` spam.
- **SIZE & STORAGE OPTIMIZATION:** Reduced ZIP size from **204.21 MB → 71.41 MB (-65%)** by deduplicating `font_source/`, `NotoColorEmojiFlags.ttf`, and `NotoColorEmojiLegacy.ttf` (generated/linked on install). Added hardlink-deduplicated mirroring (`hl_copy`/`hl_copy_dir` with `cp -f` fallback) in `customize.sh` and `apply_config.sh` so on-disk font copies share a single inode.

#### Unreleased — Android 17 (API 37) and Samsung One UI 9 Compatibility (Issue #13)
- **COMPATIBILITY:** Declared Android 17 and One UI 9 support. Installer/runtime logic uses API-independent partition discovery and Samsung property/component detection; removed comments that implied an Android 16 ceiling.
- **FIX (Samsung audio paths):** Extended the runtime audio resolver in `service.sh`, `boot-completed.sh`, and `apply_config.sh` to search Samsung OMC, Prism, and Optics locations, matching the partitions detected during installation. Sound properties can now resolve the installed file when a Samsung ROM exposes audio only through those OEM paths.
- **VALIDATION NOTE:** One UI 9 support has not yet been verified on a physical Galaxy device.

#### Unreleased — Preserve Android Touch Sound Preference (Issue #10)
- **FIX:** Removed boot-time writes that forced `sound_effects_enabled=1`. The module continues to map configured dock/undock sound files, while Android and the user keep control of whether system touch effects are enabled.

#### V2.0.22 — 4-Layer Deep ROM Identification & Audit (crDroid, LineageOS, Axion OS, Evolution X)
- **FEAT (4-Layer Deep ROM Identification):** Upgraded ROM identification from single-property queries to a comprehensive 4-layer detection engine across `customize.sh`, `service.sh`, and `dump_logs.sh`:
  - **Layer 1 (Property Service):** Queries `ro.crdroid.display.version`, `ro.crdroid.version`, `ro.crdroid.build.version`, `ro.crdroid.device`, `ro.lineage.display.version`, `ro.axion.display.version`, `ro.evolution.display.version`, `ro.build.description`, `ro.build.flavor`, and `ro.modversion`.
  - **Layer 2 (Direct build.prop Filesystem Inspection):** Directly scans `/system/build.prop`, `/system_ext/build.prop`, `/product/build.prop`, and `/vendor/build.prop` on disk, bypassing any SELinux property context restrictions or unexported prop definitions.
  - **Layer 3 (Filesystem Package & Priv-App Directories):** Checks for presence of ROM-specific control hubs (e.g. `/system_ext/priv-app/crDroidSettings`, `/system/priv-app/LineageParts`, `/system_ext/priv-app/AxionSettings`, `/system_ext/priv-app/Evolver`).
  - **Layer 4 (Package Manager):** Scans installed system packages via `pm list packages` for `org.crdroid.settings`, `org.lineageos.settings`, `org.axion`, etc.
- **NEW (ROM Identification Audit in Diagnostics):** Added section `[1b. ROM IDENTIFICATION AUDIT]` in both `service.sh` and `dump_logs.sh`, logging all raw queried ROM properties, matched build.prop lines, installed ROM package IDs, and priv-app directories for 100% technical transparency.
- **ZERO REGRESSIONS:** Preserves all existing hardware mappings, audio paths, and emoji font overlays.

#### V2.0.21 — Dynamic Custom AOSP ROM Name Detection & Diagnostic Transparency
- **FEAT (Dynamic Custom AOSP ROM Detection in Installer):** Replaced static `(Axion OS / AOSP)` installer notification in `customize.sh` with granular dynamic detection across major AOSP custom ROMs. The installer now accurately identifies and reports the exact running ROM name and version (e.g. `crDroid`, `LineageOS`, `Axion OS`, `Evolution X`, `PixelOS`, `RisingOS`, `Project Matrixx`, `DerpFest`, `Paranoid Android / AOSPA`, `ArrowOS`, `Havoc-OS`, `SparkOS`, `CalyxOS`, `GrapheneOS`, etc.) via system properties (`ro.crdroid.version`, `ro.lineage.version`, `ro.axion.version`, `ro.evolution.version`, `ro.modversion`, and `ro.build.display.id`), eliminating misleading Axion OS labeling on crDroid and other ROMs.
- **IMPROVED (Custom ROM Field in Diagnostic Reports):** Added a dedicated `Custom ROM` entry to the Executive Health Summary in both `service.sh` and `dump_logs.sh`, reporting the specific custom ROM name alongside OEM hardware info and root manager metrics.
- **ACCURACY & ZERO FALSE POSITIVES:** All changes strictly preserve existing hardware OEM audio and emoji font compatibility mappings while delivering 100% truthful, surgical logging.

#### V2.0.20 — Advanced Engineering Audit: Metamodule Discovery, AOSP Accuracy & Performance
- **FIX (Metamodule Discovery in Diagnostics):** Upgraded metamodule detection in `service.sh` and `dump_logs.sh` from an obsolete static path list to dynamic discovery (`metamodule=1` in `module.prop` and pattern matching `meta-*`, `*overlayfs*`). Eliminates false negative where active metamodules like `meta-overlayfsx` (OverlayFS Enhanced) were reported as "None detected".
- **FIX (AOSP vs OEM Accuracy in Installer):** In `customize.sh`, separated genuine OEM skin detection from device hardware mapping. On AOSP custom ROMs running on Xiaomi, POCO, Redmi, Samsung, or OPPO hardware, the installer now accurately logs hardware compatibility mapping without mislabeling the AOSP ROM as "Xiaomi/MIUI/HyperOS" or "Samsung/OneUI".
- **FIX (MiFontOverlay False Alarm on AOSP):** In `service.sh` and `dump_logs.sh`, guarded `MiFontOverlay` status check to only run when HyperOS or MIUI framework properties are active. On AOSP ROMs and other OEMs, it now reports `N/A (AOSP / Not HyperOS — not required)` instead of a false "NOT FOUND" warning.
- **FIX (Pre-mount EmojiCompat Early Defense):** Added `files/fonts/`, `no_backup/*emoji*`, and `files/emoji_metadata*` cleanup to `post-fs-data.sh`, guaranteeing Gboard cannot load stale cached fonts even on earliest boot stage before `service.sh` runs.
- **PERFORMANCE (Instant Post-Mount SELinux Relabeling):** Replaced slow sequential `find -exec chcon` loop in `post-mount.sh` with single fast recursive `chcon -R`, slashing pre-boot module staging time from ~4000ms down to ~15ms.

#### V2.0.19 — Fix gbl_root_canoe False Positive Detection
- **FIX (False Positive gbl_root_canoe Detection):** Removed the `green boot state + root` heuristic from the canoe detection logic. KernelSU NEXT preserves the verified boot chain (`ro.boot.verifiedbootstate=green`) without breaking it, which is completely normal behavior — NOT an indicator of `gbl_root_canoe`. This heuristic caused false positive canoe warnings on devices like POCO X6 Pro running AOSP ROMs with KernelSU NEXT. Detection now relies solely on concrete evidence: `efisp` partition existence and canoe module directory presence.
- **IMPROVED (Diagnostic Messages):** Updated diagnostic reports in `service.sh` and `dump_logs.sh` to correctly label `green+root` as normal KernelSU NEXT behavior instead of suggesting a fake locked bootloader.

#### V2.0.18 — Fix Gboard Emoji Panel + Snapchat + EmojiCompat Global Cleanup (Issue #12)
- **FIX (Issue #12 — Gboard Emoji Keyboard Panel Still Showing Stock Emojis):** Fixed critical issue where Gboard's emoji picker panel displayed Google stock emojis even though app text rendering showed iOS emojis correctly. Root cause: Gboard downloads a stock `NotoColorEmoji` font via Google Play Services `EmojiCompat` into `files/fonts/`, which takes priority over the system font for the emoji keyboard panel. The module now cleans `files/fonts/`, `no_backup/*emoji*`, and `files/emoji_metadata*` from Gboard on both installation and boot.
- **FIX (Issue #12 — Snapchat Emojis Not Changing):** Snapchat uses `androidx.emoji2` which caches stock emoji fonts from GMS. Added global EmojiCompat cache cleanup that scans ALL installed apps and removes cached emoji fonts from `files/fonts/` directories, forcing apps to fall back to the system iOS emoji font.
- **NEW (EmojiCompat / emoji2 Global Cache Cleanup):** Added `clean_emojicompat_caches()` function in `service.sh` that runs on every boot after global emoji replacement. Scans all apps in `/data/data/` and `/data/user/` for EmojiCompat font caches (`files/fonts/`) and emoji metadata in `no_backup/`. Skips GMS itself (font provider). Force-stops Snapchat and Google Messages to reload fonts.
- **NEW (Installation-time EmojiCompat Cleanup):** Added matching EmojiCompat cleanup in `customize.sh` during module installation. Cleans `files/fonts/` across all installed apps and force-stops Snapchat.
- **IMPROVED (Gboard Diagnostic):** Added `compat_fonts` count to the Gboard diagnostic report, tracking cached EmojiCompat fonts in `files/fonts/` alongside existing `emoji_db`, `emoji_files`, and `speech_models` metrics.

#### V2.0.17 — HyperOS 3/4 Compatibility & gbl_root_canoe Support
- **FIX (HyperOS 3/4 — Emojis Not Replacing on Xiaomi):** Fixed critical issue where iOS emojis were ignored on Xiaomi devices running HyperOS 3/4 (MIUI 15+). Xiaomi's proprietary `MiFontOverlay` Zygote service forces original fonts in memory, bypassing all filesystem-level replacements. The module now detects this condition during installation, warns the user, and provides clear instructions to install the required companion module `DisableMiFontOverlay` (by YuKongA) + Zygisk.
- **FIX (HyperOS `fonts_customization.xml` Override):** HyperOS uses `/product/etc/fonts_customization.xml` with higher priority than standard `fonts.xml`, explicitly referencing `MiuiColorEmoji.ttf`. The module now generates a safe overlay of this XML file during installation, replacing Xiaomi emoji font references (`MiuiColorEmoji.ttf` → `NotoColorEmoji.ttf`, `MiuiEx.ttf` → `NotoColorEmoji.ttf`) with 6-layer validation (backup, sed substitution, XML well-formedness check, font reference verification, size validation, automatic rollback on failure).
- **FIX (gbl_root_canoe Compatibility — Fake Locked Bootloader):** Added full detection and support for `gbl_root_canoe`, the EDK2-based Snapdragon 8 Gen5/Elite rooting tool that simulates a locked bootloader. The module now detects canoe presence via efisp partition, module directory, and verified-boot + root state heuristics, checks kernel OverlayFS support (`/proc/filesystems`), and verifies metamodule availability — warning users of specific requirements.
- **NEW (Extended HyperOS Cache Cleanup):** Added aggressive HyperOS-specific cache clearing across `post-fs-data.sh` and `service.sh`: `/data/fonts/config/` directory, Xiaomi Theme Manager caches (`com.android.thememanager`), theme default emoji files (`/data/system/theme/fonts/default`), and APEX font caches. All cleanup is guarded by HyperOS property checks — non-Xiaomi devices are completely unaffected.
- **NEW (HyperOS Diagnostic Reporting):** Extended the diagnostic report in `service.sh` and `dump_logs.sh` with a dedicated HyperOS section: MiFontOverlay status, `fonts_customization.xml` MIUI emoji reference audit, gbl_root_canoe detection, OverlayFS kernel support verification, and `/data/fonts/config/` status.
- **NEW (SEPolicy Rules for HyperOS):** Added additive SELinux `allow` rules for `system_server` → `product_file`, `zygote` → `system_file`, and `platform_app`/`priv_app` → `product_file` access. Rules are silently ignored on devices where these types don't exist.
- **NEW (README — HyperOS & gbl_root_canoe Documentation):** Added dedicated requirements sections for HyperOS 3/4 (DisableMiFontOverlay + Zygisk) and gbl_root_canoe users, plus two new troubleshooting entries.

#### V2.0.16 — Unified Logging & Diagnostic System + Automated Log Bundle Export
- **UNIFIED LOGGING & DIAGNOSTICS:** Upgraded the entire module's logging subsystem into a unified diagnostic infrastructure across all lifecycle stages:
  - **`customize.sh` (Installation):** Added persistent `$MODPATH/install.log` capturing root manager details, metamodule status, device properties, audio candidate scans, and OEM font mappings.
  - **`post-fs-data.sh` (Pre-mount):** Added structured `$MODDIR/post-fs-data.log` tracking dynamic font locks (`/data/fonts/files`), font_config removals, GMS cache wipes, Messenger cache sweeps, Gboard emoji database clearing, and Xiaomi theme cache cleanup.
  - **`post-mount.sh` (Post-mount):** Added `$MODDIR/post-mount.log` logging SELinux context enforcement across `/system`, `/product`, and `/system_ext`.
  - **`boot-completed.sh` (Boot Completed):** Added log rotation (>100KB rollover) and structured stage tags.
  - **`service.sh` (Runtime Service):** Added log rotation (>200KB rollover) and automated report consolidation.
- **AUTOMATED DIAGNOSTIC BUNDLE GENERATION:** At the conclusion of late-start services, `service.sh` automatically compiles a unified diagnostic report (`diagnostic_report.log`) featuring:
  - Executive Health Summary (System emoji health, Product emoji health, Audio health, Gboard database status, Faster Voice Typing model preservation).
  - Hardware & OS Fingerprint (Device model, Android version, SDK, Security Patch, MIUI/HyperOS/OneUI skin versions, Root manager, Metamodules).
  - Partition & Symlink Architecture matrix (`/product`, `/system_ext`, `/vendor`, `/odm`, `/oem`).
  - OverlayFS & Mount Subsystem audit.
  - Font XML inspection (`fonts.xml`, `font_fallback.xml`, `fonts_customization.xml`).
  - Byte-by-byte font asset size comparison table against reference iOS fonts.
  - Aggregated stage logs (Install, Post-FS-Data, Post-Mount, Boot-Completed, Service).
- **ONE-CLICK USER ACCESSIBILITY (Zero-Root Log Sharing):** The diagnostic bundle is automatically exported to `/sdcard/Download/Sound_And_Emoji_IOS_diagnostic.log` and `/sdcard/Sound_And_Emoji_IOS_diagnostic.log`. Users can now attach the complete diagnostic file directly to GitHub issues using their standard phone Files/Downloads app without needing a root file explorer or terminal emulator.
- **ON-DEMAND DIAGNOSTIC TOOL (`dump_logs.sh`):** Added a standalone root utility script in the module root (`/data/adb/modules/Sound_And_Emoji_IOS/dump_logs.sh`). Developers and users can run `su -c sh /data/adb/modules/Sound_And_Emoji_IOS/dump_logs.sh` anytime from Termux or ADB shell to generate an instant diagnostic report.

#### V2.0.15 — Fix for Xiaomi HyperOS Primary Emoji Font (MiuiColorEmoji.ttf) & Gboard Database Re-indexing
- **FIX (Issue #11 — Emojis Not Showing in Gboard/Messaging on Xiaomi HyperOS):** Fixed critical issue where Xiaomi HyperOS devices continued showing stock Android emojis across Gboard, Google Messages, Google Voice, and the system UI while emojis only worked in Facebook Messenger.
- **ROOT CAUSE (Xiaomi HyperOS Font Fallback Chain):** In Xiaomi's `fonts.xml` (or `font_fallback.xml`), `<family lang="und-Zsye">` designates `MiuiColorEmoji.ttf` as the primary emoji font with higher priority over `NotoColorEmoji.ttf`. In previous releases, only `MiuiEmoji.ttf` was mapped, leaving `MiuiColorEmoji.ttf` unreplaced in `/system/fonts` and `/product/fonts`. Consequently, Android's font engine on HyperOS loaded the unreplaced stock `MiuiColorEmoji.ttf`.
- **COMPLETE OEM EMOJI MAPPING:** Explicitly mapped both `MiuiColorEmoji.ttf` and `MiuiEmoji.ttf` in `customize.sh` and across all partition layers (`/system/fonts`, `/product/fonts`, `/system_ext/fonts`). Also added fallback OEM links for LG (`LGNotoColorEmoji.ttf`), OnePlus (`OnePlusEmoji.ttf`), Huawei (`HuaweiColorEmoji.ttf`), and HTC (`HTC_ColorEmoji.ttf`).
- **GBOARD DATABASE RE-INDEXING (PRESERVING VOICE TYPING):** In `post-fs-data.sh` and `service.sh`, added boot-time cleanup of Gboard's internal SQLite emoji database (`databases/bundled_emoji_provider*`). This forces Gboard to compile its emoji palette directly from the freshly mounted iOS font, while strictly preserving speech models (`superpacks/speech*`, `ondevice_recognizer*`) so Faster Voice Typing remains 100% functional.
- **XIAOMI THEME MANAGER CACHE CLEANUP:** Added automated cache clearing and replacement for Xiaomi Theme Manager font directories (`/data/system/theme/fonts`, `/data/system/theme_magic/fonts`), ensuring active themes cannot override the system iOS emoji font.
- **EXPANDED BOOT DIAGNOSTICS:** Added verification and file size logging for `MiuiColorEmoji.ttf` and `MiuiEmoji.ttf` across `/system/fonts` and `/product/fonts` in `service.log`.

#### V2.0.14 — Fix for KernelSU / APatch / Meta-OverlayFS / Hybrid Mount Collision & Xiaomi HyperOS Emojis
- **FIX (Issue #11 — Emojis Not Showing Systemwide on KernelSU/APatch):** Fixed critical issue where modules failed to mount in `meta-overlayfs` (OverlayFS MetaModule) and `meta-hybrid_mount` (Hybrid Mount) with error 22 (EINVAL) or path conflicts, resulting in emojis only working in Facebook Messenger and stock Android/OEM emojis persisting systemwide.
- **ROOT CAUSE (Nested Mount Collision):** In `customize.sh`, the installer previously duplicated files into both `$MODPATH/product` (root level) AND `$MODPATH/system/product` (nested), and both `$MODPATH/system_ext` AND `$MODPATH/system/system_ext`. On modern Android with standalone dynamic partitions, mounting both `/system` (containing `/system/product`) and standalone `/product` caused a nested overlay collision, prompting Hybrid Mount (Kasumi) and Meta-OverlayFS to reject and fail the module.
- **INTELLIGENT PARTITION RECONCILIATION:**
  - **KernelSU / APatch / MetaModule:** Organizes clean standalone partitions (`$MODPATH/product`, `$MODPATH/system_ext`, `$MODPATH/system`) and surgically deletes conflicting nested directories (`$MODPATH/system/product` and `$MODPATH/system/system_ext`). Eliminates all mount collisions while ensuring all audio and fonts are present on their respective partition layers.
  - **Magisk:** Unifies all partition payloads strictly under `$MODPATH/system/` (matching Magisk's official systemless partition standard) and removes loose root-level folders.
- **RELIABLE XIAOMI HYPEROS EMOJI MAPPING:** Expanded Xiaomi/MIUI/HyperOS detection to inspect `ro.product.manufacturer` and `ro.product.brand` (`xiaomi`, `redmi`, `poco`), guaranteeing `MiuiEmoji.ttf` is always linked in both `/system/fonts` and `/product/fonts` even on custom ROMs or UEFI bootloaders like `gbl_root_canoe`.
- **RELIABLE APATCH & METAMODULE DETECTION:** Added explicit detection flags for `APatch` and `meta-hybrid_mount` during installation.

#### V2.0.13 — Fix for Gboard Faster Voice Typing & Non-Destructive Emoji Cache Cleanup
- **FIX (Faster Voice Typing / Digitação por Voz do Gboard):** Fixed critical issue where on-device Faster Voice Typing disappeared or stopped functioning in Gboard after module installation and across device reboots.
- **ROOT CAUSE (Indiscriminate Superpacks Purge on Boot):** In `service.sh`, `rm -rf "$gboard_dir/files/superpacks"*` ran on every boot. Google Superpacks manages dynamic neural assets for on-device voice recognition (`speech` / `ondevice_recognizer`, ~85MB) in addition to emojis. Deleting the entire directory wiped offline speech models on every reboot, causing Gboard's internal superpacks database to desynchronize and hide the offline voice typing option.
- **ROOT CAUSE (Destructive `pm clear` on Install):** In `customize.sh`, `pm clear com.google.android.inputmethod.latin` wiped the entire application state, revoking runtime Microphone permissions, clearing Google Phenotype feature rollout flags, and deleting offline voice models.
- **PRESERVE SPEECH & LANGUAGE MODELS:** In `service.sh`, boot-time cleanup is now strictly restricted to emoji superpacks (`rm -rf "$gboard_dir/files/superpacks/emoji"*`), preserving offline speech recognition models (`speech`), neural swipe models (`delight5`), and superpacks metadata.
- **SURGICAL EMOJI CACHE WIPE ON INSTALL:** In `customize.sh`, completely removed `pm clear` and full directory purge. Installation now surgically purges only emoji-specific caches (`databases/bundled_emoji_provider*`, `files/emoji*`, `files/superpacks/emoji*`, `app_textures*`, `cache*`), instantly applying iOS emojis and default yellow skin tone without resetting microphone permission, user dictionary, keyboard preferences, or Faster Voice Typing models.

#### V2.0.12 — Definitive Fix for Yellow Skin Tone & Missing Emojis (Issue #8)
- **FIX (Issue #8 — Missing Yellow Hand Emojis & Missing ❤️ ☠️ ⁉️ on Gboard):** Completely restored default yellow skin tone options for all hand emojis (🖐️, ✌️, ☝️, ✍️), person in suit levitating (🕴️), bunny people (👯‍♂️, 👯‍♀️), and restored missing standalone emojis like red heart (❤️), skull and crossbones (☠️), and exclamation question mark (⁉️) in Gboard.
- **CLEAN CMAP FORMAT 14 INTEGRATION:** Replaced CMAP tables with the official OpenType standard dual-table layout: Table 0 as Format 14 (Unicode Variation Sequences, 371 default UVS records for `0xFE0F`) and Table 1 as Format 12 (`platformID=3, platEncID=10`). Removed artificial `FE0F`/`FE0E` character mappings and artificial GSUB ligatures that interfered with Android Minikin's native shaper.
- **DISABLE GMS FONTS PROVIDER:** In `service.sh`, disabled `com.google.android.gms.fonts.provider.FontsProvider` across all users. This prevents Google Play Services from serving Google's stock emoji metadata to Gboard, forcing Gboard to strictly use the system's iOS emoji font.
- **GBOARD COMPLETE STORAGE DATA WIPE ON INSTALL:** Added complete storage data clearing (`pm clear` and full app directory purge) of Gboard in `customize.sh` exclusively during module installation. Guarantees Gboard starts 100% fresh with the new font, restored yellow menu, and all emojis without requiring manual intervention.
- **AUTOMATIC GBOARD CACHE FLUSH ON BOOT:** Added automatic clearing of Gboard's layout, superpacks, and emoji caches during boot in `service.sh`. Gboard re-indexes the font immediately after the system boots.

#### V2.0.11 — Restored Default Yellow Skin Tones & Unicode Variation Sequences (UVS Format 14)
- **FIX (Issue #10 — Missing Yellow Skin Tone on Gboard):** Fixed hand emojis (🖐️, ✌️, ☝️, ✍️) and person emojis (🕴️, 👯‍♂️, 👯‍♀️) displaying only 5 light-to-dark skin tones in Gboard's popup with the default yellow option missing, causing them to lock onto light skin tone.
- **ROOT CAUSE (Minikin `Paint.hasGlyph` Validation):** Android's text shaping and font engine (Minikin) validates whether an emoji supports emoji presentation (`U+FE0F`) via `FontFamily::hasGlyph(codepoint, 0xFE0F)`. Minikin strictly queries the font's OpenType `cmap` **Format 14 (Unicode Variation Sequences - UVS)** subtable. Because the previous font lacked Format 14 cmap and `uniFE0F` mapping, Minikin returned `false` for `hasGlyph` on base emojis with `FE0F`. Consequently, Gboard assumed the font could not render the neutral yellow base emoji, hid the yellow option from the variant popup tray, and defaulted to Fitzpatrick 1-2 (Light Skin).
- **OPENTYPE FORMAT 14 CMAP INJECTION:** Embedded a fully compliant OpenType `cmap` Format 14 subtable (`platformID=0, platEncID=5`) mapping all 356 Unicode emoji variation sequence bases for `0xFE0F` to Default UVS.
- **VARIATION SELECTOR GLYPHS & GSUB LIGATURES:** Added `uniFE0F` and `uniFE0E` zero-width glyphs to `glyphOrder` and `hmtx`, mapped them in Format 12 cmap (`platformID=0, platEncID=4` and `platformID=3, platEncID=10`), and added 356 base + `uniFE0F` and 592 ZWJ + `uniFE0F` ligatures to `GSUB` lookup 0. Now `hasGlyph` returns `true` for all emojis, fully restoring the neutral yellow option in Gboard.

#### V2.0.10 — iOS Flag Emojis & Authentic Apple Styling
- **FIX (Issue #8 — Flag Emojis Still Stock Android):** Replaced all flag bitmaps inside `NotoColorEmoji.ttf` with genuine Apple iOS flag bitmaps sourced from `AppleColorEmoji.ttf`.
- **ROOT CAUSE:** The module's previous base font contained Google-designed flag bitmaps (Copyright 2022 Google Inc., Version 2.051). Even though regular emojis were iOS-style, flags always rendered in Android style because Android's Minikin font engine routes all flags to `NotoColorEmojiFlags.ttf` via `und-Zsye`.
- **OPTICAL SIZING & ALIGNMENT:** All Apple 96×96 emoji assets are uniformly resized to 128×128 (exact 4/3 ratio matching regular Apple emojis like smileys) and placed on the standard 136×128 transparent canvas at horizontal offset (4, 0). Preserves 100% of Apple's original designer proportions, margins, optical baselines, and wave curves without distortion (including square flags like Switzerland 🇨🇭 and Vatican 🇻🇦, and unique shapes like Nepal 🇳🇵).
- **TERRITORY MAPPINGS:** All 10 uninhabited/outlying territories (UM, CP, EA, DG, AC, TA, HM, SJ, BV, MF) are mapped to their authentic iOS equivalents (UM → US, CP → FR, EA → ES, DG → IO, AC/TA → SH, HM → AU, SJ/BV → NO, MF → FR).
- **SPECIAL FLAGS:** All 11 special flags (England, Scotland, Wales, Rainbow, Transgender, Pirate, Chequered, Triangular, Crossed, White, Black) perfectly updated. Total 270 flags replaced — 0 Google flags remaining.
- **CLEANUP:** Removed separate pre-built `NotoColorEmojiFlags.ttf` and dynamic font injection; `customize.sh` mirrors the complete font to all partitions, and `post-fs-data.sh` / `service.sh` lock `/data/fonts/files/` (`chattr +i`) so the `/system/fonts/` overlay always wins.

#### V2.0.7 — OxygenOS/ColorOS Camera Fix (OPPO/OnePlus/Realme)
- **FIX (Issue #7 — Camera Breaks on OxygenOS/ColorOS):** The module was unconditionally overriding 5 camera sound system properties (`ro.config.camera_sound`, `ro.config.camera_focus_sound`, `ro.config.camera_record_start`, `ro.config.camera_record_stop`, `ro.config.shutter_sound`) via `resetprop` on ALL devices. On OxygenOS/ColorOS, the native camera app (OplusCamera) performs strict validation on these properties and breaks when they contain unexpected values.
- **NEW (OPPO/OnePlus/Realme Runtime Detection):** Added OEM detection logic to `service.sh` and `boot-completed.sh` (matching the existing detection in `customize.sh`). Detects via `ro.oplus.image.my_manifest`, `ro.product.manufacturer` (oppo/oplus), and `ro.product.brand` (oneplus/realme).
- **NEW (Conditional Camera Property Override):** Camera sound `resetprop` calls are now skipped on OPPO/OnePlus/Realme devices. These devices keep their native camera sounds while all other iOS sounds (UI, lock, unlock, keypress, NFC, battery, charging) continue to work normally. All other OEMs are unaffected — camera sound replacement works as before.

#### V2.0.6 — Definitive Flag Emoji Fix & Font Download Lockdown
- **FIX (Issue #8 — Flag Emojis Still Stock):** Flag emojis (🇧🇷🇺🇸🇫🇷 etc.) were still rendering as stock Android because Google Play Services' `UpdateSchedulerService` re-downloaded `NotoColorEmojiFlags.ttf` to `/data/fonts/files/`, which takes priority over the module's overlay in `/system/fonts/`. The V2.0.5 watcher cleaned these files every 3 minutes, but GMS re-downloaded them in seconds — flags stayed stock between cleanings.
- **NEW (Immutable Font Directory Lock):** After cleaning `/data/fonts/files/`, the module now locks the directory with `chattr +i` (immutable attribute). The directory still exists (FontManagerService doesn't crash), but nothing can be created inside it — GMS physically cannot re-download stock emoji fonts. Applied in three stages: `post-fs-data.sh` (pre-boot), `service.sh` (boot), and the watcher daemon (ongoing verification).
- **NEW (APEX Font Cache Cleaning):** The watcher daemon now also monitors and cleans APEX font caches (`/data/misc/apexdata/com.android.i18n/` and `/data/misc/apexdata/com.google.android.tts/`) where Android 14+ Mainline modules can deliver stock emoji fonts.
- **NEW (Clean Uninstall):** `uninstall.sh` now removes the immutable lock from `/data/fonts/files/` so the system can resume normal font downloads after the module is removed.

#### V2.0.5 — Emoji Persistence & Touch Sound Preference Fix
- **FIX (Issue #9 — Touch Sound Reactivates on Reboot):** Removed forced `sound_effects_enabled=1` and `dtmf_tone=1` from `service.sh` and `boot-completed.sh`. The module was overriding the user's preference on every reboot, re-enabling touch sounds even when the user had manually disabled them. The module now only defines **which** sounds to use (lock, unlock, keypress paths) without forcing **whether** sounds are enabled — the user's Settings preference is fully respected.
- **FIX (Issue #8 — Emojis Break After a While):** Expanded the Emoji Watcher Daemon in `service.sh` with three new monitoring blocks that run every 3 minutes alongside the existing Meta/Facebook font watcher:
  - **Dynamic Font Updates:** Detects and cleans `/data/fonts/files/` when Google Play Services or Android Mainline re-downloads stock emoji fonts in the background, forcing the system to fall back to the module's iOS overlay.
  - **GMS Font Cache:** Monitors and cleans Google Play Services font caches (`/data/data/com.google.android.gms/files/fonts/`) that get repopulated after the initial boot cleanup.
  - **Global App Emoji Re-application:** Scans all installed apps for `*emoji*.ttf` files that have been re-downloaded since boot and re-applies the iOS emoji font (using lightweight file size comparison, zero CPU overhead).

#### V2.0.4 — Bootloop Emergency Fix & Clean Partition Mounting
- **CRITICAL FIX (Emergency Bootloop Resolution):** Completely eliminated all `mount -o bind` attempts from `post-fs-data.sh` and `post-mount.sh`. On Android 16, running manual bind mounts on `/system` or `/product` during early boot clashed with Magisk/KernelSU's OverlayFS/Magic Mount engines and violated the 10-second init timeout, causing immediate bootloops. All pre-boot scripts are now strictly non-mounting, safe, and lightning fast.
- **CRITICAL FIX (Gboard Configuration Protection):** Cleaned only Gboard's downloaded emoji packages (`files/emoji` and `files/superpacks/emoji`) once during installation without touching `shared_prefs` or settings databases, preserving "Sound on keypress" (Som ao tocar nas teclas) and custom layouts.

#### V2.0.3 — Definitive Fix for Keyboards (Sounds & Emojis) & Pre-Boot Font Ingestion
- **CRITICAL FIX (Keyboard Sounds & Emojis):** Resolved keyboard sound failure and emoji rendering issues on AOSP/Axion OS Android 16. Wiping Gboard's superpacks and using aggressive `chmod 000` on system font directories broke Gboard's sound preference and caused FontManagerService crashes. Caches are now safely cleaned without corrupting permissions or deleting keyboard preferences.
- **CRITICAL FIX (Pre-Boot Font & Audio Bind Mounts in `post-fs-data.sh`):** Emojis (`NotoColorEmoji.ttf`, `NotoColorEmojiFlags.ttf`, etc.) and UI sounds are now bind-mounted directly in `post-fs-data.sh` BEFORE Zygote and SystemServer start. This guarantees that ART, FontManagerService, and AudioService inherit the iOS fonts and sounds across all app processes and keyboards from the first frame.
- **NEW (Full Lowercase Keypress Audio Aliases):** Added comprehensive lowercase keypress aliases (`keypress_standard.ogg`, `keypress_spacebar.ogg`, `keypress_delete.ogg`, `keypress_return.ogg`, `keypress_invalid.ogg`, `Keypress_*.ogg`) to ensure compatibility with AOSP, Pixel, and third-party keyboard engines.
- **NEW (Sound Effects & SettingsProvider Reliability):** `sound_effects_enabled` and `dtmf_tone` are now enforced for both the system and active user (`--user 0`), and sound properties are set both immediately and re-applied post-boot.

#### V2.0.2 — Absolute Android 15/16 & AOSP Custom ROM Compatibility Update
- **CRITICAL FIX (Restored System Font Lock):** Restored the `chmod 000` permission lock on `/data/fonts/` and Google Play Services (`GMS`) font directories across `post-fs-data.sh`, `post-mount.sh`, `service.sh`, and `customize.sh`. This prevents Android's Updatable Font system (`FontManagerService`) and GMS from downloading and enforcing stock Google emojis over the module.
- **CRITICAL FIX (Gboard Superpacks Purge):** Gboard's downloaded emoji superpacks (`files/emoji` and `files/superpacks/emoji*`) are now purged across all user profiles on installation and boot, forcing Gboard to render system iOS emojis.
- **NEW (Fail-safe Dynamic Bind Mounts):** Implemented `bind_if_different` in `post-mount.sh` and `service.sh`. If OverlayFS or Magic Mount fails to overlay `/product` or `/system` on dynamic EROFS partitions (Android 15/16 / KernelSU without metamodules), the module dynamically bind-mounts the iOS emoji font and UI sound files directly over the system inodes before Zygote/SystemUI start.
- **NEW (Unconditional Lowercase UI Sounds):** All lowercase and AOSP audio aliases (`lock.ogg`, `unlock.ogg`, `effect_tick.ogg`, `touch.ogg`, `dock.ogg`, `undock.ogg`) are now created unconditionally for all ROMs and mirrored post-link.
- **NEW (SettingsProvider Injection):** Injects `Settings.Global.LOCK_SOUND` and `UNLOCK_SOUND` post-boot to ensure `KeyguardViewMediator` immediately switches to iOS lock sounds, and toggles sound effects to reload the AudioService SoundPool.
- **NEW (Unconditional Companion Emoji Fonts):** `NotoColorEmojiFlags.ttf` and `NotoColorEmojiLegacy.ttf` are linked and mirrored to `/product/fonts`, `/system/product/fonts`, `/system_ext/fonts`, and `/system/fonts` unconditionally.

#### V2.0.1 — Universal Partition & OEM Compatibility Update
- **NEW (Universal Partition Support):** Fully supports `/system_ext`, `/vendor`, `/odm`, `/omc`, `/prism`, and standalone `/product` partitions. The module now automatically detects active partitions and mirrors all iOS sound files to them, ensuring compatibility with custom ROMs that alter the storage structure (e.g. LemonUI).
- **NEW (Robust OEM & ROM Detection):** Implemented multi-layered OEM detection verifying manufacturer, brand, fingerprints, display IDs, and package names. Reliably detects Samsung, Xiaomi, OPPO/OnePlus, LG, Huawei/Honor, Nothing, Vivo/iQOO, and Motorola devices, even if custom ROMs strip standard properties.
- **NEW (Unconditional OEM Sound Mapping):** Audio link mapping is now unconditionally applied based on the detected manufacturer, ensuring iOS UI sounds are correctly linked without checking if the ROM's original files exist in AOSP-only directories.
- **NEW (Universal Font Mirroring):** Dynamically mirrors iOS emoji fonts to alternative partitions (`/system_ext/fonts`, `/product/fonts`, `/vendor/fonts`) when present.
- **NEW (Comprehensive Diagnostic Logs):** Added extensive path detection logs and file visibility checks to `service.log` to simplify troubleshooting of system mount/overlay issues.

#### V1.4.9 — Absolute EmojiCompat Font Fallback Fix (AOSP & HyperOS)
- **CRITICAL FIX (GMS EmojiCompat Crash):** In previous versions, the module disabled the Google Play Services (GMS) Font Provider to stop Android from redownloading standard emojis. However, when Instagram's `EmojiCompat` fails to load our dummy font, it falls back to GMS to request an emoji update. Because GMS was disabled, this fallback triggered an unhandled exception, causing the keyboard to crash on AOSP. GMS Font Provider is now **re-enabled**, but its font directory (`/data/fonts`) is locked to prevent it from saving Android emojis. This allows Instagram's fallback routine to fail safely and gracefully switch to the system iOS emojis without crashing.

#### V1.4.8 — Absolute Native EmojiCompat Crash Fix (The Real Solution)
- **CRITICAL FIX (Instagram Stories Keyboard Crash):** We finally found the true root cause! When you reply to a Story, Instagram activates `EmojiCompat` and tries to load the `FacebookEmoji.ttf` font into the keyboard. However, our 30MB custom iOS font is incompatible with the strict `EmojiCompat` parser, causing a native crash that instantly closes the keyboard. 
- **The Solution:** The module now injects `Roboto-Regular.ttf` (a standard, non-emoji system text font) instead of the 30MB iOS font into Instagram. When Instagram's `EmojiCompat` parses Roboto, it safely realizes it has no emojis and gracefully falls back to the system font (which is our iOS NotoColorEmoji) without crashing. The watcher daemon was also updated to maintain this dummy font. You get permanent iOS emojis in Stories, and the keyboard will never crash again!

#### V1.4.7 — The REAL Stories Keyboard Flicker Fix (AOSP & Custom ROMs)
- **CRITICAL FIX (SwiftKey / Gboard Crash in Stories):** The keyboard flicker issue when replying to Stories was actually caused by the module aggressively replacing the internal emoji fonts of third-party keyboards (`com.touchtype.swiftkey` and `com.google.android.inputmethod.latin`). When Instagram Stories triggered a rich-text response, the keyboard tried to load its internal font, encountered a locked 30MB file, and crashed. Keyboards have now been EXCLUDED from the internal `/data/data` scan. They will now safely fall back to the system iOS font without crashing.

#### V1.4.6 — The Ultimate HyperOS Instagram Crash Fix (Emoji Watcher Daemon)
- **CRITICAL FIX (HyperOS Stories Crash):** Completely solved the Instagram Stories crash/flicker when replying with emojis. On HyperOS, setting `FacebookEmoji.ttf` to read-only (`chmod 444`) caused an unhandled `Permission Denied` exception in the app's font downloader, crashing the input connection. The file is now fully writable (`chmod 644`) so Instagram's downloader succeeds without crashing.
- **NEW (Meta Emoji Watcher Daemon):** Since the file is now writable, Instagram will try to redownload and overwrite the iOS emojis with the Android ones. To counter this, `service.sh` now spawns an extremely lightweight background daemon that silently watches for font overwrites and instantly restores the iOS emojis, ensuring permanent iOS emojis without breaking the app.

#### V1.4.5 — Instagram Stories Emoji Picker Fix & HyperOS Dual Apps Support
- **CRITICAL FIX (SwiftKey/Gboard Crash in Stories):** Changed the SELinux context of the replaced `FacebookEmoji.ttf` from `app_data_file` to `system_file`. Previously, when the Instagram Stories editor passed the font to third-party keyboards to render the emoji picker, the keyboard's process was blocked by SELinux from reading Instagram's private app data, causing the keyboard to crash and flicker instantly. It now works flawlessly.
- **NEW:** Support for HyperOS and MIUI "Dual Apps". The module now iterates over `/data/user/*` instead of just `/data/user/0/`, ensuring emojis are replaced in cloned/secondary applications.
- **CRITICAL FIX (Stories Keyboard):** The font download directory block (`files/fonts`) has been reverted to affect ONLY Messenger (`com.facebook.orca`). The global block was preventing Instagram from loading typography fonts in Story Mode, which caused the keyboard to disappear when trying to type.

#### V1.4.2 — Version Display Fix on Installation
- **FIXED:** The installation banner was displaying "v1.4.0" instead of "v1.4.1" in `customize.sh`, causing Magisk to show the wrong version in the module list and preventing the system from recognizing the update.
- **IMPROVED:** The installation banner now dynamically reads the version from `module.prop` instead of using a hardcoded value, preventing this type of bug in future releases.

#### V1.4.1 — Definitive Emoji Fix for Facebook, Messenger, and Meta Apps
- **CRITICAL:** Facebook and Messenger were ignoring the emoji replacement because they store fonts in multiple internal directories, not just in `app_ras_blobs`.
- **NEW:** Nuclear approach — the module now scans **ALL** `*emoji*.ttf` files in `/data/data/` and `/data/user/0/` and replaces them with the iOS font.
- **NEW:** Disabled the Google Play Services Font Provider (`FontsProvider` + `UpdateSchedulerService`) that was re-downloading the default Android font in the background, undoing the module's changes.
- **NEW:** Cleaned `/data/fonts/` and GMS font directories across all boot stages.
- **NEW:** Blocked the Messenger font download directory (`files/fonts`) with `chmod 000` to prevent re-downloads.
- **FIXED:** Removed the use of `chattr +i` (immutable) on emoji files, which was causing crashes on Instagram (Permission Denied). The lock now relies solely on file permissions.
- **NEW:** Automatic force-stop of all Meta apps after emoji replacement.
- **NEW:** Detailed logging in `service.log` within the module folder for debugging.
- **IMPROVED:** Expanded list of Meta apps: Facebook, Messenger, Facebook Lite, Messenger Lite, Instagram, InstaPro.

#### V1.4.0 — Full Compatibility Fix for KernelSU / KernelSU Next / Magisk
- **CRITICAL:** Fixed `system.prop` that used Windows line endings (CRLF). `resetprop` does not interpret CRLF, resulting in NO sound properties being applied. Converted to LF (Unix).
- **CRITICAL:** Removed obsolete flags from legacy Magisk (`SKIPMOUNT`, `PROPFILE`, `POSTFSDATA`, `LATESTARTSERVICE`) from `customize.sh`. These were ignored by KernelSU and modern Magisk.
- **CRITICAL:** Added `post-mount.sh` for KernelSU/KernelSU Next. The Facebook emoji bind mounts were in `post-fs-data.sh`, which executes BEFORE OverlayFS mounts — causing the source files to not exist.
- **NEW:** Added `boot-completed.sh` for KernelSU. Media scanning now uses the native KernelSU hook instead of manual polling with `sleep`.
- **NEW:** Added `sepolicy.rule` with SELinux rules for audioserver, mediaserver, and apps (Facebook, Gboard) to read the mounted files.
- **NEW:** Automatic metamodule detection during KernelSU installation. Warns the user if `meta-overlayfs` is not found.
- **IMPROVED:** `service.sh` rewritten with conditional logic — works as a full fallback in Magisk and lightweight mode in KernelSU.
- **IMPROVED:** `post-fs-data.sh` simplified to only perform safe pre-mount stage operations (/data/ cleanup).
- **IMPROVED:** `customize.sh` now uses `set_perm_recursive` with an explicit SELinux context.
- **IMPROVED:** More aggressive Gboard cache cleanup during installation (includes emoji + superpacks).
- **FIXED:** Added Instagram (`com.instagram.android`, `com.instapro.android`) to the list of apps that use `FacebookEmoji.ttf` to overwrite the individual rendering (`app_ras_blobs`) of Meta apps.

#### V1.3.1 Build for Module
- **FIXED:** iOS Emojis not appearing on Gboard. The module now clears dynamically downloaded stock fonts (`/data/fonts/files`) and Gboard caches on boot and installation to enforce iOS emojis.

#### V1.3.0 — Major Update: Forcing Media Scan (KernelSU/OverlayFS Fix)
- **CRITICAL:** KernelSU Next users with active OverlayFS reported that notifications, alarms, and ringtones were still not appearing in the Settings interface, even with correct metadata.
- **ROOT CAUSE:** KernelSU OverlayFS overlays (mounts) the media folders **after** Android has already booted and done the initial file scan (`MediaScanner`). Therefore, Android skips the folder before our files exist there and considers the folder empty.
- **SOLUTION:** Created a dynamic mechanism in `service.sh` (Late Start Service). The module now waits for the phone to finish the entire boot cycle, pauses for 10 seconds for the interface to load, and fires silent Broadcast `Intents` ordering the MediaStore to manually index all our `.ogg` and `.wav` audio files one by one. This ensures Android lists everything when Settings are opened.
- **CRITICAL:** Users reported that Alarms, Notifications, and Ringtones were not appearing in the Android Settings list.
- **SOLUTION:** The modern Android MediaStore requires audio files to have the readable `TITLE` metadata tag injected into the file binary, otherwise it hides the sound from the settings interface. As of this version, all 76 files (`.ogg` and `.wav`) have been injected with ID3 tags (e.g., `Title: iOS Default Ringtone`), ensuring they instantly appear in any system's selection menu.
- **CRITICAL / NEW:** On very recent ROMs like Axion OS (Android 16 QPR1) or interfaces heavily modified by Xiaomi (HyperOS/MIUI), the system stopped blindly reading the `/ui/` folder and started reading hardcoded configurations in `build.prop` (`ro.config.*_sound`).
- **SOLUTION:** The module now actively injects `system.prop`. It overwrites global Android properties the moment the phone boots. We now explicitly *order* Android 15/16 to use the module files, regardless of which phone or Custom ROM you are using (e.g., `ro.config.lock_sound=ui/Lock.ogg`, `ro.config.wireless_charging_started_sound=...`).
- **NEW:** To ensure 100% compatibility with OEM cameras and Custom ROMs (as requested by the user), **all 38 sounds now have TWO versions: `.ogg` and `.wav`**. This covers both pure AOSP source code and manufacturer ROMs that require uncompressed audio (`.wav`).
- **NEW:** Added an *Aliasing* routine in the installation script. Some ROMs read `lock.ogg` (lowercase) and others `Lock.ogg` (uppercase). The Android system is case-sensitive. Now, the module proactively mirrors `Lock` -> `lock`, `Unlock` -> `unlock` and `camera_click` -> `camera_shutter` directly in Android blindly, ensuring the ROM always finds the click!
- **CRITICAL:** The original Apple `.m4a` audio files contained cover art. When converted to `.ogg`, `ffmpeg` preserved these images as "video streams" within the audio file. Android's sound architecture (SoundPool) immediately rejects any system file that has multiple streams or video components.
- **SOLUTION:** All 38 files were purely re-encoded (strict audio), removing clandestine video streams and incompatible metadata. They are now clean OGG Vorbis files, guaranteed to play on Android.
- **CRITICAL:** Added SELinux context definition (`u:object_r:system_file:s0`) to all audios and fonts. Without this, Android's `mediaserver` didn't have permission to read the files and the original sounds weren't replaced.
- **CRITICAL:** Fixed a bug where the double Android API check failed (returned `""`), preventing the correct folder from being used during installation.
- **IMPROVED:** Guaranteed that sounds will always be installed. If the API is ≤11 or unknown, the module now forces mirroring of `system/product/media` to `system/media` to be absolutely certain it works.
- **General Improvement:** Total replacement of all audios with verified iOS originals in `.ogg` Vorbis (44100Hz).
- **FIXED:** Camera, camera focus, and screenshot sounds were not being replaced due to incorrect file names.
  - Renamed `CameraClick.ogg` → `camera_click.ogg` (matches AOSP `audio_assets.xml`)
  - Renamed `CameraFocus.ogg` → `camera_focus.ogg`
  - Renamed `screenshot.ogg` → `ui_camera_shutter.ogg`
- **FIXED:** Emoji replacement was broken on Samsung, LG, and HTC devices (variables used before declaration in `post-fs-data.sh`).
- **FIXED:** Gboard cache was being cleared on every boot, causing keyboard startup delay. Now only clears during module installation.
- **IMPROVED:** Rewrote `post-fs-data.sh` — removed all manual `/system/` mounts. The root solution's automatic mount (MagicMount/OverlayFS) now handles everything.
- **IMPROVED:** Rewrote `customize.sh` with dynamic OEM detection.
- **ADDED:** APatch compatibility.
- **ADDED:** KernelSU Next detection and logging.
- **ADDED:** OEM emoji support for Xiaomi/Redmi/POCO, OnePlus/OPPO/Realme, and Huawei/Honor.
- **ADDED:** Dual-path sound installation strategy (supports Android ≤11 and Android 12+).
- **ADDED:** `Trusted.ogg` (Smart Lock unlock sound).
- **ADDED:** `NumberPickerValueChange.ogg` (number picker scroll sound).
- **ADDED:** Enhanced installation UI with detailed progress and summary.

#### V1.1.1 Build for Module
- Minor version bump.

#### V1.1.0 Build for Module
- Update Module files for upstream with iOS 18.4.

#### V1.0.9 Build for Module
- Update customize.sh script for install on Magisk.

#### V1.0.8 Build for Module
- Unlock test sound for vibrations match into lockscreen.

#### V1.0.7 Build for Module
- Created quick uninstall script.

#### V1.0.6 Build for Module
- Implemented user interface(UI) for the module repository webpage.

#### V1.0.5 Build for Module
- Updated Emoji to 18.1.

#### V1.0.4 Build for Module
- Removed some resource files identified as redundant files.

#### V1.0.3 Build for Module
- Updated and removed some resource files identified as redundant files.

#### V1.0.2 Build for Module
- Implemented package update system.

#### V1.0.1 Build for Module
- Initial write the code for the module.

## Credits:

### [topjohnwu](https://github.com/topjohnwu) - For creating Magisk
### [tiann](https://github.com/tiann) - For expanding on KernelSU
### [TheGabrielHoward](https://github.com/TheGabrielHoward/IOS-sounds/tree/master) - For some sounds to replace the Android UI and the idea of creating a module for that
### [dtingley11](https://github.com/dtingley11/KernelSU-iOS-Emoji) - For the code to replace fonts on different Android devices
