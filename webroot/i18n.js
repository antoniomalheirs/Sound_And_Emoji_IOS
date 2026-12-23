// Sound_And_Emoji_IOS — Internationalization (i18n) Engine
// Supported: pt-BR (Português), en-US (English), es-ES (Español), zh-CN (简体中文)

const I18N_DICTIONARY = {
  "pt-BR": {
    // Header
    "header_subtitle": "Sons e visual iOS para o seu Android",
    "env_connecting": "Conectando...",
    "env_demo": "Modo Demonstração",
    "chip_device": "Dispositivo",
    "chip_manuf": "Fabricante",
    "chip_rom": "ROM",
    "btn_star": "Star",

    // Main Navigation Tabs
    "tab_sounds": "Sons",
    "tab_visual": "Visual",
    "tab_maintenance": "Ações",
    "tab_logs": "Logs",

    // Quick Toolbar
    "btn_enable_all": "Ativar Tudo",
    "btn_disable_all": "Desativar Tudo",
    "btn_reset": "Padrão",

    // Section Headers & Badges
    "sec_sounds": "Sons do Sistema",
    "sec_visual": "Visual & Emojis",
    "sec_sandbox": "Prévia ao Vivo",
    "sec_maintenance": "Ações Rápidas",
    "sec_status": "Status dos Serviços",
    "sec_logs": "Logs do Módulo",
    "badge_active": "ATIVOS",
    "badge_live_sandbox": "PREVIEW",
    "badge_root_utils": "ROOT",
    "badge_live_diag": "DIAGNÓSTICO",
    "badge_timeline": "HISTÓRICO",

    // Sound Categories
    "sound_charging_name": "Carregamento & Bateria",
    "sound_charging_desc": "Conexão do carregador e bateria",
    "sound_lock_unlock_name": "Bloqueio & Desbloqueio",
    "sound_lock_unlock_desc": "Bloqueio e desbloqueio de tela",
    "sound_lock_name": "Bloqueio & Desbloqueio",
    "sound_lock_desc": "Bloqueio e desbloqueio de tela",
    "sound_keyboard_name": "Teclado & Digitação",
    "sound_keyboard_desc": "Cliques de teclas e digitação",
    "sound_camera_name": "Câmera & Capturas",
    "sound_camera_desc": "Obturador, foco e capturas de tela",
    "sound_touch_name": "Toque & Volume",
    "sound_touch_desc": "Cliques do sistema e volume",
    "sound_ringtones_name": "Toques de Chamada",
    "sound_ringtones_desc": "Reflection e toques oficiais iOS",
    "sound_notifications_name": "Notificações",
    "sound_notifications_desc": "Alertas de mensagens e avisos",
    "sound_alarms_name": "Alarmes",
    "sound_alarms_desc": "Alarmes clássicos e Bedtime",

    // Visual Categories
    "visual_emojis_name": "Emojis Apple (iOS 18)",
    "visual_emojis_desc": "Substitui emojis e bandeiras",
    "visual_fonts_name": "Fonte SF Pro Display",
    "visual_fonts_desc": "Tipografia oficial em 9 pesos",

    // Sandbox (Live Preview in Visual Tab - Keeps authentic Apple Emojis)
    "subtab_emojis": "Emojis",
    "subtab_typo": "Tipografia",
    "sandbox_emoji_subtitle": "Prévia ao vivo",
    "btn_copy": "Copiar",
    "btn_clear": "Limpar",
    "emoji_placeholder": "Digite ou toque nos emojis...",
    "palette_title": "Exemplos rápidos:",
    "cat_expressions": "Expressões & Gestos",
    "cat_nature": "Animais & Comida",
    "cat_flags": "Bandeiras",
    "typo_subtitle": "Pesos oficiais Apple",
    "typo_weight_label": "Espessura",
    "typo_size_label": "Tamanho:",
    "typo_preview_text": "Um pequeno jabuti xereta viu dez cegonhas felizes. 0123456789",
    "typo_hint": "Toque para editar",

    // Quick Actions
    "action_gboard_title": "Limpar Cache do Gboard",
    "action_gboard_desc": "Remove emojis antigos do teclado",
    "btn_execute": "Limpar",
    "btn_cleaning": "Limpando...",
    "btn_cleaned": "✓ Limpo",
    "action_media_title": "Reindexar Sons",
    "action_media_desc": "Atualiza a lista de áudio do sistema",
    "btn_reindex": "Reindexar",
    "btn_indexing": "Indexando...",
    "btn_indexed": "✓ Concluído",
    "action_lock_title": "Trava de Fontes (+i)",
    "action_lock_desc": "Impede o Google de sobrescrever fontes",
    "btn_verify": "Verificar",
    "btn_verifying": "Verificando...",
    "btn_locked": "✓ Protegido",
    "btn_lock_action": "Proteger (+i)",
    "btn_locking": "Protegendo...",

    // Component Status
    "stat_install": "Instalação",
    "stat_premount": "Pre-Mount",
    "stat_postmount": "Post-Mount",
    "stat_service": "Serviço",
    "stat_boot": "Boot",
    "stat_watcher": "Watcher",
    "status_ok": "✓ OK",
    "status_active": "Ativo",
    "status_inactive": "Inativo",
    "status_pending": "Pendente",

    // Logs Center
    "log_tab_all": "Todos",
    "log_tab_install": "Instalação",
    "log_tab_postfs": "Pre-Mount",
    "log_tab_postmount": "Post-Mount",
    "log_tab_service": "Serviço",
    "log_tab_boot": "Boot",
    "log_tab_config": "Config",
    "log_search_placeholder": "Buscar nos logs...",
    "btn_refresh_logs": "Atualizar",
    "btn_copy_logs": "Copiar",
    "btn_github_issue": "GitHub Issue",
    "btn_export_diag": "Exportar",
    "terminal_loading": "Carregando logs...",
    "terminal_empty": "Nenhum log encontrado.",
    "terminal_no_match": "Nenhum resultado para",
    "lines_count": "linhas",
    "showing_lines": "de",

    // Notice Boxes
    "notice_sounds": "Reinicie o aparelho após salvar para aplicar as alterações.",
    "notice_visual": "Se algum app exibir emojis antigos, limpe o cache na aba Ações.",

    // Bottom Bar & Reboot Modal
    "btn_save": "Salvar",
    "btn_saving": "Salvando...",
    "btn_saved": "✓ Salvo",
    "btn_reboot": "Reiniciar",
    "modal_reboot_title": "Reiniciar Aparelho?",
    "modal_reboot_desc": "Reinicie o dispositivo para aplicar as alterações.",
    "modal_btn_cancel": "Depois",
    "modal_btn_confirm": "Reiniciar",

    // Star GitHub Modal
    "star_modal_title": "Apoie o Projeto!",
    "star_modal_desc": "Se você curtiu o Sound & Emoji iOS, deixe uma estrela no repositório do GitHub! Isso ajuda o projeto a crescer e receber novas atualizações.",
    "star_modal_btn": "Dar Estrela no GitHub",
    "star_modal_cancel": "Depois",

    // Toasts
    "toast_saved": "Configurações salvas!",
    "toast_saved_reboot": "Configurações salvas! Reinicie para alternar os sons do sistema.",
    "toast_rebooting": "Reiniciando...",
    "toast_all_enabled": "Tudo ativado",
    "toast_all_disabled": "Tudo desativado",
    "toast_defaults": "Padrões restaurados",
    "toast_copied": "Copiado!",
    "toast_copy_logs": "Logs copiados!",
    "toast_github_copied": "Relatório copiado!",
    "toast_gboard_clean": "Cache do Gboard limpo!",
    "toast_media_reindexed": "Sons reindexados!",
    "toast_lock_confirmed": "Trava (+i) ativa!",
    "toast_lock_applied": "Trava (+i) aplicada!",
    "toast_lock_warn": "Diretório destravado!",
    "toast_exporting": "Exportando...",
    "toast_exported": "Diagnóstico exportado!",
    "toast_error_generic": "Erro ao processar dados",
    "toast_emoji_input_warn": "Selecione ou digite emojis",
    "toast_gboard_failed": "Falha ao limpar Gboard",
    "toast_media_failed": "Falha ao reindexar mídia",
    "toast_lock_failed": "Erro ao travar diretório",
    "toast_lock_check_failed": "Erro ao verificar trava",
    "toast_copy_failed": "Falha ao copiar",
    "toast_export_failed": "Erro ao exportar",
    "toast_empty_logs_export": "Nenhum log para exportar",
    "toast_empty_logs_copy": "Nenhum log para copiar"
  },

  "en-US": {
    // Header
    "header_subtitle": "iOS sounds and visuals for Android",
    "env_connecting": "Connecting...",
    "env_demo": "Demo Mode",
    "chip_device": "Device",
    "chip_manuf": "Manufacturer",
    "chip_rom": "ROM",
    "btn_star": "Star",

    // Main Navigation Tabs
    "tab_sounds": "Sounds",
    "tab_visual": "Visual",
    "tab_maintenance": "Actions",
    "tab_logs": "Logs",

    // Quick Toolbar
    "btn_enable_all": "Enable All",
    "btn_disable_all": "Disable All",
    "btn_reset": "Defaults",

    // Section Headers & Badges
    "sec_sounds": "System Sounds",
    "sec_visual": "Visual & Emojis",
    "sec_sandbox": "Live Preview",
    "sec_maintenance": "Quick Actions",
    "sec_status": "Service Status",
    "sec_logs": "Module Logs",
    "badge_active": "ACTIVE",
    "badge_live_sandbox": "PREVIEW",
    "badge_root_utils": "ROOT",
    "badge_live_diag": "DIAGNOSTICS",
    "badge_timeline": "HISTORY",

    // Sound Categories
    "sound_charging_name": "Charging & Battery",
    "sound_charging_desc": "Charger connection & battery",
    "sound_lock_unlock_name": "Lock & Unlock",
    "sound_lock_unlock_desc": "Screen lock and unlock sounds",
    "sound_lock_name": "Lock & Unlock",
    "sound_lock_desc": "Screen lock and unlock sounds",
    "sound_keyboard_name": "Keyboard & Typing",
    "sound_keyboard_desc": "Key clicks & typing",
    "sound_camera_name": "Camera & Shutter",
    "sound_camera_desc": "Shutter, focus & screenshots",
    "sound_touch_name": "Touch & Volume",
    "sound_touch_desc": "System clicks & volume",
    "sound_ringtones_name": "Ringtones",
    "sound_ringtones_desc": "Reflection & official iOS tones",
    "sound_notifications_name": "Notifications",
    "sound_notifications_desc": "Message alerts & notices",
    "sound_alarms_name": "Alarms",
    "sound_alarms_desc": "Classic alarms & Bedtime",

    // Visual Categories
    "visual_emojis_name": "Apple Emojis (iOS 18)",
    "visual_emojis_desc": "Replaces emojis & flags",
    "visual_fonts_name": "SF Pro Display Font",
    "visual_fonts_desc": "Official typography in 9 weights",

    // Sandbox (Live Preview in Visual Tab - Keeps authentic Apple Emojis)
    "subtab_emojis": "Emojis",
    "subtab_typo": "Typography",
    "sandbox_emoji_subtitle": "Live preview",
    "btn_copy": "Copy",
    "btn_clear": "Clear",
    "emoji_placeholder": "Type or tap emojis...",
    "palette_title": "Quick samples:",
    "cat_expressions": "Faces & Gestures",
    "cat_nature": "Animals & Food",
    "cat_flags": "Flags",
    "typo_subtitle": "Official Apple weights",
    "typo_weight_label": "Weight",
    "typo_size_label": "Size:",
    "typo_preview_text": "The quick brown fox jumps over the lazy dog. 0123456789",
    "typo_hint": "Tap to edit",

    // Quick Actions
    "action_gboard_title": "Clear Gboard Cache",
    "action_gboard_desc": "Purge old emojis from keyboard",
    "btn_execute": "Clear",
    "btn_cleaning": "Clearing...",
    "btn_cleaned": "✓ Cleared",
    "action_media_title": "Reindex Sounds",
    "action_media_desc": "Refresh audio list in system",
    "btn_reindex": "Reindex",
    "btn_indexing": "Indexing...",
    "btn_indexed": "✓ Done",
    "action_lock_title": "Font Lock (+i)",
    "action_lock_desc": "Prevents Google from overriding fonts",
    "btn_verify": "Check",
    "btn_verifying": "Checking...",
    "btn_locked": "✓ Protected",
    "btn_lock_action": "Protect (+i)",
    "btn_locking": "Protecting...",

    // Component Status
    "stat_install": "Install",
    "stat_premount": "Pre-Mount",
    "stat_postmount": "Post-Mount",
    "stat_service": "Service",
    "stat_boot": "Boot",
    "stat_watcher": "Watcher",
    "status_ok": "✓ OK",
    "status_active": "Active",
    "status_inactive": "Inactive",
    "status_pending": "Pending",

    // Logs Center
    "log_tab_all": "All",
    "log_tab_install": "Install",
    "log_tab_postfs": "Pre-Mount",
    "log_tab_postmount": "Post-Mount",
    "log_tab_service": "Service",
    "log_tab_boot": "Boot",
    "log_tab_config": "Config",
    "log_search_placeholder": "Search logs...",
    "btn_refresh_logs": "Refresh",
    "btn_copy_logs": "Copy",
    "btn_github_issue": "GitHub Issue",
    "btn_export_diag": "Export",
    "terminal_loading": "Loading logs...",
    "terminal_empty": "No logs found.",
    "terminal_no_match": "No results for",
    "lines_count": "lines",
    "showing_lines": "of",

    // Notice Boxes
    "notice_sounds": "Reboot device after saving to apply changes.",
    "notice_visual": "If an app shows old emojis, clear its cache in Actions.",

    // Bottom Bar & Reboot Modal
    "btn_save": "Save",
    "btn_saving": "Saving...",
    "btn_saved": "✓ Saved",
    "btn_reboot": "Reboot",
    "modal_reboot_title": "Reboot Device?",
    "modal_reboot_desc": "Reboot your device to apply changes.",
    "modal_btn_cancel": "Later",
    "modal_btn_confirm": "Reboot",

    // Star GitHub Modal
    "star_modal_title": "Support the Project!",
    "star_modal_desc": "If you enjoy Sound & Emoji iOS, please star the repository on GitHub! It helps the project grow and receive new updates.",
    "star_modal_btn": "Star on GitHub",
    "star_modal_cancel": "Later",

    // Toasts
    "toast_saved": "Settings saved!",
    "toast_saved_reboot": "Settings saved! Reboot to apply system sound changes.",
    "toast_rebooting": "Rebooting...",
    "toast_all_enabled": "All enabled",
    "toast_all_disabled": "All disabled",
    "toast_defaults": "Defaults restored",
    "toast_copied": "Copied!",
    "toast_copy_logs": "Logs copied!",
    "toast_github_copied": "Report copied!",
    "toast_gboard_clean": "Gboard cache cleared!",
    "toast_media_reindexed": "Sounds reindexed!",
    "toast_lock_confirmed": "Lock (+i) active!",
    "toast_lock_applied": "Lock (+i) applied!",
    "toast_lock_warn": "Directory unlocked!",
    "toast_exporting": "Exporting...",
    "toast_exported": "Diagnostic exported!",
    "toast_error_generic": "Error processing data",
    "toast_emoji_input_warn": "Select or type emojis",
    "toast_gboard_failed": "Failed to clear Gboard",
    "toast_media_failed": "Failed to reindex media",
    "toast_lock_failed": "Error locking directory",
    "toast_lock_check_failed": "Error checking lock",
    "toast_copy_failed": "Failed to copy",
    "toast_export_failed": "Error exporting",
    "toast_empty_logs_export": "No logs to export",
    "toast_empty_logs_copy": "No logs to copy"
  },

  "es-ES": {
    // Header
    "header_subtitle": "Sonidos y aspecto iOS para Android",
    "env_connecting": "Conectando...",
    "env_demo": "Modo Demo",
    "chip_device": "Dispositivo",
    "chip_manuf": "Fabricante",
    "chip_rom": "ROM",
    "btn_star": "Star",

    // Main Navigation Tabs
    "tab_sounds": "Sonidos",
    "tab_visual": "Aspecto",
    "tab_maintenance": "Acciones",
    "tab_logs": "Registros",

    // Quick Toolbar
    "btn_enable_all": "Activar Todo",
    "btn_disable_all": "Desactivar Todo",
    "btn_reset": "Por Defecto",

    // Section Headers & Badges
    "sec_sounds": "Sonidos del Sistema",
    "sec_visual": "Aspecto y Emojis",
    "sec_sandbox": "Vista Previa",
    "sec_maintenance": "Acciones Rápidas",
    "sec_status": "Estado de Servicios",
    "sec_logs": "Registros del Módulo",
    "badge_active": "ACTIVOS",
    "badge_live_sandbox": "VISTA PREVIA",
    "badge_root_utils": "ROOT",
    "badge_live_diag": "DIAGNÓSTICO",
    "badge_timeline": "HISTORIAL",

    // Sound Categories
    "sound_charging_name": "Carga y Batería",
    "sound_charging_desc": "Conexión de carga y batería",
    "sound_lock_unlock_name": "Bloqueo y Desbloqueo",
    "sound_lock_unlock_desc": "Sonidos de bloqueo y desbloqueo",
    "sound_lock_name": "Bloqueo y Desbloqueo",
    "sound_lock_desc": "Sonidos de bloqueo y desbloqueo",
    "sound_keyboard_name": "Teclado y Escritura",
    "sound_keyboard_desc": "Clics de teclas y escritura",
    "sound_camera_name": "Cámara y Capturas",
    "sound_camera_desc": "Obturador, enfoque y capturas",
    "sound_touch_name": "Toque y Volumen",
    "sound_touch_desc": "Clics del sistema y volumen",
    "sound_ringtones_name": "Tonos de Llamada",
    "sound_ringtones_desc": "Reflection y tonos oficiales de iOS",
    "sound_notifications_name": "Notificaciones",
    "sound_notifications_desc": "Alertas de mensajes y avisos",
    "sound_alarms_name": "Alarmas",
    "sound_alarms_desc": "Alarmas clásicas y Bedtime",

    // Visual Categories
    "visual_emojis_name": "Emojis de Apple (iOS 18)",
    "visual_emojis_desc": "Reemplaza emojis y banderas",
    "visual_fonts_name": "Fuente SF Pro Display",
    "visual_fonts_desc": "Tipografía oficial en 9 pesos",

    // Sandbox (Live Preview in Visual Tab - Keeps authentic Apple Emojis)
    "subtab_emojis": "Emojis",
    "subtab_typo": "Tipografía",
    "sandbox_emoji_subtitle": "Vista previa",
    "btn_copy": "Copiar",
    "btn_clear": "Limpiar",
    "emoji_placeholder": "Escribe o toca los emojis...",
    "palette_title": "Ejemplos rápidos:",
    "cat_expressions": "Expresiones y Gestos",
    "cat_nature": "Animales y Comida",
    "cat_flags": "Banderas",
    "typo_subtitle": "Pesos oficiales Apple",
    "typo_weight_label": "Grosor",
    "typo_size_label": "Tamaño:",
    "typo_preview_text": "El veloz murciélago hindú comía feliz cardillo y kiwi. 0123456789",
    "typo_hint": "Toca para editar",

    // Quick Actions
    "action_gboard_title": "Limpiar Caché de Gboard",
    "action_gboard_desc": "Elimina emojis antiguos del teclado",
    "btn_execute": "Limpiar",
    "btn_cleaning": "Limpiando...",
    "btn_cleaned": "✓ Limpio",
    "action_media_title": "Reindexar Sonidos",
    "action_media_desc": "Actualiza la lista de audio del sistema",
    "btn_reindex": "Reindexar",
    "btn_indexing": "Indexando...",
    "btn_indexed": "✓ Listo",
    "action_lock_title": "Bloqueo de Fuentes (+i)",
    "action_lock_desc": "Evita que Google sobrescriba fuentes",
    "btn_verify": "Verificar",
    "btn_verifying": "Verificando...",
    "btn_locked": "✓ Protegido",
    "btn_lock_action": "Proteger (+i)",
    "btn_locking": "Protegiendo...",

    // Component Status
    "stat_install": "Instalación",
    "stat_premount": "Pre-Mount",
    "stat_postmount": "Post-Mount",
    "stat_service": "Servicio",
    "stat_boot": "Boot",
    "stat_watcher": "Watcher",
    "status_ok": "✓ OK",
    "status_active": "Activo",
    "status_inactive": "Inactivo",
    "status_pending": "Pendiente",

    // Logs Center
    "log_tab_all": "Todos",
    "log_tab_install": "Instalación",
    "log_tab_postfs": "Pre-Mount",
    "log_tab_postmount": "Post-Mount",
    "log_tab_service": "Servicio",
    "log_tab_boot": "Boot",
    "log_tab_config": "Config",
    "log_search_placeholder": "Buscar en registros...",
    "btn_refresh_logs": "Actualizar",
    "btn_copy_logs": "Copiar",
    "btn_github_issue": "GitHub Issue",
    "btn_export_diag": "Exportar",
    "terminal_loading": "Cargando registros...",
    "terminal_empty": "No se encontraron registros.",
    "terminal_no_match": "Sin resultados para",
    "lines_count": "líneas",
    "showing_lines": "de",

    // Notice Boxes
    "notice_sounds": "Reinicia el dispositivo tras guardar para aplicar los cambios.",
    "notice_visual": "Si una app muestra emojis antiguos, limpia su caché en Acciones.",

    // Bottom Bar & Reboot Modal
    "btn_save": "Guardar",
    "btn_saving": "Guardando...",
    "btn_saved": "✓ Guardado",
    "btn_reboot": "Reiniciar",
    "modal_reboot_title": "¿Reiniciar Dispositivo?",
    "modal_reboot_desc": "Reinicia el dispositivo para aplicar los cambios.",
    "modal_btn_cancel": "Más tarde",
    "modal_btn_confirm": "Reiniciar",

    // Star GitHub Modal
    "star_modal_title": "¡Apoya el Proyecto!",
    "star_modal_desc": "Si te gusta Sound & Emoji iOS, ¡deja una estrella en el repositorio de GitHub! Ayuda a que el proyecto crezca y reciba actualizaciones.",
    "star_modal_btn": "Dar Estrella en GitHub",
    "star_modal_cancel": "Más tarde",

    // Toasts
    "toast_saved": "¡Ajustes guardados!",
    "toast_saved_reboot": "¡Ajustes guardados! Reinicia para aplicar los sonidos del sistema.",
    "toast_rebooting": "Reiniciando...",
    "toast_all_enabled": "Todo activado",
    "toast_all_disabled": "Todo desactivado",
    "toast_defaults": "Valores restaurados",
    "toast_copied": "¡Copiado!",
    "toast_copy_logs": "¡Registros copiados!",
    "toast_github_copied": "¡Informe copiado!",
    "toast_gboard_clean": "¡Caché de Gboard limpia!",
    "toast_media_reindexed": "¡Sonidos reindexados!",
    "toast_lock_confirmed": "¡Bloqueo (+i) activo!",
    "toast_lock_applied": "¡Bloqueo (+i) aplicado!",
    "toast_lock_warn": "¡Directorio desbloqueado!",
    "toast_exporting": "Exportando...",
    "toast_exported": "¡Diagnóstico exportado!",
    "toast_error_generic": "Error al procesar datos",
    "toast_emoji_input_warn": "Selecciona o escribe emojis",
    "toast_gboard_failed": "Error al limpiar Gboard",
    "toast_media_failed": "Error al reindexar multimedia",
    "toast_lock_failed": "Error al bloquear directorio",
    "toast_lock_check_failed": "Error al comprobar bloqueo",
    "toast_copy_failed": "Error al copiar",
    "toast_export_failed": "Error al exportar",
    "toast_empty_logs_export": "No hay registros para exportar",
    "toast_empty_logs_copy": "No hay registros para copiar"
  },

  "zh-CN": {
    // Header
    "header_subtitle": "为安卓定制 iOS 声音与视觉样式",
    "env_connecting": "正在连接...",
    "env_demo": "演示模式",
    "chip_device": "设备",
    "chip_manuf": "制造商",
    "chip_rom": "系统",
    "btn_star": "Star",

    // Main Navigation Tabs
    "tab_sounds": "声音",
    "tab_visual": "视觉",
    "tab_maintenance": "操作",
    "tab_logs": "日志",

    // Quick Toolbar
    "btn_enable_all": "全部启用",
    "btn_disable_all": "全部禁用",
    "btn_reset": "默认值",

    // Section Headers & Badges
    "sec_sounds": "系统声音",
    "sec_visual": "视觉与表情",
    "sec_sandbox": "实时预览",
    "sec_maintenance": "快捷维护",
    "sec_status": "服务状态",
    "sec_logs": "模块日志",
    "badge_active": "已启用",
    "badge_live_sandbox": "预览",
    "badge_root_utils": "ROOT",
    "badge_live_diag": "诊断",
    "badge_timeline": "历史",

    // Sound Categories
    "sound_charging_name": "充电与电量",
    "sound_charging_desc": "充电连接与低电量",
    "sound_lock_unlock_name": "锁定与解锁",
    "sound_lock_unlock_desc": "屏幕锁定与解锁提示音",
    "sound_lock_name": "锁定与解锁",
    "sound_lock_desc": "屏幕锁定与解锁提示音",
    "sound_keyboard_name": "按键与输入",
    "sound_keyboard_desc": "按键点击声",
    "sound_camera_name": "相机与截图",
    "sound_camera_desc": "快门、对焦与截图",
    "sound_touch_name": "触摸与音量",
    "sound_touch_desc": "系统音效与音量调整",
    "sound_ringtones_name": "来电铃声",
    "sound_ringtones_desc": "Reflection 与官方来电铃声",
    "sound_notifications_name": "通知与提示",
    "sound_notifications_desc": "新消息与通知提示",
    "sound_alarms_name": "闹钟提醒",
    "sound_alarms_desc": "经典闹钟与就寝铃声",

    // Visual Categories
    "visual_emojis_name": "苹果表情符号 (iOS 18)",
    "visual_emojis_desc": "替换系统表情与旗帜",
    "visual_fonts_name": "SF Pro Display 字体",
    "visual_fonts_desc": "包含 9 种字重的官方字体",

    // Sandbox (Live Preview in Visual Tab - Keeps authentic Apple Emojis)
    "subtab_emojis": "表情",
    "subtab_typo": "字体",
    "sandbox_emoji_subtitle": "实时预览",
    "btn_copy": "复制",
    "btn_clear": "清空",
    "emoji_placeholder": "输入或点击表情符号...",
    "palette_title": "常用示例：",
    "cat_expressions": "表情与手势",
    "cat_nature": "动植物与美食",
    "cat_flags": "旗帜",
    "typo_subtitle": "官方字重调节",
    "typo_weight_label": "字重",
    "typo_size_label": "字号：",
    "typo_preview_text": "天地玄黄，宇宙洪荒。日月盈昃，辰宿列张。0123456789",
    "typo_hint": "点击可编辑",

    // Quick Actions
    "action_gboard_title": "清理 Gboard 缓存",
    "action_gboard_desc": "清除键盘残留旧表情",
    "btn_execute": "清理",
    "btn_cleaning": "清理中...",
    "btn_cleaned": "✓ 已清理",
    "action_media_title": "重新索引声音",
    "action_media_desc": "刷新系统媒体库列表",
    "btn_reindex": "重新索引",
    "btn_indexing": "索引中...",
    "btn_indexed": "✓ 完成",
    "action_lock_title": "字体防覆盖保护 (+i)",
    "action_lock_desc": "防止 Google 静默覆盖字体",
    "btn_verify": "检查",
    "btn_verifying": "检查中...",
    "btn_locked": "✓ 已保护",
    "btn_lock_action": "保护 (+i)",
    "btn_locking": "保护中...",

    // Component Status
    "stat_install": "安装",
    "stat_premount": "Pre-Mount",
    "stat_postmount": "Post-Mount",
    "stat_service": "服务",
    "stat_boot": "启动",
    "stat_watcher": "守护进程",
    "status_ok": "✓ 正常",
    "status_active": "运行中",
    "status_inactive": "未运行",
    "status_pending": "等待中",

    // Logs Center
    "log_tab_all": "全部",
    "log_tab_install": "安装",
    "log_tab_postfs": "Pre-Mount",
    "log_tab_postmount": "Post-Mount",
    "log_tab_service": "服务",
    "log_tab_boot": "启动",
    "log_tab_config": "配置",
    "log_search_placeholder": "搜索日志...",
    "btn_refresh_logs": "刷新",
    "btn_copy_logs": "复制",
    "btn_github_issue": "GitHub Issue",
    "btn_export_diag": "导出",
    "terminal_loading": "正在加载日志...",
    "terminal_empty": "未找到日志记录。",
    "terminal_no_match": "未找到结果：",
    "lines_count": "行",
    "showing_lines": "共",

    // Notice Boxes
    "notice_sounds": "保存后请重启设备以应用更改。",
    "notice_visual": "如应用仍显示旧表情，请在「操作」页清理缓存。",

    // Bottom Bar & Reboot Modal
    "btn_save": "保存",
    "btn_saving": "正在保存...",
    "btn_saved": "✓ 已保存",
    "btn_reboot": "重启",
    "modal_reboot_title": "重启设备？",
    "modal_reboot_desc": "重启设备以使更改生效。",
    "modal_btn_cancel": "稍后",
    "modal_btn_confirm": "重启",

    // Star GitHub Modal
    "star_modal_title": "支持此项目！",
    "star_modal_desc": "如果您喜欢 Sound & Emoji iOS，请在 GitHub 仓库点亮 Star！这将帮助该项目持续发展并获取最新更新。",
    "star_modal_btn": "在 GitHub 点亮 Star",
    "star_modal_cancel": "稍后",

    // Toasts
    "toast_saved": "设置已保存！",
    "toast_saved_reboot": "设置已保存！重启以应用系统声音更改。",
    "toast_rebooting": "正在重启...",
    "toast_all_enabled": "已全部启用",
    "toast_all_disabled": "已全部禁用",
    "toast_defaults": "已恢复默认值",
    "toast_copied": "已复制！",
    "toast_copy_logs": "日志已复制！",
    "toast_github_copied": "报告已复制！",
    "toast_gboard_clean": "Gboard 缓存已清理！",
    "toast_media_reindexed": "声音已重新索引！",
    "toast_lock_confirmed": "防覆盖保护 (+i) 已激活！",
    "toast_lock_applied": "防覆盖保护 (+i) 已应用！",
    "toast_lock_warn": "目录未受保护！",
    "toast_exporting": "正在导出...",
    "toast_exported": "诊断报告已导出！",
    "toast_error_generic": "处理数据时出错",
    "toast_emoji_input_warn": "请选择或输入表情",
    "toast_gboard_failed": "清理 Gboard 失败",
    "toast_media_failed": "重新索引失败",
    "toast_lock_failed": "保护目录失败",
    "toast_lock_check_failed": "检查保护失败",
    "toast_copy_failed": "复制失败",
    "toast_export_failed": "导出失败",
    "toast_empty_logs_export": "无日志可导出",
    "toast_empty_logs_copy": "无日志可复制"
  }
};

const LANG_CONFIG = {
  "pt-BR": { label: "PT", full: "Português (BR)", flag: "🇧🇷" },
  "en-US": { label: "EN", full: "English", flag: "🇺🇸" },
  "es-ES": { label: "ES", full: "Español", flag: "🇪🇸" },
  "zh-CN": { label: "ZH", full: "简体中文", flag: "🇨🇳" }
};

let currentLang = "pt-BR";

function detectInitialLanguage() {
  const saved = localStorage.getItem("se_ios_lang");
  if (saved && I18N_DICTIONARY[saved]) {
    return saved;
  }
  const browserLang = (navigator.language || navigator.userLanguage || "").toLowerCase();
  if (browserLang.startsWith("zh")) return "zh-CN";
  if (browserLang.startsWith("es")) return "es-ES";
  if (browserLang.startsWith("en")) return "en-US";
  return "pt-BR";
}

function t(key, fallback = "") {
  const dict = I18N_DICTIONARY[currentLang] || I18N_DICTIONARY["pt-BR"];
  if (dict && dict[key] !== undefined) {
    return dict[key];
  }
  const fallbackDict = I18N_DICTIONARY["pt-BR"];
  if (fallbackDict && fallbackDict[key] !== undefined) {
    return fallbackDict[key];
  }
  return fallback || key;
}

function applyI18nToDOM() {
  document.querySelectorAll("[data-i18n]").forEach((el) => {
    const key = el.getAttribute("data-i18n");
    if (key) {
      const translation = t(key);
      if (translation) {
        el.textContent = translation;
      }
    }
  });

  document.querySelectorAll("[data-i18n-placeholder]").forEach((el) => {
    const key = el.getAttribute("data-i18n-placeholder");
    if (key) {
      const translation = t(key);
      if (translation) {
        el.setAttribute("placeholder", translation);
      }
    }
  });

  const langLabel = document.getElementById("current-lang-label");
  if (langLabel && LANG_CONFIG[currentLang]) {
    langLabel.textContent = LANG_CONFIG[currentLang].label;
  }

  document.querySelectorAll(".lang-opt").forEach((btn) => {
    const btnLang = btn.getAttribute("data-lang");
    if (btnLang === currentLang) {
      btn.classList.add("active");
    } else {
      btn.classList.remove("active");
    }
  });

  document.documentElement.lang = currentLang;
}

function setLanguage(lang) {
  if (!I18N_DICTIONARY[lang]) return;
  currentLang = lang;
  try {
    localStorage.setItem("se_ios_lang", lang);
  } catch (e) {}

  applyI18nToDOM();

  if (typeof window.onLanguageChanged === "function") {
    window.onLanguageChanged(lang);
  }
}

function initI18n() {
  currentLang = detectInitialLanguage();
  applyI18nToDOM();

  const langBtn = document.getElementById("lang-btn");
  const langDropdown = document.getElementById("lang-dropdown");

  if (langBtn && langDropdown) {
    langBtn.addEventListener("click", (e) => {
      e.stopPropagation();
      langDropdown.classList.toggle("show");
    });

    document.querySelectorAll(".lang-opt").forEach((btn) => {
      btn.addEventListener("click", (e) => {
        e.stopPropagation();
        const selected = btn.getAttribute("data-lang");
        if (selected) {
          setLanguage(selected);
          langDropdown.classList.remove("show");
        }
      });
    });

    document.addEventListener("click", (e) => {
      if (!langDropdown.contains(e.target) && e.target !== langBtn) {
        langDropdown.classList.remove("show");
      }
    });
  }
}
