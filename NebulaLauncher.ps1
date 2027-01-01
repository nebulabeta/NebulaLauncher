$ErrorActionPreference = 'Stop'
$script:AppDataPath = Join-Path $env:LOCALAPPDATA 'NebulaLauncher'
$script:Utf8NoBom = [System.Text.UTF8Encoding]::new($false)
try {
    Add-Type -AssemblyName PresentationFramework
    Add-Type -AssemblyName PresentationCore
    Add-Type -AssemblyName WindowsBase
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    Add-Type -AssemblyName Microsoft.VisualBasic
} catch {
    $startupFailure = $_.ToString()
    try {
        New-Item -ItemType Directory -Path $script:AppDataPath -Force | Out-Null
        [System.IO.File]::AppendAllText((Join-Path $script:AppDataPath 'startup-errors.log'), ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + [Environment]::NewLine + 'Échec du chargement des assemblies de démarrage :' + [Environment]::NewLine + $startupFailure + [Environment]::NewLine), $script:Utf8NoBom)
    } catch { }
    try {
        Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
        [void][System.Windows.Forms.MessageBox]::Show(('Nebula ne peut pas charger ses composants graphiques :' + [Environment]::NewLine + $startupFailure + [Environment]::NewLine + 'Journal : ' + (Join-Path $script:AppDataPath 'startup-errors.log')), 'Nebula Launcher', 'OK', 'Error')
    } catch { }
    exit 1
}

$script:AppDataPath = Join-Path $env:LOCALAPPDATA 'NebulaLauncher'
$script:ConfigPath = Join-Path $script:AppDataPath 'runtime-config.json'
$script:LegacyConfigPath = Join-Path $env:APPDATA 'app.skuza.vodka\launcher-config.json'
$script:RuntimeRoot = Join-Path $script:AppDataPath 'engine'
$script:ProfilePath = Join-Path $script:AppDataPath 'profiles.json'
$script:LocalConfigPath = Join-Path $script:AppDataPath 'nebula-local.json'
$script:ConfigBackupPath = Join-Path $script:AppDataPath 'config-backups'
$script:SaveBackupPath = Join-Path $script:AppDataPath 'save-backups'
$script:LogPath = Join-Path $script:AppDataPath 'logs'
$script:Utf8NoBom = [System.Text.UTF8Encoding]::new($false)
# Launcher language. French remains the default. Translations affect display text only.
$script:UiLanguagePath = Join-Path $script:AppDataPath 'ui-language.txt'
$script:UiLanguage = 'fr'
try {
    if (Test-Path -LiteralPath $script:UiLanguagePath -PathType Leaf) {
        $savedLanguage = ([IO.File]::ReadAllText($script:UiLanguagePath)).Trim()
        if ($savedLanguage -in @('fr','en','es','ru')) { $script:UiLanguage = $savedLanguage }
    }
} catch { }
$script:UiTranslations = @{}
$translationRows = @'
[
["Accueil", "Home", "Inicio", "Главная"],
["Moteur", "Engine", "Motor", "Движок"],
["Graphiques", "Graphics", "Gráficos", "Графика"],
["Sauvegardes", "Saves", "Partidas guardadas", "Сохранения"],
["Mods", "Mods", "Mods", "Моды"],
["Outils", "Tools", "Herramientas", "Инструменты"],
["Jouer", "Play", "Jugar", "Играть"],
["Réglages", "Settings", "Ajustes", "Настройки"],
["Paramètres", "Settings", "Configuración", "Параметры"],
["Langue du launcher", "Launcher language", "Idioma del launcher", "Язык лаунчера"],
["Apparence du launcher", "Launcher appearance", "Apariencia del launcher", "Оформление лаунчера"],
["Choisir le moteur", "Choose engine", "Elegir motor", "Выбрать движок"],
["Plus tard", "Later", "Más tarde", "Позже"],
["Utiliser l'autre moteur", "Use the other engine", "Usar el otro motor", "Использовать другой движок"],
["J'ai déjà un moteur", "I already have an engine", "Ya tengo un motor", "У меня уже есть движок"],
["Utiliser ce moteur", "Use this engine", "Usar este motor", "Использовать этот движок"],
["Oui", "Yes", "Sí", "Да"],
["Non", "No", "No", "Нет"],
["Retirer", "Remove", "Quitar", "Удалить"],
["Voir le moteur", "View engine", "Ver motor", "Посмотреть движок"],
["Ouvrir le Gestionnaire des tâches", "Open Task Manager", "Abrir el Administrador de tareas", "Открыть диспетчер задач"],
["Remettre le réglage", "Restore setting", "Restaurar ajuste", "Восстановить настройку"],
["OUVRIR LES PARAMÈTRES D'APPARITION", "Open display settings", "Abrir ajustes de pantalla", "Открыть настройки экрана"],
["OUVRIR LES PARAMÈTRES D'AFFICHAGE", "Open display settings", "Abrir ajustes de pantalla", "Открыть настройки экрана"],
["GRAPHISMES DLSS 5 + FPS", "DLSS 5 graphics + FPS", "Gráficos DLSS 5 + FPS", "Графика DLSS 5 + FPS"],
["REVENIR À MES RÉGLAGES D'AVANT", "Restore previous settings", "Restaurar ajustes anteriores", "Вернуть прежние настройки"],
["INSTALLER CE QUI MANQUE", "Install missing components", "Instalar componentes faltantes", "Установить недостающие компоненты"],
["REMETTRE LE RAY TRACING (MATÉRIEL)", "Restore hardware ray tracing", "Restaurar ray tracing por hardware", "Вернуть аппаратную трассировку лучей"],
["RÉPARER LES SHADERS Nebula Engine", "Repair Nebula Engine shaders", "Reparar shaders de Nebula Engine", "Восстановить шейдеры Nebula Engine"],
["CONVERTIR DANS LE FICHIER", "Convert in file", "Convertir en el archivo", "Преобразовать в файле"],
["PROFIL DLSS 5 VISIBLE (MODÈLE 50 %)", "Visible DLSS 5 profile (50% model)", "Perfil DLSS 5 visible (modelo 50 %)", "Профиль DLSS 5 (модель 50 %)"],
["PROFIL ESSAI DLSS 5 (MODÈLE 25 %)", "DLSS 5 test profile (25% model)", "Perfil de prueba DLSS 5 (modelo 25 %)", "Тестовый профиль DLSS 5 (модель 25 %)"],
["INSTALLER DLSS 5 (NEURAL RENDERING)", "Install DLSS 5 (Neural Rendering)", "Instalar DLSS 5 (Neural Rendering)", "Установить DLSS 5 (Neural Rendering)"],
["ENREGISTRER CE PROFIL", "Save this profile", "Guardar este perfil", "Сохранить профиль"],
["AJUSTER POUR TENIR EN VRAM", "Adjust to fit VRAM", "Ajustar a la VRAM disponible", "Подогнать под объём VRAM"],
["ANNULER L'AJUSTEMENT", "Undo adjustment", "Deshacer ajuste", "Отменить подстройку"],
["INSTALLER DLSS", "Install DLSS", "Instalar DLSS", "Установить DLSS"],
["APPLIQUER AU PROCHAIN LANCEMENT", "Apply on next launch", "Aplicar al próximo inicio", "Применить при следующем запуске"],
["RESTAURER LES DÉFAUTS GRAPHIQUES", "Restore graphics defaults", "Restaurar gráficos predeterminados", "Вернуть стандартную графику"],
["APPLIQUER & LANCER LE JEU", "Apply & launch game", "Aplicar y abrir el juego", "Применить и запустить игру"],
["CRÉER UNE SAUVEGARDE", "Create a backup", "Crear una copia", "Создать резервную копию"],
["RESTAURER LE POINT CHOISI", "Restore selected point", "Restaurar punto elegido", "Восстановить выбранную точку"],
["OUVRIR LES ARCHIVES", "Open archives", "Abrir archivos", "Открыть архивы"],
["INSTALLER / METTRE À JOUR ZENIX", "Install / update Zenix", "Instalar / actualizar Zenix", "Установить / обновить Zenix"],
["OUVRIR LE DOSSIER MODS Nebula Engine", "Open Nebula Engine mods folder", "Abrir carpeta de mods de Nebula Engine", "Открыть папку модов Nebula Engine"],
["CHOISIR…", "Choose…", "Elegir…", "Выбрать…"],
["ACTUALISER LA LISTE", "Refresh list", "Actualizar lista", "Обновить список"],
["OUVRIR LE DOSSIER MODS", "Open mods folder", "Abrir carpeta de mods", "Открыть папку модов"],
["ENREGISTRER", "Save", "Guardar", "Сохранить"],
["OUVRIR MES PHOTOS", "Open my photos", "Abrir mis fotos", "Открыть мои фото"],
["INSTALLER LES RUNTIMES MANQUANTS", "Install missing runtimes", "Instalar componentes faltantes", "Установить недостающие компоненты"],
["REVÉRIFIER", "Check again", "Volver a comprobar", "Проверить снова"],
["UTILISER LE DOSSIER DU LAUNCHER Nebula Engine", "Use Nebula Engine launcher folder", "Usar carpeta del launcher Nebula Engine", "Использовать папку лаунчера Nebula Engine"],
["OUVRIR LES JOURNAUX", "Open logs", "Abrir registros", "Открыть журналы"],
["LANCER LE JEU DIRECT", "Launch game directly", "Iniciar juego directamente", "Запустить игру"],
["CONFIGURATION / PRÉSETS", "CONFIGURATION / PRESETS", "CONFIGURACIÓN / PRESETS", "КОНФИГУРАЦИЯ / ПРОФИЛИ"],
["PROGRESSION / RESTORE POINTS", "PROGRESSION / RESTORE POINTS", "PROGRESO / PUNTOS DE RESTAURACIÓN", "ПРОГРЕСС / ТОЧКИ ВОССТАНОВЛЕНИЯ"],
["MODS / ZENIX", "MODS / ZENIX", "MODS / ZENIX", "МОДЫ / ZENIX"],
["TOOLS / RUNTIME", "TOOLS / RUNTIME", "HERRAMIENTAS / RUNTIME", "ИНСТРУМЕНТЫ / RUNTIME"],
["MFG-UNLOCKER  •  MULTI FRAME GENERATION", "MFG-UNLOCKER  •  MULTI FRAME GENERATION", "MFG-UNLOCKER  •  MULTI FRAME GENERATION", "MFG-UNLOCKER  •  MULTI FRAME GENERATION"],
["DLSS 5  •  NEURAL RENDERING", "DLSS 5  •  NEURAL RENDERING", "DLSS 5  •  NEURAL RENDERING", "DLSS 5  •  NEURAL RENDERING"],
["COMPATIBILITÉ DE TA CONFIGURATION", "Configuration compatibility", "Compatibilidad de tu configuración", "Совместимость конфигурации"],
["PROFILS ADAPTÉS À TON PC", "Profiles for your PC", "Perfiles para tu PC", "Профили для вашего ПК"],
["ÉCRAN ET HDR", "Display and HDR", "Pantalla y HDR", "Экран и HDR"],
["RENDU / NETTETÉ", "Rendering / sharpness", "Renderizado / nitidez", "Рендеринг / резкость"],
["FLUIDITÉ / MONDE", "Smoothness / world", "Fluidez / mundo", "Плавность / мир"],
["MOTEUR : IMAGE ET DLSS 5", "Engine: image and DLSS 5", "Motor: imagen y DLSS 5", "Движок: изображение и DLSS 5"],
["MANETTE DUALSENSE", "DualSense controller", "Mando DualSense", "Контроллер DualSense"],
["FLOUS ET EFFETS D'ÉCRAN", "Blur and screen effects", "Desenfoque y efectos de pantalla", "Размытие и эффекты экрана"],
["RÉGLAGES INTERNES DU JEU (AVANCÉ)", "Internal game settings (advanced)", "Ajustes internos del juego (avanzado)", "Внутренние настройки игры (расширенные)"],
["MOTEUR Nebula Engine", "Nebula Engine", "Nebula Engine", "Движок Nebula Engine"],
["Multiplicateur MFG-Unlocker", "MFG-Unlocker multiplier", "Multiplicador MFG-Unlocker", "Множитель MFG-Unlocker"],
["Rendu DLSS 5", "DLSS 5 rendering", "Renderizado DLSS 5", "Рендеринг DLSS 5"],
["Profil console", "Console profile", "Perfil de consola", "Профиль консоли"],
["Résolution de sortie", "Output resolution", "Resolución de salida", "Выходное разрешение"],
["Upscaler", "Upscaler", "Escalador", "Масштабирование"],
["Mode DLSS / FSR", "DLSS / FSR mode", "Modo DLSS / FSR", "Режим DLSS / FSR"],
["DLSS — modèle", "DLSS model", "Modelo DLSS", "Модель DLSS"],
["Netteté après upscaling", "Post-upscaling sharpness", "Nitidez tras escalado", "Резкость после масштабирования"],
["Filtre de netteté DLSS", "DLSS sharpening filter", "Filtro de nitidez DLSS", "Фильтр резкости DLSS"],
["Netteté des textures sous DLSS / FSR", "Texture sharpness under DLSS / FSR", "Nitidez de texturas con DLSS / FSR", "Резкость текстур с DLSS / FSR"],
["Calculs des shaders (classique)", "Shader maths (classic)", "Cálculos de shaders (clásico)", "Вычисления шейдеров (классический)"],
["Rapides (par défaut)", "Fast (default)", "Rápidos (por defecto)", "Быстрые (по умолчанию)"],
["Exacts + shaders d'origine du jeu", "Exact + the game's own shaders", "Exactos + shaders originales del juego", "Точные + собственные шейдеры игры"],
["Exacts, comme la console", "Exact, like the console", "Exactos, como la consola", "Точные, как на консоли"],
["Sol et objets plus nets sous DLSS / FSR", "Sharper ground and objects under DLSS / FSR", "Suelo y objetos más nítidos con DLSS / FSR", "Чётче земля и объекты с DLSS / FSR"],
["Sous DLSS ou FSR, certaines textures du sol et des objets restent plus douces que les autres : ce réglage les affine aussi. Choisis le niveau de ton mode DLSS / FSR. Attention : tous les shaders sont préparés une nouvelle fois à chaque changement de ce réglage. Peut ajouter un léger scintillement.", "Under DLSS or FSR, some ground and object textures stay softer than the rest: this setting sharpens them too. Pick the level of your DLSS / FSR mode. Careful: every shader is prepared again each time this setting changes. May add slight shimmering.", "Con DLSS o FSR, algunas texturas del suelo y de objetos quedan más suaves que el resto: este ajuste también las afina. Elige el nivel de tu modo DLSS / FSR. Atención: todos los shaders se preparan de nuevo cada vez que cambia este ajuste. Puede añadir un ligero parpadeo.", "С DLSS или FSR некоторые текстуры земли и объектов мягче остальных: эта настройка делает чётче и их. Выберите уровень вашего режима DLSS / FSR. Внимание: при каждом изменении все шейдеры готовятся заново. Возможно лёгкое мерцание."],
["Pour Quality", "For Quality", "Para Quality", "Для Quality"],
["Pour Balanced", "For Balanced", "Para Balanced", "Для Balanced"],
["Pour Performance", "For Performance", "Para Performance", "Для Performance"],
["Désactivé (par défaut)", "Off (default)", "Desactivado (por defecto)", "Выключено (по умолчанию)"],
["Filtrage des textures", "Texture filtering", "Filtrado de texturas", "Фильтрация текстур"],
["Ray Reconstruction (DLSS-RR)", "Ray Reconstruction (DLSS-RR)", "Ray Reconstruction (DLSS-RR)", "Реконструкция лучей (DLSS-RR)"],
["Résolution du rendu neuronal", "Neural rendering resolution", "Resolución de renderizado neuronal", "Разрешение нейронного рендеринга"],
["Portée du Frame Warp", "Frame Warp reach", "Alcance de Frame Warp", "Дальность Frame Warp"],
["Textures", "Textures", "Texturas", "Текстуры"],
["Fenêtre", "Window", "Ventana", "Окно"],
["Sortie HDR10", "HDR10 output", "Salida HDR10", "Вывод HDR10"],
["HDR : luminosité de crête", "HDR peak brightness", "Brillo máximo HDR", "Пиковая яркость HDR"],
["HDR : luminosité générale", "HDR brightness", "Brillo general HDR", "Общая яркость HDR"],
["HDR : niveau des noirs", "HDR black level", "Nivel de negros HDR", "Уровень чёрного HDR"],
["HDR : luminosité du HUD", "HDR HUD brightness", "Brillo del HUD HDR", "Яркость HUD в HDR"],
["Champ de vision 1re personne", "First-person field of view", "Campo de visión en primera persona", "Угол обзора от первого лица"],
["Générateur d'images", "Frame generator", "Generador de imágenes", "Генератор кадров"],
["Plafond de FPS natifs", "Native FPS limit", "Límite de FPS nativos", "Лимит нативных FPS"],
["Distance de dessin", "Draw distance", "Distancia de dibujado", "Дальность прорисовки"],
["Densité de foule", "Crowd density", "Densidad de multitudes", "Плотность толпы"],
["Densité du trafic", "Traffic density", "Densidad del tráfico", "Плотность трафика"],
["Réserve VRAM pour les autres programmes", "VRAM reserved for other programs", "VRAM reservada para otros programas", "Резерв VRAM для других программ"],
["Priorité du jeu (Nebula)", "Game priority (Nebula)", "Prioridad del juego (Nebula)", "Приоритет игры (Nebula)"],
["Distance des détails d'objets", "Object detail distance", "Distancia de detalle de objetos", "Дальность детализации объектов"],
["Distance de l'herbe", "Grass distance", "Distancia del césped", "Дальность прорисовки травы"],
["Workers de rendu", "Render workers", "Hilos de renderizado", "Потоки рендеринга"],
["Préparation shaders / pipelines", "Shader / pipeline preparation", "Preparación de shaders / pipelines", "Подготовка шейдеров / конвейеров"],
["Météo", "Weather", "Clima", "Погода"],
["Mode du HUD F9 au lancement", "F9 HUD mode on launch", "Modo del HUD F9 al iniciar", "Режим HUD F9 при запуске"],
["Manette PlayStation — lecture", "PlayStation controller input", "Entrada del mando PlayStation", "Ввод контроллера PlayStation"],
["Jouer sans ouvrir Nebula", "Play without opening Nebula", "Jugar sin abrir Nebula", "Играть, не открывая Nebula"],
["Pose un seul .exe dans le dossier du jeu. Un double-clic prépare les shaders, puis lance le jeu en natif.", "Puts a single .exe in the game folder. Double-click it: it prepares the shaders, then starts the game in native mode.", "Pone un solo .exe en la carpeta del juego. Con doble clic prepara los shaders y abre el juego en modo nativo.", "Помещает один .exe в папку игры. Двойной щелчок готовит шейдеры и запускает игру в нативном режиме."],
["« Nebula Engine.exe » est dans le dossier du jeu : double-clique dessus pour jouer en natif.", "“Nebula Engine.exe” is in the game folder: double-click it to play in native mode.", "«Nebula Engine.exe» está en la carpeta del juego: haz doble clic para jugar en modo nativo.", "«Nebula Engine.exe» в папке игры: двойной щелчок запускает нативный режим."],
["Poser l'exe", "Add the .exe", "Poner el .exe", "Добавить .exe"],
["Ouvrir le dossier", "Open the folder", "Abrir la carpeta", "Открыть папку"],
["« Nebula Engine.exe » est dans le dossier du jeu. Double-clique dessus : il prépare les shaders la première fois, puis lance le jeu. Tes sauvegardes et tes réglages Nebula sont repris.", "“Nebula Engine.exe” is in the game folder. Double-click it: it prepares the shaders the first time, then starts the game. Your Nebula saves and settings are used.", "«Nebula Engine.exe» está en la carpeta del juego. Haz doble clic: la primera vez prepara los shaders y luego abre el juego. Usa tus partidas y ajustes de Nebula.", "«Nebula Engine.exe» в папке игры. Двойной щелчок: в первый раз готовятся шейдеры, затем запускается игра. Используются ваши сохранения и настройки Nebula."],
["Impossible de poser l'exe dans le dossier du jeu : ", "Could not put the .exe in the game folder: ", "No se pudo poner el .exe en la carpeta del juego: ", "Не удалось поместить .exe в папку игры: "],
["Agrandir", "Maximize", "Maximizar", "Развернуть"],
["Agrandir (F11 : plein écran)", "Maximize (F11: full screen)", "Maximizar (F11: pantalla completa)", "Развернуть (F11: полный экран)"],
["Alertes de performance (F11)", "Performance alerts (F11)", "Alertas de rendimiento (F11)", "Оповещения о производительности (F11)"],
["Taille du HUD F9", "F9 HUD size", "Tamaño del HUD F9", "Размер HUD F9"],
["Nebula Violet • Liquide", "Nebula Violet • Liquid", "Nebula Violeta • Líquido", "Nebula Фиолетовый • Жидкий"],
["Chercher un réglage", "Find a setting", "Buscar un ajuste", "Найти настройку"],
["Modes", "Modes", "Modos", "Режимы"],
["Image et fluidité", "Picture and smoothness", "Imagen y fluidez", "Картинка и плавность"],
["DLSS et couleurs", "DLSS and colours", "DLSS y colores", "DLSS и цвета"],
["Manette et touches", "Controller and keys", "Mando y teclas", "Геймпад и клавиши"],
["Avancé", "Advanced", "Avanzado", "Дополнительно"],
["Animation au démarrage", "Opening animation", "Animación de inicio", "Заставка при запуске"],
["Animations du launcher", "Launcher animations", "Animaciones del launcher", "Анимации лаунчера"],
["PLUS DE FPS", "More FPS", "Más FPS", "Больше FPS"],
["Le N en gelée pendant que Nebula se charge. Elle se passe avec le bouton « Passer ».", "The jelly N while Nebula loads. The Skip button skips it.", "La N de gelatina mientras se carga Nebula. Se puede omitir con el botón « Saltar ».", "Желейная N, пока загружается Nebula. Её можно пропустить кнопкой."],
["Vagues et liquide des boutons. Elles s'arrêtent toutes seules quand la fenêtre n'est pas devant ou que tu joues.", "Waves and liquid buttons. They stop by themselves when the window is not in front or while you play.", "Olas y botones líquidos. Se detienen solas cuando la ventana no está delante o mientras juegas.", "Волны и жидкие кнопки. Останавливаются сами, когда окно не активно или идёт игра."],
["Garde ton mode et ta netteté : baisse seulement ce qui se voit le moins (foule, trafic, brume, objets très loin). Un deuxième clic remet tout.", "Keeps your mode and sharpness: only lowers what is seen least (crowd, traffic, fog, far objects). A second click puts everything back.", "Mantiene tu modo y nitidez: solo baja lo que menos se nota (gente, tráfico, niebla, objetos lejanos). Un segundo clic lo restaura todo.", "Режим и чёткость остаются: снижается только малозаметное (толпа, трафик, туман, дальние объекты). Второй клик всё возвращает."],
["Plus de FPS : retiré, tes listes sont comme avant.", "More FPS: removed, your lists are as before.", "Más FPS: quitado, tus listas están como antes.", "Больше FPS: отменено, списки как раньше."],
["Plus de FPS : tes réglages sont déjà à ce niveau ou plus bas, rien à changer.", "More FPS: your settings are already at this level or lower, nothing to change.", "Más FPS: tus ajustes ya están a ese nivel o más bajos, nada que cambiar.", "Больше FPS: настройки уже на этом уровне или ниже, менять нечего."],
["Reflets ray tracing au maximum", "Maximum ray traced reflections", "Reflejos ray tracing al máximo", "Отражения с трассировкой: максимум"],
["Au lancement. Eau, routes mouillées, vitres et voitures plus nettes. Il faut une RTX, le DLSS et Ray Reconstruction; coûte des FPS et de la mémoire.", "At launch. Sharper water, wet roads, windows and cars. Needs an RTX card, DLSS and Ray Reconstruction; costs FPS and memory.", "Al iniciar. Agua, calles mojadas, cristales y coches más nítidos. Requiere RTX, DLSS y Ray Reconstruction; cuesta FPS y memoria.", "При запуске. Чётче вода, мокрые дороги, стёкла и машины. Нужны RTX, DLSS и Ray Reconstruction; снижает FPS и занимает память."],
["Ray Reconstruction : taille de rendu", "Ray Reconstruction: render size", "Ray Reconstruction: tamaño de render", "Ray Reconstruction: размер рендера"],
["Seulement quand Ray Reconstruction est activé. Défaut : suit le mode DLSS.", "Only when Ray Reconstruction is on. Default: follows the DLSS mode.", "Solo con Ray Reconstruction activado. Por defecto: sigue el modo DLSS.", "Только при включённой Ray Reconstruction. По умолчанию: как режим DLSS."],
["Ray Reconstruction : modèle", "Ray Reconstruction: model", "Ray Reconstruction: modelo", "Ray Reconstruction: модель"],
["En direct. Auto prend le plus récent que ton pilote accepte.", "Live. Auto takes the newest one your driver accepts.", "En directo. Auto usa el más reciente que acepta tu controlador.", "На лету. Авто берёт самую новую, которую принимает драйвер."],
["Luminosité de la scène", "Scene brightness", "Brillo de la escena", "Яркость сцены"],
["En direct, en SDR comme en HDR. 0 ne change rien.", "Live, in SDR and HDR. 0 changes nothing.", "En directo, en SDR y HDR. 0 no cambia nada.", "На лету, в SDR и HDR. 0 ничего не меняет."],
["En direct. 15 = valeur du jeu.", "Live. 15 = the game's value.", "En directo. 15 = valor del juego.", "На лету. 15 = значение игры."],
["Teinte jaune du jeu", "The game's yellow tint", "Tono amarillo del juego", "Жёлтый оттенок игры"],
["En direct. 100 % = l'image du jeu; 0 % = sans la teinte chaude.", "Live. 100% = the game's picture; 0% = without the warm tint.", "En directo. 100 % = imagen del juego; 0 % = sin el tono cálido.", "На лету. 100 % = как в игре; 0 % = без тёплого оттенка."],
["Anticrénelage du jeu (TAA)", "The game's anti-aliasing (TAA)", "Antialiasing del juego (TAA)", "Сглаживание игры (TAA)"],
["Le moteur garde ce qu'il faut quand le DLSS ou le FSR est activé.", "The engine keeps what is needed when DLSS or FSR is on.", "El motor conserva lo necesario cuando DLSS o FSR está activado.", "При DLSS или FSR движок сам сохраняет нужное."],
["Flou de mouvement : force", "Motion blur: strength", "Desenfoque de movimiento: fuerza", "Размытие в движении: сила"],
["En direct, si le flou est activé. 1 = valeur du jeu.", "Live, if blur is on. 1 = the game's value.", "En directo, si el desenfoque está activado. 1 = valor del juego.", "На лету, если размытие включено. 1 = значение игры."],
["Flou de mouvement : longueur", "Motion blur: length", "Desenfoque de movimiento: longitud", "Размытие в движении: длина"],
["En direct, si le flou est activé. 16 = valeur du jeu.", "Live, if blur is on. 16 = the game's value.", "En directo, si el desenfoque está activado. 16 = valor del juego.", "На лету, если размытие включено. 16 = значение игры."],
["Vue à la première personne", "First-person view", "Vista en primera persona", "Вид от первого лица"],
["En direct. F7 la bascule aussi pendant la partie.", "Live. F7 also toggles it while playing.", "En directo. F7 también la cambia durante la partida.", "На лету. F7 тоже переключает её в игре."],
["Correction de la pluie", "Rain fix", "Corrección de la lluvia", "Исправление дождя"],
["En direct. Défaut : suit la case du launcher.", "Live. Default: follows the launcher's box.", "En directo. Por defecto: sigue la casilla del launcher.", "На лету. По умолчанию: как в лаунчере."],
["Fond du HUD F9", "F9 HUD background", "Fondo del HUD F9", "Фон HUD F9"],
["En direct. Plus bas laisse mieux voir le jeu derrière.", "Live. Lower lets you see more of the game behind.", "En directo. Más bajo deja ver mejor el juego detrás.", "На лету. Меньше — лучше видно игру позади."],
["FICHIERS ACTIFS", "Active files", "Archivos activos", "Активные файлы"],
["DOSSIER DE DONNÉES (RÉGLAGES + SAUVEGARDES)", "Data folder (settings + saves)", "Carpeta de datos (ajustes + partidas)", "Папка данных (настройки и сохранения)"],
["Nebula prêt", "Nebula ready", "Nebula listo", "Nebula готов"],
["Jeu fermé", "Game closed", "Juego cerrado", "Игра закрыта"],
["Menu Zenix", "Zenix menu", "Menú Zenix", "Меню Zenix"],
["Perfs Zenix", "Zenix performance", "Rendimiento Zenix", "Производительность Zenix"],
["Réduire", "Minimize", "Minimizar", "Свернуть"],
["Fermer", "Close", "Cerrar", "Закрыть"],
["Auto / Default", "Auto / Default", "Auto / Predeterminado", "Авто / По умолчанию"],
["Économie", "Economy", "Ahorro", "Экономия"],
["Performances", "Performance", "Rendimiento", "Производительность"],
["Équilibré", "Balanced", "Equilibrado", "Сбалансированный"],
["Qualité", "Quality", "Calidad", "Качество"],
["Qualité max", "Max quality", "Calidad máxima", "Макс. качество"],
["Désactivé", "Disabled", "Desactivado", "Выключено"],
["Activé", "Enabled", "Activado", "Включено"],
["Par défaut", "Default", "Predeterminado", "По умолчанию"],
["Faible", "Low", "Bajo", "Низкий"],
["Moyen", "Medium", "Medio", "Средний"],
["Élevé", "High", "Alto", "Высокий"],
["Outils & chemins", "Tools & paths", "Herramientas y rutas", "Инструменты и пути"],
["Nebula installe, met à jour et vérifie le moteur et ses composants depuis cette page.", "Install, update and check the engine and its components here.", "Instala, actualiza y comprueba el motor y sus componentes aquí.", "Устанавливайте, обновляйте и проверяйте движок и его компоненты на этой странице."],
["Tes sauvegardes, à lʼabri.", "Your saves, protected.", "Tus partidas, protegidas.", "Ваши сохранения под защитой."],
["Archives locales du dossier de progression Nebula Engine.", "Local archives of the Nebula Engine progress folder.", "Archivos locales de la carpeta de progreso de Nebula Engine.", "Локальные архивы папки прогресса Nebula Engine."],
["Tes mods, sous contrôle.", "Your mods, under control.", "Tus mods, bajo control.", "Ваши моды под контролем."],
["Nebula installe Zenix comme menu autonome en jeu, indépendant de Menyoo.", "Nebula installs Zenix as a standalone in-game menu, independent of Menyoo.", "Nebula instala Zenix como menú independiente dentro del juego, separado de Menyoo.", "Nebula устанавливает Zenix как отдельное игровое меню, независимое от Menyoo."],
["Utilisé en ce moment", "Currently in use", "En uso ahora", "Сейчас используется"],
["Un autre programme ralentit ton PC", "Another program is slowing your PC", "Otro programa ralentiza tu PC", "Другая программа замедляет ПК"],
["Une nouvelle mise à jour est disponible. Voulez-vous la faire ?", "An update is available. Install it?", "Hay una actualización disponible. ¿Instalarla?", "Доступно обновление. Установить?"],
["La mise à jour n'a pas pu être téléchargée.", "The update could not be downloaded.", "No se pudo descargar la actualización.", "Не удалось загрузить обновление."],
["Vérifie ta connexion. Ta version actuelle n'a pas changé.", "Check your connection. Your current version has not changed.", "Comprueba tu conexión. Tu versión actual no ha cambiado.", "Проверьте соединение. Текущая версия не изменилась."],
["Téléchargement...", "Downloading...", "Descargando...", "Загрузка..."],
["Un réglage NVIDIA anti-crash a disparu", "An NVIDIA crash-prevention setting is missing", "Falta un ajuste de prevención de fallos de NVIDIA", "Отсутствует настройка NVIDIA для предотвращения сбоев"],
["TON ÉCRAN N'EST PAS À SA RÉSOLUTION", "Your display is not at its native resolution", "Tu pantalla no está en su resolución nativa", "Экран работает не в родном разрешении"],
["RUNTIMES MANQUANTS POUR TA CARTE", "Runtimes missing for your card", "Faltan componentes para tu tarjeta", "Не хватает компонентов для видеокарты"],
["VÉRIFICATION AVANT LANCEMENT", "Pre-launch check", "Comprobación antes de iniciar", "Проверка перед запуском"],
["SHADERS OPTIMISÉS DE Nebula Engine INCOMPLETS", "Nebula Engine optimized shaders are incomplete", "Shaders optimizados de Nebula Engine incompletos", "Оптимизированные шейдеры Nebula Engine неполны"],
["NEBULA CONVERTIT CE QUE Nebula Engine IGNORERAIT", "Nebula converts settings the engine would ignore", "Nebula convierte ajustes que el motor ignoraría", "Nebula преобразует настройки, которые движок проигнорирует"],
["TAILLE DU MODÈLE (la sortie reste à la taille de l'écran)", "Model size (output remains at display size)", "Tamaño del modelo (la salida mantiene el tamaño de pantalla)", "Размер модели (вывод остаётся в размере экрана)"],
["VALEURS QUE Nebula Engine IGNORERAIT • CONVERTIES PAR NEBULA", "Values the engine would ignore • converted by Nebula", "Valores que el motor ignoraría • convertidos por Nebula", "Значения, которые движок проигнорирует • преобразованы Nebula"],
["FICHIER DE RÉGLAGES VALIDE", "Settings file valid", "Archivo de ajustes válido", "Файл настроек действителен"],
["PROFILS ENREGISTRÉS", "Saved profiles", "Perfiles guardados", "Сохранённые профили"],
["PROFILS SPÉCIAUX", "Special profiles", "Perfiles especiales", "Специальные профили"],
["GARDE-FOU VRAM • ESTIMATION EN DIRECT", "VRAM guard • live estimate", "Control de VRAM • estimación en directo", "Контроль VRAM • оценка в реальном времени"],
["TOUCHES EN JEU (VÉRIFIÉES DANS LE CODE)", "In-game keys (verified in code)", "Teclas del juego (verificadas en el código)", "Клавиши в игре (проверены в коде)"],
["POINTS DE RESTAURATION", "Restore points", "Puntos de restauración", "Точки восстановления"],
["ZENIX · MODE HISTOIRE", "Zenix · story mode", "Zenix · modo historia", "Zenix · сюжетный режим"],
["DOSSIER MODS Nebula Engine", "Nebula Engine mods folder", "Carpeta de mods de Nebula Engine", "Папка модов Nebula Engine"],
["Dossier de mods externe optionnel", "Optional external mods folder", "Carpeta externa de mods opcional", "Дополнительная внешняя папка модов"],
["PROFIL MATÉRIEL DÉTECTÉ", "Detected hardware profile", "Perfil de hardware detectado", "Обнаруженный профиль оборудования"],
["MONITEUR EN DIRECT", "Live monitor", "Monitor en directo", "Монитор в реальном времени"],
["Lecture…", "Reading…", "Leyendo…", "Чтение…"],
["MODE PHOTO (Nebula Engine Beta)", "Photo mode (Nebula Engine Beta)", "Modo foto (Nebula Engine Beta)", "Фоторежим (Nebula Engine Beta)"],
["RUNTIMES : TOUS LES DLSS, FSR, XESS ET LE RESTE", "Runtimes: DLSS, FSR, XeSS and more", "Componentes: DLSS, FSR, XeSS y más", "Компоненты: DLSS, FSR, XeSS и другие"],
["PRÉ-VÉRIFICATION DE LANCEMENT", "Launch pre-check", "Verificación previa al inicio", "Предварительная проверка запуска"],
["TOUCHES EN JEU", "In-game keys", "Teclas del juego", "Клавиши в игре"],
["EMBER • SOBRE", "Ember • minimal", "Ember • sobrio", "Ember • сдержанный"],
["NEBULA VIOLET • PLANÈTE", "Nebula Violet • planet", "Nebula Violeta • planeta", "Nebula Violet • планета"],
["OCÉAN • CYAN", "Ocean • cyan", "Océano • cian", "Океан • голубой"],
["ROSE • NÉON", "Rose • neon", "Rosa • neón", "Розовый • неон"],
["ÉMERAUDE • JADE", "Emerald • jade", "Esmeralda • jade", "Изумруд • нефрит"],
["MINUIT • BLEU", "Midnight • blue", "Medianoche • azul", "Полночь • синий"],
["Le style s'applique au prochain démarrage de Nebula.", "The style applies next time Nebula starts.", "El estilo se aplica al reiniciar Nebula.", "Стиль применяется при следующем запуске Nebula."],
["Avec Ultrawide activé, Nebula Engine utilise la taille de l'écran. Une sortie plus grande que l'écran coûte sans rendre l'image plus nette.", "With Ultrawide enabled, Nebula Engine uses your display size. A larger output costs performance without making the image sharper.", "Con Ultrawide activado, Nebula Engine usa el tamaño de la pantalla. Una salida mayor consume rendimiento sin mejorar la nitidez.", "При включённом Ultrawide Nebula Engine использует размер экрана. Более высокое разрешение снижает производительность без повышения резкости."],
["Modèles du SDK DLSS 310.x installé. M et L (transformer 2e génération) sont les plus nets; RTX 40/50 les exécutent en FP8. K est plus léger sur RTX 20/30.", "Models from the installed DLSS 310.x SDK. M and L (second-generation transformer) are sharpest; RTX 40/50 run them in FP8. K is lighter on RTX 20/30.", "Modelos del SDK DLSS 310.x instalado. M y L (transformer de segunda generación) son los más nítidos; RTX 40/50 los ejecutan en FP8. K consume menos en RTX 20/30.", "Модели установленного SDK DLSS 310.x. M и L (трансформер второго поколения) наиболее резкие; RTX 40/50 используют FP8. K легче для RTX 20/30."],
["AMD RCAS/CAS sous DLSS, RCAS sous FSR. 0.3 retire le léger voile du DLSS sans halos.", "AMD RCAS/CAS with DLSS, RCAS with FSR. 0.3 removes mild DLSS haze without halos.", "AMD RCAS/CAS con DLSS, RCAS con FSR. 0.3 elimina el ligero velo de DLSS sin halos.", "AMD RCAS/CAS с DLSS, RCAS с FSR. Значение 0.3 убирает лёгкую дымку DLSS без ореолов."],
["RCAS : anti-halo et débruitage (conseillé). CAS : micro-contraste plus marqué. NIS : filtre de NVIDIA.", "RCAS: anti-halo and denoising (recommended). CAS: stronger microcontrast. NIS: NVIDIA filter.", "RCAS: antiaureolas y reducción de ruido (recomendado). CAS: mayor microcontraste. NIS: filtro de NVIDIA.", "RCAS: подавление ореолов и шума (рекомендуется). CAS: усиленный микроконтраст. NIS: фильтр NVIDIA."],
["Taille du modèle : plus grand = effet DLSS 5 plus visible (éclairage, matières, peau), plus de travail GPU et de VRAM. La sortie reste à la même taille. Voir le panneau DLSS 5 plus bas.", "Model size: larger makes DLSS 5 more visible (lighting, materials, skin), using more GPU power and VRAM. Output size stays the same. See the DLSS 5 panel below.", "Tamaño del modelo: uno mayor hace más visible DLSS 5 (iluminación, materiales, piel) y usa más GPU y VRAM. La salida mantiene su tamaño. Consulta el panel DLSS 5 inferior.", "Размер модели: большее значение усиливает DLSS 5 (освещение, материалы, кожа) и требует больше ресурсов GPU и VRAM. Размер вывода не меняется. См. панель DLSS 5 ниже."],
["Degrés que Frame Warp peut tourner une image. 1,9° = le noyau le plus propre de NVIDIA; au-dessus, plus de traînées sur les bords.", "Maximum rotation per frame for Frame Warp. 1.9° uses NVIDIA's cleanest kernel; higher values can cause more edge smearing.", "Rotación máxima por imagen de Frame Warp. 1,9° usa el núcleo más limpio de NVIDIA; valores mayores pueden dejar estelas en los bordes.", "Максимальный поворот кадра в Frame Warp. 1,9° использует наиболее чистое ядро NVIDIA; выше возможны шлейфы по краям."],
["Matériel : ombres et éclairage RT du jeu (défaut Nebula Engine). Désactivé (LARP_RT=off) : DÉCONSEILLÉ. Nebula Engine prévient que le jeu compte sur son ray tracing pour l'éclairage : coupé, les intérieurs deviennent noirs avec des points blancs et le bloom brûle tout. Pris en compte au lancement.", "Hardware: the game's RT shadows and lighting (Nebula Engine default). Disabled (LARP_RT=off) is NOT recommended. The engine warns that the game relies on ray tracing for lighting. Turning it off can make interiors black with white spots and excessive bloom. Applied at launch.", "Hardware: sombras e iluminación RT del juego (predeterminado de Nebula Engine). Desactivado (LARP_RT=off): NO recomendado. El motor advierte que el juego depende del ray tracing para iluminar. Al desactivarlo, los interiores pueden quedar negros con puntos blancos y exceso de bloom. Se aplica al iniciar.", "Аппаратная: RT-тени и освещение игры (по умолчанию в Nebula Engine). Отключение (LARP_RT=off) НЕ рекомендуется. Движок предупреждает, что игра зависит от трассировки для освещения. Без неё интерьеры могут стать чёрными с белыми точками и сильным свечением. Применяется при запуске."],
["Chaque niveau en moins retire environ les trois quarts de la mémoire des textures proches (doc Nebula Engine). Sur 8 Go en 1440p : 1 niveau en moins évite les textures tardives.", "Each step down removes about three quarters of nearby texture memory (Nebula Engine documentation). On 8 GB at 1440p, one step down helps prevent late textures.", "Cada nivel inferior reduce aproximadamente tres cuartas partes de la memoria de texturas cercanas (documentación de Nebula Engine). Con 8 GB a 1440p, bajar un nivel ayuda a evitar texturas tardías.", "Каждое снижение уровня убирает около трёх четвертей памяти ближних текстур (документация Nebula Engine). При 8 ГБ и 1440p снижение на один уровень помогает избежать поздней загрузки текстур."],
["Sans bordure : Direct Flip et Alt+Tab instantané. Alt+Entrée bascule en jeu.", "Borderless: Direct Flip and instant Alt+Tab. Alt+Enter toggles in game.", "Sin bordes: Direct Flip y Alt+Tab instantáneo. Alt+Enter cambia el modo en el juego.", "Без рамки: Direct Flip и мгновенный Alt+Tab. Alt+Enter переключает режим в игре."],
["Uniquement avec un écran HDR et le HDR Windows activé.", "Requires an HDR display and Windows HDR enabled.", "Requiere pantalla HDR y HDR de Windows activado.", "Нужны HDR-дисплей и включённый HDR в Windows."],
["Luminosité de toute l'image sous la crête. 50 = valeur du jeu.", "Brightness of the entire image below the peak. 50 = game default.", "Brillo de toda la imagen por debajo del pico. 50 = valor del juego.", "Яркость всего изображения ниже пика. 50 = значение игры."],
["Plus bas = noirs plus profonds. 50 = valeur du jeu.", "Lower means deeper blacks. 50 = game default.", "Menor valor = negros más profundos. 50 = valor del juego.", "Ниже — более глубокий чёрный. 50 = значение игры."],
["Luminosité de l'interface, des menus et des HUD F9/F10.", "Brightness of the interface, menus and F9/F10 HUDs.", "Brillo de la interfaz, menús y HUD F9/F10.", "Яркость интерфейса, меню и HUD F9/F10."],
["Réduit la latence. Boost garde aussi la carte à sa fréquence maximale.", "Reduces latency. Boost also keeps the GPU at its maximum clock.", "Reduce la latencia. Boost también mantiene la GPU a su frecuencia máxima.", "Снижает задержку. Boost также удерживает максимальную частоту GPU."],
["De 0 % à 150 % dans Nebula Engine. Moins de PNJ = moins de charge CPU (IA et rendu); plus = ville plus vivante.", "From 0% to 150% in Nebula Engine. Fewer NPCs reduce CPU load (AI and rendering); more makes the city livelier.", "De 0 % a 150 % en Nebula Engine. Menos PNJ reducen la carga de CPU (IA y renderizado); más hacen la ciudad más viva.", "От 0 до 150 % в Nebula Engine. Меньше NPC — ниже нагрузка на CPU (ИИ и рендеринг), больше — живее город."],
["De 0 % à 150 %. Moins de véhicules simulés = trajets plus fluides en ville.", "From 0% to 150%. Fewer simulated vehicles mean smoother city driving.", "De 0 % a 150 %. Menos vehículos simulados permiten circular con más fluidez.", "От 0 до 150 %. Меньше машин в симуляции — плавнее поездки по городу."],
["Distance d'affichage du détail de l'herbe.", "Distance at which grass detail is displayed.", "Distancia a la que se muestran los detalles del césped.", "Дальность отображения деталей травы."],
["F9 passe de l'un à l'autre en jeu.", "F9 switches between them in game.", "F9 alterna entre ellos en el juego.", "F9 переключает режимы в игре."],
["Option de Nebula Engine Beta : agrandit ou réduit le HUD F9 et son texte.", "Nebula Engine Beta option: enlarges or shrinks the F9 HUD and its text.", "Opción de Nebula Engine Beta: amplía o reduce el HUD F9 y su texto.", "Опция Nebula Engine Beta: увеличивает или уменьшает HUD F9 и его текст."],
["Glace • Pâle", "Ice • Pale", "Hielo • Pálido", "Лёд • Бледный"],
["Lagon • Turquoise", "Lagoon • Turquoise", "Laguna • Turquesa", "Лагуна • Бирюза"],
["Menthe • Fraîche", "Mint • Fresh", "Menta • Fresca", "Мята • Свежий"],
["Sauge • Douce", "Sage • Soft", "Salvia • Suave", "Шалфей • Мягкий"],
["Citron • Clair", "Lemon • Light", "Limón • Claro", "Лимон • Светлый"],
["Ambre • Doré", "Amber • Gold", "Ámbar • Dorado", "Янтарь • Золотой"],
["Corail • Doux", "Coral • Soft", "Coral • Suave", "Коралл • Мягкий"],
["Carmin • Vif", "Carmine • Bright", "Carmín • Vivo", "Кармин • Яркий"],
["Magenta • Néon", "Magenta • Neon", "Magenta • Neón", "Маджента • Неон"],
["Lavande • Pastel", "Lavender • Pastel", "Lavanda • Pastel", "Лаванда • Пастель"],
["Indigo • Profond", "Indigo • Deep", "Índigo • Profundo", "Индиго • Глубокий"],
["Acier • Clair", "Steel • Light", "Acero • Claro", "Сталь • Светлый"],
["Saphir • Vif", "Sapphire • Bright", "Zafiro • Vivo", "Сапфир • Яркий"],
["Glacier • Froid", "Glacier • Cold", "Glaciar • Frío", "Ледник • Холодный"],
["Jade • Sombre", "Jade • Dark", "Jade • Oscuro", "Нефрит • Тёмный"],
["Forêt • Profonde", "Forest • Deep", "Bosque • Profundo", "Лес • Глубокий"],
["Mousse • Olive", "Moss • Olive", "Musgo • Oliva", "Мох • Оливковый"],
["Or • Antique", "Gold • Antique", "Oro • Antiguo", "Золото • Античный"],
["Cuivre • Chaud", "Copper • Warm", "Cobre • Cálido", "Медь • Тёплый"],
["Braise • Sombre", "Ember Red • Dark", "Brasa • Oscura", "Угли • Тёмный"],
["Framboise • Nuit", "Raspberry • Night", "Frambuesa • Noche", "Малина • Ночь"],
["Orchidée • Vive", "Orchid • Bright", "Orquídea • Viva", "Орхидея • Яркий"],
["Brume • Lavande", "Mist • Lavender", "Niebla • Lavanda", "Туман • Лаванда"],
["Polaire • Givré", "Polar • Frost", "Polar • Helado", "Полярный • Иней"],
["Style actuel", "Current style", "Estilo actual", "Текущий стиль"],
["Appliquer le style", "Apply style", "Aplicar estilo", "Применить стиль"],
["Rejoindre le Discord", "Join our Discord", "Únete al Discord", "Наш Discord"],
["Aide, nouveautés et entraide : ouvre le serveur Discord", "Help, news and community: opens the Discord server", "Ayuda, novedades y comunidad: abre el servidor de Discord", "Помощь, новости и общение: открывает сервер Discord"],
["Choisis ton moteur de rendu", "Choose your renderer", "Elige tu motor de render", "Выберите рендер"],
["Natif", "Native", "Nativo", "Нативный"],
["Classique", "Classic", "Clásico", "Классический"],
["Utiliser le natif", "Use native", "Usar el nativo", "Включить нативный"],
["Avec 8 Go de mémoire vidéo, prends le classique : sur une RTX 4060, le natif est tombé à environ 8 images par seconde en jeu. Nous cherchons à le corriger.", "With 8 GB of video memory, use classic: on an RTX 4060, native dropped to about 8 frames per second in game. We are working on a fix.", "Con 8 GB de memoria de vídeo, usa el clásico: en una RTX 4060, el nativo bajó a unos 8 fotogramas por segundo en el juego. Estamos buscando la solución.", "С 8 ГБ видеопамяти выбирайте классический: на RTX 4060 нативный режим падал примерно до 8 кадров в секунду. Мы работаем над исправлением."],
["MODE CONSOLE", "CONSOLE MODE", "MODO CONSOLA", "РЕЖИМ КОНСОЛИ"],
["Choisis le rendu que tu veux. Nebula l'adapte à la mémoire de ta carte.", "Choose the look you want. Nebula adapts it to your card's memory.", "Elige el aspecto que quieras. Nebula lo adapta a la memoria de tu tarjeta.", "Выберите нужную картинку. Nebula подстроит её под память видеокарты."],
["Le jeu comme sur la console : ses réglages, sa taille d'image et son upscaling. Rien n'est ajouté.", "The game as on the console: its settings, its picture size and its upscaling. Nothing is added.", "El juego como en la consola: sus ajustes, su tamaño de imagen y su escalado. No se añade nada.", "Игра как на консоли: её настройки, размер картинки и масштабирование. Ничего не добавлено."],
["Reviens au moteur 1.8.0.", "Go back to engine 1.8.0.", "Vuelve al motor 1.8.0.", "Вернитесь к движку 1.8.0."],
["Revenir à la 1.8", "Go back to 1.8", "Volver a la 1.8", "Вернуться к 1.8"],
["Le moteur 1.9.0 est retiré : il refaisait tous les shaders au premier lancement. Tes mods, tes réglages et les shaders de ta 1.8 sont gardés.", "Engine 1.9.0 was withdrawn: it made every shader again at its first start. Your mods, your settings and the shaders of your 1.8 are kept.", "El motor 1.9.0 se ha retirado: rehacía todos los shaders en el primer inicio. Se conservan tus mods, tus ajustes y los shaders de tu 1.8.", "Движок 1.9.0 отозван: при первом запуске он заново создавал все шейдеры. Моды, настройки и шейдеры вашей 1.8 сохранены."],
["Reflets bas, distance 80 %, foule 75 %, DLSS ou FSR selon ta carte.", "Low reflections, 80% distance, 75% crowds, DLSS or FSR depending on your card.", "Reflejos bajos, distancia 80 %, multitud 75 %, DLSS o FSR según tu tarjeta.", "Низкие отражения, дальность 80 %, толпа 75 %, DLSS или FSR в зависимости от карты."],
["Textures plus fines et image plus nette que la Series S, sur une base allégée pour ta carte.", "Finer textures and a sharper picture than Series S, on a lighter base for your card.", "Texturas más finas e imagen más nítida que en Series S, con una base ligera para tu tarjeta.", "Более чёткие текстуры и картинка, чем на Series S, с облегчённой основой для вашей карты."],
["Textures plus fines des voitures, des personnages et des décors.", "Finer textures for cars, people and scenery.", "Texturas más finas de coches, personajes y decorados.", "Более чёткие текстуры машин, людей и окружения."],
["Éclairage et reflets en ray tracing, matières et eau en qualité haute.", "Ray-traced lighting and reflections, high-quality materials and water.", "Iluminación y reflejos con ray tracing, materiales y agua en calidad alta.", "Освещение и отражения с трассировкой лучей, материалы и вода высокого качества."],
["La PS5 avec les ombres en ray tracing. Version allégée pour que la mémoire de ta carte tienne.", "PS5 with ray-traced shadows. A lighter version that fits your card's memory.", "La PS5 con sombras por ray tracing. Versión más ligera para la memoria de tu tarjeta.", "PS5 с тенями на трассировке лучей. Облегчённая версия под память вашей карты."],
["La PS5 avec les ombres en ray tracing et toutes les qualités en haut.", "PS5 with ray-traced shadows and every quality set high.", "La PS5 con sombras por ray tracing y todas las calidades en alto.", "PS5 с тенями на трассировке лучей и высоким качеством во всём."],
["Ce mode est celui de tes réglages enregistrés.", "Your saved settings use this mode.", "Tus ajustes guardados usan este modo.", "Сохранённые настройки используют этот режим."],
["Choisis un mode, puis clique sur Appliquer.", "Choose a mode, then click Apply.", "Elige un modo y pulsa Aplicar.", "Выберите режим и нажмите «Применить»."],
["APPLIQUER", "APPLY", "APLICAR", "ПРИМЕНИТЬ"],
["Ultra qualité", "Ultra quality", "Ultra calidad", "Ультра качество"],
["Performance", "Performance", "Rendimiento", "Производительность"],
["Ultra perf.", "Ultra perf.", "Ultra rend.", "Ультра произв."],
["Du jeu", "Game's own", "Del juego", "Игровой"],
["Upscaling", "Upscaling", "Escalado", "Апскейлинг"],
["Réglages personnels", "Custom settings", "Ajustes propios", "Свои настройки"],
["Enregistrement...", "Saving...", "Guardando...", "Сохранение..."],
["Enregistré pour la prochaine partie", "Saved for your next session", "Guardado para la próxima partida", "Сохранено для следующей игры"],
["F10 en jeu pour tout régler", "F10 in game for every setting", "F10 en el juego para ajustarlo todo", "F10 в игре — все настройки"],
["Détails", "Details", "Detalles", "Подробнее"],
["Sur 8 Go, le natif est trop lent : environ 8 images/s mesurées. Prends le classique.", "On 8 GB, native is too slow: about 8 fps measured. Use classic.", "Con 8 GB, el nativo es demasiado lento: unos 8 fps medidos. Usa el clásico.", "На 8 ГБ нативный слишком медленный: около 8 кадров/с. Выберите классический."],
["Réglage auto", "Auto tuning", "Ajuste automático", "Автонастройка"],
["Le plus beau", "Best looking", "Lo más bonito", "Самое красивое"],
["D'après ta partie du", "Based on your session of", "Según tu partida del", "По вашей игре от"],
["Plus précis après ta prochaine partie", "More precise after your next session", "Más preciso tras tu próxima partida", "Точнее после следующей игры"],
["Moins de plantages et une image plus propre. Tes mods, tes réglages et tes shaders sont gardés. L'ancienne version est supprimée pour ne pas prendre de place.", "Fewer crashes and a cleaner picture. Your mods, settings and shaders are kept. The old version is removed so it takes no space.", "Menos cierres y una imagen más limpia. Se conservan tus mods, ajustes y shaders. La versión anterior se elimina para no ocupar espacio.", "Меньше вылетов и чище картинка. Моды, настройки и шейдеры сохраняются. Старая версия удаляется, чтобы не занимать место."],
["Mémoire vidéo estimée", "Video memory", "Memoria de vídeo estimada", "Видеопамять (оценка)"],
["Autre idée", "Another idea", "Otra idea", "Другой вариант"],
["Remettre comme avant", "Put it back", "Volver a lo anterior", "Вернуть как было"],
["Garder", "Keep", "Mantener", "Оставить"],
["Joue 5 minutes ou plus avec ces réglages. Nebula lira ensuite ta partie et te proposera un seul changement.", "Play 5 minutes or more with these settings. Nebula then reads your session and suggests one single change.", "Juega 5 minutos o más con estos ajustes. Nebula leerá la partida y propondrá un solo cambio.", "Поиграйте с этими настройками 5 минут или больше. Затем Nebula прочитает сеанс и предложит одно изменение."],
["Objectif atteint, rien à changer.", "Goal reached, nothing to change.", "Objetivo alcanzado, nada que cambiar.", "Цель достигнута, менять нечего."],
["Utiliser le classique", "Use classic", "Usar el clásico", "Включить классический"],
["Choisi", "Selected", "Elegido", "Выбран"],
["Il faut Nebula Engine Beta 1.8 : clique sur « Mettre à jour » en haut de cette page.", "Needs Nebula Engine Beta 1.8: click « Update » at the top of this page.", "Necesita Nebula Engine Beta 1.8: pulsa « Actualizar » arriba en esta página.", "Нужен Nebula Engine Beta 1.8: нажмите « Обновить » вверху этой страницы."],
["Déjà préparé sur ce PC.", "Already prepared on this PC.", "Ya preparado en este PC.", "Уже подготовлен на этом ПК."],
["Première fois : environ 10 minutes, puis jusqu'à une demi-heure. 7,5 Go libres", "First time: about 10 minutes, then up to half an hour. 7.5 GB free", "Primera vez: unos 10 minutos y luego hasta media hora. 7,5 GB libres", "Первый раз: около 10 минут, затем до получаса. 7,5 ГБ свободно"],
["Mettre à jour", "Update", "Actualizar", "Обновить"],
["Tout est préparé une fois, puis le jeu charge deux gros fichiers au lieu de traduire des milliers de shaders pendant que tu joues.", "Everything is prepared once, then the game loads two big files instead of translating thousands of shaders while you play.", "Todo se prepara una vez; después el juego carga dos archivos grandes en vez de traducir miles de shaders mientras juegas.", "Всё готовится один раз, затем игра загружает два больших файла вместо перевода тысяч шейдеров во время игры."],
["Traduit les shaders pendant le jeu. Démarre tout de suite, sans préparation. Le plus éprouvé.", "Translates shaders while you play. Starts right away, no preparation. The most proven.", "Traduce los shaders mientras juegas. Empieza al momento, sin preparación. El más probado.", "Переводит шейдеры во время игры. Запускается сразу, без подготовки. Самый проверенный."],
["Avec 8 Go de mémoire vidéo : en natif avec la 1.10, une RTX 4060 donne environ 25 à 35 images par seconde en jeu en 1440p, DLSS qualité, sans images générées. Essaie les deux moteurs et garde le plus fluide.", "With 8 GB of video memory: in native with 1.10, an RTX 4060 gives about 25 to 35 frames per second in game at 1440p, DLSS quality, without generated frames. Try both engines and keep the smoother one.", "Con 8 GB de memoria de vídeo: en nativo con la 1.10, una RTX 4060 da unos 25 a 35 fotogramas por segundo en el juego a 1440p, DLSS calidad, sin fotogramas generados. Prueba los dos motores y quédate con el más fluido.", "С 8 ГБ видеопамяти: в нативном режиме 1.10 RTX 4060 даёт примерно 25–35 кадров в секунду в игре в 1440p, DLSS «качество», без генерации кадров. Попробуйте оба движка и оставьте более плавный."]
]
'@ | ConvertFrom-Json
foreach ($row in $translationRows) {
    $key = ([string]$row[0]).Replace([char]0x2019,[char]0x27).Replace([char]0x02BC,[char]0x27)
    $script:UiTranslations[$key] = @{ en=[string]$row[1]; es=[string]$row[2]; ru=[string]$row[3] }
}
# English of every text the table above does not have whole: sentences, and the fixed parts of those put together while running.
# One per line, French then English. Spanish and Russian fall back on it.
$script:UiEnglish = @'
Échec du chargement des assemblies de démarrage :	Startup assemblies failed to load:
Nebula ne peut pas charger ses composants graphiques :	Nebula cannot load its graphics components:
→ 4x (le maximum de Nebula Engine)	→ 4x (the highest Nebula Engine takes)
→ 120 (le moteur utilisé ne connaît pas encore cette limite)	→ 120 (the engine in use does not know this limit yet)
graphics = ultra → qualités du jeu en ultra + ray tracing matériel	graphics = ultra → the game's qualities at ultra + hardware ray tracing
memory_saver : pas d'équivalent dans Nebula Engine Beta, qui rend la VRAM plus tôt quand elle dépasse le budget et garde moins de pages sous 16 Go de RAM. Pour la VRAM, utilise la réserve VRAM / le garde-fou 8 Go de Nebula.	memory_saver: no equivalent in Nebula Engine Beta, which frees VRAM earlier when it goes over budget and keeps fewer pages under 16 GB of RAM. For VRAM, use Nebula's VRAM reserve / 8 GB guard.
prompts : Nebula Engine garde les icônes de boutons du jeu; ligne mise en commentaire.	prompts: Nebula Engine keeps the game's button icons; line commented out.
Le jeu tourne encore. Termine ta session avant de convertir.	The game is still running. End your session before converting.
Les shaders optimisés de Nebula Engine sont complets.	Nebula Engine's optimized shaders are complete.
La copie locale de ce moteur ne contient pas les fichiers manquants. Rien n'a été changé.	The local copy of this engine does not have the missing files. Nothing was changed.
fichier(s) remis depuis la copie du moteur gardée sur ton PC.	file(s) put back from the copy of the engine kept on your PC.
(clé inconnue de Nebula Engine : Nebula la convertit)	(key unknown to Nebula Engine: Nebula converts it)
(valeur refusée par Nebula Engine : Nebula la remplace)	(value refused by Nebula Engine: Nebula replaces it)
Choisis le dossier de jeu contenant game_scarlett_master.exe. Nebula ne copie aucun fichier du jeu.	Choose the game folder that contains game_scarlett_master.exe. Nebula copies no game file.
Configuration annulée : choisis le dossier du jeu pour continuer.	Setup cancelled: choose the game folder to continue.
Le dossier choisi ne contient pas game_scarlett_master.exe.	The chosen folder does not contain game_scarlett_master.exe.
Ce fichier n'existe pas.	This file does not exist.
Ce fichier est le jeu ou le launcher, pas le moteur.	This file is the game or the launcher, not the engine.
Il manque à côté du moteur :	Missing beside the engine:
. Choisis le moteur dans son dossier complet, sans déplacer le fichier seul.	. Choose the engine inside its complete folder, without moving the file alone.
Choisis le programme du moteur, dans son dossier complet	Choose the engine's program, inside its complete folder
Programme du moteur	Engine program
un fichier reçu n'est pas celui attendu (empreinte différente)	a downloaded file is not the expected one (different hash)
une archive contient un chemin interdit	an archive contains a forbidden path
il faut au moins 2 Go libres sur le disque	at least 2 GB of free disk space is needed
Étape 1 sur	Step 1 of
le nouveau moteur n'est pas celui attendu	the new engine is not the expected one
Étape 2 sur	Step 2 of
: shaders du moteur	: engine shaders
Ferme le jeu avant de changer de moteur.	Close the game before changing engine.
Ce moteur est introuvable ou son fichier a changé.	This engine cannot be found or its file has changed.
Le moteur n'a pas été changé :	The engine was not changed:
est de retour. Tes mods, tes réglages et tes shaders sont gardés.	is back. Your mods, settings and shaders are kept.
Ferme le jeu avant de mettre le moteur à jour.	Close the game before updating the engine.
. Tu peux réessayer depuis la page Outils.	. You can try again from the Tools page.
Nebula Engine Beta est à jour (version	Nebula Engine Beta is up to date (version
). Tes mods, tes réglages et tes shaders sont gardés.	). Your mods, settings and shaders are kept.
Nebula Engine Beta est installé. Tu peux jouer.	Nebula Engine Beta is installed. You can play.
Le moteur est en cours d'installation. Attends la fin, puis réessaie.	The engine is being installed. Wait until it is done, then try again.
Il manque le moteur	The engine is missing
Mise à jour de Nebula Engine Beta	Updating Nebula Engine Beta
Installation de Nebula Engine Beta	Installing Nebula Engine Beta
Le moteur n'a pas pu être mis à jour.	The engine could not be updated.
Le moteur n'a pas pu être installé.	The engine could not be installed.
est disponible.	is available.
Installe le moteur pour jouer.	Install the engine to play.
Nebula Engine Beta n'est pas encore sur ce PC. Nebula télécharge tout, vérifie chaque fichier et le range. Le jeu n'est pas fourni.	Nebula Engine Beta is not on this PC yet. Nebula downloads everything, checks each file and puts it in place. The game is not provided.
Un autre moteur est sur ce PC :	Another engine is on this PC:
. Utilise-le seulement si tu sais d'où il vient.	. Only use it if you know where it comes from.
XeMFG non requis pour le GPU détecté.	XeMFG not needed for the detected GPU.
XeMFG : en attente du moteur.	XeMFG: waiting for the engine.
Récupération des runtimes XeSS officiels manquants pour XeMFG. Vérification SHA-256 avant installation.	Getting the official XeSS runtimes missing for XeMFG. SHA-256 check before installing.
L'archive XeSS officielle ne correspond pas à son empreinte attendue.	The official XeSS archive does not match its expected hash.
Fichier manquant dans l'archive Intel :	File missing in the Intel archive:
L'empreinte du fichier Intel	The hash of the Intel file
ne correspond pas.	does not match.
Le moteur actuel n'a pas de copie dans le dossier « engines ». Rien n'a été changé.	The current engine has no copy in the "engines" folder. Nothing was changed.
Ferme le jeu avant cette réparation.	Close the game before this repair.
Le moteur en place n'est pas reconnu : réparation annulée.	The engine in place is not recognized: repair cancelled.
Le chemin du moteur contient un caractère que Windows ne peut pas transmettre.	The engine's path contains a character Windows cannot pass on.
la commande n'a pas répondu en une minute	the command did not answer within a minute
Le réglage n'a pas été remis :	The setting was not restored:
RTX 50 : DLSS natif; 2× conseillé par défaut. Les multiplicateurs supérieurs augmentent les images générées, pas le rythme de rendu réel.	RTX 50: native DLSS; 2× recommended by default. Higher multipliers add generated frames, not real rendering speed.
RTX 30 : DLSS SR; Frame Generation 2× via Unlocker uniquement avec XeMFG vérifié. Le modèle K reste le choix léger; le profil RTX 3070 vise 60 FPS natifs et FG 2×, soit 120 affichés au mieux si 60 natifs sont tenus, pas 120 FPS calculés.	RTX 30: DLSS SR; 2× Frame Generation through Unlocker only with a verified XeMFG. Model K stays the light choice; the RTX 3070 profile aims at 60 native FPS and 2× FG, so 120 displayed at best if 60 native are held, not 120 rendered FPS.
RTX 30 : DLSS SR; M/L peuvent coûter davantage sans FP8. Le modèle K offre un bon équilibre; FG tierce reste désactivée par défaut.	RTX 30: DLSS SR; M/L can cost more without FP8. Model K is a good balance; third-party FG stays off by default.
RTX 20 : DLSS modèle K, le plus léger pour cette carte. La Frame Generation tierce reste désactivée par défaut; tu peux l'activer toi-même.	RTX 20: DLSS model K, the lightest for this card. Third-party Frame Generation stays off by default; you can turn it on yourself.
RTX 40 : DLSS SR et FG 2×; les options Unlocker sont limitées aux runtimes vérifiés.	RTX 40: DLSS SR and 2× FG; the Unlocker options are limited to verified runtimes.
RTX 40 : DLSS SR et FG 2×. Auto laisse Nebula Engine et le pilote choisir selon le mode de rendu.	RTX 40: DLSS SR and 2× FG. Auto lets Nebula Engine and the driver choose by rendering mode.
RTX : FSR/XeSS Frame Generation 2× est disponible en option avec les runtimes; le profil laisse cette génération désactivée par défaut.	RTX: FSR/XeSS 2× Frame Generation is available as an option with the runtimes; the profile leaves it off by default.
Intel Arc : XeSS est choisi comme upscaler si son runtime est installé; FSR reste disponible en secours. La génération XeSS se règle séparément.	Intel Arc: XeSS is chosen as the upscaler if its runtime is installed; FSR stays available as a fallback. XeSS generation is set separately.
Intel Arc : sans runtime XeSS, le profil choisit FSR si disponible, sinon le rendu du jeu.	Intel Arc: without the XeSS runtime, the profile chooses FSR if available, otherwise the game's own rendering.
Radeon RDNA 2+ avec Nebula Engine Beta : prise en charge expérimentale. FSR est le profil par défaut; FG FSR/XeSS 2× reste optionnelle et dépend des runtimes.	Radeon RDNA 2+ with Nebula Engine Beta: experimental support. FSR is the default profile; FSR/XeSS 2× FG stays optional and depends on the runtimes.
Support Radeon expérimental dans Nebula Engine Beta pour RX 6000/7000/9000; cette carte ou cette version n'est pas confirmée. Utilise FSR/Auto et garde la Frame Generation désactivée.	Experimental Radeon support in Nebula Engine Beta for RX 6000/7000/9000; this card or this version is not confirmed. Use FSR/Auto and keep Frame Generation off.
Streamline manque : Frame Generation désactivée; DLSS Super Resolution reste disponible si son runtime est installé.	Streamline is missing: Frame Generation off; DLSS Super Resolution stays available if its runtime is installed.
Profil prudent basé sur le matériel détecté; les fonctions non confirmées restent désactivées.	Careful profile based on the detected hardware; unconfirmed features stay off.
Un téléchargement est déjà en cours.	A download is already running.
Mo) depuis la source utilisée par Nebula Engine ?	MB) from the source Nebula Engine uses?
Nebula vérifie l'empreinte SHA-256 fixée par Nebula Engine et n'écrit que dans	Nebula checks the SHA-256 hash fixed by Nebula Engine and only writes in
\ ; aucun fichier existant n'est remplacé.	\ ; no existing file is replaced.
empreinte de l'archive différente de celle fixée par Nebula Engine	the archive's hash differs from the one fixed by Nebula Engine
aucun	no
de l'archive n'a l'empreinte fixée par Nebula Engine	in the archive has the hash fixed by Nebula Engine
empreinte du fichier différente de celle fixée par Nebula Engine	the file's hash differs from the one fixed by Nebula Engine
Choisis l'option dans Graphiques puis Appliquer.	Choose the option in Graphics, then Apply.
Téléchargement de	Downloading
lancé en arrière-plan. Nebula reste utilisable et te prévient à la fin.	started in the background. Nebula stays usable and tells you when it is done.
Débruitage IA des reflets et éclairages en ray tracing.	AI denoising of ray-traced reflections and lighting.
Frame Generation 3×/4× sur RTX 20/30/40.	3×/4× Frame Generation on RTX 20/30/40.
Accélère DLSS sur RTX 20 et 30.	Speeds up DLSS on RTX 20 and 30.
DLSS 5 Neural Rendering (expérimental, ~711 Mo, coûte des FPS).	DLSS 5 Neural Rendering (experimental, ~711 MB, costs FPS).
Ferme le jeu avant d'installer des runtimes.	Close the game before installing runtimes.
Tous les runtimes utiles à ta carte sont déjà là.	All the runtimes useful for your card are already there.
scripts\get-runtimes.ps1 manque dans le dossier Nebula Engine. Rien n'a été installé.	scripts\get-runtimes.ps1 is missing in the Nebula Engine folder. Nothing was installed.
Nebula utilise le script officiel de Nebula Engine, qui vérifie chaque fichier (SHA-256 et signature). Seuls les runtimes absents sont installés.	Nebula uses Nebula Engine's official script, which checks each file (SHA-256 and signature). Only missing runtimes are installed.
Installation de	Installing
Ferme le jeu avant de changer les graphismes.	Close the game before changing the graphics.
DLSS 5 demande une carte NVIDIA RTX. Sur ta carte, le profil Qualité donne la meilleure image possible.	DLSS 5 needs an NVIDIA RTX card. On your card, the Quality profile gives the best picture possible.
DLSS 5 Neural Rendering est trop lourd pour	DLSS 5 Neural Rendering is too heavy for
Go) : mesuré sur une RTX 4060, 6 à 9 vraies images par seconde en 1440p, puis Nebula Engine le coupe faute de mémoire vidéo. Les routes et les passants se chargent alors en retard.	GB): measured on an RTX 4060, 6 to 9 real frames per second at 1440p, then Nebula Engine turns it off for lack of video memory. Roads and pedestrians then load late.
Nebula applique à la place le profil le plus beau qui reste fluide sur ta carte : DLSS Qualité, textures nettes, distance de vue et foule complètes, reflets hauts, DLSS 5 coupé	Nebula applies instead the best-looking profile that stays smooth on your card: DLSS Quality, sharp textures, full view distance and crowds, high reflections, DLSS 5 off
, Frame Generation 2× si ta carte la gère. Tes réglages actuels sont sauvegardés.	, 2× Frame Generation if your card supports it. Your current settings are backed up.
Attention : à ta dernière partie, Nebula Engine a coupé DLSS 5 au bout de quelques minutes, « mémoire vidéo insuffisante ». Sur	Warning: in your last session, Nebula Engine turned DLSS 5 off after a few minutes, "not enough video memory". On
Go, le modèle de DLSS 5 tient mal à côté du jeu.	GB, the DLSS 5 model hardly fits beside the game.
Nebula peut réessayer en libérant plus de mémoire (textures 2 niveaux en moins, réserve VRAM à 0, ray tracing coupé), sans garantie. Réessayer ?	Nebula can try again by freeing more memory (textures 2 levels lower, VRAM reserve at 0, ray tracing off), without guarantee. Try again?
pour	for
Go), DLSS, Frame Generation 2× si ta carte la gère, Reflex, image sans flou	GB), DLSS, 2× Frame Generation if your card supports it, Reflex, picture without blur
, ray tracing gardé (le couper casse l'éclairage des intérieurs)	, ray tracing kept (turning it off breaks indoor lighting)
. Tes réglages actuels sont sauvegardés : un bouton les remet.	. Your current settings are backed up: one button brings them back.
Appliquer les graphismes DLSS 5 ?	Apply the DLSS 5 graphics?
DLSS 5 est expérimental : il embellit l'image mais coûte des FPS et peut montrer des défauts (visages, reflets).	DLSS 5 is experimental: it improves the picture but costs FPS and can show flaws (faces, reflections).
DLSS 5 est expérimental : il embellit l'image mais coûte des FPS. Continuer ?	DLSS 5 is experimental: it improves the picture but costs FPS. Continue?
Graphismes DLSS 5 prêts. Lance le jeu : F10 > Graphics montre « Neural Rendering ». Si l'image ou les FPS ne te plaisent pas, bouton « Revenir à mes réglages d'avant » sur l'accueil.	DLSS 5 graphics ready. Start the game: F10 > Graphics shows "Neural Rendering". If you do not like the picture or the FPS, use "Back to my previous settings" on the home page.
Graphismes nets appliqués, DLSS 5 coupé. Si tu préfères tes anciens réglages, bouton « Revenir à mes réglages d'avant » sur l'accueil.	Sharp graphics applied, DLSS 5 off. If you prefer your old settings, use "Back to my previous settings" on the home page.
Remettre tes réglages du	Restore your settings of
(avant DLSS 5) ? Les réglages actuels sont sauvegardés eux aussi.	(before DLSS 5)? The current settings are backed up too.
Tes réglages d'avant DLSS 5 sont remis.	Your settings from before DLSS 5 are back.
Indisponible : Reflex 2 Frame Warp demande une NVIDIA RTX.	Unavailable: Reflex 2 Frame Warp needs an NVIDIA RTX.
Ta carte est compatible, mais nvngx_latewarp.dll (signé NVIDIA) manque dans le dossier dlss. Nebula ne le télécharge plus : sa source n'est plus sûre.	Your card is compatible, but nvngx_latewarp.dll (signed by NVIDIA) is missing in the dlss folder. Nebula no longer downloads it: its source is no longer safe.
Expérimental (Nebula Engine Beta) : tourne la vue 3D vers ta visée juste avant l'affichage, HUD intact. Demande un upscaler; marche seul ou avec la Frame Generation DLSS, pas avec celle de FSR/XeSS.	Experimental (Nebula Engine Beta): turns the 3D view towards your aim just before display, HUD intact. Needs an upscaler; works alone or with DLSS Frame Generation, not with FSR/XeSS.
Reflex sur « Activé » au lieu de « Boost »	Reflex on "On" instead of "Boost"
Frame Generation à 2x au lieu de 3x ou 4x	Frame Generation at 2x instead of 3x or 4x
Commandes de dessin prioritaires sur le processeur	Draw commands given priority on the processor
Shaders préparés avant de jouer	Shaders prepared before playing
Garde anti-crash du jeu	Game crash guard
: le même crash est revenu, correction retirée.	: the same crash came back, fix removed.
partie(s) sans ce crash. Il en faut 3 pour la garder.	session(s) without this crash. It takes 3 to keep it.
: la partie a crashé, essai à refaire.	: the session crashed, trial to be done again.
: partie trop courte pour juger, essai à refaire.	: session too short to judge, trial to be done again.
: ça n'aide pas (	: it does not help (
Le réglage NVIDIA anti-crash a disparu : remets-le avec le bouton plus bas, avant d'essayer autre chose.	NVIDIA's anti-crash setting is gone: put it back with the button below before trying anything else.
Le moteur installé maintenant corrige cette cause.	The engine installed now fixes this cause.
Pas de correction automatique connue pour ce crash. Sa cause est détaillée plus bas.	No automatic fix known for this crash. Its cause is detailed below.
Pas d'autre correction à essayer pour cette cause.	No other fix to try for this cause.
Pas de correction automatique pour cette cause.	No automatic fix for this cause.
la carte graphique ou son pilote a cessé de répondre.	the graphics card or its driver stopped responding.
le jeu est resté bloqué trop longtemps.	the game was stuck for too long.
un mod est en cause (	a mod is at fault (
l'erreur vient du code du jeu.	the error comes from the game's code.
le ray tracing du moteur a ouvert une donnée disparue.	the engine's ray tracing opened data that was gone.
l'erreur vient de	the error comes from
minutes de jeu.	minutes of play.
minutes de jeu, à	minutes of play, at
, surtout à cause de :	, mostly because of:
Corrections de Nebula	Nebula's fixes
Essayer à la prochaine partie :	To try in the next session:
Tes réglages ne sont pas modifiés. Nebula compare ensuite les deux parties et retire la correction si elle n'aide pas. Pendant l'essai, cette option ne bouge pas dans F10.	Your settings are not changed. Nebula then compares both sessions and removes the fix if it does not help. During the trial, this option does not move in F10.
: à l'essai à la prochaine partie.	: on trial in the next session.
l'image attend son tour pour l'écran (V-Sync, Frame Generation, rythme de l'écran)	the frame waits its turn for the screen (V-Sync, Frame Generation, screen pacing)
Une limite de FPS un peu sous la fréquence de l'écran ou G-Sync aide; ce n'est pas une question de VRAM.	An FPS limit a little under the screen's refresh rate, or G-Sync, helps; it is not about VRAM.
Commandes de dessin	Draw commands
le processeur traduit les commandes du jeu pour la carte, et l'image les attend	the processor translates the game's commands for the card, and the frame waits for them
Plus il y a d'objets, plus c'est long : foule et trafic plus bas, et pas de programme lourd ouvert pendant le jeu.	The more objects, the longer it takes: lower crowds and traffic, and no heavy program open while playing.
le processeur a mis trop longtemps à préparer l'image (scripts, trafic, piétons)	the processor took too long to prepare the frame (scripts, traffic, pedestrians)
Foule et trafic plus bas, et pas de programme lourd ouvert pendant le jeu.	Lower crowds and traffic, and no heavy program open while playing.
la carte graphique était encore occupée sur l'image d'avant	the graphics card was still busy with the previous frame
NVIDIA Reflex a retenu l'image pour garder une latence basse	NVIDIA Reflex held the frame back to keep latency low
Normal en petit nombre; si c'est fréquent, Reflex « on » au lieu de « boost ».	Normal in small numbers; if frequent, Reflex "on" instead of "boost".
un shader se préparait (premier passage dans un lieu)	a shader was being prepared (first visit to a place)
Disparaît en rejouant au même endroit; laisse la préparation des pipelines en Équilibré.	Goes away when playing in the same place again; leave pipeline preparation on Balanced.
des données passaient vers la carte graphique	data was moving to the graphics card
Signe de VRAM serrée : garde-fou VRAM ou textures un niveau plus bas.	Sign of tight VRAM: VRAM guard or textures one level lower.
Mémoire de la carte	Card memory
Nebula Engine réorganisait la mémoire de la carte	Nebula Engine was rearranging the card's memory
Signe de VRAM serrée : garde-fou VRAM.	Sign of tight VRAM: VRAM guard.
aucune partie de l'image n'a pris plus de 5 ms seule	no part of the frame took more than 5 ms by itself
Rien de précis à régler.	Nothing specific to adjust.
Ferme le jeu avant de changer le ray tracing.	Close the game before changing ray tracing.
Ray tracing remis en « Matériel » pour la prochaine partie. Le reste de tes réglages ne change pas; la configuration d'avant est copiée dans config-backups.	Ray tracing is back on "Hardware" for the next session. The rest of your settings does not change; the previous configuration is copied to config-backups.
pendant le ray tracing : le moteur a ouvert une donnée 3D qui n'existait plus	during ray tracing: the engine opened 3D data that no longer existed
le jeu est resté bloqué trop longtemps et s'est fermé lui-même	the game was stuck for too long and closed itself
la carte graphique ou son pilote a cessé de répondre	the graphics card or its driver stopped responding
dans un mod (	in a mod (
dans le code du jeu lui-même, aucun mod dans la pile	in the game's own code, no mod in the stack
dans le moteur	in the engine
dans	in
Le moteur choisi corrige cette cause.	The chosen engine fixes this cause.
Nebula Fusion corrige cette cause : page Moteur, « Utiliser ce moteur ».	Nebula Fusion fixes this cause: Engine page, "Use this engine".
Coupe le MFG-Unlocker s'il est actif, et ferme les programmes lourds avant de jouer.	Turn off MFG-Unlocker if it is active, and close heavy programs before playing.
Le réglage NVIDIA de mémoire des shaders a disparu : remets-le avec le bouton de l'accueil.	NVIDIA's shader memory setting is gone: put it back with the button on the home page.
Ferme les programmes lourds avant de jouer. Si ça revient, coupe la Frame Generation pour une partie : on saura si elle est en cause.	Close heavy programs before playing. If it comes back, turn Frame Generation off for one session: that tells whether it is at fault.
Retire ce mod pour une partie : on saura s'il est en cause.	Remove this mod for one session: that tells whether it is at fault.
Note ce que tu faisais juste avant : cette cause n'a pas encore de correction connue.	Note what you were doing just before: this cause has no known fix yet.
un mod est dans la pile du crash (	a mod is in the crash stack (
dans Nebula Engine	in Nebula Engine
Note ce que tu faisais dans le menu juste avant et dis-le : le mod en cause est connu.	Note what you were doing in the menu just before and report it: the mod at fault is known.
Essaie la case « Garde anti-crash : liste d'instances » (Graphiques > Performances). Elle corrige un débordement connu du jeu 1.0.2.1, une des causes possibles de crash dans le code du jeu : ce n'est pas prouvé que ce soit le tien.	Try the "Crash guard: instance list" box (Graphics > Performance). It fixes a known overflow of game 1.0.2.1, one of the possible causes of crashes in the game's code: it is not proven to be yours.
Le garde anti-crash est déjà actif : ce crash a une autre cause dans le jeu.	The crash guard is already active: this crash has another cause in the game.
limitée par la mémoire de la carte	limited by the card's memory
Mo) : bouton « Garde-fou » de Graphiques, ou textures un niveau en dessous.	MB): "Guard" button in Graphics, or textures one level lower.
limitée par la carte graphique	limited by the graphics card
Le GPU est le frein : upscaler en Équilibré (le ray tracing reste en Matériel : le couper casse l'éclairage des intérieurs), Ray Reconstruction coupée, sortie à la taille de l'écran.	The GPU is the limit: upscaler on Balanced (ray tracing stays on Hardware: turning it off breaks indoor lighting), Ray Reconstruction off, output at the screen's size.
limitée par le processeur	limited by the processor
Le processeur est le frein : densités de foule et de trafic à 75 %, distance de dessin à 90 %, workers en Auto. Le ray tracing coûte peu ici.	The processor is the limit: crowd and traffic density at 75%, draw distance at 90%, workers on Auto. Ray tracing costs little here.
saccades notées par Nebula Engine : laisse la préparation des pipelines en Équilibré et évite d'ouvrir d'autres programmes lourds pendant le jeu.	stutters noted by Nebula Engine: leave pipeline preparation on Balanced and avoid opening other heavy programs while playing.
DLSS 5 N'A PAS TOURNÉ : Nebula Engine l'a coupé pour toute la partie, « mémoire vidéo insuffisante ». Sur 8 Go, le modèle de DLSS 5 ne tient pas avec le jeu. Reviens à tes réglages d'avant ou utilise le profil Qualité.	DLSS 5 DID NOT RUN: Nebula Engine turned it off for the whole session, "not enough video memory". On 8 GB, the DLSS 5 model does not fit with the game. Go back to your previous settings or use the Quality profile.
DLSS 5 N'A PAS TOURNÉ : Nebula Engine l'a mis en pause («	DLSS 5 DID NOT RUN: Nebula Engine paused it ("
») sans le reprendre.	") without resuming it.
Coupe la Frame Generation et le MFG-Unlocker pour l'avoir (le profil « Essai DLSS 5 » le fait).	Turn off Frame Generation and MFG-Unlocker to get it (the "DLSS 5 trial" profile does it).
Libère de la VRAM (textures 1 niveau en moins).	Free some VRAM (textures 1 level lower).
Les FPS de cette partie sont sans DLSS 5.	This session's FPS are without DLSS 5.
DLSS 5 A TENU toute la partie	DLSS 5 HELD for the whole session
vraies images par seconde en moyenne. En dessous de 30, reviens au profil « Net + fluide ».	real frames per second on average. Below 30, go back to the "Sharp + smooth" profile.
le travail lui-même est long : foule et trafic plus bas	the work itself is long: lower crowds and traffic
le travail attendait un cœur libre : ferme les programmes lourds	the work was waiting for a free core: close heavy programs
le jeu n'avait pas fini de donner son travail : ça vient de lui	the game had not finished handing over its work: it comes from the game
images ont attendu le processeur plus de 25 ms :	frames waited for the processor more than 25 ms:
% de calcul,	% computing,
% de file d'attente,	% queueing,
% à attendre le jeu.	% waiting for the game.
RAY TRACING COUPÉ pendant cette partie : Nebula Engine prévient que ça casse l'éclairage des intérieurs (zones noires avec des points blancs, objets qui brillent, bloom). Bouton « Remettre le ray tracing » juste en dessous.	RAY TRACING OFF during this session: Nebula Engine warns that it breaks indoor lighting (black areas with white dots, glowing objects, bloom). "Restore ray tracing" button just below.
Mémoire du PC presque pleine (il restait	PC memory almost full (
Mo) : Nebula Engine a ralenti la préparation des pipelines. Ferme le navigateur, Discord et les autres programmes lourds avant de jouer.	MB were left): Nebula Engine slowed down pipeline preparation. Close the browser, Discord and other heavy programs before playing.
Frame Generation à	Frame Generation at
× : la carte calcule	×: the card computes
fausses images pour une vraie, ce qui lui prend du temps et fait baisser les vraies images. Sur RTX 40, 2× ou 3× donne un jeu plus réactif.	generated frames for one real frame, which takes its time and lowers the real frames. On RTX 40, 2× or 3× makes the game more responsive.
Mémoire de Windows trop juste : il reste	Windows memory too tight:
Go réservables sur	GB can still be reserved out of
, et le jeu en prend environ 19 en ville. Risque de saccades et de fermeture du jeu.	, and the game takes about 19 in the city. Risk of stutter and of the game closing.
Ce qui en prend le plus :	What takes the most:
DLSS 5 Neural Rendering est activé mais ne peut pas tourner :	DLSS 5 Neural Rendering is on but cannot run:
Reflex 2 Frame Warp est activé mais	Reflex 2 Frame Warp is on but
Reflex 2 Frame Warp ne marche pas avec la Frame Generation	Reflex 2 Frame Warp does not work with
: Nebula Engine le bloquera. Choisis la Frame Generation DLSS.	Frame Generation: Nebula Engine will block it. Choose DLSS Frame Generation.
Windows affiche ton écran en	Windows shows your screen at
alors qu'il est fait pour	although it is made for
: le jeu sera étiré et flou. Paramètres Windows > Affichage > Résolution de l'écran.	: the game will be stretched and blurry. Windows Settings > Display > Display resolution.
. Ferme-le avant de jouer.	. Close it before playing.
Il ne reste que	Only
Mo de mémoire libre sur le PC : ferme le navigateur, Discord et les programmes lourds, sinon Nebula Engine ralentit et le jeu saccade.	MB of memory left on the PC: close the browser, Discord and heavy programs, otherwise Nebula Engine slows down and the game stutters.
Valeur que Nebula Engine ignorerait (Nebula la convertit au lancement) :	Value Nebula Engine would ignore (Nebula converts it at start):
Expérimental : réseau neuronal NVIDIA appliqué à l'image finie. Demande un upscaler actif. Coûte des FPS et de la VRAM : sur une carte de 8 Go, à essayer avec la résolution neuronale à 75 % ou 50 %.	Experimental: NVIDIA neural network applied to the finished picture. Needs an active upscaler. Costs FPS and VRAM: on an 8 GB card, try it with neural resolution at 75% or 50%.
Indisponible : DLSS 5 Neural Rendering demande une NVIDIA RTX.	Unavailable: DLSS 5 Neural Rendering needs an NVIDIA RTX.
Sur RTX 20/30/40, il faut Nebula Engine Beta.	On RTX 20/30/40, Nebula Engine Beta is needed.
demande 610.88 ou plus récent pour les RTX 20/30/40.	needs 610.88 or newer for RTX 20/30/40.
RTX 20/30/40 via le chargeur openNR de	RTX 20/30/40 through the openNR loader of
Ta carte et ton pilote sont compatibles (	Your card and driver are compatible (
). Il manque dlss-nr-compat\nvngx_dlssnr.dll : bouton ci-dessous (archive de 711 Mo, empreintes fixées par Nebula Engine vérifiées).	). dlss-nr-compat\nvngx_dlssnr.dll is missing: button below (711 MB archive, checked against the hashes fixed by Nebula Engine).
à installer avant de jouer	to install before playing
FICHIERS DE SAUVEGARDE, DERNIER	SAVE FILES, LAST ONE
TEMPÉRATURE PROCESSEUR  non disponible : Windows ne la donne pas sans pilote du fabricant	PROCESSOR TEMPERATURE  not available: Windows does not give it without the maker's driver
Mo de RAM	MB of RAM
Moniteur arrêté après 3 erreurs (détails dans nebula.log).	Monitor stopped after 3 errors (details in nebula.log).
Style enregistré. Il s'appliquera au prochain démarrage de Nebula.	Style saved. It applies the next time Nebula starts.
. Enregistre-le seulement si tu veux activer ce profil; Nebula crée une copie des réglages actuels lors de la sauvegarde.	. Save it only if you want to use this profile; Nebula copies the current settings when saving.
Image nette sélectionnée : flou de mouvement, profondeur de champ, mirage de chaleur, vignettes et bords sombres désactivés; netteté RCAS 0.3; textures au LOD NVIDIA (mip bias auto). Si des blocs carrés apparaissent sur les bords, réactive « Bords sombres » (option partielle dans Nebula Engine). Rien n'est écrit avant « Appliquer ».	Sharp picture selected: motion blur, depth of field, heat haze, vignettes and dark edges off; RCAS sharpness 0.3; textures at NVIDIA's LOD (auto mip bias). If square blocks appear at the edges, turn "Dark edges" back on (partial option in Nebula Engine). Nothing is written before "Apply".
Sortie	Output
: les tampons de sortie, de génération d'images et de l'UI suivent cette taille.	: the output, frame generation and UI buffers follow this size.
La sortie dépasse l'écran (	The output is larger than the screen (
px pour un écran de	px for a
px) : coût sans gain visible.	px screen): cost without visible gain.
Upscaler du jeu (TAAU) : pas de DLSS/FSR actif.	The game's upscaler (TAAU): no DLSS/FSR active.
DLAA / natif : rendu interne à pleine taille, le plus coûteux.	DLAA / native: internal rendering at full size, the most expensive.
Textures complètes : chaque niveau en moins retire environ les trois quarts de la mémoire des textures proches (doc Nebula Engine).	Full textures: each level lower removes about three quarters of the memory of nearby textures (Nebula Engine documentation).
Ray Reconstruction : modèle DLSS-RR chargé en plus du DLSS.	Ray Reconstruction: DLSS-RR model loaded on top of DLSS.
Distance de dessin au-dessus de 100 % : plus d'objets et de textures chargés au loin.	Draw distance above 100%: more objects and textures loaded in the distance.
textures « 1 niveau en moins »	textures "1 level lower"
sortie à la taille de l'écran	output at the screen's size
mode Quality au lieu de DLAA	Quality mode instead of DLAA
réserve VRAM de 1 Go si un navigateur ou OBS reste ouvert	VRAM reserve of 1 GB if a browser or OBS stays open
ou le bouton « Garde-fou	or the "Guard
Go » qui fait tout ça en gardant le ray tracing	GB" button, which does all of this and keeps ray tracing
Conseil pour	Advice for
Risque VRAM	VRAM risk
• sortie	• output
• rendu interne ≈	• internal rendering ≈
Le modèle DLSS 5 de Nebula Engine n'est pas installé : utilise d'abord « Graphismes DLSS 5 » sur l'accueil, qui le télécharge (même source et même empreinte que Nebula Engine).	Nebula Engine's DLSS 5 model is not installed: first use "DLSS 5 graphics" on the home page, which downloads it (same source and same hash as Nebula Engine).
Essai DLSS 5 sélectionné : le vrai DLSS 5 de Nebula Engine avec son modèle à 25 %, ray tracing gardé (le couper casse l'éclairage des intérieurs) (au lieu de 100 % dans tes parties précédentes : moins de travail pour la carte, un peu moins de détails fins), DLSS Équilibré, Frame Generation et MFG-Unlocker coupés (avec eux, Nebula Engine met DLSS 5 en pause), textures 1 niveau en moins, Reflex. Ce n'est pas garanti : après la partie, l'accueil montre si DLSS 5 a tenu et tes vraies FPS. Rien n'est écrit avant « Appliquer ».	DLSS 5 trial selected: Nebula Engine's real DLSS 5 with its 25% model, ray tracing kept (turning it off breaks indoor lighting) (instead of 100% in your previous sessions: less work for the card, slightly less fine detail), DLSS Balanced, Frame Generation and MFG-Unlocker off (with them, Nebula Engine pauses DLSS 5), textures 1 level lower, Reflex. It is not guaranteed: after the session, the home page shows whether DLSS 5 held and your real FPS. Nothing is written before "Apply".
Net + fluide sélectionné : ray tracing gardé en Matériel (le couper casse l'éclairage des intérieurs, d'après Nebula Engine), textures 1 niveau en moins au lieu de 2 (plus nettes), DLSS Quality gardé, netteté 0.3 au lieu de 1 (pas de halos ni de scintillement), Frame Generation 2× au lieu de 3× à 6× (moins de latence, MFG-Unlocker remis sur « Comme la Frame Generation »), DLSS 5 coupé, Reflex activé (Boost retenait l'image : 512 saccades sur 797 dans une partie d'une heure ici), foule 100 %, réserve 1 Go, flous coupés. Rien n'est écrit avant « Appliquer ».	Sharp + smooth selected: ray tracing kept on Hardware (turning it off breaks indoor lighting, according to Nebula Engine), textures 1 level lower instead of 2 (sharper), DLSS Quality kept, sharpness 0.3 instead of 1 (no halos or shimmer), Frame Generation 2× instead of 3× to 6× (less latency, MFG-Unlocker back on "Same as Frame Generation"), DLSS 5 off, Reflex on (Boost held frames back: 512 of 797 stutters in a one-hour session here), 100% crowds, 1 GB reserve, blurs off. Nothing is written before "Apply".
Go sélectionné : textures 1 niveau en moins (≈ −75 % sur les textures proches selon Nebula Engine), sortie pas plus grande que l'écran, Quality au lieu de DLAA, Ray Reconstruction coupée, reflets ultra → élevés, budget VRAM du moteur abaissé de 1 Go (--card-budget), netteté des textures NVIDIA. Ray tracing et image nette gardés. Rien n'est écrit avant « Appliquer ».	GB selected: textures 1 level lower (≈ −75% on nearby textures according to Nebula Engine), output no larger than the screen, Quality instead of DLAA, Ray Reconstruction off, ultra reflections → high, engine VRAM budget lowered by 1 GB (--card-budget), NVIDIA texture sharpness. Ray tracing and sharp picture kept. Nothing is written before "Apply".
(mesure à la prochaine partie)	(measured in the next session)
+ ta partie du	+ your session of
Ajusté pour tenir en VRAM :	Adjusted to fit in VRAM:
. « Annuler l'ajustement » remet les valeurs d'avant. Rien n'est écrit avant « Appliquer ».	. "Undo the adjustment" restores the previous values. Nothing is written before "Apply".
Ajustement annulé : les valeurs d'avant sont de retour dans Nebula.	Adjustment undone: the previous values are back in Nebula.
Go estimés sur	GB estimated of
Go utilisables • source :	GB usable • source:
Mémoire de la carte inconnue : pas d'estimation	Card memory unknown: no estimate
Moins de 0,55 Go de marge : ça passe, mais un navigateur ou OBS ouvert peut faire déborder la carte.	Less than 0.55 GB of margin: it fits, but an open browser or OBS can overflow the card.
De la marge : rien à couper.	Some margin: nothing to turn off.
, images doublées par le DLSS	, frames doubled by DLSS
. Rien n'est écrit avant « Appliquer ».	. Nothing is written before "Apply".
Réglages enregistrés pour la prochaine partie. La configuration précédente a été copiée dans config-backups.	Settings saved for the next session. The previous configuration was copied to config-backups.
Profil	Profile
, flou de mouvement / profondeur de champ / mirage coupés. Rendu interne ≈	, motion blur / depth of field / haze off. Internal rendering ≈
Plus de FPS :	More FPS:
réglages baissés. Clique sur « Appliquer » pour les garder; reclique sur la carte pour revenir.	settings lowered. Click "Apply" to keep them; click the card again to go back.
Valeurs neutres sélectionnées dans Nebula; aucun fichier ne sera écrit avant « Appliquer au prochain lancement ».	Neutral values selected in Nebula; no file is written before "Apply at next start".
pas d'accélération graphique complète pour WPF	no full graphics acceleration for WPF
Go de RAM	GB of RAM
Passer du natif au classique	Switch from native to classic
La mémoire de ta carte est pleine.	Your card's memory is full.
Activer la Frame Generation 2×	Turn on 2× Frame Generation
C'est ton processeur qui limite.	Your processor is the limit.
C'est ta carte graphique qui limite.	Your graphics card is the limit.
Couper les ombres en ray tracing	Turn off ray-traced shadows
Ta carte a de la marge.	Your card has headroom.
Activer les ombres en ray tracing	Turn on ray-traced shadows
Nebula n'a plus de réglage utile à proposer pour cet objectif.	Nebula has no more useful setting to suggest for this goal.
Une correction de Nebula est à l'essai : le réglage auto attend son résultat.	A Nebula fix is on trial: auto tuning waits for its result.
La suite après ta prochaine partie.	More after your next session.
» n'a pas aidé :	" did not help:
Au dernier lancement, le natif n'a pas démarré et le classique a pris sa place :	At the last start, native did not start and classic took its place:
Le compteur F9 et le panneau F10, dessinés par Nebula.	The F9 counter and the F10 panel, drawn by Nebula.
Le travail du processeur mieux réparti, le rendu des cheveux et le mode Ray Reconstruction, au choix.	Better spread processor work, hair rendering and the Ray Reconstruction mode, as you choose.
Ray tracing réglé pour les RTX 20, 30 et 40, mémoire des shaders surveillée.	Ray tracing tuned for RTX 20, 30 and 40, shader memory watched.
Le socle	The foundation
Moins de saccades et de mémoire vidéo, 50 shaders écrits à la main.	Less stutter and video memory, 50 hand-written shaders.
Le cœur graphique	The graphics core
Exacts : les calculs d'image suivent ceux de la console au plus près, sans les raccourcis prévus pour NVIDIA et Intel. Les Radeon sont déjà en exact, sauf certaines RX 9000. Coûte des images par seconde : environ 11 % mesurés sur RTX 4060 avec un ancien moteur. Attention : tous les shaders sont préparés une nouvelle fois à chaque changement de ce réglage. « Shaders d'origine » n'utilise en plus aucun shader réécrit par le moteur : encore plus lent. Nouveau, pas encore essayé en jeu avec ce moteur.	Exact: picture maths follow the console's as closely as possible, without the shortcuts made for NVIDIA and Intel. Radeon cards are already exact, except some RX 9000. Costs frames per second: about 11% measured on an RTX 4060 with an older engine. Careful: every shader is prepared again each time this setting changes. “The game's own shaders” also uses none of the shaders rewritten by the engine: slower still. New, not yet tried in the game with this engine.
Shaders prêts avant de jouer	Shaders ready before you play
Ceux que tu as déjà utilisés sont préparés pendant le chargement.	The ones you already used are prepared during loading.
Arbres et objets	Trees and objects
En natif, ce qui s'efface au loin reste dessiné pendant que sa forme suivante se prépare.	In native, what fades in the distance stays drawn while its next form is prepared.
Toutes les cartes dès 4 Go	Every card from 4 GB
Les textures et les réserves s'adaptent à la mémoire de ta carte.	Textures and reserves adapt to your card's memory.
Place gardée sur la carte	Room kept on the card
Sur une carte de 8 Go ou moins, le jeu demande à Windows de garder sa mémoire.	On a card of 8 GB or less, the game asks Windows to keep its memory.
PC avec peu de RAM	PCs with little RAM
En classique, sous 24 Go, seuls les shaders vraiment utilisés restent en mémoire.	In classic, below 24 GB, only the shaders really used stay in memory.
Shader refusé, shader redemandé	Refused shader, asked again
Quand le pilote refuse un shader, le moteur le redemande au lieu de l'abandonner.	When the driver refuses a shader, the engine asks again instead of giving up.
Objets cassés	Broken objects
Un morceau d'objet qui n'existe plus est ignoré au lieu de fermer le jeu.	A piece of an object that is gone is skipped instead of closing the game.
Un script qui cherche un objet disparu reçoit « non » quand c'est sans risque, au lieu de planter.	A script looking for an object that is gone gets "no" when that is safe, instead of crashing.
Plus de place pour les mods	More room for mods
Les réserves du jeu sont agrandies pour les véhicules ajoutés.	The game's pools are larger for added vehicles.
DLSS, FSR et XeSS	DLSS, FSR and XeSS
Choisis l'agrandissement d'image qui va avec ta carte, ou garde celui du jeu.	Pick the upscaler that suits your card, or keep the game's own.
Et aussi	And also
Il dessine l'image du jeu avec ta carte graphique.	It draws the game's picture with your graphics card.
Licences et crédits	Licences and credits
Une donnée 3D disparue est ignorée au lieu de fermer le jeu.	Lost 3D data is skipped instead of closing the game.
Ray tracing réglé pour les RTX 20, 30 et 40, textures suivies en conduite.	Ray tracing tuned for RTX 20, 30 and 40, textures that keep up while driving.
Tes réglages, tes mods et tes sauvegardes ne changent pas quand il est mis à jour.	Your settings, mods and saves do not change when it is updated.
(un mineur de cryptomonnaie : si ce n'est pas toi qui l'as installé, fais une analyse avec Sécurité Windows)	(a cryptocurrency miner: if you did not install it yourself, run a scan with Windows Security)
% du processeur	% of the processor
Le jeu a besoin de ton processeur : ça donne des freezes et moins d'images par seconde. Ferme ce programme avant de jouer.	The game needs your processor: this causes freezes and fewer frames per second. Close this program before playing.
. Nebula redémarre tout seul, tes réglages et tes sauvegardes ne changent pas.	. Nebula restarts by itself, your settings and saves do not change.
Mise à jour vers la version	Updating to version
Ferme d'abord le jeu, puis clique encore sur Oui.	Close the game first, then click Yes again.
Ferme le jeu avant de changer de moteur de rendu.	Close the game before changing renderer.
Moteur de rendu	Renderer
Le natif demande 7,5 Go libres pour se préparer. Il reste	Native needs 7.5 GB free to prepare itself.
Go sur ce disque.	GB left on this disk.
La première fois, Nebula Engine prépare ton jeu avant de le lancer :	The first time, Nebula Engine prepares your game before starting it:
• environ 10 minutes pour les shaders, plus sur un petit processeur;	• about 10 minutes for the shaders, more on a small processor;
• puis de quelques minutes à une demi-heure pour les pipelines. Le bouton « Jouer maintenant » les laisse pour plus tard.	• then a few minutes to half an hour for the pipelines. The "Play now" button leaves them for later.
Il faut 7,5 Go libres pendant la préparation. Ensuite, environ 1,5 Go reste utilisé, et jusqu'à 3 Go dans le cache.	7.5 GB must be free during preparation. Afterwards about 1.5 GB stays used, and up to 3 GB in the cache.
Le dossier du jeu n'est pas modifié. Tes sauvegardes et tes réglages sont les mêmes. Si le natif ne peut pas démarrer, le classique prend sa place.	The game folder is not modified. Your saves and settings are the same. If native cannot start, classic takes its place.
Choisir le natif ?	Choose native?
Ferme le jeu avant.	Close the game first.
cette version du jeu n'est pas celle que le natif connaît (1.0.2.1).	this version of the game is not the one native knows (1.0.2.1).
il manque de la place sur le disque.	there is not enough disk space.
la carte graphique ou son pilote ne permet pas le natif. Détail :	the graphics card or its driver does not allow native. Detail:
Une mise à jour du pilote peut l'effacer. Sans lui, NVIDIA garde peu de mémoire pour les shaders du jeu et la carte peut décrocher en pleine partie. Le bouton le remet pour ce jeu seulement; Windows te demandera l'autorisation.	A driver update can erase it. Without it, NVIDIA keeps little memory for the game's shaders and the card can drop out in the middle of a session. The button puts it back for this game only; Windows will ask for your permission.
Windows l'affiche en	Windows shows it at
. Le jeu sort alors à cette taille et l'écran l'étire : image floue et déformée. Remets	. The game then outputs at that size and the screen stretches it: blurry, distorted picture. Set
(recommandé) dans les paramètres d'affichage.	(recommended) in the display settings.
ANALYSE DE TA DERNIÈRE SESSION  •	ANALYSIS OF YOUR LAST SESSION  •
Images calculées par le jeu (avant Frame Generation) :	Frames rendered by the game (before Frame Generation):
ms par image, attente GPU dans les saccades ≈	ms per frame, GPU wait in stutters ≈
ms). Lu dans le journal de Nebula Engine, qui ne fait pas ce bilan lui-même.	ms). Read in the log of Nebula Engine, which does not draw up this summary itself.
• dernier le	• last on
Nebula a relu tes réglages comme Nebula Engine le fera. Nebula Engine ne le signale que dans son journal, une fois le jeu lancé :	Nebula read your settings again the way Nebula Engine will. Nebula Engine only reports this in its log, once the game is running:
fichier(s) de liaison manquent dans shader-replace (mise à jour faite depuis l'updater 0.7.1). Nebula Engine utilise alors des shaders traduits à la place de ses 4 shaders optimisés : moins de FPS (Nebula Engine annonce +8 à +15 % avec eux). Nebula ajoute seulement les fichiers manquants, depuis la publication officielle vérifiée par SHA-256.	binding file(s) are missing in shader-replace (updated from updater 0.7.1). Nebula Engine then uses translated shaders in place of its 4 optimized shaders: fewer FPS (Nebula Engine states +8 to +15% with them). Nebula adds only the missing files, from the official release checked by SHA-256.
Ton settings.ini contient des valeurs d'une ancienne couche que	Your settings.ini contains values from an older layer that
ne lit pas. Au lancement, Nebula leur applique déjà l'équivalent qui marche (sans modifier le fichier). « Convertir » les écrit pour de bon, avec une copie de sécurité :	does not read. At start, Nebula already applies the equivalent that works (without changing the file). "Convert" writes them for good, with a safety copy:
. Ouvre Réglages graphiques puis Appliquer pour les remplacer.	. Open Graphics settings then Apply to replace them.
Nebula et le launcher Nebula Engine officiel utilisent deux dossiers de données différents (réglages et sauvegardes séparés). Voir Outils > Dossier de données.	Nebula and the official Nebula Engine launcher use two different data folders (separate settings and saves). See Tools > Data folder.
× : il faut MFG-Unlocker (RTX 20/30/40 avec le fichier mfg\MFGUnlocker.dll de Nebula Engine) ou une RTX 50. Ce PC ne l'a pas.	×: MFG-Unlocker is needed (RTX 20/30/40 with Nebula Engine's mfg\MFGUnlocker.dll file) or an RTX 50. This PC does not have it.
Frame Generation coupée dans Nebula. Rien n'est écrit avant « Appliquer ».	Frame Generation turned off in Nebula. Nothing is written before "Apply".
: PAS DE MFG	: NO MFG
PAS NÉCESSAIRE SUR RTX 50	NOT NEEDED ON RTX 50
PRÊT  •  PAS UTILISÉ AVEC CES RÉGLAGES	READY  •  NOT USED WITH THESE SETTINGS
INDISPONIBLE SUR CE PC	UNAVAILABLE ON THIS PC
fois plus d'images affichées. La réactivité suit les vraies images : garde au moins 30 vraies images par seconde, sinon le mouvement se dégrade.	times more displayed frames. Responsiveness follows the real frames: keep at least 30 real frames per second, otherwise motion gets worse.
Pas de Frame Generation : chaque image affichée est une vraie image (latence la plus basse).	No Frame Generation: every displayed frame is a real frame (lowest latency).
DLSS 5 est activé avec la Frame Generation : sur RTX 20/30/40, Nebula Engine met DLSS 5 en pause au-dessus de 2× (sur RTX 40), car la carte peut planter. Mets 2× pour voir DLSS 5.	DLSS 5 is on with Frame Generation: on RTX 20/30/40, Nebula Engine pauses DLSS 5 above 2× (on RTX 40), because the card can crash. Set 2× to see DLSS 5.
Module tiers (dashdogy/MFG-Unlocker) livré avec Nebula Engine : DLSS Frame Generation 3× à 6× sur RTX 20/30/40. Non officiel NVIDIA : plus d'images affichées, parfois plus d'artefacts.	Third-party module (dashdogy/MFG-Unlocker) shipped with Nebula Engine: 3× to 6× DLSS Frame Generation on RTX 20/30/40. Not official NVIDIA: more displayed frames, sometimes more artifacts.
Activé en 2× pour le profil RTX 3070 si XeMFG est vérifié; les autres RTX 30 le gardent désactivé par défaut.	On at 2× for the RTX 3070 profile if XeMFG is verified; other RTX 30 cards keep it off by default.
Nebula Engine charge mfg\MFGUnlocker.dll avec Streamline. Nécessaire pour 3×/4× sur RTX 40 et pour toute DLSS Frame Generation sur RTX 20/30.	Nebula Engine loads mfg\MFGUnlocker.dll with Streamline. Needed for 3×/4× on RTX 40 and for any DLSS Frame Generation on RTX 20/30.
Nebula Engine s'arrête à 4×; MFG-Unlocker va jusqu'à 6× (5 images générées pour 1 vraie). Demande « DLSS » comme générateur et une Frame Generation de 2× à 4×. Choisis-le avant de lancer : MFG-Unlocker ne garde pas un changement fait en pleine partie.	Nebula Engine stops at 4×; MFG-Unlocker goes up to 6× (5 generated frames for 1 real one). Needs "DLSS" as the generator and a Frame Generation of 2× to 4×. Choose it before starting: MFG-Unlocker does not keep a change made during play.
Comme la Frame Generation	Same as Frame Generation
Fichier RTXMFG-Universal.json du moteur : absent (Nebula le crée avec le multiplicateur choisi quand tu appliques les réglages).	The engine's RTXMFG-Universal.json file: missing (Nebula creates it with the chosen multiplier when you apply the settings).
Fichier RTXMFG-Universal.json du moteur : mode	The engine's RTXMFG-Universal.json file: mode
×. « Appliquer » le synchronise avec le choix du panneau.	×. "Apply" syncs it with the choice in this panel.
Fichier RTXMFG-Universal.json du moteur illisible : vérifie-le avant de le modifier.	The engine's RTXMFG-Universal.json file cannot be read: check it before changing it.
DLSS 5 activé avec le modèle à	DLSS 5 on with the model at
moitié de la sortie	half of the output
au lieu de	instead of
à 25 %), soit 4 fois plus de pixels pour le réseau, et rendu DLSS 5 « Visible » (ton local à la valeur NVIDIA) : l'effet sur l'éclairage, les matières et la peau se voit davantage. Frame Generation et MFG-Unlocker coupés (avec eux, Nebula Engine met DLSS 5 en pause sur RTX 40). Le coût à 50 % n'est pas encore mesuré sur ton PC : le rapport de session le donnera. Rien n'est écrit avant « Appliquer ».	at 25%), so 4 times more pixels for the network, and DLSS 5 rendering on "Visible" (local tone at NVIDIA's value): the effect on lighting, materials and skin shows more. Frame Generation and MFG-Unlocker off (with them, Nebula Engine pauses DLSS 5 on RTX 40). The cost at 50% has not been measured on your PC yet: the session report will show it. Nothing is written before "Apply".
Mode RTX 4060 sélectionné : DLSS 5 à 50 % avec le rendu « Très visible », DLSS Performance,	RTX 4060 mode selected: DLSS 5 at 50% with "Very visible" rendering, DLSS Performance,
, MFG-Unlocker coupé (avec 3× à 6×, le moteur met DLSS 5 en pause), textures 1 niveau en moins pour la mémoire vidéo, flous coupés. Rien n'est écrit avant « Appliquer ».	, MFG-Unlocker off (with 3× to 6×, the engine pauses DLSS 5), textures 1 level lower for video memory, blurs off. Nothing is written before "Apply".
activé en même temps. Sur RTX 20/30/40, Nebula Engine met alors DLSS 5 en pause : l'effet ne se verra pas. Sur RTX 40, 2× marche avec DLSS 5.	turned on at the same time. On RTX 20/30/40, Nebula Engine then pauses DLSS 5: the effect will not show. On RTX 40, 2× works with DLSS 5.
Le réseau neuronal de NVIDIA retouche l'image finale (éclairage, matières, peau). Expérimental dans Nebula Engine. Plus le modèle est grand, plus l'effet se voit, et plus il coûte.	NVIDIA's neural network retouches the final picture (lighting, materials, skin). Experimental in Nebula Engine. The larger the model, the more the effect shows, and the more it costs.
PAS PRÊT	NOT READY
DERNIÈRE PARTIE AVEC DLSS 5 (JOURNAL Nebula Engine)	LAST SESSION WITH DLSS 5 (Nebula Engine LOG)
DERNIÈRE PARTIE AVEC DLSS 5	LAST SESSION WITH DLSS 5
AUCUNE DANS LES 8 DERNIERS JOURNAUX	NONE IN THE LAST 8 LOGS
le plus sûr	the safest
le plus lourd	the heaviest
déconseillé sur	not advised on
Sur ta	On your
Go) : 25 % est le réglage qui a tenu dans tes parties; 50 % rend l'effet nettement plus visible (4 fois plus de pixels pour le réseau) pour un coût GPU plus élevé, à vérifier dans le rapport de session. 100 % a donné 6 à 9 vraies images par seconde en 1440p sur une RTX 4060.	GB): 25% is the setting that held in your sessions; 50% makes the effect clearly more visible (4 times more pixels for the network) for a higher GPU cost, to be checked in the session report. 100% gave 6 to 9 real frames per second at 1440p on an RTX 4060.
Force du « ton local » du modèle DLSS 5 : c'est elle qui retouche la lumière et les contrastes par zone. Nebula Engine Beta utilise 1, la valeur par défaut du kit NVIDIA (l'ancien moteur mettait 0, effet discret). Plus haut = effet DLSS 5 plus visible, image plus éloignée de l'étalonnage d'origine du jeu.	Strength of the DLSS 5 model's "local tone": it retouches light and contrast by area. Nebula Engine Beta uses 1, the default of NVIDIA's kit (the old engine used 0, a subtle effect). Higher = more visible DLSS 5 effect, picture further from the game's original grading.
Le moteur utilisé ne lit pas encore ce réglage (il faut le moteur Nebula avec réglage DLSS 5) : il est enregistré mais sans effet pour l'instant.	The engine in use does not read this setting yet (the Nebula engine with the DLSS 5 setting is needed): it is saved but has no effect for now.
Équilibré (ton local 0,5)	Balanced (local tone 0.5)
Demande une NVIDIA RTX.	Needs an NVIDIA RTX.
Compatible. Coûte de la VRAM : déconseillé sur 8 Go.	Compatible. Costs VRAM: not advised on 8 GB.
Officiel NVIDIA sur ta carte.	Official NVIDIA on your card.
Via MFG-Unlocker (non officiel) sur RTX 20/30.	Through MFG-Unlocker (unofficial) on RTX 20/30.
Pas de DLSS Frame Generation ici (FSR / XeSS 2× possibles).	No DLSS Frame Generation here (FSR / XeSS 2× possible).
Natif sur RTX 50.	Native on RTX 50.
Indisponible sur ce PC.	Unavailable on this PC.
Via le chargeur openNR de Nebula Engine (expérimental). Pas avec la Frame Generation.	Through Nebula Engine's openNR loader (experimental). Not with Frame Generation.
Prêt (expérimental dans Nebula Engine).	Ready (experimental in Nebula Engine).
Disponible sur toute carte.	Available on any card.
Go de VRAM  •  pilote	GB of VRAM  •  driver
. Calculé d'après ta carte et les fichiers que Nebula Engine a vraiment.	. Worked out from your card and the files Nebula Engine really has.
Vert : officiel et prêt.  Orange : possible via un module tiers ou expérimental.  Rouge : pas sur ce PC.	Green: official and ready.  Orange: possible through a third-party module or experimental.  Red: not on this PC.
Chaque option ci-dessous est lue par le moteur	Each option below is read by the engine
. Rien n'est écrit avant « Appliquer », et une copie de sécurité est faite à chaque fois.	. Nothing is written before "Apply", and a safety copy is made every time.
Dans le fichier :	In the file:
Avant Nebula 1.3.8, le DLSS / FSR n'était donc pas actif. Maintenant Nebula lance le jeu avec l'équivalent valide, déjà sélectionné ci-dessous (	Before Nebula 1.3.8, DLSS / FSR was therefore not active. Now Nebula starts the game with the valid equivalent, already selected below (
) : « Appliquer » ou « Convertir » sur l'accueil l'écrit dans le fichier.	): "Apply", or "Convert" on the home page, writes it to the file.
Toutes les valeurs du fichier sont acceptées par	All the values in the file are accepted by
Fichier lu par le jeu quand Nebula le lance :	File read by the game when Nebula starts it:
Attention : le launcher Nebula Engine officiel utilise un autre dossier (	Warning: the official Nebula Engine launcher uses another folder (
). Voir Outils > Dossier de données.	). See Tools > Data folder.
Un clic règle les contrôles ci-dessous; rien n'est écrit avant « Appliquer ».	One click sets the controls below; nothing is written before "Apply".
Calculés pour	Worked out for
. Sortie à la taille de l'écran + DLSS : plus net qu'une sortie 1080p étirée. Tous coupent flou de mouvement, profondeur de champ et mirage.	. Output at the screen's size + DLSS: sharper than a stretched 1080p output. All of them turn off motion blur, depth of field and haze.
. Sortie à la taille de l'écran + FSR : plus net qu'une sortie 1080p étirée. Tous coupent flou de mouvement, profondeur de champ et mirage.	. Output at the screen's size + FSR: sharper than a stretched 1080p output. All of them turn off motion blur, depth of field and haze.
. Sortie à la taille de l'écran + XeSS : plus net qu'une sortie 1080p étirée. Tous coupent flou de mouvement, profondeur de champ et mirage.	. Output at the screen's size + XeSS: sharper than a stretched 1080p output. All of them turn off motion blur, depth of field and haze.
Le plus de FPS : upscaler plus agressif, textures et reflets baissés, distance de dessin 80 %, foule et trafic 65 %.	Most FPS: more aggressive upscaler, lower textures and reflections, draw distance 80%, crowds and traffic 65%.
Textures un niveau plus bas pour	Textures one level lower for
RECOMMANDÉ POUR TA CARTE	RECOMMENDED FOR YOUR CARD
Ray Reconstruction sur RTX.	Ray Reconstruction on RTX.
Le plus beau que ta carte tient	The best look your card can hold
: DLSS Qualité, Ray Reconstruction sur RTX.	: DLSS Quality, Ray Reconstruction on RTX.
: FSR Qualité, reflets hauts.	: FSR Quality, high reflections.
: XeSS Qualité, reflets hauts.	: XeSS Quality, high reflections.
: rendu en pleine résolution, reflets ultra.	: full resolution rendering, ultra reflections.
: rendu natif (DLAA), reflets ultra, Ray Reconstruction sur RTX.	: native rendering (DLAA), ultra reflections, Ray Reconstruction on RTX.
DLSS Qualité, netteté RCAS, Reflex activé, réserve VRAM de 1 Go, Frame Generation limitée à 2×, sans DLSS 5 ni Ray Reconstruction.	DLSS Quality, RCAS sharpness, Reflex on, 1 GB VRAM reserve, Frame Generation limited to 2×, without DLSS 5 or Ray Reconstruction.
DLSS 5 bien visible à 50 %, DLSS Performance et Frame Generation NVIDIA 2× ensemble, réglés pour 8 Go.	Clearly visible DLSS 5 at 50%, DLSS Performance and NVIDIA 2× Frame Generation together, tuned for 8 GB.
Le vrai DLSS 5 de Nebula Engine avec un modèle de 4 fois plus de pixels que l'essai à 25 %. Frame Generation et MFG-Unlocker coupés.	Nebula Engine's real DLSS 5 with a model of 4 times more pixels than the 25% trial. Frame Generation and MFG-Unlocker off.
DLSS 5 avec le plus petit modèle : effet léger, le réglage qui a tenu sur 8 Go.	DLSS 5 with the smallest model: light effect, the setting that held on 8 GB.
Un clic : installe DLSS 5 s'il manque puis règle tout. Sous 16 Go, Nebula te propose une image nette sans DLSS 5.	One click: installs DLSS 5 if it is missing, then sets everything. Under 16 GB, Nebula offers you a sharp picture without DLSS 5.
Remet les réglages copiés avant DLSS 5.	Restores the settings copied before DLSS 5.
Coupe flou de mouvement, profondeur de champ, mirage de chaleur et vignettes; netteté RCAS et textures nettes sous DLSS.	Turns off motion blur, depth of field, heat haze and vignettes; RCAS sharpness and sharp textures under DLSS.
Textures un niveau plus bas, sortie limitée à ton écran, sans Ray Reconstruction ni DLSS 5, réserve VRAM de 1 Go.	Textures one level lower, output limited to your screen, without Ray Reconstruction or DLSS 5, 1 GB VRAM reserve.
Les profils changent seulement les contrôles ci-dessous. « Appliquer » écrit les fichiers après une copie de sécurité.	Profiles only change the controls below. "Apply" writes the files after a safety copy.
Estimation du launcher	Launcher estimate
: chaque réglage lourd coûte un nombre fixe de Go (base console, taille de sortie, Ray Reconstruction, DLSS 5, Frame Generation, Frame Warp, mode DLSS), comparé à 88 % de la mémoire de la carte. Le détail par facteur suit.	: each heavy setting costs a fixed number of GB (console base, output size, Ray Reconstruction, DLSS 5, Frame Generation, Frame Warp, DLSS mode), compared with 88% of the card's memory. The detail by factor follows.
Comment c'est calculé : Nebula additionne les facteurs lourds choisis (taille de sortie, DLAA, ray tracing matériel, textures complètes, Frame Generation, Ray Reconstruction, reflets ultra) et les compare à la VRAM détectée. C'est une estimation, pas une mesure : Nebula Engine n'a pas de plafond VRAM et Nebula ne promet aucune économie chiffrée. La mesure réelle est dans le panneau F9 en jeu (et le panneau Zenix sur Insert).	How it is worked out: Nebula adds up the heavy factors chosen (output size, DLAA, hardware ray tracing, full textures, Frame Generation, Ray Reconstruction, ultra reflections) and compares them with the detected VRAM. It is an estimate, not a measurement: Nebula Engine has no VRAM cap and Nebula promises no savings in figures. The real measurement is in the F9 panel in game (and the Zenix panel on Insert).
Fenêtre, luminosité HDR et champ de vision.	Window, HDR brightness and field of view.
Taille de sortie, upscaler et modèle DLSS.	Output size, upscaler and DLSS model.
. Series S est la référence testée par Nebula Engine.	. Series S is the reference tested by Nebula Engine.
Upscaler du jeu (TAAU)	The game's upscaler (TAAU)
Défaut du fichier	File default
. Le DLSS donne une image plus stable et plus nette que l'upscaler du jeu à coût égal.	. DLSS gives a steadier and sharper picture than the game's upscaler at equal cost.
Facteur de rendu interne par côté (valeurs du moteur Nebula Engine). Quality = le meilleur compromis netteté / FPS sur 8 Go en 1440p. À choisir ici, avant de jouer : changé en pleine partie avec F10, il garde environ 700 Mo de mémoire vidéo occupés jusqu'au redémarrage du jeu (mesuré sur RTX 4060).	Internal rendering factor per side (Nebula Engine's values). Quality = the best sharpness / FPS balance on 8 GB at 1440p. Choose it here, before playing: changed during play with F10, it keeps about 700 MB of video memory in use until the game restarts (measured on an RTX 4060).
LARP_MIP_BIAS de Nebula Engine. Auto applique la formule NVIDIA log2(rendu/sortie) − 1 : les textures restent aussi fines qu'en natif malgré le rendu interne réduit. Auto doux : log2(rendu/sortie). Sans upscaler, aucun effet. Peut ajouter un léger scintillement sur les grilles fines.	Nebula Engine's LARP_MIP_BIAS. Auto applies NVIDIA's formula log2(render/output) − 1: textures stay as fine as in native despite the reduced internal rendering. Soft auto: log2(render/output). Without an upscaler, no effect. Can add slight shimmer on fine grids.
Rend nets les sols, routes et murs vus de biais (au loin) : le moteur passe à 16× les filtres de textures répétées du jeu. Les ombres, filtres « pixel » et shaders de remplacement gardent les leurs. Coût en FPS très faible sur les cartes récentes. À la première partie en 16×, les pipelines concernés sont recompilés une fois (quelques saccades), puis gardés en cache. Repris d'une proposition open source (#4136) non encore intégrée au moteur d'origine.	Makes floors, roads and walls seen at an angle (in the distance) sharp: the engine raises the game's repeated-texture filters to 16×. Shadows, "pixel" filters and replacement shaders keep theirs. Very low FPS cost on recent cards. In the first session at 16×, the pipelines concerned are compiled again once (a few stutters), then kept in the cache. Taken from an open source proposal (#4136) not yet merged in the original engine.
Le moteur utilisé ne lit pas encore ce réglage (il faut le moteur Nebula avec filtrage 16×) : enregistré mais sans effet pour l'instant.	The engine in use does not read this setting yet (the Nebula engine with 16× filtering is needed): saved but without effect for now.
Filtres d'origine du jeu	The game's original filters
DLSS Ray Reconstruction remplace les débruiteurs du jeu pour les reflets et ombres RT : plus de détails, coût GPU en plus. Utile seulement avec le ray tracing matériel.	DLSS Ray Reconstruction replaces the game's denoisers for RT reflections and shadows: more detail, extra GPU cost. Only useful with hardware ray tracing.
nvngx_dlssd.dll absent du dossier dlss : Ray Reconstruction indisponible.	nvngx_dlssd.dll missing from the dlss folder: Ray Reconstruction unavailable.
Mets la luminosité maximale de ton écran (fiche technique, souvent 400 à 1000 nits). Seulement avec HDR10 activé; réglable aussi en direct dans F10 > HDR & FX.	Set your screen's maximum brightness (data sheet, often 400 to 1000 nits). Only with HDR10 on; can also be set live in F10 > HDR & FX.
Défaut du jeu	Game default
Option de Nebula Engine Beta (build 1.0.2.1). Degrés horizontaux en 16:9; le zoom reste actif. Réglable aussi en jeu avec F10; F7 bascule la vue 1re personne.	Option of Nebula Engine Beta (build 1.0.2.1). Horizontal degrees in 16:9; zoom stays active. Can also be set in game with F10; F7 switches to first person.
DLSS (Streamline) sur RTX 40/50, ou RTX 20/30 via MFG-Unlocker; FSR et XeSS 2× sur toute carte compatible.	DLSS (Streamline) on RTX 40/50, or RTX 20/30 through MFG-Unlocker; FSR and XeSS 2× on any compatible card.
Nebula Engine accepte 2× à 4×. Les images générées doublent ou triplent le compteur, pas la réactivité : vise au moins 50-60 FPS natifs avant de l'activer.	Nebula Engine accepts 2× to 4×. Generated frames double or triple the counter, not the responsiveness: aim at 50-60 native FPS at least before turning it on.
RTX 40 : 2× est le mode officiel NVIDIA. 3×/4× passent par MFG-Unlocker (tiers, non officiel) : plus d'artefacts possibles.	RTX 40: 2× is NVIDIA's official mode. 3×/4× go through MFG-Unlocker (third party, unofficial): more artifacts possible.
Au-dessus de 60, la limite ne sert que si ta carte dépasse vraiment 60. 80, 100, 144 et 240 demandent Nebula Engine Beta 1.7. « Défaut » plafonne à 30 images calculées. Avec Frame Generation 2×, 60 natifs donnent jusqu'à 120 images affichées sur ton écran 144 Hz.	Above 60, the limit only helps if your card really goes beyond 60. 80, 100, 144 and 240 need Nebula Engine Beta 1.7. "Default" caps at 30 rendered frames. With 2× Frame Generation, 60 native gives up to 120 displayed frames on your 144 Hz screen.
Nebula Engine va de 20 % à 150 %. Au-dessus de 100 % : plus de détails au loin, plus de charge CPU/GPU. En dessous : moins d'appels de rendu (réglable aussi avec F10).	Nebula Engine goes from 20% to 150%. Above 100%: more detail in the distance, more CPU/GPU load. Below: fewer draw calls (can also be set with F10).
Nebula Engine --card-budget : le moteur se règle sur un budget VRAM plus bas pour laisser de la place au navigateur, à Discord ou à OBS. N'agit que si la valeur est inférieure au budget que Windows donne déjà au jeu. Textures un peu plus basses possibles, moins de risque de saccades quand la carte est pleine.	Nebula Engine --card-budget: the engine works to a lower VRAM budget to leave room for the browser, Discord or OBS. Only acts if the value is below the budget Windows already gives the game. Textures may be a little lower, less risk of stutter when the card is full.
Carte de	Card of
Option propre à Nebula : règle la priorité Windows du processus Nebula Engine juste après le lancement. N'affecte que cette session de jeu; aucun réglage système n'est modifié.	Nebula's own option: sets the Windows priority of the Nebula Engine process right after start. Only affects this game session; no system setting is changed.
Supérieure à la normale	Above normal
Réglages du moteur, aussi dans F10. « En direct » : change pendant la partie. « Au lancement » : pris en compte au prochain démarrage du jeu.	Engine settings, also in F10. "Live": changes during play. "At start": taken into account the next time the game starts.
Netteté des textures	Texture sharpness
Au lancement. Nette : toute la finesse voulue par le jeu avec DLSS. Douce : si des grilles ou tissus scintillent.	At start. Sharp: all the detail the game wants with DLSS. Soft: if grids or fabrics shimmer.
Filtrage 16x des sols	16x filtering of floors
Au lancement. Routes, sols et murs nets vus de biais.	At start. Roads, floors and walls sharp at an angle.
Au lancement. Reflets plus nets dans l'eau et le verre, coûte quelques FPS.	At start. Sharper reflections in water and glass, costs a few FPS.
Au lancement, avec Ray Reconstruction. Reflets plus riches, surtout sur l'eau la nuit; environ 200 Mo de mémoire vidéo en plus.	At start, with Ray Reconstruction. Richer reflections, mostly on water at night; about 200 MB more video memory.
Filtre du voile jaune	Yellow haze filter
En direct. Réduit la teinte jaune de l'image : 0 % n'y touche pas, 100 % corrige le plus.	Live. Reduces the yellow tint of the picture: 0% leaves it alone, 100% corrects the most.
100 % — comme le jeu	100% — like the game
A : le principal. B : plus léger et plus rapide, choisi par Nebula sur 8 Go.	A: the main one. B: lighter and faster, chosen by Nebula on 8 GB.
Une carte de 8 Go reste à 1 passe, même si tu en choisis plus.	An 8 GB card stays at 1 pass, even if you choose more.
Naturel garde les couleurs du jeu. Standard et Cinéma ajoutent du contraste.	Natural keeps the game's colors. Standard and Cinematic add contrast.
En direct. Mélange avec l'image du jeu : plus haut = effet plus visible.	Live. Blend with the game's picture: higher = more visible effect.
En direct. Force du nouvel éclairage : c'est ce qui se voit le plus.	Live. Strength of the new lighting: this is what shows the most.
En direct. Détail de la peau des personnages.	Live. Skin detail of characters.
En direct. Traite à part les personnages et le premier plan.	Live. Treats characters and the foreground separately.
Moteur 0.9.2 : gâchettes, vibrations, haut-parleur et barre lumineuse, en USB comme en Bluetooth. Aussi dans F10, page Controller, avec le changement des boutons.	Engine 0.9.2: triggers, vibration, speaker and light bar, over USB and Bluetooth. Also in F10, Controller page, with button remapping.
10 — comme sur PS5	10 — as on PS5
Auto : le câble s'il est branché, sinon Bluetooth.	Auto: the cable if plugged in, otherwise Bluetooth.
Force des vibrations	Vibration strength
S'ajoute au réglage du jeu : coupé dans le jeu, c'est coupé ici.	Adds to the game's setting: off in the game means off here.
Plus fortes que sur PS5; au maximum, proche d'une manette Xbox.	Stronger than on PS5; at maximum, close to an Xbox controller.
Force des gâchettes	Trigger strength
10 = comme sur PS5. Au-dessus : plus dur, et la batterie part plus vite.	10 = as on PS5. Above: stiffer, and the battery drains faster.
Gâchette de visée (L2)	Aim trigger (L2)
À pied. Défaut : suit la force des gâchettes.	On foot. Default: follows the trigger strength.
Gâchette de tir (R2)	Fire trigger (R2)
Au volant. Défaut : suit la force des gâchettes.	Driving. Default: follows the trigger strength.
Haut-parleur de la manette	Controller speaker
Téléphone, GPS et radio de la police. Coupé si un casque est branché sur la manette.	Phone, GPS and police radio. Off if a headset is plugged into the controller.
Volume du haut-parleur	Speaker volume
De 1 à 10.	From 1 to 10.
Téléphone et GPS dans la manette	Phone and GPS in the controller
Il faut le haut-parleur activé.	The speaker must be on.
Radio de la police dans la manette	Police radio in the controller
Gyrophares sur la barre lumineuse	Police lights on the light bar
Rouge et bleu quand la police te poursuit.	Red and blue when the police chase you.
Couleur de la barre	Bar color
Couleur avec Jason	Color with Jason
Remplace la couleur de la barre avec Jason.	Replaces the bar color with Jason.
Couleur avec Lucia	Color with Lucia
Remplace la couleur de la barre avec Lucia.	Replaces the bar color with Lucia.
Étoiles sur les voyants	Stars on the player lights
Les petits voyants montrent ton niveau de recherche.	The small lights show your wanted level.
Un doigt déplace la carte, deux doigts zooment. Hors carte, glisser = flèches.	One finger moves the map, two fingers zoom. Off the map, swipe = arrows.
Sensibilité du pavé	Touchpad sensitivity
Inverser le pavé sur la carte	Invert the touchpad on the map
Activé : ton doigt tire la carte.	On: your finger pulls the map.
Tous désactivables. « Image nette » les coupe d'un coup.	All can be turned off. "Sharp picture" turns them off at once.
Flou de mouvement	Motion blur
Flou du jeu lors des mouvements rapides.	The game's blur during fast motion.
Profondeur de champ	Depth of field
Flou d'arrière-plan (expérimental dans Nebula Engine, au prochain lancement).	Background blur (experimental in Nebula Engine, at next start).
Mirage de chaleur	Heat haze
Ondulation de chaleur; le ciel reste intact.	Heat shimmer; the sky stays intact.
Option partielle : si des blocs carrés apparaissent, réactive-la.	Partial option: if square blocks appear, turn it back on.
Champs graphiques du jeu que Nebula Engine écrit mais classe « non testés » : leur effet exact sur PC n'est pas vérifié. Défaut = valeur du jeu. Le launcher officiel ne les montre pas.	The game's graphics fields that Nebula Engine writes but lists as "untested": their exact effect on PC is not verified. Default = the game's value. The official launcher does not show them.
Qualité des reflets (appliquée au démarrage : un crash a été signalé en la changeant en jeu).	Reflection quality (applied at start: a crash was reported when changing it in game).
Ombres du soleil	Sun shadows
Qualité des ombres directionnelles.	Quality of directional shadows.
Ombres des lumières	Light shadows
Ombres des lampes et phares.	Shadows of lamps and headlights.
Brouillard et rayons de lumière.	Fog and light shafts.
Qualité de l'eau.	Water quality.
Lumière indirecte. Nebula Engine Beta/0.7.1 a corrigé les reflets rayés et l'eau en Ultra.	Indirect light. Nebula Engine Beta/0.7.1 fixed striped reflections and water on Ultra.
Qualité de l'éclairage du jeu.	Quality of the game's lighting.
Plus haut = moins de changements de détail visibles au loin, plus de charge CPU/GPU.	Higher = fewer visible detail changes in the distance, more CPU/GPU load.
TOUS LES CHAMPS DU JEU EXPOSÉS PAR	ALL THE GAME FIELDS EXPOSED BY
) — distances de textures, eau, ombres RT, arbres, cheveux, biais de texture…	) — texture distances, water, RT shadows, trees, hair, texture bias…
(le moteur reconstruit ses ressources)	(the engine rebuilds its resources)
Options de lancement passées au moteur.	Start options passed to the engine.
workers pour	workers for
Auto (Nebula Engine selon le processeur)	Auto (Nebula Engine, by processor)
Équilibré prépare les pipelines déjà utilisés; Complet en prépare davantage avant de jouer (moins de saccades de première visite); Rapide compile en jeu. Le cache n'est jamais vidé.	Balanced prepares the pipelines already used; Full prepares more of them before playing (less first-visit stutter); Fast compiles in game. The cache is never emptied.
Activé en MFG 2× pour le profil RTX 3070 si XeMFG est vérifié; les autres RTX 30 le gardent désactivé par défaut.	On at MFG 2× for the RTX 3070 profile if XeMFG is verified; other RTX 30 cards keep it off by default.
Option tierce (dashdogy/MFG-Unlocker) intégrée par Nebula Engine; nécessaire pour 3×/4× sur RTX 40.	Third-party option (dashdogy/MFG-Unlocker) built in by Nebula Engine; needed for 3×/4× on RTX 40.
Quand ta carte graphique est à fond, espace les images de façon plus régulière. Peut baisser un peu les FPS, donc coupé par défaut. Sans effet avec la Frame Generation. Pas encore mesuré en jeu : essaie avec et sans.	When your graphics card is at full load, spaces frames more evenly. Can lower FPS a little, so off by default. No effect with Frame Generation. Not measured in game yet: try with and without.
Les passants, les voitures et les sons loin ou hors de l'image sont calculés moins souvent, pour soulager le processeur. Il faut Nebula Engine Beta 1.10. Expérimental, donc coupé par défaut. Gain pas encore mesuré.	Pedestrians, cars and sounds that are far away or off screen are computed less often, to relieve the processor. Needs Nebula Engine Beta 1.10. Experimental, so off by default. Gain not measured yet.
Utiliser les files de calcul GPU en parallèle.	Use the GPU's compute queues in parallel.
Accélère la préparation mais crée des saccades quand un nouveau pipeline arrive; désactivé conseillé.	Speeds up preparation but creates stutter when a new pipeline arrives; off is advised.
Synchroniser la présentation à l'écran.	Sync presentation with the screen.
Autoriser le tearing	Allow tearing
Un seul chiffre en haut à droite de l'écran : les images que tu vois, Frame Generation comprise (sans Frame Generation : les vraies). Calculé depuis le journal Nebula Engine (vraies images × images affichées par vraie image), mis à jour toutes les 5 secondes. Les clics passent au travers.	A single number at the top right of the screen: the frames you see, Frame Generation included (without Frame Generation: the real ones). Worked out from the Nebula Engine log (real frames × displayed frames per real frame), updated every 5 seconds. Clicks pass through it.
Nebula ne dessine plus rien pendant le jeu.	Nebula draws nothing during the game.
VI-Ultrawide intégré à Nebula Engine : sortie à la taille réelle de l'écran.	VI-Ultrawide built into Nebula Engine: output at the screen's real size.
Option de compatibilité Nebula Engine.	Nebula Engine compatibility option.
Passer la séquence de démarrage.	Skip the startup sequence.
LARP_PARACHUTE_GUARD (Nebula Engine Beta) : protection facultative contre un crash connu de la mission en parachute, build Series X 1.0.2.1.	LARP_PARACHUTE_GUARD (Nebula Engine Beta): optional protection against a known crash of the parachute mission, Series X build 1.0.2.1.
Priorité des threads de rendu (test)	Render thread priority (test)
LARP_RECORD_PRIORITY (Nebula Engine Beta, expérimental) : priorité plus haute pendant l'enregistrement du rendu, dans la limite du jeu. À mesurer avec F9.	LARP_RECORD_PRIORITY (Nebula Engine Beta, experimental): higher priority while recording rendering, within the game's limit. Measure it with F9.
LARP_INSTANCE_LIST_GUARD=1 (coupé par défaut) : le jeu 1.0.2.1 remplit une liste de taille fixe sans vérifier sa capacité; au-delà de 47 500 entrées il écrase sa propre mémoire et plante (crash reproductible à la fin du chapitre 1, hôpital). Ce garde l'empêche. Rien n'est accroché sans cette case.	LARP_INSTANCE_LIST_GUARD=1 (off by default): game 1.0.2.1 fills a fixed-size list without checking its capacity; beyond 47,500 entries it overwrites its own memory and crashes (crash reproducible at the end of chapter 1, hospital). This guard prevents it. Nothing is hooked without this box.
Mesurer ce qui coûte des FPS (diagnostic)	Measure what costs FPS (diagnostic)
LARP_CARD_TIMES=1 (coupé par défaut) : le moteur note dans son journal le temps de carte graphique pris par chaque effet. Active-le pour une partie de 5 minutes, puis coupe-le : la mesure elle-même coûte un peu.	LARP_CARD_TIMES=1 (off by default): the engine writes in its log the graphics card time taken by each effect. Turn it on for a 5-minute session, then off: the measurement itself costs a little.
LARP_P11_SPLIT=0 (coupé par défaut) : la découpe « phase 11 » de Nebula Engine peut laisser des rayures dans les reflets sur certaines cartes NVIDIA; la couper les enlève, pour un léger coût CPU. La découpe de l'éclairage (LARP_LIGHTING_SPLIT) est déjà coupée par défaut depuis 0.7.7.	LARP_P11_SPLIT=0 (off by default): Nebula Engine's "phase 11" split can leave stripes in reflections on some NVIDIA cards; turning it off removes them, for a small CPU cost. The lighting split (LARP_LIGHTING_SPLIT) has already been off by default since 0.7.7.
LARP_ADAPTIVE_MIP_LIMITS (Nebula Engine, expérimental, coupé par défaut) : après deux images lentes, jusqu'à 4× plus de demandes de textures par image pour rattraper le flou; garde le budget de pages du jeu et revient à la normale sous pression RAM ou VRAM.	LARP_ADAPTIVE_MIP_LIMITS (Nebula Engine, experimental, off by default): after two slow frames, up to 4× more texture requests per frame to catch up with blur; keeps the game's page budget and goes back to normal under RAM or VRAM pressure.
Priorité du chargement disque (test)	Disk loading priority (test)
LARP_DSTORAGE_PRIORITY=match (Nebula Engine, coupé par défaut) : les workers de stockage prennent la priorité des traducteurs de commandes, pour que la ville charge plus tôt quand ça saccade en « Chargement du monde ».	LARP_DSTORAGE_PRIORITY=match (Nebula Engine, off by default): storage workers take the priority of the command translators, so that the city loads sooner when it stutters on "Loading the world".
Cache de textures par worker (test)	Per-worker texture cache (test)
LARP_TEXTURE_AT_CACHE (Nebula Engine Beta, expérimental) : chaque worker réutilise ses recherches de textures récentes. À mesurer avec F9.	LARP_TEXTURE_AT_CACHE (Nebula Engine Beta, experimental): each worker reuses its recent texture look-ups. Measure it with F9.
Diagnostic de crash GPU	GPU crash diagnostic
LARP_D3D12_DRED : détails supplémentaires dans les journaux si la carte plante. Un peu de coût CPU; à activer pour enquêter sur un crash.	LARP_D3D12_DRED: extra detail in the logs if the card crashes. A little CPU cost; turn it on to investigate a crash.
Décompression des textures par vagues (test)	Texture decompression in waves (test)
décompression groupée (Nebula Engine Beta, optionnel) : regroupe le détuilage GPU des textures en streaming. À comparer avec F9 en roulant vite.	batched decompression (Nebula Engine Beta, optional): groups the GPU detiling of streamed textures. Compare with F9 while driving fast.
LARP_RAIN_FIX : rend la pluie qui manquait en balade libre (préréglages météo humides remplacés par des pluvieux). Missions et cinématiques gardent leur météo. F10 peut le changer en direct.	LARP_RAIN_FIX: brings back the rain missing in free roam (wet weather presets replaced by rainy ones). Missions and cutscenes keep their weather. F10 can change it live.
LARP_HEAP_DIRECT (Nebula Engine Beta, optionnel) : chemin d'envoi direct vers la carte. À comparer avec F9; à couper en cas de souci.	LARP_HEAP_DIRECT (Nebula Engine Beta, optional): direct path to the card. Compare with F9; turn it off in case of trouble.
barrières GPU ciblées (Nebula Engine Beta, optionnel) : attentes GPU limitées aux ressources concernées. À comparer avec F9; à couper en cas de souci.	targeted GPU barriers (Nebula Engine Beta, optional): GPU waits limited to the resources concerned. Compare with F9; turn it off in case of trouble.
Variée (Nebula Engine Beta) : plus de pluie, de brouillard, de nuages et d'orages en balade, par épisodes de 4 à 48 heures de jeu; 40 % du temps, le jeu garde sa propre météo. Les missions gardent la leur. Rien ne coûte en FPS. Remplace la météo corrigée pendant la partie.	Varied (Nebula Engine Beta): more rain, fog, clouds and storms in free roam, in spells of 4 to 48 game hours; 40% of the time the game keeps its own weather. Missions keep theirs. Costs no FPS. Replaces the fixed weather during the session.
Le moteur utilisé n'a pas encore la météo variée (il faut Nebula Engine Beta) : le choix est enregistré mais sans effet.	The engine in use does not have varied weather yet (Nebula Engine Beta is needed): the choice is saved but has no effect.
Corrigée (selon la case Correction météo, par défaut)	Fixed (follows the Weather fix box, default)
Variée (plus de pluie et d'orages)	Varied (more rain and storms)
Simple : FPS, images générées, temps par image, 1 % bas. Complet : graphe, GPU, CPU, RAM, détail VRAM, pipelines. F9 passe de l'un à l'autre en jeu.	Simple: FPS, generated frames, time per frame, 1% low. Full: graph, GPU, CPU, RAM, VRAM detail, pipelines. F9 switches between them in game.
Auto (défaut Nebula Engine) : HID natif, SDL en secours. Natif : lecture HID directe. SDL : si la manette ne répond plus en Auto (SDL3 à installer dans les runtimes Nebula Engine). Sans effet sur une manette Xbox.	Auto (Nebula Engine default): native HID, SDL as a fallback. Native: direct HID reading. SDL: if the controller stops responding in Auto (SDL3 to install in the Nebula Engine runtimes). No effect on an Xbox controller.
Auto : un bandeau seulement quand la mémoire vidéo, la mémoire du PC ou la compilation des shaders font vraiment baisser les FPS (F11 le cache). Toujours : montre en haut ce qui limite les FPS. Désactivé : rien. F9/F10 affichent aussi une ligne « Limiter: ».	Auto: a banner only when video memory, PC memory or shader compilation really lower the FPS (F11 hides it). Always: shows at the top what limits the FPS. Off: nothing. F9/F10 also show a "Limiter:" line.
•  Insert panneau de performances Zenix  •  R1 + flèche gauche menu Zenix (manette)  •  Alt+Entrée fenêtre	•  Insert Zenix performance panel  •  R1 + left arrow Zenix menu (controller)  •  Alt+Enter windowed
Réglages enregistrés. La configuration précédente a été copiée dans config-backups.	Settings saved. The previous configuration was copied to config-backups.
Nom du profil graphique :	Name of the graphics profile:
Profil «	Profile "
» enregistré dans Nebula.	" saved in Nebula.
Le jeu tourne encore. Termine ta session avant d'appliquer des paramètres.	The game is still running. End your session before applying settings.
Estimation Nebula (pas une mesure) : en ville, cette combinaison peut provoquer des saccades, des textures tardives ou une chute de FPS. Continuer quand même ?	Nebula estimate (not a measurement): in the city, this combination can cause stutter, late textures or an FPS drop. Continue anyway?
Ray tracing « Désactivé » : Nebula Engine prévient que le jeu compte sur son ray tracing matériel pour l'éclairage et les reflets. Coupé, l'éclairage des intérieurs se casse (zones noires avec des points blancs, portes et meubles qui brillent) et le bloom brûle l'image (CHANGELOG de Nebula Engine, 0.4.5).	Ray tracing "Off": Nebula Engine warns that the game relies on its hardware ray tracing for lighting and reflections. Without it, indoor lighting breaks (black areas with white dots, glowing doors and furniture) and bloom burns the picture (Nebula Engine CHANGELOG, 0.4.5).
Oui : le couper quand même.	Yes: turn it off anyway.
Non : garder le ray tracing matériel.	No: keep hardware ray tracing.
Échec de l'application :	Applying failed:
Erreur de configuration	Configuration error
À fermer toi-même après avoir enregistré ton travail :	Close these yourself after saving your work:
. Ouvert pendant le jeu, il prend la mémoire des textures : flou et saccades.	. Open during the game, it takes the textures' memory: blur and stutter.
Annuler : revenir pour fermer un programme.	Cancel: go back to close a program.
Mémoire de Windows	Windows memory
Annuler : revenir pour le fermer.	Cancel: go back to close it.
Libérer la mémoire vidéo	Free video memory
Ces programmes gardent de la mémoire de ta carte graphique (	These programs hold memory of your graphics card (
Ferme ton navigateur avant de jouer : le jeu aura plus de mémoire vidéo, moins de saccades.	Close your browser before playing: the game gets more video memory, less stutter.
Go occupés avant le jeu. Programmes ouverts qui en utilisent :	GB in use before the game. Open programs using it:
Annuler : ne pas lancer.	Cancel: do not start.
Ton navigateur n'est pas fermé (tu perdrais tes onglets) : ferme-le toi-même pour encore plus de mémoire.	Your browser is not closed for you (you would lose your tabs): close it yourself for even more memory.
Préparation Nebula Engine des pipelines prête.	Nebula Engine pipeline preparation ready.
Cache Nebula Engine introuvable; compilation à la demande.	Nebula Engine cache not found; compiling on demand.
Cache Nebula Engine inaccessible; compilation à la demande.	Nebula Engine cache not accessible; compiling on demand.
Pipelines déjà préparés pour ce GPU, ce pilote et cette version du jeu.	Pipelines already prepared for this GPU, this driver and this version of the game.
Cache Nebula Engine existant détecté le	Existing Nebula Engine cache found on
Cache Nebula Engine existant réutilisé; seuls les éléments manquants seront compilés.	Existing Nebula Engine cache reused; only what is missing will be compiled.
Préparation ignorée car le jeu tourne déjà; compilation à la demande.	Preparation skipped because the game is already running; compiling on demand.
Nebula - Préparation des pipelines	Nebula - Preparing pipelines
du cache shaders/pipelines. Le premier passage peut être long; le cache sera réutilisé ensuite.	of the shader/pipeline cache. The first pass can be long; the cache is reused afterwards.
Shaders traduits; les pipelines non préparés seront compilés à la demande.	Shaders translated; pipelines not prepared will be compiled on demand.
Précompilation indisponible; Nebula Engine compilera les pipelines à la demande.	Precompilation unavailable; Nebula Engine will compile pipelines on demand.
Le jeu tourne déjà. Ferme la session avant d'en démarrer une autre.	The game is already running. Close the session before starting another.
L'ancien launcher Vodka est ouvert. Son site est abandonné et pourrait être repris par quelqu'un d'autre : ferme-le et supprime-le. Nebula n'en a pas besoin.	The old Vodka launcher is open. Its site is abandoned and could be taken over by someone else: close it and delete it. Nebula does not need it.
Le jeu a besoin d'un moteur pour démarrer.	The game needs an engine to start.
Le moteur est en cours de mise à jour. Attends la fin, puis réessaie.	The engine is being updated. Wait until it is done, then try again.
Exécutable du jeu introuvable :	Game executable not found:
Runtime Direct3D 12 Nebula Engine manquant. Le lancement est arrêté pour éviter un échec immédiat.	Nebula Engine's Direct3D 12 runtime is missing. Start stopped to avoid an immediate failure.
Le dossier shader-replace Nebula Engine manque. Réinstalle les fichiers du runtime avant de lancer.	Nebula Engine's shader-replace folder is missing. Reinstall the runtime files before starting.
Le dossier de mods externe n'existe plus. Corrige-le dans la page Mods.	The external mods folder no longer exists. Fix it on the Mods page.
Runtime DLSS absent du dossier Nebula Engine. Vérifie les runtimes avant de lancer.	DLSS runtime missing from the Nebula Engine folder. Check the runtimes before starting.
Streamline est absent. Installe ce runtime ou désactive Frame Generation avant de lancer.	Streamline is missing. Install this runtime or turn Frame Generation off before starting.
Ce générateur ou ses runtimes ne sont pas confirmés pour cette carte et cette version de Nebula Engine. Nebula le désactive pour éviter un échec au démarrage.	This generator or its runtimes are not confirmed for this card and this version of Nebula Engine. Nebula turns it off to avoid a failure at start.
Le mode multi-images choisi nécessite le MFG-Unlocker compatible ou une RTX 50 native. Nebula limite ce PC à 2×.	The multi-frame mode chosen needs a compatible MFG-Unlocker or a native RTX 50. Nebula limits this PC to 2×.
DLSS 5 est activé, mais la Frame Generation (	DLSS 5 is on, but Frame Generation (
et le MFG-Unlocker sont	and MFG-Unlocker are
aussi activés. Sur ta carte, Nebula Engine Beta met alors DLSS 5 en pause pour toute la partie (« paused for openNR with DLSS FG and MFG Unlocker ») : tu n'aurais pas DLSS 5.	also on. On your card, Nebula Engine Beta then pauses DLSS 5 for the whole session ("paused for openNR with DLSS FG and MFG Unlocker"): you would not get DLSS 5.
Oui : couper Frame Generation et MFG-Unlocker pour avoir DLSS 5.	Yes: turn off Frame Generation and MFG-Unlocker to get DLSS 5.
au-dessus de la normale	above normal
Nebula a démarré le jeu directement avec le cœur Nebula Engine. PID	Nebula started the game directly with the Nebula Engine core. PID
Échec du lancement direct :	Direct start failed:
Ferme le jeu avant de créer une archive pour garantir un point de sauvegarde cohérent.	Close the game before creating an archive, so that the backup is consistent.
Aucune sauvegarde trouvée dans le dossier Nebula Engine.	No save found in the Nebula Engine folder.
Point de sauvegarde créé :	Backup created:
Échec de la sauvegarde :	Backup failed:
Choisis une archive à restaurer.	Choose an archive to restore.
Ferme le jeu avant de restaurer une sauvegarde.	Close the game before restoring a save.
La progression actuelle sera remplacée. Nebula va d'abord créer une copie de sécurité. Continuer ?	Your current progress will be replaced. Nebula makes a safety copy first. Continue?
Confirmer la restauration	Confirm the restore
Sauvegarde restaurée. L'état précédent reste dans une archive et un dossier de retour.	Save restored. The previous state stays in an archive and a return folder.
Échec de restauration :	Restore failed:
Une restauration est bloquée pendant que le jeu tourne. Avant le remplacement, Nebula crée une archive de sécurité.	Restoring is blocked while the game is running. Before replacing, Nebula creates a safety archive.
Aucun dossier mods trouvé; il sera créé à la demande.	No mods folder found; it will be created when needed.
Le paquet autonome n'est pas inclus dans cette version de Nebula.	The standalone package is not included in this version of Nebula.
de version inconnue	of unknown version
est installé; Nebula contient Zenix	is installed; Nebula contains Zenix
. Le bouton ci-dessous le remplace après sauvegarde.	. The button below replaces it after a backup.
Zenix est présent; la vérification SHA-256 a échoué.	Zenix is present; the SHA-256 check failed.
Pas encore installé dans le dossier mods de Nebula Engine.	Not installed yet in Nebula Engine's mods folder.
Cette compilation Nebula ne contient pas le paquet Zenix autonome.	This Nebula build does not contain the standalone Zenix package.
Le chargement des mods est désactivé dans Nebula. Aucun fichier n'a été installé; active-le puis réessaie.	Mod loading is turned off in Nebula. No file was installed; turn it on, then try again.
Ferme le jeu et Nebula Engine avant d'installer Zenix. Aucun fichier n'a été modifié.	Close the game and Nebula Engine before installing Zenix. No file was changed.
Zenix s'installe dans le dossier du moteur.	Zenix installs into the engine's folder.
Le paquet Zenix intégré est incomplet. Mets à jour Nebula puis réessaie.	The built-in Zenix package is incomplete. Update Nebula, then try again.
Le contrôle SHA-256 du paquet Zenix a échoué. Aucun fichier du jeu n'a été modifié.	The SHA-256 check of the Zenix package failed. No game file was changed.
Impossible d'ouvrir le paquet Zenix :	Could not open the Zenix package:
Le contenu du paquet Zenix ne correspond pas à ses empreintes. Aucun fichier du jeu n'a été modifié.	The contents of the Zenix package do not match its hashes. No game file was changed.
Un ancien Kerosene.asi est encore dans le dossier mods. Mets ce fichier de côté avant installation de Zenix, pour éviter deux menus basés sur la même base.	An old Kerosene.asi is still in the mods folder. Move this file away before installing Zenix, to avoid two menus built on the same base.
La vérification après copie a échoué. Les sauvegardes sont conservées.	The check after copying failed. The backups are kept.
Zenix autonome est installé dans le dossier mods du jeu. En jeu : F4 au clavier ou R1 + flèche gauche sur la manette; Insert ouvre le panneau de performances Zenix et F10 le panneau graphique Nebula. Au premier lancement Zenix, ViceHook.ini sera sauvegardé et son rechargement clavier Insert désactivé; le combo manette reste actif. Aucun réglage graphique ni fichier Menyoo n'a été modifié.	Standalone Zenix is installed in the game's mods folder. In game: F4 on the keyboard or R1 + left arrow on the controller; Insert opens the Zenix performance panel and F10 the Nebula graphics panel. At the first Zenix start, ViceHook.ini is backed up and its Insert keyboard reload turned off; the controller combination stays active. No graphics setting or Menyoo file was changed.
Zenix est un menu de jeu autonome pour le mode histoire, sans Menyoo. Il se charge depuis le dossier mods du moteur Nebula. Ouverture : F4 au clavier (ou la touche choisie dans mods\Zenix\settings.ini), R1 + flèche gauche à la manette. Insert affiche le panneau de performances Zenix, F10 ouvre le panneau graphique Nebula.	Zenix is a standalone game menu for story mode, without Menyoo. It loads from the Nebula engine's mods folder. To open: F4 on the keyboard (or the key chosen in mods\Zenix\settings.ini), R1 + left arrow on the controller. Insert shows the Zenix performance panel, F10 opens the Nebula graphics panel.
Nebula Engine charge les fichiers .dll et .asi depuis :	Nebula Engine loads .dll and .asi files from:
Autoriser le chargement des mods	Allow mods to load
Désactiver pour lancer le jeu sans le chargeur de mods.	Turn off to start the game without the mod loader.
Choisis un dossier supplémentaire pour les mods Nebula Engine.	Choose an extra folder for Nebula Engine mods.
Le dossier externe indiqué est introuvable. Vérifie le chemin avant de sauvegarder.	The external folder given cannot be found. Check the path before saving.
Options des mods enregistrées pour le prochain lancement.	Mod options saved for the next start.
Zenix agit uniquement en mode histoire. La DLL Menyoo installée par une ancienne version de Nebula sera sauvegardée uniquement si son empreinte correspond exactement; tes configurations restent intactes.	Zenix only works in story mode. The Menyoo DLL installed by an old version of Nebula is backed up only if its hash matches exactly; your configurations stay intact.
fichier(s) de sauvegarde, dernier le	save file(s), last on
Ce dossier est introuvable. Rien n'a été changé.	This folder cannot be found. Nothing was changed.
Dossier de données	Data folder
Ferme le jeu avant de changer de dossier de données.	Close the game before changing the data folder.
Sauvegardes de ce dossier :	Saves in this folder:
Aucun fichier n'est copié, déplacé ni supprimé. Continuer ?	No file is copied, moved or deleted. Continue?
Changer de dossier de données	Change the data folder
. L'ancien dossier est intact; le bouton « Revenir » de la page Outils le rétablit.	. The old folder is intact; the "Go back" button on the Tools page restores it.
Nebula choisit un profil de lancement adapté au GPU détecté. Le jeu garde ses autres options; les changements sont sauvegardés avec retour arrière.	Nebula chooses a start profile suited to the detected GPU. The game keeps its other options; changes are backed up and can be undone.
Mis à jour toutes les 2 secondes, seulement tant que cette page est ouverte : il s'arrête quand tu changes de page ou réduis la fenêtre.	Updated every 2 seconds, only while this page is open: it stops when you change page or minimize the window.
Dans le mode photo du jeu, l'action de capture enregistre un PNG en pleine taille (converti en SDR si tu joues en HDR). Dossier :	In the game's photo mode, the capture action saves a full-size PNG (converted to SDR if you play in HDR). Folder:
Aucune photo pour l'instant : prends-en une avec l'action de capture du mode photo, le dossier sera créé par Nebula Engine.	No photo yet: take one with the photo mode's capture action, Nebula Engine will create the folder.
Contrôlés avec les empreintes SHA-256 fixées par	Checked against the SHA-256 hashes fixed by
. « Autre version » : fichier gardé tel quel, Nebula ne le remplace jamais.	. "Other version": file kept as it is, Nebula never replaces it.
Les deux launchers utilisent des dossiers différents : le jeu lit donc d'autres réglages et d'autres sauvegardes selon le launcher utilisé. Tu peux faire pointer Nebula vers le dossier du launcher officiel. Aucune sauvegarde n'est déplacée ni supprimée; le dossier actuel reste intact et tu peux revenir en arrière.	The two launchers use different folders: the game therefore reads other settings and other saves depending on the launcher used. You can point Nebula to the official launcher's folder. No save is moved or deleted; the current folder stays intact and you can go back.
Nebula et le launcher Nebula Engine officiel partagent le même dossier, ou le launcher officiel n'est pas configuré.	Nebula and the official Nebula Engine launcher share the same folder, or the official launcher is not set up.
Exécutable du jeu	Game executable
Dossier de progression	Progress folder
Cette vérification contrôle les chemins, pas l'intégrité du jeu. Elle ne peut pas garantir zéro crash ni un nombre fixe de FPS.	This check looks at the paths, not at the game's integrity. It cannot guarantee zero crashes or a fixed number of FPS.
Nebula utilise son moteur Nebula Engine, conserve les caches et lance directement le jeu.	Nebula uses its Nebula Engine, keeps the caches and starts the game directly.
AMD Radeon RDNA 2+ : support expérimental dans Nebula Engine Beta. Profil FSR, Frame Generation FSR/XeSS 2× facultative; DLSS et Reflex restent indisponibles.	AMD Radeon RDNA 2+: experimental support in Nebula Engine Beta. FSR profile, optional FSR/XeSS 2× Frame Generation; DLSS and Reflex stay unavailable.
. DLSS 5 Neural Rendering (expérimental) : RTX 50 avec dlss\nvngx_dlssnr.dll signé NVIDIA, RTX 20/30/40 avec dlss-nr-compat\nvngx_dlssnr.dll (openNR, pilote 610.88+)	. DLSS 5 Neural Rendering (experimental): RTX 50 with dlss\nvngx_dlssnr.dll signed by NVIDIA, RTX 20/30/40 with dlss-nr-compat\nvngx_dlssnr.dll (openNR, driver 610.88+)
. Nebula ne remplace aucune DLL; il propose seulement les modes que Nebula Engine accepte (DLSS, préréglages K/L/M, Ray Reconstruction, Frame Generation 2× officielle sur RTX 40, 3×/4× via MFG-Unlocker non officiel).	. Nebula replaces no DLL; it only offers the modes Nebula Engine accepts (DLSS, K/L/M presets, Ray Reconstruction, official 2× Frame Generation on RTX 40, 3×/4× through the unofficial MFG-Unlocker).
Cache Nebula Engine vide; préparation des shaders avant la première session.	Nebula Engine cache empty; preparing shaders before the first session.
Impossible d'ouvrir le lien Discord.	Could not open the Discord link.
Nebula ne peut pas démarrer :	Nebula cannot start:
La langue sera appliquée au prochain démarrage de Nebula.	The language will apply next time Nebula starts.
(actif dès le lancement)	(active from the start)
(le maximum de Nebula Engine)	(Nebula Engine's maximum)
(sinon le moteur plafonne à 30)	(otherwise the engine caps at 30)
(le moteur utilisé ne connaît pas encore cette limite)	(the engine in use does not know this limit yet)
ray tracing coupé (LARP_RT=off)	ray tracing off (LARP_RT=off)
ray tracing matériel (LARP_RT=hardware)	hardware ray tracing (LARP_RT=hardware)
ombres RT allégées (rt_directional_shadows / rt_local_shadows bas, ombres RT mobiles et lointaines coupées)	lighter RT shadows (rt_directional_shadows / rt_local_shadows low, moving and distant RT shadows off)
fenêtre sans bordure plein écran	borderless full screen window
fenêtré	windowed
Session en cours	Session running
Réglages convertis	Settings converted
Shaders réparés	Shaders repaired
Réparation impossible :	Repair failed:
Étape	Step
sur	of
Préparation	Preparation
Préparation...	Preparing...
Non installé :	Not installed:
Réessayer	Try again
Installer	Install
Installer Nebula Engine Beta maintenant ?	Install Nebula Engine Beta now?
Rien n'a été changé. Vérifie ta connexion, puis réessaie. Détail :	Nothing was changed. Check your connection, then try again. Detail:
XeMFG prêt — runtimes Intel vérifiés.	XeMFG ready — Intel runtimes checked.
Nebula — préparation XeMFG	Nebula — preparing XeMFG
XeMFG prêt — DLL Intel et licence vérifiées.	XeMFG ready — Intel DLLs and licence checked.
XeMFG prêt	XeMFG ready
XeMFG indisponible :	XeMFG unavailable:
copie incomplète	incomplete copy
installation interrompue	installation interrupted
Réglage NVIDIA	NVIDIA setting
Carte graphique non détectée	Graphics card not detected
Processeur non détecté	Processor not detected
VRAM inconnue	VRAM unknown
RAM inconnue	RAM unknown
Valeur refusée par Nebula Engine :	Value refused by Nebula Engine:
Rien n'a été écrit.	Nothing was written.
ignoré par Nebula Engine :	ignored by Nebula Engine:
DLSS 5 Neural Rendering 310.9.16 (RTX 50, signé NVIDIA)	DLSS 5 Neural Rendering 310.9.16 (RTX 50, signed by NVIDIA)
Télécharger	Download
déjà présent :	already there:
installé :	installed:
: échec, rien n'a été écrit.	: failed, nothing was written.
: échec.	: failed.
Moteur Direct3D 12 récent utilisé par Nebula Engine.	Recent Direct3D 12 runtime used by Nebula Engine.
Upscaler DLSS et DLAA.	DLSS and DLAA upscaler.
Frame Generation DLSS et Reflex.	DLSS Frame Generation and Reflex.
Upscaler et Frame Generation AMD (toutes cartes).	AMD upscaler and Frame Generation (any card).
Upscaler et Frame Generation Intel (toutes cartes).	Intel upscaler and Frame Generation (any card).
SDL3 (fenêtre et manettes)	SDL3 (window and controllers)
Manettes non Xbox et entrée SDL.	Non-Xbox controllers and SDL input.
vérifié	checked
autre version	other version
Installer depuis leurs éditeurs (NVIDIA, AMD, Intel, Microsoft, SDL) :	Install from their publishers (NVIDIA, AMD, Intel, Microsoft, SDL):
Runtimes Nebula Engine	Nebula Engine runtimes
lancée en arrière-plan.	started in the background.
Graphismes DLSS 5	DLSS 5 graphics
Appliquer ?	Apply?
DLSS 5 Neural Rendering activé (intensité	DLSS 5 Neural Rendering on (strength
Nebula va tout faire seul :	Nebula will do everything by itself:
1. télécharger DLSS 5 Neural Rendering (~711 Mo, même source et même empreinte SHA-256 que Nebula Engine), en arrière-plan;	1. download DLSS 5 Neural Rendering (~711 MB, same source and same SHA-256 as Nebula Engine), in the background;
2. puis appliquer :	2. then apply:
Aucune sauvegarde d'avant DLSS 5.	No backup from before DLSS 5.
Retour impossible :	Could not go back:
Frame Generation coupée	Frame Generation off
Partie sans aucun mod	Session without any mod
: 3 parties sans ce crash, correction gardée.	: 3 sessions without this crash, fix kept.
saccades par minute avant,	stutters per minute before,
vraies images par seconde avant,	real frames per second before,
: ça aide (	: it helps (
), correction gardée.	), fix kept.
), correction retirée.	), fix removed.
Ta dernière partie a crashé :	Your last session crashed:
Ta dernière partie était propre :	Your last session was clean:
Ta dernière partie :	Your last session:
saccades en	stutters in
vraies images par seconde	real frames per second
, sans cause principale.	, without a main cause.
: gardée, active à chaque partie.	: kept, active in every session.
Corriger tout seul, sans me demander	Fix by itself, without asking me
DLSS en Équilibré, reflets ou ombres un cran plus bas.	DLSS on Balanced, reflections or shadows one step lower.
Affichage	Display
Processeur	Processor
Carte graphique	Graphics card
Copies mémoire	Memory copies
Autre	Other
Ancien moteur	Old engine
équilibrée	balanced
VRAM presque pleine (	VRAM almost full (
(modèle	(model
modèle	model
DLSS 5 Neural Rendering demande un upscaler (DLSS, FSR ou XeSS) : il restera éteint.	DLSS 5 Neural Rendering needs an upscaler (DLSS, FSR or XeSS): it will stay off.
sans RTX 50 et sans MFG-Unlocker : le pilote la limitera à 2×.	without an RTX 50 or MFG-Unlocker: the driver will limit it to 2×.
sur une carte sans génération multiple native : chaque fausse image coûte du temps à la carte, donc moins de vraies images et plus de latence. 2× ou 3× est plus fluide en vrai.	on a card without native multi frame generation: each generated frame costs the card time, so fewer real frames and more latency. 2× or 3× really is smoother.
RTX 50 : il manque dlss\nvngx_dlssnr.dll (signé NVIDIA) : bouton ci-dessous, empreinte vérifiée.	RTX 50: dlss\nvngx_dlssnr.dll (signed by NVIDIA) is missing: button below, hash checked.
(empreinte fixée par Nebula Engine).	(hash fixed by Nebula Engine).
FPS AFFICHÉS  ·  RENDU	DISPLAYED FPS  ·  RENDERED
jeu en cours	game running
Jeu en cours	Game running
Jeu fermé	Game closed
prêt à jouer	ready to play
MODE LÉGER (	LIGHT MODE (
ZENIX NON INSTALLÉ	ZENIX NOT INSTALLED
PROCESSEUR  non disponible (compteur Windows absent)	PROCESSOR  not available (Windows counter missing)
PROCESSEUR	PROCESSOR
CARTE GRAPHIQUE  non disponible (nvidia-smi absent ou carte non NVIDIA)	GRAPHICS CARD  not available (nvidia-smi missing or not an NVIDIA card)
CARTE GRAPHIQUE  lecture en cours…	GRAPHICS CARD  reading…
CARTE GRAPHIQUE	GRAPHICS CARD
JEU  en cours (	GAME  running (
JEU  fermé	GAME  closed
vraies images/s	real FPS
Cette action a échoué :	This action failed:
Action échouée	Action failed
(valeur actuelle)	(current value)
Profil net/stable adapté à	Sharp/stable profile for
Profil matériel Nebula	Nebula hardware profile
Qualité maximale	Maximum quality
Upscaler non choisi : Nebula Engine garde sa valeur par défaut.	No upscaler chosen: Nebula Engine keeps its default value.
Ray tracing matériel actif : structures BVH en VRAM et coût GPU important en ville.	Hardware ray tracing on: BVH structures in VRAM and a high GPU cost in the city.
: tampons supplémentaires; images affichées en plus, pas d'images calculées.	: extra buffers; more displayed frames, not rendered ones.
DLSS 5 Neural Rendering : modèle neuronal en plus, Nebula Engine prévient qu'il coûte FPS et VRAM.	DLSS 5 Neural Rendering: an extra neural model, Nebula Engine warns that it costs FPS and VRAM.
sans RTX 50 : passe par MFG-Unlocker (tiers); le pilote peut limiter à 2×.	without an RTX 50: goes through MFG-Unlocker (third party); the driver may limit it to 2×.
Réserve active : Nebula Engine vise au plus	Reserve on: Nebula Engine aims at no more than
Mo laissés aux autres programmes.	MB left to other programs.
MB laissés aux autres programmes.	MB left to other programs.
ray tracing désactivé	ray tracing off
Ray Reconstruction désactivée	Ray Reconstruction off
Mesuré en plus (textures	Also measured (textures
Mo mesurés)	MB measured)
Essai DLSS 5	DLSS 5 trial
Garde-fou	Safeguard
Mode DLSS	DLSS mode
Mode DLSS Performance	DLSS Performance mode
Ville (moyenne)	City (average)
Base Series S	Series S base
Base Series X	Series X base
Profil Series S	Series S profile
Libre	Free
Limite utilisable (88 %)	Usable limit (88%)
Ajuster couperait :	Adjusting would cut:
DÉPASSE	OVER
JUSTE	TIGHT
TIENT	FITS
Aucun facteur lourd sélectionné.	No heavy setting selected.
sélectionné, adapté à	selected, adapted to
Image calculée en	Picture rendered at
, affichée en	, displayed at
ACTIF	ACTIVE
Actif	Active
NOUVEAU	NEW
ray tracing coupé	ray tracing off
ray tracing matériel	hardware ray tracing
Frame Generation DLSS 2× (images affichées doublées, latence un peu plus élevée)	DLSS Frame Generation 2× (displayed frames doubled, slightly higher latency)
Frame Generation désactivée	Frame Generation off
sélectionné :	selected:
flou de mouvement / profondeur de champ / mirage coupés. Rendu interne ≈	motion blur / depth of field / heat haze off. Internal rendering ≈
Rien n'est écrit avant « Appliquer ».	Nothing is written before "Apply".
forcé (NEBULA_LIGHT_UI=1)	forced (NEBULA_LIGHT_UI=1)
animations Windows désactivées	Windows animations off
Couper DLSS 5	Turn off DLSS 5
Couper Ray Reconstruction	Turn off Ray Reconstruction
Textures un niveau plus bas	Textures one level lower
Foule et trafic à 75 %	Crowds and traffic at 75%
Lumière indirecte en qualité moyenne	Indirect light at medium quality
Lumière indirecte en qualité haute	Indirect light at high quality
Reflets en qualité moyenne	Reflections at medium quality
Reflets en qualité haute	Reflections at high quality
Textures en pleine taille	Full size textures
Ta partie :	Your session:
images calculées par seconde	rendered frames per second
, jusqu'à	, up to
affichées	displayed
images/s avant,	FPS before,
après	after
» a aidé :	" helped:
Nebula propose :	Nebula suggests:
Compteur et panneau	Counter and panel
Fluidité, cheveux, reflets	Smoothness, hair, reflections
Moteurs	Engines
En service :	In use:
Ce que contient	What is in
utilise	uses
Téléchargement :	Downloading:
Nebula redémarre ensuite tout seul.	Nebula then restarts by itself.
Dernière partie,	Last session,
FPS en moyenne sans Frame Generation,	FPS on average without Frame Generation,
FPS en moyenne,	FPS on average,
au plus bas,	at the lowest,
au plus bas	at the lowest
saccades.	stutters.
• saccades :	• stutters:
(préparation CPU ≈	(CPU preparation ≈
CRASHS (7 DERNIERS JOURS) :	CRASHES (LAST 7 DAYS):
SACCADES PAR CAUSE :	STUTTERS BY CAUSE:
Valeurs refusées par Nebula Engine :	Values refused by Nebula Engine:
RENDU	RENDERING
FLUIDITÉ	SMOOTHNESS
FLOUS	BLURS
RÉGLAGES INTERNES	INTERNAL SETTINGS
COMPATIBILITÉ	COMPATIBILITY
PROFILS	PROFILES
SAUVEGARDE	BACKUP
FICHIERS	FILES
MONITEUR	MONITOR
× sélectionnée	× selected
via MFG-Unlocker	through MFG-Unlocker
VÉRIFIÉ SHA-256	SHA-256 CHECKED
RTX 50 : 3×/4× NATIFS	RTX 50: NATIVE 3×/4×
NON COMPATIBLE	NOT COMPATIBLE
NON DISPONIBLE	NOT AVAILABLE
DÉSACTIVÉE	OFF
Désactivée	Off
ACTIF AU PROCHAIN LANCEMENT  •	ACTIVE AT THE NEXT START  •
1 vraie image +	1 real frame +
générée	generated
générées	generated
: jusqu'à	: up to
CHOISIR EN UN CLIC (règle générateur, Frame Generation et MFG-Unlocker ensemble)	CHOOSE IN ONE CLICK (sets the generator, Frame Generation and MFG-Unlocker together)
SANS FG	NO FG
Activer MFG-Unlocker au lancement	Turn on MFG-Unlocker at start
, multiplicateur	, multiplier
un quart	a quarter
DLSS 5 visible sélectionné : modèle à 50 % (	Visible DLSS 5 selected: model at 50% (
ACTIVÉ  •  MODÈLE	ON  •  MODEL
MODÈLE	MODEL
Attention : Frame Generation	Warning: Frame Generation
ou MFG-Unlocker	or MFG-Unlocker
SÉLECTION ACTUELLE	CURRENT SELECTION
DISPONIBILITÉ	AVAILABILITY
PRÊT (MODÈLE SIGNÉ NVIDIA)	READY (MODEL SIGNED BY NVIDIA)
PRÊT (OPENNR, VÉRIFIÉ SHA-256)	READY (OPENNR, SHA-256 CHECKED)
•  MIS EN PAUSE	•  PAUSED
•  A TENU	•  HELD
effet bien visible	clearly visible effect
très lourd	very heavy
Très visible (cinéma)	Very visible (cinema)
Visible (valeur NVIDIA, par défaut)	Visible (NVIDIA's value, default)
Discret (ancien rendu)	Subtle (old rendering)
Via MFG-Unlocker uniquement (tiers, non officiel NVIDIA).	Through MFG-Unlocker only (third party, not official NVIDIA).
MFG-Unlocker seulement. Beaucoup d'images générées : artefacts plus visibles.	MFG-Unlocker only. Many generated frames: artifacts more visible.
Modèle signé NVIDIA. Expérimental.	Model signed by NVIDIA. Experimental.
Compatible. Fichier	Compatible. File
AMD FSR (upscaler et FG 2×)	AMD FSR (upscaler and FG 2×)
•  écran	•  screen
Choisir un profil	Choose a profile
et un écran	and a screen
DLSS Qualité, distance 90 %, foule 85 %, sans flous.	DLSS Quality, distance 90%, crowds 85%, no blurs.
FSR Qualité, distance 90 %, foule 85 %, sans flous.	FSR Quality, distance 90%, crowds 85%, no blurs.
XeSS Qualité, distance 90 %, foule 85 %, sans flous.	XeSS Quality, distance 90%, crowds 85%, no blurs.
DLSS Quality, distance 90 %, foule 85 %, sans flous.	DLSS Quality, distance 90%, crowds 85%, no blurs.
Reflets hauts, distance, foule et trafic à 100 %, textures filtrées en 16×.	High reflections, distance, crowds and traffic at 100%, textures filtered at 16×.
NET + FLUIDE	SHARP + SMOOTH
MODE RTX 4060	RTX 4060 MODE
DLSS 5 VISIBLE (50 %)	VISIBLE DLSS 5 (50%)
ESSAI DLSS 5 (25 %)	DLSS 5 TRIAL (25%)
EFFET	EFFECT
IMAGE NETTE	SHARP PICTURE
IMAGE	PICTURE
AUTOMATIQUE	AUTOMATIC
NETTETÉ	SHARPNESS
GARDE-FOU	SAFEGUARD
Profil actuellement enregistré :	Profile saved now:
Conseillé ici :	Advised here:
Défaut	Default
Auto / moteur	Auto / engine
M — transformer récent	M — recent transformer
K — transformer, plus léger	K — transformer, lighter
Défaut (RCAS)	Default (RCAS)
Défaut Nebula Engine	Nebula Engine default
Auto — formule NVIDIA (plus net)	Auto — NVIDIA formula (sharper)
Auto doux	Soft auto
Désactivé (0)	Off (0)
16× anisotrope (par défaut)	16× anisotropic (default)
(désactivé)	(off)
25 %  •  8 Go et moins	25%  •  8 GB and less
Matériel	Hardware
Complètes	Full
1 niveau en moins	1 level lower
2 niveaux en moins	2 levels lower
Sans bordure	Borderless
Fenêtré	Windowed
Frame Generation, Reflex, plafond et densités.	Frame Generation, Reflex, cap and densities.
FSR — runtime à installer	FSR — runtime to install
MFG-Unlocker, non officiel NVIDIA	MFG-Unlocker, not official NVIDIA
Aucune (défaut Nebula Engine)	None (Nebula Engine default)
1,5 Go	1.5 GB
Normale	Normal
Haute	High
Nette	Sharp
Douce	Soft
Défaut (nette)	Default (sharp)
Désactivée (floue)	Off (blurry)
Défaut (activé)	Default (on)
Reflets en pleine finesse	Full detail reflections
Reflets bruts DLSS	Raw DLSS reflections
aucune	none
coupé	off
DLSS 5 : modèle	DLSS 5: model
DLSS 5 : passes	DLSS 5: passes
DLSS 5 : style	DLSS 5: style
DLSS 5 : force	DLSS 5: strength
DLSS 5 : détails	DLSS 5: detail
DLSS 5 : éclairage	DLSS 5: lighting
DLSS 5 : peau	DLSS 5: skin
DLSS 5 : masque auto	DLSS 5: auto mask
A — principal	A — main
B — plus léger	B — lighter
Naturel	Natural
Cinéma	Cinematic
En direct. Finesse ajoutée aux matières.	Live. Detail added to materials.
Désactivées	Off
Vibrations renforcées	Stronger vibration
Accélérateur (R2)	Accelerator (R2)
Frein (L2)	Brake (L2)
Manette et enceintes	Controller and speakers
Manette seule	Controller only
Pavé tactile	Touchpad
Carte et glissements	Map and swipes
Carte	Map
Glissements	Swipes
Hors poursuite.	Outside chases.
Connexion	Connection
Fort	Strong
Bleu	Blue
Rouge	Red
Vert	Green
Blanc	White
Vignette visée / vitesse	Aim / speed vignette
Assombrissement en visée et à grande vitesse (build 1.0.2.1).	Darkening when aiming and at high speed (build 1.0.2.1).
Coins assombris.	Darkened corners.
Bords sombres	Dark edges
Reflets	Reflections
Volumétrie	Volumetrics
Eau	Water
Particules	Particles
Fumée, étincelles, débris.	Smoke, sparks, debris.
Illumination globale	Global illumination
Éclairage	Lighting
Profil auto :	Auto profile:
Équilibré — conseillé	Balanced — advised
Balanced — conseillé	Balanced — advised
Complet — plus long	Full — longer
Complet	Full
Rapide — compilation en jeu	Fast — compiles in game
Images régulières (moteur classique)	Even frames (classic engine)
Simulation rapide (test)	Fast simulation (test)
Calcul asynchrone	Asynchronous compute
Pipelines différés	Deferred pipelines
Décoché : Nebula Engine reçoit LARP_NO_TEARING=1.	Unticked: Nebula Engine receives LARP_NO_TEARING=1.
HUD Nebula Engine au lancement	Nebula Engine HUD at start
F9 bascule son affichage en jeu (FPS, temps par image, VRAM).	F9 switches it in game (FPS, time per frame, VRAM).
Petit compteur FPS Nebula	Small Nebula FPS counter
Réduire Nebula après lancement	Minimize Nebula after start
Minimize Nebula après lancement	Minimize Nebula after start
Ultrawide / taille d'écran	Ultrawide / screen size
Ignorer l'introduction	Skip the intro
Correctif météo	Weather fix
Garde-fou mission parachute	Parachute mission safeguard
Garde anti-crash : liste d'instances (Nebula Engine Beta)	Crash guard: instance list (Nebula Engine Beta)
Reflets sans rayures (Nebula Engine Beta)	Reflections without stripes (Nebula Engine Beta)
Textures rattrapées plus vite (test)	Textures catch up faster (test)
Correctif pluie (Nebula Engine Beta)	Rain fix (Nebula Engine Beta)
Envoi GPU direct (test)	Direct GPU upload (test)
Barrières GPU ciblées (test)	Targeted GPU barriers (test)
Toujours	Always
F10 réglages Nebula Engine	F10 Nebula Engine settings
F4 menu Zenix	F4 Zenix menu
F4 / R1 + ←  menu Zenix	F4 / R1 + ←  Zenix menu
Mon profil	My profile
Enregistrer un profil	Save a profile
Profil enregistré	Profile saved
Réglage invalide	Invalid setting
Garde-fou VRAM	VRAM safeguard
OK : lancer quand même.	OK: start anyway.
Mémoire vidéo	Video memory
Ta carte graphique (	Your graphics card (
a déjà	already has
Oui : fermer	Yes: close
Non : lancer sans rien fermer.	No: start without closing anything.
Ancien launcher ouvert	Old launcher open
Nebula Engine ou jeu non configuré; préparation ignorée.	Nebula Engine or the game is not set up; preparation skipped.
Préparation Nebula Engine	Nebula Engine preparation
terminée; cache spécifique au GPU et au pilote.	done; the cache is specific to the GPU and the driver.
Préparation impossible	Preparation failed
Pré-vérification	Check before start
Runtime manquant	Missing runtime
Runtime incomplet	Incomplete runtime
Runtime DLSS manquant	DLSS runtime missing
Streamline manquant	Streamline missing
Mode graphique compatible	Compatible graphics mode
Frame Generation limitée	Frame Generation limited
est	is
Non : lancer quand même (sans DLSS 5).	No: start anyway (without DLSS 5).
DLSS 5 et Frame Generation	DLSS 5 and Frame Generation
Priorité processeur :	Processor priority:
Priorité processeur non appliquée :	Processor priority not applied:
Journaux :	Logs:
Journal :	Log:
Lancement direct	Direct start
Lancement échoué	Start failed
Jeu encore ouvert	Game still open
Sauvegarde échouée	Backup failed
Restauration échouée	Restore failed
Restauration	Restore
Aucun module .dll ou .asi détecté.	No .dll or .asi module found.
DOSSIER  •	FOLDER  •
aucun dossier mods	no mods folder
aucun mod	no mod
chargeur de Zenix	Zenix loader
fichier(s) de données	data file(s)
Installé • Zenix	Installed • Zenix
• Zenix.asi et ViceHook vérifiés (SHA-256).	• Zenix.asi and ViceHook checked (SHA-256).
Zenix indisponible	Zenix unavailable
Paquet Zenix absent	Zenix package missing
Paquet Zenix invalide	Invalid Zenix package
Mods désactivés	Mods off
Vérification Zenix	Zenix check
Menu en double	Duplicate menu
Installation Zenix	Zenix installation
Zenix installé	Zenix installed
Chemin invalide	Invalid path
aucune sauvegarde	no save
Nebula utilise maintenant	Nebula now uses
Nebula utilisera désormais :	Nebula will now use:
Dossier actuel conservé tel quel :	Current folder kept as it is:
PROFIL DISPONIBLE •	PROFILE AVAILABLE •
Détecté automatiquement • jeu :	Detected automatically • game:
module(s) dont Zenix	module(s) including Zenix
Moteur Nebula	Nebula engine
Jeu :	Game:
Paramètres :	Settings:
Sauvegardes :	Saves:
Mode photo	Photo mode
Launcher Nebula Engine officiel :	Official Nebula Engine launcher:
REVENIR À	GO BACK TO
Cœur Nebula Engine	Nebula Engine core
PRÉSENT	PRESENT
ABSENT	MISSING
absent	missing
inconnue	unknown
•  Insert  panneau performances Zenix  •  Alt+Entrée  plein écran fenêtré	•  Insert  Zenix performance panel  •  Alt+Enter  windowed full screen
F9  overlay performances Nebula Engine (FPS, VRAM)	F9  Nebula Engine performance overlay (FPS, VRAM)
F10  panneau Nebula Engine	F10  Nebula Engine panel
menu Zenix	Zenix menu
inutile pour ta carte	not useful for your card
aucun nvngx_dlss.dll trouvé	no nvngx_dlss.dll found
DLSS : Nebula Engine charge	DLSS: Nebula Engine loads
(présent ici)	(present here)
Cache Nebula Engine existant détecté; réutilisation active.	Existing Nebula Engine cache found; being reused.
Détails :	Details:
estimés sur	estimated of
utilisables	usable
estimated sur	estimated of
Programme du moteur :	Engine program:
Ouvrir le dossier du moteur	Open the engine folder
Copier le chemin	Copy the path
Chemin copié	Path copied
Le presse-papiers est occupé. Réessaie.	The clipboard is busy. Try again.
'@
$script:UiPieces = $null; $script:UiPieceRegex = $null; $script:UiTextCache = New-Object 'System.Collections.Generic.Dictionary[string,string]'
function Initialize-UiPieces {
    $pieces = New-Object 'System.Collections.Generic.Dictionary[string,string]'
    foreach ($line in $script:UiEnglish.Split([char]10)) { $pair = $line.TrimEnd([char]13).Split([char]9); if ($pair.Count -eq 2) { $pieces[$pair[0]] = $pair[1] } }
    foreach ($key in $script:UiTranslations.Keys) { if ($key.Length -ge 4 -and -not $pieces.ContainsKey($key)) { $pieces[$key.Trim()] = ([string]$script:UiTranslations[$key].en).Trim() } }
    # The same words in capitals: some labels are put in capitals while running.
    foreach ($key in @($pieces.Keys)) { if ($key.Length -ge 4 -and $key.Length -le 45) { $loud = $key.ToUpperInvariant(); if (-not $pieces.ContainsKey($loud)) { $pieces[$loud] = $pieces[$key].ToUpperInvariant() } } }
    # The longest first; a whole word only, and never part of a path.
    $word = New-Object 'System.Collections.Generic.List[string]'; $sign = New-Object 'System.Collections.Generic.List[string]'
    foreach ($key in ($pieces.Keys | Sort-Object Length -Descending)) {
        $one = [regex]::Escape($key); if ([char]::IsLetter($key[$key.Length - 1])) { $one += '(?![\p{L}\\])' }
        if ([char]::IsLetter($key[0])) { $word.Add($one) } else { $sign.Add($one) }
    }
    $script:UiPieces = $pieces
    $script:UiPieceRegex = New-Object regex ('(?<![\p{L}\\])(?=\p{L})(?:' + ($word -join '|') + ')|(?=\P{L})(?:' + ($sign -join '|') + ')')
}
function ConvertTo-UiEnglish([string]$Text) {
    if ($null -eq $script:UiPieces) { Initialize-UiPieces }
    $known = ''; if ($script:UiTextCache.TryGetValue($Text,[ref]$known)) { return $known }
    $out = ''; if (-not $script:UiPieces.TryGetValue($Text,[ref]$out)) { $out = $script:UiPieceRegex.Replace($Text,[System.Text.RegularExpressions.MatchEvaluator]{ param($m) $script:UiPieces[$m.Value] }) }
    # Units and punctuation as written in English.
    $out = [regex]::Replace($out,'(?<=\d\s?)([GMK])[oO]\b','$1B')
    $out = [regex]::Replace($out,'(?<=\d),(?=\d{1,2}\s?GB)','.')
    $out = [regex]::Replace($out,'(?<=[\p{L}\d)])\s(?=:(\s|$))|(?<=\d)\s(?=%)','')
    $out = [regex]::Replace($out,'\u00AB\s*|\s*\u00BB','"')
    if ($script:UiTextCache.Count -gt 3000) { $script:UiTextCache.Clear() }
    $script:UiTextCache[$Text] = $out; return $out
}
function Get-UiTranslation([string]$Text) {
    if ($script:UiLanguage -eq 'fr' -or [string]::IsNullOrWhiteSpace($Text)) { return $Text }
    $key = $Text.Replace([char]0x2019,[char]0x27).Replace([char]0x02BC,[char]0x27)
    if ($script:UiTranslations.ContainsKey($key)) { return $script:UiTranslations[$key][$script:UiLanguage] }
    return (ConvertTo-UiEnglish $key)
}
function Set-UiLanguage([string]$Language) {
    if ($Language -notin @('fr','en','es','ru')) { return }
    New-Item -ItemType Directory -Path $script:AppDataPath -Force | Out-Null
    [IO.File]::WriteAllText($script:UiLanguagePath,$Language,$script:Utf8NoBom)
    $notice = @{ fr='La langue sera appliquée au prochain démarrage de Nebula.'; en='The language will apply next time Nebula starts.'; es='El idioma se aplicará al reiniciar Nebula.'; ru='Язык изменится при следующем запуске Nebula.' }
    [void][System.Windows.MessageBox]::Show($notice[$Language],'Nebula Launcher','OK','Information')
}
# Launcher choices kept in one small file each: 'off' turns them off.
$script:IntroPath = Join-Path $script:AppDataPath 'ui-intro.txt'
$script:MotionPath = Join-Path $script:AppDataPath 'ui-motion.txt'
$script:StillUi = $false
try { $script:StillUi = (Test-Path -LiteralPath $script:MotionPath) -and ([IO.File]::ReadAllText($script:MotionPath)).Trim() -eq 'off' } catch { }
$script:Controls = @{}
$script:ZenixPackageSha256 = '__ZENIX_PACKAGE_SHA256__'
$script:ZenixAsiSha256 = '__ZENIX_ASI_SHA256__'
$script:ViceHookSha256 = '__VICEHOOK_SHA256__'
$script:ZenixVersion = '__ZENIX_VERSION__'
$script:NavButtons = @{}

# Options accepted by the the engine 0.7.6 settings file, read from its source
# (crates/larp-game/src/settings.rs, tag v0.7.6). `default` is always accepted, and the engine also takes
# the number of a choice (0.65 for 65 %, crates/larp-hle/src/settings.rs parse). Other values are ignored.
$script:VodkaSwitch = @('off','on')
$script:VodkaQuality = @('low','medium','high','ultra')
$script:VodkaDrawScale = @('20%','30%','40%','50%','60%','70%','80%','90%','100%','125%','150%')
$script:VodkaDensityScale = @('0%','10%','25%','40%','50%','65%','75%','85%','100%','125%','150%')
$script:VodkaPictureKeys = [ordered]@{
    hdr=$script:VodkaSwitch; frame_rate=@('20','30','40','60','80','100','120','144','240'); upscaler=@('off','dlss','fsr','xess')
    hdr_peak_brightness=@((@(4..20 | ForEach-Object { [string]($_ * 100) }) + @('2500','3000','4000'))); hdr_black_level=@(0..20 | ForEach-Object { [string]($_ * 5) }); hdr_brightness=@(0..20 | ForEach-Object { [string]($_ * 5) })
    hdr_paper_white=@('80','100','120','150','180','203','250','300','400','500'); perf_alerts=@('auto','always','off')
    upscaler_mode=@('native','ultra quality','quality','balanced','performance','ultra performance')
    upscaler_sharpening=@('off','0.1','0.2','0.3','0.4','0.5','0.6','0.7','0.8','0.9','1'); upscaler_sharpener=@('rcas','cas','nis')
    ray_reconstruction=$script:VodkaSwitch; frame_generation=@('off','2x','3x','4x'); frame_generator=@('dlss','fsr','xess')
    reflex=@('off','on','boost'); texture_detail=@('full','1 level down','2 levels down')
    depth_of_field=$script:VodkaSwitch; first_person=$script:VodkaSwitch; vignette=$script:VodkaSwitch; aim_vignette=$script:VodkaSwitch
    dark_edges=$script:VodkaSwitch; heat_haze=$script:VodkaSwitch; draw_scale=$script:VodkaDrawScale; crowd_density=$script:VodkaDensityScale; traffic_density=$script:VodkaDensityScale
    motion_blur=$script:VodkaSwitch; display_mode=@('borderless','windowed')
    first_person_fov=@(70..120 | ForEach-Object { [string]$_ }); panel_scale=@('75%','100%','125%','150%','200%')
    neural_rendering=$script:VodkaSwitch; neural_rendering_scale=@('100%','75%','50%','25%'); neural_rendering_style=@('natural','standard','cinematic'); neural_rendering_strength=@('100%','80%','60%','40%','20%'); neural_rendering_detail=@('100%','75%','50%','25%','0%'); neural_rendering_local_tone=@('0%','25%','50%','75%','100%'); frame_warp=$script:VodkaSwitch; frame_warp_reach=@('1.0','1.5','1.9','2.5','3.0','4.0'); rain_fix=$script:VodkaSwitch
    neural_rendering_passes=@('1x','2x','3x'); neural_rendering_preset=@('auto','A','B'); neural_rendering_skin_detail=@('auto','0%','25%','50%','75%','100%'); neural_rendering_auto_mask=$script:VodkaSwitch
    # DualSense settings, read from the option table of engine 0.9.2.
    controller_connection=@('auto','bluetooth','usb'); controller_cop_scanner=$script:VodkaSwitch; controller_haptics_boost=@('off','low','medium','high','max')
    controller_light_bar=$script:VodkaSwitch; controller_light_bar_color=@('blue','red','amber','magenta','green','purple','white'); controller_light_bar_jason=@('blue','red','amber','magenta','green','purple','white')
    controller_light_bar_lucia=@('blue','red','amber','magenta','green','purple','white'); controller_mute_button=@('off','controller speaker'); controller_speaker=@('off','on','both')
    controller_speaker_phone=$script:VodkaSwitch; controller_speaker_volume=@('1','2','3','4','5','6','7','8','9','10'); controller_swipe_down=@('off','cross','circle','square','triangle','L1','R1','L2','R2','L3','R3','d-pad up','d-pad down','d-pad left','d-pad right','options','touchpad click')
    controller_swipe_down_hold=@('off','cross','circle','square','triangle','L1','R1','L2','R2','L3','R3','d-pad up','d-pad down','d-pad left','d-pad right','options','touchpad click'); controller_swipe_left=@('off','cross','circle','square','triangle','L1','R1','L2','R2','L3','R3','d-pad up','d-pad down','d-pad left','d-pad right','options','touchpad click'); controller_swipe_left_hold=@('off','cross','circle','square','triangle','L1','R1','L2','R2','L3','R3','d-pad up','d-pad down','d-pad left','d-pad right','options','touchpad click')
    controller_swipe_right=@('off','cross','circle','square','triangle','L1','R1','L2','R2','L3','R3','d-pad up','d-pad down','d-pad left','d-pad right','options','touchpad click'); controller_swipe_right_hold=@('off','cross','circle','square','triangle','L1','R1','L2','R2','L3','R3','d-pad up','d-pad down','d-pad left','d-pad right','options','touchpad click'); controller_swipe_up=@('off','cross','circle','square','triangle','L1','R1','L2','R2','L3','R3','d-pad up','d-pad down','d-pad left','d-pad right','options','touchpad click')
    controller_swipe_up_hold=@('off','cross','circle','square','triangle','L1','R1','L2','R2','L3','R3','d-pad up','d-pad down','d-pad left','d-pad right','options','touchpad click'); controller_touchpad=@('off','map','swipes','map and swipes'); controller_touchpad_invert=$script:VodkaSwitch
    controller_touchpad_sensitivity=@('1','2','3','4','5','6','7','8','9','10'); controller_trigger_aim=@('off','1','2','3','4','5','6','7','8','9','10','11','12','13','14','15','16','17','18','19','20'); controller_trigger_brake=@('off','1','2','3','4','5','6','7','8','9','10','11','12','13','14','15','16','17','18','19','20')
    controller_trigger_gas=@('off','1','2','3','4','5','6','7','8','9','10','11','12','13','14','15','16','17','18','19','20'); controller_trigger_shoot=@('off','1','2','3','4','5','6','7','8','9','10','11','12','13','14','15','16','17','18','19','20'); controller_trigger_stiffness=@('off','1','2','3','4','5','6','7','8','9','10')
    controller_trigger_strength=@('off','1','2','3','4','5','6','7','8','9','10','11','12','13','14','15','16','17','18','19','20'); controller_vibration_strength=@('off','1','2','3','4','5','6','7','8','9','10'); controller_wanted_stars=$script:VodkaSwitch
    raw_reflections=$script:VodkaSwitch; full_reflections=$script:VodkaSwitch; anisotropic_filtering=$script:VodkaSwitch
    texture_sharpness=@('sharp','soft','off'); color_filter=@('0%','25%','50%','75%','100%')
    scaling_mode=@('1/1','1/2','2/3','3/4','4/5','5/6','7/8','9/10','11/12','14/15','29/30'); taa=@('0','1','2')
    beer_rr=$script:VodkaSwitch; rr_mode=@('native','quality','balanced','performance','ultra performance'); rr_preset=@('auto','d','e','f')
    exposure=@('-2.0','-1.5','-1.0','-0.75','-0.5','-0.25','0.0','+0.25','+0.5','+0.75','+1.0','+1.5','+2.0'); panel_opacity=@('30%','50%','65%','80%','90%','100%')
    yellow_filter=@(0..20 | ForEach-Object { [string]($_ * 5) + '%' })
    motion_blur_limit=@('4','8','12','16','24','32'); motion_blur_scale=@('0.25','0.5','0.75','1','1.5','2')
    gamma=@(0..30 | ForEach-Object { [string]$_ }); sync_interval=@('1','2','3','4')
}
# Every field of the title the engine 0.7.6 exposes on its Untested page, generated from its source.
$script:VodkaUntestedKeys = [ordered]@{
    desired_fps=@('30','40','60')
    directional_shadow_quality=@('low','medium','high','ultra')
    global_illumination_quality=@('low','medium','high','ultra')
    graphics_quality_preset=@('0','1','2','3')
    lighting_quality=@('low','medium','high','ultra')
    local_shadow_quality=@('low','medium','high','ultra')
    mirror_quality=@('low','medium','high','ultra')
    particle_quality=@('low','medium','high','ultra')
    reflection_quality=@('low','medium','high','ultra')
    subsurface_scatter_quality=@('low','medium','high','ultra')
    tessellation=@('low','medium','high','ultra')
    texture_quality=@('low','medium','high','ultra')
    volumetrics_quality=@('low','medium','high','ultra')
    water_quality=@('low','medium','high','ultra')
    async_compute_enabled=@('off','on')
    alpha_transmission=@('low','medium','high','ultra')
    bvh_quality=@('low','medium','high','ultra')
    damage_models_enabled=@('off','on')
    decal_quality=@('low','medium','high','ultra')
    decoration_resolution_shift=@('0','1','2','3')
    deepsurface_quality=@('low','medium','high','ultra')
    directional_screen_space_shadow_quality=@('0','1','2','3')
    fur_display_quality=@('low','medium','high','ultra')
    grass_lod=@('0.25','0.5','0.75','1','1.5','2','4')
    hair_gpu_memory_budget=@('low','medium','high','ultra')
    hair_simulation_quality=@('low','medium','high','ultra')
    lod_scale=@('0.25','0.5','0.75','1','1.5','2','4')
    tex_lod_scale_global=@('0.25','0.5','0.75','1','1.5','2','4')
    tex_lod_scale_mat_high=@('0.0625','0.125','0.1875','0.25','0.375','0.5','1')
    tex_lod_scale_mat_med=@('0.125','0.25','0.375','0.5','0.75','1','2')
    tex_lod_scale_mat_low=@('0.25','0.5','0.75','1','1.5','2','4')
    tex_lod_scale_buildings=@('0.25','0.5','0.75','1','1.5','2','4')
    tex_lod_scale_objects=@('0.25','0.5','0.75','1','1.5','2','4')
    tex_lod_scale_hd=@('0.25','0.5','0.75','1','1.5','2','4')
    tex_lod_scale_orphan_hd=@('0.25','0.5','0.75','1','1.5','2','4')
    tex_lod_scale_lod=@('0.5','1','1.5','2','3','4','8')
    tex_lod_scale_slod1=@('1','2','3','4','6','8','16')
    tex_lod_scale_slod2=@('2','4','6','8','12','16','32')
    tex_lod_scale_slod3=@('4','8','12','16','24','32','64')
    tex_lod_scale_slod4=@('8','16','24','32','48','64','128')
    small_cull_threshold=@('0','0.5','1','2','4')
    max_tex_upgrades_per_frame=@('1','2','5','10','20','40')
    texture_streaming_quality=@('low','medium','high','ultra')
    lens_flares_screen_res_div_exponent=@('0','1','2','3','4')
    ped_max_texture_quality=@('low','medium','high','ultra')
    ped_prop_max_texture_quality=@('low','medium','high','ultra')
    pom_quality=@('low','medium','high','ultra')
    rt_directional_shadows=@('low','medium','high','ultra')
    rt_local_shadows=@('low','medium','high','ultra')
    rt_lod_light_shadows=@('off','on')
    rt_dynamic_shadows=@('off','on')
    shadow_alpha_shadow_quality=@('low','medium','high','ultra')
    shadow_alpha_tinted_shadows=@('off','on')
    shadow_grass_shadows=@('low','medium','high','ultra')
    shadow_long_shadows=@('off','on')
    shadow_particle_shadows=@('off','on')
    shadow_soft_shadows=@('low','medium','high','ultra')
    sharpen_intensity=@('0','0.25','0.5','0.75','1','1.25','1.5','2')
    ssro_sample_count=@('1','2','4','8')
    transfer_queues_enabled=@('off','on')
    tree_quality=@('low','medium','high','ultra')
    tree_tessellation_enabled=@('off','on')
    imposter_quality=@('low','medium','high','ultra')
    vehicle_lod_bias=@('-1','-0.5','0','0.5','1')
    vehicle_max_texture_quality=@('low','medium','high','ultra')
    vehicle_hd_count=@('0','1','2','3','4','6','8')
    volumetrics_lighting_quality=@('low','medium','high','ultra')
    volumetrics_raymarch_resolution_unclamped=@('off','on')
    water_lighting_quality=@('low','medium','high','ultra')
    water_reflection_res_x=@('256','512','1024','2048')
    water_reflection_res_y=@('128','256','512','1024')
    water_reflection_ssr=@('off','on')
    water_simulation_quality=@('low','medium','high','ultra')
    water_surface_wave_sim_quality=@('low','medium','high','ultra')
    water_tessellation_quality=@('low','medium','high','ultra')
    weapon_max_texture_quality=@('low','medium','high','ultra')
    world_height_shadow_quality=@('0','1','2','3')
    map_msaa=@('off','on')
    vrs_enabled=@('off','on')
    timecycle_quality=@('low','medium','high','ultra')
    manual_mip_bias=@('-2','-1','-0.5','0','0.5','1')
}
# Label, description and when a change applies, as the engine 0.7.6 names them (Now = at once, Reset = renderer rebuilt).
$script:VodkaUntestedInfo = @{
    desired_fps=@('Desired frame rate','A frame rate the title keeps beside the cap; no reader of it was found.','Now')
    directional_shadow_quality=@('Sun shadow quality','Quality of the sun''s shadows.','Reset')
    global_illumination_quality=@('Global illumination quality','Quality of the global illumination.','Reset')
    graphics_quality_preset=@('Graphics quality preset','The title''s graphics preset number; no reader of it was found.','Now')
    lighting_quality=@('Lighting quality','Quality of the lighting.','Now')
    local_shadow_quality=@('Local shadow quality','Quality of the shadows of local lights.','Reset')
    mirror_quality=@('Mirror quality','Quality of mirror reflections.','Reset')
    particle_quality=@('Particle quality','Quality of particles.','Now')
    reflection_quality=@('Reflection quality','Quality of reflections.','Start')
    subsurface_scatter_quality=@('Subsurface scattering','Quality of subsurface scattering (skin and the like).','Reset')
    tessellation=@('Tessellation','Tessellation level.','Now')
    texture_quality=@('Texture quality','Texture quality; no reader of it was found.','Now')
    volumetrics_quality=@('Volumetrics quality','Quality of volumetric effects (fog, light shafts).','Now')
    water_quality=@('Water quality','Quality of water.','Now')
    async_compute_enabled=@('Asynchronous compute','Lets the title run work on its asynchronous compute queue.','Now')
    alpha_transmission=@('Light through thin surfaces','Quality of light through thin surfaces (leaves, cloth).','Now')
    bvh_quality=@('Ray-tracing structure quality','Quality of the ray-tracing structures.','Now')
    damage_models_enabled=@('Damage models','Damage models of vehicles and objects.','Now')
    decal_quality=@('Decal quality','Quality of decals.','Now')
    decoration_resolution_shift=@('Decoration texture shift','Resolution of decoration textures, as a power-of-two shift down.','Reset')
    deepsurface_quality=@('Deep surface quality','Quality of deep surfaces (snow, mud, sand that deforms).','Reset')
    directional_screen_space_shadow_quality=@('Sun screen-space shadows','Quality of the sun''s screen-space shadows.','Now')
    fur_display_quality=@('Fur display quality','Quality of fur.','Now')
    grass_lod=@('Grass detail distance','Distance scale of grass detail.','Now')
    hair_gpu_memory_budget=@('Hair memory budget','Memory budget of hair on the card.','Now')
    hair_simulation_quality=@('Hair simulation quality','Quality of the hair simulation.','Now')
    lod_scale=@('Object detail distance','Distance scale of object detail.','Now')
    tex_lod_scale_global=@('Texture distance, all','Texture detail distance scale, all textures.','Now')
    tex_lod_scale_mat_high=@('Texture distance, high mat.','Texture detail distance scale, high-detail materials.','Now')
    tex_lod_scale_mat_med=@('Texture distance, medium mat.','Texture detail distance scale, medium-detail materials.','Now')
    tex_lod_scale_mat_low=@('Texture distance, low mat.','Texture detail distance scale, low-detail materials.','Now')
    tex_lod_scale_buildings=@('Texture distance, buildings','Texture detail distance scale, buildings.','Now')
    tex_lod_scale_objects=@('Texture distance, objects','Texture detail distance scale, objects.','Now')
    tex_lod_scale_hd=@('Texture distance, HD models','Texture detail distance scale, high-detail models.','Now')
    tex_lod_scale_orphan_hd=@('Texture distance, lone HD','Texture detail distance scale, high-detail models without a parent.','Now')
    tex_lod_scale_lod=@('Texture distance, distant','Texture detail distance scale, distant models.','Now')
    tex_lod_scale_slod1=@('Texture distance, far 1','Texture detail distance scale, far models, level 1.','Now')
    tex_lod_scale_slod2=@('Texture distance, far 2','Texture detail distance scale, far models, level 2.','Now')
    tex_lod_scale_slod3=@('Texture distance, far 3','Texture detail distance scale, far models, level 3.','Now')
    tex_lod_scale_slod4=@('Texture distance, far 4','Texture detail distance scale, far models, level 4.','Now')
    small_cull_threshold=@('Small object cull size','Size under which small objects are not drawn.','Now')
    max_tex_upgrades_per_frame=@('Texture upgrades a frame','Texture detail upgrades the streamer makes a frame at most.','Now')
    texture_streaming_quality=@('Texture streaming quality','Quality of texture streaming.','Now')
    lens_flares_screen_res_div_exponent=@('Lens flare resolution shift','Resolution of lens flares, as a power-of-two division of the screen.','Now')
    ped_max_texture_quality=@('People texture limit','Highest texture quality of people.','Now')
    ped_prop_max_texture_quality=@('People props texture limit','Highest texture quality of people''s props.','Now')
    pom_quality=@('Parallax occlusion quality','Quality of parallax occlusion mapping.','Now')
    rt_directional_shadows=@('Ray-traced sun shadows','Ray-traced shadows of the sun.','Now')
    rt_local_shadows=@('Ray-traced local shadows','Ray-traced shadows of local lights.','Now')
    rt_lod_light_shadows=@('Ray-traced distant lights','Ray-traced shadows of distant lights.','Now')
    rt_dynamic_shadows=@('Ray-traced moving shadows','Ray-traced shadows of moving objects.','Now')
    shadow_alpha_shadow_quality=@('See-through shadow quality','Quality of shadows of see-through surfaces.','Now')
    shadow_alpha_tinted_shadows=@('Tinted see-through shadows','Tinted shadows of see-through surfaces.','Now')
    shadow_grass_shadows=@('Grass shadows','Quality of grass shadows.','Now')
    shadow_long_shadows=@('Long shadows','Long shadows.','Now')
    shadow_particle_shadows=@('Particle shadows','Shadows of particles.','Now')
    shadow_soft_shadows=@('Soft shadows','Soft shadows.','Reset')
    sharpen_intensity=@('Sharpening strength (adv.)','A second sharpening strength, of the advanced part; no reader of it was found.','Now')
    ssro_sample_count=@('Screen-space samples','Samples of the screen-space reflection and occlusion.','Now')
    transfer_queues_enabled=@('Transfer queues','Lets the title use its transfer queues.','Now')
    tree_quality=@('Tree quality','Quality of trees.','Now')
    tree_tessellation_enabled=@('Tree tessellation','Tessellation of trees.','Now')
    imposter_quality=@('Imposter quality','Quality of imposters (flat stand-ins for distant objects).','Now')
    vehicle_lod_bias=@('Vehicle detail bias','Detail bias of vehicles.','Now')
    vehicle_max_texture_quality=@('Vehicle texture limit','Highest texture quality of vehicles.','Now')
    vehicle_hd_count=@('High-detail vehicles','Vehicles in high detail at once.','Now')
    volumetrics_lighting_quality=@('Volumetric lighting quality','Quality of the lighting of volumetric effects.','Reset')
    volumetrics_raymarch_resolution_unclamped=@('Volumetric full resolution','Ray marching of volumetric effects at an unclamped resolution.','Reset')
    water_lighting_quality=@('Water lighting quality','Quality of the lighting of water.','Reset')
    water_reflection_res_x=@('Water reflection width','Width of the water reflection.','Now')
    water_reflection_res_y=@('Water reflection height','Height of the water reflection.','Now')
    water_reflection_ssr=@('Water screen-space reflection','Screen-space reflections on water.','Now')
    water_simulation_quality=@('Water simulation quality','Quality of the water simulation.','Reset')
    water_surface_wave_sim_quality=@('Water wave simulation','Quality of the water surface wave simulation.','Now')
    water_tessellation_quality=@('Water tessellation','Tessellation of water.','Now')
    weapon_max_texture_quality=@('Weapon texture limit','Highest texture quality of weapons.','Now')
    world_height_shadow_quality=@('Height-map shadow quality','Quality of the world height-map shadows.','Now')
    map_msaa=@('Map multisampling','Multisampling of the map.','Now')
    vrs_enabled=@('Variable-rate shading','Variable-rate shading.','Now')
    timecycle_quality=@('Time-of-day quality','Quality of the time-of-day effects.','Now')
    manual_mip_bias=@('Texture level bias','Texture level bias added by hand (below 0 sharper, above 0 blurrier).','Now')
}
# Keys an older Nebula (or an older layer's template) wrote that the engine 0.7.6 does not know: converted by Get-LegacyConversion.
$script:VodkaObsoleteKeys = @('ray_tracing','graphics','fullscreen','memory_saver','prompts')
# Render scale of each upscaler mode in the engine 0.7.6 (rounded to 16-pixel tiles by the engine).
# Nebula launch options shown as lists (stored in runtime-config.json, not in settings.ini).
$script:LaunchComboKeys = @('console','resolution','subrenderWorkers','dlssPreset','shaderPrepMode','perfOverlayMode','rt','gamePriority','mipBias','vramReserveMb','dsInput','mfgMultiplier','nrLook','anisotropy','weatherMode','groundSharp','shaderMath')
# The four compute shaders the engine 0.7.6 binds directly. Each needs its four binding files beside its .dxil:
# the 0.7.1 updater skipped them, and the engine then falls back to translated shaders (release notes v0.7.2).
$script:VodkaBoundShaders = @('2dc364df5d3278b8','34fb51b8a0312e82','940c2635dc1312f4','f0c91b4d2578f5bf')
$script:VodkaBindingExtensions = @('cbvs','srvs','tsrvs','tuavs')
$script:LaunchToggleKeys = @('asyncCompute','lazyPipelines','vsync','allowTearing','perfOverlay','autoMinimize','ultrawide','weatherFix','skipIntro','useMfgUnlocker','recordPriority','textureAtCache','parachuteGuard','gpuCrashDiagnostics','batchDetile','scopedBarriers','rainFix','heapDirect','fpsCounter','adaptiveMipLimits','dstoragePriorityMatch','instanceListGuard','reflectionStripeFix','gpuTimes','framePacing','fastSim')
$script:UpscalerScale = @{ 'native'=1.0; 'ultra quality'=0.77; 'quality'=(2.0/3.0); 'balanced'=0.58; 'performance'=0.5; 'ultra performance'=(1.0/3.0) }

function Test-VodkaValue([string]$Key,[string]$Value) {
    if ([string]::IsNullOrWhiteSpace($Value) -or $Value -eq 'default') { return $true }
    $allowed = $null
    if ($script:VodkaPictureKeys.Contains($Key)) { $allowed = $script:VodkaPictureKeys[$Key] }
    elseif ($script:VodkaUntestedKeys.Contains($Key)) { $allowed = $script:VodkaUntestedKeys[$Key] }
    else { return $false }
    $trimmed = $Value.Trim()
    if (@($allowed) -contains $trimmed) { return $true }
    $number = 0.0
    if (-not [double]::TryParse($trimmed,[Globalization.NumberStyles]::Float,[Globalization.CultureInfo]::InvariantCulture,[ref]$number)) { return $false }
    foreach ($choice in @($allowed)) {
        $text = [string]$choice; $n = 0.0
        $isPercent = $text.EndsWith('%')
        if (-not [double]::TryParse($text.TrimEnd('%'),[Globalization.NumberStyles]::Float,[Globalization.CultureInfo]::InvariantCulture,[ref]$n)) { continue }
        if ($isPercent) { $n = $n / 100.0 }
        if ([Math]::Abs($n - $number) -lt 0.0001) { return $true }
    }
    return $false
}

# What Nebula does with values the engine would ignore, instead of letting them drop: the old layer's keys
# (ray_tracing, graphics, fullscreen) become the the engine 0.7.6 settings that do the same thing, and an invalid
# upscaler / frame generation becomes the closest valid one. Env = applied at launch without touching the
# file (a the engine variable wins over settings.ini); Edits = what « Convertir » writes into the file.
function Get-LegacyConversion([hashtable]$Ini) {
    $hw = $script:HardwareProfile
    $edits = [ordered]@{}; $environment = [ordered]@{}; $notes = New-Object 'System.Collections.Generic.List[string]'; $rt = $null
    $isUnset = { param($k) $v = [string]$Ini[$k]; [string]::IsNullOrWhiteSpace($v) -or $v -eq 'default' }
    $up = [string]$Ini.upscaler
    if (-not [string]::IsNullOrWhiteSpace($up) -and -not (Test-VodkaValue 'upscaler' $up)) {
        $target = if ($hw.IsNvidiaRtx -and $hw.HasDlss) { 'dlss' } elseif ($hw.HasFsr) { 'fsr' } else { 'off' }
        $edits.upscaler = $target; $environment.LARP_UPSCALER = $target
        [void]$notes.Add("upscaler = $up → $target (actif dès le lancement)")
    }
    $fg = [string]$Ini.frame_generation
    if (-not [string]::IsNullOrWhiteSpace($fg) -and -not (Test-VodkaValue 'frame_generation' $fg)) {
        $edits.frame_generation = '4x'; $environment.LARP_FRAME_GENERATION = '4x'
        [void]$notes.Add("frame_generation = $fg → 4x (le maximum de Nebula Engine)")
    }
    # A cap outside the engine's list is ignored and the game stays at 30 real frames. 120 is in the list (logs of 2026-12-22:
    # « applied live frame_rate setting fps=120 »); the engine asks for LARP_FRAME_RATE above 60, sent at launch.
    $cap = [string]$Ini.frame_rate; $n = 0
    if ([int]::TryParse($cap,[ref]$n) -and $n -gt 0 -and -not (Test-VodkaValue 'frame_rate' $cap)) {
        $target = $(if ($n -ge 50) { '60' } elseif ($n -ge 35) { '40' } elseif ($n -ge 25) { '30' } else { '20' })
        $edits.frame_rate = $target; $environment.LARP_FRAME_RATE = $target
        [void]$notes.Add("frame_rate = $cap → $target (sinon le moteur plafonne à 30)")
    }
    # 80, 100, 144 and 240 came with Nebula Engine Beta 1.7; an engine before it gets 120.
    elseif ($n -in 80,100,144,240 -and (Get-Command Test-EngineFeature -ErrorAction SilentlyContinue) -and -not (Test-EngineFeature 'LARP_FRAME_PACING')) {
        $edits.frame_rate = '120'; $environment.LARP_FRAME_RATE = '120'; [void]$notes.Add("frame_rate = $cap → 120 (le moteur utilisé ne connaît pas encore cette limite)")
    }
    elseif ($n -gt 60) { $environment.LARP_FRAME_RATE = [string]$n }
    switch ([string]$Ini.ray_tracing) {
        'off' { $rt = 'off'; [void]$notes.Add('ray_tracing = off → ray tracing coupé (LARP_RT=off)') }
        'full' { $rt = 'hardware'; [void]$notes.Add('ray_tracing = full → ray tracing matériel (LARP_RT=hardware)') }
        'reduced' {
            foreach ($pair in @(@('rt_directional_shadows','low'),@('rt_local_shadows','low'),@('rt_dynamic_shadows','off'),@('rt_lod_light_shadows','off'))) { if (& $isUnset $pair[0]) { $edits[$pair[0]] = $pair[1] } }
            [void]$notes.Add('ray_tracing = reduced → ombres RT allégées (rt_directional_shadows / rt_local_shadows bas, ombres RT mobiles et lointaines coupées)')
        }
    }
    if ([string]$Ini.graphics -eq 'ultra') {
        foreach ($key in @('reflection_quality','directional_shadow_quality','local_shadow_quality','volumetrics_quality','water_quality','particle_quality','global_illumination_quality','lighting_quality')) { if (& $isUnset $key) { $edits[$key] = 'ultra' } }
        $rt = 'hardware'; [void]$notes.Add('graphics = ultra → qualités du jeu en ultra + ray tracing matériel')
    }
    switch ([string]$Ini.fullscreen) {
        'on' { if (& $isUnset 'display_mode') { $edits.display_mode = 'borderless'; $environment.LARP_DISPLAY_MODE = 'borderless' }; [void]$notes.Add('fullscreen = on → fenêtre sans bordure plein écran') }
        'off' { if (& $isUnset 'display_mode') { $edits.display_mode = 'windowed'; $environment.LARP_DISPLAY_MODE = 'windowed' }; [void]$notes.Add('fullscreen = off → fenêtré') }
    }
    if ([string]$Ini.memory_saver -in @('on','auto')) { [void]$notes.Add('memory_saver : pas d''équivalent dans Nebula Engine Beta, qui rend la VRAM plus tôt quand elle dépasse le budget et garde moins de pages sous 16 Go de RAM. Pour la VRAM, utilise la réserve VRAM / le garde-fou 8 Go de Nebula.') }
    if ([string]$Ini.prompts -notin @('','default')) { [void]$notes.Add('prompts : Nebula Engine garde les icônes de boutons du jeu; ligne mise en commentaire.') }
    return [pscustomobject]@{ Edits=$edits; Environment=$environment; Rt=$rt; Notes=$notes; Needed=[bool]($edits.Count -gt 0 -or $null -ne $rt -or @($script:VodkaObsoleteKeys | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$Ini[$_]) -and [string]$Ini[$_] -ne 'default' }).Count -gt 0) }
}

# Writes the conversion into settings.ini (after a copy of the file) and the launch config.
function Convert-LegacyVodkaSettings {
    if ((Get-GameProcess).Count -gt 0) { Message 'Le jeu tourne encore. Termine ta session avant de convertir.' 'Session en cours' 'Warning'; return }
    $plan = Get-LegacyConversion (Read-Ini $script:SettingsPath)
    New-Item -ItemType Directory -Path $script:ConfigBackupPath -Force | Out-Null
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    if (Test-Path -LiteralPath $script:SettingsPath) { Copy-Item -LiteralPath $script:SettingsPath -Destination (Join-Path $script:ConfigBackupPath "settings-avant-conversion-$stamp.ini") }
    $values = @{}; foreach ($key in $plan.Edits.Keys) { $values[$key] = [string]$plan.Edits[$key] }
    Write-PictureIni $values
    if ($null -ne $plan.Rt) {
        Copy-Item -LiteralPath $script:ConfigPath -Destination (Join-Path $script:ConfigBackupPath "launcher-config-avant-conversion-$stamp.json")
        $script:Config.launch.rt = $plan.Rt; Save-Json $script:ConfigPath $script:Config
    }
    $script:Ini = Read-Ini $script:SettingsPath
    Message ('Conversion faite (copie : config-backups\settings-avant-conversion-' + $stamp + '.ini).' + [Environment]::NewLine + '• ' + ($plan.Notes -join ([Environment]::NewLine + '• '))) 'Réglages convertis' 'Information'
    Set-Page 'home'
}

# The bound compute shaders of the engine 0.7.6 whose binding files are missing (see $script:VodkaBoundShaders).
function Get-ShaderReplaceHealth {
    $dir = Join-Path $script:CoreRoot 'shader-replace'
    $missing = New-Object 'System.Collections.Generic.List[string]'
    $version = [version]'0.0.0'; [void][version]::TryParse([string]$script:VodkaVersion,[ref]$version)
    if ($version -ge [version]'0.7.2' -and (Test-Path -LiteralPath $dir)) {
        foreach ($hash in $script:VodkaBoundShaders) {
            if (-not (Test-Path -LiteralPath (Join-Path $dir "$hash.compute.dxil"))) { continue }
            foreach ($ext in $script:VodkaBindingExtensions) { $name = "$hash.compute.$ext"; if (-not (Test-Path -LiteralPath (Join-Path $dir $name))) { [void]$missing.Add($name) } }
        }
    }
    return [pscustomobject]@{ Directory=$dir; Missing=$missing; Version=$version }
}

# Restores missing shader-replace files from the engine copy kept on this PC. Nothing is downloaded.
# Nothing already present is replaced.
function Repair-ShaderReplace {
    $health = Get-ShaderReplaceHealth
    if ($health.Missing.Count -eq 0) { Message 'Les shaders optimisés de Nebula Engine sont complets.' 'Shaders' 'Information'; return }
    try {
        # Only from the copy kept with the engine in use: another engine's files are not the same.
        $active = @(Get-EngineChoices | Where-Object Active)[0]; $added = 0
        if ($null -ne $active) {
            foreach ($name in $health.Missing) {
                $source = Join-Path $active.Folder (Join-Path 'shader-replace' $name); $target = Join-Path $health.Directory $name
                if ((Test-Path -LiteralPath $source -PathType Leaf) -and -not (Test-Path -LiteralPath $target)) { Copy-Item -LiteralPath $source -Destination $target -ErrorAction Stop; $added++ }
            }
        }
        Write-NebulaLog ("Shaders Nebula réparés : $added fichier(s) sur " + $health.Missing.Count + ' depuis la copie locale du moteur.')
        if ($added -eq 0) { Message 'La copie locale de ce moteur ne contient pas les fichiers manquants. Rien n''a été changé.' 'Shaders' 'Warning' }
        else { Message ("$added fichier(s) remis depuis la copie du moteur gardée sur ton PC.") 'Shaders réparés' 'Information' }
    } catch { Message ('Réparation impossible : ' + $_.Exception.Message) 'Shaders' 'Error' }
}

# the engine's F9 / F10 / pipeline banner take the launcher palette from LARP_OVERLAY_THEME (preset;token=#hex).
function Get-OverlayThemeEnv {
    # Ember theme: the engine's own "ember" preset (launcher/src/theme.css), so F9 / F10 match the launcher.
    if ($script:UiTheme -eq 'ember') { return 'ember;bg=#0C0B0A;bg-elevated=#141210;surface=#1C1917;surface-hover=#26221F;border=#2A2522;border-strong=#433B35;fg=#F5F2EE;fg-muted=#A89F96;fg-subtle=#736A62;accent=#F97316;accent-fg=#140900;ok=#4ADE80;warn=#FBBF24;danger=#F87171' }
    return 'nebula;bg=#090713;bg-elevated=#110C20;surface=#1B1430;surface-hover=#291E45;border=#30234D;border-strong=#574080;fg=#F7F2FF;fg-muted=#C0B3D8;fg-subtle=#8979A6;accent=#A879FF;accent-fg=#130A22;ok=#55E6C1;warn=#FFC36E;danger=#FF6E91'
}

# TrueKeys needs WM_INPUT on the game window: the the engine 0.7.6 launcher sets LARP_MOUSE_RAW_THREAD=0 when
# truekeys.ini is there and the FidelityFX loader differs from its backup (process/environment.rs).
function Test-TrueKeysInstalled([string]$GameDir) {
    if ([string]::IsNullOrWhiteSpace($GameDir) -or -not (Test-Path -LiteralPath (Join-Path $GameDir 'truekeys.ini'))) { return $false }
    $original = Join-Path $GameDir 'amd_fidelityfx_loader_xbox_original.dll'; $active = Join-Path $GameDir 'amd_fidelityfx_loader_xbox.dll'
    if (-not (Test-Path -LiteralPath $original) -or -not (Test-Path -LiteralPath $active)) { return $false }
    try { return ((Get-FileHash -LiteralPath $original).Hash -ne (Get-FileHash -LiteralPath $active).Hash) } catch { return $false }
}

# The values of the current settings file that the engine 0.7.6 ignores: unknown keys and invalid values.
function Get-InvalidVodkaSettings {
    $problems = New-Object 'System.Collections.Generic.List[string]'
    foreach ($key in @($script:Ini.Keys | Sort-Object)) {
        $value = [string]$script:Ini[$key]
        if ($script:VodkaObsoleteKeys -contains $key) { if ($value -ne 'default') { [void]$problems.Add("$key = $value (clé inconnue de Nebula Engine : Nebula la convertit)") }; continue }
        if (-not ($script:VodkaPictureKeys.Contains($key) -or $script:VodkaUntestedKeys.Contains($key))) { continue }
        if (-not (Test-VodkaValue $key $value)) { [void]$problems.Add("$key = $value (valeur refusée par Nebula Engine : Nebula la remplace)") }
    }
    return ,$problems
}

function Read-VodkaConfig {
    New-Item -ItemType Directory -Path $script:AppDataPath -Force | Out-Null
    $sourceConfig = if (Test-Path -LiteralPath $script:ConfigPath) { $script:ConfigPath } elseif (Test-Path -LiteralPath $script:LegacyConfigPath) { $script:LegacyConfigPath } else { $null }
    $script:ConfigIsNewInstall = -not [bool]$sourceConfig
    if ($sourceConfig) {
        try { $script:Config = Get-Content -LiteralPath $sourceConfig -Raw | ConvertFrom-Json }
        catch {
            $script:Config = $null
            $script:ConfigLoadWarning = $_.Exception.Message
            if ($sourceConfig -eq $script:ConfigPath) {
                $corruptDir = Join-Path $script:AppDataPath 'config-backups'
                New-Item -ItemType Directory -Path $corruptDir -Force | Out-Null
                Copy-Item -LiteralPath $sourceConfig -Destination (Join-Path $corruptDir ('runtime-config-corrupt-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.json'))
            }
        }
    } else { $script:Config = $null }

    if ($null -eq $script:Config) {
        $gameDir = Select-GameDirectory
        $dataDir = Join-Path $script:AppDataPath 'game-data'
        $script:Config = [pscustomobject]@{
            paths = [pscustomobject]@{ gameDir=$gameDir; dataDir=$dataDir; cacheDir=(Join-Path $script:AppDataPath 'cache'); bindings=(Join-Path $dataDir 'bindings.ini'); larpExe=(Get-EngineFile $script:RuntimeRoot) }
        launch = [pscustomobject]@{ console='series-s'; resolution='default'; subrenderWorkers=5; asyncCompute=$false; lazyPipelines=$false; shaderPrepMode='balanced'; vsync=$false; allowTearing=$true; perfOverlay=$true; perfOverlayMode='medium'; autoMinimize=$true; ultrawide=$false; weatherFix=$false; skipIntro=$false; useMfgUnlocker=$false; dlssPreset='default'; rt='hardware' }
        }
    }
    if ($null -eq $script:Config.paths) { $script:Config | Add-Member -NotePropertyName paths -NotePropertyValue ([pscustomobject]@{}) -Force }
    if ($null -eq $script:Config.launch) { $script:Config | Add-Member -NotePropertyName launch -NotePropertyValue ([pscustomobject]@{}) -Force }
    $gameDir = [string]$script:Config.paths.gameDir
    if ([string]::IsNullOrWhiteSpace($gameDir) -or -not (Test-Path -LiteralPath (Join-Path $gameDir 'game_scarlett_master.exe'))) {
        $gameDir = Select-GameDirectory
        $script:Config.paths | Add-Member -NotePropertyName gameDir -NotePropertyValue $gameDir -Force
    }
    $dataDir = [string]$script:Config.paths.dataDir
    if ([string]::IsNullOrWhiteSpace($dataDir)) { $dataDir = Join-Path $script:AppDataPath 'game-data'; $script:Config.paths | Add-Member -NotePropertyName dataDir -NotePropertyValue $dataDir -Force }
    if ([string]::IsNullOrWhiteSpace([string]$script:Config.paths.cacheDir)) { $script:Config.paths | Add-Member -NotePropertyName cacheDir -NotePropertyValue (Join-Path $script:AppDataPath 'cache') -Force }
    if ([string]::IsNullOrWhiteSpace([string]$script:Config.paths.bindings)) { $script:Config.paths | Add-Member -NotePropertyName bindings -NotePropertyValue (Join-Path $dataDir 'bindings.ini') -Force }
    $launchDefaults = [ordered]@{ fastSim=$false; fpsCounter=$true; mfgMultiplier='auto'; nrLook='nvidia'; weatherMode='fix'; anisotropy='auto'; groundSharp='off'; shaderMath='fast'; console='series-s'; resolution='default'; subrenderWorkers=5; asyncCompute=$false; lazyPipelines=$false; shaderPrepMode='balanced'; vsync=$false; allowTearing=$true; perfOverlay=$true; perfOverlayMode='medium'; autoMinimize=$true; ultrawide=$false; weatherFix=$false; skipIntro=$false; useMfgUnlocker=$false; dlssPreset='default'; rt='hardware'; engineRender='classic'; gamePriority='normal'; mipBias='default'; vramReserveMb=0; dsInput='auto'; recordPriority=$false; textureAtCache=$false; adaptiveMipLimits=$false; dstoragePriorityMatch=$false; instanceListGuard=$false; reflectionStripeFix=$false; gpuTimes=$false; parachuteGuard=$false; gpuCrashDiagnostics=$false; batchDetile=$false; scopedBarriers=$false; rainFix=$false; heapDirect=$false; framePacing=$false }
    foreach ($entry in $launchDefaults.GetEnumerator()) { if ($null -eq $script:Config.launch.PSObject.Properties[$entry.Key]) { $script:Config.launch | Add-Member -NotePropertyName $entry.Key -NotePropertyValue $entry.Value -Force } }
    if ([string]$script:Config.launch.dlssPreset -match '^[a-z]$') { $script:Config.launch.dlssPreset = ([string]$script:Config.launch.dlssPreset).ToUpperInvariant() }

    $script:CorePath = [string]$script:Config.paths.larpExe
    if ([string]::IsNullOrWhiteSpace($script:CorePath)) { $script:CorePath = Get-EngineFile $script:RuntimeRoot }
    if (-not (Test-Path -LiteralPath $script:CorePath -PathType Leaf)) {
        $kept = Install-NebulaRuntime
        # No engine on this PC: Nebula opens all the same, says so, and lets the player point to theirs.
        if ($kept) { $script:CorePath = $kept; $script:Config.paths | Add-Member -NotePropertyName larpExe -NotePropertyValue $kept -Force }
    }
    $script:ConfigPath = Join-Path $script:AppDataPath 'runtime-config.json'
    Save-Json $script:ConfigPath $script:Config
    $script:CoreRoot = Split-Path -Parent $script:CorePath
    $script:ModsRoot = Join-Path $script:CoreRoot 'mods'
    $script:GameExe = Join-Path ([string]$script:Config.paths.gameDir) 'game_scarlett_master.exe'
    $script:SettingsPath = Join-Path $script:Config.paths.dataDir '7952987A\settings.ini'
    $script:SaveRoot = Join-Path $script:Config.paths.dataDir '7952987A\saves'
    $script:Ini = Read-Ini $script:SettingsPath
    if ([string]$script:Config.launch.rt -notin @('hardware','off')) { $script:Config.launch.rt = 'hardware' }
    if ([string]$script:Config.launch.gamePriority -notin @('normal','abovenormal','high')) { $script:Config.launch.gamePriority = 'normal' }
    # mipBias may also hold a number written by the official the engine launcher (same field name): keep it.
    $mipNumber = 0.0
    $mipText = [string]$script:Config.launch.mipBias
    if ([string]::IsNullOrWhiteSpace($mipText)) { $script:Config.launch.mipBias = 'default' }
    elseif ($mipText -notin @('default','auto','auto-soft','0') -and -not [double]::TryParse($mipText,[Globalization.NumberStyles]::Float,[Globalization.CultureInfo]::InvariantCulture,[ref]$mipNumber)) { $script:Config.launch.mipBias = 'default' }
    if ([int]$script:Config.launch.vramReserveMb -notin @(0,1024,1536,2048)) { $script:Config.launch.vramReserveMb = 0 }
    # The engine's old launcher keeps its own data folder (settings.ini and saves). When it differs from
    # Nebula's, the game reads different settings and saves depending on the launcher used.
    $script:VodkaLauncherDataDir = $null
    if (Test-Path -LiteralPath $script:LegacyConfigPath) {
        try {
            $legacy = Get-Content -LiteralPath $script:LegacyConfigPath -Raw | ConvertFrom-Json
            $legacyData = [string]$legacy.paths.dataDir
            if (-not [string]::IsNullOrWhiteSpace($legacyData) -and (Test-Path -LiteralPath $legacyData -PathType Container)) { $script:VodkaLauncherDataDir = $legacyData }
        } catch { }
    }
    $script:DataDirDiverges = [bool]($script:VodkaLauncherDataDir -and ([IO.Path]::GetFullPath($script:VodkaLauncherDataDir).TrimEnd('\') -ine [IO.Path]::GetFullPath([string]$script:Config.paths.dataDir).TrimEnd('\')))
    $script:LocalSettings = [pscustomobject]@{modsEnabled=$true; modsDirectory=''}
    if(Test-Path -LiteralPath $script:LocalConfigPath) {
        try { $script:LocalSettings = Get-Content -LiteralPath $script:LocalConfigPath -Raw | ConvertFrom-Json } catch { }
    }
}

# Looks for game_scarlett_master.exe where people usually put the game: the official the engine launcher's
# own setting first, then Desktop, Downloads, Documents, Games folders and each fixed drive (2 levels).
function Find-GameDirectory {
    $exe = 'game_scarlett_master.exe'
    $candidates = New-Object 'System.Collections.Generic.List[string]'
    try { if (Test-Path -LiteralPath $script:LegacyConfigPath) { $g = [string](Get-Content -LiteralPath $script:LegacyConfigPath -Raw | ConvertFrom-Json).paths.gameDir; if ($g) { [void]$candidates.Add($g) } } } catch { }
    foreach ($candidate in $candidates) { if (Test-Path -LiteralPath (Join-Path $candidate $exe) -PathType Leaf) { return $candidate } }
    $roots = New-Object 'System.Collections.Generic.List[string]'
    foreach ($r in @([Environment]::GetFolderPath('Desktop'),(Join-Path $env:USERPROFILE 'Desktop'),(Join-Path $env:USERPROFILE 'OneDrive\Desktop'),(Join-Path $env:USERPROFILE 'Downloads'),[Environment]::GetFolderPath('MyDocuments'),(Join-Path $env:USERPROFILE 'Games'))) { if ($r -and (Test-Path -LiteralPath $r) -and -not $roots.Contains($r)) { [void]$roots.Add($r) } }
    try { foreach ($d in [IO.DriveInfo]::GetDrives()) { if ($d.DriveType -eq 'Fixed' -and $d.IsReady) { [void]$roots.Add($d.RootDirectory.FullName) } } } catch { }
    foreach ($root in $roots) {
        try {
            if (Test-Path -LiteralPath (Join-Path $root $exe) -PathType Leaf) { return $root }
            foreach ($a in [IO.Directory]::EnumerateDirectories($root)) {
                if ((Split-Path -Leaf $a) -match '^(Windows|Program Files.*|ProgramData|\$.*|System Volume Information|AppData)$') { continue }
                try {
                    if ([IO.File]::Exists((Join-Path $a $exe))) { return $a }
                    foreach ($b in [IO.Directory]::EnumerateDirectories($a)) { if ([IO.File]::Exists((Join-Path $b $exe))) { return $b } }
                } catch { }
            }
        } catch { }
    }
    return $null
}

function Select-GameDirectory {
    $found = Find-GameDirectory
    if ($found) { return $found }
    $dialog = New-Object System.Windows.Forms.FolderBrowserDialog
    $dialog.Description = 'Choisis le dossier de jeu contenant game_scarlett_master.exe. Nebula ne copie aucun fichier du jeu.'
    $dialog.ShowNewFolderButton = $false
    try {
        if ($dialog.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { throw 'Configuration annulée : choisis le dossier du jeu pour continuer.' }
        $selected = [string]$dialog.SelectedPath
        if (-not (Test-Path -LiteralPath (Join-Path $selected 'game_scarlett_master.exe') -PathType Leaf)) { throw 'Le dossier choisi ne contient pas game_scarlett_master.exe.' }
        return $selected
    } finally { $dialog.Dispose() }
}

function Get-FileSha256([string]$Path) {
    $stream = [System.IO.File]::OpenRead($Path)
    $algorithm = [System.Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($algorithm.ComputeHash($stream)).Replace('-','') }
    finally { $stream.Dispose(); $algorithm.Dispose() }
}

# The engine's file in a folder: NebulaEngine.exe if its package has that name, else vodka.exe. One installed keeps its name
# through updates: NVIDIA's driver knows its settings by that name, and writing them again takes an administrator.
function Get-EngineFile([string]$Folder) {
    foreach ($name in 'NebulaEngine.exe','vodka.exe') { $file = Join-Path $Folder $name; if (Test-Path -LiteralPath $file -PathType Leaf) { return $file } }
    return (Join-Path $Folder 'vodka.exe')
}

function Install-NebulaRuntime {
    # The engine is kept on this PC; it is downloaded only by its button (Start-EngineInstall). When the path in the
    # settings no longer leads to it, look for an engine Nebula already has, checked against its engine.json.
    foreach ($card in @(Get-ChildItem -Path (Join-Path $script:RuntimeRoot '*\engines\*\engine.json') -File -ErrorAction SilentlyContinue | Sort-Object @{Expression={ $_.Directory.Name -eq 'nebula-1.1' };Descending=$true},@{Expression='LastWriteTime';Descending=$true})) {
        try {
            $about = Get-Content -LiteralPath $card.FullName -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
            $kept = Get-EngineFile $card.DirectoryName
            if (-not (Test-Path -LiteralPath $kept -PathType Leaf) -or (Get-FileSha256 $kept) -ine [string]$about.sha256) { continue }
            $core = Join-Path (Split-Path -Parent (Split-Path -Parent $card.DirectoryName)) (Split-Path -Leaf $kept)
            if (-not (Test-Path -LiteralPath $core -PathType Leaf)) { Copy-Item -LiteralPath $kept -Destination $core -ErrorAction Stop }
            return [string]$core
        } catch { continue }
    }
    # Nebula Engine Beta itself, wherever it was put, is used at once. Any other program is only proposed: a file
    # with an engine's name can be anything, so the player decides.
    $script:FoundEngine = $null
    foreach ($exe in @(Find-EngineOnPc)) {
        try { if ((Get-FileSha256 $exe) -in $script:MainEngineSha256) { Write-NebulaLog ('Nebula Engine Beta trouvé : ' + $exe); return [string]$exe } } catch { continue }
        if (-not $script:FoundEngine) { $script:FoundEngine = [string]$exe }
    }
    Write-NebulaLog $(if ($script:FoundEngine) { 'Moteur trouvé, proposé au joueur : ' + $script:FoundEngine } else { 'Aucun moteur trouvé sur ce PC : Nebula s''ouvre sans moteur.' })
    return $null
}

$script:MainEngineName = 'Nebula Engine Beta'
# The published files, newest first, then 1.6 as it was kept on the PC it was made on.
$script:MainEngineSha256 = @('F62F82A540DBC843389232F7241EA1BE6F758AC507CBD88D2F4F330803822575','075297CEACA3887FD29547346E7EEF73371656B7BABC44CA26C8944906568AA7','025E45E32734FDF10F33288D5F99C38BB3EFEE92ED91041D52DA109968DDC418','BC6A1EF4DF0B099673E4683B208D48AFC19A3EE66DABDEB30F84B590F5B8324F','E08295CBC80A6913F8FCCE16B29310F526BA649689117C47A632EB216ABC2FC2','FF16F5D776DB65216634837E4393EEFA12C3D86DF9FC68DD63CF70262306EE77','AC65C032B3CDCBACDEE3A2CC38632054971EA16501BEACB39AE9A61A7FF4D906','5D1829B78103368620951353CF8C721659E41FDB1BFCDC1EE57ED80F43D05336','7BF80FA8B26AED747DE53B834D39E600C574E2CC0083E78A8EE581520E033A9F','B5E183CCB8464AD5032122DAA4F764005FCBEED386E035A13481F93A88EE6839','81AF61EE80D43798DD71E540EB0EBEAF0E0C36CFEB88FEB4B1CFBC1E0FE854F2','B34C854436EF6C2704803A214B2587AB05BC8B6ED0FAC2EF4A004B9D8B4A3775')
# What the « Installer le moteur » button gets: Nebula's own build with its licences and source changes, and the
# shader files of Tequila 0.8.1 (the engine it is made from) at their author's. Both are pinned by SHA-256.
$script:EnginePackage = [pscustomobject]@{
    Version='2.2.0'; Folder='nebula-engine-2.2.0'
    Url='https://github.com/nebulabeta/NebulaLauncher/releases/download/moteur-2.2.0/NebulaEngineBeta-2.2.0.zip'
    Sha='06EB414FA61CA0B33F6D56DFCB6922EB2F17065CED27D44244A8C985702AD74E'
    BaseUrl='https://github.com/recompdev/tequila/releases/download/v0.8.1/tequila-win64.zip'
    BaseSha='402421577603B721CE4E5A10E9F198088F7848BDD01B7F2A6C56E83843F5DB10'
    Card='{"name":"Nebula Engine Beta","version":"2.2.0","private":true,"note":"Version Beta, installée par Nebula.","sha256":"F62F82A540DBC843389232F7241EA1BE6F758AC507CBD88D2F4F330803822575","env":[{"name":"LARP_RT_COMPACT_PREBUILT","value":"0","rtx":[20,30,40]},{"name":"LARP_PRELUDE_UPLOADS","value":"0"}]}'
}
# 1.9.0 made every player's pipelines again at its first start: it was withdrawn, and its players are offered the version above.
$script:WithdrawnEngine = '1.9.0'
# Complete engine folders in the usual places (three levels deep, a few seconds at most).
function Find-EngineOnPc {
    $names = @('NebulaEngine.exe','vodka.exe','tequila.exe','larp.exe'); $watch = [Diagnostics.Stopwatch]::StartNew()
    $todo = New-Object 'System.Collections.Generic.Queue[object]'; $seen = @{}
    $roots = @([Environment]::GetFolderPath('Desktop'),(Join-Path $env:USERPROFILE 'Desktop'),(Join-Path $env:USERPROFILE 'Downloads'),[Environment]::GetFolderPath('MyDocuments'),$script:RuntimeRoot,(Join-Path $env:LOCALAPPDATA 'Programs'))
    if ($null -ne $script:Config -and $script:Config.paths.gameDir) { $roots += @([string]$script:Config.paths.gameDir,(Split-Path -Parent ([string]$script:Config.paths.gameDir))) }
    try { foreach ($d in [IO.DriveInfo]::GetDrives()) { if ($d.DriveType -eq 'Fixed' -and $d.IsReady) { $roots += $d.RootDirectory.FullName } } } catch { }
    foreach ($r in $roots) { if (-not [string]::IsNullOrWhiteSpace($r) -and [IO.Directory]::Exists($r)) { $todo.Enqueue(@($r,0)) } }
    while ($todo.Count -gt 0 -and $watch.ElapsedMilliseconds -lt 5000) {
        $item = $todo.Dequeue(); $folder = [string]$item[0]; $key = $folder.TrimEnd('\').ToLowerInvariant()
        if ($seen.ContainsKey($key)) { continue }; $seen[$key] = $true
        foreach ($n in $names) { $exe = Join-Path $folder $n; if ([IO.File]::Exists($exe) -and -not (Get-EngineFolderIssue $exe)) { $exe } }
        if ([int]$item[1] -ge 3) { continue }
        try { foreach ($sub in [IO.Directory]::EnumerateDirectories($folder)) { if ((Split-Path -Leaf $sub) -notmatch '^(Windows|Program Files.*|ProgramData|Users|\$.*|System Volume Information|AppData|node_modules|\..*|backup-.*)$') { $todo.Enqueue(@($sub,([int]$item[1] + 1))) } } } catch { }
    }
}

function Test-EnginePresent { return [bool](Test-Path -LiteralPath $script:CorePath -PathType Leaf) }

# What a folder needs to be an engine Nebula can start. Returns '' when it is complete, else what is missing.
function Get-EngineFolderIssue([string]$Exe) {
    if (-not (Test-Path -LiteralPath $Exe -PathType Leaf)) { return 'Ce fichier n''existe pas.' }
    if ((Split-Path -Leaf $Exe) -in @('game_scarlett_master.exe','NebulaLauncher.exe')) { return 'Ce fichier est le jeu ou le launcher, pas le moteur.' }
    $folder = Split-Path -Parent $Exe
    $missing = @(@('D3D12','shader-replace') | Where-Object { -not (Test-Path -LiteralPath (Join-Path $folder $_) -PathType Container) })
    if ($missing.Count -gt 0) { return 'Il manque à côté du moteur : ' + ($missing -join ', ') + '. Choisis le moteur dans son dossier complet, sans déplacer le fichier seul.' }
    return ''
}

# The player points to an engine already on this PC. Nothing is copied or downloaded.
function Select-EngineFile {
    $dialog = New-Object Microsoft.Win32.OpenFileDialog
    $dialog.Title = (Get-UiTranslation $('Choisis le programme du moteur, dans son dossier complet'))
    $dialog.Filter = 'Programme du moteur|NebulaEngine.exe;vodka.exe;tequila.exe;larp.exe'
    if (-not $dialog.ShowDialog($script:Window)) { return $false }
    return (Use-EngineFile $dialog.FileName)
}
function Use-EngineFile([string]$Exe) {
    $issue = Get-EngineFolderIssue $Exe
    if ($issue) { Message $issue 'Moteur' 'Warning'; return $false }
    $script:CorePath = $Exe; $script:FoundEngine = $null
    $script:Config.paths | Add-Member -NotePropertyName larpExe -NotePropertyValue $script:CorePath -Force
    Save-Json $script:ConfigPath $script:Config
    $script:CoreRoot = Split-Path -Parent $script:CorePath
    $script:ModsRoot = Join-Path $script:CoreRoot 'mods'
    $script:VodkaVersion = Get-VodkaVersion
    Write-NebulaLog ('Moteur choisi par le joueur : ' + $script:CorePath)
    try { [void](Update-DirectCopy) } catch { Write-NebulaLog ('Exe du jeu non mis à jour : ' + $_.Exception.Message) }
    Set-Page 'home'
    try { Initialize-LauncherState } catch { Write-NebulaLog ('État du launcher non affiché : ' + $_.Exception.Message) }
    return $true
}
# Runs away from the window and tells its progress through $State. Everything is made in a « .partial » folder that
# takes its final name at the very end: a cut connection never leaves half an engine behind.
$script:EngineInstallWork = {
    param($State,$Package,$Root,$Components,$UpdateCore,$UpdateOwn)
    $ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
    $part = Join-Path $Root ($Package.Folder + '-' + [guid]::NewGuid().ToString('N').Substring(0,8) + '.partial')
    function Save-Checked([string]$Url,[string]$To,[string]$Sha) {
        $request = [Net.HttpWebRequest]::Create($Url); $request.UserAgent = 'NebulaLauncher'; $request.Timeout = 30000; $request.ReadWriteTimeout = 60000
        $answer = $request.GetResponse(); $in = $null; $out = $null
        try {
            $total = [double]$answer.ContentLength; $in = $answer.GetResponseStream(); $out = [IO.File]::Create($To); $buffer = New-Object byte[] 131072; $done = 0.0
            while (($n = $in.Read($buffer,0,$buffer.Length)) -gt 0) { $out.Write($buffer,0,$n); $done += $n; if ($total -gt 0) { $State.Percent = [int](100 * $done / $total) } }
        } finally { if ($out) { $out.Dispose() }; if ($in) { $in.Dispose() }; $answer.Dispose() }
        if ((Get-FileHash -LiteralPath $To -Algorithm SHA256).Hash -ne $Sha) { throw 'un fichier reçu n''est pas celui attendu (empreinte différente)' }
    }
    function Expand-Checked([string]$Zip,[string]$To,[string]$Only,[bool]$KeepThere = $false) {
        $base = [IO.Path]::GetFullPath($To).TrimEnd('\') + '\'; $archive = [IO.Compression.ZipFile]::OpenRead($Zip)
        try {
            foreach ($entry in $archive.Entries) {
                if ($entry.FullName -notmatch $Only -or -not $entry.Name) { continue }
                $file = [IO.Path]::GetFullPath([IO.Path]::Combine($To,$entry.FullName.Replace('/','\')))
                if (-not $file.StartsWith($base,[StringComparison]::OrdinalIgnoreCase)) { throw 'une archive contient un chemin interdit' }
                if ($KeepThere -and [IO.File]::Exists($file)) { continue }
                [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($file)); [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$file,$true)
            }
        } finally { $archive.Dispose() }
    }
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        Add-Type -AssemblyName System.IO.Compression,System.IO.Compression.FileSystem
        [void][IO.Directory]::CreateDirectory($Root)
        foreach ($old in [IO.Directory]::GetDirectories($Root,($Package.Folder + '-*.partial'))) { try { [IO.Directory]::Delete($old,$true) } catch { } }
        $drive = New-Object IO.DriveInfo ([IO.Path]::GetPathRoot([IO.Path]::GetFullPath($Root)))
        if ($drive.AvailableFreeSpace -lt 2GB) { throw 'il faut au moins 2 Go libres sur le disque' }
        [void][IO.Directory]::CreateDirectory($part); $zip = Join-Path $part 'telechargement.zip'; $steps = $(if ($UpdateCore) { 1 } else { 2 + $Components.Count })
        $State.Step = 'Étape 1 sur ' + $steps + ' : Nebula Engine Beta'; $State.Percent = 0
        Save-Checked $Package.Url $zip $Package.Sha
        $own = Join-Path $part 'engines\nebula-1.1'; Expand-Checked $zip $own '.'
        $program = 'NebulaEngine.exe'; if (-not [IO.File]::Exists((Join-Path $own $program))) { $program = 'vodka.exe' }
        # Where this program comes from, for the tools that recognise builds.
        $build = Join-Path $own 'BUILD.txt'
        if (-not [IO.File]::Exists($build)) { [IO.File]::WriteAllText($build,(@(('Nebula Engine ' + $Package.Version),'Source: https://github.com/nebulabeta/NebulaLauncher',('Tag: moteur-' + $Package.Version),'Based on: Tequila 1.1.0 by recompdev (GPL-3.0-or-later)',('SHA-256: ' + ($Package.Card | ConvertFrom-Json).sha256)) -join "`r`n") + "`r`n",(New-Object Text.UTF8Encoding $false)) }
        if ($UpdateCore) {
            # The same engine, one version up: its shader files, components, mods and caches do not change. The file it
            # replaces waits in the temporary folder: it comes back if anything goes wrong, and goes once the new one is in place.
            $fresh = Join-Path $own $program; $ownExe = Join-Path $UpdateOwn 'NebulaEngine.exe'; if (-not [IO.File]::Exists($ownExe)) { $ownExe = Join-Path $UpdateOwn 'vodka.exe' }; $exeName = [IO.Path]::GetFileName($ownExe); $about = [IO.File]::ReadAllText((Join-Path $UpdateOwn 'engine.json')) | ConvertFrom-Json; $new = $Package.Card | ConvertFrom-Json
            if ((Get-FileHash -LiteralPath $fresh -Algorithm SHA256).Hash -ne $new.sha256) { throw 'le nouveau moteur n''est pas celui attendu' }
            $keep = Join-Path $part 'avant'; [void][IO.Directory]::CreateDirectory($keep)
            foreach ($f in $exeName,'engine.json') { [IO.File]::Copy((Join-Path $UpdateOwn $f),(Join-Path $keep $f),$true) }
            # Shader files that changed with this version (few: the package carries only those).
            $freshShaders = Join-Path $own 'shader-replace'; $ownShaders = Join-Path $UpdateOwn 'shader-replace'; $keepShaders = Join-Path $keep 'shader-replace'; $shaderNames = @()
            if ([IO.Directory]::Exists($freshShaders) -and [IO.Directory]::Exists($ownShaders)) { $shaderNames = @([IO.Directory]::GetFiles($freshShaders) | ForEach-Object { [IO.Path]::GetFileName($_) }) }
            if ($shaderNames.Count -gt 0) { [void][IO.Directory]::CreateDirectory($keepShaders); foreach ($f in $shaderNames) { if ([IO.File]::Exists((Join-Path $ownShaders $f))) { [IO.File]::Copy((Join-Path $ownShaders $f),(Join-Path $keepShaders $f),$true) } } }
            foreach ($f in 'version','sha256','note') { $about | Add-Member -NotePropertyName $f -NotePropertyValue $new.$f -Force }
            # The new version's switches, then those only this PC had.
            $names = @($new.env | ForEach-Object { $_.name })
            $about | Add-Member -NotePropertyName env -NotePropertyValue @(@($new.env) + @($about.env | Where-Object { $null -ne $_ -and $names -notcontains $_.name })) -Force
            try {
                foreach ($f in $shaderNames) { [IO.File]::Copy((Join-Path $freshShaders $f),(Join-Path $ownShaders $f),$true) }
                foreach ($exe in $ownExe,$UpdateCore) {
                    $folder = [IO.Path]::GetDirectoryName($exe); [IO.File]::Copy($fresh,($exe + '.next'),$true); [IO.File]::Replace(($exe + '.next'),$exe,[NullString]::Value)
                    foreach ($f in 'LICENSE','ATTRIBUTION.md','CHANGELOG.md','SOURCE.md','BUILD.txt') { [IO.File]::Copy((Join-Path $own $f),(Join-Path $folder $f),$true) }
                    $terms = Join-Path $own 'licenses\D3D12-LICENSE.txt'
                    if ([IO.File]::Exists($terms)) { [void][IO.Directory]::CreateDirectory((Join-Path $folder 'licenses')); [IO.File]::Copy($terms,(Join-Path $folder 'licenses\D3D12-LICENSE.txt'),$true) }
                }
                [IO.File]::WriteAllText((Join-Path $UpdateOwn 'engine.json'),($about | ConvertTo-Json -Depth 6),(New-Object Text.UTF8Encoding $false))
            } catch {
                foreach ($exe in $ownExe,$UpdateCore) { try { [IO.File]::Copy((Join-Path $keep $exeName),$exe,$true) } catch { } }
                foreach ($f in $shaderNames) { try { if ([IO.File]::Exists((Join-Path $keepShaders $f))) { [IO.File]::Copy((Join-Path $keepShaders $f),(Join-Path $ownShaders $f),$true) } } catch { } }
                throw
            }
            [IO.Directory]::Delete($part,$true); $State.Exe = $UpdateCore; return
        }
        $State.Step = 'Étape 2 sur ' + $steps + ' : shaders du moteur'; $State.Percent = 0
        Save-Checked $Package.BaseUrl $zip $Package.BaseSha
        Expand-Checked $zip $part '^(shader-replace|scripts|licenses)/'; Expand-Checked $zip $own '^shader-replace/' $true # what our package brought is newer
        [IO.File]::Delete($zip)
        foreach ($f in $program,'LICENSE','ATTRIBUTION.md','CHANGELOG.md','SOURCE.md','BUILD.txt') { [IO.File]::Copy((Join-Path $own $f),(Join-Path $part $f)) }
        [IO.File]::WriteAllText((Join-Path $own 'engine.json'),$Package.Card,(New-Object Text.UTF8Encoding $false))
        # NVIDIA, AMD, Intel, Microsoft and SDL files come from their publishers, through the engine's own script.
        $script = [scriptblock]::Create([IO.File]::ReadAllText((Join-Path $part 'scripts\get-runtimes.ps1'))); $missed = @(); $at = 2
        foreach ($c in $Components) {
            $at++; $State.Step = 'Étape ' + $at + ' sur ' + $steps + ' : ' + $c.Label; $State.Percent = -1
            try { $null = & $script -Destination $part -Components $c.Id 6>&1 }
            catch { if ($c.Id -eq 'D3D12') { throw }; $missed += $c.Label; $State.Log += ($c.Label + ' : ' + $_.Exception.Message + ' ') }
        }
        $target = Join-Path $Root $Package.Folder
        if ([IO.Directory]::Exists($target)) { $target += '-' + (Get-Date -Format 'yyyyMMdd-HHmmss') }
        [IO.Directory]::Move($part,$target)
        $State.Missed = $missed; $State.Exe = Join-Path $target $program
    } catch {
        $State.Error = $_.Exception.GetBaseException().Message
        try { if ([IO.Directory]::Exists($part)) { [IO.Directory]::Delete($part,$true) } } catch { }
    }
}

# The engine in use when a newer Nebula Engine Beta exists for it, or when it was withdrawn, else nothing.
function Get-EngineUpdate {
    if (-not (Test-EnginePresent)) { return $null }
    $item = Get-Item -LiteralPath $script:CorePath; $key = [string]$script:CorePath + '|' + $item.Length + '|' + $item.LastWriteTimeUtc.Ticks
    if ($null -eq $script:EngineUpdateCache -or $script:EngineUpdateCache.Key -ne $key) {
        $old = $null; $active = @(Get-EngineChoices | Where-Object Active)[0]; $have = $null
        if ($null -ne $active -and $active.Name -eq $script:MainEngineName -and [version]::TryParse($active.Version,[ref]$have) -and ($have -lt [version]$script:EnginePackage.Version -or $active.Version -eq $script:WithdrawnEngine)) { $old = $active }
        $script:EngineUpdateCache = @{ Key=$key; Engine=$old }
    }
    return $script:EngineUpdateCache.Engine
}

# What updates of Nebula left behind: the launcher, engines and Zenix files they replaced. Nothing else is touched: no
# save, setting, mod in use or shader cache. An earlier engine goes only once the newest one is in place, whole.
function Remove-OldVersions([string]$Launcher=[Diagnostics.Process]::GetCurrentProcess().MainModule.FileName) {
    $freed = [long]0; $files = @(); $folders = @()
    if ((Split-Path -Leaf $Launcher) -like '*Nebula*.exe') { $files += $Launcher + '.previous' }
    try {
        $active = @(Get-EngineChoices | Where-Object Active)[0]
        if ($null -ne $active -and $active.Name -eq $script:MainEngineName -and $active.Version -eq $script:EnginePackage.Version -and [IO.Directory]::GetDirectories($active.Folder,'precedent-*').Count -gt 0 -and (Get-FileSha256 $script:CorePath) -eq $script:MainEngineSha256[0]) {
            foreach ($d in Get-ChildItem -LiteralPath $active.Folder -Directory -Filter 'precedent-*' -ErrorAction SilentlyContinue) {
                if ($d.Name -match '^precedent-[0-9.]+$' -and (Test-Path -LiteralPath (Join-Path $d.FullName 'engine.json') -PathType Leaf)) { $folders += $d.FullName }
            }
        }
        foreach ($d in Get-ChildItem -LiteralPath (Join-Path $script:CoreRoot 'Nebula-Zenix-backups') -Directory -ErrorAction SilentlyContinue) {
            # Copies of a player's own translations stay (data\locales): they weigh nothing and cannot be downloaded again.
            if ($d.Name -match '^\d{8}-\d{6}$') { foreach ($f in 'Zenix.asi','ViceHook.dll') { $files += Join-Path $d.FullName $f } }
        }
    } catch { }
    foreach ($f in $files) { try { if ([IO.File]::Exists($f)) { $n = ([IO.FileInfo]$f).Length; [IO.File]::Delete($f); $freed += $n } } catch { } }
    foreach ($d in $folders) { try { $n = [long](Get-ChildItem -LiteralPath $d -Recurse -File -Force | Measure-Object Length -Sum).Sum; [IO.Directory]::Delete($d,$true); $freed += $n } catch { } }
    if ($freed -gt 0) { Write-NebulaLog ('Anciennes versions supprimées : ' + [Math]::Round($freed / 1MB) + ' Mo libérés') }
    return $freed
}

function Start-EngineInstall([switch]$Update) {
    if ($null -ne $script:EngineJob) { return }
    $core = $null; $ownFolder = $null
    if ($Update) {
        $old = Get-EngineUpdate; if ($null -eq $old) { return }
        if (@(Get-GameProcess).Count -gt 0) { Message 'Ferme le jeu avant de mettre le moteur à jour.' 'Moteur' 'Warning'; return }
        $core = [string]$script:CorePath; $ownFolder = [string]$old.Folder
    }
    $script:EngineJobUpdates = [bool]$Update
    $wanted = @($script:VodkaComponents | Where-Object { Test-RuntimeWanted $_.For } | Select-Object Id,Label)
    $state = [hashtable]::Synchronized(@{ Step='Préparation'; Percent=-1; Exe=''; Error=''; Missed=@(); Log='' })
    $ps = [PowerShell]::Create(); [void]$ps.AddScript($script:EngineInstallWork.ToString()).AddArgument($state).AddArgument($script:EnginePackage).AddArgument($script:RuntimeRoot).AddArgument($wanted).AddArgument($core).AddArgument($ownFolder)
    $script:EngineInstallError = ''; $script:EngineJob = [pscustomobject]@{ Shell=$ps; State=$state; Run=$ps.BeginInvoke() }
    Write-NebulaLog $(if ($Update) { 'Mise à jour de Nebula Engine Beta commencée.' } else { 'Installation de Nebula Engine Beta commencée.' })
    $script:EngineTimer = New-Object System.Windows.Threading.DispatcherTimer; $script:EngineTimer.Interval = [TimeSpan]::FromMilliseconds(400)
    $script:EngineTimer.Add_Tick({ try { Update-EngineInstall } catch { Write-NebulaLog ('Installation du moteur : ' + $_.Exception.Message) } })
    $script:EngineTimer.Start()
    if ($script:CurrentPage -notin @('home','engines')) { Set-Page 'home' } else { Set-Page $script:CurrentPage }
}

function Update-EngineInstall {
    $job = $script:EngineJob; if ($null -eq $job) { return }
    if (-not $job.Run.IsCompleted) { Show-EngineProgress; return }
    $script:EngineTimer.Stop(); $script:EngineJob = $null; $state = $job.State
    try { [void]$job.Shell.EndInvoke($job.Run) } catch { if (-not $state.Error) { $state.Error = $_.Exception.Message } } finally { $job.Shell.Dispose() }
    if ($state.Log) { Write-NebulaLog ('Composants non installés : ' + $state.Log) }
    if ($state.Exe -and -not $state.Error) {
        $script:RuntimeStatusCache = @{}; $script:EngineUpdateCache = $null; $script:EngineTextCache = $null
        if (Use-EngineFile $state.Exe) {
            $null = Remove-OldVersions
            $more = $(if (@($state.Missed).Count -gt 0) { [Environment]::NewLine + 'Non installé : ' + (@($state.Missed) -join ', ') + '. Tu peux réessayer depuis la page Outils.' } else { '' })
            Message ($(if ($script:EngineJobUpdates) { 'Nebula Engine Beta est à jour (version ' + $script:EnginePackage.Version + '). Tes mods, tes réglages et tes shaders sont gardés.' } else { 'Nebula Engine Beta est installé. Tu peux jouer.' }) + $more) 'Moteur' 'Information'
        }
        return
    }
    $script:EngineInstallError = $(if ($state.Error) { [string]$state.Error } else { 'installation interrompue' })
    Write-NebulaLog ('Installation du moteur impossible : ' + $script:EngineInstallError)
    if ($script:CurrentPage -in @('home','engines')) { Set-Page $script:CurrentPage }
}

function Show-EngineProgress {
    if ($null -eq $script:EngineJob -or $null -eq $script:EngineLine) { return }
    $p = [int]$script:EngineJob.State.Percent
    $script:EngineLine.Text = (Get-UiTranslation $([string]$script:EngineJob.State.Step + $(if ($p -ge 0) { ' (' + $p + ' %)' } else { '...' })))
    $script:EngineBar.IsIndeterminate = ($p -lt 0); if ($p -ge 0) { $script:EngineBar.Value = $p }
}

# « Jouer » or Zenix without an engine: one question, then the same installation.
function Request-EngineInstall([string]$Why) {
    if ($null -ne $script:EngineJob) { Message 'Le moteur est en cours d''installation. Attends la fin, puis réessaie.' 'Moteur' 'Information'; return }
    $answer = [System.Windows.MessageBox]::Show($script:Window,(Get-UiTranslation $(($Why + [Environment]::NewLine + 'Installer Nebula Engine Beta maintenant ?'))),(Get-UiTranslation $('Il manque le moteur')),[System.Windows.MessageBoxButton]::YesNo,[System.Windows.MessageBoxImage]::Question)
    if ($answer -eq [System.Windows.MessageBoxResult]::Yes) { Start-EngineInstall }
}

# Whether the engine card has something to say: no engine, one being put in place, or a newer version.
function Test-EngineCard { return ((-not (Test-EnginePresent)) -or $null -ne $script:EngineJob -or (-not $script:EngineUpdateLater -and $null -ne (Get-EngineUpdate))) }
function New-EngineMissingCard {
    $script:EngineLine = $null; $script:EngineBar = $null; $busy = $null -ne $script:EngineJob; $newer = Test-EnginePresent; $back = $newer -and $null -ne (Get-EngineUpdate) -and (Get-EngineUpdate).Version -eq $script:WithdrawnEngine -and [version]$script:EnginePackage.Version -lt [version]$script:WithdrawnEngine
    $card=New-Object System.Windows.Controls.Border; $card.CornerRadius=[System.Windows.CornerRadius]::new(16); $card.Padding=[System.Windows.Thickness]::new(22,16,16,16); $card.BorderThickness=[System.Windows.Thickness]::new(1); $card.Margin=[System.Windows.Thickness]::new(0,10,0,0)
    $card.Background=$(if ($script:Liquid -and $script:Visuals) { [NebulaGlass]::Sheet() } else { [System.Windows.Media.SolidColorBrush]::new($(if ($script:Liquid) { [System.Windows.Media.Color]::FromArgb(244,58,30,122) } else { ThemeColor @(238,24,20,46) })) }); $card.BorderBrush=$(if ($script:Liquid -and $script:Visuals) { [NebulaGlass]::Rim() } else { [System.Windows.Media.SolidColorBrush]::new((ThemeColor @(150,139,108,255))) }); if ($script:Liquid) { $card.CornerRadius=[System.Windows.CornerRadius]::new(22) }
    $dock=New-Object System.Windows.Controls.DockPanel; $words=New-Object System.Windows.Controls.StackPanel; $words.VerticalAlignment='Center'
    if (-not $busy) {
        $row=New-Object System.Windows.Controls.StackPanel; $row.VerticalAlignment='Center'; $row.Margin=[System.Windows.Thickness]::new(18,0,0,0)
        $go=$(if ($newer) { Button $(if ($script:EngineInstallError) { 'Réessayer' } elseif ($back) { 'Revenir à la 1.8' } else { 'Mettre à jour' }) { Start-EngineInstall -Update } $true } else { Button $(if ($script:EngineInstallError) { 'Réessayer' } else { 'Installer' }) { Start-EngineInstall } $true }); $go.FontSize=15; $go.Margin=[System.Windows.Thickness]::new(0,0,0,8); $go.Padding=[System.Windows.Thickness]::new(34,11,34,11); $go.HorizontalAlignment='Stretch'; [void]$row.Children.Add($go)
        $mine=$(if ($newer) { Button 'Plus tard' { $script:EngineUpdateLater = $true; $script:EngineInstallError = ''; Set-Page $script:CurrentPage } } elseif ($script:FoundEngine) { Button 'Utiliser l''autre moteur' { [void](Use-EngineFile $script:FoundEngine) } } else { Button 'J''ai déjà un moteur' { [void](Select-EngineFile) } }); $mine.Margin=[System.Windows.Thickness]::new(0); $mine.Padding=[System.Windows.Thickness]::new(14,7,14,7); $mine.HorizontalAlignment='Stretch'; [void]$row.Children.Add($mine)
        [System.Windows.Controls.DockPanel]::SetDock($row,'Right'); [void]$dock.Children.Add($row)
    }
    [void]$words.Children.Add((Txt $(if ($busy) { $(if ($script:EngineJobUpdates) { 'Mise à jour de Nebula Engine Beta' } else { 'Installation de Nebula Engine Beta' }) } elseif ($script:EngineInstallError) { $(if ($newer) { 'Le moteur n''a pas pu être mis à jour.' } else { 'Le moteur n''a pas pu être installé.' }) } elseif ($back) { 'Reviens au moteur 1.8.0.' } elseif ($newer) { 'Nebula Engine Beta ' + $script:EnginePackage.Version + ' est disponible.' } else { 'Installe le moteur pour jouer.' }) 17 '#FFFFFF' 'SemiBold'))
    $say=$(if ($busy) { 'Préparation...' } elseif ($script:EngineInstallError) { 'Rien n''a été changé. Vérifie ta connexion, puis réessaie. Détail : ' + $script:EngineInstallError } elseif ($back) { 'Le moteur 1.9.0 est retiré : il refaisait tous les shaders au premier lancement. Tes mods, tes réglages et les shaders de ta 1.8 sont gardés.' } elseif ($newer) { 'Moins de plantages et une image plus propre. Tes mods, tes réglages et tes shaders sont gardés. L''ancienne version est supprimée pour ne pas prendre de place.' } else { 'Nebula Engine Beta n''est pas encore sur ce PC. Nebula télécharge tout, vérifie chaque fichier et le range. Le jeu n''est pas fourni.' })
    $line=Txt $say 13 '#D8E0E9'; $line.TextWrapping='Wrap'; $line.Margin=[System.Windows.Thickness]::new(0,4,0,0); [void]$words.Children.Add($line)
    if ($busy) {
        $bar=New-Object System.Windows.Controls.ProgressBar; $bar.Height=6; $bar.Maximum=100; $bar.BorderThickness=[System.Windows.Thickness]::new(0); $bar.Margin=[System.Windows.Thickness]::new(0,10,0,2)
        $bar.Background=[System.Windows.Media.SolidColorBrush]::new((ThemeColor @(60,255,255,255))); $bar.Foreground=[System.Windows.Media.SolidColorBrush]::new((ThemeColor @(255,139,108,255)))
        [void]$words.Children.Add($bar); $script:EngineLine=$line; $script:EngineBar=$bar; Show-EngineProgress
    } elseif ($script:FoundEngine -and -not $newer) {
        $f=Txt ('Un autre moteur est sur ce PC : ' + $script:FoundEngine + '. Utilise-le seulement si tu sais d''où il vient.') 12 '#A0ADBF'; $f.TextWrapping='Wrap'; $f.Margin=[System.Windows.Thickness]::new(0,6,0,0); [void]$words.Children.Add($f)
    }
    [void]$dock.Children.Add($words); $card.Child=$dock; return $card
}

function Ensure-XeMfgRuntime {
    param([string]$GpuName)
    $script:XeMfgStatus = 'XeMFG non requis pour le GPU détecté.'
    if ($GpuName -notmatch '(?i)RTX\s*(20|30|40|50)\d{2}') { return }
    if (-not (Test-EnginePresent)) { $script:XeMfgStatus = 'XeMFG : en attente du moteur.'; return }

    $sourceRoot = Join-Path $script:CoreRoot 'xess'
    $targetRoot = Join-Path $script:CoreRoot 'mfg\RTXMFG-XeSS'
    $files = @(
        [pscustomobject]@{ Name='libxess_fg.dll'; Entry='bin/libxess_fg.dll'; Hash='EC5E0C65E075570C6EDE72618BB666D0BE0C2E10B2EA9762C0FE8CB8E375AB27' },
        [pscustomobject]@{ Name='libxell.dll'; Entry='bin/libxell.dll'; Hash='D2030DCD694FDA8F2EC7E044B13E6DB8F0B56D4BA9113A5EFAD334E3F3DED8C7' },
        [pscustomobject]@{ Name='LICENSE.txt'; Entry='LICENSE.txt'; Hash='784BE42C39A4A4D03CF85D88E15E59D75828FCA773CE45B8DBFFFBD7EAF208DF' }
    )
    $ready = $true
    foreach ($file in $files) {
        foreach ($folder in @($sourceRoot,$targetRoot)) {
            $path = Join-Path $folder $file.Name
            if (-not (Test-Path -LiteralPath $path -PathType Leaf) -or (Get-FileSha256 $path) -ine $file.Hash) { $ready = $false }
        }
    }
    if ($ready) { $script:XeMfgStatus = 'XeMFG prêt — runtimes Intel vérifiés.'; return }

    $form = New-Object System.Windows.Forms.Form
    $form.Text = (Get-UiTranslation $('Nebula — préparation XeMFG'))
    $form.Width = 560; $form.Height = 165; $form.StartPosition = 'CenterScreen'; $form.FormBorderStyle = 'FixedDialog'; $form.ControlBox = $false; $form.TopMost = $true
    $label = New-Object System.Windows.Forms.Label
    $label.Left = 22; $label.Top = 20; $label.Width = 500; $label.Height = 48
    $label.Text = (Get-UiTranslation $('Récupération des runtimes XeSS officiels manquants pour XeMFG. Vérification SHA-256 avant installation.'))
    $bar = New-Object System.Windows.Forms.ProgressBar
    $bar.Left = 22; $bar.Top = 82; $bar.Width = 500; $bar.Height = 20; $bar.Style = 'Marquee'; $bar.MarqueeAnimationSpeed = 24
    [void]$form.Controls.Add($label); [void]$form.Controls.Add($bar)
    $worker = New-Object System.ComponentModel.BackgroundWorker
    $sourceRootForWork = $sourceRoot; $targetRootForWork = $targetRoot
    $work = {
        param($sender,$eventArgs)
        $stage = Join-Path ([IO.Path]::GetTempPath()) ('Nebula-XeMFG-' + [guid]::NewGuid().ToString('N'))
        $archive = $null; $zip = $null; $previousTls = [Net.ServicePointManager]::SecurityProtocol
        try {
            [Net.ServicePointManager]::SecurityProtocol = $previousTls -bor [Net.SecurityProtocolType]::Tls12
            [IO.Directory]::CreateDirectory($stage) | Out-Null
            $expectedArchiveHash = '88B8A373F30E33F3558A77A93E634F11B8132FC3047EA1A8EDEEAD32B8471990'
            $stagedFiles = @{}
            $sourceVerified = $true
            foreach ($file in $files) {
                $sourceFile = Join-Path $sourceRootForWork $file.Name
                if (-not (Test-Path -LiteralPath $sourceFile -PathType Leaf) -or (Get-FileSha256 $sourceFile) -ine $file.Hash) { $sourceVerified = $false }
                else { $stagedFiles[$file.Name] = $sourceFile }
            }
            if (-not $sourceVerified) {
                $stagedFiles = @{}
                $archive = Join-Path $stage 'XeSS_SDK_3.0.2.zip'
                Invoke-WebRequest -Uri 'https://github.com/intel/xess/releases/download/v3.0.2/XeSS_SDK_3.0.2.zip' -OutFile $archive -UseBasicParsing
                if ((Get-FileSha256 $archive) -ine $expectedArchiveHash) { throw 'Lʼarchive XeSS officielle ne correspond pas à son empreinte attendue.' }
                Add-Type -AssemblyName System.IO.Compression.FileSystem
                $zip = [IO.Compression.ZipFile]::OpenRead($archive)
                foreach ($file in $files) {
                    $entry = $zip.GetEntry($file.Entry)
                    if (-not $entry) { throw "Fichier manquant dans lʼarchive Intel : $($file.Entry)" }
                    $staged = Join-Path $stage $file.Name
                    $inputStream = $entry.Open(); $outputStream = [IO.File]::Create($staged)
                    try { $inputStream.CopyTo($outputStream) } finally { $outputStream.Dispose(); $inputStream.Dispose() }
                    if ((Get-FileSha256 $staged) -ine $file.Hash) { throw "Lʼempreinte du fichier Intel $($file.Name) ne correspond pas." }
                    $stagedFiles[$file.Name] = $staged
                }
            }
            foreach ($folder in @($sourceRootForWork,$targetRootForWork)) {
                [IO.Directory]::CreateDirectory($folder) | Out-Null
                foreach ($file in $files) {
                    $target = Join-Path $folder $file.Name
                    $part = $target + '.' + [guid]::NewGuid().ToString('N') + '.part'
                    try {
                        [IO.File]::Copy($stagedFiles[$file.Name],$part)
                        if ([IO.File]::Exists($target)) { [IO.File]::Replace($part,$target,[NullString]::Value) } else { [IO.File]::Move($part,$target) }
                    } finally { [IO.File]::Delete($part) }
                }
            }
            $eventArgs.Result = [pscustomobject]@{ Success=$true; Message='XeMFG prêt — DLL Intel et licence vérifiées.' }
        } catch {
            $eventArgs.Result = [pscustomobject]@{ Success=$false; Message=('XeMFG indisponible : ' + $_.Exception.Message) }
        } finally {
            if ($zip) { $zip.Dispose() }
            [Net.ServicePointManager]::SecurityProtocol = $previousTls
            if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue }
        }
    }.GetNewClosure()
    $completed = {
        param($sender,$eventArgs)
        if ($eventArgs.Error) { $script:XeMfgStatus = 'XeMFG indisponible : ' + $eventArgs.Error.Exception.Message }
        elseif ($eventArgs.Result) { $script:XeMfgStatus = [string]$eventArgs.Result.Message }
        $form.Close()
    }.GetNewClosure()
    $worker.add_DoWork($work); $worker.add_RunWorkerCompleted($completed)
    $shown = { param($sender,$eventArgs) $worker.RunWorkerAsync() }.GetNewClosure()
    $form.add_Shown($shown)
    [System.Windows.Forms.Application]::Run($form)
    $worker.Dispose(); $form.Dispose()
}

# Engines kept side by side: <engine folder>\engines\<id>\ holds engine.json {name, version, note}, the engine's file and the
# shader-replace files that go with it. The one in use is always the file in <engine folder>, told by its SHA-256, so
# paths, mods, caches and the user's settings stay the same whichever engine runs.
function Get-EngineChoices {
    $root = Join-Path $script:CoreRoot 'engines'
    if (-not (Test-Path -LiteralPath $root -PathType Container)) { return @() }
    $live = $null; try { $live = (Get-FileHash -LiteralPath $script:CorePath -Algorithm SHA256 -ErrorAction Stop).Hash } catch { }
    $found = foreach ($dir in Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue) {
        $exe = Get-EngineFile $dir.FullName; $card = Join-Path $dir.FullName 'engine.json'
        if (-not (Test-Path -LiteralPath $exe -PathType Leaf) -or -not (Test-Path -LiteralPath $card -PathType Leaf)) { continue }
        try {
            $about = Get-Content -LiteralPath $card -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
            $hash = (Get-FileHash -LiteralPath $exe -Algorithm SHA256 -ErrorAction Stop).Hash
            # A file that is not the one that was put there is never offered.
            if ($hash -ine [string]$about.sha256) { Write-NebulaLog ('Moteur ignoré, empreinte différente : ' + $dir.Name); continue }
            [pscustomobject]@{ Id=$dir.Name; Name=[string]$about.name; Version=[string]$about.version; Note=[string]$about.note; Env=@($about.env); Folder=$dir.FullName; Private=([bool]$about.private); Hash=$hash; Active=($hash -eq $live) }
        } catch { Write-NebulaLog ('Moteur illisible : ' + $dir.Name + ' : ' + $_.Exception.Message) }
    }
    return @($found | Sort-Object Name)
}

function Set-ActiveEngine([string]$Id) {
    if ((Get-GameProcess).Count -gt 0) { Message 'Ferme le jeu avant de changer de moteur.' 'Moteur' 'Warning'; return $false }
    $choices = @(Get-EngineChoices); $pick = $choices | Where-Object Id -EQ $Id | Select-Object -First 1
    if ($null -eq $pick) { Message 'Ce moteur est introuvable ou son fichier a changé.' 'Moteur' 'Error'; return $false }
    if ($pick.Active) { return $true }
    # The engine in use must have its own copy, or it would be lost.
    if (@($choices | Where-Object Active).Count -eq 0) { Message 'Le moteur actuel n''a pas de copie dans le dossier « engines ». Rien n''a été changé.' 'Moteur' 'Error'; return $false }
    $next = $script:CorePath + '.next'
    try {
        Copy-Item -LiteralPath (Get-EngineFile $pick.Folder) -Destination $next -Force -ErrorAction Stop
        if ((Get-FileHash -LiteralPath $next -Algorithm SHA256 -ErrorAction Stop).Hash -ne $pick.Hash) { throw 'copie incomplète' }
        $shaders = Join-Path $pick.Folder 'shader-replace'; $target = Join-Path $script:CoreRoot 'shader-replace'
        # An engine with private folders reads its shaders where they are: they never mix with another engine's.
        if (-not $pick.Private -and (Test-Path -LiteralPath $shaders -PathType Container)) { foreach ($f in Get-ChildItem -LiteralPath $shaders) { Copy-Item -LiteralPath $f.FullName -Destination $target -Recurse -Force -ErrorAction Stop } }
        Move-Item -LiteralPath $next -Destination $script:CorePath -Force -ErrorAction Stop
        $before = ConvertTo-UiCase ($script:EngineName + ' ' + $script:VodkaVersion)
        $script:VodkaVersion = Get-VodkaVersion
        if ($null -ne $script:Window) {
            $foot = $script:Window.FindName('FooterFacts')
            if ($null -ne $foot -and $foot.Text.StartsWith($before)) { $foot.Text = (ConvertTo-UiCase ($script:EngineName + ' ' + $script:VodkaVersion)) + $foot.Text.Substring($before.Length) }
            Update-LauncherState
        }
        Write-NebulaLog ('Moteur choisi : ' + $pick.Name + ' ' + $pick.Version)
        return $true
    } catch {
        Remove-Item -LiteralPath $next -Force -ErrorAction SilentlyContinue
        Message ('Le moteur n''a pas été changé : ' + $_.Exception.Message) 'Moteur' 'Error'; return $false
    }
}

# Nebula's protections for an engine built by others: switches that engine documents, listed in its engine.json as
# "env" and sent at launch only. An entry can be limited to RTX series ("rtx": [20,30,40]).
function Get-EngineProtections([string]$GpuName) {
    $out = [ordered]@{}
    $active = @(Get-EngineChoices | Where-Object Active)[0]
    if ($null -eq $active) { return $out }
    $series = $(if ($GpuName -match '(?i)\bRTX\s*(20|30|40|50)\d\d') { [int]$Matches[1] } else { 0 })
    foreach ($entry in @($active.Env)) {
        if ($null -eq $entry -or [string]$entry.name -notmatch '^LARP_[A-Z0-9_]+$') { continue }
        if ($null -ne $entry.rtx -and @($entry.rtx) -notcontains $series) { continue }
        $out[[string]$entry.name] = [string]$entry.value
    }
    return $out
}

# Where the engine in use reads its replacement shaders and keeps its shader cache. An engine of another family
# ("private" in its engine.json) has its own folders: the caches of the others are never touched by it.
function Get-EngineFolders {
    $shaders = Join-Path $script:CoreRoot 'shader-replace'; $cache = [string]$script:Config.paths.cacheDir
    $active = @(Get-EngineChoices | Where-Object Active)[0]
    if ($null -ne $active -and $active.Private) {
        $shaders = Join-Path $active.Folder 'shader-replace'
        if (-not [string]::IsNullOrWhiteSpace($cache)) { $cache = $cache.TrimEnd('\') + '-' + $active.Id }
    }
    return [pscustomobject]@{ Shaders=$shaders; Cache=$cache }
}

# The NVIDIA driver keeps only 512 MB for a game's shaders unless this program's profile says more. When a driver
# update wipes that profile, the card can drop out after a while (0x887A0005). The engine says at each start whether
# the setting is there; a repair made since is noted by Nebula, for the driver it was made with.
function Get-ShaderHeapState {
    if (-not $script:HardwareProfile.IsNvidiaRtx) { return 'none' }
    $log = Get-ChildItem -LiteralPath $script:LogPath -Filter 'vodka-*.stderr.log' -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -gt 0 } | Sort-Object Name -Descending | Select-Object -First 5
    $state = 'unknown'; $when = [DateTime]::MinValue
    foreach ($file in @($log)) {
        try {
            $fs = [IO.FileStream]::new($file.FullName,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete)
            try { $buffer = New-Object byte[] 131072; $n = $fs.Read($buffer,0,$buffer.Length); $text = [Text.Encoding]::UTF8.GetString($buffer,0,$n) } finally { $fs.Dispose() }
        } catch { continue }
        $line = [regex]::Match($text,'NVIDIA driver profile: [^\r\n]*')
        if (-not $line.Success) { continue }
        $when = $file.CreationTime
        $state = $(if ($line.Value -match 'not set|could not be written') { 'missing' } elseif ($line.Value -match 'set|written') { 'set' } else { 'unknown' })
        break
    }
    $note = Join-Path (Split-Path -Parent $script:LogPath) 'nvidia-shader-heap.json'
    if ($state -eq 'missing' -and (Test-Path -LiteralPath $note -PathType Leaf)) {
        try {
            $done = Get-Content -LiteralPath $note -Raw -Encoding UTF8 | ConvertFrom-Json
            if ([DateTime]$done.when -gt $when -and [string]$done.driver -eq [string]$script:HardwareProfile.DriverVersion) { $state = 'repaired' }
        } catch { }
    }
    return $state
}

# Runs the engine's own « nvprofile » command as administrator (Windows asks). It writes one setting of the NVIDIA
# profile of the engine's file and starts no game. LARP_CACHE_DIR keeps the driver's own shader cache where it is.
function Repair-ShaderHeap {
    if ((Get-GameProcess).Count -gt 0) { Message 'Ferme le jeu avant cette réparation.' 'Réglage NVIDIA' 'Warning'; return $false }
    if (@(Get-EngineChoices | Where-Object Active).Count -ne 1) { Message 'Le moteur en place n''est pas reconnu : réparation annulée.' 'Réglage NVIDIA' 'Error'; return $false }
    $cache = (Get-EngineFolders).Cache
    if ($cache -match '["%&|<>^]' -or $script:CorePath -match '["%&|<>^]') { Message 'Le chemin du moteur contient un caractère que Windows ne peut pas transmettre.' 'Réglage NVIDIA' 'Error'; return $false }
    try {
        $run = Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\cmd.exe') -ArgumentList ('/d /c "set "LARP_CACHE_DIR=' + $cache + '"&& "' + $script:CorePath + '" nvprofile"') -Verb RunAs -WindowStyle Hidden -PassThru -ErrorAction Stop
        if (-not $run.WaitForExit(60000)) { throw 'la commande n''a pas répondu en une minute' }
        if ($run.ExitCode -ne 0) { throw ('code ' + $run.ExitCode) }
        $note = Join-Path (Split-Path -Parent $script:LogPath) 'nvidia-shader-heap.json'
        [IO.File]::WriteAllText($note,([pscustomobject]@{ when=(Get-Date).ToString('o'); driver=[string]$script:HardwareProfile.DriverVersion } | ConvertTo-Json),$script:Utf8NoBom)
        Write-NebulaLog ('Réglage NVIDIA de la mémoire des shaders remis pour ' + (Split-Path -Leaf $script:CorePath) + '.')
        return $true
    } catch {
        Write-NebulaLog ('Réglage NVIDIA non remis : ' + $_.Exception.Message)
        Message ('Le réglage n''a pas été remis : ' + $_.Exception.Message) 'Réglage NVIDIA' 'Warning'; return $false
    }
}

function New-EnginePicker {
    # Nebula Engine Beta is the one engine offered; another one shows only while it is still in use.
    $choices = @(Get-EngineChoices | Where-Object { $_.Name -eq $script:MainEngineName -or $_.Active }); if ($choices.Count -lt 2) { return $null }
    $grid = New-Object System.Windows.Controls.Primitives.UniformGrid; $grid.Columns = [Math]::Min(3,$choices.Count); $grid.Margin = [System.Windows.Thickness]::new(0,20,0,0)
    foreach ($c in $choices) {
        $card = New-Object System.Windows.Controls.Border; $card.CornerRadius = [System.Windows.CornerRadius]::new(16); $card.Padding = [System.Windows.Thickness]::new(20,16,20,14); $card.Margin = [System.Windows.Thickness]::new(0,0,14,0)
        $card.Background = [System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromArgb(150,24,22,40)); $card.BorderThickness = [System.Windows.Thickness]::new(1)
        $card.BorderBrush = [System.Windows.Media.SolidColorBrush]::new($(if ($c.Active) { [System.Windows.Media.Color]::FromArgb(220,168,121,255) } else { [System.Windows.Media.Color]::FromArgb(40,255,255,255) }))
        $body = New-Object System.Windows.Controls.StackPanel
        [void]$body.Children.Add((Txt-Display ($c.Name + ' ' + $c.Version) 22))
        $note = Txt $c.Note 12.5 '#A0ADBF'; $note.TextWrapping = 'Wrap'; $note.Margin = [System.Windows.Thickness]::new(0,4,0,6); [void]$body.Children.Add($note)
        if ($c.Active) { $on = Txt 'Utilisé en ce moment' 13 '#C4B0FF' 'SemiBold'; $on.Margin = [System.Windows.Thickness]::new(0,14,0,8); [void]$body.Children.Add($on) }
        else {
            $engineId = [string]$c.Id
            $use = Button 'Utiliser ce moteur' ({ if (Set-ActiveEngine $engineId) { Set-Page 'engines' } }.GetNewClosure())
            [void]$body.Children.Add($use)
        }
        $card.Child = $body; [void]$grid.Children.Add($card)
    }
    return $grid
}

function Get-VodkaVersion {
    $script:EngineName = 'Nebula Engine'
    if (-not (Test-EnginePresent)) { $script:EngineName = 'Moteur'; return 'absent' }
    $active = @(Get-EngineChoices | Where-Object Active)[0]
    if ($null -ne $active) { $script:EngineName = $active.Name; return $active.Version }
    $changelog=Join-Path $script:CoreRoot 'CHANGELOG.md'
    if(Test-Path -LiteralPath $changelog){$first=Get-Content -LiteralPath $changelog -TotalCount 8 | Where-Object {$_ -match '^##\s+\d+\.\d+\.\d+'} | Select-Object -First 1;if($first -match '^##\s+(\d+\.\d+\.\d+)') {return $Matches[1]}}
    return 'inconnue'
}

function Get-HardwareProfile {
    $gpuName = 'Carte graphique non détectée'
    $cpuName = 'Processeur non détecté'
    $driverVersion = ''
    $vramGb = 0
    $ramGb = 0
    $cpuCores = 6
    $logicalProcessors = 12
    $displayWidth = 1920
    $displayHeight = 1080
    $gpuRows = @()
    try { $gpuRows = @(Get-CimInstance -ClassName Win32_VideoController -ErrorAction Stop | Where-Object { $_.Name -and $_.Name -notmatch 'Microsoft Basic' }) } catch { }
    if ($gpuRows.Count -eq 0) { try { $gpuRows = @(Get-WmiObject -Class Win32_VideoController -ErrorAction Stop | Where-Object { $_.Name -and $_.Name -notmatch 'Microsoft Basic' }) } catch { } }
    $gpuRow = $gpuRows | Where-Object { $_.Name -match '(?i)NVIDIA|RTX' } | Select-Object -First 1
    if (-not $gpuRow) { $gpuRow = $gpuRows | Where-Object { $_.Name -match '(?i)AMD|Radeon|Arc' } | Select-Object -First 1 }
    if (-not $gpuRow) { $gpuRow = $gpuRows | Select-Object -First 1 }
    if ($gpuRow) { $gpuName = [string]$gpuRow.Name; $driverVersion = [string]$gpuRow.DriverVersion }
    try {
        $cpuRow = Get-CimInstance -ClassName Win32_Processor -ErrorAction Stop | Select-Object -First 1
        if ($cpuRow) { $cpuName = [string]$cpuRow.Name; if ($cpuRow.NumberOfCores -gt 0) { $cpuCores = [int]$cpuRow.NumberOfCores }; if ($cpuRow.NumberOfLogicalProcessors -gt 0) { $logicalProcessors = [int]$cpuRow.NumberOfLogicalProcessors } }
    } catch { try { $cpuRow = Get-WmiObject -Class Win32_Processor -ErrorAction Stop | Select-Object -First 1; if ($cpuRow) { $cpuName = [string]$cpuRow.Name; if ($cpuRow.NumberOfCores -gt 0) { $cpuCores = [int]$cpuRow.NumberOfCores }; if ($cpuRow.NumberOfLogicalProcessors -gt 0) { $logicalProcessors = [int]$cpuRow.NumberOfLogicalProcessors } } } catch { } }
    try { $computer = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop; $ramGb = [int][Math]::Round(([double]$computer.TotalPhysicalMemory / 1GB)) } catch { }
    try { $bounds = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds; $displayWidth = [int]$bounds.Width; $displayHeight = [int]$bounds.Height } catch { }
    $smiPaths = @()
    try { $smiPaths += (Get-Command 'nvidia-smi.exe' -ErrorAction Stop).Source } catch { }
    $smiPaths += @((Join-Path $env:ProgramFiles 'NVIDIA Corporation\NVSMI\nvidia-smi.exe'),(Join-Path $env:WINDIR 'System32\nvidia-smi.exe'))
    foreach ($smiPath in $smiPaths | Select-Object -Unique) {
        if (-not (Test-Path -LiteralPath $smiPath)) { continue }
        try {
            $smiRow = & $smiPath --query-gpu=name,memory.total,driver_version --format=csv,noheader 2>$null | Select-Object -First 1
            if ($smiRow -match '^\s*(.+?),\s*(\d+)\s*MiB,\s*(.+?)\s*$') { $gpuName = $Matches[1].Trim(); $vramGb = [int][Math]::Round(([double]$Matches[2] / 1024)); $driverVersion = $Matches[3].Trim(); break }
        } catch { }
    }
    if ($vramGb -eq 0 -and $gpuRow) {
        # Display driver registry values retain the full memory size on cards where WMI truncates AdapterRAM.
        $displayClass = 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}'
        $pnpId = [string]$gpuRow.PNPDeviceID
        try {
            foreach ($adapterKey in Get-ChildItem -LiteralPath $displayClass -ErrorAction Stop | Where-Object { $_.PSChildName -match '^\d{4}$' }) {
                $adapterInfo = Get-ItemProperty -LiteralPath $adapterKey.PSPath -ErrorAction SilentlyContinue
                if (-not $adapterInfo) { continue }
                $matchingId = [string]$adapterInfo.MatchingDeviceId
                $driverDesc = [string]$adapterInfo.DriverDesc
                $sameAdapter = ($matchingId -and $pnpId.StartsWith($matchingId,[StringComparison]::OrdinalIgnoreCase)) -or ($driverDesc -and $driverDesc -eq $gpuName)
                if (-not $sameAdapter) { continue }
                $registryBytes = $adapterInfo.'HardwareInformation.qwMemorySize'
                if ($registryBytes -is [byte[]] -and $registryBytes.Length -ge 8) { $registryBytes = [BitConverter]::ToUInt64($registryBytes,0) }
                if (-not $registryBytes) { $registryBytes = $adapterInfo.'HardwareInformation.MemorySize' }
                $registryBytes = [long]$registryBytes
                if ($registryBytes -ge 1GB -and $registryBytes -le 128GB) { $vramGb = [int][Math]::Round($registryBytes / 1GB); break }
            }
        } catch { }
    }
    if ($vramGb -eq 0 -and $gpuRow) {
        # AdapterRAM is 32-bit on this WMI class and can truncate cards with 4+ GiB.
        $adapterBytes = 0L
        try { $adapterBytes = [long]$gpuRow.AdapterRAM } catch { }
        if ($adapterBytes -gt 0 -and $adapterBytes -lt 4GB) { $vramGb = [int][Math]::Round($adapterBytes / 1GB) }
    }
    if ($vramGb -eq 0) {
        $vramModels = @(
            @{ Pattern='(?i)RTX\s*5090'; Gb=32 }, @{ Pattern='(?i)RTX\s*5080'; Gb=16 }, @{ Pattern='(?i)RTX\s*5070\s*Ti'; Gb=16 }, @{ Pattern='(?i)RTX\s*5070'; Gb=12 },
            @{ Pattern='(?i)RTX\s*5060\s*Ti.*16\s*GB'; Gb=16 }, @{ Pattern='(?i)RTX\s*5060\s*Ti'; Gb=8 }, @{ Pattern='(?i)RTX\s*(5060|5050)'; Gb=8 },
            @{ Pattern='(?i)RTX\s*4090'; Gb=24 }, @{ Pattern='(?i)RTX\s*(4080\s*Super|4080)'; Gb=16 }, @{ Pattern='(?i)RTX\s*4070\s*Ti\s*Super'; Gb=16 }, @{ Pattern='(?i)RTX\s*(4070\s*Ti|4070\s*Super|4070)'; Gb=12 }, @{ Pattern='(?i)RTX\s*4060\s*Ti.*16\s*GB'; Gb=16 }, @{ Pattern='(?i)RTX\s*4060\s*Ti'; Gb=8 }, @{ Pattern='(?i)RTX\s*4060'; Gb=8 },
            @{ Pattern='(?i)RTX\s*3090'; Gb=24 }, @{ Pattern='(?i)RTX\s*3080\s*Ti'; Gb=12 }, @{ Pattern='(?i)RTX\s*3080\s*12\s*GB'; Gb=12 }, @{ Pattern='(?i)RTX\s*3080'; Gb=10 }, @{ Pattern='(?i)RTX\s*(3070\s*Ti|3070|3060\s*Ti)'; Gb=8 }, @{ Pattern='(?i)RTX\s*3060.*8\s*GB'; Gb=8 }, @{ Pattern='(?i)RTX\s*3060'; Gb=12 }, @{ Pattern='(?i)RTX\s*3050'; Gb=8 },
            @{ Pattern='(?i)RX\s*9070\s*XT'; Gb=16 }, @{ Pattern='(?i)RX\s*9070'; Gb=16 }, @{ Pattern='(?i)RX\s*9060\s*XT.*8\s*GB'; Gb=8 }, @{ Pattern='(?i)RX\s*9060\s*XT'; Gb=16 },
            @{ Pattern='(?i)RX\s*7900\s*XTX'; Gb=24 }, @{ Pattern='(?i)RX\s*7900\s*XT'; Gb=20 }, @{ Pattern='(?i)RX\s*(7900\s*GRE|7800\s*XT|7600\s*XT)'; Gb=16 }, @{ Pattern='(?i)RX\s*7700\s*XT'; Gb=12 }, @{ Pattern='(?i)RX\s*7600'; Gb=8 },
            @{ Pattern='(?i)RX\s*(6750\s*XT|6700\s*XT)'; Gb=12 }, @{ Pattern='(?i)RX\s*6700'; Gb=10 }, @{ Pattern='(?i)RX\s*(6650\s*XT|6600\s*XT|6600)'; Gb=8 }, @{ Pattern='(?i)RX\s*(6500\s*XT|6400)'; Gb=4 },
            @{ Pattern='(?i)ARC\s*B580'; Gb=12 }, @{ Pattern='(?i)ARC\s*B570'; Gb=10 }, @{ Pattern='(?i)ARC\s*A770'; Gb=16 }, @{ Pattern='(?i)ARC\s*(A750|A580)'; Gb=8 }, @{ Pattern='(?i)ARC\s*A380'; Gb=6 }
        )
        foreach ($model in $vramModels) { if ($gpuName -match $model.Pattern) { $vramGb = [int]$model.Gb; break } }
    }
    $isRtx50 = $gpuName -match '(?i)RTX\s*50\d{2}'
    $isRtx40 = $gpuName -match '(?i)RTX\s*40\d{2}'
    $isRtx30 = $gpuName -match '(?i)RTX\s*30\d{2}'
    $isRtx20 = $gpuName -match '(?i)RTX\s*20\d{2}'
    $isNvidiaRtx = $gpuName -match '(?i)RTX\s*\d{4}'
    $isIntelArc = $gpuName -match '(?i)(Intel.*Arc|\bArc\s*[AB]\d{3}\b)'
    $isRadeon = $gpuName -match '(?i)AMD|Radeon'
    $isRadeonRdna2Plus = [bool]($isRadeon -and $gpuName -match '(?i)RX\s*(6|7|9)\d{3}')
    $vodkaVersionParsed = [version]'0.0.0'
    $vodkaSupportsRadeon = [bool]([version]::TryParse([string]$script:VodkaVersion,[ref]$vodkaVersionParsed) -and $vodkaVersionParsed -ge [version]'0.7.0')
    $target3070Profile = [bool]($gpuName -match '(?i)RTX\s*3070(?:\D|$)' -and $vramGb -eq 8 -and $ramGb -ge 32 -and $cpuName -match '(?i)Ryzen\s+7\s+5800X')
    $hasMfgUnlocker = Test-Path -LiteralPath (Join-Path $script:CoreRoot 'mfg\MFGUnlocker.dll')
    $nativeMfg = [bool]$isRtx50
    $mfgUnlockerAvailable = [bool]($hasMfgUnlocker -and ($isRtx20 -or $isRtx30 -or $isRtx40))
    $useMfgUnlocker = $mfgUnlockerAvailable
    # Keep third-party MFG opt-in on RTX 30 generally; enable 2x only for the verified 3070 target profile.
    if ($isRtx30) { $useMfgUnlocker = [bool]($target3070Profile -and $mfgUnlockerAvailable) }
    # Same rule on RTX 20: an unofficial frame generator is never on unless the player asks for it.
    if ($isRtx20) { $useMfgUnlocker = $false }
    $hasStreamline = Test-Path -LiteralPath (Join-Path $script:CoreRoot 'streamline')
    $hasFsr = Test-Path -LiteralPath (Join-Path $script:CoreRoot 'fsr')
    $hasXeSsfG = (Test-Path -LiteralPath (Join-Path $script:CoreRoot 'xess\libxess_fg.dll')) -and (Test-Path -LiteralPath (Join-Path $script:CoreRoot 'xess\libxell.dll'))
    $hasXeSS = Test-Path -LiteralPath (Join-Path $script:CoreRoot 'xess\libxess.dll')
    if ($nativeMfg -and $hasStreamline) { $frameGeneration = '2x' }
    elseif ($hasStreamline -and $isRtx40) { $frameGeneration = '2x' }
    elseif ($hasStreamline -and $useMfgUnlocker) { $frameGeneration = '2x' }
    else { $frameGeneration = 'off' }
    if ($vramGb -ge 16 -and $displayWidth -ge 3840 -and $displayHeight -ge 2160) { $resolution = '3840x2160' }
    elseif ($vramGb -ge 8 -and $displayWidth -ge 2560 -and $displayHeight -ge 1440) { $resolution = '2560x1440' }
    else { $resolution = '1920x1080' }
    $upscalerMode = if ($resolution -eq '3840x2160') { 'performance' } else { 'quality' }
    # RTX 20 and 30 in 1440p: Quality draws 1707x960, too much for these cards with ray tracing. The entry cards
    # (2050 to 2070, 3050, 3060) draw 1280x720 and the others 1485x835; DLSS still outputs 1440p. 1080p keeps Quality.
    if (($isRtx20 -or $isRtx30) -and $resolution -eq '2560x1440' -and -not $target3070Profile) {
        $entryCard = $gpuName -match '(?i)RTX\s*(2050|2060|2070(?!\s*Super)|3050|3060(?!\s*Ti))'
        if ($entryCard) { $upscalerMode = 'performance' } elseif ($vramGb -le 12) { $upscalerMode = 'balanced' }
    }
    $threads = [int]$logicalProcessors; if ($threads -le 0) { $threads = [Environment]::ProcessorCount }
    if ($threads -ge 16) { $workers = 8 } elseif ($threads -ge 14) { $workers = 7 } else { $workers = 6 }
    $textureDetail = if ($vramGb -eq 0 -or $vramGb -le 8) { '1 level down' } else { 'default' }
    $hasDlss = Test-Path -LiteralPath (Join-Path $script:CoreRoot 'dlss')
    if ($isNvidiaRtx -and $hasDlss) { $preferredUpscaler = 'dlss' }
    elseif ($isIntelArc -and $hasXeSS) { $preferredUpscaler = 'xess' }
    elseif ($isRadeon -and $hasFsr) { $preferredUpscaler = 'fsr' }
    elseif ($hasFsr) { $preferredUpscaler = 'fsr' }
    elseif ($hasXeSS) { $preferredUpscaler = 'xess' }
    else { $preferredUpscaler = 'default' }
    $vramLabel = if ($vramGb -gt 0) { "$vramGb GB" } else { 'VRAM inconnue' }
    $ramLabel = if ($ramGb -gt 0) { "$ramGb GB RAM" } else { 'RAM inconnue' }
    $summary = "$gpuName / $vramLabel • $cpuName • $ramLabel • Frame Generation $frameGeneration"
    if ($nativeMfg -and $hasStreamline) { $featureNote = 'RTX 50 : DLSS natif; 2× conseillé par défaut. Les multiplicateurs supérieurs augmentent les images générées, pas le rythme de rendu réel.' }
    elseif ($isRtx30 -and $useMfgUnlocker -and $hasStreamline) { $featureNote = 'RTX 30 : DLSS SR; Frame Generation 2× via Unlocker uniquement avec XeMFG vérifié. Le modèle K reste le choix léger; le profil RTX 3070 vise 60 FPS natifs et FG 2×, soit 120 affichés au mieux si 60 natifs sont tenus, pas 120 FPS calculés.' }
    elseif ($isRtx30) { $featureNote = 'RTX 30 : DLSS SR; M/L peuvent coûter davantage sans FP8. Le modèle K offre un bon équilibre; FG tierce reste désactivée par défaut.' }
    elseif ($isRtx20) { $featureNote = 'RTX 20 : DLSS modèle K, le plus léger pour cette carte. La Frame Generation tierce reste désactivée par défaut; tu peux l''activer toi-même.' }
    elseif ($isRtx40 -and $useMfgUnlocker -and $hasStreamline) { $featureNote = 'RTX 40 : DLSS SR et FG 2×; les options Unlocker sont limitées aux runtimes vérifiés.' }
    elseif ($isRtx40 -and $hasStreamline) { $featureNote = 'RTX 40 : DLSS SR et FG 2×. Auto laisse Nebula Engine et le pilote choisir selon le mode de rendu.' }
    elseif ($isNvidiaRtx -and ($hasFsr -or $hasXeSsfG)) { $featureNote = 'RTX : FSR/XeSS Frame Generation 2× est disponible en option avec les runtimes; le profil laisse cette génération désactivée par défaut.' }
    elseif ($isIntelArc -and $hasXeSS) { $featureNote = 'Intel Arc : XeSS est choisi comme upscaler si son runtime est installé; FSR reste disponible en secours. La génération XeSS se règle séparément.' }
    elseif ($isIntelArc) { $featureNote = 'Intel Arc : sans runtime XeSS, le profil choisit FSR si disponible, sinon le rendu du jeu.' }
    elseif ($isRadeonRdna2Plus -and $vodkaSupportsRadeon) { $featureNote = 'Radeon RDNA 2+ avec Nebula Engine Beta : prise en charge expérimentale. FSR est le profil par défaut; FG FSR/XeSS 2× reste optionnelle et dépend des runtimes.' }
    elseif ($isRadeon) { $featureNote = 'Support Radeon expérimental dans Nebula Engine Beta pour RX 6000/7000/9000; cette carte ou cette version n''est pas confirmée. Utilise FSR/Auto et garde la Frame Generation désactivée.' }
    elseif (($isRtx50 -or $isRtx40 -or $isRtx30) -and -not $hasStreamline) { $featureNote = 'Streamline manque : Frame Generation désactivée; DLSS Super Resolution reste disponible si son runtime est installé.' }
    else { $featureNote = 'Profil prudent basé sur le matériel détecté; les fonctions non confirmées restent désactivées.' }
    $preferredFrameGenerator = if ($isIntelArc -and $hasXeSsfG) { 'xess' } elseif ($isRadeon -and $hasFsr) { 'fsr' } elseif ($isNvidiaRtx -and $hasStreamline) { 'dlss' } elseif ($isRadeon -and $hasXeSsfG) { 'xess' } elseif ($hasFsr) { 'fsr' } else { 'dlss' }
    $radeonFrameGeneration = [bool]($isRadeonRdna2Plus -and $vodkaSupportsRadeon -and ($hasFsr -or $hasXeSsfG))
    return [pscustomobject]@{
        GpuName=$gpuName; VramGb=$vramGb; DriverVersion=$driverVersion; CpuName=$cpuName; CpuCores=$cpuCores; LogicalProcessors=$logicalProcessors; DisplayWidth=$displayWidth; DisplayHeight=$displayHeight; CompileJobs=[int][Math]::Max(2,[Math]::Min(24,[Math]::Round($logicalProcessors * 0.75))); RamGb=$ramGb
        Resolution=$resolution; FrameGeneration=$frameGeneration; FrameRate='60'; UpscalerMode=$upscalerMode; TextureDetail=$textureDetail
        Workers=$workers; RayTracing='hardware'; NativeMfg=$nativeMfg; IsNvidiaRtx=$isNvidiaRtx; IsIntelArc=$isIntelArc; IsRadeon=$isRadeon; IsRadeonRdna2Plus=$isRadeonRdna2Plus; SupportsRadeonCore=$vodkaSupportsRadeon; IsRtx20=$isRtx20; IsRtx30=$isRtx30; IsRtx40=$isRtx40; IsRtx50=$isRtx50; IsTarget3070Profile=$target3070Profile; HasDlss=$hasDlss; HasStreamline=$hasStreamline; HasFsr=$hasFsr; HasXeSS=$hasXeSS; HasXeSsfG=$hasXeSsfG; MfgUnlockerAvailable=$mfgUnlockerAvailable; SupportsFrameGeneration=[bool](($hasStreamline -and ($nativeMfg -or $isRtx40 -or $mfgUnlockerAvailable)) -or $radeonFrameGeneration -or $hasFsr); PreferredUpscaler=$preferredUpscaler; PreferredFrameGenerator=$preferredFrameGenerator; DlssPreset=$(if($isRtx20 -or $isRtx30){'K'}else{'default'})
        MaxFrameGeneration=$(if($hasStreamline -and $nativeMfg){'4x'}elseif($hasStreamline -and $mfgUnlockerAvailable){'4x'}elseif($hasStreamline -and $isRtx40){'2x'}elseif($radeonFrameGeneration -or $hasFsr){'2x'}else{'off'}); UseMfgUnlocker=$useMfgUnlocker; Summary=$summary; FeatureNote=$featureNote
    }
}

# the engine reads every `key = value` line whatever its section, and the last line of a key wins
# (crates/larp-hle/src/settings/file.rs). Read it the same way so Nebula shows what the game uses.
function Get-IniEntry([string]$Line) {
    $t = $Line.Trim()
    if ($t.Length -eq 0 -or $t.StartsWith(';') -or $t.StartsWith('#') -or $t.StartsWith('[')) { return $null }
    $equals = $t.IndexOf('=')
    if ($equals -lt 1) { return $null }
    $value = $t.Substring($equals + 1)
    $cut = $value.IndexOfAny([char[]]@(';','#'))
    if ($cut -ge 0) { $value = $value.Substring(0,$cut) }
    return @($t.Substring(0,$equals).Trim().ToLowerInvariant(), $value.Trim())
}

function Read-Ini([string]$Path) {
    $map = @{}
    if (-not (Test-Path -LiteralPath $Path)) { return $map }
    foreach ($line in [System.IO.File]::ReadAllLines($Path)) {
        $entry = Get-IniEntry $line
        if ($null -ne $entry) { $map[$entry[0]] = $entry[1] }
    }
    return $map
}

# Writes the given keys the way the engine's own menu does: the key's last line is replaced; a missing key
# goes at the end of its section ([picture] or [untested]). Keys the engine 0.7.6 does not know, written by
# older versions, are turned into comments so the game log stops reporting them. Comments stay.
function Write-PictureIni([hashtable]$Values) {
    foreach ($key in @($Values.Keys)) {
        if (-not (Test-VodkaValue $key ([string]$Values[$key]))) { throw "Valeur refusée par Nebula Engine : $key = $($Values[$key]). Rien n'a été écrit." }
    }
    $lines = New-Object 'System.Collections.Generic.List[string]'
    if (Test-Path -LiteralPath $script:SettingsPath) { foreach ($line in [System.IO.File]::ReadAllLines($script:SettingsPath)) { [void]$lines.Add($line) } }
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $entry = Get-IniEntry $lines[$i]
        if ($null -ne $entry -and $script:VodkaObsoleteKeys -contains $entry[0]) { $lines[$i] = '; [Nebula] ignoré par Nebula Engine : ' + $lines[$i].Trim() }
    }
    foreach ($key in @($Values.Keys)) {
        $text = ('{0} = {1}' -f $key,[string]$Values[$key])
        $last = -1
        for ($i = 0; $i -lt $lines.Count; $i++) { $entry = Get-IniEntry $lines[$i]; if ($null -ne $entry -and $entry[0] -eq $key) { $last = $i } }
        if ($last -ge 0) { $lines[$last] = $text; continue }
        $section = if ($script:VodkaUntestedKeys.Contains($key)) { 'untested' } else { 'picture' }
        $start = -1
        for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i].Trim() -ieq "[$section]") { $start = $i; break } }
        if ($start -lt 0) {
            if ($lines.Count -gt 0) { [void]$lines.Add('') }
            [void]$lines.Add("[$section]"); [void]$lines.Add($text); continue
        }
        $end = $lines.Count
        for ($i = $start + 1; $i -lt $lines.Count; $i++) { if ($lines[$i].Trim().StartsWith('[')) { $end = $i; break } }
        $after = $start
        for ($i = $end - 1; $i -gt $start; $i--) { if ($null -ne (Get-IniEntry $lines[$i])) { $after = $i; break } }
        $lines.Insert($after + 1, $text)
    }
    $parent = Split-Path -Parent $script:SettingsPath
    New-Item -ItemType Directory -Path $parent -Force | Out-Null
    $temp = $script:SettingsPath + '.nebula-new'
    [System.IO.File]::WriteAllText($temp,(($lines.ToArray()) -join [Environment]::NewLine) + [Environment]::NewLine,$script:Utf8NoBom)
    if (Test-Path -LiteralPath $script:SettingsPath) { [System.IO.File]::Replace($temp,$script:SettingsPath,[NullString]::Value) } else { [System.IO.File]::Move($temp,$script:SettingsPath) }
}

function Save-Json([string]$Path,$Object) {
    [System.IO.File]::WriteAllText($Path,($Object | ConvertTo-Json -Depth 60),$script:Utf8NoBom)
}

# The NVIDIA driver as 610.88, from nvidia-smi or from Windows' 32.0.16.1088 form (last five digits).
function Get-NvidiaDriverNumber([string]$Driver) {
    if ($Driver -match '^\d{3}\.\d{2}$') { return [double]::Parse($Driver,[Globalization.CultureInfo]::InvariantCulture) }
    $digits = ($Driver -replace '[^0-9]','')
    if ($digits.Length -ge 5) { $tail = $digits.Substring($digits.Length - 5); return [double]($tail.Substring(0,3) + '.' + $tail.Substring(3)) / 1 }
    return 0.0
}

$script:VodkaRuntimePackages = @{
    'dlss-nr-compat' = @{ Title='DLSS 5 Neural Rendering 310.9.16 (RTX 20/30/40, openNR)'; Folder='dlss-nr-compat'; Url='https://github.com/ShyVortex/dlss-unlocked/releases/download/NR-v0.10.11/dlss-unlocked-standalone-NR-v0.10.11.zip'; ArchiveSha='ccdaeed76f8a1cf4247909b11635b79aa23a727012a7baf867c8b4796f7488e4'; File='nvngx_dlssnr.dll'; Sha='cdfa6c1ec784867182164c7836f324f087b5c9f374d0c9fe46f54999feabf3ed'; SizeMb=711 }
    'dlss-nr' = @{ Title='DLSS 5 Neural Rendering 310.9.16 (RTX 50, signé NVIDIA)'; Folder='dlss'; Url='https://github.com/ShyVortex/dlss-unlocked/releases/download/NR-v0.10.11/dlss-unlocked-standalone-NR-v0.10.11.zip'; ArchiveSha='ccdaeed76f8a1cf4247909b11635b79aa23a727012a7baf867c8b4796f7488e4'; File='nvngx_dlssnr.dll'; Sha='2bc19bc09a7b89dd44f73e2ac0108fcc586e2154bdd0830f242f4f040e28789f'; SizeMb=711 }
}

# Downloads one package in the background (the window stays usable) and reopens the page when done.
function Install-VodkaRuntime([string]$Id,[string]$ReturnPage='graphics',[switch]$NoPrompt,[scriptblock]$Then) {
    $pkg = $script:VodkaRuntimePackages[$Id]
    if ($null -eq $pkg) { return }
    if ($null -ne $script:RuntimeJob) { Message 'Un téléchargement est déjà en cours.' 'Runtimes' 'Information'; return }
    $answer = if ($NoPrompt) { [System.Windows.MessageBoxResult]::Yes } else { [System.Windows.MessageBox]::Show($script:Window,(Get-UiTranslation $(("Télécharger " + $pkg.Title + " (~" + $pkg.SizeMb + " Mo) depuis la source utilisée par Nebula Engine ?" + [Environment]::NewLine + "Nebula vérifie l'empreinte SHA-256 fixée par Nebula Engine et n'écrit que dans " + $pkg.Folder + "\ ; aucun fichier existant n'est remplacé."))),(Get-UiTranslation $('Runtimes Nebula Engine')),[System.Windows.MessageBoxButton]::YesNo,[System.Windows.MessageBoxImage]::Question) }
    if ($answer -ne [System.Windows.MessageBoxResult]::Yes) { return }
    $worker = {
        param($Url,$ArchiveSha,$File,$Sha,$TargetDir)
        $ErrorActionPreference = 'Stop'
        $target = Join-Path $TargetDir $File
        if (Test-Path -LiteralPath $target) { return "déjà présent : $target" }
        $work = Join-Path ([IO.Path]::GetTempPath()) ('nebula-runtime-' + [Guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $work -Force | Out-Null
        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
            $download = Join-Path $work 'download.bin'
            $web = New-Object System.Net.WebClient; $web.Headers['User-Agent'] = 'NebulaLauncher'; $web.DownloadFile($Url,$download)
            $hashOf = { param($p) (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLowerInvariant() }
            $candidate = $download
            if ($ArchiveSha) {
                if ((& $hashOf $download) -ne $ArchiveSha) { throw 'empreinte de l''archive différente de celle fixée par Nebula Engine' }
                Add-Type -AssemblyName System.IO.Compression.FileSystem
                $zip = [System.IO.Compression.ZipFile]::OpenRead($download); $candidate = $null
                try {
                    foreach ($entry in $zip.Entries) {
                        if ($entry.Name -ne $File) { continue }
                        $out = Join-Path $work ([Guid]::NewGuid().ToString('N'))
                        [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$out,$false)
                        if ((& $hashOf $out) -eq $Sha) { $candidate = $out; break }
                        Remove-Item -LiteralPath $out -Force
                    }
                } finally { $zip.Dispose() }
                if ($null -eq $candidate) { throw "aucun $File de l'archive n'a l'empreinte fixée par Nebula Engine" }
            } elseif ((& $hashOf $download) -ne $Sha) { throw 'empreinte du fichier différente de celle fixée par Nebula Engine' }
            New-Item -ItemType Directory -Path $TargetDir -Force | Out-Null
            Move-Item -LiteralPath $candidate -Destination $target
            return "installé : $target (SHA-256 $Sha)"
        } finally { try { Remove-Item -LiteralPath $work -Recurse -Force } catch { } }
    }
    $ps = [PowerShell]::Create()
    [void]$ps.AddScript($worker).AddArgument($pkg.Url).AddArgument($pkg.ArchiveSha).AddArgument($pkg.File).AddArgument($pkg.Sha).AddArgument((Join-Path $script:CoreRoot $pkg.Folder))
    $script:RuntimeJob = [pscustomobject]@{ Shell=$ps; Handle=$ps.BeginInvoke(); Title=$pkg.Title; Page=$ReturnPage; Then=$Then }
    $script:RuntimeTimer = New-Object System.Windows.Threading.DispatcherTimer
    $script:RuntimeTimer.Interval = [TimeSpan]::FromSeconds(2)
    $script:RuntimeTimer.Add_Tick({
        $job = $script:RuntimeJob
        if ($null -eq $job -or -not $job.Handle.IsCompleted) { return }
        $script:RuntimeTimer.Stop(); $script:RuntimeJob = $null
        try {
            $result = @($job.Shell.EndInvoke($job.Handle)) -join ' '; Write-NebulaLog ($job.Title + ' : ' + $result)
            if ($job.Then) { $job.Shell.Dispose(); & $job.Then; return }
            Message ($job.Title + [Environment]::NewLine + $result + [Environment]::NewLine + 'Choisis l''option dans Graphiques puis Appliquer.') 'Runtimes Nebula Engine' 'Information'
        }
        catch { Write-NebulaLog ($job.Title + ' : échec ' + $_.Exception.Message); Message ($job.Title + ' : échec, rien n''a été écrit.' + [Environment]::NewLine + $_.Exception.Message) 'Runtimes Nebula Engine' 'Error' }
        finally { $job.Shell.Dispose() }
        Set-Page $job.Page
    })
    $script:RuntimeTimer.Start()
    Message ('Téléchargement de ' + $pkg.Title + ' lancé en arrière-plan. Nebula reste utilisable et te prévient à la fin.') 'Runtimes Nebula Engine' 'Information'
}

# Runs a prepared [PowerShell] in the background; one at a time, shares the lock of Install-VodkaRuntime.
function Start-NebulaJob($Shell,[string]$Title,[string]$ReturnPage,[string]$After) {
    $script:RuntimeJob = [pscustomobject]@{ Shell=$Shell; Handle=$Shell.BeginInvoke(); Title=$Title; Page=$ReturnPage; After=$After }
    $script:NebulaJobTimer = New-Object System.Windows.Threading.DispatcherTimer
    $script:NebulaJobTimer.Interval = [TimeSpan]::FromSeconds(2)
    $script:NebulaJobTimer.Add_Tick({
        $job = $script:RuntimeJob
        if ($null -eq $job -or -not $job.Handle.IsCompleted) { return }
        $script:NebulaJobTimer.Stop(); $script:RuntimeJob = $null; $script:RuntimeStatusCache = @{}
        try {
            $result = (@($job.Shell.EndInvoke($job.Handle)) | ForEach-Object { [string]$_ }) -join [Environment]::NewLine
            if ($job.Shell.HadErrors -and $job.Shell.Streams.Error.Count -gt 0) { throw $job.Shell.Streams.Error[0].Exception }
            Write-NebulaLog ($job.Title + ' : ' + $result); Message ($job.Title + [Environment]::NewLine + $result + [Environment]::NewLine + $job.After) 'Nebula' 'Information'
        } catch { Write-NebulaLog ($job.Title + ' : échec ' + $_.Exception.Message); Message ($job.Title + ' : échec.' + [Environment]::NewLine + $_.Exception.Message) 'Nebula' 'Error' }
        finally { $job.Shell.Dispose() }
        Set-Page $job.Page
    })
    $script:NebulaJobTimer.Start()
}

# Every runtime the engine 0.7.6 can use, with the file and SHA-256 its own get-runtimes.ps1 pins.
$script:VodkaComponents = @(
    [pscustomobject]@{ Id='D3D12'; Label='Direct3D 12 Agility SDK'; Path='D3D12\D3D12Core.dll'; Sha='70A6D47D335B4A15180544C01A35B84474522A369DC582D85FE057313A3AEAA0'; For='all'; Use='Moteur Direct3D 12 récent utilisé par Nebula Engine.' }
    [pscustomobject]@{ Id='DLSS'; Label='NVIDIA DLSS 310.9.16 (upscaler)'; Path='dlss\nvngx_dlss.dll'; Sha='D00B5B0AB29C3CA101B70C3A5ECB3A01B7EF33766A3383A28A18623083E6123E'; For='rtx'; Use='Upscaler DLSS et DLAA.' }
    [pscustomobject]@{ Id='DLSSRR'; Label='NVIDIA DLSS Ray Reconstruction'; Path='dlss\nvngx_dlssd.dll'; Sha='B49435AE346F227FEAFE7BBE937D88277EA0EE7323975EC06488F377FDB46CEE'; For='rtx'; Use='Débruitage IA des reflets et éclairages en ray tracing.' }
    [pscustomobject]@{ Id='Streamline'; Label='NVIDIA Streamline + DLSS Frame Generation + Reflex'; Path='streamline\sl.interposer.dll'; Sha='B1D7395AEBD7B9722841D64DCF7433680020B6A8E421F851C16D5BA0C2182EDF'; For='rtx'; Use='Frame Generation DLSS et Reflex.' }
    [pscustomobject]@{ Id='MFG'; Label='MFG-Unlocker'; Path='mfg\MFGUnlocker.dll'; Sha='B61D7F8441A369B2B2C795B73ED4A17D2CA379ED26AB48F45BD31C50A442089A'; For='rtx'; Use='Frame Generation 3×/4× sur RTX 20/30/40.' }
    [pscustomobject]@{ Id='DLSSINT8'; Label='DLSS INT8 Accelerator'; Path='dlss-int8\dlssg_sm86.dll'; Sha='898190FE1521027CD6B3A2A881A2558A993BE7DBF9C94EC90C6128E36F634A56'; For='rtx2030'; Use='Accélère DLSS sur RTX 20 et 30.' }
    [pscustomobject]@{ Id='FSR'; Label='AMD FidelityFX FSR'; Path='fsr\amd_fidelityfx_upscaler_dx12.dll'; Sha='AAD4FCCCCB29084A655F9A4F9F613BD22C8C03FB4A0F8840148CC6543B4CCACE'; For='all'; Use='Upscaler et Frame Generation AMD (toutes cartes).' }
    [pscustomobject]@{ Id='XeSS'; Label='Intel XeSS'; Path='xess\libxess.dll'; Sha='251659DD84A3E84DE67C886A4186E01F3ECA49B00641906FE38BB6B807E5D5B7'; For='all'; Use='Upscaler et Frame Generation Intel (toutes cartes).' }
    [pscustomobject]@{ Id='SDL3'; Label='SDL3 (fenêtre et manettes)'; Path='SDL3.dll'; Sha='66844F10251CC1C10619ED5D8E4E3224F564900EE6D69BA87D63DE782ADDAE40'; For='all'; Use='Manettes non Xbox et entrée SDL.' }
)

function Get-RuntimeFileState([string]$File,[string]$Sha) {
    if (-not (Test-Path -LiteralPath $File -PathType Leaf)) { return 'absent' }
    if ($null -eq $script:RuntimeStatusCache) { $script:RuntimeStatusCache = @{} }
    $item = Get-Item -LiteralPath $File
    $key = $File + '|' + $item.Length + '|' + $item.LastWriteTimeUtc.Ticks
    if (-not $script:RuntimeStatusCache.ContainsKey($key)) { $script:RuntimeStatusCache[$key] = $(if ((Get-FileSha256 $File) -ieq $Sha) { 'vérifié' } else { 'autre version' }) }
    return $script:RuntimeStatusCache[$key]
}

function Test-RuntimeWanted([string]$For) {
    $gpu = [string]$script:HardwareProfile.GpuName
    switch ($For) { 'rtx' { return [bool]$script:HardwareProfile.IsNvidiaRtx } 'rtx2030' { return ($gpu -match '(?i)RTX\s*(20|30)\d{2}') } default { return $true } }
}

function Get-RuntimeOverview {
    $rows = New-Object 'System.Collections.Generic.List[object]'
    foreach ($c in $script:VodkaComponents) {
        $state = Get-RuntimeFileState (Join-Path $script:CoreRoot $c.Path) $c.Sha
        [void]$rows.Add([pscustomobject]@{ Id=$c.Id; Label=$c.Label; Use=$c.Use; State=$state; Wanted=(Test-RuntimeWanted $c.For); Official=$true })
    }
    $nrId = if ([string]$script:HardwareProfile.GpuName -match '(?i)RTX\s*50\d{2}') { 'dlss-nr' } else { 'dlss-nr-compat' }
    foreach ($id in @($nrId)) {
        $p = $script:VodkaRuntimePackages[$id]
        $state = Get-RuntimeFileState (Join-Path (Join-Path $script:CoreRoot $p.Folder) $p.File) $p.Sha
        $use = 'DLSS 5 Neural Rendering (expérimental, ~711 Mo, coûte des FPS).'
        [void]$rows.Add([pscustomobject]@{ Id=$id; Label=$p.Title; Use=$use; State=$state; Wanted=[bool]$script:HardwareProfile.IsNvidiaRtx; Official=$false })
    }
    return $rows
}

# Installs the missing official runtimes with the engine's own get-runtimes.ps1 (its pins and signature checks).
# Only components whose file is absent are passed: a file already there, even another version, is kept.
function Install-MissingRuntimes {
    if ($null -ne $script:RuntimeJob) { Message 'Un téléchargement est déjà en cours.' 'Runtimes' 'Information'; return }
    if ((Get-GameProcess).Count -gt 0) { Message 'Ferme le jeu avant d''installer des runtimes.' 'Runtimes' 'Warning'; return }
    $script:RuntimeStatusCache = @{}
    $missing = @(Get-RuntimeOverview | Where-Object { $_.Official -and $_.Wanted -and $_.State -eq 'absent' } | ForEach-Object Id)
    if ($missing.Count -eq 0) { Message 'Tous les runtimes utiles à ta carte sont déjà là.' 'Runtimes' 'Information'; return }
    $scriptPath = Join-Path $script:CoreRoot 'scripts\get-runtimes.ps1'
    if (-not (Test-Path -LiteralPath $scriptPath -PathType Leaf)) { Message 'scripts\get-runtimes.ps1 manque dans le dossier Nebula Engine. Rien n''a été installé.' 'Runtimes' 'Warning'; return }
    $answer = [System.Windows.MessageBox]::Show($script:Window,(Get-UiTranslation $(('Installer depuis leurs éditeurs (NVIDIA, AMD, Intel, Microsoft, SDL) : ' + ($missing -join ', ') + ' ?' + [Environment]::NewLine + 'Nebula utilise le script officiel de Nebula Engine, qui vérifie chaque fichier (SHA-256 et signature). Seuls les runtimes absents sont installés.'))),(Get-UiTranslation $('Runtimes Nebula Engine')),[System.Windows.MessageBoxButton]::YesNo,[System.Windows.MessageBoxImage]::Question)
    if ($answer -ne [System.Windows.MessageBoxResult]::Yes) { return }
    $ps = [PowerShell]::Create()
    [void]$ps.AddScript({
        param($ScriptText,$Destination,$Components)
        $ErrorActionPreference = 'Stop'
        $out = & ([scriptblock]::Create($ScriptText)) -Destination $Destination -Components $Components 6>&1
        ($out | ForEach-Object { [string]$_ }) -join [Environment]::NewLine
    }).AddArgument([IO.File]::ReadAllText($scriptPath)).AddArgument($script:CoreRoot).AddArgument([string[]]$missing)
    Start-NebulaJob $ps ('Runtimes : ' + ($missing -join ', ')) 'tools' ''
    Message ('Installation de ' + ($missing -join ', ') + ' lancée en arrière-plan.') 'Runtimes' 'Information'
}

# One click for people who do not want to touch settings: gets DLSS 5 Neural Rendering if it is missing
# (the engine's pinned source, SHA-256 checked), then applies the 'DLSS 5' profile. The settings before are kept
# in config-backups\avant-dlss5-* and Restore-BeforeDlss5 puts them back.
function Start-Dlss5Graphics {
    if ((Get-GameProcess).Count -gt 0) { Message 'Ferme le jeu avant de changer les graphismes.' 'Graphismes DLSS 5' 'Warning'; return }
    $hw = $script:HardwareProfile
    if (-not $hw.IsNvidiaRtx) { Message 'DLSS 5 demande une carte NVIDIA RTX. Sur ta carte, le profil Qualité donne la meilleure image possible.' 'Graphismes DLSS 5' 'Information'; return }
    if (-not (Test-Dlss5Viable)) {
        $answer = [System.Windows.MessageBox]::Show($script:Window,(Get-UiTranslation $(('DLSS 5 Neural Rendering est trop lourd pour ' + $hw.GpuName + ' (' + $hw.VramGb + ' Go) : mesuré sur une RTX 4060, 6 à 9 vraies images par seconde en 1440p, puis Nebula Engine le coupe faute de mémoire vidéo. Les routes et les passants se chargent alors en retard.' + [Environment]::NewLine + [Environment]::NewLine + 'Nebula applique à la place le profil le plus beau qui reste fluide sur ta carte : DLSS Qualité, textures nettes, distance de vue et foule complètes, reflets hauts, DLSS 5 coupé' + ', Frame Generation 2× si ta carte la gère. Tes réglages actuels sont sauvegardés.' + [Environment]::NewLine + [Environment]::NewLine + 'Appliquer ?'))),(Get-UiTranslation $('Graphismes DLSS 5')),[System.Windows.MessageBoxButton]::YesNo,[System.Windows.MessageBoxImage]::Information)
        if ($answer -eq [System.Windows.MessageBoxResult]::Yes) { Apply-Dlss5Profile }
        return
    }
    $nr = Get-NeuralRenderingState
    $last = $null; try { $last = Get-LastSessionReport } catch { }
    if ($null -ne $last -and $last.NrDropped) {
        $go = [System.Windows.MessageBox]::Show($script:Window,(Get-UiTranslation $(('Attention : à ta dernière partie, Nebula Engine a coupé DLSS 5 au bout de quelques minutes, « mémoire vidéo insuffisante ». Sur ' + $hw.VramGb + ' Go, le modèle de DLSS 5 tient mal à côté du jeu.' + [Environment]::NewLine + [Environment]::NewLine + 'Nebula peut réessayer en libérant plus de mémoire (textures 2 niveaux en moins, réserve VRAM à 0, ray tracing coupé), sans garantie. Réessayer ?'))),(Get-UiTranslation $('Graphismes DLSS 5')),[System.Windows.MessageBoxButton]::YesNo,[System.Windows.MessageBoxImage]::Warning)
        if ($go -ne [System.Windows.MessageBoxResult]::Yes) { return }
    }
    $scale = if ([int]$hw.VramGb -eq 0 -or [int]$hw.VramGb -le 8) { '25 %' } elseif ([int]$hw.VramGb -le 12) { '50 %' } else { '75 %' }
    $plan = 'DLSS 5 Neural Rendering activé (intensité ' + $scale + ' pour ' + $hw.VramGb + ' Go), DLSS, Frame Generation 2× si ta carte la gère, Reflex, image sans flou' + $(if ([int]$hw.VramGb -le 8) { ', ray tracing gardé (le couper casse l''éclairage des intérieurs)' } else { '' }) + '. Tes réglages actuels sont sauvegardés : un bouton les remet.'
    if ($nr.Ready) {
        $answer = [System.Windows.MessageBox]::Show($script:Window,(Get-UiTranslation $(('Appliquer les graphismes DLSS 5 ?' + [Environment]::NewLine + $plan + [Environment]::NewLine + [Environment]::NewLine + 'DLSS 5 est expérimental : il embellit l''image mais coûte des FPS et peut montrer des défauts (visages, reflets).'))),(Get-UiTranslation $('Graphismes DLSS 5')),[System.Windows.MessageBoxButton]::YesNo,[System.Windows.MessageBoxImage]::Question)
        if ($answer -eq [System.Windows.MessageBoxResult]::Yes) { Apply-Dlss5Profile }
        return
    }
    $id = if ($hw.IsRtx50) { 'dlss-nr' } else { 'dlss-nr-compat' }
    $file = Join-Path (Join-Path $script:CoreRoot $script:VodkaRuntimePackages[$id].Folder) 'nvngx_dlssnr.dll'
    if (Test-Path -LiteralPath $file) { Message $nr.Hint 'Graphismes DLSS 5' 'Warning'; return }
    if ($nr.Hint -notmatch 'Il manque|il manque') { Message $nr.Hint 'Graphismes DLSS 5' 'Warning'; return }
    $answer = [System.Windows.MessageBox]::Show($script:Window,(Get-UiTranslation $(('Nebula va tout faire seul :' + [Environment]::NewLine + '1. télécharger DLSS 5 Neural Rendering (~711 Mo, même source et même empreinte SHA-256 que Nebula Engine), en arrière-plan;' + [Environment]::NewLine + '2. puis appliquer : ' + $plan + [Environment]::NewLine + [Environment]::NewLine + 'DLSS 5 est expérimental : il embellit l''image mais coûte des FPS. Continuer ?'))),(Get-UiTranslation $('Graphismes DLSS 5')),[System.Windows.MessageBoxButton]::YesNo,[System.Windows.MessageBoxImage]::Question)
    if ($answer -ne [System.Windows.MessageBoxResult]::Yes) { return }
    Install-VodkaRuntime $id 'home' -NoPrompt -Then { Apply-Dlss5Profile }
}

function Apply-Dlss5Profile {
    $backupDir = $script:ConfigBackupPath
    New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $current = if (Test-Path -LiteralPath $script:SettingsPath) { Read-Ini $script:SettingsPath } else { @{} }
    if (-not $current.ContainsKey('neural_rendering_scale') -or $null -eq (Get-LastDlss5Backup)) {
        if (Test-Path -LiteralPath $script:SettingsPath) { Copy-Item -LiteralPath $script:SettingsPath -Destination (Join-Path $backupDir "avant-dlss5-$stamp.ini") }
        Copy-Item -LiteralPath $script:ConfigPath -Destination (Join-Path $backupDir "avant-dlss5-$stamp.json")
    }
    Set-Page 'graphics'
    Apply-GraphicsPreset 'DLSS 5'
    Apply-SharpImage
    if (Save-CurrentSettings) {
        $viable = Test-Dlss5Viable
        Write-NebulaLog $(if ($viable) { 'Graphismes DLSS 5 appliqués.' } else { 'Graphismes nets appliqués (DLSS 5 trop lourd pour cette carte).' })
        Set-Page 'home'
        Message $(if ($viable) { 'Graphismes DLSS 5 prêts. Lance le jeu : F10 > Graphics montre « Neural Rendering ». Si l''image ou les FPS ne te plaisent pas, bouton « Revenir à mes réglages d''avant » sur l''accueil.' } else { 'Graphismes nets appliqués, DLSS 5 coupé. Si tu préfères tes anciens réglages, bouton « Revenir à mes réglages d''avant » sur l''accueil.' }) 'Graphismes DLSS 5' 'Information'
    } else { Set-Page 'home' }
}

function Get-LastDlss5Backup {
    if (-not (Test-Path -LiteralPath $script:ConfigBackupPath)) { return $null }
    # The newest backup from before the first DLSS 5 profile: repeated clicks made backups of the DLSS 5 picture
    # itself (1.7.0 / 1.8.0). Only that profile writes neural_rendering_scale, so such a file is not « before ».
    foreach ($json in @(Get-ChildItem -LiteralPath $script:ConfigBackupPath -Filter 'avant-dlss5-*.json' -File -ErrorAction SilentlyContinue | Sort-Object Name -Descending)) {
        $ini = [IO.Path]::ChangeExtension($json.FullName,'.ini')
        if (-not (Test-Path -LiteralPath $ini)) { return $json }
        $was = Read-Ini $ini
        if ([string]$was.neural_rendering -ne 'on' -and -not $was.ContainsKey('neural_rendering_scale')) { return $json }
    }
    return $null
}

function Test-Dlss5Viable {
    $hw = $script:HardwareProfile
    return [bool]($hw.IsNvidiaRtx -and [int]$hw.VramGb -ge 16)
}

function Restore-BeforeDlss5 {
    if ((Get-GameProcess).Count -gt 0) { Message 'Ferme le jeu avant de changer les graphismes.' 'Graphismes DLSS 5' 'Warning'; return }
    $json = Get-LastDlss5Backup
    if ($null -eq $json) { Message 'Aucune sauvegarde d''avant DLSS 5.' 'Graphismes DLSS 5' 'Information'; return }
    $ini = [IO.Path]::ChangeExtension($json.FullName,'.ini')
    $answer = [System.Windows.MessageBox]::Show($script:Window,(Get-UiTranslation $(('Remettre tes réglages du ' + $json.LastWriteTime.ToString('dd/MM HH:mm') + ' (avant DLSS 5) ? Les réglages actuels sont sauvegardés eux aussi.'))),(Get-UiTranslation $('Graphismes DLSS 5')),[System.Windows.MessageBoxButton]::YesNo,[System.Windows.MessageBoxImage]::Question)
    if ($answer -ne [System.Windows.MessageBoxResult]::Yes) { return }
    try {
        $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
        if (Test-Path -LiteralPath $script:SettingsPath) { Copy-Item -LiteralPath $script:SettingsPath -Destination (Join-Path $script:ConfigBackupPath "avec-dlss5-$stamp.ini") }
        Copy-Item -LiteralPath $script:ConfigPath -Destination (Join-Path $script:ConfigBackupPath "avec-dlss5-$stamp.json")
        if (Test-Path -LiteralPath $ini) { Copy-Item -LiteralPath $ini -Destination $script:SettingsPath -Force }
        $old = Get-Content -LiteralPath $json.FullName -Raw | ConvertFrom-Json
        foreach ($p in @($old.launch.PSObject.Properties)) { $script:Config.launch | Add-Member -NotePropertyName $p.Name -NotePropertyValue $p.Value -Force }
        Save-Json $script:ConfigPath $script:Config
        Rename-Item -LiteralPath $json.FullName -NewName ($json.Name -replace '^avant-dlss5-','restauré-avant-dlss5-')
        if (Test-Path -LiteralPath $ini) { Rename-Item -LiteralPath $ini -NewName ((Split-Path -Leaf $ini) -replace '^avant-dlss5-','restauré-avant-dlss5-') }
        $script:Ini = Read-Ini $script:SettingsPath
        Write-NebulaLog 'Réglages d''avant DLSS 5 remis.'
        Set-Page 'graphics'; Set-Page 'home'
        Message 'Tes réglages d''avant DLSS 5 sont remis.' 'Graphismes DLSS 5' 'Information'
    } catch { Message ('Retour impossible : ' + $_.Exception.Message) 'Graphismes DLSS 5' 'Error' }
}

# Reflex 2 Frame Warp (the engine 0.7.4+): RTX, nvngx_latewarp.dll in dlss\ or streamline\, an upscaler; DLSS FG only.
function Get-FrameWarpState {
    $hw = $script:HardwareProfile
    $dll = @((Join-Path $script:CoreRoot 'dlss\nvngx_latewarp.dll'),(Join-Path $script:CoreRoot 'streamline\nvngx_latewarp.dll')) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if (-not $hw.IsNvidiaRtx) { return [pscustomobject]@{ Ready=$false; Installable=$false; Hint='Indisponible : Reflex 2 Frame Warp demande une NVIDIA RTX.' } }
    if (-not $dll) { return [pscustomobject]@{ Ready=$false; Installable=$false; Hint='Ta carte est compatible, mais nvngx_latewarp.dll (signé NVIDIA) manque dans le dossier dlss. Nebula ne le télécharge plus : sa source n''est plus sûre.' } }
    return [pscustomobject]@{ Ready=$true; Installable=$false; Hint='Expérimental (Nebula Engine Beta) : tourne la vue 3D vers ta visée juste avant l''affichage, HUD intact. Demande un upscaler; marche seul ou avec la Frame Generation DLSS, pas avec celle de FSR/XeSS.' }
}

# Reads the engine's own log of the last session Nebula started and says what held the frame rate back:
# the card (time waiting for the GPU), the processor (time preparing frames), or the card's memory.
$script:SessionReportCache = $null
function Get-LastSessionReport {
    if ([string]::IsNullOrWhiteSpace([string]$script:LogPath) -or -not (Test-Path -LiteralPath $script:LogPath)) { return $null }
    $log = Get-ChildItem -LiteralPath $script:LogPath -Filter 'vodka-*.stderr.log' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($null -eq $log -or $log.Length -lt 1024) { return $null }
    $stamp = $log.FullName + '|' + $log.Length + '|' + $log.LastWriteTimeUtc.Ticks
    if ($null -ne $script:SessionReportCache -and $script:SessionReportCache.Stamp -eq $stamp) { return $script:SessionReportCache.Report }
    $report = Read-LastSessionReport $log
    $script:SessionReportCache = [pscustomobject]@{ Stamp = $stamp; Report = $report }
    return $report
}

# --- After each game: what went wrong, one correction tried at the next launch, then checked on that game ---------
# A correction is only a variable given to the engine for the launch: settings.ini and runtime-config.json are never
# written. One stutter correction at a time, so the next game tells whether it helped; one that did not is dropped.
$script:CareFixes = [ordered]@{
    'reflex-on'       = @{ Title='Reflex sur « Activé » au lieu de « Boost »'; Env=@{ LARP_REFLEX='on' }; Hitch=@('reflex_ms'); Crash=@()
                           Need={ [string]$script:Ini.reflex -eq 'boost' } }
    'images-2x'       = @{ Title='Frame Generation à 2x au lieu de 3x ou 4x'; Env=@{ LARP_FRAME_GENERATION='2x'; LARP_MFG_UNLOCKER=$null; NEBULA_MFG_FIXED=$null }; Hitch=@('gpu_wait_ms','present_ms'); Crash=@('gpu','freeze')
                           Need={ [string]$script:Ini.frame_generator -eq 'dlss' -and ([string]$script:Ini.frame_generation -in @('3x','4x') -or [bool]$script:Config.launch.useMfgUnlocker) -and ($script:HardwareProfile.IsRtx40 -or $script:HardwareProfile.NativeMfg) } }
    'images-coupees'  = @{ Title='Frame Generation coupée'; Env=@{ LARP_FRAME_GENERATION='off'; LARP_MFG_UNLOCKER=$null; NEBULA_MFG_FIXED=$null }; Hitch=@(); Crash=@('gpu')
                           Need={ [string]$script:Ini.frame_generation -in @('2x','3x','4x') } }
    'dessin-prioritaire' = @{ Title='Commandes de dessin prioritaires sur le processeur'; Env=@{ LARP_RECORD_PRIORITY='1' }; Hitch=@('thin_wait_ms','prep_ms'); Crash=@()
                           Need={ -not [bool]$script:Config.launch.recordPriority -and (Test-EngineFeature 'LARP_RECORD_PRIORITY') } }
    'shaders-avant'   = @{ Title='Shaders préparés avant de jouer'; Env=@{ LARP_LAZY_PIPELINES='0' }; Hitch=@('pso_wait_ms'); Crash=@()
                           Need={ [bool]$script:Config.launch.lazyPipelines } }
    'garde-liste'     = @{ Title='Garde anti-crash du jeu'; Env=@{ LARP_INSTANCE_LIST_GUARD='1' }; Hitch=@(); Crash=@('game')
                           Need={ -not [bool]$script:Config.launch.instanceListGuard -and (Test-EngineFeature 'LARP_INSTANCE_LIST_GUARD') } }
    'sans-mods'       = @{ Title='Partie sans aucun mod'; Env=@{ LARP_NO_MODS='1' }; Hitch=@(); Crash=@('mod')
                           Need={ [bool]$script:LocalSettings.modsEnabled } }
}
$script:CareMinutes = 5.0
$script:CareNote = $null

function Read-CareNote {
    if ($null -ne $script:CareNote) { return $script:CareNote }
    $note = [pscustomobject]@{ auto=$false; reviewed=''; launchLog=''; launchIds=@(); said=@(); offer=$null; items=@() }
    $file = Join-Path $script:AppDataPath 'bilan-parties.json'
    if (Test-Path -LiteralPath $file -PathType Leaf) {
        try {
            $kept = Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($name in @('auto','reviewed','launchLog','offer')) { if ($null -ne $kept.$name) { $note.$name = $kept.$name } }
            foreach ($name in @('launchIds','said','items')) { $note.$name = @($kept.$name | Where-Object { $null -ne $_ }) }
        } catch { Write-NebulaLog ('Bilan des parties illisible, repris à zéro : ' + $_.Exception.Message) }
    }
    $note.items = @($note.items | Where-Object { $script:CareFixes.Contains([string]$_.id) })
    $script:CareNote = $note
    return $note
}
function Save-CareNote { try { Save-Json (Join-Path $script:AppDataPath 'bilan-parties.json') $script:CareNote } catch { Write-NebulaLog ('Bilan des parties non enregistré : ' + $_.Exception.Message) } }

# The corrections of the next launch: those on trial or kept that the settings still call for.
function Get-CareActive {
    $note = Read-CareNote
    return @($note.items | Where-Object { $_.state -in @('trial','kept') -and (& $script:CareFixes[[string]$_.id].Need) })
}

# The correction to try for these causes, the first one neither in use, nor found useless, nor refused this week.
function Find-CareFix([string]$Kind,[string[]]$Causes) {
    $note = Read-CareNote
    foreach ($cause in $Causes) {
        foreach ($id in $script:CareFixes.Keys) {
            $fix = $script:CareFixes[$id]
            if (@($fix[$Kind]) -notcontains $cause) { continue }
            $was = @($note.items | Where-Object { $_.id -eq $id })[0]
            if ($null -ne $was -and ($was.state -ne 'refused' -or [DateTime]$was.at -gt (Get-Date).AddDays(-7))) { continue }
            if (& $fix.Need) { return [pscustomobject]@{ id=$id; kind=$Kind; cause=$cause } }
        }
    }
    return $null
}

function Add-CareItem($Offer,[string]$State) {
    $note = Read-CareNote
    $note.items = @($note.items | Where-Object { $_.id -ne $Offer.id }) + [pscustomobject]@{ id=[string]$Offer.id; kind=[string]$Offer.kind; cause=[string]$Offer.cause; state=$State; before=$Offer.before; fps=$Offer.fps; after=$null; games=0; at=(Get-Date).ToString('o') }
    $note.offer = $null; Save-CareNote
    Write-NebulaLog ('Bilan des parties : ' + $script:CareFixes[[string]$Offer.id].Title + ' -> ' + $State)
}

# Reads the last game once: checks the correction it was played with, then looks for the next one.
function Update-CareReview($Session) {
    $note = Read-CareNote
    if ((Get-GameProcess).Count -gt 0) { return }
    $log = Get-ChildItem -LiteralPath $script:LogPath -Filter 'vodka-*.stderr.log' -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -gt 0 } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($null -eq $log -or $note.reviewed -eq $log.Name) { return }
    $crash = $null
    $all = Get-RecentLogCrashes
    if ($all.Count -gt 0 -and $all[$all.Count - 1].When -eq $log.LastWriteTime) { $crash = $all[$all.Count - 1] }
    $minutes = 0.0; $total = 0; $rate = 0.0; $fps = 0.0; $causes = @()
    if ($null -ne $Session -and $Session.When -eq $log.LastWriteTime) {
        $minutes = [double]$Session.PlayMinutes; $fps = [double]$Session.AvgFps
        foreach ($k in $Session.PlayCauses.Keys) { $total += [int]$Session.PlayCauses[$k] }
        if ($minutes -gt 0) { $rate = [Math]::Round($total / $minutes,1) }
        $causes = @($Session.PlayCauses.GetEnumerator() | Where-Object { $_.Key -ne 'other' -and $_.Value -ge 20 -and $_.Value -ge 0.25 * $total } | Sort-Object Value -Descending | ForEach-Object { [string]$_.Key })
    }
    $said = New-Object 'System.Collections.Generic.List[string]'
    $played = @(); if ([string]$note.launchLog -eq $log.Name) { $played = @($note.launchIds) }
    foreach ($item in @($note.items | Where-Object { $_.state -eq 'trial' -and $played -contains $_.id })) {
        $title = $script:CareFixes[[string]$item.id].Title
        if ($item.kind -eq 'Crash') {
            if ($null -ne $crash -and $crash.Cause -eq $item.cause) { $item.state = 'useless'; [void]$said.Add($title + ' : le même crash est revenu, correction retirée.') }
            elseif ($null -eq $crash -and $minutes -ge 10) {
                $item.games = [int]$item.games + 1
                if ($item.games -ge 3) { $item.state = 'kept'; [void]$said.Add($title + ' : 3 parties sans ce crash, correction gardée.') }
                else { [void]$said.Add($title + ' : ' + $item.games + ' partie(s) sans ce crash. Il en faut 3 pour la garder.') }
            }
        } elseif ($null -ne $crash) { [void]$said.Add($title + ' : la partie a crashé, essai à refaire.') }
        elseif ($minutes -lt $script:CareMinutes) { [void]$said.Add($title + ' : partie trop courte pour juger, essai à refaire.') }
        else {
            $item.after = $rate
            $figures = ('{0:0.#} saccades par minute avant, {1:0.#} après ; {2:0} vraies images par seconde avant, {3:0} après' -f [double]$item.before,$rate,[double]$item.fps,$fps)
            # Two games are never the same drive: only a clear change counts, and not one paid for in frames.
            if ($rate -le 0.7 * [double]$item.before -and $fps -ge 0.9 * [double]$item.fps) { $item.state = 'kept'; [void]$said.Add($title + ' : ça aide (' + $figures + '), correction gardée.') }
            else { $item.state = 'useless'; [void]$said.Add($title + ' : ça n''aide pas (' + $figures + '), correction retirée.') }
        }
    }
    $note.offer = $null; $offer = $null
    if ($null -ne $crash) {
        # The driver setting is a repair of its own, with its button on this page: it comes before any trial.
        if ($crash.Cause -eq 'gpu' -and (Get-ShaderHeapState) -eq 'missing') { [void]$said.Add('Le réglage NVIDIA anti-crash a disparu : remets-le avec le bouton plus bas, avant d''essayer autre chose.') }
        elseif ($crash.Cause -eq 'memory-lock' -and [string]$script:VodkaVersion -like '1.*') { [void]$said.Add('Le moteur installé maintenant corrige cette cause.') }
        else { $offer = Find-CareFix 'Crash' @([string]$crash.Cause) }
        if ($null -eq $offer -and $said.Count -eq 0) { [void]$said.Add('Pas de correction automatique connue pour ce crash. Sa cause est détaillée plus bas.') }
    } elseif ($minutes -ge $script:CareMinutes -and $rate -ge 1 -and @($note.items | Where-Object { $_.kind -eq 'Hitch' -and $_.state -eq 'trial' }).Count -eq 0) {
        $offer = Find-CareFix 'Hitch' $causes
        if ($null -eq $offer -and $causes.Count -gt 0) { [void]$said.Add($(if (@($note.items | Where-Object { $_.kind -eq 'Hitch' -and $_.cause -eq $causes[0] }).Count -gt 0) { 'Pas d''autre correction à essayer pour cette cause.' } else { 'Pas de correction automatique pour cette cause. ' + $script:HitchCauseText[$causes[0]][2] })) }
    }
    if ($null -ne $offer) { $offer | Add-Member -NotePropertyName before -NotePropertyValue $rate; $offer | Add-Member -NotePropertyName fps -NotePropertyValue $fps }
    $head = $(if ($null -ne $crash) { 'Ta dernière partie a crashé : ' + $(switch ($crash.Cause) { 'gpu' { 'la carte graphique ou son pilote a cessé de répondre.' } 'freeze' { 'le jeu est resté bloqué trop longtemps.' } 'mod' { 'un mod est en cause (' + $crash.Mod + ').' } 'game' { 'l''erreur vient du code du jeu.' } 'memory-lock' { 'le ray tracing du moteur a ouvert une donnée disparue.' } default { 'l''erreur vient de ' + $crash.Module + '.' } }) }
              elseif ($minutes -lt $script:CareMinutes) { '' }
              elseif ($rate -lt 1) { 'Ta dernière partie était propre : ' + $total + ' saccades en ' + [Math]::Round($minutes) + ' minutes de jeu.' }
              else { 'Ta dernière partie : ' + $total + ' saccades en ' + [Math]::Round($minutes) + ' minutes de jeu, à ' + [Math]::Round($fps) + ' vraies images par seconde' + $(if ($causes.Count -gt 0) { ', surtout à cause de : ' + $script:HitchCauseText[$causes[0]][0] + '.' } else { ', sans cause principale.' }) })
    $note.said = @(@($head) + @($said) | Where-Object { $_ }); $note.reviewed = $log.Name; $note.offer = $offer
    Save-CareNote
    foreach ($line in $note.said) { Write-NebulaLog ('Bilan de la partie : ' + $line) }
    if ($null -ne $offer -and [bool]$note.auto) { Add-CareItem $offer 'trial' }
}

function Show-CareCard {
    if ($null -eq $script:CareHost) { return }
    $script:CareHost.Children.Clear()
    $note = Read-CareNote; $active = Get-CareActive
    if (@($note.said).Count -eq 0 -and $null -eq $note.offer -and @($active).Count -eq 0) { return }
    $p=Panel 18 '#8B6CFF'; $s=New-Object System.Windows.Controls.StackPanel
    $lines=@($note.said)
    [void]$s.Children.Add((Txt $(if ($lines.Count -gt 0) { $lines[0] } else { 'Corrections de Nebula' }) 16 '#FFFFFF' 'SemiBold'))
    foreach ($line in @($lines | Select-Object -Skip 1)) { $t=Txt $line 13 '#D8E0E9'; $t.TextWrapping='Wrap'; $t.Margin=[System.Windows.Thickness]::new(0,4,0,0); [void]$s.Children.Add($t) }
    if ($null -ne $note.offer) {
        $t=Txt ('Essayer à la prochaine partie : ' + $script:CareFixes[[string]$note.offer.id].Title + ' ?') 14 '#FFFFFF' 'SemiBold'; $t.TextWrapping='Wrap'; $t.Margin=[System.Windows.Thickness]::new(0,12,0,0); [void]$s.Children.Add($t)
        $t=Txt 'Tes réglages ne sont pas modifiés. Nebula compare ensuite les deux parties et retire la correction si elle n''aide pas. Pendant l''essai, cette option ne bouge pas dans F10.' 12 '#A0ADBF'; $t.TextWrapping='Wrap'; $t.Margin=[System.Windows.Thickness]::new(0,3,0,10); [void]$s.Children.Add($t)
        $row=New-Object System.Windows.Controls.StackPanel; $row.Orientation='Horizontal'
        $yes=Button 'Oui' { Add-CareItem (Read-CareNote).offer 'trial'; Show-CareCard } $true; $yes.Margin=[System.Windows.Thickness]::new(0,0,8,0); $yes.Padding=[System.Windows.Thickness]::new(28,9,28,9)
        $no=Button 'Non' { Add-CareItem (Read-CareNote).offer 'refused'; Show-CareCard }; $no.Margin=[System.Windows.Thickness]::new(0); $no.Padding=[System.Windows.Thickness]::new(24,9,24,9)
        [void]$row.Children.Add($yes); [void]$row.Children.Add($no); [void]$s.Children.Add($row)
    }
    foreach ($item in @($active)) {
        $line=New-Object System.Windows.Controls.DockPanel; $line.Margin=[System.Windows.Thickness]::new(0,12,0,0)
        $id=[string]$item.id
        $off=Button 'Retirer' ({ Remove-CareItem $id }.GetNewClosure()); $off.Margin=[System.Windows.Thickness]::new(12,0,0,0); $off.Padding=[System.Windows.Thickness]::new(16,6,16,6); [System.Windows.Controls.DockPanel]::SetDock($off,'Right'); [void]$line.Children.Add($off)
        $t=Txt ($script:CareFixes[$id].Title + $(if ($item.state -eq 'kept') { ' : gardée, active à chaque partie.' } else { ' : à l''essai à la prochaine partie.' })) 13 '#C4B0FF' 'SemiBold'; $t.VerticalAlignment='Center'; $t.TextWrapping='Wrap'; [void]$line.Children.Add($t)
        [void]$s.Children.Add($line)
    }
    $auto=New-Object System.Windows.Controls.CheckBox; $auto.Content=(Get-UiTranslation $('Corriger tout seul, sans me demander')); $auto.IsChecked=[bool]$note.auto; $auto.Margin=[System.Windows.Thickness]::new(0,14,0,0); $auto.FontSize=13
    $auto.Foreground=[System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromRgb(216,224,233))
    $auto.Add_Click({ param($sender,$e) $n=Read-CareNote; $n.auto=[bool]$sender.IsChecked; if ($n.auto -and $null -ne $n.offer) { Add-CareItem $n.offer 'trial' } else { Save-CareNote }; Show-CareCard })
    [void]$s.Children.Add($auto)
    $p.Child=$s; [void]$script:CareHost.Children.Add($p)
}
function Remove-CareItem([string]$Id) {
    foreach ($item in @((Read-CareNote).items | Where-Object { $_.id -eq $Id })) { $item.state='refused'; $item.at=(Get-Date).ToString('o') }
    Save-CareNote; Show-CareCard
}

# What the launch adds for the corrections in use, and the note of which ones this game is played with.
function Add-CareEnvironment($Environment,[string]$LogName) {
    $active = @(Get-CareActive); $note = Read-CareNote
    foreach ($item in $active) {
        $fix = $script:CareFixes[[string]$item.id]
        foreach ($name in $fix.Env.Keys) { $Environment[$name] = $fix.Env[$name] }
        Write-NebulaLog ('Correction de Nebula pour cette partie : ' + $fix.Title)
    }
    $note.launchLog = $LogName; $note.launchIds = @($active | ForEach-Object { [string]$_.id }); $note.offer = $null
    Save-CareNote
}

# Once the game Nebula started has ended, its window comes back with the review of that game.
$script:FullScreen = $false
# 'work': all of the screen but the taskbar; 'full': all of it; 'normal': the window as it was. (A window without Windows' own frame covers the taskbar
# when it is maximized, so its size is held to the screen's work area for 'work'.)
function Set-WindowSize([string]$Size) {
    $w = $script:Window; $script:FullScreen = ($Size -eq 'full')
    if ($w.WindowState -eq 'Maximized') { $w.WindowState = 'Normal' }
    $w.MaxWidth = [double]::PositiveInfinity; $w.MaxHeight = [double]::PositiveInfinity
    if ($Size -eq 'normal') { return }
    if ($Size -eq 'work') {
        $area = [System.Windows.Forms.Screen]::FromHandle([System.Windows.Interop.WindowInteropHelper]::new($w).Handle).WorkingArea
        $dpi = [System.Windows.Media.VisualTreeHelper]::GetDpi($w)
        $w.MaxWidth = [math]::Max($w.MinWidth,$area.Width / $dpi.DpiScaleX); $w.MaxHeight = [math]::Max($w.MinHeight,$area.Height / $dpi.DpiScaleY)
    }
    $w.WindowState = 'Maximized'
}
function Start-CareWatch($Process) {
    if ($null -ne $script:CareTimer) { $script:CareTimer.Stop() }
    $script:CareProcess = $Process
    $script:CareTimer = New-Object System.Windows.Threading.DispatcherTimer; $script:CareTimer.Interval = [TimeSpan]::FromSeconds(3)
    $script:CareTimer.Add_Tick({
        try {
            if ($null -ne $script:CareProcess -and -not $script:CareProcess.HasExited) { return }
            if ((Get-GameProcess).Count -gt 0) { return }
            $script:CareTimer.Stop(); $script:CareProcess = $null
            try { Set-NebulaCardUse $false } catch { }
            if ([string]$script:Window.WindowState -eq 'Minimized') { [System.Windows.SystemCommands]::RestoreWindow($script:Window) }
            Set-Page 'home'
        } catch { $script:CareTimer.Stop(); Write-NebulaLog ('Bilan de la partie impossible : ' + $_.Exception.Message) }
    })
    $script:CareTimer.Start()
}
$script:CareHost=$null; $script:CareTimer=$null; $script:CareProcess=$null

$script:HitchCauseText = @{
    present_ms   = @('Affichage','l''image attend son tour pour l''écran (V-Sync, Frame Generation, rythme de l''écran)','Une limite de FPS un peu sous la fréquence de l''écran ou G-Sync aide; ce n''est pas une question de VRAM.')
    thin_wait_ms = @('Commandes de dessin','le processeur traduit les commandes du jeu pour la carte, et l''image les attend','Plus il y a d''objets, plus c''est long : foule et trafic plus bas, et pas de programme lourd ouvert pendant le jeu.')
    prep_ms      = @('Processeur','le processeur a mis trop longtemps à préparer l''image (scripts, trafic, piétons)','Foule et trafic plus bas, et pas de programme lourd ouvert pendant le jeu.')
    gpu_wait_ms  = @('Carte graphique','la carte graphique était encore occupée sur l''image d''avant','DLSS en Équilibré, reflets ou ombres un cran plus bas.')
    reflex_ms    = @('Reflex','NVIDIA Reflex a retenu l''image pour garder une latence basse','Normal en petit nombre; si c''est fréquent, Reflex « on » au lieu de « boost ».')
    pso_wait_ms  = @('Shaders','un shader se préparait (premier passage dans un lieu)','Disparaît en rejouant au même endroit; laisse la préparation des pipelines en Équilibré.')
    copies_ms    = @('Copies mémoire','des données passaient vers la carte graphique','Signe de VRAM serrée : garde-fou VRAM ou textures un niveau plus bas.')
    heapfeed_ms  = @('Mémoire de la carte','Nebula Engine réorganisait la mémoire de la carte','Signe de VRAM serrée : garde-fou VRAM.')
    other        = @('Autre','aucune partie de l''image n''a pris plus de 5 ms seule','Rien de précis à régler.')
}

# the engine's crashes.log: one block per crash ("unix time N, process P", "unhandled exception CODE at MODULE+OFFSET", a stack).
# Tells whether a mod module (Zenix, ViceHook, Menyoo) is on the crashing stack or only the game's own code.
function Restore-RayTracing {
    if ((Get-GameProcess).Count -gt 0) { Message 'Ferme le jeu avant de changer le ray tracing.' 'Ray tracing' 'Warning'; return }
    New-Item -ItemType Directory -Path $script:ConfigBackupPath -Force | Out-Null
    Copy-Item -LiteralPath $script:ConfigPath -Destination (Join-Path $script:ConfigBackupPath ('launcher-config-avant-rt-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.json'))
    $script:Config.launch.rt = 'hardware'
    Save-Json $script:ConfigPath $script:Config
    if ($script:Controls.ContainsKey('rt')) { Select-Combo $script:Controls.rt 'hardware' }
    Write-NebulaLog 'Ray tracing remis en Matériel (bouton de l''accueil); copie de la configuration d''avant dans config-backups.'
    Message 'Ray tracing remis en « Matériel » pour la prochaine partie. Le reste de tes réglages ne change pas; la configuration d''avant est copiée dans config-backups.' 'Ray tracing'
    Set-Page 'home'
}

# What stopped the game, told from the end of one engine log. $null: the session ended without a crash.
# Cause: memory-lock (a missing resource opened by the ray tracing compaction, fixed in Nebula Fusion), freeze (the
# title's own watchdog, which writes to address 0 when a thread stays blocked), gpu, mod, game, engine, other.
function Get-LogCrash([string]$Text) {
    $at = [regex]::Match($Text,'unhandled exception (0x[0-9a-fA-F]+) at ([^+\s]+)\+(0x[0-9a-fA-F]+)(?: \((read|write) (0x[0-9a-fA-F]+))?')
    if (-not $at.Success) {
        if ($Text -match 'ERROR larp_gpu[^\r\n]*device removed') { return [pscustomobject]@{ Cause='gpu'; Module='carte graphique'; Mod='' } }
        return $null
    }
    $module = $at.Groups[2].Value; $offset = $at.Groups[3].Value
    $frames = @([regex]::Matches($Text.Substring($at.Index),'(?m)^\s+#(\d+)\s+([^+\s]+)\+(0x[0-9a-fA-F]+)'))
    $stack = New-Object 'System.Collections.Generic.List[object]'
    foreach ($f in $frames) { if ($stack.Count -gt 0 -and $f.Groups[1].Value -eq '0') { break }; [void]$stack.Add($f) }
    $mod = @($stack | ForEach-Object { $_.Groups[2].Value } | Where-Object { $_ -match '(?i)viper|zenix|kerosene|vicehook|menyoo|mfgunlocker|rtxmfg|\.asi$' } | Select-Object -First 1)
    $cause = if ($module -like 'vodka*' -and @($stack | Where-Object { $_.Groups[2].Value -like 'larp-image*' -and $_.Groups[3].Value -eq '0x51aae3' }).Count -gt 0) { 'memory-lock' }
             elseif ($mod.Count -gt 0) { 'mod' }
             elseif ($module -like 'larp-image*' -and $at.Groups[4].Value -eq 'write' -and $at.Groups[5].Value -eq '0x0' -and @('0x2215c35','0x29e0880') -contains $offset) { 'freeze' }
             elseif ($module -like 'larp-image*') { 'game' }
             elseif ($module -match '(?i)^(vodka|larp)') { 'engine' }
             elseif ($module -match '(?i)^(nvwgf2|nvoglv|nvgpucomp|amdxc|atidxx|igd)') { 'gpu' }
             else { 'other' }
    return [pscustomobject]@{ Cause=$cause; Module=$module; Mod=$(if ($mod.Count -gt 0) { [string]$mod[0] } else { '' }) }
}

# The crashes of the last seven days, read in the engine's logs (crashes.log is not written any more by every engine).
$script:LogCrashCache = @{}
function Get-RecentLogCrashes {
    $found = New-Object 'System.Collections.Generic.List[object]'
    $since = (Get-Date).AddDays(-7)
    foreach ($log in @(Get-ChildItem -LiteralPath $script:LogPath -Filter 'vodka-*.stderr.log' -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt $since -and $_.Length -gt 0 } | Sort-Object LastWriteTime)) {
        $key = $log.Name + '|' + $log.Length
        if (-not $script:LogCrashCache.ContainsKey($key)) {
            $crash = $null
            try {
                $fs = [IO.FileStream]::new($log.FullName,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete)
                try { if ($fs.Length -gt 262144) { [void]$fs.Seek(-262144,[IO.SeekOrigin]::End) }; $text = [IO.StreamReader]::new($fs,[Text.Encoding]::UTF8).ReadToEnd() } finally { $fs.Dispose() }
                $crash = Get-LogCrash ($text -replace ([string][char]27 + '\[[0-9;]*m'),'')
            } catch { Write-NebulaLog ('Journal illisible pour les crashs : ' + $log.Name) }
            $script:LogCrashCache[$key] = $crash
        }
        $c = $script:LogCrashCache[$key]
        if ($null -ne $c) { [void]$found.Add([pscustomobject]@{ When=$log.LastWriteTime; Cause=$c.Cause; Module=$c.Module; Mod=$c.Mod }) }
    }
    return ,$found
}

function Get-CrashSummary {
    $recentLogs = Get-RecentLogCrashes
    if ($recentLogs.Count -gt 0) {
        $last = $recentLogs[$recentLogs.Count - 1]
        $where = switch ($last.Cause) {
            'memory-lock' { 'pendant le ray tracing : le moteur a ouvert une donnée 3D qui n''existait plus' }
            'freeze'      { 'le jeu est resté bloqué trop longtemps et s''est fermé lui-même' }
            'gpu'         { 'la carte graphique ou son pilote a cessé de répondre' }
            'mod'         { 'dans un mod (' + $last.Mod + ')' }
            'game'        { 'dans le code du jeu lui-même, aucun mod dans la pile' }
            'engine'      { 'dans le moteur' }
            default       { 'dans ' + $last.Module }
        }
        $fixed = ([string]$script:EngineName -in @('Nebula Fusion','Ancien moteur') -or [string]$script:VodkaVersion -like '1.*')
        $tip = switch ($last.Cause) {
            'memory-lock' { if ($fixed) { 'Le moteur choisi corrige cette cause.' } else { 'Nebula Fusion corrige cette cause : page Moteur, « Utiliser ce moteur ».' } }
            'freeze'      { 'Coupe le MFG-Unlocker s''il est actif, et ferme les programmes lourds avant de jouer.' }
            'gpu'         { if ((Get-ShaderHeapState) -eq 'missing') { 'Le réglage NVIDIA de mémoire des shaders a disparu : remets-le avec le bouton de l''accueil.' } else { 'Ferme les programmes lourds avant de jouer. Si ça revient, coupe la Frame Generation pour une partie : on saura si elle est en cause.' } }
            'mod'         { 'Retire ce mod pour une partie : on saura s''il est en cause.' }
            default       { 'Note ce que tu faisais juste avant : cette cause n''a pas encore de correction connue.' }
        }
        return [pscustomobject]@{ Total=$recentLogs.Count; Week=$recentLogs.Count; Last=$last.When; Where=$where; Tip=$tip; Cause=$last.Cause }
    }
    $file = Join-Path ([string]$script:Config.paths.dataDir) '7952987A\crashes.log'
    if (-not (Test-Path -LiteralPath $file)) { return $null }
    $crashes = New-Object 'System.Collections.Generic.List[object]'
    $cur = $null
    foreach ($line in [IO.File]::ReadLines($file)) {
        if ($line -match '^unix time (\d+), process (\d+)') {
            $cur = [pscustomobject]@{ When=[DateTimeOffset]::FromUnixTimeSeconds([long]$Matches[1]).LocalDateTime; Module=''; Mods=New-Object 'System.Collections.Generic.List[string]' }
            [void]$crashes.Add($cur)
        } elseif ($null -ne $cur -and $line -match 'unhandled exception (0x[0-9a-fA-F]+) at ([^+\s]+)') {
            $cur.Module = $Matches[2]
        } elseif ($null -ne $cur -and $line -match '^\s+#\d+\s+([^+\s]+)\+') {
            $m = $Matches[1]
            if ($m -match '(?i)zenix|kerosene|vicehook|menyoo|\.asi$' -and -not $cur.Mods.Contains($m)) { [void]$cur.Mods.Add($m) }
        }
    }
    if ($crashes.Count -eq 0) { return $null }
    $recent = @($crashes | Where-Object { $_.When -gt (Get-Date).AddDays(-7) })
    $last = $crashes[$crashes.Count - 1]
    $where = if ($last.Mods.Count -gt 0) { 'un mod est dans la pile du crash (' + ($last.Mods -join ', ') + ')' }
             elseif ($last.Module -like 'larp-image*') { 'dans le code du jeu lui-même, aucun mod dans la pile' }
             elseif ($last.Module -like 'vodka*' -or $last.Module -like 'larp*') { 'dans Nebula Engine' }
             else { 'dans ' + $last.Module }
    $tip = if ($last.Mods.Count -gt 0) { 'Note ce que tu faisais dans le menu juste avant et dis-le : le mod en cause est connu.' }
           elseif (-not [bool]$script:Config.launch.instanceListGuard) { 'Essaie la case « Garde anti-crash : liste d''instances » (Graphiques > Performances). Elle corrige un débordement connu du jeu 1.0.2.1, une des causes possibles de crash dans le code du jeu : ce n''est pas prouvé que ce soit le tien.' }
           else { 'Le garde anti-crash est déjà actif : ce crash a une autre cause dans le jeu.' }
    return [pscustomobject]@{ Total=$crashes.Count; Week=$recent.Count; Last=$last.When; Where=$where; Tip=$tip; Cause='' }
}

function Read-LastSessionReport($log) {
    $fps = New-Object 'System.Collections.Generic.List[double]'; $prep = New-Object 'System.Collections.Generic.List[double]'
    $gpuWait = New-Object 'System.Collections.Generic.List[double]'; $hitches = 0; $cardMb = 0; $budgetMb = 0
    $nrDropped = $false; $nrOn = $false; $lowRamMb = 0; $maxGenerated = 0; $nrModel = ''; $rtOff = $false; $nrPaused = ''
    $inv = [Globalization.CultureInfo]::InvariantCulture
    $causeKeys = @('present_ms','thin_wait_ms','prep_ms','gpu_wait_ms','reflex_ms','pso_wait_ms','copies_ms','heapfeed_ms')
    $causeCount = @{}; $causeMs = @{}; foreach ($k in $causeKeys + @('other')) { $causeCount[$k] = 0; $causeMs[$k] = 0.0 }
    $estGb = 0.0
    $playMinutes = 0.0; $playAt = [DateTime]::MinValue; $playCount = @{}; foreach ($k in $causeCount.Keys) { $playCount[$k] = 0 }
    $slowLists = 0; $slowWork = 0.0; $slowQueue = 0.0; $slowIdle = 0.0
    $logLines = New-Object 'System.Collections.Generic.List[string]'
    $fs = [IO.FileStream]::new($log.FullName,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete)
    try { $sr = [IO.StreamReader]::new($fs); while ($null -ne ($l0 = $sr.ReadLine())) { $logLines.Add($l0) } } finally { $fs.Dispose() }
    foreach ($raw in $logLines) {
        if ($raw.IndexOf('larp_gpu::',[StringComparison]::Ordinal) -lt 0) { continue }
        $line = $raw -replace "`e\[[0-9;]*m",''
        if ($line -match 'larp_gpu::host: ([0-9.]+) fps, [0-9.]+ ms/frame \(([0-9.]+) ms preparing' -and $line -notmatch ', \d{1,3} draws/frame') { [void]($line -match 'larp_gpu::host: ([0-9.]+) fps, [0-9.]+ ms/frame \(([0-9.]+) ms preparing'); [void]$fps.Add([double]::Parse($Matches[1],$inv)); [void]$prep.Add([double]::Parse($Matches[2],$inv))
            if ($line -match '(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d)') { $at = [DateTime]::ParseExact($Matches[1],'yyyy-MM-ddTHH:mm:ss',$inv); $gap = ($at - $playAt).TotalSeconds; if ($gap -gt 0 -and $gap -le 30) { $playMinutes += $gap / 60 }; $playAt = $at }
        }
        elseif ($line -match 'hitch: .*gpu_wait_ms=([0-9.]+)') {
            $hitches++; [void]$gpuWait.Add([double]::Parse($Matches[1],$inv))
            # The part of the late frame that took longest is its cause (the engine logs each part in ms).
            $top = 'other'; $topMs = 5.0
            foreach ($k in $causeKeys) { if ($line -match (' ' + $k + '=([0-9.]+)')) { $v = [double]::Parse($Matches[1],$inv); if ($v -gt $topMs) { $top = $k; $topMs = $v } } }
            $causeCount[$top]++
            # Menus and loading draw next to nothing: their late frames are no stutter in the game.
            if ($line -notmatch ' draws=\d{1,3} ') { $playCount[$top]++ }
            if ($line -match 'dt_ms=([0-9.]+)') { $causeMs[$top] += [double]::Parse($Matches[1],$inv) }
        }
        elseif ($line -match 'translate_overlap_us=(\d+) .*uncovered_us=(\d+) queue_overlap_us=(\d+)') {
            # Nebula Engine 0.20: what the image really waited for in its slowest command list.
            $slowLists++; $slowWork += [double]$Matches[1]; $slowQueue += [double]$Matches[3]; $slowIdle += [math]::Max(0.0,[double]$Matches[2] - [double]$Matches[3])
        }
        elseif ($line -match 'config_fit=\w+ est_gb=([0-9.]+)') { $estGb = [double]::Parse($Matches[1],$inv) }
        elseif ($line -match 'card_mb=(\d+) budget_mb=(\d+)') { $c=[int]$Matches[1]; if ($c -gt $cardMb) { $cardMb=$c; $budgetMb=[int]$Matches[2] } }
        elseif ($line -match 'neural rendering: off for the rest of the run') { $nrDropped = $true }
        elseif ($line -match 'neural rendering: selected runtime') { $nrOn = $true }
        elseif ($line -match 'host ray tracing: LARP_RT=off') { $rtOff = $true }
        elseif ($line -match 'neural rendering: feature made .* model=(\d+x\d+)') { $nrModel = $Matches[1] }
        elseif ($line -match 'neural rendering: paused for (.+)$') { $nrPaused = $Matches[1].Trim() }
        elseif ($line -match 'neural rendering: resuming') { $nrPaused = '' }
        elseif ($line -match 'low Windows memory headroom.*avail_phys_mb=(\d+)') { $m=[int]$Matches[1]; if ($lowRamMb -eq 0 -or $m -lt $lowRamMb) { $lowRamMb = $m } }
        elseif ($line -match 'frame generation: on, (\d+) generated to each frame') { $g=[int]$Matches[1]; if ($g -gt $maxGenerated) { $maxGenerated = $g } }
    }
    if ($fps.Count -lt 3) { return $null }
    $median = { param($list) $s = @($list | Sort-Object); if ($s.Count -eq 0) { 0 } else { $s[[int][Math]::Floor($s.Count / 2)] } }
    $settled = @($fps | Select-Object -Skip ([Math]::Min(2,$fps.Count - 1)))
    $avg = ($settled | Measure-Object -Average).Average; $low = ($settled | Measure-Object -Minimum).Minimum
    $frameMs = 1000.0 / [Math]::Max(1.0,$avg); $prepMs = & $median $prep; $waitMs = & $median $gpuWait
    $tips = New-Object 'System.Collections.Generic.List[string]'; $verdict = 'équilibrée'
    if ($budgetMb -gt 0 -and $cardMb -ge 0.92 * $budgetMb) { $verdict = 'limitée par la mémoire de la carte'; [void]$tips.Add('VRAM presque pleine (' + $cardMb + ' / ' + $budgetMb + ' Mo) : bouton « Garde-fou » de Graphiques, ou textures un niveau en dessous.') }
    if ($waitMs -ge 10 -or ($prepMs -lt 0.35 * $frameMs -and $avg -lt 45)) {
        $verdict = 'limitée par la carte graphique'
        [void]$tips.Add('Le GPU est le frein : upscaler en Équilibré (le ray tracing reste en Matériel : le couper casse l''éclairage des intérieurs), Ray Reconstruction coupée, sortie à la taille de l''écran.')
    } elseif ($prepMs -ge 0.5 * $frameMs) {
        $verdict = 'limitée par le processeur'
        [void]$tips.Add('Le processeur est le frein : densités de foule et de trafic à 75 %, distance de dessin à 90 %, workers en Auto. Le ray tracing coûte peu ici.')
    }
    if ($hitches -ge 10) { [void]$tips.Add("$hitches saccades notées par Nebula Engine : laisse la préparation des pipelines en Équilibré et évite d'ouvrir d'autres programmes lourds pendant le jeu.") }
    if ($nrDropped) { [void]$tips.Insert(0,'DLSS 5 N''A PAS TOURNÉ : Nebula Engine l''a coupé pour toute la partie, « mémoire vidéo insuffisante ». Sur 8 Go, le modèle de DLSS 5 ne tient pas avec le jeu. Reviens à tes réglages d''avant ou utilise le profil Qualité.') }
    elseif ($nrOn -and $nrPaused) { [void]$tips.Insert(0,'DLSS 5 N''A PAS TOURNÉ : Nebula Engine l''a mis en pause (« ' + $nrPaused + ' ») sans le reprendre. ' + $(if ($nrPaused -match 'FG|MFG') { 'Coupe la Frame Generation et le MFG-Unlocker pour l''avoir (le profil « Essai DLSS 5 » le fait).' } else { 'Libère de la VRAM (textures 1 niveau en moins).' }) + ' Les FPS de cette partie sont sans DLSS 5.') }
    elseif ($nrOn) { [void]$tips.Insert(0,'DLSS 5 A TENU toute la partie' + $(if ($nrModel) { ' (modèle ' + $nrModel + ')' } else { '' }) + ' : ' + [Math]::Round($avg,1) + ' vraies images par seconde en moyenne. En dessous de 30, reviens au profil « Net + fluide ».') }
    if ($slowLists -ge 3) {
        $all = [math]::Max(1.0,$slowWork + $slowQueue + $slowIdle)
        $part = { param($v) [math]::Round(100 * $v / $all) }
        $most = [math]::Max($slowWork,[math]::Max($slowQueue,$slowIdle))
        $why = if ($most -eq $slowWork) { 'le travail lui-même est long : foule et trafic plus bas' } elseif ($most -eq $slowQueue) { 'le travail attendait un cœur libre : ferme les programmes lourds' } else { 'le jeu n''avait pas fini de donner son travail : ça vient de lui' }
        [void]$tips.Add(('{0} images ont attendu le processeur plus de 25 ms : {1} % de calcul, {2} % de file d''attente, {3} % à attendre le jeu. {4}.' -f $slowLists,(& $part $slowWork),(& $part $slowQueue),(& $part $slowIdle),($why.Substring(0,1).ToUpper() + $why.Substring(1))))
    }
    if ($rtOff) { [void]$tips.Insert(0,'RAY TRACING COUPÉ pendant cette partie : Nebula Engine prévient que ça casse l''éclairage des intérieurs (zones noires avec des points blancs, objets qui brillent, bloom). Bouton « Remettre le ray tracing » juste en dessous.') }
    if ($lowRamMb -gt 0) { [void]$tips.Add("Mémoire du PC presque pleine (il restait $lowRamMb Mo) : Nebula Engine a ralenti la préparation des pipelines. Ferme le navigateur, Discord et les autres programmes lourds avant de jouer.") }
    if ($maxGenerated -ge 3) { [void]$tips.Add("Frame Generation à $($maxGenerated + 1)× : la carte calcule $maxGenerated fausses images pour une vraie, ce qui lui prend du temps et fait baisser les vraies images. Sur RTX 40, 2× ou 3× donne un jeu plus réactif.") }
    $causes = New-Object 'System.Collections.Generic.List[object]'
    foreach ($k in @($causeCount.Keys)) { if ($causeCount[$k] -gt 0) { [void]$causes.Add([pscustomobject]@{ Key=$k; Count=[int]$causeCount[$k]; AvgMs=[Math]::Round($causeMs[$k] / $causeCount[$k]) }) } }
    $causes = @($causes | Sort-Object Count -Descending)
    $texture = ''
    try {
        $stdout = $log.FullName -replace '\.stderr\.log$','.stdout.log'
        if (Test-Path -LiteralPath $stdout) {
            foreach ($l in [IO.File]::ReadLines($stdout)) {
                if ($l -match 'options set: .*texture_detail=([^,;]+)') { $texture = $Matches[1].Trim() }
                elseif ($l -match 'menu: texture_detail .+ -> (.+?), at once') { $texture = ($Matches[1] -replace ' \(full\)','').Trim() }
            }
        }
    } catch { }
    if ($texture -eq 'default') { $texture = 'full' }
    $script:SessionHitchCauses = $causes
    return [pscustomobject]@{ When=$log.LastWriteTime; AvgFps=[Math]::Round($avg,1); HitchCauses=$causes; EstGb=$estGb; Texture=$texture; LowFps=[Math]::Round($low,1); PrepMs=[Math]::Round($prepMs,1); GpuWaitMs=[Math]::Round($waitMs,1); Hitches=$hitches; CardMb=$cardMb; BudgetMb=$budgetMb; Verdict=$verdict; Tips=$tips; NrDropped=$nrDropped; Generated=$maxGenerated; PlayMinutes=[Math]::Round($playMinutes,1); PlayCauses=$playCount }
}

# The monitor's own (preferred) mode from its EDID, next to the mode Windows uses now.
function Get-DisplayCheck {
    if ($null -ne $script:DisplayCheck) { return $script:DisplayCheck }
    $nativeW = 0; $nativeH = 0
    try {
        $m = Get-CimInstance -Namespace root\wmi -ClassName WmiMonitorListedSupportedSourceModes -ErrorAction Stop | Select-Object -First 1
        $p = $m.MonitorSourceModes[[int]$m.PreferredMonitorSourceModeIndex]; $nativeW = [int]$p.HorizontalActivePixels; $nativeH = [int]$p.VerticalActivePixels
    } catch { }
    $curW = 0; $curH = 0
    try { $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds; $curW = [int]$b.Width; $curH = [int]$b.Height } catch { }
    $script:DisplayCheck = [pscustomobject]@{ NativeW=$nativeW; NativeH=$nativeH; CurrentW=$curW; CurrentH=$curH; Wrong=($nativeW -gt 0 -and $curW -gt 0 -and ($curW -lt $nativeW -or $curH -lt $nativeH)) }
    return $script:DisplayCheck
}

function Get-FreeMemoryMb {
    try { return [int]((Get-CimInstance Win32_OperatingSystem -ErrorAction Stop).FreePhysicalMemory / 1024) } catch { return -1 }
}

# Windows' reservable memory (RAM + page file). Measured on 2026-12-23: the game reserves about 19 GB in the city; with
# Roblox Studio open only 0.8 GB of 43.5 was left (« System memory is low » in game), where Windows can end the game.
$script:GameCommitMb = 20480
function Get-CommitText([int]$FreeMb,[int]$LimitMb,$Programs) {
    if ($FreeMb -lt 0 -or $FreeMb -ge $script:GameCommitMb) { return '' }
    $top = @($Programs | Where-Object { $_.Mb -ge 1024 } | Sort-Object Mb -Descending | Select-Object -First 3 | ForEach-Object { $(if ($_.Name -like 'RobloxStudio*') { 'Roblox Studio' } else { $_.Name }) + ' (' + [Math]::Round($_.Mb / 1024,1) + ' Go)' })
    $text = 'Mémoire de Windows trop juste : il reste ' + [Math]::Round($FreeMb / 1024,1) + ' Go réservables sur ' + [Math]::Round($LimitMb / 1024,1) + ', et le jeu en prend environ 19 en ville. Risque de saccades et de fermeture du jeu.'
    if ($top.Count -gt 0) { $text += ' Ce qui en prend le plus : ' + ($top -join ', ') + '.' }
    return $text
}
function Get-CommitIssue {
    try {
        $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
        $free = [int]($os.FreeVirtualMemory / 1024); $limit = [int]($os.TotalVirtualMemorySize / 1024)
        if ($free -ge $script:GameCommitMb) { return '' }
        $programs = @(Get-Process | Where-Object { $_.ProcessName -notin @('vodka','NebulaEngine','Nebula Engine','svchost','System','Memory Compression') } | Group-Object ProcessName | ForEach-Object { [pscustomobject]@{ Name=$_.Name; Mb=[int](($_.Group | Measure-Object PrivateMemorySize64 -Sum).Sum / 1MB) } })
        return (Get-CommitText $free $limit $programs)
    } catch { return '' }
}

function Get-LaunchPreflight([hashtable]$Ini) {
    $issues = New-Object 'System.Collections.Generic.List[string]'
    $get = { param($k) $v=[string]$Ini[$k]; if([string]::IsNullOrWhiteSpace($v)){'default'}else{$v.Trim().ToLowerInvariant()} }
    $up = & $get 'upscaler'; $fg = & $get 'frame_generation'; $gen = & $get 'frame_generator'
    if ((& $get 'neural_rendering') -eq 'on') {
        $nr = Get-NeuralRenderingState
        if (-not $nr.Ready) { [void]$issues.Add('DLSS 5 Neural Rendering est activé mais ne peut pas tourner : ' + $nr.Hint) }
        if ($up -in @('off','default')) { [void]$issues.Add('DLSS 5 Neural Rendering demande un upscaler (DLSS, FSR ou XeSS) : il restera éteint.') }
    }
    if ((& $get 'frame_warp') -eq 'on') {
        $fw = Get-FrameWarpState
        if (-not $fw.Ready) { [void]$issues.Add('Reflex 2 Frame Warp est activé mais ' + $fw.Hint) }
        if ($fg -notin @('off','default') -and $gen -in @('fsr','xess')) { [void]$issues.Add("Reflex 2 Frame Warp ne marche pas avec la Frame Generation $($gen.ToUpper()) : Nebula Engine le bloquera. Choisis la Frame Generation DLSS.") }
    }
    if ($fg -in @('3x','4x') -and -not $script:HardwareProfile.NativeMfg -and -not $script:Config.launch.useMfgUnlocker -and -not (Test-MfgAuto)) { [void]$issues.Add("Frame Generation $fg sans RTX 50 et sans MFG-Unlocker : le pilote la limitera à 2×.") }
    if ($fg -in @('4x','5x','6x') -and -not $script:HardwareProfile.NativeMfg) { [void]$issues.Add("Frame Generation $fg sur une carte sans génération multiple native : chaque fausse image coûte du temps à la carte, donc moins de vraies images et plus de latence. 2× ou 3× est plus fluide en vrai.") }
    $disp = Get-DisplayCheck
    if ($disp.Wrong) { [void]$issues.Add(('Windows affiche ton écran en {0}×{1} alors qu''il est fait pour {2}×{3} : le jeu sera étiré et flou. Paramètres Windows > Affichage > Résolution de l''écran.' -f $disp.CurrentW,$disp.CurrentH,$disp.NativeW,$disp.NativeH)) }
    foreach ($hog in @($script:CpuHogs)) { if ($hog) { [void]$issues.Add((Get-CpuHogText $hog) + '. Ferme-le avant de jouer.') } }
    $free = Get-FreeMemoryMb
    if ($free -ge 0 -and $free -lt 3072) { [void]$issues.Add("Il ne reste que $free Mo de mémoire libre sur le PC : ferme le navigateur, Discord et les programmes lourds, sinon Nebula Engine ralentit et le jeu saccade.") }
    $commit = Get-CommitIssue
    if ($commit) { [void]$issues.Add($commit) }
    foreach ($bad in @(Get-InvalidVodkaSettings | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_) })) { [void]$issues.Add('Valeur que Nebula Engine ignorerait (Nebula la convertit au lancement) : ' + $bad) }
    return $issues
}

# Whether the engine 0.7.6 can run DLSS 5 Neural Rendering here, and why not.
function Get-NeuralRenderingState {
    $hw = $script:HardwareProfile
    $version = [version]'0.0.0'; [void][version]::TryParse([string]$script:VodkaVersion,[ref]$version)
    $driver = Get-NvidiaDriverNumber ([string]$hw.DriverVersion)
    $signed = Join-Path $script:CoreRoot 'dlss\nvngx_dlssnr.dll'; $compat = Join-Path $script:CoreRoot 'dlss-nr-compat\nvngx_dlssnr.dll'
    $about = 'Expérimental : réseau neuronal NVIDIA appliqué à l''image finie. Demande un upscaler actif. Coûte des FPS et de la VRAM : sur une carte de 8 Go, à essayer avec la résolution neuronale à 75 % ou 50 %.'
    if (-not $hw.IsNvidiaRtx) { return [pscustomobject]@{ Ready=$false; Hint='Indisponible : DLSS 5 Neural Rendering demande une NVIDIA RTX.' } }
    if ($hw.IsRtx50) {
        if (Test-Path -LiteralPath $signed) { return [pscustomobject]@{ Ready=$true; Hint=$about } }
        return [pscustomobject]@{ Ready=$false; Hint='RTX 50 : il manque dlss\nvngx_dlssnr.dll (signé NVIDIA) : bouton ci-dessous, empreinte vérifiée.' }
    }
    if ($version -lt [version]'0.7.3') { return [pscustomobject]@{ Ready=$false; Hint='Sur RTX 20/30/40, il faut Nebula Engine Beta.' } }
    if ($driver -gt 0 -and $driver -lt 610.88) { return [pscustomobject]@{ Ready=$false; Hint=(('Pilote NVIDIA {0:0.00} : ' + $script:EngineName + ' ' + $script:VodkaVersion + ' demande 610.88 ou plus récent pour les RTX 20/30/40.') -f $driver) } }
    if (Test-Path -LiteralPath $compat) { return [pscustomobject]@{ Ready=$true; Hint=('RTX 20/30/40 via le chargeur openNR de ' + $script:EngineName + ' ' + $script:VodkaVersion + ' (empreinte fixée par Nebula Engine). ' + $about) } }
    return [pscustomobject]@{ Ready=$false; Hint='Ta carte et ton pilote sont compatibles (' + $script:EngineName + ' ' + $script:VodkaVersion + '). Il manque dlss-nr-compat\nvngx_dlssnr.dll : bouton ci-dessous (archive de 711 Mo, empreintes fixées par Nebula Engine vérifiées).' }
}

# The output size sent to the engine. With Ultrawide on, never more than the screen: the engine still set the title to a saved
# 4K on a 1440p screen (logs: "resolution 3840x2160 from LARP_RESOLUTION"), which cost GPU time and showed nothing more.
function Get-LaunchResolution($Launch) {
    $res = [string]$Launch.resolution
    $hw = $script:HardwareProfile
    if ([string]::IsNullOrWhiteSpace($res) -or $res -eq 'default') {
        # 1.19.0: « Auto » is the screen's size. Sending nothing let the title fall back to its own 1920x1080
        # while the launcher showed 2560x1440 (log of 21/12/2026: output 1920x1080, render 1280x720).
        if ($null -ne $hw -and [int]$hw.DisplayWidth -ge 1280 -and [int]$hw.DisplayHeight -ge 720) { return ('{0}x{1}' -f [int]$hw.DisplayWidth,[int]$hw.DisplayHeight) }
        return $null
    }
    if ($Launch.ultrawide -and $null -ne $hw -and [int]$hw.DisplayWidth -gt 0 -and $res -match '^(\d+)x(\d+)$') {
        if ([int]$Matches[1] -gt [int]$hw.DisplayWidth -or [int]$Matches[2] -gt [int]$hw.DisplayHeight) { return ('{0}x{1}' -f [int]$hw.DisplayWidth,[int]$hw.DisplayHeight) }
    }
    return $res
}

# Starts the engine with no console window and copies its two streams into the log files, as the old redirect did.
function Start-HiddenCore([string]$FilePath,[string]$Arguments,[string]$WorkingDirectory,[string]$OutLog,[string]$ErrLog) {
    if (-not ('NebulaHiddenProcess' -as [type])) {
        Add-Type -TypeDefinition @"
using System; using System.Diagnostics; using System.IO;
public static class NebulaHiddenProcess {
    static void Pump(Stream source, string path) {
        var output = new FileStream(path, FileMode.Create, FileAccess.Write, FileShare.ReadWrite | FileShare.Delete);
        source.CopyToAsync(output).ContinueWith(t => { output.Dispose(); });
    }
    public static Process Start(string file, string arguments, string directory, string outLog, string errLog) {
        var info = new ProcessStartInfo(file, arguments);
        info.WorkingDirectory = directory; info.UseShellExecute = false; info.CreateNoWindow = true;
        info.RedirectStandardOutput = true; info.RedirectStandardError = true;
        var process = Process.Start(info);
        Pump(process.StandardOutput.BaseStream, outLog);
        Pump(process.StandardError.BaseStream, errLog);
        return process;
    }
}
"@
    }
    return [NebulaHiddenProcess]::Start($FilePath,$Arguments,$WorkingDirectory,$OutLog,$ErrLog)
}

# Nebula telemetry capsule. The game log supplies rendered FPS and, when frame generation
# is active, the present multiplier; the UI labels both values instead of conflating them.
function Start-FpsCounter($Process,[string]$ErrLog) {
    if (-not ('NebulaClickThrough' -as [type])) {
        Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public static class NebulaClickThrough {
    [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr h, int i);
    [DllImport("user32.dll")] static extern int SetWindowLong(IntPtr h, int i, int v);
    public static void Apply(IntPtr h) { SetWindowLong(h, -20, GetWindowLong(h, -20) | 0x20 | 0x80 | 0x80000 | 0x08000000); }
}
"@
    }
    if ($null -ne $script:FpsCounter) { try { $script:FpsCounter.Timer.Stop(); $script:FpsCounter.Window.Close() } catch { } }
    $w = New-Object System.Windows.Window
    $w.WindowStyle = 'None'; $w.AllowsTransparency = $true; $w.Background = [System.Windows.Media.Brushes]::Transparent
    $w.Topmost = $true; $w.ShowInTaskbar = $false; $w.ShowActivated = $false; $w.Focusable = $false; $w.SizeToContent = 'WidthAndHeight'; $w.IsHitTestVisible = $false
    $border = New-Object System.Windows.Controls.Border
    $border.CornerRadius = [System.Windows.CornerRadius]::new(18); $border.Padding = [System.Windows.Thickness]::new(14,10,16,11)
    $gradient = New-Object System.Windows.Media.LinearGradientBrush
    $gradient.StartPoint = [System.Windows.Point]::new(0,0); $gradient.EndPoint = [System.Windows.Point]::new(1,1)
    $gradient.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromArgb(238,20,13,39),0))
    $gradient.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromArgb(242,42,25,72),1))
    $border.Background = $gradient
    $border.BorderBrush = [System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromArgb(230,155,104,255)); $border.BorderThickness = [System.Windows.Thickness]::new(1)
    $stack = New-Object System.Windows.Controls.StackPanel
    $brandRow = New-Object System.Windows.Controls.StackPanel; $brandRow.Orientation = 'Horizontal'
    $mark = New-Object System.Windows.Controls.Border; $mark.Width = 22; $mark.Height = 22; $mark.CornerRadius = [System.Windows.CornerRadius]::new(11)
    $mark.Background = [System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromRgb(155,104,255))
    $markText = New-Object System.Windows.Controls.TextBlock; $markText.Text = 'N'; $markText.HorizontalAlignment = 'Center'; $markText.VerticalAlignment = 'Center'; $markText.FontSize = 13; $markText.FontWeight = 'Bold'; $markText.Foreground = [System.Windows.Media.Brushes]::White
    $mark.Child = $markText; [void]$brandRow.Children.Add($mark)
    $brand = New-Object System.Windows.Controls.TextBlock; $brand.Text = 'ZENIX  /  LIVE'; $brand.Margin = [System.Windows.Thickness]::new(8,3,0,0); $brand.FontFamily = [System.Windows.Media.FontFamily]::new('Segoe UI'); $brand.FontSize = 10; $brand.FontWeight = 'SemiBold'; $brand.Foreground = [System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromRgb(208,198,237)); [void]$brandRow.Children.Add($brand)
    [void]$stack.Children.Add($brandRow)
    $text = New-Object System.Windows.Controls.TextBlock
    $text.Text = '--'; $text.Margin = [System.Windows.Thickness]::new(1,1,0,-1); $text.FontFamily = [System.Windows.Media.FontFamily]::new('Bahnschrift, Segoe UI'); $text.FontSize = 30; $text.FontWeight = 'Bold'
    $text.Foreground = [System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromRgb(248,245,255)); [void]$stack.Children.Add($text)
    $detail = New-Object System.Windows.Controls.TextBlock
    $detail.Text = (Get-UiTranslation $('FPS AFFICHÉS  ·  RENDU —')); $detail.FontFamily = [System.Windows.Media.FontFamily]::new('Segoe UI'); $detail.FontSize = 9; $detail.FontWeight = 'SemiBold'
    $detail.Foreground = [System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromRgb(150,135,187)); [void]$stack.Children.Add($detail)
    $border.Child = $stack; $w.Content = $border
    $area = [System.Windows.SystemParameters]::WorkArea
    $w.Left = $area.Right - 206; $w.Top = $area.Top + 18
    $w.Add_SourceInitialized({ param($sender,$e) [NebulaClickThrough]::Apply((New-Object System.Windows.Interop.WindowInteropHelper($sender)).Handle) })
    $state = [pscustomobject]@{ Window=$w; Text=$text; Detail=$detail; Process=$Process; Log=$ErrLog; Offset=[long]0; Rest=''; Real=0.0; Each=1; EachAt=[datetime]::MinValue; Timer=$null }
    $timer = New-Object System.Windows.Threading.DispatcherTimer; $timer.Interval = [TimeSpan]::FromSeconds(1); $state.Timer = $timer
    $script:FpsCounter = $state
    $timer.Add_Tick({
        $s = $script:FpsCounter
        if ($null -eq $s) { return }
        try {
            if ($s.Process.HasExited) { $s.Timer.Stop(); $s.Window.Close(); $script:FpsCounter = $null; return }
            if (-not (Test-Path -LiteralPath $s.Log)) { return }
            $fs = [System.IO.FileStream]::new($s.Log,[System.IO.FileMode]::Open,[System.IO.FileAccess]::Read,[System.IO.FileShare]'ReadWrite, Delete')
            try {
                if ($fs.Length -lt $s.Offset) { $s.Offset = 0; $s.Rest = '' }
                $fs.Seek($s.Offset,[System.IO.SeekOrigin]::Begin) | Out-Null
                $buffer = New-Object byte[] ([int][Math]::Min(4MB,$fs.Length - $s.Offset))
                $read = $fs.Read($buffer,0,$buffer.Length); $s.Offset += $read
            } finally { $fs.Dispose() }
            if ($read -le 0) { return }
            $chunk = $s.Rest + [System.Text.Encoding]::UTF8.GetString($buffer,0,$read)
            $cut = $chunk.LastIndexOf("`n")
            if ($cut -lt 0) { $s.Rest = $chunk; return }
            $s.Rest = $chunk.Substring($cut + 1)
            foreach ($line in $chunk.Substring(0,$cut).Split("`n")) {
                if ($line -match 'larp_gpu::host: (\d+(?:\.\d+)?) fps, ') { $s.Real = [double]::Parse($Matches[1],[Globalization.CultureInfo]::InvariantCulture) }
                elseif ($line -match 'larp_gpu::dlssfg: .*presented_each=(\d+)') { $s.Each = [Math]::Max(1,[int]$Matches[1]); $s.EachAt = Get-Date }
                elseif ($line -match 'larp_gpu::dlssfg: .*(paused for frame|switched off)') { $s.Each = 1 }
            }
            if ($s.Real -le 0) { return }
            $each = if (((Get-Date) - $s.EachAt).TotalSeconds -le 25) { $s.Each } else { 1 }
            $shown = [int][Math]::Round($s.Real * $each)
            $s.Text.Text = [string]$shown
            $s.Detail.Text = (Get-UiTranslation $(('FPS AFFICHÉS  ·  RENDU {0:N0}' -f $s.Real)))
            $s.Text.Foreground = [System.Windows.Media.SolidColorBrush]::new($(if ($shown -ge 60) { [System.Windows.Media.Color]::FromRgb(82,230,208) } elseif ($shown -ge 30) { [System.Windows.Media.Color]::FromRgb(255,195,110) } else { [System.Windows.Media.Color]::FromRgb(255,110,145) }))
        } catch { }
    })
    $w.Show()
    $timer.Start()
}

$script:HwMon = $null


function Update-LauncherState {
    $w = $script:Window
    if ($null -eq $w -or $w.WindowState -eq [System.Windows.WindowState]::Minimized) { return }
    $running = @(Get-GameProcess | Where-Object { $_.ProcessName -ne 'vodka-launcher' }).Count -gt 0
    try { Set-NebulaCardUse $running } catch { }
    $state = if ($running) { 'jeu en cours' } elseif (-not (Test-EnginePresent)) { 'à installer avant de jouer' } else { 'prêt à jouer' }
    $w.FindName('HeaderState').Text = '' + $script:EngineName + ' ' + $script:VodkaVersion + '  ·  ' + (Get-UiTranslation $state)
    $w.FindName('SideState').Text = (Get-UiTranslation $($(if ($running) { 'Jeu en cours' } else { 'Jeu fermé' })))
}

function Initialize-LauncherState {
    $w = $script:Window
    $hw = $script:HardwareProfile
    $facts = New-Object System.Collections.Generic.List[string]
    $facts.Add('Launcher __VERSION__'); $facts.Add('' + $script:EngineName + ' ' + $script:VodkaVersion)
    if ($script:LightUi) { $facts.Add('MODE LÉGER (' + $script:LightUiReason + ')') }
    try {
        $zen = Join-Path $script:ModsRoot 'Zenix.asi'
        if (Test-Path -LiteralPath $zen) { $facts.Add('ZENIX ' + (Get-ZenixAsiVersion $zen)) } else { $facts.Add('ZENIX NON INSTALLÉ') }
    } catch { }
    if ($hw.GpuName) { $facts.Add(([string]$hw.GpuName).Replace('NVIDIA GeForce ','').ToUpper() + $(if ([int]$hw.VramGb -gt 0) { ' ' + [int]$hw.VramGb + ' GO' } else { '' })) }
    try {
        $saves = @(Get-ChildItem -LiteralPath $script:SaveRoot -File -Recurse -ErrorAction Stop)
        if ($saves.Count -gt 0) { $facts.Add($saves.Count.ToString() + ' FICHIERS DE SAUVEGARDE, DERNIER ' + ($saves | Sort-Object LastWriteTime -Descending | Select-Object -First 1).LastWriteTime.ToString('dd/MM HH:mm')) }
    } catch { }
    $w.FindName('FooterFacts').Text = (($facts | ForEach-Object { ConvertTo-UiCase $_ }) -join '   ·   ')
    Update-LauncherState
    $timer = New-Object System.Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromSeconds(5)
    $timer.Add_Tick({ try { Update-LauncherState } catch { } })
    $timer.Start()
    $script:LauncherStateTimer = $timer
}

function Initialize-Parallax {
    if ($script:LightUi -or $script:UiTheme -ne 'ember') { return }
    $w = $script:Window
    $art = $w.FindName('HeroArt'); $glow = $w.FindName('HoloGlow')
    if ($null -eq $art) { return }
    $group = New-Object System.Windows.Media.TransformGroup
    $scale = New-Object System.Windows.Media.ScaleTransform(1.06,1.06)
    $script:ArtShift = New-Object System.Windows.Media.TranslateTransform
    [void]$group.Children.Add($scale); [void]$group.Children.Add($script:ArtShift)
    $art.RenderTransformOrigin = [System.Windows.Point]::new(0.5,0.5)
    $art.RenderTransform = $group
    $script:GlowShift = New-Object System.Windows.Media.TranslateTransform
    if ($null -ne $glow) { $glow.RenderTransform = $script:GlowShift }
    $script:ParallaxLast = [System.Windows.Point]::new(0,0)
    $w.Add_MouseMove({
        param($s,$e)
        $p = $e.GetPosition($script:Window)
        $ww = [Math]::Max(1.0,$script:Window.ActualWidth); $wh = [Math]::Max(1.0,$script:Window.ActualHeight)
        $nx = ($p.X / $ww) * 2 - 1; $ny = ($p.Y / $wh) * 2 - 1
        if ([Math]::Abs($nx - $script:ParallaxLast.X) -lt 0.01 -and [Math]::Abs($ny - $script:ParallaxLast.Y) -lt 0.01) { return }
        $script:ParallaxLast = [System.Windows.Point]::new($nx,$ny)
        $script:ArtShift.X = -$nx * 18; $script:ArtShift.Y = -$ny * 10
        $script:GlowShift.X = $nx * 26; $script:GlowShift.Y = $ny * 14
        if ($null -ne $script:BannerShift -and $script:CurrentPage -eq 'home') { $script:BannerShift.X = -$nx * 22; $script:BannerShift.Y = -$ny * 12; if ($null -ne $script:PlanetShift) { $script:PlanetShift.X = $nx * 16; $script:PlanetShift.Y = $ny * 10 } }
    })
}

function Stop-HwMonitor {
    $m = $script:HwMon
    $script:HwMon = $null
    if ($null -eq $m) { return }
    try { $m.Timer.Stop() } catch { }
    if ($null -ne $m.Smi) { try { if (-not $m.Smi.HasExited) { $m.Smi.Kill() } } catch { }; try { $m.Smi.Dispose() } catch { } }
    foreach ($c in @($m.Cpu,$m.Mem)) { if ($null -ne $c) { try { $c.Dispose() } catch { } } }
}

function Get-LiveGameFps {
    $log = Get-ChildItem -LiteralPath $script:LogPath -Filter 'vodka-*.stderr.log' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($null -eq $log -or ((Get-Date) - $log.LastWriteTime).TotalSeconds -gt 20) { return $null }
    $fs = $null
    try {
        $fs = [IO.FileStream]::new($log.FullName,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete)
        $len = [Math]::Min([long]16384,$fs.Length); [void]$fs.Seek(-$len,[IO.SeekOrigin]::End)
        $buf = New-Object byte[] $len; [void]$fs.Read($buf,0,$len)
        $tail = [Text.Encoding]::UTF8.GetString($buf)
        $ms = [regex]::Matches($tail,'host: ([0-9.]+) fps')
        if ($ms.Count -gt 0) { return [double]::Parse($ms[$ms.Count - 1].Groups[1].Value,[Globalization.CultureInfo]::InvariantCulture) }
    } catch { } finally { if ($null -ne $fs) { $fs.Dispose() } }
    return $null
}

function Start-HwMonitor($Label) {
    Stop-HwMonitor
    $m = [pscustomobject]@{ Label=$Label; Timer=$null; Smi=$null; Read=$null; Gpu=''; Cpu=$null; Mem=$null; TotalMb=0; Errors=0 }
    try { $m.Cpu = New-Object System.Diagnostics.PerformanceCounter('Processor','% Processor Time','_Total'); [void]$m.Cpu.NextValue() } catch { $m.Cpu = $null }
    try { $m.Mem = New-Object System.Diagnostics.PerformanceCounter('Memory','Available MBytes') } catch { $m.Mem = $null }
    try { $m.TotalMb = [int]((Get-CimInstance Win32_ComputerSystem -ErrorAction Stop).TotalPhysicalMemory / 1MB) } catch { }
    $smi = Join-Path $env:WINDIR 'System32\nvidia-smi.exe'
    if ($script:HardwareProfile.IsNvidiaRtx -and (Test-Path -LiteralPath $smi)) {
        try {
            $psi = New-Object System.Diagnostics.ProcessStartInfo($smi,'--query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total,power.draw,clocks.gr --format=csv,noheader,nounits -lms 2000')
            $psi.UseShellExecute = $false; $psi.RedirectStandardOutput = $true; $psi.CreateNoWindow = $true
            $m.Smi = [System.Diagnostics.Process]::Start($psi)
            $m.Read = $m.Smi.StandardOutput.ReadLineAsync()
        } catch { $m.Smi = $null; Write-NebulaLog ('Moniteur : nvidia-smi non lancé : ' + $_.Exception.Message) }
    }
    $timer = New-Object System.Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromSeconds(2)
    $m.Timer = $timer
    $script:HwMon = $m
    $timer.Add_Tick({
        $m = $script:HwMon
        if ($null -eq $m) { return }
        try {
            if ($script:CurrentPage -ne 'tools' -or $script:Window.WindowState -eq [System.Windows.WindowState]::Minimized) { Stop-HwMonitor; return }
            # Take every line nvidia-smi printed since the last tick; keep the newest.
            while ($null -ne $m.Read -and $m.Read.IsCompleted) {
                $line = $m.Read.Result
                if ($null -eq $line) { $m.Read = $null; break }
                $m.Gpu = $line
                $m.Read = $m.Smi.StandardOutput.ReadLineAsync()
            }
            $rows = New-Object System.Collections.Generic.List[string]
            if ($null -ne $m.Cpu) { $rows.Add('PROCESSEUR  ' + [int]$m.Cpu.NextValue() + ' %') } else { $rows.Add('PROCESSEUR  non disponible (compteur Windows absent)') }
            if ($null -ne $m.Mem -and $m.TotalMb -gt 0) { $free = [int]$m.Mem.NextValue(); $rows.Add('RAM  ' + [Math]::Round(($m.TotalMb - $free) / 1024,1) + ' / ' + [Math]::Round($m.TotalMb / 1024,1) + ' Go') }
            $g = @($m.Gpu -split ',' | ForEach-Object { $_.Trim() })
            if ($g.Count -ge 6) {
                $power = if ($g[4] -match '^[0-9.]+$') { ' • ' + [int][double]::Parse($g[4],[Globalization.CultureInfo]::InvariantCulture) + ' W' } else { '' }
                $rows.Add('CARTE GRAPHIQUE  ' + $g[0] + ' % • ' + $g[1] + ' °C • ' + $g[5] + ' MHz' + $power)
                $rows.Add('VRAM  ' + [Math]::Round([double]$g[2] / 1024,2) + ' / ' + [Math]::Round([double]$g[3] / 1024,1) + ' Go')
            } elseif ($null -eq $m.Smi) { $rows.Add('CARTE GRAPHIQUE  non disponible (nvidia-smi absent ou carte non NVIDIA)') }
            else { $rows.Add('CARTE GRAPHIQUE  lecture en cours…') }
            $rows.Add('TEMPÉRATURE PROCESSEUR  non disponible : Windows ne la donne pas sans pilote du fabricant')
            $game = @(Get-GameProcess)
            if ($game.Count -gt 0) {
                $fps = Get-LiveGameFps
                $rows.Add('JEU  en cours (' + (($game | ForEach-Object { $_.ProcessName }) -join ', ') + ')' + $(if ($null -ne $fps) { ' • ' + $fps + ' vraies images/s' } else { '' }))
            } else { $rows.Add('JEU  fermé') }
            $me = [System.Diagnostics.Process]::GetCurrentProcess()
            $rows.Add('NEBULA  ' + [int]($me.PrivateMemorySize64 / 1MB) + ' Mo de RAM')
            $me.Dispose()
            $m.Label.Text = ($rows -join [Environment]::NewLine)
        } catch {
            $m.Errors++
            Write-NebulaLog ('Moniteur : ' + $_.Exception.Message)
            if ($m.Errors -ge 3) { $m.Label.Text = (Get-UiTranslation $('Moniteur arrêté après 3 erreurs (détails dans nebula.log).')); Stop-HwMonitor }
        }
    })
    $timer.Start()
}

function Get-GameProcess {
    @(Get-Process -Name 'NebulaEngine','Nebula Engine','vodka','tequila','larp','larp-znver5','game_scarlett_master','gta6' -ErrorAction SilentlyContinue)
}

$script:UiThemePath = Join-Path $script:AppDataPath 'ui-theme.txt'
$script:UiStyles = [ordered]@{
    'liquide' = 'Nebula Violet • Liquide'
    'hologramme' = 'Nebula Violet • Planète'
    'ember' = 'Ember • Sobre'
    'ocean' = 'Océan • Cyan'
    'rose' = 'Rose • Néon'
    'emeraude' = 'Émeraude • Jade'
    'minuit' = 'Minuit • Bleu'
    'glace' = 'Glace • Pâle'
    'lagon' = 'Lagon • Turquoise'
    'menthe' = 'Menthe • Fraîche'
    'sauge' = 'Sauge • Douce'
    'citron' = 'Citron • Clair'
    'ambre' = 'Ambre • Doré'
    'corail' = 'Corail • Doux'
    'carmin' = 'Carmin • Vif'
    'magenta' = 'Magenta • Néon'
    'lavande' = 'Lavande • Pastel'
    'indigo' = 'Indigo • Profond'
    'acier' = 'Acier • Clair'
    'saphir' = 'Saphir • Vif'
    'glacier' = 'Glacier • Froid'
    'jade' = 'Jade • Sombre'
    'foret' = 'Forêt • Profonde'
    'mousse' = 'Mousse • Olive'
    'or' = 'Or • Antique'
    'cuivre' = 'Cuivre • Chaud'
    'braise' = 'Braise • Sombre'
    'framboise' = 'Framboise • Nuit'
    'orchidee' = 'Orchidée • Vive'
    'brume' = 'Brume • Lavande'
    'polaire' = 'Polaire • Givré'
}
$script:UiStyle = 'liquide'
try { if (Test-Path -LiteralPath $script:UiThemePath) { $savedTheme = ([IO.File]::ReadAllText($script:UiThemePath)).Trim(); if ($script:UiStyles.Contains($savedTheme)) { $script:UiStyle = $savedTheme } } } catch { }
$script:UiTheme = if ($script:UiStyle -eq 'ember') { 'ember' } else { 'hologramme' }
$script:Liquid = $script:UiStyle -eq 'liquide'
# The 3D letter, the waves and the opening are compiled into NebulaLauncher.exe (NebulaVisuals.cs).
$script:Visuals = $null -ne ('NebulaVisuals' -as [type])
$script:ThemeCache = @{}
$script:PaletteCache = @{}
$script:PaletteTargets = @{
    liquide=262.0
    ocean=188.0
    rose=326.0
    emeraude=158.0
    minuit=218.0
    glace=200.0
    lagon=172.0
    menthe=145.0
    sauge=112.0
    citron=67.0
    ambre=39.0
    corail=15.0
    carmin=350.0
    magenta=304.0
    lavande=270.0
    indigo=244.0
    acier=210.0
    saphir=230.0
    glacier=195.0
    jade=165.0
    foret=133.0
    mousse=95.0
    or=48.0
    cuivre=26.0
    braise=5.0
    framboise=340.0
    orchidee=286.0
    brume=255.0
    polaire=185.0
}
$script:PaletteTones = @{
    liquide='vivid'
    ocean='vivid'
    rose='vivid'
    emeraude='vivid'
    minuit='vivid'
    glace='soft'
    lagon='soft'
    menthe='soft'
    sauge='soft'
    citron='soft'
    ambre='vivid'
    corail='soft'
    carmin='vivid'
    magenta='vivid'
    lavande='soft'
    indigo='deep'
    acier='soft'
    saphir='vivid'
    glacier='deep'
    jade='deep'
    foret='deep'
    mousse='deep'
    or='deep'
    cuivre='deep'
    braise='deep'
    framboise='deep'
    orchidee='vivid'
    brume='soft'
    polaire='soft'
}
$script:StyleSwatches = @{
    liquide='#8B5CF6'
    hologramme='#A879FF'; ember='#F97316'
    ocean='#26E2FF'
    rose='#FF26A1'
    emeraude='#26FFB0'
    minuit='#2676FF'
    glace='#70CCFA'
    lagon='#70FAE8'
    menthe='#70FAAA'
    sauge='#83FA70'
    citron='#EAFA70'
    ambre='#FFB326'
    corail='#FA9370'
    carmin='#FF264A'
    magenta='#FF26F1'
    lavande='#B570FA'
    indigo='#3127C2'
    acier='#70B5FA'
    saphir='#264AFF'
    glacier='#279BC2'
    jade='#27C29B'
    foret='#27C248'
    mousse='#67C227'
    or='#C2A327'
    cuivre='#C26A27'
    braise='#C23427'
    framboise='#C2275A'
    orchidee='#CC26FF'
    brume='#9370FA'
    polaire='#70EEFA'
}

# Ember palette, from the engine 0.7.6 launcher/src/theme.css ("ember"): warm neutrals (hue 30) and accent #F97316.
# Status colours (green, yellow, red) keep their meaning and are not changed.
function Convert-ThemeColor([string]$Color) {
    if ($script:UiTheme -ne 'ember' -or [string]::IsNullOrWhiteSpace($Color) -or $Color[0] -ne '#') { return $Color }
    if ($script:ThemeCache.ContainsKey($Color)) { return $script:ThemeCache[$Color] }
    $hex = $Color.Substring(1)
    if ($hex.Length -eq 6) { $alpha = 'FF' } elseif ($hex.Length -eq 8) { $alpha = $hex.Substring(0,2); $hex = $hex.Substring(2) } else { return $Color }
    $r = [Convert]::ToInt32($hex.Substring(0,2),16) / 255.0; $g = [Convert]::ToInt32($hex.Substring(2,2),16) / 255.0; $b = [Convert]::ToInt32($hex.Substring(4,2),16) / 255.0
    $max = [Math]::Max($r,[Math]::Max($g,$b)); $min = [Math]::Min($r,[Math]::Min($g,$b)); $l = ($max + $min) / 2; $d = $max - $min
    $h = 0.0; $s = 0.0
    if ($d -gt 0.0001) {
        $s = if ($l -gt 0.5) { $d / (2 - $max - $min) } else { $d / ($max + $min) }
        if ($max -eq $r) { $h = (($g - $b) / $d) % 6 } elseif ($max -eq $g) { $h = ($b - $r) / $d + 2 } else { $h = ($r - $g) / $d + 4 }
        $h = $h * 60; if ($h -lt 0) { $h += 360 }
    }
    $status = ($s -ge 0.35) -and ($h -lt 35 -or $h -ge 345 -or ($h -ge 35 -and $h -lt 160))
    if ($status -and $l -ge 0.32) { $script:ThemeCache[$Color] = $Color; return $Color }
    if ($l -lt 0.32 -or $l -ge 0.78 -or $s -lt 0.35) { $nh = 30.0; $ns = [Math]::Min($s,0.10) + 0.04 }   # structure and text: warm neutral
    else { $nh = 25.0; $ns = [Math]::Max(0.80,[Math]::Min(0.95,$s)) }                                   # accent: VODKA orange
    $c = (1 - [Math]::Abs(2 * $l - 1)) * $ns; $x = $c * (1 - [Math]::Abs((($nh / 60) % 2) - 1)); $m = $l - $c / 2
    $rgb = if ($nh -lt 60) { @($c,$x,0) } else { @($x,$c,0) }
    $out = '#' + $alpha + (($rgb | ForEach-Object { '{0:X2}' -f [int][Math]::Round([Math]::Max(0.0,[Math]::Min(1.0,[double]$_ + $m)) * 255.0) }) -join '')
    $script:ThemeCache[$Color] = $out
    return $out
}
function ThemeColor([int[]]$Argb) {
    $c = if ($Argb.Count -eq 4) { [System.Windows.Media.Color]::FromArgb($Argb[0],$Argb[1],$Argb[2],$Argb[3]) } else { [System.Windows.Media.Color]::FromRgb($Argb[0],$Argb[1],$Argb[2]) }
    if ($script:UiTheme -eq 'hologramme') { return [System.Windows.Media.Color]([System.Windows.Media.ColorConverter]::ConvertFromString((Convert-NebulaAccent $c.ToString()))) }
    if ($script:UiTheme -ne 'ember') { return $c }
    return [System.Windows.Media.Color]([System.Windows.Media.ColorConverter]::ConvertFromString((Convert-ThemeColor $c.ToString())))
}
function Convert-NebulaAccentBase([string]$Color) {
    if ($script:UiTheme -ne 'hologramme' -or [string]::IsNullOrWhiteSpace($Color) -or $Color[0] -ne '#') { return $Color }
    $hex = $Color.Substring(1)
    if ($hex.Length -eq 8) { $alpha = $hex.Substring(0,2); $hex = $hex.Substring(2) } elseif ($hex.Length -eq 6) { $alpha = '' } else { return $Color }
    $r = [Convert]::ToInt32($hex.Substring(0,2),16) / 255.0; $g = [Convert]::ToInt32($hex.Substring(2,2),16) / 255.0; $b = [Convert]::ToInt32($hex.Substring(4,2),16) / 255.0
    $max = [Math]::Max($r,[Math]::Max($g,$b)); $min = [Math]::Min($r,[Math]::Min($g,$b)); $l = ($max + $min) / 2; $d = $max - $min
    if ($d -lt 0.0001) { return $Color }
    $s = if ($l -gt 0.5) { $d / (2 - $max - $min) } else { $d / ($max + $min) }
    if ($max -eq $r) { $h = (($g - $b) / $d) % 6 } elseif ($max -eq $g) { $h = ($b - $r) / $d + 2 } else { $h = ($r - $g) / $d + 4 }
    $h *= 60; if ($h -lt 0) { $h += 360 }
    # Keep status colors and warm neutrals intact. Re-map cyan/blue UI accents into Nebula violet.
    if ($h -lt 165 -or $h -gt 235) { return $Color }
    if ($s -lt 0.45 -and $l -ge 0.32) { $s = $s * 0.35 } elseif ($l -lt 0.32) { $s = $s * 0.4 } else { $s = [Math]::Min($s,0.92); if ($l -ge 0.45 -and $l -lt 0.70) { $l = 0.70 } }
    $nh = 256.0; $c = (1 - [Math]::Abs(2 * $l - 1)) * $s; $x = $c * (1 - [Math]::Abs((($nh / 60) % 2) - 1)); $m = $l - $c / 2
    if ($nh -lt 300) { $rgb = @($x,0,$c) } else { $rgb = @($c,0,$x) }
    return '#' + $alpha + (($rgb | ForEach-Object { '{0:X2}' -f [int][Math]::Round(([double]$_ + $m) * 255) }) -join '')
}
# In the liquid style no grey is left: dark greys become violets, light ones a lavender white.
function Convert-LiquidGrey([string]$Color,[string]$Alpha,[double]$Level) {
    if ($Level -lt 0.03 -or $Level -ge 0.9) { return $Color }
    if ($Level -lt 0.42) { $rgb = @(($Level * 0.72 + 0.085),($Level * 0.5 + 0.03),($Level * 1.0 + 0.2)) } else { $rgb = @(($Level * 0.86 + 0.12),($Level * 0.86 + 0.09),[Math]::Min(1.0,$Level * 0.9 + 0.2)) }
    return '#' + $Alpha + (($rgb | ForEach-Object { '{0:X2}' -f [int][Math]::Round([double]$_ * 255) }) -join '')
}
# A grey of the page code, in the colours of the style.
function Get-Surface([int]$Grey,[int]$Alpha=255) {
    $c = [System.Windows.Media.Color]::FromArgb($Alpha,$Grey,$Grey,$Grey)
    if (-not $script:Liquid) { return $c }
    return [System.Windows.Media.Color]([System.Windows.Media.ColorConverter]::ConvertFromString((Convert-LauncherPalette $c.ToString())))
}
# Glass over the violet page: lighter at the top, with a lit edge.
function Get-GlassFill {
    if ($null -eq $script:GlassFill) {
        if ($script:Visuals) { $script:GlassFill = [NebulaGlass]::Fill(); return $script:GlassFill }
        $f = New-Object System.Windows.Media.LinearGradientBrush; $f.StartPoint = [System.Windows.Point]::new(0,0); $f.EndPoint = [System.Windows.Point]::new(0.25,1)
        foreach ($g in @(@(64,193,158,255,0),@(30,151,107,232,0.45),@(38,120,72,214,1))) { [void]$f.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromArgb($g[0],$g[1],$g[2],$g[3]),$g[4])) }
        $f.Freeze(); $script:GlassFill = $f
    }
    return $script:GlassFill
}
# Recolour violet accents while retaining alpha, text and status colours.
function Convert-LauncherPalette([string]$Color) {
    if (-not $script:PaletteTargets.ContainsKey($script:UiStyle) -or [string]::IsNullOrWhiteSpace($Color) -or $Color[0] -ne '#') { return $Color }
    if ($script:PaletteCache.ContainsKey($Color)) { return $script:PaletteCache[$Color] }
    $hex = $Color.Substring(1); $alpha = ''
    if ($hex.Length -eq 8) { $alpha = $hex.Substring(0,2); $hex = $hex.Substring(2) } elseif ($hex.Length -ne 6) { return $Color }
    $r = [Convert]::ToInt32($hex.Substring(0,2),16) / 255.0
    $g = [Convert]::ToInt32($hex.Substring(2,2),16) / 255.0
    $b = [Convert]::ToInt32($hex.Substring(4,2),16) / 255.0
    $max = [Math]::Max($r,[Math]::Max($g,$b)); $min = [Math]::Min($r,[Math]::Min($g,$b)); $d = $max - $min
    if ($d -lt 0.025) { if ($script:Liquid) { return (Convert-LiquidGrey $Color $alpha $max) }; return $Color }
    if ($max -eq $r) { $h = (($g - $b) / $d) % 6 } elseif ($max -eq $g) { $h = ($b - $r) / $d + 2 } else { $h = ($r - $g) / $d + 4 }
    $h *= 60; if ($h -lt 0) { $h += 360 }
    # Pale or muddy tints of another hue (old browns, beiges, blue greys) are greys here too.
    if ($script:Liquid -and $d / $max -lt $(if ($h -lt 45) { 0.42 } else { 0.36 })) { return (Convert-LiquidGrey $Color $alpha $max) }
    if ($h -lt 235 -or $h -gt 300) { return $Color }
    $h = (($h + $script:PaletteTargets[$script:UiStyle] - 256.0 + 360.0) % 360.0) / 60.0
    $tone = $script:PaletteTones[$script:UiStyle]
    if ($tone -eq 'soft') { $d *= 0.66; if ($max -gt 0.35) { $max += (1 - $max) * 0.18 } }
    elseif ($tone -eq 'deep') { $d *= 0.86; if ($max -gt 0.35) { $max *= 0.82 } }
    $d = [Math]::Min($d,$max)
    $x = $d * (1 - [Math]::Abs(($h % 2) - 1)); $m = $max - $d
    $rgb = switch ([int][Math]::Floor($h)) {
        0 { @($d,$x,0.0) } 1 { @($x,$d,0.0) } 2 { @(0.0,$d,$x) }
        3 { @(0.0,$x,$d) } 4 { @($x,0.0,$d) } default { @($d,0.0,$x) }
    }
    $result = '#' + $alpha + (($rgb | ForEach-Object { '{0:X2}' -f [int][Math]::Round(([double]$_ + $m) * 255) }) -join '')
    $script:PaletteCache[$Color] = $result
    return $result
}
function Convert-NebulaAccent([string]$Color) {
    return (Convert-LauncherPalette (Convert-NebulaAccentBase $Color))
}
function Convert-ThemeXaml([string]$Xaml) {
    if ($script:UiTheme -eq 'hologramme') { return [regex]::Replace($Xaml,'#(?:[0-9A-Fa-f]{8}|[0-9A-Fa-f]{6})\b',{ param($m) Convert-NebulaAccent $m.Value.ToUpperInvariant() }) }
    if ($script:UiTheme -ne 'ember') { return $Xaml }
    $Xaml = [regex]::Replace($Xaml,'#(?:[0-9A-Fa-f]{8}|[0-9A-Fa-f]{6})\b',{ param($m) Convert-ThemeColor $m.Value.ToUpperInvariant() })
    $Xaml = $Xaml.Replace('CornerRadius="2,12,2,12"','CornerRadius="8"').Replace('CornerRadius="2,8,2,8"','CornerRadius="6"')
    $Xaml = [regex]::Replace($Xaml,'(<DropShadowEffect[^>]*?Opacity=")([0-9.]+)(")',{ param($m) $m.Groups[1].Value + ([double]::Parse($m.Groups[2].Value,[Globalization.CultureInfo]::InvariantCulture) * 0.3).ToString('0.##',[Globalization.CultureInfo]::InvariantCulture) + $m.Groups[3].Value })
    return $Xaml.Replace('FontFamily="Bahnschrift"','FontFamily="Segoe UI Variable Display, Segoe UI"')
}
# Main window in Ember: only the accent and background colours are swapped (a full conversion of this window
# left white patches over the background picture in WPF; pages and controls are converted by Convert-ThemeXaml).
function Convert-MainWindowXaml([string]$Xaml) {
    if ($script:UiLanguage -ne 'fr') {
        $Xaml = [regex]::Replace($Xaml,'(Text|ToolTip|Title)="([^"]*)"',{
            param($m)
            $value = Get-UiTranslation $m.Groups[2].Value
            if ($value -ceq $m.Groups[2].Value) { return $m.Value }
            $value = $value.Replace('&','&amp;').Replace('"','&quot;').Replace('<','&lt;').Replace('>','&gt;')
            return $m.Groups[1].Value + '="' + $value + '"'
        })
    }
    if ($script:UiTheme -eq 'hologramme') { return [regex]::Replace($Xaml,'#(?:[0-9A-Fa-f]{8}|[0-9A-Fa-f]{6})\b',{ param($m) Convert-NebulaAccent $m.Value.ToUpperInvariant() }) }
    if ($script:UiTheme -ne 'ember') { return $Xaml }
    foreach ($pair in @(@('39F0FF','F97316'),@('8B6CFF','EA580C'),@('8CF6FF','FDBA74'),@('5FD9EA','FB923C'),@('7FCFDD','FB923C'),@('4FA9BA','C2410C'),@('E6FBFF','F5F2EE'),@('F3FDFF','F5F2EE'),@('03050B','0C0B0A'),@('03060D','0C0B0A'),@('061424','141210'),@('110A26','1C1917'),@('03070F','0C0B0A'),@('10082A','141210'),@('102A3A','1C1917'),@('1B2230','1C1917'),@('344158','433B35'),@('382735','2A1D18'),@('604456','5A3A2A'))) {
        $Xaml = $Xaml.Replace($pair[0],$pair[1])
    }
    return $Xaml.Replace('CornerRadius="2,8,2,8"','CornerRadius="6"')
}
function Set-UiTheme([string]$Theme) {
    if (-not $script:UiStyles.Contains($Theme)) { return }
    New-Item -ItemType Directory -Path $script:AppDataPath -Force | Out-Null
    [IO.File]::WriteAllText($script:UiThemePath,$Theme,$script:Utf8NoBom)
    $notice = @{
        fr='Style enregistré. Il s''appliquera au prochain démarrage de Nebula.'
        en='Style saved. It will apply next time Nebula starts.'
        es='Estilo guardado. Se aplicará al reiniciar Nebula.'
        ru='Стиль сохранён. Он применится при следующем запуске Nebula.'
    }
    [void][System.Windows.MessageBox]::Show($notice[$script:UiLanguage],'Nebula Launcher','OK','Information')
}

$script:ColorMap = @{
    '#101B2A'='#17111C'; '#111B2A'='#1A1420'; '#111E2B'='#1C1421'; '#0A1421'='#15101C'; '#0A1420'='#15101C'; '#0A1320'='#15101C'; '#0B1421'='#17111D'; '#0B1420'='#17111D'; '#142031'='#201824'; '#142338'='#241427'; '#14283A'='#2A1728'; '#101827'='#17101C'; '#101A28'='#17101C'; '#10243C'='#211227'; '#0C1A2A'='#17101D'; '#0B1B2A'='#160B1B'; '#080F1A'='#0C0810'; '#07101C'='#0B0711'; '#07101A'='#0B0711'; '#0D1725'='#170D1C'; '#131326'='#271122'; '#1A2030'='#211725'; '#172A3B'='#29192D'; '#1D5362'='#A62D64'; '#26384B'='#423149'; '#263A4D'='#423149'; '#2B3C4F'='#423149'; '#34485C'='#503A54'; '#2A3A4B'='#49354D'; '#1D2D3E'='#3D2A42'; '#2C4054'='#493249'; '#17283A'='#3A2439'; '#1B2B3C'='#3C263B'; '#3A938B'='#D84890'; '#397D7A'='#D84890'; '#3C9C91'='#F55DA4'; '#17484A'='#702343'; '#193943'='#54213E'; '#154445'='#48203A'; '#161E2B'='#241523'; '#503141'='#6E3150'; '#2A1D2A'='#3B1A2A'; '#483454'='#572A51'; '#743A67'='#8E3974'; '#326F83'='#6A3167'; '#00743A'='#8E3974';
    '#58DCC8'='#FF65A8'; '#60DFCE'='#FF73B7'; '#8AF0DE'='#FFABD0'; '#7BE6D6'='#FF8FC4'; '#68E8D6'='#FF5FA2'; '#69D8D0'='#FF5FA2'; '#68DCD0'='#FF6AAE'; '#56D6D0'='#FF61A7'; '#79EFDC'='#FFB3D2'; '#79C1B5'='#FB7FB4'; '#8BD7D0'='#FFB4D3'; '#74AAA9'='#B06D8F'; '#42D5C2'='#FF5FA2'; '#84D9C9'='#FF85BE'; '#6EDBCB'='#FF7AB6'; '#6FE0C8'='#FF82BA'; '#75DACA'='#FF99C7'; '#87DCCD'='#FF91C4'; '#61DCC9'='#FF7EB8'; '#7C91A6'='#B7A5B6'; '#62778D'='#A08FA5'; '#61758A'='#A08FA5'; '#73869A'='#A998A8'; '#8294A7'='#A998A8'; '#8596A8'='#A998A8'; '#899BAD'='#AE9BAE'; '#91A5B8'='#B6A5B5'; '#95A6B8'='#B7A7B7'; '#A6B7C7'='#C0AFC0'; '#A8B7C6'='#BDAEBC'; '#A8B7C7'='#BDAEBC'; '#A9B8C6'='#C2B2C1'; '#AAB8C6'='#C2B2C1'; '#AFC2D2'='#CDBBCC'; '#B6C5D2'='#D1C0CF'; '#B8C8D6'='#D0BFCE'; '#B9C9D6'='#D1C2D0'; '#BBC8D6'='#D0C0CE'; '#C0CCD8'='#DDCAD8'; '#C1CEDA'='#DDCAD8'; '#C5D0DC'='#DDCDD9'; '#D1A889'='#E7A8BF'; '#D5E0EA'='#E7DDE6'; '#D7E2EC'='#F0E5EF'; '#E1E9F1'='#F6EDF5'; '#E1EAF2'='#F6EDF5'; '#E4FFF8'='#FFF2FA'; '#E5EDF5'='#F7F1F6'; '#E7EDF5'='#F7F1F6'; '#E8F0F7'='#F4ECF3'; '#EDF4FA'='#F7EFF6'; '#EEF4FA'='#F7EFF6'; '#F0F5F9'='#FFF7FC'; '#F1F6FA'='#FFF7FC'; '#F3F7FB'='#FFF7FC'; '#F4F7FB'='#FFF7FC'; '#FFBF98'='#FF9BBA'; '#FFBD96'='#FF9BBA'; '#FF9D8F'='#FF6D96'; '#FFD18D'='#F6B1D0';
}

# Convert the previous warm neon palette into the quieter graphite, cyan and violet system.
# This keeps existing page code and its contrast while refreshing every page consistently.
$script:ModernColorMap = @{
    '#0B0711'='#0B111A'; '#0C0810'='#0C111A'; '#15101C'='#101722'; '#160B1B'='#101620';
    '#170D1C'='#121A27'; '#17101C'='#121A26'; '#17101D'='#121A26'; '#17111C'='#121A27'; '#17111D'='#121A27';
    '#1A1420'='#171F2C'; '#1C1421'='#192231'; '#201824'='#1D2634'; '#211227'='#1E2434'; '#211725'='#1E2735';
    '#241427'='#20283A'; '#241523'='#202935'; '#271122'='#222941'; '#29192D'='#273247'; '#2A1728'='#273044';
    '#3A2439'='#263348'; '#3B1A2A'='#2B2F48'; '#3C263B'='#2A354B'; '#3D2A42'='#2D3C53'; '#423149'='#34445C';
    '#48203A'='#303C5A'; '#493249'='#35465E'; '#49354D'='#384760'; '#503A54'='#414D69'; '#54213E'='#37445E';
    '#572A51'='#414D69'; '#6A3167'='#6263A8'; '#6E3150'='#5D536A'; '#702343'='#454B6D'; '#8E3974'='#706CB5';
    '#A62D64'='#B56287'; '#D84890'='#62D8C8'; '#F55DA4'='#8B83FF';
    '#FF65A8'='#62D8C8'; '#FF73B7'='#78E0D3'; '#FFABD0'='#B4F1E8'; '#FF8FC4'='#8AE5D9'; '#FF5FA2'='#62D8C8';
    '#FF6AAE'='#66D9CC'; '#FF61A7'='#62D8C8'; '#FFB3D2'='#B4F1E8'; '#FB7FB4'='#9B8BFF'; '#FFB4D3'='#B4F1E8';
    '#B06D8F'='#A7B3C5'; '#FF85BE'='#8B83FF'; '#FF7AB6'='#7F80F2'; '#FF82BA'='#8887F7'; '#FF99C7'='#A8ABFF';
    '#FF91C4'='#A3A8FF'; '#FF7EB8'='#8B83FF'; '#B7A5B6'='#A7B3C5'; '#A08FA5'='#929FB2'; '#A998A8'='#A0ADBF';
    '#AE9BAE'='#A6B2C4'; '#B6A5B5'='#B2BECE'; '#B7A7B7'='#B2BECE'; '#C0AFC0'='#C0CAD7'; '#BDAEBC'='#BBC6D3';
    '#C2B2C1'='#C0CAD7'; '#CDBBCC'='#C8D2DE'; '#D1C0CF'='#CCD6E0'; '#D0BFCE'='#CBD5E0'; '#D1C2D0'='#CCD6E0';
    '#D0C0CE'='#CBD5E0'; '#DDCAD8'='#D8E0E9'; '#DDCDD9'='#D8E0E9'; '#E7A8BF'='#E6B9C9'; '#E7DDE6'='#E3E9F0';
    '#F0E5EF'='#EFF3F7'; '#F6EDF5'='#F3F6FA'; '#FFF2FA'='#F5F7FB'; '#F7F1F6'='#F3F6FA'; '#F4ECF3'='#F0F4F8';
    '#F7EFF6'='#F3F6FA'; '#FFF7FC'='#F8FAFC'; '#FF9BBA'='#F0A5B8'; '#FF6D96'='#EA7694'; '#F6B1D0'='#EDB7CA'
}

function Brush([string]$Color) {
    if ($script:ColorMap.ContainsKey($Color)) { $Color = $script:ColorMap[$Color] }
    if ($script:ModernColorMap.ContainsKey($Color)) { $Color = $script:ModernColorMap[$Color] }
    $Color = Convert-ThemeColor $Color
    $Color = Convert-NebulaAccent $Color
    $converter=New-Object System.Windows.Media.BrushConverter
    return $converter.ConvertFromString($Color)
}

# Titles written in capitals in the page code are shown in normal case; acronyms and product names keep their form.
$script:UiWords = @{ 'NEBULA'='Nebula'; 'ZENIX'='Zenix'; 'WINDOWS'='Windows'; 'DISCORD'='Discord'; 'ENGINE'='Engine'; 'XESS'='XeSS'; 'REFLEX'='Reflex'; 'STREAMLINE'='Streamline'; 'MENYOO'='Menyoo'; 'VICEHOOK'='ViceHook'; 'UNLOCKER'='Unlocker'; 'EMBER'='Ember'; 'VIOLET'='Violet'; 'GO'='Go'; 'MO'='Mo'; 'VICE'='Vice'; 'CITY'='City'; 'JASON'='Jason'; 'LUCIA'='Lucia' }
foreach ($word in 'GB','MB','GTA','VI','GPU','CPU','RAM','VRAM','FPS','DLSS','DLAA','FSR','RTX','GTX','AMD','NVIDIA','HUD','MFG','ASI','RT','FG','NR','SHA','HDR','TAA','DLL','INI','LOD','LMB','RR','EXE','PC','JSON','URL','ZIP','UI','SSD','ID','VSYNC','SER','RDNA','SDK','CAS','RCAS','PNG','SDR','OK') { $script:UiWords[$word] = $word }
$script:UiCaseCache = @{}
function ConvertTo-UiCase([string]$Text) {
    if ([string]::IsNullOrWhiteSpace($Text)) { return $Text }
    $Text = Get-UiTranslation $Text
    if ($script:UiCaseCache.ContainsKey($Text)) { return $script:UiCaseCache[$Text] }
    $words = [regex]::Matches($Text,'[\p{L}\d]+')
    $caps = 0; $letters = 0
    foreach ($m in $words) { if ($m.Value -cmatch '\p{L}{2}') { $letters++; if ($m.Value -ceq $m.Value.ToUpperInvariant()) { $caps++ } } }
    if ($letters -eq 0 -or $caps * 2 -lt $letters) { $script:UiCaseCache[$Text] = $Text; return $Text }
    $out = New-Object System.Text.StringBuilder; $last = 0
    foreach ($m in $words) {
        $gap = $Text.Substring($last,$m.Index - $last); [void]$out.Append($gap); $last = $m.Index + $m.Length
        $w = $m.Value
        if ($w -ceq $w.ToUpperInvariant() -and $w -cmatch '\p{L}' -and $w -notmatch '\d') {
            if ($script:UiWords.ContainsKey($w)) { $w = $script:UiWords[$w] }
            else { $w = $w.ToLowerInvariant(); if ($m.Index -eq 0 -or $gap -match '[•·:.!?/|«]\s*$' -or $out.ToString().Trim(' ').Length -eq 0) { $w = $w.Substring(0,1).ToUpperInvariant() + $w.Substring(1) } }
        }
        [void]$out.Append($w)
    }
    [void]$out.Append($Text.Substring($last))
    $script:UiCaseCache[$Text] = $out.ToString(); return $script:UiCaseCache[$Text]
}
# Three readable text tones (title, body, note) plus the accent; status colours (green, yellow, red) stay as written.
function Get-TextBrush([string]$Color,[double]$Size,[string]$Weight) {
    $b = Brush $Color
    if ($script:UiTheme -ne 'hologramme') { return $b }
    $c = $b.Color; $max = [Math]::Max($c.R,[Math]::Max($c.G,$c.B)) / 255.0; $min = [Math]::Min($c.R,[Math]::Min($c.G,$c.B)) / 255.0
    $l = ($max + $min) / 2; $d = $max - $min; $sat = 0.0; if ($d -gt 0.0001) { $sat = if ($l -gt 0.5) { $d / (2 - $max - $min) } else { $d / ($max + $min) } }
    $violet = ($c.B -ge $c.R -and $c.B -ge $c.G)
    if ($d -lt 0.14 -or ($violet -and $sat -lt 0.45)) { $hex = $(if ($l -ge 0.86) { '#F5F4FA' } elseif ($l -ge 0.72) { '#CBC9D6' } else { '#A19FB0' }) }
    elseif ($violet) { $hex = $(if ($Weight -ne 'Normal' -and $Size -ge 12) { '#F5F4FA' } else { '#B8A2FF' }) }
    else { return $b }
    return (New-Object System.Windows.Media.BrushConverter).ConvertFromString((Convert-LauncherPalette $hex))
}

function Txt([string]$Text,[double]$Size=13,[string]$Color='#E5EDF5',[string]$Weight='Normal') {
    $t = New-Object System.Windows.Controls.TextBlock
    $t.Foreground = Get-TextBrush $Color $Size $Weight
    if ($Size -le 9.5) { $Size = 11 } elseif ($Size -le 10.5) { $Size = 11.5 } elseif ($Size -le 11.5) { $Size = 12.5 } elseif ($Size -le 12.5) { $Size = 13 } elseif ($Size -le 13.5) { $Size = 14 }
    $t.Text = ConvertTo-UiCase $Text; $t.FontSize = $Size
    if ($Weight -ne 'Normal' -and $Size -ge 13) { $t.Margin = [System.Windows.Thickness]::new(0,0,0,4) }
    switch($Weight) {
        'Bold' { $t.FontWeight = [System.Windows.FontWeights]::Bold }
        'SemiBold' { $t.FontWeight = [System.Windows.FontWeights]::SemiBold }
        default { $t.FontWeight = [System.Windows.FontWeights]::Normal }
    }
    $t.FontFamily = [System.Windows.Media.FontFamily]::new($(if ($Weight -in @('Bold','SemiBold')) { 'Segoe UI Variable Display, Segoe UI' } else { 'Segoe UI Variable Text, Segoe UI' }))
    if ($Weight -eq 'Bold') { $t.FontWeight = [System.Windows.FontWeights]::SemiBold }
    $t.TextWrapping = 'Wrap'
    return $t
}

function Panel([double]$Padding=20,[string]$Accent='') {
    $b = New-Object System.Windows.Controls.Border
    $b.CornerRadius = [System.Windows.CornerRadius]::new(8)
    $b.Padding = [System.Windows.Thickness]::new($(if ($Padding -gt 0) { $Padding + 2 } else { 0 }))
    $b.Margin = [System.Windows.Thickness]::new(0,0,14,14)
    if ($null -eq $script:PanelFill) {
        $script:PanelFill = [System.Windows.Media.SolidColorBrush]::new((Get-Surface 30)); $script:PanelFill.Freeze()
        $script:PanelEdge = $(if ($script:Liquid -and $script:Visuals) { [NebulaGlass]::Rim() } else { [System.Windows.Media.SolidColorBrush]::new($(if ($script:Liquid) { [System.Windows.Media.Color]::FromArgb(70,206,177,255) } else { [System.Windows.Media.Color]::FromArgb(34,255,255,255) })) }); if ($script:PanelEdge.CanFreeze) { $script:PanelEdge.Freeze() }
    }
    $b.Background = $script:PanelFill; $b.BorderBrush = $script:PanelEdge; $b.BorderThickness = [System.Windows.Thickness]::new(1)
    if ($script:UiTheme -eq 'ember') {
        $b.CornerRadius = [System.Windows.CornerRadius]::new(14); $b.Effect = $null
        if ($null -eq $script:EmberPanelFill) {
            $fill = New-Object System.Windows.Media.LinearGradientBrush; $fill.StartPoint = [System.Windows.Point]::new(0,0); $fill.EndPoint = [System.Windows.Point]::new(0.85,1)
            [void]$fill.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromArgb(240,34,21,13),0))
            [void]$fill.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromArgb(236,18,13,10),0.42))
            [void]$fill.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromArgb(236,11,9,8),1))
            $fill.Freeze(); $script:EmberPanelFill = $fill
            $edge = New-Object System.Windows.Media.LinearGradientBrush; $edge.StartPoint = [System.Windows.Point]::new(0,0); $edge.EndPoint = [System.Windows.Point]::new(1,1)
            [void]$edge.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromArgb(190,251,146,60),0))
            [void]$edge.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromArgb(45,249,115,22),0.32))
            [void]$edge.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromArgb(22,249,115,22),0.7))
            [void]$edge.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromArgb(120,245,158,11),1))
            $edge.Freeze(); $script:EmberPanelEdge = $edge
        }
        $b.Background = $script:EmberPanelFill; $b.BorderBrush = $script:EmberPanelEdge
        $b.RenderTransform = New-Object System.Windows.Media.TranslateTransform
    }
    if ($script:Liquid) { $b.CornerRadius = [System.Windows.CornerRadius]::new(24); $b.Background = Get-GlassFill; $b.BorderBrush = $script:PanelEdge }
    if ($Accent) {
        # A notice: a soft wash of its colour from the left instead of a coloured outline.
        $b.BorderBrush = Brush $Accent; $b.BorderThickness = [System.Windows.Thickness]::new(3,0,0,0)
    }
    elseif ($script:Liquid -and $script:Visuals) { [NebulaGlass]::Follow($b); return $b }
    $b.Add_MouseEnter({
        param($s,$e)
        $hover = [System.Windows.Media.SolidColorBrush]::new((ThemeColor @(16,255,255,255)))
        $s.BorderBrush = $hover
        $anim = New-Object System.Windows.Media.Animation.ColorAnimation((ThemeColor @(46,255,255,255)),[System.Windows.Duration]::new([TimeSpan]::FromMilliseconds(150)))
        $hover.BeginAnimation([System.Windows.Media.SolidColorBrush]::ColorProperty,$anim)
        if ($s.RenderTransform -is [System.Windows.Media.TranslateTransform] -and -not $s.RenderTransform.IsFrozen) { $s.RenderTransform.BeginAnimation([System.Windows.Media.TranslateTransform]::YProperty,(New-Object System.Windows.Media.Animation.DoubleAnimation -2.0,([System.Windows.Duration]::new([TimeSpan]::FromMilliseconds(160))))) }
    })
    $b.Add_MouseLeave({
        param($s,$e)
        $s.BorderBrush = $(if ($script:UiTheme -eq 'ember' -and $null -ne $script:EmberPanelEdge) { $script:EmberPanelEdge } else { $script:PanelEdge })
        if ($s.RenderTransform -is [System.Windows.Media.TranslateTransform] -and -not $s.RenderTransform.IsFrozen) { $s.RenderTransform.BeginAnimation([System.Windows.Media.TranslateTransform]::YProperty,(New-Object System.Windows.Media.Animation.DoubleAnimation 0.0,([System.Windows.Duration]::new([TimeSpan]::FromMilliseconds(200))))) }
    })
    return $b
}

function Get-LiquidInk { return [System.Windows.Media.Brushes]::White }
function Get-LiquidFill {
    if ($null -eq $script:LiquidFill) {
        $f = New-Object System.Windows.Media.LinearGradientBrush; $f.StartPoint = [System.Windows.Point]::new(0,0); $f.EndPoint = [System.Windows.Point]::new(0,1)
        foreach ($g in @(@(178,140,255,0),@(136,76,246,0.45),@(98,40,214,1))) { [void]$f.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromRgb($g[0],$g[1],$g[2]),$g[3])) }
        $f.Freeze(); $script:LiquidFill = $f
    }
    return $script:LiquidFill
}
# Liquid button: a raised, glossy key. Under the pointer it fills up from below; pressed, it sinks onto its base.
function Get-LiquidButtonTemplate {
    if ($null -eq $script:LiquidButtonTemplate) {
        $script:LiquidButtonTemplate = [System.Windows.Markup.XamlReader]::Parse(@'
<ControlTemplate xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" TargetType="{x:Type Button}">
  <Grid x:Name="Chrome">
    <Grid RenderTransformOrigin="0.5,0.5">
      <Grid.RenderTransform><ScaleTransform x:Name="Push"/></Grid.RenderTransform>
      <Border x:Name="Body" CornerRadius="18" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}"/>
      <Border CornerRadius="17" Margin="1">
        <Border.Background>
          <LinearGradientBrush StartPoint="0,1" EndPoint="0.04,0">
            <GradientStop Color="#C8662DD4" Offset="-0.4"/>
            <GradientStop x:Name="Level" Color="#C8AC77FF" Offset="-0.08"/>
            <GradientStop x:Name="Skin" Color="#00AC77FF" Offset="-0.05"/>
          </LinearGradientBrush>
        </Border.Background>
      </Border>
      <Border CornerRadius="16" Margin="2">
        <Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#5CFFFFFF" Offset="0"/><GradientStop Color="#1CFFFFFF" Offset="0.2"/><GradientStop Color="#00FFFFFF" Offset="0.5"/><GradientStop Color="#00FFFFFF" Offset="0.78"/><GradientStop Color="#2EFFFFFF" Offset="1"/></LinearGradientBrush></Border.Background>
      </Border>
      <Border x:Name="Focus" CornerRadius="18" BorderBrush="#FFFFFF" BorderThickness="2" Opacity="0"/>
      <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="{TemplateBinding VerticalContentAlignment}" Margin="{TemplateBinding Padding}" RecognizesAccessKey="True"/>
    </Grid>
  </Grid>
  <ControlTemplate.Triggers>
    <Trigger Property="IsMouseOver" Value="True">
      <Trigger.EnterActions><BeginStoryboard><Storyboard>
        <DoubleAnimation Storyboard.TargetName="Level" Storyboard.TargetProperty="Offset" To="1.02" Duration="0:0:0.38"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation>
        <DoubleAnimation Storyboard.TargetName="Skin" Storyboard.TargetProperty="Offset" To="1.05" Duration="0:0:0.38"><DoubleAnimation.EasingFunction><CubicEase EasingMode="EaseOut"/></DoubleAnimation.EasingFunction></DoubleAnimation>
      </Storyboard></BeginStoryboard></Trigger.EnterActions>
      <Trigger.ExitActions><BeginStoryboard><Storyboard>
        <DoubleAnimation Storyboard.TargetName="Level" Storyboard.TargetProperty="Offset" To="-0.08" Duration="0:0:0.3"/>
        <DoubleAnimation Storyboard.TargetName="Skin" Storyboard.TargetProperty="Offset" To="-0.05" Duration="0:0:0.3"/>
      </Storyboard></BeginStoryboard></Trigger.ExitActions>
    </Trigger>
    <Trigger Property="IsPressed" Value="True">
      <Trigger.EnterActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="Push" Storyboard.TargetProperty="ScaleX" To="0.96" Duration="0:0:0.07"/><DoubleAnimation Storyboard.TargetName="Push" Storyboard.TargetProperty="ScaleY" To="0.92" Duration="0:0:0.07"/></Storyboard></BeginStoryboard></Trigger.EnterActions>
      <Trigger.ExitActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="Push" Storyboard.TargetProperty="ScaleX" To="1" Duration="0:0:0.6"><DoubleAnimation.EasingFunction><ElasticEase Oscillations="2" Springiness="5"/></DoubleAnimation.EasingFunction></DoubleAnimation><DoubleAnimation Storyboard.TargetName="Push" Storyboard.TargetProperty="ScaleY" To="1" Duration="0:0:0.6"><DoubleAnimation.EasingFunction><ElasticEase Oscillations="2" Springiness="5"/></DoubleAnimation.EasingFunction></DoubleAnimation></Storyboard></BeginStoryboard></Trigger.ExitActions>
    </Trigger>
    <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Focus" Property="Opacity" Value="0.9"/></Trigger>
    <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Chrome" Property="Opacity" Value="0.45"/></Trigger>
  </ControlTemplate.Triggers>
</ControlTemplate>
'@)
    }
    return $script:LiquidButtonTemplate
}

function Button([string]$Label,[scriptblock]$Click,[bool]$Primary=$false) {
    $b = New-Object System.Windows.Controls.Button
    $b.Content = (ConvertTo-UiCase $Label); $b.Padding = [System.Windows.Thickness]::new(18,10,18,10)
    $b.Margin = [System.Windows.Thickness]::new(0,8,9,4); $b.HorizontalAlignment = 'Left'; $b.BorderThickness = [System.Windows.Thickness]::new(1)
    if ($Primary) {
        $accentFill = [System.Windows.Media.SolidColorBrush]::new((Get-UiColor '#7444F0'))
        $accentFill.Freeze(); $b.Background = $accentFill
    } else { $b.Background = [System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromArgb(255,46,46,46)) }
    $b.BorderBrush = [System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromArgb($(if($Primary){0}else{22}),255,255,255))
    $b.Foreground = [System.Windows.Media.SolidColorBrush]::new($(if($Primary){[System.Windows.Media.Color]::FromRgb(255,255,255)}else{[System.Windows.Media.Color]::FromRgb(226,224,236)}))
    $b.FontWeight = [System.Windows.FontWeights]::SemiBold; $b.Cursor = [System.Windows.Input.Cursors]::Hand
    $b.FontFamily = [System.Windows.Media.FontFamily]::new('Segoe UI Variable Text, Segoe UI'); $b.FontSize = 13
    if ($script:UiTheme -eq 'ember') {
        $b.FontFamily = [System.Windows.Media.FontFamily]::new('Segoe UI Variable Display, Segoe UI'); $b.FontWeight = [System.Windows.FontWeights]::SemiBold
        if ($Primary) {
            $hot = [System.Windows.Media.LinearGradientBrush]::new([System.Windows.Media.Color]::FromRgb(0xFD,0xA4,0x4F),[System.Windows.Media.Color]::FromRgb(0xEA,0x58,0x0C),[System.Windows.Point]::new(0,0),[System.Windows.Point]::new(0,1))
            $hot.Freeze(); $b.Background = $hot; $b.Foreground = Brush '#1A0A00'; $b.BorderBrush = Brush '#FDBA74'; $b.Effect = $null
        } else {
            $b.Background = [System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromArgb(205,30,21,15)); $b.BorderBrush = [System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromArgb(110,180,110,60)); $b.Foreground = Brush '#F5E6D8'
        }
    }
    if ($script:Liquid) {
        if ($Primary) { $b.Background = Get-LiquidFill; $b.Foreground = Get-LiquidInk; $b.BorderBrush = [System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromArgb(190,233,217,255)) }
        else {
            $b.Background = [System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromArgb(40,214,190,255)); $b.BorderBrush = $(if ($script:Visuals) { [NebulaGlass]::Rim() } else { [System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromArgb(110,194,158,255)) })
            $b.Foreground = [System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromRgb(245,238,255))
        }
    }
    $b.MinHeight=40; $b.FocusVisualStyle=$null
    if ($null -eq $script:ModernButtonTemplate) {
        $template = @'
<ControlTemplate xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" TargetType="{x:Type Button}">
  <Grid x:Name="Chrome">
    <Border CornerRadius="6" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" SnapsToDevicePixels="True"/>
    <Border x:Name="Lit" CornerRadius="6" Background="#FFFFFF" Opacity="0"/>
    <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}" VerticalAlignment="{TemplateBinding VerticalContentAlignment}" Margin="{TemplateBinding Padding}" RecognizesAccessKey="True"/>
  </Grid>
  <ControlTemplate.Triggers>
    <Trigger Property="IsMouseOver" Value="True">
      <Trigger.EnterActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="Lit" Storyboard.TargetProperty="Opacity" To="0.10" Duration="0:0:0.12"/></Storyboard></BeginStoryboard></Trigger.EnterActions>
      <Trigger.ExitActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="Lit" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.18"/></Storyboard></BeginStoryboard></Trigger.ExitActions>
    </Trigger>
    <Trigger Property="IsPressed" Value="True"><Setter TargetName="Chrome" Property="Opacity" Value="0.72"/></Trigger>
    <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Chrome" Property="Opacity" Value="0.45"/></Trigger>
  </ControlTemplate.Triggers>
</ControlTemplate>
'@
        $script:ModernButtonTemplate = [System.Windows.Markup.XamlReader]::Parse((Convert-ThemeXaml $(if ($script:Liquid) { $template.Replace('CornerRadius="6"','CornerRadius="18"') } else { $template })))
    }
    $b.Template=$(if ($script:Liquid) { Get-LiquidButtonTemplate } else { $script:ModernButtonTemplate })
    $handler = {
        try { & $Click }
        catch {
            $detail = $_.Exception.Message
            try {
                New-Item -ItemType Directory -Path $script:LogPath -Force | Out-Null
                $entry = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + '  ' + $_.ToString() + [Environment]::NewLine
                [System.IO.File]::AppendAllText((Join-Path $script:LogPath 'ui-errors.log'),$entry,$script:Utf8NoBom)
            } catch { }
            Message ("Cette action a échoué : " + $detail) 'Action échouée' 'Error'
        }
    }.GetNewClosure()
    $b.Add_Click($handler)
    return $b
}

function Set-DarkCombo($Combo) {
    if ($null -eq $script:DarkComboTemplate) {
        $xaml = @"
<ControlTemplate xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" TargetType="{x:Type ComboBox}">
  <Grid>
    <ToggleButton x:Name="Toggle" Focusable="False" ClickMode="Press" IsChecked="{Binding IsDropDownOpen, Mode=TwoWay, RelativeSource={RelativeSource TemplatedParent}}">
      <ToggleButton.Template>
        <ControlTemplate TargetType="{x:Type ToggleButton}">
          <Border x:Name="Box" CornerRadius="6" Background="#262626" BorderBrush="#3A3A3A" BorderThickness="1">
            <Path HorizontalAlignment="Right" VerticalAlignment="Center" Margin="0,0,12,0" Data="M 0 0 L 5 5 L 10 0" Stroke="#62D8C8" StrokeThickness="1.8"/>
          </Border>
          <ControlTemplate.Triggers>
            <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Box" Property="BorderBrush" Value="#62D8C8"/></Trigger>
            <Trigger Property="IsChecked" Value="True"><Setter TargetName="Box" Property="BorderBrush" Value="#8B83FF"/></Trigger>
          </ControlTemplate.Triggers>
        </ControlTemplate>
      </ToggleButton.Template>
    </ToggleButton>
    <ContentPresenter IsHitTestVisible="False" Margin="12,0,30,0" VerticalAlignment="Center" HorizontalAlignment="Left" Content="{TemplateBinding SelectionBoxItem}" ContentTemplate="{TemplateBinding SelectionBoxItemTemplate}" TextElement.Foreground="#F0F4F8"/>
    <Popup x:Name="PART_Popup" Placement="Bottom" AllowsTransparency="True" Focusable="False" PopupAnimation="Fade" IsOpen="{TemplateBinding IsDropDownOpen}">
      <Border Margin="0,4,0,0" CornerRadius="10" Background="#17171B" BorderBrush="#353244" BorderThickness="1" MinWidth="{Binding ActualWidth, RelativeSource={RelativeSource TemplatedParent}}" MaxHeight="340">
        <ScrollViewer Margin="4" SnapsToDevicePixels="True"><StackPanel IsItemsHost="True" KeyboardNavigation.DirectionalNavigation="Contained"/></ScrollViewer>
      </Border>
    </Popup>
  </Grid>
  <ControlTemplate.Triggers>
    <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.45"/></Trigger>
  </ControlTemplate.Triggers>
</ControlTemplate>
"@
        if ($script:Liquid) { $xaml = $xaml.Replace('x:Name="Box" CornerRadius="6" Background="#262626" BorderBrush="#3A3A3A"','x:Name="Box" CornerRadius="14" Background="#262626" BorderBrush="#50C29EFF"').Replace('CornerRadius="10" Background="#17171B"','CornerRadius="16" Background="#17171B"') }
        $script:DarkComboTemplate = [System.Windows.Markup.XamlReader]::Parse((Convert-ThemeXaml $xaml))
        $itemXaml = @"
<Style xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" TargetType="{x:Type ComboBoxItem}">
  <Setter Property="Foreground" Value="#E3E9F0"/>
  <Setter Property="Template">
    <Setter.Value>
      <ControlTemplate TargetType="{x:Type ComboBoxItem}">
        <Border x:Name="Row" CornerRadius="7" Padding="10,7" Background="Transparent"><ContentPresenter/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsHighlighted" Value="True"><Setter TargetName="Row" Property="Background" Value="#2C2A3A"/></Trigger>
          <Trigger Property="IsSelected" Value="True"><Setter TargetName="Row" Property="Background" Value="#4A3488"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate>
    </Setter.Value>
  </Setter>
</Style>
"@
        $script:DarkComboItemStyle = [System.Windows.Markup.XamlReader]::Parse((Convert-ThemeXaml $itemXaml))
    }
    $Combo.Template = $script:DarkComboTemplate
    $Combo.ItemContainerStyle = $script:DarkComboItemStyle
    return $Combo
}

function Style-ComboItem($Item) {
    $Item.Background = Brush '#111B2A'
    $Item.Foreground = Brush '#EDF4FA'
    $Item.Padding = [System.Windows.Thickness]::new(9,6,9,6)
    return $Item
}

function ComboRow([string]$Key,[string]$Label,[string]$Hint,[array]$Options) {
    $grid = New-Object System.Windows.Controls.Grid; $grid.Margin = [System.Windows.Thickness]::new(0,9,0,9)
    $c1 = New-Object System.Windows.Controls.ColumnDefinition; $c1.Width = [System.Windows.GridLength]::new(1,[System.Windows.GridUnitType]::Star)
    $c2 = New-Object System.Windows.Controls.ColumnDefinition; $c2.Width = [System.Windows.GridLength]::new(204)
    [void]$grid.ColumnDefinitions.Add($c1); [void]$grid.ColumnDefinitions.Add($c2)
    $text = New-Object System.Windows.Controls.StackPanel
    [void]$text.Children.Add((Txt $Label 12 '#E1E9F1' 'SemiBold'))
    $text.Margin = [System.Windows.Thickness]::new(0,0,18,0); [void]$text.Children.Add((Txt $Hint 10 '#8294A7'))
    [void]$grid.Children.Add($text)
    $combo = New-Object System.Windows.Controls.ComboBox; $combo.Height = 39; $combo.VerticalContentAlignment = 'Center'
    $combo.Padding = [System.Windows.Thickness]::new(10,4,10,4); $combo.FontSize=12; $combo.FontWeight=[System.Windows.FontWeights]::SemiBold
    $combo.Background = Brush '#0A1421'; $combo.Foreground = Brush '#E8F0F7'; $combo.BorderBrush = Brush '#34485C'
    $combo = Set-DarkCombo $combo
    foreach($pair in $Options) { $item = New-Object System.Windows.Controls.ComboBoxItem; $item.Content=(Get-UiTranslation ([string]$pair[0])); $item.Tag=[string]$pair[1]; $item=Style-ComboItem $item; [void]$combo.Items.Add($item) }
    if ($Key -in $script:LaunchComboKeys) { $value = [string]$script:Config.launch.$Key }
    else { $value = [string]$script:Ini[$Key.ToLowerInvariant()] }
    if ([string]::IsNullOrWhiteSpace($value)) { $value = 'default' }
    if ($value -ne 'default' -and ($script:VodkaPictureKeys.Contains($Key) -or $script:VodkaUntestedKeys.Contains($Key)) -and -not (Test-VodkaValue $Key $value)) {
        $converted = (Get-LegacyConversion $script:Ini).Edits[$Key]
        if ($null -ne $converted) { $value = [string]$converted }
    }
    if ($Key -eq 'subrenderWorkers' -and [string]::IsNullOrWhiteSpace([string]$script:Config.launch.subrenderWorkers)) { $value = '8' }
    # A value set elsewhere (F10, the the engine launcher, by hand) that this list does not offer stays selectable as is,
    # so « Appliquer » never replaces it by accident. Values the engine refuses are not offered back.
    $listed = $false; foreach($existing in $combo.Items) { if([string]$existing.Tag -eq $value) { $listed = $true; break } }
    if (-not $listed -and $value -ne 'default') {
        $isVodkaKey = $script:VodkaPictureKeys.Contains($Key) -or $script:VodkaUntestedKeys.Contains($Key)
        if (-not $isVodkaKey -or (Test-VodkaValue $Key $value)) {
            $item = New-Object System.Windows.Controls.ComboBoxItem; $item.Content = (Get-UiTranslation $(($value + '  (valeur actuelle)'))); $item.Tag = $value; $item = Style-ComboItem $item; [void]$combo.Items.Add($item)
        }
    }
    Select-Combo $combo $value
    # The VRAM estimate follows the selection live; it only reads the controls.
    $combo.Add_SelectionChanged({ Update-VramGuard })
    [System.Windows.Controls.Grid]::SetColumn($combo,1); [void]$grid.Children.Add($combo)
    $script:Controls[$Key]=$combo
    if ($null -ne $script:SettingRows) { [void]$script:SettingRows.Add(@($grid,(ConvertTo-SearchText ($Label + ' ' + $Hint + ' ' + $Key)))) }
    return $grid
}

function Select-Combo($Combo,[string]$Value) {
    foreach($item in $Combo.Items) { if([string]$item.Tag -eq $Value) { $Combo.SelectedItem=$item; return } }
    # A value the list does not offer (one the engine refuses, say) shows as "default" instead of silently becoming the first choice.
    foreach($item in $Combo.Items) { if([string]$item.Tag -eq 'default') { $Combo.SelectedItem=$item; return } }
    if ($Combo.Items.Count -gt 0) { $Combo.SelectedIndex=0 }
}

function Get-ComboValue($Combo) {
    if ($null -eq $Combo -or $null -eq $Combo.SelectedItem) { return '' }
    if ($null -ne $Combo.SelectedItem.Tag) { return [string]$Combo.SelectedItem.Tag }
    return [string]$Combo.SelectedItem.Content
}

function Set-DrivingPreset([switch]$Quiet) {
    $hw = $script:HardwareProfile
    $modelPreset = [string]$hw.DlssPreset
    if ([string]::IsNullOrWhiteSpace($modelPreset)) { $modelPreset = 'default' }
    if ($null -eq $script:Config.launch.PSObject.Properties['dlssPreset']) { $script:Config.launch | Add-Member -NotePropertyName dlssPreset -NotePropertyValue $modelPreset -Force }
    else { $script:Config.launch.dlssPreset = $modelPreset }
    if($script:Controls.ContainsKey('dlssPreset')) { Select-Combo $script:Controls['dlssPreset'] $modelPreset }
    if($script:Controls.ContainsKey('frame_generator')) { Select-Combo $script:Controls['frame_generator'] ([string]$hw.PreferredFrameGenerator) }
    if($script:Controls.ContainsKey('frame_generation')) { Select-Combo $script:Controls['frame_generation'] ([string]$hw.FrameGeneration) }
    if($hw.IsRtx30 -and $hw.UseMfgUnlocker -and $script:Controls.ContainsKey('frame_generator')) { Select-Combo $script:Controls['frame_generator'] 'dlss' }
    if($script:Controls.ContainsKey('resolution')) { Select-Combo $script:Controls['resolution'] ([string]$hw.Resolution) }
    if($script:Controls.ContainsKey('upscaler')) { Select-Combo $script:Controls['upscaler'] ([string]$hw.PreferredUpscaler) }
    if($script:Controls.ContainsKey('upscaler_mode')) { Select-Combo $script:Controls['upscaler_mode'] ([string]$hw.UpscalerMode) }
    if($script:Controls.ContainsKey('frame_rate')) { Select-Combo $script:Controls['frame_rate'] ([string]$hw.FrameRate) }
    if($script:Controls.ContainsKey('subrenderWorkers')) { Select-Combo $script:Controls['subrenderWorkers'] ([string]$hw.Workers) }
    if($script:Controls.ContainsKey('shaderPrepMode')) { Select-Combo $script:Controls['shaderPrepMode'] 'balanced' }
    if($script:Controls.ContainsKey('texture_detail')) { Select-Combo $script:Controls['texture_detail'] ([string]$hw.TextureDetail) }
    if($script:Controls.ContainsKey('draw_scale')) { Select-Combo $script:Controls['draw_scale'] '0.9' }
    if($script:Controls.ContainsKey('crowd_density')) { Select-Combo $script:Controls['crowd_density'] '0.75' }
    if($script:Controls.ContainsKey('traffic_density')) { Select-Combo $script:Controls['traffic_density'] '0.75' }
    if($script:Controls.ContainsKey('upscaler_sharpening')) { Select-Combo $script:Controls['upscaler_sharpening'] '0.4' }
    foreach($key in @('motion_blur','depth_of_field','aim_vignette')) { if($script:Controls.ContainsKey($key)) { Select-Combo $script:Controls[$key] 'off' } }
    if(-not $hw.IsNvidiaRtx -and $script:Controls.ContainsKey('reflex')) { Select-Combo $script:Controls['reflex'] 'default' }
    if($script:Controls.ContainsKey('lazyPipelines')) { $script:Controls['lazyPipelines'].IsChecked = $false }
    if($script:Controls.ContainsKey('useMfgUnlocker')) { $script:Controls['useMfgUnlocker'].IsChecked = [bool]$hw.UseMfgUnlocker }
    if(-not $Quiet) { Message ('Profil net/stable adapté à ' + $hw.GpuName + ' : ' + [string]$hw.Resolution + ', ' + [string]$hw.PreferredUpscaler + ' ' + [string]$hw.UpscalerMode + ', Frame Generation ' + [string]$hw.FrameGeneration + '. Enregistre-le seulement si tu veux activer ce profil; Nebula crée une copie des réglages actuels lors de la sauvegarde.') 'Profil matériel Nebula' 'Information' }
}

# The upscaler the profiles pick on this card, by the name its maker gives it.
function Get-UpscalerWord {
    switch ([string]$script:HardwareProfile.PreferredUpscaler) { 'dlss' { 'DLSS' } 'xess' { 'XeSS' } default { 'FSR' } }
}

function Get-GraphicsPresetValues([string]$Preset) {
    $hw = $script:HardwareProfile
    $vram = [int]$hw.VramGb
    $small = ($vram -eq 0 -or $vram -le 8)
    $screenIs1440p = ([int]$hw.DisplayWidth -ge 2560 -and [int]$hw.DisplayHeight -ge 1440)
    $screenIs4k = ([int]$hw.DisplayWidth -ge 3840 -and [int]$hw.DisplayHeight -ge 2160)
    # Output at the monitor's own size when the card can afford it: a 1080p picture stretched on a
    # 1440p panel is blurrier than 1440p output upscaled by DLSS/FSR from a lower render size.
    if ($vram -ge 12 -and $screenIs4k) { $resolution = '3840x2160' }
    elseif ($vram -ge 8 -and $screenIs1440p) { $resolution = '2560x1440' }
    else { $resolution = '1920x1080' }
    $upscaler = [string]$hw.PreferredUpscaler
    if ($upscaler -notin @('dlss','fsr') -and -not ($upscaler -eq 'xess' -and $hw.IsIntelArc)) { $upscaler = 'default' }
    $dlssPreset = [string]$hw.DlssPreset
    if ([string]::IsNullOrWhiteSpace($dlssPreset)) { $dlssPreset = 'default' }
    # Frame Generation is off in every profile: the player turns it on.
    $values = [ordered]@{
        resolution=$resolution; upscaler=$upscaler; upscaler_mode='quality'; dlssPreset=$dlssPreset
        frame_rate='60'; frame_generation='off'; reflex=$(if($hw.IsNvidiaRtx){'on'}else{'default'})
        texture_detail=$(if($small){'1 level down'}else{'full'}); rt='hardware'
        reflection_quality=$(if($small){'medium'}else{'high'})
        draw_scale='0.9'; crowd_density='0.85'; traffic_density='0.85'; upscaler_sharpening='0.3'
        motion_blur='off'; depth_of_field='off'; heat_haze='off'; anisotropy='auto'
    }
    switch ($Preset) {
        'Économie' {
            $values.upscaler_mode=if($resolution -eq '1920x1080'){'balanced'}else{'performance'}
            $values.texture_detail=if($small){'2 levels down'}else{'1 level down'}
            $values.rt='hardware'; $values.reflection_quality='low'; $values.draw_scale='0.8'; $values.crowd_density='0.65'; $values.traffic_density='0.65'
            $values.upscaler_sharpening='0.4'
        }
        'Performances' {
            $values.upscaler_mode=if($resolution -eq '1920x1080'){'quality'}else{'balanced'}
            $values.rt='hardware'; $values.reflection_quality='low'; $values.draw_scale='0.8'; $values.crowd_density='0.75'; $values.traffic_density='0.75'
            $values.upscaler_sharpening='0.4'
        }
        'Équilibré' {
            if ($resolution -eq '3840x2160') { $values.upscaler_mode='balanced' }
            if ($small) { $values.rt='hardware'; $values.reflection_quality='medium' }
        }
        'Qualité' {
            if ($resolution -eq '3840x2160') { $values.upscaler_mode='balanced' }
            $values.reflection_quality=if($small){'high'}else{'ultra'}
            $values.draw_scale='1.0'; $values.crowd_density='1.0'; $values.traffic_density='1.0'
            $values.ray_reconstruction=if($hw.IsNvidiaRtx -and $upscaler -eq 'dlss' -and -not $small){'on'}else{'off'}
            $values.anisotropy='auto'  # sharp roads and floors at an angle (engine with LARP_ANISOTROPY)
        }
        'DLSS 5' {
            # DLSS 5 Neural Rendering redraws the finished picture; ray tracing (the largest GPU cost measured in
            # the logs) goes off on 8 GB cards to pay for it.
            $values.upscaler='dlss'
            $values.upscaler_mode='quality'
            if (Test-Dlss5Viable) {
                $values.neural_rendering='on'; $values.neural_rendering_scale=if($vram -ge 20){'75%'}else{'50%'}
                $values.rt='hardware'; $values.reflection_quality='high'
            } else {
                # Too heavy for this card: the full, sharp picture without the neural model.
                $values.neural_rendering='off'
                $values.rt='hardware'
                $values.reflection_quality='high'
            }
            $values.ray_reconstruction='off'
            $values.texture_detail=if($small){'1 level down'}else{'full'}
            $values.draw_scale='1.0'; $values.crowd_density='1.0'; $values.traffic_density='1.0'
            $values.upscaler_sharpening='0.3'
        }
        'Qualité maximale' {
            $values.texture_detail=if($small){'1 level down'}else{'full'}
            $values.reflection_quality=if($small){'high'}else{'ultra'}
            $values.upscaler_mode=if($resolution -eq '3840x2160'){'quality'}elseif($small){'quality'}else{'native'}
            $values.draw_scale='1.0'; $values.crowd_density='1.0'; $values.traffic_density='1.0'
            $values.ray_reconstruction=if($hw.IsNvidiaRtx -and $upscaler -eq 'dlss'){'on'}else{'off'}
            $values.aim_vignette='off'
            $values.anisotropy='auto'
            if ($vram -eq 0 -or $vram -le 6) {
                $values.resolution='1920x1080'; $values.texture_detail='2 levels down'; $values.rt='hardware'
                $values.reflection_quality='low'; $values.upscaler_mode='balanced'; $values.draw_scale='0.9'
                $values.crowd_density='0.85'; $values.traffic_density='0.85'; $values.ray_reconstruction='off'
            }
        }
    }
    return $values
}

# Turns every blur the engine can turn off: motion blur, depth of field, heat haze, the two vignettes and the
# dark edges, and keeps a light sharpening after DLSS/FSR. Only the on-screen controls change.
function Apply-SharpImage {
    foreach ($key in @('motion_blur','depth_of_field','heat_haze','vignette','aim_vignette','dark_edges')) {
        if ($script:Controls.ContainsKey($key)) { Select-Combo $script:Controls[$key] 'off' }
    }
    if ($script:Controls.ContainsKey('upscaler_sharpening') -and (Get-ComboValue $script:Controls.upscaler_sharpening) -in @('default','off','')) { Select-Combo $script:Controls.upscaler_sharpening '0.3' }
    if ($script:Controls.ContainsKey('upscaler_sharpener')) { Select-Combo $script:Controls.upscaler_sharpener 'rcas' }
    if ($script:Controls.ContainsKey('mipBias')) { Select-Combo $script:Controls.mipBias 'auto' }
    if ($script:Controls.ContainsKey('upscaler_mode') -and (Get-ComboValue $script:Controls.upscaler_mode) -in @('performance','ultra performance') -and [int]$script:HardwareProfile.VramGb -ge 8) { Select-Combo $script:Controls.upscaler_mode 'balanced' }
    Update-VramGuard
    if ($script:Controls.ContainsKey('presetStatus')) { $script:Controls.presetStatus.Text = (Get-UiTranslation $('Image nette sélectionnée : flou de mouvement, profondeur de champ, mirage de chaleur, vignettes et bords sombres désactivés; netteté RCAS 0.3; textures au LOD NVIDIA (mip bias auto). Si des blocs carrés apparaissent sur les bords, réactive « Bords sombres » (option partielle dans Nebula Engine). Rien n''est écrit avant « Appliquer ».')) }
}

# A transparent estimate, not a measurement: it lists what weighs on video memory and frame time on this
# card, with the internal render size the upscaler really uses. the engine has no hard VRAM cap; the engine's F9 overlay
# in game shows the real usage.
function Get-VramGuard {
    $hw = $script:HardwareProfile
    $vram = [int]$hw.VramGb
    $res = if ($script:Controls.ContainsKey('resolution')) { Get-ComboValue $script:Controls.resolution } else { [string]$script:Config.launch.resolution }
    $ultra = if ($script:Controls.ContainsKey('ultrawide')) { [bool]$script:Controls.ultrawide.IsChecked } else { [bool]$script:Config.launch.ultrawide }
    $outW = [int]$hw.DisplayWidth; $outH = [int]$hw.DisplayHeight
    $sent = Get-LaunchResolution ([pscustomobject]@{ resolution=$res; ultrawide=$ultra })
    if ($sent -match '^(\d+)x(\d+)$') { $outW = [int]$Matches[1]; $outH = [int]$Matches[2] }
    $get = { param($k,$d) if ($script:Controls.ContainsKey($k)) { $v = Get-ComboValue $script:Controls[$k]; if ([string]::IsNullOrWhiteSpace($v)) { $d } else { $v } } else { $d } }
    $upscaler = & $get 'upscaler' 'default'; $mode = & $get 'upscaler_mode' 'default'; $tex = & $get 'texture_detail' 'default'
    $rt = & $get 'rt' ([string]$script:Config.launch.rt); $fg = & $get 'frame_generation' 'off'; $rr = & $get 'ray_reconstruction' 'default'
    $refl = & $get 'reflection_quality' 'default'
    $scale = if ($upscaler -in @('dlss','fsr','xess') -and $script:UpscalerScale.ContainsKey($mode)) { [double]$script:UpscalerScale[$mode] } elseif ($upscaler -in @('dlss','fsr','xess')) { 2.0/3.0 } else { 2.0/3.0 }
    $renderW = [int]([Math]::Round($outW * $scale / 16) * 16); $renderH = [int]([Math]::Round($outH * $scale / 16) * 16)
    $points = 0; $notes = New-Object 'System.Collections.Generic.List[string]'
    $pixels = $outW * $outH
    if ($pixels -gt 2560 * 1440) { $points += 3; [void]$notes.Add("Sortie ${outW}×${outH} : les tampons de sortie, de génération d'images et de l'UI suivent cette taille.") }
    elseif ($pixels -gt 1920 * 1080) { $points += 1 }
    if (-not $ultra -and $outW -gt [int]$hw.DisplayWidth) { $points += 2; [void]$notes.Add("La sortie dépasse l'écran (${outW} px pour un écran de $($hw.DisplayWidth) px) : coût sans gain visible.") }
    if ($upscaler -eq 'off') { [void]$notes.Add('Upscaler du jeu (TAAU) : pas de DLSS/FSR actif.') }
    elseif ($upscaler -notin @('dlss','fsr','xess')) { [void]$notes.Add('Upscaler non choisi : Nebula Engine garde sa valeur par défaut.') }
    if ($mode -eq 'native' -and $upscaler -in @('dlss','fsr','xess')) { $points += 2; [void]$notes.Add('DLAA / natif : rendu interne à pleine taille, le plus coûteux.') }
    if ($rt -eq 'hardware') { $points += 2; [void]$notes.Add('Ray tracing matériel actif : structures BVH en VRAM et coût GPU important en ville.') }
    if ($tex -in @('full','default')) { $points += 2; [void]$notes.Add('Textures complètes : chaque niveau en moins retire environ les trois quarts de la mémoire des textures proches (doc Nebula Engine).') }
    if ($fg -ne 'off' -and $fg -ne 'default') { $points += 1; [void]$notes.Add("Frame Generation $fg : tampons supplémentaires; images affichées en plus, pas d'images calculées.") }
    if ($rr -eq 'on') { $points += 1; [void]$notes.Add('Ray Reconstruction : modèle DLSS-RR chargé en plus du DLSS.') }
    if ($refl -eq 'ultra') { $points += 1 }
    $nr = & $get 'neural_rendering' 'default'

    if ($nr -eq 'on') { $points += 2; [void]$notes.Add('DLSS 5 Neural Rendering : modèle neuronal en plus, Nebula Engine prévient qu''il coûte FPS et VRAM.') }
    $draw = & $get 'draw_scale' 'default'; $drawN = 0.0
    if ([double]::TryParse(([string]$draw).TrimEnd('%'),[Globalization.NumberStyles]::Float,[Globalization.CultureInfo]::InvariantCulture,[ref]$drawN)) { if (([string]$draw).EndsWith('%')) { $drawN = $drawN / 100 }; if ($drawN -gt 1.0) { $points += 1; [void]$notes.Add('Distance de dessin au-dessus de 100 % : plus d''objets et de textures chargés au loin.') } }
    if ($fg -in @('3x','4x') -and -not $hw.NativeMfg) { [void]$notes.Add("Frame Generation $fg sans RTX 50 : passe par MFG-Unlocker (tiers); le pilote peut limiter à 2×.") }
    $budget = if ($vram -ge 16) { 99 } elseif ($vram -ge 12) { 9 } elseif ($vram -ge 10) { 7 } elseif ($vram -ge 8) { 6 } elseif ($vram -gt 0) { 4 } else { 4 }
    $level = if ($points -ge $budget + 2) { 'ÉLEVÉ' } elseif ($points -ge $budget) { 'MOYEN' } else { 'FAIBLE' }
    $reserve = [int](& $get 'vramReserveMb' ([string]$script:Config.launch.vramReserveMb))
    if ($reserve -gt 0 -and $vram -gt 0) { [void]$notes.Add(('Réserve active : Nebula Engine vise au plus {0} Mo (--card-budget), {1} Mo laissés aux autres programmes.' -f ($vram * 1024 - $reserve),$reserve)) }
    if ($level -ne 'FAIBLE' -and $vram -gt 0 -and $vram -le 8) {
        $tips = New-Object 'System.Collections.Generic.List[string]'
        if ($rt -eq 'hardware') { [void]$tips.Add('ray tracing désactivé') }
        if ($tex -in @('full','default')) { [void]$tips.Add('textures « 1 niveau en moins »') }
        if ($pixels -gt 2560 * 1440 -or (-not $ultra -and $outW -gt [int]$hw.DisplayWidth)) { [void]$tips.Add('sortie à la taille de l''écran') }
        if ($mode -eq 'native') { [void]$tips.Add('mode Quality au lieu de DLAA') }
        if ($reserve -eq 0) { [void]$tips.Add('réserve VRAM de 1 Go si un navigateur ou OBS reste ouvert') }
        if ($rr -eq 'on') { [void]$tips.Add('Ray Reconstruction désactivée') }
        [void]$tips.Add('ou le bouton « Garde-fou ' + $vram + ' Go » qui fait tout ça en gardant le ray tracing')
        if ($tips.Count -gt 0) { [void]$notes.Add('Conseil pour ' + $vram + ' Go : ' + ($tips -join ', ') + '.') }
    }
    $vramText = if ($vram -gt 0) { "$vram Go" } else { 'VRAM inconnue' }
    $summary = "Risque VRAM $level pour $vramText • sortie ${outW}×${outH} • rendu interne ≈ ${renderW}×${renderH}"
    return [pscustomobject]@{ Level=$level; Points=$points; Budget=$budget; Summary=$summary; Notes=$notes; RenderW=$renderW; RenderH=$renderH }
}

# One click for cards of 8 GB or less: keeps ray tracing (the engine 0.7.6 fixed its memory use) and the sharp
# picture, and removes what fills the card first: full textures, output above the screen, DLAA, the RR model.
# The engine targets a lower card budget (--card-budget) so its streaming gives memory back before it overflows.
# One click for 8 GB cards at 1440p: less VRAM, sharper picture, more real frames, less latency.
# What weighs most on an 8 GB card in the engine 0.7.6 is hardware ray tracing (BVH in VRAM, GPU time) and
# Frame Generation 3x/4x (buffers, and on RTX 40 three generated frames for one real frame). Without them,
# the memory goes back to the textures (1 level down instead of 2), and the real frame rate rises, which is
# what lowers latency. DLSS stays on (Quality); sharpening 0.3 instead of 1 avoids halos and shimmer.
# DLSS 5 on an 8 GB card: in the logs of this PC the model ran at 2560x1440 (100 %) and left 4 to 9 real frames a
# second, or the engine turned it off for lack of video memory. At 25 % the model does less work (the engine: « lower settings reduce GPU work and fine detail »).
# The room comes from what costs most here: ray tracing, Frame Generation (and MFG-Unlocker), full textures.
function Apply-Dlss5TrialProfile {
    $set = { param($k,$v) if ($script:Controls.ContainsKey($k) -and $script:Controls[$k] -is [System.Windows.Controls.ComboBox] -and $script:Controls[$k].IsEnabled) { Select-Combo $script:Controls[$k] $v } }
    if (-not ($script:Controls.ContainsKey('neural_rendering') -and $script:Controls.neural_rendering.IsEnabled)) {
        Message 'Le modèle DLSS 5 de Nebula Engine n''est pas installé : utilise d''abord « Graphismes DLSS 5 » sur l''accueil, qui le télécharge (même source et même empreinte que Nebula Engine).' 'Essai DLSS 5' 'Information'; return
    }
    & $set 'upscaler' 'dlss'
    & $set 'upscaler_mode' 'balanced'
    & $set 'neural_rendering' 'on'
    & $set 'neural_rendering_scale' '25%'
    & $set 'ray_reconstruction' 'off'
    & $set 'rt' 'hardware'  # RT off breaks indoor lighting (VODKA CHANGELOG 0.4.5)
    & $set 'frame_generation' 'off'
    & $set 'mfgMultiplier' 'auto'
    if ($script:Controls.ContainsKey('useMfgUnlocker') -and $script:Controls.useMfgUnlocker.IsEnabled) { $script:Controls.useMfgUnlocker.IsChecked = $false }
    & $set 'texture_detail' '1 level down'
    & $set 'upscaler_sharpening' '0.3'
    & $set 'upscaler_sharpener' 'rcas'
    & $set 'reflex' 'on'
    foreach ($key in @('motion_blur','depth_of_field','heat_haze')) { & $set $key 'off' }
    $script:VramTrimUndo = @()
    Update-VramGuard
    if ($script:Controls.ContainsKey('presetStatus')) { $script:Controls.presetStatus.Text = (Get-UiTranslation $('Essai DLSS 5 sélectionné : le vrai DLSS 5 de Nebula Engine avec son modèle à 25 %, ray tracing gardé (le couper casse l''éclairage des intérieurs) (au lieu de 100 % dans tes parties précédentes : moins de travail pour la carte, un peu moins de détails fins), DLSS Équilibré, Frame Generation et MFG-Unlocker coupés (avec eux, Nebula Engine met DLSS 5 en pause), textures 1 niveau en moins, Reflex. Ce n''est pas garanti : après la partie, l''accueil montre si DLSS 5 a tenu et tes vraies FPS. Rien n''est écrit avant « Appliquer ».')) }
}

function Apply-SharpFluidProfile {
    $set = { param($k,$v) if ($script:Controls.ContainsKey($k) -and $script:Controls[$k] -is [System.Windows.Controls.ComboBox] -and $script:Controls[$k].IsEnabled) { Select-Combo $script:Controls[$k] $v } }
    & $set 'rt' 'hardware'  # RT off breaks indoor lighting (VODKA CHANGELOG 0.4.5)
    & $set 'texture_detail' '1 level down'
    & $set 'upscaler' 'dlss'
    & $set 'upscaler_mode' 'quality'
    & $set 'upscaler_sharpening' '0.3'
    & $set 'upscaler_sharpener' 'rcas'
    & $set 'mipBias' 'auto'
    & $set 'ray_reconstruction' 'off'
    & $set 'neural_rendering' 'off'
    $fgNow = if ($script:Controls.ContainsKey('frame_generation')) { Get-ComboValue $script:Controls.frame_generation } else { 'off' }
    if ($fgNow -in @('3x','4x')) { & $set 'frame_generation' '2x' }
    # MFG-Unlocker at 5x/6x overrides the frame generation chosen above (1.11.2 and earlier kept 6x): follow it again.
    & $set 'mfgMultiplier' 'auto'
    & $set 'reflex' 'on'  # boost + Frame Generation: 512 of 797 hitches held by Reflex (~37 ms each) in a 1 h session here
    & $set 'crowd_density' '1.0'
    & $set 'vramReserveMb' '1024'
    foreach ($key in @('motion_blur','depth_of_field','heat_haze')) { & $set $key 'off' }
    $script:VramTrimUndo = @()
    Update-VramGuard
    if ($script:Controls.ContainsKey('presetStatus')) { $script:Controls.presetStatus.Text = (Get-UiTranslation $('Net + fluide sélectionné : ray tracing gardé en Matériel (le couper casse l''éclairage des intérieurs, d''après Nebula Engine), textures 1 niveau en moins au lieu de 2 (plus nettes), DLSS Quality gardé, netteté 0.3 au lieu de 1 (pas de halos ni de scintillement), Frame Generation 2× au lieu de 3× à 6× (moins de latence, MFG-Unlocker remis sur « Comme la Frame Generation »), DLSS 5 coupé, Reflex activé (Boost retenait l''image : 512 saccades sur 797 dans une partie d''une heure ici), foule 100 %, réserve 1 Go, flous coupés. Rien n''est écrit avant « Appliquer ».')) }
}

function Apply-SmallVramGuard {
    $hw = $script:HardwareProfile
    if ($script:Controls.ContainsKey('texture_detail') -and (Get-ComboValue $script:Controls.texture_detail) -in @('full','default')) { Select-Combo $script:Controls.texture_detail '1 level down' }
    if ($script:Controls.ContainsKey('resolution')) { $res = Get-ComboValue $script:Controls.resolution; if ($res -match '^(\d+)x' -and [int]$Matches[1] -gt [int]$hw.DisplayWidth) { Select-Combo $script:Controls.resolution 'default' } }
    if ($script:Controls.ContainsKey('upscaler_mode') -and (Get-ComboValue $script:Controls.upscaler_mode) -eq 'native') { Select-Combo $script:Controls.upscaler_mode 'quality' }
    if ($script:Controls.ContainsKey('ray_reconstruction')) { Select-Combo $script:Controls.ray_reconstruction 'off' }
    if ($script:Controls.ContainsKey('neural_rendering')) { Select-Combo $script:Controls.neural_rendering 'default' }
    if ($script:Controls.ContainsKey('reflection_quality') -and (Get-ComboValue $script:Controls.reflection_quality) -eq 'ultra') { Select-Combo $script:Controls.reflection_quality 'high' }
    if ($script:Controls.ContainsKey('vramReserveMb') -and (Get-ComboValue $script:Controls.vramReserveMb) -eq '0') { Select-Combo $script:Controls.vramReserveMb '1024' }
    if ($script:Controls.ContainsKey('mipBias')) { Select-Combo $script:Controls.mipBias 'auto' }
    Update-VramGuard
    if ($script:Controls.ContainsKey('presetStatus')) { $script:Controls.presetStatus.Text = (Get-UiTranslation $('Garde-fou ' + [int]$hw.VramGb + ' Go sélectionné : textures 1 niveau en moins (≈ −75 % sur les textures proches selon Nebula Engine), sortie pas plus grande que l''écran, Quality au lieu de DLAA, Ray Reconstruction coupée, reflets ultra → élevés, budget VRAM du moteur abaissé de 1 Go (--card-budget), netteté des textures NVIDIA. Ray tracing et image nette gardés. Rien n''est écrit avant « Appliquer ».')) }
}

function Get-VramFit([hashtable]$Override = @{}) {
    $hw = $script:HardwareProfile
    $get = { param($k,$d) if ($Override.ContainsKey($k)) { return [string]$Override[$k] }; if ($script:Controls.ContainsKey($k)) { $v = Get-ComboValue $script:Controls[$k]; if ([string]::IsNullOrWhiteSpace($v)) { $d } else { $v } } else { $d } }
    $console = & $get 'console' ([string]$script:Config.launch.console); $x = $console -eq 'series-x'
    $res = & $get 'resolution' ([string]$script:Config.launch.resolution)
    $ultra = if ($script:Controls.ContainsKey('ultrawide')) { [bool]$script:Controls.ultrawide.IsChecked } else { [bool]$script:Config.launch.ultrawide }
    $outW = [int]$hw.DisplayWidth; $outH = [int]$hw.DisplayHeight
    $sent = Get-LaunchResolution ([pscustomobject]@{ resolution=$res; ultrawide=$ultra })
    if ($sent -match '^(\d+)x(\d+)$') { $outW = [int]$Matches[1]; $outH = [int]$Matches[2] }
    $nvidia = [bool]$hw.IsNvidiaRtx
    $up = & $get 'upscaler' 'default'
    $dlss = $nvidia -and $up -in @('dlss','default')
    $mode = & $get 'upscaler_mode' 'default'
    $eff = if ($mode -in @('default','auto')) { if ($x) { 'performance' } else { 'quality' } } else { $mode }
    $fgSel = & $get 'frame_generation' 'off'
    $fg = switch ($fgSel) { '2x' { 45 } '3x' { 60 } '4x' { 75 } default { 0 } }
    $segs = New-Object 'System.Collections.Generic.List[object]'
    $add = { param($id,$label,$cost,$kind) if ($cost -gt 0) { [void]$segs.Add([pscustomobject]@{ Id=$id; Label=$label; Cost=[int]$cost; Kind=$kind }) } }
    & $add 'console' $(if ($x) { 'Base Series X' } else { 'Base Series S' }) $(if ($x) { 570 } else { 540 }) 'base'
    $pixels = [double]$outW * $outH
    $outCost = if ($pixels -le 0) { 0 } elseif ($pixels -le 3686400) { [Math]::Round([Math]::Max(0.0,$pixels - 2073600) * 50 / 1612800) } else { 50 + [Math]::Round(($pixels - 3686400) * 60 / 4608000) }
    & $add 'resolution' ("Sortie ${outW}×${outH}") $outCost 'base'
    if ($dlss -and (& $get 'ray_reconstruction' 'default') -eq 'on') { & $add 'ray_reconstruction' 'Ray Reconstruction' 90 'experimental' }
    if ($nvidia -and $up -ne 'off' -and (& $get 'neural_rendering' 'default') -eq 'on') { & $add 'neural_rendering' 'Neural Rendering (DLSS 5)' 80 'experimental' }
    & $add 'frame_generation' ('Frame Generation ' + $fgSel) $fg 'feature'
    if ($nvidia -and $up -ne 'off' -and (& $get 'frame_warp' 'default') -eq 'on' -and ($fg -eq 0 -or (& $get 'frame_generator' 'default') -in @('default','dlss'))) { & $add 'frame_warp' 'Reflex 2 Frame Warp' 25 'experimental' }
    if ($dlss) { & $add 'upscaler_mode' ('Mode DLSS ' + $eff) $(switch ($eff) { 'quality' { 15 } 'ultra quality' { 30 } 'native' { 45 } default { 0 } }) 'feature' }
    # Measured: what the card really held in the last session beyond the engine's own estimate for it (textures, the world).
    $source = 'modèle ' + $script:EngineName + ' ' + $script:VodkaVersion + ' (mesure à la prochaine partie)'
    $m = Get-MeasuredVram
    if ($null -ne $m) {
        $tex = & $get 'texture_detail' 'default'; if ($tex -eq 'default') { $tex = 'full' }
        $levels = @{ 'full'=0; '1 level down'=1; '2 levels down'=2 }
        # No estimate of the engine in that log: the options are taken as they are now.
        $gap = $m.GapCost; if ($gap -lt 0 -and $m.CardCost -gt 0) { $sum = 0; foreach ($q in $segs) { $sum += $q.Cost }; $gap = $m.CardCost - $sum }
        if ($levels.ContainsKey($tex) -and $levels.ContainsKey($m.Texture) -and $levels[$tex] -ne $levels[$m.Texture]) {
            # Each level down takes about three quarters off the nearest textures (the engine settings.ini); the measured gap is
            # mostly those textures, so scale it by a quarter per level down and four times per level up.
            $gap = [int][Math]::Round($gap * [Math]::Pow(0.25,$levels[$tex] - $levels[$m.Texture]))
        }
        $gap = [Math]::Min(1600,[Math]::Max(0,$gap))
        & $add 'measured' ('Mesuré en plus (textures ' + $tex + ')') $gap 'measured'
        $source = 'modèle ' + $script:EngineName + ' ' + $script:VodkaVersion + ' + ta partie du ' + $m.When.ToString('dd/MM HH:mm') + ' (' + $m.CardMb + ' Mo mesurés)'
    } else {
        # Never measured here: the streets, cars and people of the city, as seen on an 8 GB card (0.7 to 1.2 GB over the model).
        & $add 'world' 'Ville (moyenne)' 90 'base'
    }
    $estimate = 0; foreach ($s in $segs) { $estimate += $s.Cost }
    $total = [int][Math]::Round([double]$hw.VramGb * 100)
    $budget = [int][Math]::Round($total * 88 / 100)
    if ($null -ne $m -and $m.BudgetCost -gt 0 -and $m.BudgetCost -lt $budget) { $budget = $m.BudgetCost }
    $over = $budget -gt 0 -and $estimate -ge $budget
    $tight = $budget -gt 0 -and $estimate + 55 -ge $budget
    $verdict = if ($over) { 'over' } elseif ($tight) { 'tight' } else { 'fits' }
    return [pscustomobject]@{ Verdict=$verdict; Estimate=$estimate; Budget=$budget; Total=$total; Segments=$segs; IsSeriesX=$x; Values=@{}; Source=$source; Measured=$(if ($null -ne $m) { $m.When } else { $null }) }
}

# What the card held while the player was in the world, from the newest play session that got there, and the engine's own
# estimate for its options. A newer engine does not void it: without it the meter showed the model alone, a good
# gigabyte under what the game takes. Read at most every 30 s, each log once.
$script:MeasuredVram = $null; $script:MeasuredVramAt = [datetime]::MinValue; $script:PlayedVram = @{}
function Read-PlayedVram($Log) {
    $key = $Log.FullName + '|' + $Log.Length
    if ($script:PlayedVram.ContainsKey($key)) { return $script:PlayedVram[$key] }
    $fs = [IO.FileStream]::new($Log.FullName,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete)
    try { $text = [IO.StreamReader]::new($fs).ReadToEnd() } finally { $fs.Dispose() }
    $card = New-Object 'System.Collections.Generic.List[int]'; $budget = New-Object 'System.Collections.Generic.List[int]'
    foreach ($m in [regex]::Matches($text,'card memory summary [^\r\n]*? card_mb=(\d+) [^\r\n]*?budget_mb=(\d+)')) {
        # Menus and the first load hold a third of what the world does.
        if ([int]$m.Groups[1].Value -ge 3500) { $card.Add([int]$m.Groups[1].Value); $budget.Add([int]$m.Groups[2].Value) }
    }
    $found = $null
    if ($card.Count -ge 3) {
        $card.Sort(); $budget.Sort(); $est = 0.0
        foreach ($m in [regex]::Matches($text,'config_fit=\w+ est_gb=([0-9.]+)')) { $est = [double]::Parse($m.Groups[1].Value,[Globalization.CultureInfo]::InvariantCulture) }
        $texture = 'full'; $out = $Log.FullName -replace '\.stderr\.log$','.stdout.log'
        if ([IO.File]::Exists($out)) { foreach ($l in [IO.File]::ReadLines($out)) { if ($l -match 'options set: .*texture_detail=([^,;]+)') { $texture = $Matches[1].Trim() } elseif ($l -match 'menu: texture_detail .+ -> (.+?), at once') { $texture = ($Matches[1] -replace ' \(full\)','').Trim() } } }
        if ($texture -eq 'default') { $texture = 'full' }
        # Nine of ten moments lie under this: one short peak does not count for the whole session.
        $found = [pscustomobject]@{ When=$Log.LastWriteTime; CardMb=$card[[int][Math]::Floor(($card.Count - 1) * 0.9)]; BudgetMb=$budget[[int][Math]::Floor($budget.Count / 2)]; EstGb=$est; Texture=$texture }
    }
    $script:PlayedVram[$key] = $found
    return $found
}
function Get-MeasuredVram {
    if (([datetime]::Now - $script:MeasuredVramAt).TotalSeconds -lt 30) { return $script:MeasuredVram }
    $script:MeasuredVramAt = [datetime]::Now; $script:MeasuredVram = $null
    try {
        if ([string]::IsNullOrWhiteSpace([string]$script:LogPath) -or -not (Test-Path -LiteralPath $script:LogPath)) { return $null }
        foreach ($log in @(Get-ChildItem -LiteralPath $script:LogPath -Filter 'vodka-*.stderr.log' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 6)) {
            if ($log.Length -gt 60MB) { continue }
            $s = Read-PlayedVram $log
            if ($null -eq $s) { continue }
            $script:MeasuredVram = [pscustomobject]@{
                When = $s.When; CardMb = $s.CardMb; Texture = $s.Texture; CardCost = [int][Math]::Round($s.CardMb / 1024.0 * 100)
                GapCost = $(if ($s.EstGb -gt 0) { [int][Math]::Round($s.CardMb / 1024.0 * 100 - $s.EstGb * 100) } else { -1 })
                BudgetCost = $(if ($s.BudgetMb -gt 0) { [int][Math]::Round($s.BudgetMb / 1024.0 * 100) } else { 0 })
            }
            break
        }
    } catch { Write-NebulaLog ('Mémoire vidéo mesurée illisible : ' + $_.Exception.Message) }
    return $script:MeasuredVram
}

# the engine's trim order: the costliest optional features first; DLSS itself is never switched off.
$script:VramTrimOrder = @(@('neural_rendering','off','Neural Rendering'),@('ray_reconstruction','off','Ray Reconstruction'),@('frame_warp','off','Frame Warp'),@('frame_generation','off','Frame Generation'),@('upscaler_mode','performance','Mode DLSS Performance'),@('console','series-s','Profil Series S'))
$script:VramTrimUndo = @()
function Get-VramTrimPlan {
    $plan = New-Object 'System.Collections.Generic.List[object]'
    $override = @{}
    $fit = Get-VramFit $override
    foreach ($step in $script:VramTrimOrder) {
        if ($fit.Verdict -ne 'over') { break }
        $key = $step[0]
        if (-not $script:Controls.ContainsKey($key) -or -not $script:Controls[$key].IsEnabled) { continue }
        if (-not ($fit.Segments | Where-Object { $_.Id -eq $key })) { continue }
        $override[$key] = $step[1]
        [void]$plan.Add([pscustomobject]@{ Key=$key; To=$step[1]; Label=$step[2] })
        $fit = Get-VramFit $override
    }
    return [pscustomobject]@{ Steps=$plan; After=$fit }
}
function Invoke-VramTrim {
    $plan = Get-VramTrimPlan
    if ($plan.Steps.Count -eq 0) { return }
    $undo = @()
    foreach ($s in $plan.Steps) { $undo += ,@($s.Key,(Get-ComboValue $script:Controls[$s.Key])); Select-Combo $script:Controls[$s.Key] $s.To }
    $script:VramTrimUndo = $undo
    Update-VramGuard
    if ($script:Controls.ContainsKey('presetStatus')) { $script:Controls.presetStatus.Text = (Get-UiTranslation $('Ajusté pour tenir en VRAM : ' + (($plan.Steps | ForEach-Object { $_.Label }) -join ', ') + '. « Annuler l''ajustement » remet les valeurs d''avant. Rien n''est écrit avant « Appliquer ».')) }
}
function Undo-VramTrim {
    foreach ($u in $script:VramTrimUndo) { if ($script:Controls.ContainsKey($u[0])) { Select-Combo $script:Controls[$u[0]] $u[1] } }
    $script:VramTrimUndo = @()
    Update-VramGuard
    if ($script:Controls.ContainsKey('presetStatus')) { $script:Controls.presetStatus.Text = (Get-UiTranslation $('Ajustement annulé : les valeurs d''avant sont de retour dans Nebula.')) }
}
function Update-VramFit {
    if (-not $script:Controls.ContainsKey('vramFitBar')) { return }
    $f = Get-VramFit
    $color = switch ($f.Verdict) { 'over' { '#F87171' } 'tight' { '#FBBF24' } default { '#4ADE80' } }
    $word = switch ($f.Verdict) { 'over' { 'DÉPASSE' } 'tight' { 'JUSTE' } default { 'TIENT' } }
    $inv = [Globalization.CultureInfo]::GetCultureInfo('fr-FR')
    $script:Controls.vramFitText.Text = (Get-UiTranslation $(if ($f.Budget -gt 0) { [string]::Format($inv,'{0} • ≈ {1:0.00} Go estimés sur {2:0.00} Go utilisables • source : {3}',$word,$f.Estimate / 100.0,$f.Budget / 100.0,$f.Source) } else { 'Mémoire de la carte inconnue : pas d''estimation' }))
    $script:Controls.vramFitText.Foreground = Brush $color
    $bar = $script:Controls.vramFitBar; $bar.Children.Clear(); $bar.ColumnDefinitions.Clear()
    $scale = [Math]::Max($f.Total,$f.Estimate); if ($scale -le 0) { $scale = 1 }
    $col = 0
    foreach ($s in $f.Segments) {
        $cd = New-Object System.Windows.Controls.ColumnDefinition; $cd.Width = [System.Windows.GridLength]::new([double]$s.Cost,[System.Windows.GridUnitType]::Star); [void]$bar.ColumnDefinitions.Add($cd)
        $cell = New-Object System.Windows.Controls.Border; $cell.CornerRadius = [System.Windows.CornerRadius]::new(2); $cell.Margin = [System.Windows.Thickness]::new(0,0,1,0)
        $shade = switch ($s.Kind) { 'base' { '73' } 'feature' { 'B3' } default { 'FF' } }
        $cell.Background = Brush ('#' + $shade + $color.Substring(1)); $cell.ToolTip = Get-UiTranslation ([string]::Format($inv,'{0} : {1:0.00} Go',$s.Label,$s.Cost / 100.0))
        [System.Windows.Controls.Grid]::SetColumn($cell,$col); [void]$bar.Children.Add($cell); $col++
    }
    if ($scale -gt $f.Estimate) {
        $cd = New-Object System.Windows.Controls.ColumnDefinition; $cd.Width = [System.Windows.GridLength]::new([double]($scale - $f.Estimate),[System.Windows.GridUnitType]::Star); [void]$bar.ColumnDefinitions.Add($cd)
        $free = New-Object System.Windows.Controls.Border; $free.CornerRadius = [System.Windows.CornerRadius]::new(2); $free.Background = Brush '#2A2522'; $free.ToolTip = (Get-UiTranslation $('Libre'))
        [System.Windows.Controls.Grid]::SetColumn($free,$col); [void]$bar.Children.Add($free)
    }
    $mark = $script:Controls.vramFitMark; $mark.ColumnDefinitions.Clear(); $mark.Children.Clear()
    if ($f.Budget -gt 0) {
        $m1 = New-Object System.Windows.Controls.ColumnDefinition; $m1.Width = [System.Windows.GridLength]::new([double]$f.Budget,[System.Windows.GridUnitType]::Star)
        $m2 = New-Object System.Windows.Controls.ColumnDefinition; $m2.Width = [System.Windows.GridLength]::new([double][Math]::Max(1,$scale - $f.Budget),[System.Windows.GridUnitType]::Star)
        [void]$mark.ColumnDefinitions.Add($m1); [void]$mark.ColumnDefinitions.Add($m2)
        $line = New-Object System.Windows.Controls.Border; $line.BorderBrush = Brush '#F5F2EE'; $line.BorderThickness = [System.Windows.Thickness]::new(1,0,0,0); $line.ToolTip = (Get-UiTranslation $('Limite utilisable (88 %)'))
        [System.Windows.Controls.Grid]::SetColumn($line,1); [void]$mark.Children.Add($line)
    }
    $script:Controls.vramFitLegend.Text = (($f.Segments | ForEach-Object { Get-UiTranslation ([string]::Format($inv,'{0} {1:0.00} Go',$_.Label,$_.Cost / 100.0)) }) -join '   •   ')
    $plan = Get-VramTrimPlan
    $script:Controls.vramFitTrim.IsEnabled = $plan.Steps.Count -gt 0
    $script:Controls.vramFitUndo.IsEnabled = @($script:VramTrimUndo).Count -gt 0
    $script:Controls.vramFitHint.Text = (Get-UiTranslation $(if ($plan.Steps.Count -gt 0) { 'Ajuster couperait : ' + (($plan.Steps | ForEach-Object { $_.Label }) -join ', ') + [string]::Format($inv,' → ≈ {0:0.00} Go.',$plan.After.Estimate / 100.0) } elseif ($f.Verdict -eq 'tight') { 'Moins de 0,55 Go de marge : ça passe, mais un navigateur ou OBS ouvert peut faire déborder la carte.' } else { 'De la marge : rien à couper.' }))
}

function Update-VramGuard {
    if (-not $script:Controls.ContainsKey('vramGuardText')) { return }
    try { Update-VramFit } catch { }
    try {
        $g = Get-VramGuard
        $script:Controls.vramGuardText.Text = (Get-UiTranslation $($g.Summary))
        $script:Controls.vramGuardText.Foreground = Brush $(switch($g.Level){'ÉLEVÉ'{'#FF9D8F'}'MOYEN'{'#FFD18D'}default{'#4ADE80'}})
        $script:Controls.vramGuardNotes.Text = (Get-UiTranslation $(if ($g.Notes.Count -gt 0) { '• ' + ($g.Notes -join [Environment]::NewLine + '• ') } else { 'Aucun facteur lourd sélectionné.' }))
    } catch { }
    try { Update-MfgPanel } catch { }
    try { Update-Dlss5Card } catch { }
}
# Only seed graphics values when Nebula creates a brand-new config and no game settings file exists.
# Existing the engine/game configurations remain user-owned and are never rewritten during startup.
function Initialize-NewInstallGraphics {
    if (-not $script:ConfigIsNewInstall) { return }
    if (Test-Path -LiteralPath $script:SettingsPath) { return }
    # The game as the Series S runs it: its own size, upscaler and options, nothing added.
    $values = Get-ConsoleStyleValues 'series-s'
    foreach ($key in @('console','resolution','rt','anisotropy','mipBias')) { $script:Config.launch.$key = [string]$values[$key] }
    $script:Config.launch.subrenderWorkers = [int]$script:HardwareProfile.Workers
    $script:Config.launch.dlssPreset = [string]$script:HardwareProfile.DlssPreset
    $script:Config.launch.shaderPrepMode = 'balanced'
    $script:Config.launch.lazyPipelines = $false
    $picture = @{}
    foreach ($key in @($values.Keys)) {
        if ([string]$values[$key] -ne 'default' -and ($script:VodkaPictureKeys.Contains($key) -or $script:VodkaUntestedKeys.Contains($key))) { $picture[$key] = [string]$values[$key] }
    }
    Write-PictureIni $picture
    $script:Ini = Read-Ini $script:SettingsPath
    Save-Json $script:ConfigPath $script:Config
}

# ---------------------------------------------------------------- Modes console ------------------------------
# Series S and Series X run as the game itself chooses for them. PS5 and PS5 Pro are looks: the values of PS5 Pro come from
# Tequila's preset (after VK and larp-more-better, GPL-3.0-or-later); PS5 is the same picture without the ray-traced shadows,
# the difference Digital Foundry describes between both consoles. Each is lowered to what the card's memory holds.
$script:ConsoleStyleKeys = @('bvh_quality','rt_directional_shadows','rt_lod_light_shadows','rt_dynamic_shadows','global_illumination_quality','reflection_quality','mirror_quality',
    'directional_shadow_quality','local_shadow_quality','shadow_soft_shadows','directional_screen_space_shadow_quality','lighting_quality','particle_quality','subsurface_scatter_quality',
    'tessellation','texture_quality','volumetrics_quality','water_quality','damage_models_enabled','decal_quality','decoration_resolution_shift','deepsurface_quality','fur_display_quality',
    'hair_gpu_memory_budget','hair_simulation_quality','texture_streaming_quality','ped_max_texture_quality','ped_prop_max_texture_quality','pom_quality','shadow_alpha_shadow_quality',
    'shadow_alpha_tinted_shadows','shadow_grass_shadows','shadow_long_shadows','shadow_particle_shadows','tree_tessellation_enabled','vehicle_max_texture_quality','vehicle_hd_count',
    'volumetrics_lighting_quality','volumetrics_raymarch_resolution_unclamped','water_lighting_quality','water_simulation_quality','water_surface_wave_sim_quality','weapon_max_texture_quality',
    'map_msaa','vrs_enabled','timecycle_quality','graphics_quality_preset')
$script:ConsoleExtras = @{}

# The game's own options of a mode, for a card with that much memory.
function Get-ConsoleStyleQuality([string]$Style,[int]$Vram) {
    $q = [ordered]@{}; foreach ($key in $script:ConsoleStyleKeys) { $q[$key] = 'default' }
    if ($Style -eq 'series-x') { foreach ($pair in @(@('texture_quality','high'),@('vehicle_max_texture_quality','ultra'),@('ped_max_texture_quality','ultra'),@('ped_prop_max_texture_quality','ultra'),@('decal_quality','high'))) { $q[$pair[0]] = $pair[1] } }
    if ($Style -notin @('ps5','ps5pro')) { return $q }
    foreach ($key in @('global_illumination_quality','reflection_quality','lighting_quality','particle_quality','subsurface_scatter_quality','tessellation','texture_quality','water_quality','decal_quality',
        'deepsurface_quality','hair_simulation_quality','pom_quality','shadow_alpha_shadow_quality','water_lighting_quality','water_simulation_quality','water_surface_wave_sim_quality','weapon_max_texture_quality')) { $q[$key] = 'high' }
    foreach ($key in @('volumetrics_quality','volumetrics_lighting_quality','timecycle_quality')) { $q[$key] = 'medium' }
    foreach ($key in @('damage_models_enabled','shadow_alpha_tinted_shadows','shadow_long_shadows','shadow_particle_shadows','map_msaa')) { $q[$key] = 'on' }
    # What the engine holds off, because it breaks the picture there.
    foreach ($key in @('tree_tessellation_enabled','volumetrics_raymarch_resolution_unclamped','vrs_enabled')) { $q[$key] = 'off' }
    $q.directional_screen_space_shadow_quality = '0'; $q.decoration_resolution_shift = '0'; $q.vehicle_hd_count = '2'; $q.rt_directional_shadows = 'low'
    # Series S < Series X < PS5 < PS5 Pro: nothing here is under what the Xbox modes ask for (tested by essai-ps5.ps1).
    $pro = $Style -eq 'ps5pro'; $small = $Vram -le 10
    foreach ($key in @('rt_lod_light_shadows','rt_dynamic_shadows')) { $q[$key] = $(if ($pro) { 'on' } else { 'off' }) }
    foreach ($key in @('directional_shadow_quality','local_shadow_quality','shadow_soft_shadows','shadow_grass_shadows','mirror_quality','fur_display_quality','hair_gpu_memory_budget')) { $q[$key] = 'high' }
    foreach ($key in @('ped_max_texture_quality','ped_prop_max_texture_quality','vehicle_max_texture_quality')) { $q[$key] = 'ultra' }
    $q.bvh_quality = $(if ($pro -and -not $small) { 'ultra' } else { 'high' })
    $q.texture_streaming_quality = $(if ($Vram -ge 14) { 'high' } else { 'medium' })
    return $q
}

# The rest of a mode: console profile, DLSS or FSR, textures, Frame Generation.
function Get-ConsoleStyleValues([string]$Style) {
    if ($Style -eq 'series-s') {
        return [ordered]@{
            console='series-s'; resolution='1920x1080'; upscaler='off'; upscaler_mode='default'; upscaler_sharpening='off'; frame_generation='off'; ray_reconstruction='off'; neural_rendering='off'
            rt='hardware'; texture_detail='full'; draw_scale='1.0'; crowd_density='1.0'; traffic_density='1.0'; anisotropy='off'; mipBias='default'
            motion_blur='default'; depth_of_field='default'; heat_haze='default'; vignette='default'; aim_vignette='default'; dark_edges='default'; lod_scale='default'; grass_lod='default'; frame_rate='60'
        }
    }
    $hw = $script:HardwareProfile; $vram = [int]$hw.VramGb; $small = $vram -le 10
    $base = Get-GraphicsPresetValues -Preset 'Qualité'
    $v = [ordered]@{
        console=$(if (-not $small) { 'series-x' } else { 'series-s' })
        resolution=[string]$base.resolution; upscaler=[string]$base.upscaler; dlssPreset=[string]$base.dlssPreset; rt='hardware'
        texture_detail=$(if ($small) { '1 level down' } else { 'full' }); neural_rendering='off'; ray_reconstruction='off'
        draw_scale='1.0'; anisotropy='auto'; mipBias='auto'
        upscaler_mode='quality'; upscaler_sharpening='0.2'; frame_generation='off'
    }
    if ($Style -eq 'ps5pro' -and $hw.IsNvidiaRtx -and $v.upscaler -eq 'dlss' -and $vram -ge 12) { $v.ray_reconstruction = 'on' }
    if ($small) { $v.vramReserveMb = '1024' }
    if ($Style -in @('ps5','ps5pro') -and $small) {
        $v.reflex = $(if ($hw.IsNvidiaRtx) { 'on' } else { 'default' })
    }
    return $v
}

# The mode the saved settings are in, or ''.
function Get-ActiveConsoleStyle {
    foreach ($style in @('ps5pro','ps5','series-x','series-s')) {
        $quality = Get-ConsoleStyleQuality $style ([int]$script:HardwareProfile.VramGb); $same = $true
        foreach ($key in $quality.Keys) {
            $now = $(if ($script:Ini.ContainsKey($key)) { [string]$script:Ini[$key] } else { 'default' })
            if ($now -ne [string]$quality[$key]) { $same = $false; break }
        }
        if ($same -and ($style -ne 'series-s' -or [string]$script:Config.launch.console -eq $style)) { return $style }
    }
    return ''
}

# Chooses the game's own options: in their list when the page shows it, kept for « Appliquer » otherwise.
function Set-ConsoleExtras($Quality) {
    foreach ($key in $Quality.Keys) {
        if ($script:Controls.ContainsKey($key) -and $script:Controls[$key] -is [System.Windows.Controls.ComboBox]) { Select-Combo $script:Controls[$key] ([string]$Quality[$key]); [void]$script:ConsoleExtras.Remove($key) }
        else { $script:ConsoleExtras[$key] = [string]$Quality[$key] }
    }
}

# Another profile after a console mode: the mode's own options go back to the game's.
function Clear-ConsoleStyle {
    if ($script:ConsoleExtras.Count -eq 0 -and (Get-ActiveConsoleStyle) -in @('','series-s')) { return }
    Set-ConsoleExtras (Get-ConsoleStyleQuality 'series-s' ([int]$script:HardwareProfile.VramGb))
}

$script:ConsoleStyleNames = @{ 'series-s'='Xbox Series S'; 'series-x'='Xbox Series X'; 'ps5'='PS5'; 'ps5pro'='PS5 Pro' }
function Apply-ConsoleStyle([string]$Style) {
    $values = Get-ConsoleStyleValues $Style
    Set-ConsoleExtras (Get-ConsoleStyleQuality $Style ([int]$script:HardwareProfile.VramGb))
    foreach ($key in $values.Keys) {
        if ($script:Controls.ContainsKey($key) -and $script:Controls[$key] -is [System.Windows.Controls.ComboBox] -and $script:Controls[$key].IsEnabled) { Select-Combo $script:Controls[$key] ([string]$values[$key]) }
    }
    Update-VramGuard
    if ($script:Controls.ContainsKey('presetStatus')) {
        $g = Get-VramGuard
        $script:Controls.presetStatus.Text = (Get-UiTranslation $('Mode ' + $script:ConsoleStyleNames[$Style] + ' sélectionné, adapté à ' + [string][int]$script:HardwareProfile.VramGb + ' Go. Image calculée en ' + $g.RenderW + '×' + $g.RenderH + ', affichée en ' + ([string]$values.resolution).Replace('x','×') + $(if ($values.frame_generation -eq '2x') { ', images doublées par le DLSS' } else { '' }) + '. Rien n''est écrit avant « Appliquer ».'))
        if ($script:Controls.ContainsKey('consoleStatus')) { $script:Controls.consoleStatus.Text = $script:Controls.presetStatus.Text; Show-Pulse $script:Controls.consoleStatus }
    }
}

function New-ConsoleStylePanel {
    $small = [int]$script:HardwareProfile.VramGb -le 10; $on = Get-ActiveConsoleStyle
    $panel=Panel 14; $body=New-Object System.Windows.Controls.StackPanel
    [void]$body.Children.Add((Section 'MODE CONSOLE' 'Choisis le rendu que tu veux. Nebula l''adapte à la mémoire de ta carte.'))
    $row=New-Object System.Windows.Controls.WrapPanel; $row.Margin=[System.Windows.Thickness]::new(0,10,0,0)
    $chip = { param($style) if ($on -eq $style) { 'ACTIF' } elseif ($style -eq 'ps5pro') { 'NOUVEAU' } else { '' } }
    [void]$row.Children.Add((New-PresetCard 'Xbox Series S' 'Le jeu comme sur la console : ses réglages, sa taille d''image et son upscaling. Rien n''est ajouté.' 'FPS ▲▲▲   IMAGE ▲▲' { Apply-ConsoleStyle 'series-s' } (& $chip 'series-s')))
    [void]$row.Children.Add((New-PresetCard 'Xbox Series X' $(if ($small) { 'Textures plus fines et image plus nette que la Series S, sur une base allégée pour ta carte.' } else { 'Textures plus fines des voitures, des personnages et des décors.' }) 'FPS ▲▲   IMAGE ▲▲▲' { Apply-ConsoleStyle 'series-x' } (& $chip 'series-x')))
    [void]$row.Children.Add((New-PresetCard 'PS5' 'Éclairage et reflets en ray tracing, matières et eau en qualité haute.' 'FPS ▲▲   IMAGE ▲▲▲' { Apply-ConsoleStyle 'ps5' } (& $chip 'ps5')))
    [void]$row.Children.Add((New-PresetCard 'PS5 Pro' $(if ($small) { 'La PS5 avec les ombres en ray tracing. Version allégée pour que la mémoire de ta carte tienne.' } else { 'La PS5 avec les ombres en ray tracing et toutes les qualités en haut.' }) 'FPS ▲   IMAGE ▲▲▲▲' { Apply-ConsoleStyle 'ps5pro' } (& $chip 'ps5pro') $(if ($on -eq 'ps5pro') { '#4ADE80' } else { '#78E0D3' })))
    [void]$body.Children.Add($row)
    $foot=New-Object System.Windows.Controls.DockPanel
    $go=Button 'APPLIQUER' { if (Save-CurrentSettings) { Message 'Réglages enregistrés pour la prochaine partie. La configuration précédente a été copiée dans config-backups.' 'Réglages' 'Information'; Set-Page 'graphics' } } $true
    $go.VerticalAlignment='Center'; [System.Windows.Controls.DockPanel]::SetDock($go,'Right'); [void]$foot.Children.Add($go)
    $say=Txt $(if ($on) { 'Ce mode est celui de tes réglages enregistrés.' } else { 'Choisis un mode, puis clique sur Appliquer.' }) 12 '#A8B7C6'; $say.TextWrapping='Wrap'; $say.VerticalAlignment='Center'
    $script:Controls['consoleStatus']=$say; [void]$foot.Children.Add($say); [void]$body.Children.Add($foot)
    $panel.Child=$body
    return $panel
}

function Apply-GraphicsPreset([string]$Preset) {
    Clear-ConsoleStyle
    $values = Get-GraphicsPresetValues -Preset $Preset
    foreach ($key in $values.Keys) {
        if ($script:Controls.ContainsKey($key) -and $script:Controls[$key] -is [System.Windows.Controls.ComboBox]) {
            Select-Combo $script:Controls[$key] ([string]$values[$key])
        }
    }
    if (-not $values.Contains('frame_generation') -and $script:Controls.ContainsKey('frame_generation')) { Select-Combo $script:Controls.frame_generation 'off' }
    Update-VramGuard
    if ($script:Controls.ContainsKey('presetStatus')) {
        $g = Get-VramGuard
        $rtText = if ($values.rt -eq 'off') { 'ray tracing coupé' } else { 'ray tracing matériel' }
        $fgText = if ($values.frame_generation -eq '2x') { 'Frame Generation DLSS 2× (images affichées doublées, latence un peu plus élevée)' } else { 'Frame Generation désactivée' }
        $script:Controls.presetStatus.Text = (Get-UiTranslation $("Profil $Preset sélectionné : $($values.resolution), $($values.upscaler) $($values.upscaler_mode), textures $($values.texture_detail), $rtText, $fgText, flou de mouvement / profondeur de champ / mirage coupés. Rendu interne ≈ $($g.RenderW)×$($g.RenderH). Rien n'est écrit avant « Appliquer »."))
    }
}

# Lowers only what is seen least; a second click puts every list back. No gain is announced: it depends on the place and the PC.
$script:LightBoost=$null
function Switch-LightBoost {
    if ($null -ne $script:LightBoost) {
        foreach ($key in $script:LightBoost.Keys) { if ($script:Controls.ContainsKey($key)) { Select-Combo $script:Controls[$key] $script:LightBoost[$key] } }
        $script:LightBoost=$null; $said='Plus de FPS : retiré, tes listes sont comme avant.'
    } else {
        $before=@{}; $number={ param($v) $t=([string]$v).TrimEnd('%'); $n=0.0; if (-not [double]::TryParse($t,[Globalization.NumberStyles]::Float,[Globalization.CultureInfo]::InvariantCulture,[ref]$n)) { return 1.0 }; if ([string]$v -like '*%') { $n/100 } else { $n } }
        foreach ($pair in @(@('draw_scale','0.9'),@('crowd_density','0.85'),@('traffic_density','0.85'),@('volumetrics_quality','medium'))) {
            $key=$pair[0]; if (-not $script:Controls.ContainsKey($key) -or $script:Controls[$key] -isnot [System.Windows.Controls.ComboBox]) { continue }
            $now=Get-ComboValue $script:Controls[$key]
            # Never raises what the player already has lower.
            if ($pair[1] -match '^0\.' -and (& $number $now) -le [double]::Parse($pair[1],[Globalization.CultureInfo]::InvariantCulture)) { continue }
            if ($key -eq 'volumetrics_quality' -and $now -notin @('high','ultra')) { continue }
            $before[$key]=$now; Select-Combo $script:Controls[$key] $pair[1]
        }
        if ($before.Count -eq 0) { $said='Plus de FPS : tes réglages sont déjà à ce niveau ou plus bas, rien à changer.' } else { $script:LightBoost=$before; $said='Plus de FPS : ' + $before.Count + ' réglages baissés. Clique sur « Appliquer » pour les garder; reclique sur la carte pour revenir.' }
    }
    Update-VramGuard
    if ($script:Controls.ContainsKey('presetStatus')) { $script:Controls.presetStatus.Text=Get-UiTranslation $said; Show-Pulse $script:Controls.presetStatus }
}

function Reset-GraphicsControls {
    Clear-ConsoleStyle
    $defaults = [ordered]@{
        upscaler='default'; upscaler_mode='default'; upscaler_sharpening='default'; frame_generation='off'; reflex='default'
        rt='hardware'; reflection_quality='default'; texture_detail='default'; draw_scale='1.0'; crowd_density='1.0'
        upscaler_sharpener='default'; ray_reconstruction='default'; display_mode='default'; directional_shadow_quality='default'; local_shadow_quality='default'
        volumetrics_quality='default'; water_quality='default'; particle_quality='default'; lod_scale='default'; grass_lod='default'
        traffic_density='1.0'; frame_rate='default'; hdr='default'; motion_blur='default'; depth_of_field='default'
        vignette='default'; aim_vignette='default'; dark_edges='default'; heat_haze='default'
        first_person_fov='default'; panel_scale='default'; global_illumination_quality='default'; lighting_quality='default'
        mipBias='default'; vramReserveMb='0'; dsInput='auto'; neural_rendering='default'; neural_rendering_scale='default'; anisotropy='auto'; groundSharp='off'; shaderMath='fast'; nrLook='nvidia'
    }
    foreach ($key in $defaults.Keys) {
        if ($script:Controls.ContainsKey($key) -and $script:Controls[$key] -is [System.Windows.Controls.ComboBox]) {
            Select-Combo $script:Controls[$key] ([string]$defaults[$key])
        }
    }
    if ($script:Controls.ContainsKey('presetStatus')) { $script:Controls.presetStatus.Text = (Get-UiTranslation $('Valeurs neutres sélectionnées dans Nebula; aucun fichier ne sera écrit avant « Appliquer au prochain lancement ».')) }
}

# ---- Settings page: tabs and search ----
$script:SettingRows=$null; $script:SettingTab='modes'; $script:SettingTabs=$null; $script:SettingSearch=$null
function ConvertTo-SearchText([string]$Text) {
    $out=New-Object System.Text.StringBuilder
    foreach ($c in $Text.ToLowerInvariant().Normalize([Text.NormalizationForm]::FormD).ToCharArray()) { if ([Globalization.CharUnicodeInfo]::GetUnicodeCategory($c) -ne 'NonSpacingMark') { [void]$out.Append($c) } }
    return $out.ToString()
}
function Set-PartTab([string]$Tab) { $script:Stack.Children[$script:Stack.Children.Count - 1].Tag='onglet:' + $Tab }
function Show-SettingTab([string]$Tab) {
    $script:SettingTab=$Tab
    foreach ($row in $script:SettingRows) { $up=$row[0]; while ($null -ne $up -and $up -ne $script:Stack) { $up.Visibility='Visible'; $up=[System.Windows.LogicalTreeHelper]::GetParent($up) } }
    foreach ($part in $script:Stack.Children) { $t=[string]$part.Tag; if ($t.StartsWith('onglet:')) { $part.Visibility=$(if ($t -eq 'onglet:' + $Tab) { 'Visible' } else { 'Collapsed' }) } }
}
function Search-Settings([string]$Text) {
    $words=@((ConvertTo-SearchText $Text) -split '\s+' | Where-Object { $_ })
    if ($words.Count -eq 0) { Show-SettingTab $script:SettingTab; return }
    $keep=New-Object 'System.Collections.Generic.HashSet[object]'
    foreach ($row in $script:SettingRows) {
        $hit=$true; foreach ($w in $words) { if (-not $row[1].Contains($w)) { $hit=$false; break } }
        $row[0].Visibility=$(if ($hit) { 'Visible' } else { 'Collapsed' })
        if ($hit) { $up=$row[0]; while ($null -ne $up) { [void]$keep.Add($up); $up=[System.Windows.LogicalTreeHelper]::GetParent($up) } }
    }
    # A frame whose rows are all hidden goes too, with its title.
    foreach ($row in $script:SettingRows) { $up=[System.Windows.LogicalTreeHelper]::GetParent($row[0]); while ($null -ne $up -and $up -ne $script:Stack) { $up.Visibility=$(if ($keep.Contains($up)) { 'Visible' } else { 'Collapsed' }); $up=[System.Windows.LogicalTreeHelper]::GetParent($up) } }
    foreach ($part in $script:Stack.Children) { if (([string]$part.Tag).StartsWith('onglet:')) { $part.Visibility=$(if ($keep.Contains($part)) { 'Visible' } else { 'Collapsed' }) } }
}
function New-SettingTabs {
    $bar=New-Object System.Windows.Controls.DockPanel; $bar.Margin=[System.Windows.Thickness]::new(0,0,14,16)
    $box=New-Object System.Windows.Controls.Grid; $box.Width=250; $box.VerticalAlignment='Center'; [System.Windows.Controls.DockPanel]::SetDock($box,'Right')
    $input=New-Object System.Windows.Controls.TextBox; Set-RoundBox $input 17; $input.Height=36; $input.Padding=[System.Windows.Thickness]::new(12,0,12,0); $input.VerticalContentAlignment='Center'; $input.FontSize=13
    $input.Background=[System.Windows.Media.SolidColorBrush]::new((Get-Surface 38)); $input.Foreground=[System.Windows.Media.Brushes]::White; $input.CaretBrush=[System.Windows.Media.Brushes]::White; $input.BorderBrush=[System.Windows.Media.SolidColorBrush]::new((Get-Surface 90))
    [System.Windows.Automation.AutomationProperties]::SetName($input,(Get-UiTranslation 'Chercher un réglage'))
    $ghost=Txt 'Chercher un réglage' 13 '#9A9A9A'; $ghost.IsHitTestVisible=$false; $ghost.VerticalAlignment='Center'; $ghost.Margin=[System.Windows.Thickness]::new(17,0,0,0); $input.Tag=$ghost
    if ($script:Liquid) { $input.Background=[System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromArgb(120,20,8,54)) }
    $input.Add_TextChanged({ param($s,$e) $s.Tag.Visibility=$(if ($s.Text) { 'Collapsed' } else { 'Visible' }); Search-Settings $s.Text }); $script:SettingSearch=$input
    [void]$box.Children.Add($input); [void]$box.Children.Add($ghost); [void]$bar.Children.Add($box)
    $row=New-Object System.Windows.Controls.WrapPanel; $row.VerticalAlignment='Center'
    foreach ($t in @(@('modes','Modes'),@('image','Image et fluidité'),@('dlss','DLSS et couleurs'),@('manette','Manette et touches'),@('avance','Avancé'))) { [void]$row.Children.Add((New-HomeSegment 'onglet' $t[1] $t[0] ($t[0] -eq $script:SettingTab))) }
    [void]$bar.Children.Add($row)
    return $bar
}

function ToggleRow([string]$Key,[string]$Title,[string]$Hint,[bool]$Value) {
    $check = New-Object System.Windows.Controls.CheckBox; $check.IsChecked=$Value; $check.Margin=[System.Windows.Thickness]::new(0,8,0,8)
    $check.Foreground=Brush '#E1E9F1'; $check.FontSize=12; $check.Margin=[System.Windows.Thickness]::new(0,10,0,10)
    $body=New-Object System.Windows.Controls.StackPanel
    [void]$body.Children.Add((Txt $Title 12 '#E7EDF5' 'SemiBold')); [void]$body.Children.Add((Txt $Hint 10 '#8596A8'))
    $check.Content=$body; $script:Controls[$Key]=$check
    $check.Template = Get-EmberSwitchTemplate; $check.Cursor = [System.Windows.Input.Cursors]::Hand; $check.HorizontalContentAlignment = 'Stretch'
    if ($null -ne $script:SettingRows) { [void]$script:SettingRows.Add(@($check,(ConvertTo-SearchText ($Title + ' ' + $Hint + ' ' + $Key)))) }
    return $check
}

function Header([string]$Tag,[string]$Title,[string]$Description) {
    if ($script:UiTheme -eq 'ember') { return (Header-Ember $Tag $Title $Description) }
    $s=New-Object System.Windows.Controls.StackPanel; $s.Margin=[System.Windows.Thickness]::new(0,0,0,20)
    $titleText = Txt-Display $Title 40; [void]$s.Children.Add($titleText)
    $d = Txt $Description 13.5 '#95A6B8'; $d.MaxWidth = 860; $d.HorizontalAlignment = 'Left'; $d.Margin=[System.Windows.Thickness]::new(0,4,0,0); [void]$s.Children.Add($d)
    return $s
}

# Light mode for small PCs: chosen automatically, never stored in the settings. It drops the glow effects,
# page transitions, the mouse parallax and the 3D tilt; every page and button stays the same.
function Test-LightUi {
    if ($env:NEBULA_LIGHT_UI -eq '1') { return 'forcé (NEBULA_LIGHT_UI=1)' }
    if ($env:NEBULA_LIGHT_UI -eq '0') { return $null }
    try { if (([System.Windows.Media.RenderCapability]::Tier -shr 16) -lt 2) { return 'pas d''accélération graphique complète pour WPF' } } catch { }
    $hw = $script:HardwareProfile
    if ($null -ne $hw) {
        if ([double]$hw.RamGb -gt 0 -and [double]$hw.RamGb -lt 12) { return ('{0} Go de RAM' -f [Math]::Round([double]$hw.RamGb)) }
        if ([int]$hw.LogicalProcessors -gt 0 -and [int]$hw.LogicalProcessors -le 4) { return ('{0} threads processeur' -f [int]$hw.LogicalProcessors) }
    }
    try { if (-not [System.Windows.SystemParameters]::ClientAreaAnimation) { return 'animations Windows désactivées' } } catch { }
    return $null
}
function Remove-HeavyEffects($Root) {
    if (-not $script:LightUi -or $null -eq $Root) { return }
    $queue = New-Object System.Collections.Generic.Queue[System.Windows.DependencyObject]
    $queue.Enqueue($Root)
    while ($queue.Count -gt 0) {
        $node = $queue.Dequeue()
        if ($node -is [System.Windows.UIElement] -and $null -ne $node.Effect) { $node.Effect = $null }
        $count = 0; try { $count = [System.Windows.Media.VisualTreeHelper]::GetChildrenCount($node) } catch { }
        for ($i = 0; $i -lt $count; $i++) { $queue.Enqueue([System.Windows.Media.VisualTreeHelper]::GetChild($node,$i)) }
    }
}

# The scroll bar lies over the page instead of taking a column of its own (home picture, edge to edge).
function Get-OverlayScrollTemplate {
    if ($null -eq $script:OverlayScroll) {
        $script:OverlayScroll=[System.Windows.Markup.XamlReader]::Parse('<ControlTemplate xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" TargetType="{x:Type ScrollViewer}"><Grid><ScrollContentPresenter x:Name="PART_ScrollContentPresenter" Margin="{TemplateBinding Padding}" CanContentScroll="{TemplateBinding CanContentScroll}"/><ScrollBar x:Name="PART_VerticalScrollBar" HorizontalAlignment="Right" Margin="0,50,0,0" Maximum="{TemplateBinding ScrollableHeight}" ViewportSize="{TemplateBinding ViewportHeight}" Value="{Binding VerticalOffset, Mode=OneWay, RelativeSource={RelativeSource TemplatedParent}}" Visibility="{TemplateBinding ComputedVerticalScrollBarVisibility}"/></Grid></ControlTemplate>')
    }
    return $script:OverlayScroll
}
function Set-Page([string]$Name) {
    if ($script:HomePending) { [void](Save-HomeChoice -Leaving) }
    foreach($key in $script:NavButtons.Keys) {
        $active = $key -eq $(if ($Name -eq 'engines') { 'tools' } else { $Name })
        $nb = $script:NavButtons[$key]
        $nb.Foreground = [System.Windows.Media.SolidColorBrush]::new($(if ($active) { [System.Windows.Media.Color]::FromRgb(255,255,255) } else { (Get-Surface 168) }))
        if ($script:Liquid) { $nb.Background=$(if ($active) { Get-LiquidFill } else { [System.Windows.Media.Brushes]::Transparent }); $nb.BorderBrush=[System.Windows.Media.Brushes]::Transparent; $nb.Foreground=$(if ($active) { Get-LiquidInk } else { [System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromRgb(221,209,240)) }) }
        if ($nb.Content -is [System.Windows.Controls.Panel]) { $nb.Content.Children[1].Visibility = $(if ($active) { 'Visible' } else { 'Hidden' }) }
    }
    $root = New-Object System.Windows.Controls.StackPanel
    $scroll = New-Object System.Windows.Controls.ScrollViewer; $scroll.VerticalScrollBarVisibility='Auto'; $scroll.Padding=[System.Windows.Thickness]::new(30,6,14,20); $scroll.Content=$root
    # The home picture runs edge to edge under the bar.
    $wide=$Name -eq 'home'; $script:HeroHost=$null
    # One picture at a time: the banner's on the home page, a dimmed one behind the others.
    if ($script:UiTheme -ne 'ember') { $behind=$script:Window.FindName('HeroArt'); if ($null -ne $behind) { $behind.Opacity=0.0 } }
    if ($wide) {
        $scroll.Content=$null
        $outer=New-Object System.Windows.Controls.StackPanel; $script:HeroHost=New-Object System.Windows.Controls.Grid
        $root.Margin=[System.Windows.Thickness]::new(30,0,16,20); [void]$outer.Children.Add($script:HeroHost); [void]$outer.Children.Add($root)
        $scroll.Padding=[System.Windows.Thickness]::new(0); $scroll.Template=Get-OverlayScrollTemplate; $scroll.Content=$outer
    }
    $sideHost=$script:Window.FindName('SidePlay'); if ($null -ne $sideHost) { $sideHost.Visibility=$(if ($wide) { 'Collapsed' } else { 'Visible' }) }
    $script:Stack=$root; $script:PageHost.Content=$scroll
    Stop-HwMonitor
    if ($script:LightUi) {
        [void]$script:Window.Dispatcher.BeginInvoke([Action]{ Remove-HeavyEffects $script:Window },[System.Windows.Threading.DispatcherPriority]::Loaded)
    } else {
        $fade=New-Object System.Windows.Media.Animation.DoubleAnimation; $fade.From=0.0; $fade.To=1.0; $fade.Duration=[System.Windows.Duration]::new([TimeSpan]::FromMilliseconds(220))
        $fade.EasingFunction=New-Object System.Windows.Media.Animation.QuadraticEase
        $scroll.BeginAnimation([System.Windows.UIElement]::OpacityProperty,$fade)
        $slide = New-Object System.Windows.Media.TranslateTransform 0,16; $scroll.RenderTransform = $slide
        $rise = New-Object System.Windows.Media.Animation.DoubleAnimation 16.0,0.0,([System.Windows.Duration]::new([TimeSpan]::FromMilliseconds(280)))
        $riseEase = New-Object System.Windows.Media.Animation.CubicEase; $riseEase.EasingMode = 'EaseOut'; $rise.EasingFunction = $riseEase
        $slide.BeginAnimation([System.Windows.Media.TranslateTransform]::YProperty,$rise)
    }
    $script:MfgUi = $null; $script:Dlss5Ui = $null; $script:SettingRows = $null; $script:LightBoost = $null
    $new=$script:CurrentPage -ne $Name; $script:CurrentPage = $Name
    if ($new -and $script:Liquid -and $script:Visuals) { [NebulaGlass]::Arrive($scroll) }
    switch($Name) { 'home' { Page-Home } 'engines' { Page-Engines } 'graphics' { Page-Graphics } 'saves' { Page-Saves } 'mods' { Page-Mods } 'tools' { Page-Tools } }
}

# The game's picture with its name; the settings are right under it.
function New-HomeBanner {
    $stage=New-Object System.Windows.Controls.Grid; $stage.ClipToBounds=$true
    $image=New-Object System.Windows.Controls.Image; $image.Source=$script:Window.FindName('HeroArt').Source; $image.Stretch='UniformToFill'; $image.VerticalAlignment='Top'; $image.HorizontalAlignment='Center'
    [System.Windows.Media.RenderOptions]::SetBitmapScalingMode($image,[System.Windows.Media.BitmapScalingMode]::HighQuality); [void]$stage.Children.Add($image)
    $shade=New-Object System.Windows.Controls.Border; $shade.Height=190; $shade.VerticalAlignment='Bottom'
    $dark=[System.Windows.Media.LinearGradientBrush]::new((Get-Surface 18 0),(Get-Surface 18 $(if ($script:Liquid) { 205 } else { 235 })),[System.Windows.Point]::new(0,0),[System.Windows.Point]::new(0,1)); $dark.Freeze(); $shade.Background=$dark; [void]$stage.Children.Add($shade)
    if ($script:Liquid -and $script:Visuals) {
        # The picture ends in a wave; two more, moving, wash over its foot.
        $stage.Clip=[NebulaVisuals]::Wave(4200,0,322,8,640,0.6)
        $water=New-Object System.Windows.Controls.Canvas; $water.IsHitTestVisible=$false; [void]$stage.Children.Add($water)
        foreach ($sea in @(@('mer1',640,272,14,9.0,96,176,130,255),@('mer2',480,290,11,6.0,165,112,52,232))) {
            $wave=New-Object System.Windows.Shapes.Path; $wave.Data=[NebulaVisuals]::Wave(4200 + $sea[1],340,$sea[2],$sea[3],$sea[1],$sea[2]); $wave.IsHitTestVisible=$false
            $wave.Fill=[NebulaVisuals]::Down([System.Windows.Media.Color]::FromArgb($sea[5],$sea[6],$sea[7],$sea[8]),[System.Windows.Media.Color]::FromArgb(215,48,20,112)); $wave.HorizontalAlignment='Left'
            $drift=New-Object System.Windows.Media.TranslateTransform; $wave.RenderTransform=$drift; [void]$water.Children.Add($wave)
            [NebulaMotion]::Loop($sea[0],$drift,[System.Windows.Media.TranslateTransform]::XProperty,0,-$sea[1],$sea[4],$false)
        }
        # The 3D « N »: it shakes when the page opens, under the pointer and when clicked, then rests.
        $gel=New-Object NebulaGel 4.5; $gel.Width=190; $gel.Height=180; $gel.HorizontalAlignment='Left'; $gel.VerticalAlignment='Top'
        $hold=New-Object System.Windows.Controls.Border; $hold.Background=[System.Windows.Media.Brushes]::Transparent; $hold.Child=$gel; $hold.HorizontalAlignment='Left'; $hold.VerticalAlignment='Top'; $hold.Margin=[System.Windows.Thickness]::new(20,22,0,0); $hold.Cursor='Hand'
        if (-not $script:LightUi) { $hold.Add_MouseEnter({ param($s,$e) $s.Child.Wobble(0.55) }); $hold.Add_MouseLeftButtonDown({ param($s,$e) $s.Child.Wobble(1.15) }); $gel.Add_Loaded({ param($s,$e) $s.Wobble(0.9) }) }
        [void]$stage.Children.Add($hold)
    }
    $name=New-Object System.Windows.Controls.TextBlock; $name.Text='Grand Theft Auto VI'; $name.FontSize=34; $name.FontWeight=[System.Windows.FontWeights]::Bold; $name.Foreground=[System.Windows.Media.Brushes]::White
    $name.FontFamily=[System.Windows.Media.FontFamily]::new('Segoe UI Variable Display, Segoe UI'); $name.VerticalAlignment='Bottom'; $name.Margin=[System.Windows.Thickness]::new(30,0,0,$(if ($script:Liquid) { 74 } else { 16 })); [void]$stage.Children.Add($name)
    return $stage
}

# ---------------------------------------------------------------- Automatic tuning ---------------------------
# The player picks a goal; after each game of 5 minutes or more Nebula reads the engine's log and offers ONE change, with the
# reason. Nothing is written before « Appliquer ». The next game says whether it helped; if not, Nebula offers to put it back
# and never proposes it again for this goal.
$script:TuneWords=@{ 'ultra quality'='Ultra qualité'; 'quality'='Qualité'; 'balanced'='Équilibré'; 'performance'='Performance'; 'native'='DLAA' }
$script:TuneNote=$null; $script:TuneHost=$null
function Read-TuneNote {
    if ($null -ne $script:TuneNote) { return $script:TuneNote }
    $note=[pscustomobject]@{ goal='off'; tried=@(); last=$null; answered=''; changedAt='' }
    $file=Join-Path $script:AppDataPath 'reglage-auto.json'
    if (Test-Path -LiteralPath $file -PathType Leaf) {
        try { $kept=Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json; foreach ($n in @('goal','last','answered','changedAt')) { if ($null -ne $kept.$n) { $note.$n=$kept.$n } }; $note.tried=@($kept.tried | Where-Object { $_ }) }
        catch { Write-NebulaLog ('Réglage auto illisible, repris à zéro : ' + $_.Exception.Message) }
    }
    if ($note.changedAt -is [DateTime]) { $note.changedAt=$note.changedAt.ToString('o') }
    if ($note.goal -notin @('off','fps','image')) { $note.goal='off' }
    $script:TuneNote=$note; return $note
}
function Save-TuneNote { try { Save-Json (Join-Path $script:AppDataPath 'reglage-auto.json') $script:TuneNote } catch { Write-NebulaLog ('Réglage auto non enregistré : ' + $_.Exception.Message) } }

# One advice from plain facts (no window, no file): used by the home page and by the tests.
# $Game: Real, Shown (with generated images), PrepMs, CardMb, BudgetMb. $Now: the options in use. $Card: Vram, Fg (DLSS Frame Generation there), Native, Rtx.
function Get-TuneAdvice([string]$Goal,$Game,[hashtable]$Now,$Card,[string[]]$Tried=@()) {
    $val={ param($k,$d) if ($Now.ContainsKey($k) -and $Now[$k] -and [string]$Now[$k] -ne 'default') { [string]$Now[$k] } else { $d } }
    $mode=& $val 'upscaler_mode' 'quality'; $fg=& $val 'frame_generation' 'off'; $tex=& $val 'texture_detail' 'full'; $crowd=0.0; $written=& $val 'crowd_density' '100%'; if ([double]::TryParse($written.TrimEnd('%'),[Globalization.NumberStyles]::Float,[Globalization.CultureInfo]::InvariantCulture,[ref]$crowd) -and $written.EndsWith('%')) { $crowd=$crowd / 100 }
    $scaled=(& $val 'upscaler' 'dlss') -ne 'off'; $full=$Game.BudgetMb -gt 0 -and $Game.CardMb -ge 0.97 * $Game.BudgetMb; $roomy=$Game.BudgetMb -gt 0 -and $Game.CardMb -lt 0.88 * $Game.BudgetMb
    $steps=New-Object 'System.Collections.Generic.List[object]'
    $add={ param($id,$dir,$text,$changes) if ($Tried -notcontains $id) { [void]$steps.Add([pscustomobject]@{ Id=$id; Dir=$dir; Text=$text; Changes=$changes }) } }
    $down=@{ 'native'='quality'; 'ultra quality'='quality'; 'quality'='balanced'; 'balanced'='performance' }; $up=@{ 'performance'='balanced'; 'balanced'='quality'; 'quality'='ultra quality' }
    $slow=$Game.Real -lt $(if ($Goal -eq 'fps') { 30 } else { 28 }); $why=''
    if ($slow -or $full -or ($Goal -eq 'fps' -and $Game.Shown -lt 57)) {
        if ($Card.Native -and $Card.Vram -le 10 -and $slow) { & $add 'classic' 'down' 'Passer du natif au classique' ([ordered]@{ engine='classic' }) }
        if ($full) {
            $why='La mémoire de ta carte est pleine.'
            if ((& $val 'neural_rendering' 'off') -eq 'on') { & $add 'nr-off' 'memory' 'Couper DLSS 5' ([ordered]@{ neural_rendering='off' }) }
            if ((& $val 'ray_reconstruction' 'off') -eq 'on') { & $add 'rr-off' 'memory' 'Couper Ray Reconstruction' ([ordered]@{ ray_reconstruction='off' }) }
            if ($fg -in @('3x','4x')) { & $add 'fg-2x' 'memory' ('Frame Generation ' + $fg.Replace('x','×') + ' → 2×') ([ordered]@{ frame_generation='2x' }) }
            if ($tex -eq 'full') { & $add 'tex-1' 'memory' 'Textures un niveau plus bas' ([ordered]@{ texture_detail='1 level down' }) }
        }
        if (-not $slow -and $Goal -eq 'fps' -and $fg -eq 'off' -and $Card.Fg) { & $add 'fg-on' 'shown' 'Activer la Frame Generation 2×' ([ordered]@{ frame_generation='2x'; frame_generator='dlss' }) }
        if ($Game.PrepMs -ge 28) { if (-not $why) { $why='C''est ton processeur qui limite.' }; if ($crowd -gt 0.8) { & $add 'crowd' 'down' 'Foule et trafic à 75 %' ([ordered]@{ crowd_density='75%'; traffic_density='75%' }) } }
        if ($slow -or $Game.Real -lt 57) {
            if (-not $why) { $why='C''est ta carte graphique qui limite.' }
            if ($scaled -and $down.ContainsKey($mode) -and $mode -in @('native','ultra quality')) { & $add ('mode-' + $down[$mode]) 'down' ('Upscaling ' + $script:TuneWords[$mode] + ' → ' + $script:TuneWords[$down[$mode]]) ([ordered]@{ upscaler_mode=$down[$mode] }) }
            if ((& $val 'rt_dynamic_shadows' 'off') -eq 'on') { & $add 'rt-shadows' 'down' 'Couper les ombres en ray tracing' ([ordered]@{ rt_dynamic_shadows='off'; rt_lod_light_shadows='off' }) }
            if ($scaled -and $mode -in @('quality','balanced')) { & $add ('mode-' + $down[$mode]) 'down' ('Upscaling ' + $script:TuneWords[$mode] + ' → ' + $script:TuneWords[$down[$mode]]) ([ordered]@{ upscaler_mode=$down[$mode] }) }
            if ((& $val 'global_illumination_quality' 'medium') -in @('high','ultra')) { & $add 'gi' 'down' 'Lumière indirecte en qualité moyenne' ([ordered]@{ global_illumination_quality='medium' }) }
            if ((& $val 'reflection_quality' 'low') -in @('high','ultra')) { & $add 'reflections' 'down' 'Reflets en qualité moyenne' ([ordered]@{ reflection_quality='medium' }) }
        }
    } elseif ($Goal -eq 'image' -and $Game.Real -ge 36 -and -not $full) {
        $why='Ta carte a de la marge.'
        if ((& $val 'reflection_quality' 'low') -in @('low','medium')) { & $add 'reflections-up' 'up' 'Reflets en qualité haute' ([ordered]@{ reflection_quality='high' }) }
        if ((& $val 'global_illumination_quality' 'medium') -in @('low','medium')) { & $add 'gi-up' 'up' 'Lumière indirecte en qualité haute' ([ordered]@{ global_illumination_quality='high' }) }
        if ($scaled -and $up.ContainsKey($mode)) { & $add ('mode-up-' + $up[$mode]) 'up' ('Upscaling ' + $script:TuneWords[$mode] + ' → ' + $script:TuneWords[$up[$mode]]) ([ordered]@{ upscaler_mode=$up[$mode] }) }
        if ($Card.Rtx -and (& $val 'rt_dynamic_shadows' 'off') -ne 'on') { & $add 'rt-shadows-up' 'up' 'Activer les ombres en ray tracing' ([ordered]@{ rt_dynamic_shadows='on'; rt_lod_light_shadows='on' }) }
        if ($roomy -and $tex -eq '1 level down' -and $Card.Vram -ge 10) { & $add 'tex-up' 'up' 'Textures en pleine taille' ([ordered]@{ texture_detail='full' }) }
    } else { return [pscustomobject]@{ Id=''; Dir='done'; Text='Objectif atteint, rien à changer.'; Why=''; Changes=$null } }
    if ($steps.Count -eq 0) { return [pscustomobject]@{ Id=''; Dir='done'; Text='Nebula n''a plus de réglage utile à proposer pour cet objectif.'; Why=$why; Changes=$null } }
    $steps[0] | Add-Member -NotePropertyName Why -NotePropertyValue $why; return $steps[0]
}
# Whether the last change kept its promise in the game that followed.
function Test-TuneHelped($Last,$Game) {
    switch ([string]$Last.dir) {
        'up' { return $Game.Real -ge 30 }
        'shown' { return $Game.Shown -ge 1.1 * [double]$Last.shown }
        'memory' { return ($Game.CardMb -lt [double]$Last.card - 60 -or $Game.Real -ge 1.05 * [double]$Last.real) }
        default { return $Game.Real -ge 1.05 * [double]$Last.real }
    }
}
function Get-TuneNow {
    $now=@{}; foreach ($k in $script:Ini.Keys) { $now[$k]=[string]$script:Ini[$k] }
    if ([string]$now.frame_generator -eq '') { $now.frame_generator='default' }
    $now.engine=$(if (Test-NativeChosen) { 'native' } else { 'classic' }); return $now
}
function Set-TuneChanges($Changes) {
    if ($Changes.Contains('engine')) { Set-EngineRender ([string]$Changes['engine']); if ((Test-NativeChosen) -ne ([string]$Changes['engine'] -eq 'native')) { return $false } }
    $rest=[ordered]@{}; foreach ($k in $Changes.Keys) { if ($k -ne 'engine') { $rest[$k]=[string]$Changes[$k] } }
    if ($rest.Count -gt 0) { Set-ConsoleExtras $rest; if (-not (Save-CurrentSettings)) { return $false } }
    (Read-TuneNote).changedAt=(Get-Date).ToString('o'); return $true
}
# What to show now: @{ Say; Advice; Undo; Stamp }.
function Get-TuneState {
    $note=Read-TuneNote; if ($note.goal -eq 'off') { return $null }
    $session=$null; try { $session=Get-LastSessionReport } catch { }
    $wait=@{ Say='Joue 5 minutes ou plus avec ces réglages. Nebula lira ensuite ta partie et te proposera un seul changement.'; Advice=$null; Undo=$false; Stamp='' }
    if ($null -eq $session -or [double]$session.PlayMinutes -lt $script:CareMinutes -or [double]$session.AvgFps -le 0) { return $wait }
    $changed=[DateTime]::MinValue; if (Test-Path -LiteralPath $script:SettingsPath) { $changed=(Get-Item -LiteralPath $script:SettingsPath).LastWriteTime }
    if ($note.changedAt -and [DateTime]$note.changedAt -gt $changed) { $changed=[DateTime]$note.changedAt }
    # The last game was not played with today's settings: it says nothing about them.
    if ($changed -gt $session.When) { return $wait }
    # One change at a time: a correction on trial has to finish first.
    if (@(Get-CareActive | Where-Object { $_.state -eq 'trial' }).Count -gt 0) { return @{ Say='Une correction de Nebula est à l''essai : le réglage auto attend son résultat.'; Advice=$null; Undo=$false; Stamp='' } }
    $stamp=$session.When.ToString('o'); $now=Get-TuneNow; $times=1; if ([string]$now.frame_generation -match '^([2-4])x$') { $times=[int]$Matches[1] }
    $game=[pscustomobject]@{ Real=[double]$session.AvgFps; Shown=[double]$session.AvgFps * $times; PrepMs=[double]$session.PrepMs; CardMb=[double]$session.CardMb; BudgetMb=[double]$session.BudgetMb }
    $say='Ta partie : ' + [int]$game.Real + ' images calculées par seconde' + $(if ($times -gt 1) { ', jusqu''à ' + [int]$game.Shown + ' affichées' } else { '' }) + '.'
    if ($note.answered -eq $stamp) { return @{ Say=$say + ' La suite après ta prochaine partie.'; Advice=$null; Undo=$false; Stamp=$stamp } }
    if ($null -ne $note.last) {
        $figures=[string][int]$note.last.real + ' images/s avant, ' + [int]$game.Real + ' après'
        if (-not (Test-TuneHelped $note.last $game)) { return @{ Say='« ' + $note.last.text + ' » n''a pas aidé : ' + $figures + '.'; Advice=$null; Undo=$true; Stamp=$stamp; Game=$game } }
        $say='« ' + $note.last.text + ' » a aidé : ' + $figures + '.'
    }
    $hw=$script:HardwareProfile; $card=[pscustomobject]@{ Vram=[int]$hw.VramGb; Fg=[bool]($hw.HasStreamline -and ($hw.IsRtx40 -or $hw.IsRtx50)); Native=($now.engine -eq 'native'); Rtx=[bool]$hw.IsNvidiaRtx }
    return @{ Say=$say; Advice=(Get-TuneAdvice $note.goal $game $now $card @($note.tried)); Undo=$false; Stamp=$stamp; Game=$game }
}
function Invoke-TuneAdvice {
    $state=Get-TuneState; $note=Read-TuneNote; if ($null -eq $state -or $null -eq $state.Advice -or $null -eq $state.Advice.Changes) { return }
    $a=$state.Advice; $now=Get-TuneNow; $before=[ordered]@{}; foreach ($k in $a.Changes.Keys) { $before[$k]=$(if ($now.ContainsKey($k) -and $now[$k]) { [string]$now[$k] } else { 'default' }) }
    if (-not (Set-TuneChanges $a.Changes)) { return }
    $note.last=[pscustomobject]@{ id=$a.Id; dir=$a.Dir; text=$a.Text; before=[pscustomobject]$before; real=$state.Game.Real; shown=$state.Game.Shown; card=$state.Game.CardMb }; $note.answered=$state.Stamp; Save-TuneNote
    Write-NebulaLog ('Réglage auto : ' + $a.Text + ' (accepté)'); Set-Page 'home'
}
function Undo-TuneAdvice([bool]$PutBack) {
    $state=Get-TuneState; $note=Read-TuneNote; if ($null -eq $note.last) { return }
    if ($PutBack) { $old=[ordered]@{}; foreach ($q in $note.last.before.PSObject.Properties) { $old[$q.Name]=[string]$q.Value }; if (-not (Set-TuneChanges $old)) { return } }
    $note.tried=@($note.tried) + [string]$note.last.id; $note.last=$null; if ($PutBack -and $null -ne $state) { $note.answered=$state.Stamp }; Save-TuneNote; Set-Page 'home'
}
function Skip-TuneAdvice { $state=Get-TuneState; $note=Read-TuneNote; if ($null -ne $state -and $null -ne $state.Advice) { $note.tried=@($note.tried) + [string]$state.Advice.Id; Save-TuneNote; Show-TuneCard } }
function Set-TuneGoal([string]$Goal) { $note=Read-TuneNote; if ($note.goal -eq $Goal) { return }; $note.goal=$Goal; $note.tried=@(); $note.last=$null; $note.answered=''; Save-TuneNote; Write-NebulaLog ('Réglage auto : ' + $Goal); Show-TuneCard }
function Show-TuneCard {
    if ($null -eq $script:TuneHost) { return }
    $script:TuneHost.Children.Clear(); $state=$null; try { $state=Get-TuneState } catch { Write-NebulaLog ('Réglage auto : ' + $_.Exception.Message) }
    if ($null -eq $state) { return }
    $p=Panel 16; $p.Margin=[System.Windows.Thickness]::new(0,12,14,0); $dock=New-Object System.Windows.Controls.DockPanel
    $row=New-Object System.Windows.Controls.StackPanel; $row.Orientation='Horizontal'; $row.VerticalAlignment='Center'; [System.Windows.Controls.DockPanel]::SetDock($row,'Right'); [void]$dock.Children.Add($row)
    $words=New-Object System.Windows.Controls.StackPanel; $words.VerticalAlignment='Center'; [void]$words.Children.Add((Txt $state.Say 13 '#C8C8C8'))
    if ($state.Undo) { [void]$row.Children.Add((Button 'Remettre comme avant' { Undo-TuneAdvice $true } $true)); [void]$row.Children.Add((Button 'Garder' { Undo-TuneAdvice $false })) }
    elseif ($null -ne $state.Advice) {
        if ($null -ne $state.Advice.Changes) {
            [void]$words.Children.Add((Txt ('Nebula propose : ' + $state.Advice.Text) 15 '#FFFFFF' 'SemiBold')); if ($state.Advice.Why) { [void]$words.Children.Add((Txt $state.Advice.Why 12 '#9A9A9A')) }
            [void]$row.Children.Add((Button 'Appliquer' { Invoke-TuneAdvice } $true)); [void]$row.Children.Add((Button 'Autre idée' { Skip-TuneAdvice }))
        } else { [void]$words.Children.Add((Txt $state.Advice.Text 14 '#FFFFFF' 'SemiBold')) }
    }
    foreach ($b in $row.Children) { $b.Margin=[System.Windows.Thickness]::new(10,0,0,0) }
    [void]$dock.Children.Add($words); $p.Child=$dock; [void]$script:TuneHost.Children.Add($p)
}

# ---- Home settings: one row per choice, saved by themselves a moment after the last click (Save-CurrentSettings copies the files first).
$script:HomePending=$false; $script:HomeStyle=''; $script:HomeSaid=''; $script:HomeTimer=$null; $script:HomeHost=$null
function New-HomeSegment([string]$Group,[string]$Text,[string]$Value,[bool]$On,[bool]$Enabled=$true) {
    if ($null -eq $script:SegmentTemplate) {
        $segmentXaml=@'
<ControlTemplate xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" TargetType="{x:Type RadioButton}">
  <Border x:Name="Seg" Background="#2C2C2C" BorderBrush="#2C2C2C" BorderThickness="1" CornerRadius="5" Padding="13,6,13,7"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
  <ControlTemplate.Triggers>
    <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Seg" Property="Background" Value="#3A3A3A"/></Trigger>
    <Trigger Property="IsChecked" Value="True"><Setter TargetName="Seg" Property="Background" Value="#F2F2F2"/><Setter Property="Foreground" Value="#121212"/></Trigger>
    <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Seg" Property="BorderBrush" Value="#FFFFFF"/></Trigger>
    <Trigger Property="IsEnabled" Value="False"><Setter TargetName="Seg" Property="Opacity" Value="0.4"/></Trigger>
  </ControlTemplate.Triggers>
</ControlTemplate>
'@
        if ($script:Liquid) { $segmentXaml=@'
<ControlTemplate xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" TargetType="{x:Type RadioButton}">
  <Grid x:Name="All" RenderTransformOrigin="0.5,0.5">
    <Grid.RenderTransform><ScaleTransform x:Name="Pop"/></Grid.RenderTransform>
    <Border CornerRadius="17" Background="#26D6BEFF" BorderThickness="1"><Border.BorderBrush><LinearGradientBrush StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#96FFFFFF" Offset="0"/><GradientStop Color="#30D6BEFF" Offset="0.45"/><GradientStop Color="#66F0E2FF" Offset="1"/></LinearGradientBrush></Border.BorderBrush></Border>
    <Border x:Name="Seg" CornerRadius="17" BorderBrush="#E9D9FF" BorderThickness="1" Opacity="0">
      <Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#B28CFF" Offset="0"/><GradientStop Color="#884CF6" Offset="0.5"/><GradientStop Color="#6228D6" Offset="1"/></LinearGradientBrush></Border.Background>
    </Border>
    <Border CornerRadius="15" Margin="2,2,2,0"><Border.Background><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#38FFFFFF" Offset="0"/><GradientStop Color="#00FFFFFF" Offset="0.5"/></LinearGradientBrush></Border.Background></Border>
    <ContentPresenter Margin="16,7,16,8" HorizontalAlignment="Center" VerticalAlignment="Center"/>
  </Grid>
  <ControlTemplate.Triggers>
    <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Seg" Property="Opacity" Value="0.28"/></Trigger>
    <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Seg" Property="BorderBrush" Value="#FFFFFF"/><Setter TargetName="Seg" Property="BorderThickness" Value="2"/></Trigger>
    <Trigger Property="IsChecked" Value="True"><Setter TargetName="Seg" Property="Opacity" Value="1"/><Setter Property="Foreground" Value="#FFFFFF"/>
    <Trigger.EnterActions><BeginStoryboard><Storyboard>
      <DoubleAnimation Storyboard.TargetName="Pop" Storyboard.TargetProperty="ScaleX" From="1.14" To="1" Duration="0:0:0.55"><DoubleAnimation.EasingFunction><ElasticEase Oscillations="2" Springiness="4"/></DoubleAnimation.EasingFunction></DoubleAnimation>
      <DoubleAnimation Storyboard.TargetName="Pop" Storyboard.TargetProperty="ScaleY" From="0.84" To="1" Duration="0:0:0.55"><DoubleAnimation.EasingFunction><ElasticEase Oscillations="2" Springiness="4"/></DoubleAnimation.EasingFunction></DoubleAnimation>
    </Storyboard></BeginStoryboard></Trigger.EnterActions>
    </Trigger>
    <Trigger Property="IsEnabled" Value="False"><Setter TargetName="All" Property="Opacity" Value="0.4"/></Trigger>
  </ControlTemplate.Triggers>
</ControlTemplate>
'@
        }
        $script:SegmentTemplate=[System.Windows.Markup.XamlReader]::Parse($(if ($script:Liquid) { $segmentXaml } else { Convert-ThemeXaml $segmentXaml }))
    }
    $style=New-Object System.Windows.Style ([System.Windows.Controls.RadioButton]); [void]$style.Setters.Add((New-Object System.Windows.Setter ([System.Windows.Controls.Control]::ForegroundProperty),([System.Windows.Media.Brushes]::Gainsboro)))
    [void]$style.Setters.Add((New-Object System.Windows.Setter ([System.Windows.Controls.Control]::TemplateProperty),$script:SegmentTemplate))
    $r=New-Object System.Windows.Controls.RadioButton; $r.Style=$style; $r.Content=(Get-UiTranslation $Text); $r.GroupName='home-'+$Group; $r.IsChecked=$On; $r.IsEnabled=$Enabled; $r.FontSize=13; $r.FontWeight=[System.Windows.FontWeights]::SemiBold
    $r.Cursor='Hand'; $r.Margin=[System.Windows.Thickness]::new(0,3,5,3); $r.FocusVisualStyle=$null; $r.Tag=@($Group,$Value)
    [System.Windows.Automation.AutomationProperties]::SetName($r,(Get-UiTranslation $Text))
    $r.Add_Click({ param($s,$e) try { Set-HomeChoice ([string]$s.Tag[0]) ([string]$s.Tag[1]) } catch { Write-NebulaLog ('Accueil : ' + $_.Exception.Message + ' ' + $_.ScriptStackTrace) } })
    return $r
}
# The choices of a list of the settings page, under short names; « default » shows only while it is the one in use.
$script:HomeWords=@{ 'native'='DLAA'; 'ultra quality'='Ultra qualité'; 'quality'='Qualité'; 'balanced'='Équilibré'; 'performance'='Performance'; 'ultra performance'='Ultra perf.'; 'dlss'='DLSS'; 'fsr'='FSR'; 'xess'='XeSS'; 'default'='Du jeu'; '2x'='2×'; '3x'='3×'; '4x'='4×' }
function Add-HomeSegments($Row,[string]$Key,[string[]]$Skip=@()) {
    $combo=$script:Controls[$Key]; if ($combo -isnot [System.Windows.Controls.ComboBox]) { return }
    $now=Get-ComboValue $combo
    foreach ($item in $combo.Items) {
        $v=[string]$item.Tag; if ($v -in $Skip -or ($v -eq 'default' -and $now -ne 'default')) { continue }
        $word=$(if ($v -eq 'off') { $(if ($Key -eq 'upscaler') { 'Du jeu' } else { 'Désactivé' }) } elseif ($Key -eq 'upscaler' -and $v -eq 'default') { 'Auto' } elseif ($v -eq 'native' -and -not $script:HardwareProfile.IsNvidiaRtx) { 'Natif' } else { $script:HomeWords[$v] }); if (-not $word) { $word=[string]$item.Content }
        [void]$Row.Children.Add((New-HomeSegment $Key $word $v ($v -eq $now) $combo.IsEnabled))
    }
}
function New-HomeRow([string]$Label) {
    $g=New-Object System.Windows.Controls.Grid; $g.MinHeight=44
    foreach ($w in @([System.Windows.GridLength]::new(150),[System.Windows.GridLength]::new(1,[System.Windows.GridUnitType]::Star))) { $c=New-Object System.Windows.Controls.ColumnDefinition; $c.Width=$w; [void]$g.ColumnDefinitions.Add($c) }
    $t=Txt '' 14 '#B4B4B4'; $t.Text=(Get-UiTranslation $Label); $t.VerticalAlignment='Center'; [void]$g.Children.Add($t)
    $row=New-Object System.Windows.Controls.WrapPanel; $row.VerticalAlignment='Center'; [System.Windows.Controls.Grid]::SetColumn($row,1); [void]$g.Children.Add($row)
    return @{ Grid=$g; Row=$row }
}
function New-HomeGap { $b=New-Object System.Windows.Controls.Border; $b.Width=1; $b.Height=20; $b.Margin=[System.Windows.Thickness]::new(7,0,12,0); $b.Background=[System.Windows.Media.SolidColorBrush]::new((Get-Surface 70)); return $b }
function New-HomeSettings {
    $grid=New-Object System.Windows.Controls.Grid
    foreach ($w in @([System.Windows.GridLength]::new(1,[System.Windows.GridUnitType]::Star),[System.Windows.GridLength]::new(250))) { $c=New-Object System.Windows.Controls.ColumnDefinition; $c.Width=$w; [void]$grid.ColumnDefinitions.Add($c) }
    $rows=New-Object System.Windows.Controls.StackPanel
    $style=$(if ($script:HomeStyle) { $script:HomeStyle } else { Get-ActiveConsoleStyle })
    $r=New-HomeRow 'Mode'; foreach ($k in @('series-s','series-x','ps5','ps5pro')) { [void]$r.Row.Children.Add((New-HomeSegment 'mode' $script:ConsoleStyleNames[$k].Replace('Xbox ','') $k ($style -eq $k))) }
    if (-not $style) { $own=Txt 'Réglages personnels' 12 '#9A9A9A'; $own.VerticalAlignment='Center'; $own.Margin=[System.Windows.Thickness]::new(8,0,0,0); [void]$r.Row.Children.Add($own) }
    [void]$rows.Children.Add($r.Grid)
    $r=New-HomeRow 'Upscaling'; Add-HomeSegments $r.Row 'upscaler'; [void]$rows.Children.Add($r.Grid)
    if ((Get-ComboValue $script:Controls['upscaler']) -ne 'off') { $r=New-HomeRow 'Qualité'; Add-HomeSegments $r.Row 'upscaler_mode'; [void]$rows.Children.Add($r.Grid) }
    $r=New-HomeRow 'Frame Generation'; $fg=Get-ComboValue $script:Controls['frame_generation']; $gen=Get-ComboValue $script:Controls['frame_generator']
    Add-HomeSegments $r.Row 'frame_generation' $(if ($gen -ne 'dlss') { @('3x','4x') } else { @() })
    if ($fg -ne 'off') { [void]$r.Row.Children.Add((New-HomeGap)); Add-HomeSegments $r.Row 'frame_generator' }
    [void]$rows.Children.Add($r.Grid)
    if (Test-EnginePresent) {
        $native=Test-NativeChosen; $r=New-HomeRow 'Moteur'
        [void]$r.Row.Children.Add((New-HomeSegment 'engine' 'Classique' 'classic' (-not $native))); [void]$r.Row.Children.Add((New-HomeSegment 'engine' 'Natif' 'native' $native (Test-NativeEngine)))
        $say=''; try { $say=Get-NativeRefusal } catch { }
        if ($say) { $say='Au dernier lancement, le natif n''a pas démarré et le classique a pris sa place : ' + $say }
        elseif ($native -and [int]$script:HardwareProfile.VramGb -gt 0 -and [int]$script:HardwareProfile.VramGb -le 10 -and -not (Test-EngineFeature 'nebula-1.10')) { $say='Sur 8 Go, le natif est trop lent : environ 8 images/s mesurées. Prends le classique.' }
        if ($say) { $t=Txt $say 12 '#FFD18D'; $t.VerticalAlignment='Center'; $t.MaxWidth=560; $t.Margin=[System.Windows.Thickness]::new(8,0,0,0); [void]$r.Row.Children.Add($t) }
        [void]$rows.Children.Add($r.Grid)
    }
    $goal=(Read-TuneNote).goal; $r=New-HomeRow 'Réglage auto'
    foreach ($g in @(@('Désactivé','off'),@('60 FPS','fps'),@('Le plus beau','image'))) { [void]$r.Row.Children.Add((New-HomeSegment 'goal' $g[0] $g[1] ($goal -eq $g[1]))) }
    [void]$rows.Children.Add($r.Grid)
    [void]$grid.Children.Add($rows)
    $side=New-Object System.Windows.Controls.StackPanel; $side.VerticalAlignment='Center'; $side.Margin=[System.Windows.Thickness]::new(20,0,0,0); [System.Windows.Controls.Grid]::SetColumn($side,1)
    $play=Button 'Jouer' { Start-GameDirect } $true; $play.FontSize=19; $play.HorizontalAlignment='Stretch'; $play.HorizontalContentAlignment='Center'; $play.Padding=[System.Windows.Thickness]::new(0,15,0,17); $play.Margin=[System.Windows.Thickness]::new(0,0,0,14)
    if ($script:Liquid -and $script:Visuals) {
        # Living liquid inside the button; the brush repeats, so only its offset moves.
        $flow=[NebulaVisuals]::LiquidBrush(); $play.Background=$flow; $play.FontSize=22; $play.FontWeight=[System.Windows.FontWeights]::Bold
        [NebulaMotion]::Loop('jouer',$flow.RelativeTransform,[System.Windows.Media.TranslateTransform]::XProperty,0,-1,5.0,$false)
    }
    [void]$side.Children.Add($play)
    try {
        $g=Get-VramGuard; $res=Get-ComboValue $script:Controls['resolution']
        if ($res -match '^\d+x\d+$') { $t=Txt ([string]$g.RenderW + '×' + $g.RenderH + '  →  ' + $res.Replace('x','×')) 12 '#C8C8C8'; $t.HorizontalAlignment='Center'; [void]$side.Children.Add($t) }
        # The memory these choices ask for, against what the card can give (Get-VramFit: hundredths of a GB).
        $fit=Get-VramFit
        if ($fit.Budget -gt 0) {
            $tone=switch ($fit.Verdict) { 'over' { '#F87171' } 'tight' { '#FBBF24' } default { '#4ADE80' } }
            $bar=New-Object System.Windows.Controls.ProgressBar; $bar.Height=5; $bar.Maximum=[double]$fit.Budget; $bar.Value=[Math]::Min([double]$fit.Budget,[double]$fit.Estimate); $bar.BorderThickness=[System.Windows.Thickness]::new(0); $bar.Margin=[System.Windows.Thickness]::new(0,10,0,5)
            $bar.Background=[System.Windows.Media.SolidColorBrush]::new((Get-Surface 56)); $bar.Foreground=[System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.ColorConverter]::ConvertFromString($tone)); [void]$side.Children.Add($bar)
            $t=Txt '' 12 '#9A9A9A'; $t.Text=$(if ($script:UiLanguage -eq 'en') { [string]::Format([Globalization.CultureInfo]::InvariantCulture,'Video memory: ≈ {0:0.0} / {1:0.0} GB',($fit.Estimate/100),($fit.Budget/100)) } else { (Get-UiTranslation 'Mémoire vidéo estimée') + ' : ' + '≈ ' + ('{0:0.0} / {1:0.0}' -f ($fit.Estimate/100),($fit.Budget/100)) + $(if ($script:UiLanguage -eq 'fr') { ' Go' } else { ' GB' }) }); $t.HorizontalAlignment='Center'; [void]$side.Children.Add($t)
            $t=Txt '' 11 '#9A9A9A'; $t.Text=(Get-UiTranslation $($(if ($null -ne $fit.Measured) { (Get-UiTranslation 'D''après ta partie du') + ' ' + $fit.Measured.ToString('dd/MM') } else { Get-UiTranslation 'Plus précis après ta prochaine partie' }))); $t.HorizontalAlignment='Center'; [void]$side.Children.Add($t)
        }
    } catch { Write-NebulaLog ('Accueil : ' + $_.Exception.Message) }
    $script:HomeLine=Txt $(if ($script:HomePending) { 'Enregistrement...' } elseif ($script:HomeSaid) { $script:HomeSaid } else { 'F10 en jeu pour tout régler' }) 12 '#9A9A9A'; $script:HomeLine.HorizontalAlignment='Center'; [void]$side.Children.Add($script:HomeLine)
    [void]$grid.Children.Add($side)
    return $grid
}
function Update-HomeSettings { if ($null -ne $script:HomeHost -and $script:CurrentPage -eq 'home') { $script:HomeHost.Child=New-HomeSettings } }
function Set-HomeChoice([string]$Key,[string]$Value) {
    if ($Key -eq 'onglet') { $script:SettingTab=$Value; if ($script:SettingSearch.Text) { $script:SettingSearch.Text='' } else { Show-SettingTab $Value }; return }
    if ($Key -eq 'goal') { Set-TuneGoal $Value; return }
    if ($Key -eq 'engine') { Set-EngineRender $Value; Update-HomeSettings; return }
    if ($Key -eq 'mode') { Apply-ConsoleStyle $Value; $script:HomeStyle=$Value }
    else {
        Select-Combo $script:Controls[$Key] $Value
        if ((Get-ComboValue $script:Controls.frame_generator) -ne 'dlss' -and (Get-ComboValue $script:Controls.frame_generation) -in @('3x','4x')) { Select-Combo $script:Controls.frame_generation '2x' }
    }
    $script:HomePending=$true
    if ($null -eq $script:HomeTimer) { $script:HomeTimer=New-Object System.Windows.Threading.DispatcherTimer; $script:HomeTimer.Interval=[TimeSpan]::FromMilliseconds(900); $script:HomeTimer.Add_Tick({ [void](Save-HomeChoice) }) }
    $script:HomeTimer.Stop(); $script:HomeTimer.Start(); Update-HomeSettings
}
function Save-HomeChoice([switch]$Leaving) {
    if ($null -ne $script:HomeTimer) { $script:HomeTimer.Stop() }
    if (-not $script:HomePending) { return $true }
    $script:HomePending=$false; $ok=[bool](Save-CurrentSettings); $script:HomeStyle=''; $script:HomeSaid=$(if ($ok) { 'Enregistré pour la prochaine partie' } else { '' })
    if (-not $Leaving) { if ($ok) { Update-HomeSettings } else { Set-Page 'graphics'; Set-Page 'home' } }
    return $ok
}

function Add-Tilt3D([System.Windows.FrameworkElement]$Element, [double]$Degrees = 2.5, [System.Windows.Controls.Panel]$LightHost = $null) {
    if ($script:LightUi -or $script:UiTheme -ne 'ember') { return }
    # Reactive 3D feel: the card leans toward the cursor (skew + slight zoom) and, when a host is given,
    # a soft light follows it. Work happens only while the mouse moves over it; no endless animation.
    $skew = New-Object System.Windows.Media.SkewTransform
    $zoom = New-Object System.Windows.Media.ScaleTransform 1.0,1.0
    $group = New-Object System.Windows.Media.TransformGroup
    [void]$group.Children.Add($skew); [void]$group.Children.Add($zoom)
    $Element.RenderTransformOrigin = [System.Windows.Point]::new(0.5,0.5)
    $Element.RenderTransform = $group
    $light = $null
    if ($null -ne $LightHost) {
        $brush = New-Object System.Windows.Media.RadialGradientBrush
        $brush.RadiusX = 0.35; $brush.RadiusY = 0.6
        [void]$brush.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromArgb(70,255,180,110),0))
        [void]$brush.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromArgb(0,255,180,110),1))
        $light = New-Object System.Windows.Controls.Border
        $light.Background = $brush; $light.IsHitTestVisible = $false; $light.Opacity = 0
        [System.Windows.Controls.Grid]::SetColumnSpan($light,8); [System.Windows.Controls.Grid]::SetRowSpan($light,8)
        [void]$LightHost.Children.Add($light)
    }
    $state = @{ Skew=$skew; Zoom=$zoom; Light=$light; Deg=$Degrees; Last=[DateTime]::MinValue }
    $Element.Add_MouseMove({
        param($s,$e)
        $now = [DateTime]::UtcNow
        if (($now - $state.Last).TotalMilliseconds -lt 16) { return }   # at most one update per frame
        $state.Last = $now
        $w = [Math]::Max(1.0,$s.ActualWidth); $h = [Math]::Max(1.0,$s.ActualHeight)
        $p = $e.GetPosition($s); $nx = ($p.X / $w) * 2 - 1; $ny = ($p.Y / $h) * 2 - 1
        foreach ($pr in @(@($state.Skew,[System.Windows.Media.SkewTransform]::AngleXProperty),@($state.Skew,[System.Windows.Media.SkewTransform]::AngleYProperty),@($state.Zoom,[System.Windows.Media.ScaleTransform]::ScaleXProperty),@($state.Zoom,[System.Windows.Media.ScaleTransform]::ScaleYProperty))) { $pr[0].BeginAnimation($pr[1],$null) }
        $state.Skew.AngleX = -$nx * $state.Deg * 0.6; $state.Skew.AngleY = $ny * $state.Deg * 0.35
        $state.Zoom.ScaleX = 1.012; $state.Zoom.ScaleY = 1.012
        if ($null -ne $state.Light) { $state.Light.Opacity = 1; $state.Light.Background.Center = [System.Windows.Point]::new($p.X / $w, $p.Y / $h); $state.Light.Background.GradientOrigin = $state.Light.Background.Center }
    }.GetNewClosure())
    $Element.Add_MouseLeave({
        param($s,$e)
        $back = { param($target,$prop,$to) $a = New-Object System.Windows.Media.Animation.DoubleAnimation; $a.To = $to; $a.Duration = [System.Windows.Duration]::new([TimeSpan]::FromMilliseconds(260)); $a.EasingFunction = New-Object System.Windows.Media.Animation.CubicEase; $target.BeginAnimation($prop,$a) }
        & $back $state.Skew ([System.Windows.Media.SkewTransform]::AngleXProperty) 0
        & $back $state.Skew ([System.Windows.Media.SkewTransform]::AngleYProperty) 0
        & $back $state.Zoom ([System.Windows.Media.ScaleTransform]::ScaleXProperty) 1
        & $back $state.Zoom ([System.Windows.Media.ScaleTransform]::ScaleYProperty) 1
        if ($null -ne $state.Light) { & $back $state.Light ([System.Windows.UIElement]::OpacityProperty) 0 }
    }.GetNewClosure())
}

function New-EngineCard([string]$Title,[string]$Version,[string]$Tone,[string]$State,[string]$StateTone,[string]$Text,[array]$Buttons) {
    $b=New-Object System.Windows.Controls.Border; $b.Margin=[System.Windows.Thickness]::new(0,0,14,14); $b.Padding=[System.Windows.Thickness]::new(22,20,22,14); $b.CornerRadius=[System.Windows.CornerRadius]::new(16)
    $b.Background=New-CardFill $Tone 46 10
    $dock=New-Object System.Windows.Controls.DockPanel
    $w=New-Object System.Windows.Controls.WrapPanel; $w.Margin=[System.Windows.Thickness]::new(0,16,0,0); foreach($x in $Buttons){ [void]$w.Children.Add($x) }
    [System.Windows.Controls.DockPanel]::SetDock($w,'Bottom'); [void]$dock.Children.Add($w)
    $v=New-Object System.Windows.Controls.StackPanel
    $head=New-Object System.Windows.Controls.DockPanel; $chip=New-Chip $State $StateTone; $chip.VerticalAlignment='Top'; $chip.Margin=[System.Windows.Thickness]::new(10,4,0,0); [System.Windows.Controls.DockPanel]::SetDock($chip,'Right'); [void]$head.Children.Add($chip)
    $names=New-Object System.Windows.Controls.StackPanel; $n=New-Object System.Windows.Controls.TextBlock; $n.Text=$Title; $n.FontSize=30; $n.FontWeight=[System.Windows.FontWeights]::Light; $n.Foreground=[System.Windows.Media.Brushes]::White; $n.FontFamily=[System.Windows.Media.FontFamily]::new('Segoe UI Variable Display, Segoe UI')
    [void]$names.Children.Add($n); [void]$names.Children.Add((Txt ('Version ' + $Version) 12 '#A0ADBF')); [void]$head.Children.Add($names); [void]$v.Children.Add($head)
    $d=Txt $Text 13 '#D8E0E9'; $d.Margin=[System.Windows.Thickness]::new(0,12,0,0); [void]$v.Children.Add($d)
    [void]$dock.Children.Add($v); $b.Child=$dock; return $b
}
# What Nebula Engine is made of, as one picture: the planet in the middle, what it does around it.
# A still drawing (no endless animation); it shrinks with the window.
function New-EngineOrbit {
    $w=1040; $h=520; $cx=520; $cy=258
    $canvas=New-Object System.Windows.Controls.Canvas; $canvas.Width=$w; $canvas.Height=$h
    $put={ param($el,[double]$x,[double]$y) [System.Windows.Controls.Canvas]::SetLeft($el,$x); [System.Windows.Controls.Canvas]::SetTop($el,$y); [void]$canvas.Children.Add($el) }
    $halo=New-Object System.Windows.Shapes.Ellipse; $halo.Width=560; $halo.Height=460
    $halo.Fill=[System.Windows.Media.RadialGradientBrush]::new((ThemeColor @(92,139,108,255)),(ThemeColor @(0,139,108,255))); & $put $halo ($cx-280) ($cy-230)
    $tilt=-16.0
    foreach ($o in @(@(176,70,70),@(222,104,46),@(262,146,28))) {
        $ring=New-Object System.Windows.Shapes.Ellipse; $ring.Width=2*$o[0]; $ring.Height=2*$o[1]; $ring.StrokeThickness=1.2
        $ring.Stroke=[System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromArgb($o[2],220,212,255))
        $ring.RenderTransformOrigin=[System.Windows.Point]::new(0.5,0.5); $ring.RenderTransform=New-Object System.Windows.Media.RotateTransform $tilt; & $put $ring ($cx-$o[0]) ($cy-$o[1])
    }
    if ($null -ne $script:Emblem) {
        $planet=New-Object System.Windows.Controls.Image; $planet.Source=$script:Emblem; $planet.Width=270; $planet.Height=270
        [System.Windows.Media.RenderOptions]::SetBitmapScalingMode($planet,[System.Windows.Media.BitmapScalingMode]::HighQuality); & $put $planet ($cx-135) ($cy-135)
    }
    # name (none shown), colour, title, text, side (-1 left, 1 right), row, ring (half width, half height), angle on the ring
    $parts = @(
        @('','#C4B0FF','Compteur et panneau','Le compteur F9 et le panneau F10, dessinés par Nebula.',-1,0,262,146,244),
        @('','#38BDF8','Fluidité, cheveux, reflets','Le travail du processeur mieux réparti, le rendu des cheveux et le mode Ray Reconstruction, au choix.',-1,1,222,104,204),
        @('','#34D399','Protections','Ray tracing réglé pour les RTX 20, 30 et 40, mémoire des shaders surveillée.',-1,2,262,146,150),
        @('','#A879FF','Le socle','Moins de saccades et de mémoire vidéo, 50 shaders écrits à la main.',1,0,262,146,322),
        @('','#F472B6','Le cœur graphique','Il dessine l''image du jeu avec ta carte graphique.',1,1,222,104,18),
        @('','#FBBF24','Anti-crash','Une donnée 3D disparue est ignorée au lieu de fermer le jeu.',1,2,262,146,62)
    )
    if ([string]$script:EngineName -notin @('Nebula Engine',$script:MainEngineName)) { $parts = @(
        @('','#C4B0FF','Anti-crash','Une donnée 3D disparue est ignorée au lieu de fermer le jeu.',1,0,262,146,322),
        @('','#34D399','Protections','Ray tracing réglé pour les RTX 20, 30 et 40, textures suivies en conduite.',1,2,262,146,62)
    ) }
    elseif ([string]$script:VodkaVersion -notlike '1.*') { $parts = @($parts | Where-Object { $_[2] -ne 'Compteur et panneau' }) }
    foreach ($c in $parts) {
        $ang=$c[8]*[Math]::PI/180; $t=$tilt*[Math]::PI/180; $ex=$c[6]*[Math]::Cos($ang); $ey=$c[7]*[Math]::Sin($ang)
        $dx=$cx+$ex*[Math]::Cos($t)-$ey*[Math]::Sin($t); $dy=$cy+$ex*[Math]::Sin($t)+$ey*[Math]::Cos($t)
        $tone=Get-UiColor $c[1]; $top=26+$c[5]*166; $left=$c[4] -lt 0; $edge=$(if ($left) { 236 } else { $w-236 })
        $wire=New-Object System.Windows.Shapes.Polyline; $wire.StrokeThickness=1
        foreach ($pt in @(@($edge,($top+11)),@($(if ($left) { [Math]::Min($edge+26,$dx) } else { [Math]::Max($edge-26,$dx) }),($top+11)),@($dx,$dy))) { $wire.Points.Add([System.Windows.Point]::new($pt[0],$pt[1])) }
        $wire.Stroke=[System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromArgb(88,$tone.R,$tone.G,$tone.B)); & $put $wire 0 0
        $aura=New-Object System.Windows.Shapes.Ellipse; $aura.Width=44; $aura.Height=44; $aura.Fill=[System.Windows.Media.RadialGradientBrush]::new([System.Windows.Media.Color]::FromArgb(130,$tone.R,$tone.G,$tone.B),[System.Windows.Media.Color]::FromArgb(0,$tone.R,$tone.G,$tone.B)); & $put $aura ($dx-22) ($dy-22)
        $dot=New-Object System.Windows.Shapes.Ellipse; $dot.Width=13; $dot.Height=13; $dot.Fill=[System.Windows.Media.SolidColorBrush]::new($tone); & $put $dot ($dx-6.5) ($dy-6.5)
        $label=New-Object System.Windows.Controls.StackPanel; $label.Width=226
        $n=Txt $c[0] 13 '#FFFFFF' 'SemiBold'; $n.Foreground=[System.Windows.Media.SolidColorBrush]::new($tone); $big=Txt-Display $c[2] 21; $d=Txt $c[3] 12.5 '#A0ADBF'; $d.TextWrapping='Wrap'
        foreach ($x in @($(if ($c[0]) { $n }),$big,$d)) { if ($null -eq $x) { continue }; if ($left) { $x.TextAlignment='Right' }; [void]$label.Children.Add($x) }
        & $put $label $(if ($left) { 0 } else { $w-226 }) $top
    }
    $view=New-Object System.Windows.Controls.Viewbox; $view.StretchDirection='DownOnly'; $view.Child=$canvas; $view.Margin=[System.Windows.Thickness]::new(0,18,14,10); return $view
}
# What else it does, two to a row under the picture. Only what is in the engine of this version.
function New-EngineMore {
    $grid=New-Object System.Windows.Controls.Primitives.UniformGrid; $grid.Columns=2; $grid.Margin=[System.Windows.Thickness]::new(0,10,0,10)
    $more = @(
        @('#38BDF8','Shaders prêts avant de jouer','Ceux que tu as déjà utilisés sont préparés pendant le chargement.'),
        @('#34D399','Arbres et objets','En natif, ce qui s''efface au loin reste dessiné pendant que sa forme suivante se prépare.'),
        @('#FBBF24','Toutes les cartes dès 4 Go','Les textures et les réserves s''adaptent à la mémoire de ta carte.'),
        @('#C4B0FF','Place gardée sur la carte','Sur une carte de 8 Go ou moins, le jeu demande à Windows de garder sa mémoire.'),
        @('#A879FF','PC avec peu de RAM','En classique, sous 24 Go, seuls les shaders vraiment utilisés restent en mémoire.'),
        @('#F472B6','Shader refusé, shader redemandé','Quand le pilote refuse un shader, le moteur le redemande au lieu de l''abandonner.'),
        @('#FBBF24','Objets cassés','Un morceau d''objet qui n''existe plus est ignoré au lieu de fermer le jeu.'),
        @('#38BDF8','Missions','Un script qui cherche un objet disparu reçoit « non » quand c''est sans risque, au lieu de planter.'),
        @('#34D399','Plus de place pour les mods','Les réserves du jeu sont agrandies pour les véhicules ajoutés.'),
        @('#F472B6','DLSS, FSR et XeSS','Choisis l''agrandissement d''image qui va avec ta carte, ou garde celui du jeu.')
    )
    foreach ($m in $more) {
        $card=New-Object System.Windows.Controls.Border; $card.Margin=[System.Windows.Thickness]::new(0,0,14,12); $card.Padding=[System.Windows.Thickness]::new(18,14,18,14); $card.CornerRadius=[System.Windows.CornerRadius]::new(14); $card.Background=New-CardFill $m[0] 40 10
        $row=New-Object System.Windows.Controls.DockPanel
        $dot=New-Object System.Windows.Shapes.Ellipse; $dot.Width=10; $dot.Height=10; $dot.Fill=[System.Windows.Media.SolidColorBrush]::new((Get-UiColor $m[0])); $dot.VerticalAlignment='Top'; $dot.Margin=[System.Windows.Thickness]::new(0,7,14,0)
        [System.Windows.Controls.DockPanel]::SetDock($dot,'Left'); [void]$row.Children.Add($dot)
        $words=New-Object System.Windows.Controls.StackPanel; $d=Txt $m[2] 12.5 '#A0ADBF'; $d.TextWrapping='Wrap'
        [void]$words.Children.Add((Txt $m[1] 15 '#F5F4FA' 'SemiBold')); [void]$words.Children.Add($d); [void]$row.Children.Add($words)
        $card.Child=$row; [void]$grid.Children.Add($card)
    }
    return $grid
}
# Where the engine's own program is: what testers' tools ask for, in place of the launcher.
function New-EngineFileRow {
    $box=New-Object System.Windows.Controls.StackPanel; $box.Margin=[System.Windows.Thickness]::new(0,6,0,6)
    $line=Txt ('Programme du moteur : ' + $script:CorePath) 12 '#BBC8D6'; $line.TextWrapping='Wrap'; [void]$box.Children.Add($line)
    $row=New-Object System.Windows.Controls.WrapPanel
    [void]$row.Children.Add((Button 'Ouvrir le dossier du moteur' { Start-Process explorer.exe ('/select,"' + $script:CorePath + '"') }))
    [void]$row.Children.Add((Button 'Copier le chemin' { param($sender) try { [System.Windows.Clipboard]::SetText([string]$script:CorePath); $sender.Content = Get-UiTranslation 'Chemin copié' } catch { Message 'Le presse-papiers est occupé. Réessaie.' 'Moteur' 'Warning' } }))
    $credits = Join-Path (Split-Path -Parent ([string]$script:CorePath)) 'ATTRIBUTION.md'
    if (Test-Path -LiteralPath $credits -PathType Leaf) { [void]$row.Children.Add((Button 'Licences et crédits' ([scriptblock]::Create("Start-Process notepad.exe ('""' + '" + $credits.Replace("'","''") + "' + '""')")))) }
    [void]$box.Children.Add($row); return $box
}
function Page-Engines {
    $top=New-Object System.Windows.Controls.DockPanel; $top.Margin=[System.Windows.Thickness]::new(0,0,14,0)
    $acts=New-Object System.Windows.Controls.StackPanel; $acts.Orientation='Horizontal'; $acts.VerticalAlignment='Center'
    [void]$acts.Children.Add((Button 'Réglages' { Set-Page 'graphics' })); [System.Windows.Controls.DockPanel]::SetDock($acts,'Right'); [void]$top.Children.Add($acts)
    $names=New-Object System.Windows.Controls.StackPanel; [void]$names.Children.Add((Txt-Display 'Moteurs' 44))
    [void]$names.Children.Add((Txt ($(if (Test-EnginePresent) { 'En service : ' + $script:EngineName + ' ' + [string]$script:VodkaVersion + '. ' } else { '' }) + 'Tes réglages, tes mods et tes sauvegardes ne changent pas quand il est mis à jour.') 14 '#A0ADBF'))
    [void]$top.Children.Add($names); [void]$script:Stack.Children.Add($top)
    if (-not (Test-EnginePresent)) { [void]$script:Stack.Children.Add((New-EngineMissingCard)); return }
    if (Test-EngineCard) { $update = New-EngineMissingCard; $update.Margin = [System.Windows.Thickness]::new(0,18,14,0); [void]$script:Stack.Children.Add($update) }
    [void]$script:Stack.Children.Add((New-RenderCard))
    $picker = New-EnginePicker; if ($null -ne $picker) { [void]$script:Stack.Children.Add($picker) }
    $inside = Txt ('Ce que contient ' + $script:EngineName) 15 '#E5EDF5' 'SemiBold'; $inside.Margin = [System.Windows.Thickness]::new(0,26,0,0); [void]$script:Stack.Children.Add($inside)
    [void]$script:Stack.Children.Add((New-EngineOrbit))
    $running=[version]'0.0'; [void][version]::TryParse((([string]$script:VodkaVersion) -replace '[^0-9.].*$',''),[ref]$running)
    if ([string]$script:EngineName -in @('Nebula Engine',$script:MainEngineName) -and $running -ge [version]'2.2') {
        $also=Txt 'Et aussi' 15 '#E5EDF5' 'SemiBold'; $also.Margin=[System.Windows.Thickness]::new(0,8,0,0); [void]$script:Stack.Children.Add($also); [void]$script:Stack.Children.Add((New-EngineMore))
    }
    [void]$script:Stack.Children.Add((New-EngineFileRow))
}

# A thin headline (hero, page titles, large figures).
function Txt-Display([string]$Text,[double]$Size,[string]$Color='#F5F4FA') {
    $t=Txt $Text $Size $Color; $t.FontSize=$Size; $t.FontFamily=[System.Windows.Media.FontFamily]::new('Segoe UI Variable Display, Segoe UI'); $t.FontWeight=$(if ($Size -ge 60) { [System.Windows.FontWeights]::Bold } else { [System.Windows.FontWeights]::SemiBold })
    return $t
}
# One figure of the last session: a large thin number over its caption.
function New-Figure([string]$Value,[string]$Unit,[string]$Caption,[string]$Tone='#F5F4FA') {
    $s=New-Object System.Windows.Controls.StackPanel; $s.Margin=[System.Windows.Thickness]::new(0,0,18,0)
    $row=New-Object System.Windows.Controls.StackPanel; $row.Orientation='Horizontal'
    $n=Txt-Display $Value 40; $n.Foreground=[System.Windows.Media.SolidColorBrush]::new((Get-UiColor $Tone)); [void]$row.Children.Add($n)
    if ($Unit) { $u=Txt $Unit 13 '#A0ADBF'; $u.VerticalAlignment='Bottom'; $u.Margin=[System.Windows.Thickness]::new(6,0,0,8); [void]$row.Children.Add($u) }
    [void]$s.Children.Add($row); [void]$s.Children.Add((Txt $Caption 12 '#A0ADBF')); return $s
}
# WPF draws its list and text boxes with square corners: round the outer border once it exists.
function Set-RoundBox($Control,[double]$Radius=12) {
    $st=New-Object System.Windows.Style ([System.Windows.Controls.Border]); [void]$st.Setters.Add((New-Object System.Windows.Setter ([System.Windows.Controls.Border]::CornerRadiusProperty),([System.Windows.CornerRadius]::new($Radius))))
    $Control.Resources.Add([System.Windows.Controls.Border],$st)
}
function New-Hairline([double]$Top=26,[double]$Bottom=22) {
    $l=New-Object System.Windows.Controls.Border; $l.Height=1; $l.Margin=[System.Windows.Thickness]::new(0,$Top,14,$Bottom); $l.Background=[System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromArgb(22,255,255,255)); return $l
}

# Programs that keep the processor busy beside the game. Read only, in the background: Nebula never closes one.
function Get-CpuHogText($Hog) {
    $what=$(if ($Hog.Name -match '(?i)xmrig|nbminer|t-rex|phoenixminer|lolminer|cpuminer|ethminer') { ' (un mineur de cryptomonnaie : si ce n''est pas toi qui l''as installé, fais une analyse avec Sécurité Windows)' } else { '' })
    return ($Hog.Name + ' utilise ' + $Hog.Percent + ' % du processeur' + $what)
}
function Show-CpuHogs {
    if ($null -eq $script:HogHost) { return }
    $script:HogHost.Children.Clear()
    if (@($script:CpuHogs).Count -eq 0) { return }
    $p=Panel 18 '#FBBF24'; $s=New-Object System.Windows.Controls.StackPanel
    [void]$s.Children.Add((Txt 'Un autre programme ralentit ton PC' 15 '#FBBF24' 'Bold'))
    [void]$s.Children.Add((Txt ((@($script:CpuHogs | ForEach-Object { Get-CpuHogText $_ }) -join [Environment]::NewLine)) 13 '#F3F6FA'))
    $d=Txt 'Le jeu a besoin de ton processeur : ça donne des freezes et moins d''images par seconde. Ferme ce programme avant de jouer.' 12 '#A0ADBF'; $d.Margin=[System.Windows.Thickness]::new(0,4,0,0); [void]$s.Children.Add($d)
    $b=Button 'Ouvrir le Gestionnaire des tâches' { Start-Process 'taskmgr.exe' }; $b.Margin=[System.Windows.Thickness]::new(0,12,0,0); [void]$s.Children.Add($b)
    $p.Child=$s; [void]$script:HogHost.Children.Add($p)
}
function Start-CpuHogCheck {
    if ($null -ne $script:HogJob -or ((Get-Date) - $script:HogAt).TotalSeconds -lt 60) { return }
    $script:HogAt=Get-Date
    $ps=[PowerShell]::Create()
    [void]$ps.AddScript({
        $cores=[Environment]::ProcessorCount; $seen=@{}
        # Two looks: a short burst (a page opening) is not a program that stays busy.
        foreach ($i in 1..2) {
            $now=@{}
            Get-CimInstance Win32_PerfFormattedData_PerfProc_Process -ErrorAction Stop | Where-Object { $_.IDProcess -gt 4 -and $_.Name -notmatch '^(_Total|Idle|vodka|gta|game_scarlett|NebulaLauncher|powershell|WmiPrvSE|System|Registry|dwm|MsMpEng)' } | ForEach-Object { $n=$_.Name -replace '#\d+$',''; $now[$n]=[double]$now[$n] + [double]$_.PercentProcessorTime / $cores }
            foreach ($n in $now.Keys) { if ($i -eq 1) { $seen[$n]=$now[$n] } elseif ($seen.ContainsKey($n)) { $seen[$n]=[Math]::Min($seen[$n],$now[$n]) } }
            if ($i -eq 1) { Start-Sleep -Seconds 3 }
        }
        foreach ($n in $seen.Keys) { if ($now.ContainsKey($n) -and $seen[$n] -ge 15) { [pscustomobject]@{ Name=$n; Percent=[int]$seen[$n] } } }
    })
    $script:HogJob=[pscustomobject]@{ Shell=$ps; Handle=$ps.BeginInvoke() }
    $script:HogTimer=New-Object System.Windows.Threading.DispatcherTimer; $script:HogTimer.Interval=[TimeSpan]::FromSeconds(1)
    $script:HogTimer.Add_Tick({
        $job=$script:HogJob
        if ($null -eq $job -or -not $job.Handle.IsCompleted) { return }
        $script:HogTimer.Stop(); $script:HogJob=$null
        try { $script:CpuHogs=@($job.Shell.EndInvoke($job.Handle) | Where-Object { $_ } | Sort-Object Percent -Descending | Select-Object -First 3); if ($script:CurrentPage -eq 'home') { Show-CpuHogs } }
        catch { Write-NebulaLog ('Lecture du processeur impossible : ' + $_.Exception.Message) }
        finally { $job.Shell.Dispose() }
    })
    $script:HogTimer.Start()
}
$script:CpuHogs=@(); $script:HogJob=$null; $script:HogAt=[DateTime]::MinValue; $script:HogHost=$null

# The update the program around this window found (NebulaLauncherHost.cs, ServeUpdate): it writes offer.txt, this page
# answers with "yes", it downloads and says how far in status.txt. "restart" has it put the new version in place once
# this window is closed, then open it.
$script:UpdateState = 'none'; $script:UpdateVersion = ''; $script:UpdateHost = $null; $script:UpdateBar = $null; $script:UpdateLine = $null

function Read-UpdateFile([string]$Name) {
    try { $file = Join-Path $env:NEBULA_UPDATE_DIR $Name; if (Test-Path -LiteralPath $file -PathType Leaf) { return [System.IO.File]::ReadAllText($file).Trim() } } catch { }
    return ''
}

function Show-UpdateBanner {
    if ($null -eq $script:UpdateHost) { return }
    $script:UpdateHost.Children.Clear(); $script:UpdateBar=$null; $script:UpdateLine=$null
    if ($script:UpdateState -in @('none','no')) { return }
    $card=New-Object System.Windows.Controls.Border; $card.CornerRadius=[System.Windows.CornerRadius]::new(16); $card.Padding=[System.Windows.Thickness]::new(22,14,16,14); $card.BorderThickness=[System.Windows.Thickness]::new(1)
    $card.Background=$(if ($script:Liquid -and $script:Visuals) { [NebulaGlass]::Sheet() } else { [System.Windows.Media.SolidColorBrush]::new($(if ($script:Liquid) { [System.Windows.Media.Color]::FromArgb(244,58,30,122) } else { ThemeColor @(238,24,20,46) })) }); $card.BorderBrush=$(if ($script:Liquid -and $script:Visuals) { [NebulaGlass]::Rim() } else { [System.Windows.Media.SolidColorBrush]::new((ThemeColor @(150,139,108,255))) }); if ($script:Liquid) { $card.CornerRadius=[System.Windows.CornerRadius]::new(22) }
    $dock=New-Object System.Windows.Controls.DockPanel
    $words=New-Object System.Windows.Controls.StackPanel; $words.VerticalAlignment='Center'
    if ($script:UpdateState -in @('offer','error')) {
        $row=New-Object System.Windows.Controls.StackPanel; $row.Orientation='Horizontal'; $row.VerticalAlignment='Center'; $row.Margin=[System.Windows.Thickness]::new(18,0,0,0)
        $yes=Button $(if ($script:UpdateState -eq 'error') { 'Réessayer' } else { 'Oui' }) { Start-NebulaUpdate } $true; $yes.Margin=[System.Windows.Thickness]::new(0,0,8,0); $yes.Padding=[System.Windows.Thickness]::new(28,9,28,9)
        $no=Button $(if ($script:UpdateState -eq 'error') { 'Plus tard' } else { 'Non' }) { $script:UpdateState='no'; Show-UpdateBanner }; $no.Margin=[System.Windows.Thickness]::new(0); $no.Padding=[System.Windows.Thickness]::new(24,9,24,9)
        [void]$row.Children.Add($yes); [void]$row.Children.Add($no); [System.Windows.Controls.DockPanel]::SetDock($row,'Right'); [void]$dock.Children.Add($row)
    }
    if ($script:UpdateState -eq 'offer') {
        [void]$words.Children.Add((Txt 'Une nouvelle mise à jour est disponible. Voulez-vous la faire ?' 16 '#FFFFFF' 'SemiBold'))
        $script:UpdateLine=Txt ('Version ' + $script:UpdateVersion + '. Nebula redémarre tout seul, tes réglages et tes sauvegardes ne changent pas.') 13 '#D8E0E9'
    } elseif ($script:UpdateState -eq 'error') {
        [void]$words.Children.Add((Txt 'La mise à jour n''a pas pu être téléchargée.' 16 '#FFFFFF' 'SemiBold'))
        $script:UpdateLine=Txt 'Vérifie ta connexion. Ta version actuelle n''a pas changé.' 13 '#D8E0E9'
    } else {
        [void]$words.Children.Add((Txt ('Mise à jour vers la version ' + $script:UpdateVersion) 16 '#FFFFFF' 'SemiBold'))
        $script:UpdateLine=Txt 'Téléchargement...' 13 '#D8E0E9'
    }
    $script:UpdateLine.TextWrapping='Wrap'; [void]$words.Children.Add($script:UpdateLine)
    if ($script:UpdateState -eq 'loading') {
        $track=New-Object System.Windows.Controls.ProgressBar; $track.Height=6; $track.Maximum=100; $track.BorderThickness=[System.Windows.Thickness]::new(0); $track.Margin=[System.Windows.Thickness]::new(0,10,0,2)
        $track.Background=[System.Windows.Media.SolidColorBrush]::new((ThemeColor @(60,255,255,255))); $track.Foreground=[System.Windows.Media.SolidColorBrush]::new((ThemeColor @(255,139,108,255)))
        $script:UpdateBar=$track; [void]$words.Children.Add($track)
    }
    [void]$dock.Children.Add($words); $card.Child=$dock; [void]$script:UpdateHost.Children.Add($card)
}

function Start-NebulaUpdate {
    if (@(Get-Process -Name 'NebulaEngine','Nebula Engine','vodka','game_scarlett_master' -ErrorAction SilentlyContinue).Count -gt 0) {
        if ($null -ne $script:UpdateLine) { $script:UpdateLine.Text=(Get-UiTranslation $('Ferme d''abord le jeu, puis clique encore sur Oui.')) }
        return
    }
    try { [System.IO.File]::Delete((Join-Path $env:NEBULA_UPDATE_DIR 'status.txt')) } catch { }
    [System.IO.File]::WriteAllText((Join-Path $env:NEBULA_UPDATE_DIR 'yes'),'yes')
    $script:UpdateState='loading'; Show-UpdateBanner
}

function Update-NebulaBanner {
    if ($script:UpdateState -eq 'none') {
        $found=Read-UpdateFile 'offer.txt'; if (-not $found) { return }
        $script:UpdateVersion=$found; $script:UpdateState='offer'; Show-UpdateBanner; return
    }
    if ($script:UpdateState -ne 'loading') { return }
    $said=Read-UpdateFile 'status.txt'
    if ($said -eq 'error') { $script:UpdateState='error'; Show-UpdateBanner; return }
    if ($said -eq 'ready') {
        $script:UpdateState='restart'; $script:UpdateTimer.Stop()
        [System.IO.File]::WriteAllText((Join-Path $env:NEBULA_UPDATE_DIR 'restart'),'restart')
        $script:Window.Close(); return
    }
    if ($said -match '^\d+$' -and $null -ne $script:UpdateBar) { $script:UpdateBar.Value=[int]$said; $script:UpdateLine.Text=(Get-UiTranslation $('Téléchargement : ' + $said + ' %. Nebula redémarre ensuite tout seul.')) }
}

function Start-UpdateWatch {
    if ([string]::IsNullOrWhiteSpace($env:NEBULA_UPDATE_DIR) -or -not (Test-Path -LiteralPath $env:NEBULA_UPDATE_DIR -PathType Container)) { return }
    $script:UpdateTimer=New-Object System.Windows.Threading.DispatcherTimer; $script:UpdateTimer.Interval=[TimeSpan]::FromMilliseconds(500)
    $script:UpdateTimer.Add_Tick({ try { Update-NebulaBanner } catch { Write-NebulaLog ('Mise à jour : ' + $_.Exception.Message) } })
    $script:UpdateTimer.Start()
}

# --- Natif ou classique -----------------------------------------------------------------------------------------
# Native: the engine makes a Windows version of the player's own game once (render.pack and render.pipelines in the
# « native » folder beside the engine), then loads those. It starts the classic version by itself when it cannot.
function Test-NativeEngine { return (Test-EngineFeature 'native: classic chosen by the player') }
function Test-NativeChosen { return ([string]$script:Config.launch.engineRender -eq 'native' -and (Test-NativeEngine)) }
function Get-NativeState {
    $folder = Join-Path $script:CoreRoot 'native'; $free = -1.0
    try { $free = [math]::Round((New-Object IO.DriveInfo ([IO.Path]::GetPathRoot([IO.Path]::GetFullPath($script:CoreRoot)))).AvailableFreeSpace / 1GB,1) } catch { }
    return [pscustomobject]@{ Folder=$folder; Made=(Test-Path -LiteralPath (Join-Path $folder 'render.pack') -PathType Leaf); FreeGb=$free; NeedGb=7.5 }
}
function Set-EngineRender([string]$Choice) {
    if ((Get-GameProcess).Count -gt 0) { Message 'Ferme le jeu avant de changer de moteur de rendu.' 'Moteur de rendu' 'Warning'; return }
    if ($Choice -eq 'native') {
        $state = Get-NativeState
        if (-not $state.Made) {
            if ($state.FreeGb -ge 0 -and $state.FreeGb -lt $state.NeedGb) { Message ('Le natif demande 7,5 Go libres pour se préparer. Il reste ' + ([string]$state.FreeGb).Replace('.',',') + ' Go sur ce disque.') 'Natif' 'Warning'; return }
            $text = 'La première fois, Nebula Engine prépare ton jeu avant de le lancer :' + [Environment]::NewLine + '• environ 10 minutes pour les shaders, plus sur un petit processeur;' + [Environment]::NewLine + '• puis de quelques minutes à une demi-heure pour les pipelines. Le bouton « Jouer maintenant » les laisse pour plus tard.' + [Environment]::NewLine + [Environment]::NewLine + 'Il faut 7,5 Go libres pendant la préparation. Ensuite, environ 1,5 Go reste utilisé, et jusqu''à 3 Go dans le cache.' + [Environment]::NewLine + 'Le dossier du jeu n''est pas modifié. Tes sauvegardes et tes réglages sont les mêmes. Si le natif ne peut pas démarrer, le classique prend sa place.' + [Environment]::NewLine + [Environment]::NewLine + 'Choisir le natif ?'
            if ([System.Windows.MessageBox]::Show($script:Window,(Get-UiTranslation $($text)),(Get-UiTranslation $('Natif')),'YesNo','Question') -ne [System.Windows.MessageBoxResult]::Yes) { return }
        }
    }
    $script:Config.launch | Add-Member -NotePropertyName engineRender -NotePropertyValue $Choice -Force
    Save-Json $script:ConfigPath $script:Config
    Write-NebulaLog ('Moteur de rendu choisi : ' + $Choice)
    Set-Page $(if ($script:CurrentPage -eq 'engines') { 'engines' } else { 'home' })
}
# What the engine takes from its command line in the classic version, and from variables in the native one.
function Add-NativeEnvironment($Environment,[string]$Stamp) {
    if (-not (Test-NativeEngine)) { return }
    $native = Test-NativeChosen
    $Environment['LARP_ENGINE'] = $(if ($native) { 'native' } else { 'classic' })
    if (-not $native) { return }
    $launch = $script:Config.launch
    $Environment['LARP_CONSOLE'] = [string]$launch.console
    $Environment['LARP_LOG_FILE'] = Join-Path $script:LogPath ('vodka-' + $Stamp + '.log')
    if ($launch.skipIntro) { $Environment['LARP_SKIP_INTRO'] = 'on' }
}
# « Nebula Engine.exe » beside the game: the engine as one program, started by a double click. It reads direct.ini, so it has the same saves,
# settings, mods and prepared shaders as a start from here.
$script:DirectName = 'Nebula Engine.exe'
function Get-DirectPath { return (Join-Path ([string]$script:Config.paths.gameDir) $script:DirectName) }
function Test-DirectEngine { return (Test-EngineFeature 'NEBULA_DIRECT') }
function Save-DirectStart($Environment) {
    if (-not (Test-DirectEngine)) { return }
    $lines = New-Object 'System.Collections.Generic.List[string]'
    [void]$lines.Add('# Écrit par Nebula à chaque lancement, pour « ' + $script:DirectName + ' » dans le dossier du jeu.')
    $values = [ordered]@{}
    foreach ($key in $Environment.Keys) { $values[$key] = $Environment[$key] }
    $launch = $script:Config.launch
    $values['NEBULA_HOME'] = $script:CoreRoot
    $values['LARP_CONSOLE'] = [string]$launch.console
    if ($null -eq $values['LARP_MODS_DIR']) { $values['LARP_MODS_DIR'] = $script:ModsRoot }
    if ($launch.streamBudget -as [long]) { $values['LARP_STREAM_BUDGET_MB'] = [string][long]$launch.streamBudget }
    $reserve = [int]$launch.vramReserveMb
    if ($launch.cardBudget -as [long]) { $values['LARP_CARD_BUDGET_MB'] = [string][long]$launch.cardBudget }
    elseif ($reserve -gt 0 -and [int]$script:HardwareProfile.VramGb -gt 0) { $values['LARP_CARD_BUDGET_MB'] = [string]([int]$script:HardwareProfile.VramGb * 1024 - $reserve) }
    foreach ($key in $values.Keys) {
        # (These belong to one start.)
        if ($key -in @('LARP_ENGINE','LARP_LOG_FILE') -or $key -notmatch '^(LARP|NEBULA)_') { continue }
        $value = [string]$values[$key]; if ($value -ne '' -and $value -notmatch '[\r\n]') { [void]$lines.Add($key + '=' + $value) }
    }
    $file = Join-Path $script:AppDataPath 'direct.ini'
    [System.IO.File]::WriteAllLines($file + '.new',$lines,$script:Utf8NoBom)
    Move-Item -LiteralPath ($file + '.new') -Destination $file -Force -ErrorAction Stop
}
# The copy beside the game follows the engine: an older one would make the shaders again on every change of side.
function Update-DirectCopy([switch]$Create) {
    $to = Get-DirectPath
    if (-not (Test-DirectEngine) -or (-not $Create -and -not (Test-Path -LiteralPath $to -PathType Leaf))) { return $false }
    $want = (Get-FileHash -LiteralPath $script:CorePath -Algorithm SHA256 -ErrorAction Stop).Hash
    if ((Test-Path -LiteralPath $to -PathType Leaf) -and (Get-FileHash -LiteralPath $to -Algorithm SHA256 -ErrorAction Stop).Hash -eq $want) { return $true }
    $next = $to + '.new'
    try {
        Copy-Item -LiteralPath $script:CorePath -Destination $next -Force -ErrorAction Stop
        if ((Get-FileHash -LiteralPath $next -Algorithm SHA256 -ErrorAction Stop).Hash -ne $want) { throw 'copie incomplète' }
        Move-Item -LiteralPath $next -Destination $to -Force -ErrorAction Stop
    } finally { if (Test-Path -LiteralPath $next) { Remove-Item -LiteralPath $next -Force -ErrorAction SilentlyContinue } }
    Write-NebulaLog ('Exe du jeu posé dans le dossier du jeu : ' + $want.Substring(0,12))
    return $true
}
function Install-DirectStart {
    if ((Get-GameProcess).Count -gt 0) { Message 'Ferme le jeu avant.' 'Moteur' 'Warning'; return }
    try {
        $known = @{}
        # What a start from here left keeps standing; without one, the folders are enough.
        $file = Join-Path $script:AppDataPath 'direct.ini'
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) {
            $shared = (Get-VodkaSharedEnvironment).Environment
            foreach ($key in $shared.Keys) { $known[$key] = $shared[$key] }
            $known['LARP_MNK_BINDINGS'] = [string]$script:Config.paths.bindings
            if ($script:UiLanguage -ne 'fr') { $known['NEBULA_LANG'] = 'en' }
            Save-DirectStart $known
        }
        [void](Update-DirectCopy -Create)
        Message ((Get-UiTranslation '« Nebula Engine.exe » est dans le dossier du jeu. Double-clique dessus : il prépare les shaders la première fois, puis lance le jeu. Tes sauvegardes et tes réglages Nebula sont repris.') + [Environment]::NewLine + [Environment]::NewLine + (Get-DirectPath)) 'Moteur'
        Set-Page 'home'
    } catch { Write-NebulaLog ('Exe du jeu non posé : ' + $_.Exception.Message); Message ((Get-UiTranslation 'Impossible de poser l''exe dans le dossier du jeu : ') + $_.Exception.Message) 'Moteur' 'Error' }
}
# Why the last start asked for native and got classic, in the player's words. Empty when it did not happen.
function Get-NativeRefusal {
    if (-not (Test-NativeChosen) -or [string]::IsNullOrWhiteSpace([string]$script:LogPath)) { return '' }
    $log = Get-ChildItem -LiteralPath $script:LogPath -Filter 'vodka-*.stdout.log' -File -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -First 1
    if ($null -eq $log) { return '' }
    $fs = [IO.FileStream]::new($log.FullName,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete)
    try { $buffer = New-Object byte[] 131072; $n = $fs.Read($buffer,0,$buffer.Length); $text = [Text.Encoding]::UTF8.GetString($buffer,0,$n) } finally { $fs.Dispose() }
    $line = [regex]::Match($text,'native: not used: ([^\r\n]+)')
    if (-not $line.Success) { return '' }
    $why = $line.Groups[1].Value.Trim()
    if ($why -match 'another version of the game') { return 'cette version du jeu n''est pas celle que le natif connaît (1.0.2.1).' }
    if ($why -match 'free on the disk') { return 'il manque de la place sur le disque.' }
    if ($why -match 'graphics card') { return 'la carte graphique ou son pilote ne permet pas le natif. Détail : ' + $why }
    return $why
}
function New-RenderCard {
    $state = Get-NativeState; $ready = Test-NativeEngine; $native = Test-NativeChosen; $refusal = ''
    try { $refusal = Get-NativeRefusal } catch { Write-NebulaLog ('Journal du natif illisible : ' + $_.Exception.Message) }
    $panel=New-Object System.Windows.Controls.StackPanel; $panel.Margin=[System.Windows.Thickness]::new(0,8,0,18)
    [void]$panel.Children.Add((Txt-Display (Get-UiTranslation 'Choisis ton moteur de rendu') 28))
    if ($refusal) { $r=Txt ('Au dernier lancement, le natif n''a pas démarré et le classique a pris sa place : ' + $refusal) 13 '#FFD18D'; $r.TextWrapping='Wrap'; $r.Margin=[System.Windows.Thickness]::new(0,6,0,0); [void]$panel.Children.Add($r) }
    if ([int]$script:HardwareProfile.VramGb -gt 0 -and [int]$script:HardwareProfile.VramGb -le 10) { $w=Txt (Get-UiTranslation $(if (Test-EngineFeature 'nebula-1.10') { 'Avec 8 Go de mémoire vidéo : en natif avec la 1.10, une RTX 4060 donne environ 25 à 35 images par seconde en jeu en 1440p, DLSS qualité, sans images générées. Essaie les deux moteurs et garde le plus fluide.' } else { 'Avec 8 Go de mémoire vidéo, prends le classique : sur une RTX 4060, le natif est tombé à environ 8 images par seconde en jeu. Nous cherchons à le corriger.' })) 13 '#FFD18D'; $w.TextWrapping='Wrap'; $w.Margin=[System.Windows.Thickness]::new(0,6,0,0); [void]$panel.Children.Add($w) }
    $grid=New-Object System.Windows.Controls.Primitives.UniformGrid; $grid.Columns=2; $grid.Margin=[System.Windows.Thickness]::new(0,14,-14,0)
    $nativeState=$(if (-not $ready) { 'Il faut Nebula Engine Beta 1.8 : clique sur « Mettre à jour » en haut de cette page.' } elseif ($state.Made) { 'Déjà préparé sur ce PC.' } else { (Get-UiTranslation 'Première fois : environ 10 minutes, puis jusqu''à une demi-heure. 7,5 Go libres') + $(if ($state.FreeGb -ge 0) { ' (' + ([string]$state.FreeGb).Replace('.',$(if ($script:UiLanguage -eq 'en') { '.' } else { ',' })) + $(if ($script:UiLanguage -eq 'fr') { ' Go' } else { ' GB' }) + ')' }) + '.' })
    foreach ($c in @(
        @('native','Natif','E945','#A98CFF','Tout est préparé une fois, puis le jeu charge deux gros fichiers au lieu de traduire des milliers de shaders pendant que tu joues.',$nativeState,'Utiliser le natif'),
        @('classic','Classique','E7FC','#D9D6CF','Traduit les shaders pendant le jeu. Démarre tout de suite, sans préparation. Le plus éprouvé.','','Utiliser le classique')
    )) {
        $on=($c[0] -eq 'native') -eq $native
        $card=New-Object System.Windows.Controls.Border; $card.CornerRadius=[System.Windows.CornerRadius]::new(16); $card.Margin=[System.Windows.Thickness]::new(0,0,14,0); $card.Padding=[System.Windows.Thickness]::new(18,18,18,14)
        $card.Background=New-CardFill $c[3] $(if ($on) { 110 } else { 50 }) $(if ($on) { 30 } else { 12 })
        $card.BorderThickness=[System.Windows.Thickness]::new(1.5); $card.BorderBrush=$(if ($on) { [System.Windows.Media.SolidColorBrush]::new((Get-UiColor $c[3])) } else { [System.Windows.Media.Brushes]::Transparent })
        $dock=New-Object System.Windows.Controls.DockPanel; $words=New-Object System.Windows.Controls.StackPanel
        $row=New-Object System.Windows.Controls.StackPanel; $row.Orientation='Horizontal'; $tile=New-IconTile $c[2] $c[3] 36; $tile.Margin=[System.Windows.Thickness]::new(0,0,11,0); [void]$row.Children.Add($tile)
        $name=Txt (Get-UiTranslation $c[1]) 17 '#FFFFFF' 'Bold'; $name.VerticalAlignment='Center'; [void]$row.Children.Add($name); [void]$words.Children.Add($row)
        foreach ($t in @($c[4],$c[5])) { if ($t) { $d=Txt (Get-UiTranslation $t) 13 $(if ($t -eq $c[4]) { '#D3CCE4' } else { '#A0ADBF' }); $d.TextWrapping='Wrap'; $d.Margin=[System.Windows.Thickness]::new(0,8,0,0); [void]$words.Children.Add($d) } }
        if ($on) { $foot=Txt ('✓  ' + (Get-UiTranslation 'Choisi')) 14 '#FFFFFF' 'SemiBold'; $foot.Margin=[System.Windows.Thickness]::new(0,16,0,10) }
        else { $foot=$(if ($c[0] -eq 'native') { Button (Get-UiTranslation $c[6]) { Set-EngineRender 'native' } $true } else { Button (Get-UiTranslation $c[6]) { Set-EngineRender 'classic' } }); $foot.IsEnabled=($ready -or $c[0] -eq 'classic') }
        [System.Windows.Controls.DockPanel]::SetDock($foot,'Bottom'); [void]$dock.Children.Add($foot); [void]$dock.Children.Add($words)
        $card.Child=$dock; [void]$grid.Children.Add($card)
    }
    [void]$panel.Children.Add($grid)
    if (Test-DirectEngine) {
        $there = Test-Path -LiteralPath (Get-DirectPath) -PathType Leaf
        $bar=New-Object System.Windows.Controls.Border; $bar.CornerRadius=[System.Windows.CornerRadius]::new(16); $bar.Margin=[System.Windows.Thickness]::new(0,14,0,0); $bar.Padding=[System.Windows.Thickness]::new(18,14,18,14); $bar.Background=New-CardFill '#A98CFF' 40 12
        $line=New-Object System.Windows.Controls.DockPanel; $words=New-Object System.Windows.Controls.StackPanel; $words.VerticalAlignment='Center'; $words.Margin=[System.Windows.Thickness]::new(0,0,16,0)
        [void]$words.Children.Add((Txt (Get-UiTranslation 'Jouer sans ouvrir Nebula') 15 '#FFFFFF' 'Bold'))
        $say=Txt (Get-UiTranslation $(if ($there) { '« Nebula Engine.exe » est dans le dossier du jeu : double-clique dessus pour jouer en natif.' } else { 'Pose un seul .exe dans le dossier du jeu. Un double-clic prépare les shaders, puis lance le jeu en natif.' })) 13 '#D3CCE4'; $say.TextWrapping='Wrap'; $say.Margin=[System.Windows.Thickness]::new(0,4,0,0); [void]$words.Children.Add($say)
        $go=$(if ($there) { Button (Get-UiTranslation 'Ouvrir le dossier') { Start-Process explorer.exe -ArgumentList ('/select,"' + (Get-DirectPath) + '"') } } else { Button (Get-UiTranslation 'Poser l''exe') { Install-DirectStart } })
        $go.VerticalAlignment='Center'; [System.Windows.Controls.DockPanel]::SetDock($go,'Right'); [void]$line.Children.Add($go); [void]$line.Children.Add($words); $bar.Child=$line; [void]$panel.Children.Add($bar)
    }
    return $panel
}

function Page-Home {
    $session = $null; try { $session = Get-LastSessionReport } catch { Write-NebulaLog ('Analyse de session impossible : ' + $_.Exception.Message) }
    try { [void](Sync-ExternalIniChanges) } catch { Write-NebulaLog ('Relecture de settings.ini impossible : ' + $_.Exception.Message) }
    $script:HeroHost.Height=340; $script:HeroHost.ClipToBounds=$true; [void]$script:HeroHost.Children.Add((New-HomeBanner))
    $script:UpdateHost=New-Object System.Windows.Controls.StackPanel; $script:UpdateHost.VerticalAlignment='Top'; $script:UpdateHost.Margin=[System.Windows.Thickness]::new(30,14,30,0); $top=New-Object System.Windows.Controls.StackPanel; $top.VerticalAlignment='Top'; $top.Margin=$script:UpdateHost.Margin; $script:UpdateHost.Margin=[System.Windows.Thickness]::new(0)
    [void]$top.Children.Add($script:UpdateHost); if (Test-EngineCard) { [void]$top.Children.Add((New-EngineMissingCard)) }; [void]$script:HeroHost.Children.Add($top); Show-UpdateBanner
    $script:HomeHost=New-Object System.Windows.Controls.Border; $script:HomeHost.Background=[System.Windows.Media.SolidColorBrush]::new((Get-Surface 30)); $script:HomeHost.CornerRadius=[System.Windows.CornerRadius]::new(8); $script:HomeHost.Padding=[System.Windows.Thickness]::new(22,12,22,12); $script:HomeHost.Margin=[System.Windows.Thickness]::new(0,16,14,0); if ($script:Liquid) { $script:HomeHost.Background=Get-GlassFill; $script:HomeHost.CornerRadius=[System.Windows.CornerRadius]::new(22); $script:HomeHost.BorderThickness=[System.Windows.Thickness]::new(1); $script:HomeHost.BorderBrush=[System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromArgb(80,206,177,255)); if ($script:Visuals) { $script:HomeHost.BorderBrush=[NebulaGlass]::Rim(); [NebulaGlass]::Follow($script:HomeHost) }; $script:HomeHost.Margin=[System.Windows.Thickness]::new(0,6,14,0) }; $script:HomeHost.Child=New-HomeSettings; [void]$script:Stack.Children.Add($script:HomeHost)
    $script:TuneHost=New-Object System.Windows.Controls.StackPanel; [void]$script:Stack.Children.Add($script:TuneHost); Show-TuneCard
    try { Update-CareReview $session } catch { Write-NebulaLog ('Bilan de la partie impossible : ' + $_.Exception.Message) }
    $script:CareHost=New-Object System.Windows.Controls.StackPanel; $script:CareHost.Margin=[System.Windows.Thickness]::new(0,14,0,0); [void]$script:Stack.Children.Add($script:CareHost); Show-CareCard
    $script:HogHost=New-Object System.Windows.Controls.StackPanel; $script:HogHost.Margin=[System.Windows.Thickness]::new(0,14,0,0); [void]$script:Stack.Children.Add($script:HogHost); Show-CpuHogs; Start-CpuHogCheck
    if ($null -ne $session) {
        $last=New-Object System.Windows.Controls.DockPanel; $last.Margin=[System.Windows.Thickness]::new(2,14,14,0)
        $script:LastDetails=$null; $more=Button 'Détails' { if ($null -ne $script:LastDetails) { $script:LastDetails.Visibility=$(if ([string]$script:LastDetails.Visibility -eq 'Visible') { 'Collapsed' } else { 'Visible' }) } }; $more.MinHeight=30; $more.Padding=[System.Windows.Thickness]::new(14,4,14,5); $more.Margin=[System.Windows.Thickness]::new(12,0,0,0)
        [System.Windows.Controls.DockPanel]::SetDock($more,'Right'); [void]$last.Children.Add($more)
        $sum=Txt ('Dernière partie, ' + $session.When.ToString('dd/MM à HH:mm') + ' : ' + [int]$session.AvgFps + ' FPS en moyenne sans Frame Generation, ' + [int]$session.LowFps + ' au plus bas, ' + $session.Hitches + ' saccades.') 13 '#B4B4B4'; $sum.VerticalAlignment='Center'; [void]$last.Children.Add($sum)
        [void]$script:Stack.Children.Add($last)
    }
    if ((Get-ShaderHeapState) -eq 'missing') {
        $hp=Panel 18 '#EA7694'; $hv=New-Object System.Windows.Controls.StackPanel
        [void]$hv.Children.Add((Txt 'Un réglage NVIDIA anti-crash a disparu' 15 '#EA7694' 'Bold'))
        $ht=Txt 'Une mise à jour du pilote peut l''effacer. Sans lui, NVIDIA garde peu de mémoire pour les shaders du jeu et la carte peut décrocher en pleine partie. Le bouton le remet pour ce jeu seulement; Windows te demandera l''autorisation.' 13 '#F3F6FA'; $ht.TextWrapping='Wrap'; [void]$hv.Children.Add($ht)
        $hb=Button 'Remettre le réglage' { if (Repair-ShaderHeap) { Set-Page 'home' } } $true; $hb.Margin=[System.Windows.Thickness]::new(0,12,0,0); $hb.HorizontalAlignment='Left'; [void]$hv.Children.Add($hb)
        $hp.Child=$hv; [void]$script:Stack.Children.Add($hp)
    }
    $dispHome = Get-DisplayCheck
    if ($dispHome.Wrong) {
        $dp=Panel 18 '#EA7694'; $dv=New-Object System.Windows.Controls.StackPanel
        [void]$dv.Children.Add((Txt 'TON ÉCRAN N''EST PAS À SA RÉSOLUTION' 13 '#EA7694' 'Bold'))
        [void]$dv.Children.Add((Txt ('Windows l''affiche en {0}×{1} alors qu''il est fait pour {2}×{3}. Le jeu sort alors à cette taille et l''écran l''étire : image floue et déformée. Remets {2}×{3} (recommandé) dans les paramètres d''affichage.' -f $dispHome.CurrentW,$dispHome.CurrentH,$dispHome.NativeW,$dispHome.NativeH) 11 '#F3F6FA'))
        $db=Button 'OUVRIR LES PARAMÈTRES D''AFFICHAGE' { Start-Process 'ms-settings:display' } $true; $db.Margin=[System.Windows.Thickness]::new(0,10,0,0); $db.HorizontalAlignment='Left'; [void]$dv.Children.Add($db)
        $dp.Child=$dv; [void]$script:Stack.Children.Add($dp)
    }
    try {
        $missingRt = @(Get-RuntimeOverview | Where-Object { $_.Official -and $_.Wanted -and $_.State -eq 'absent' })
        if ($missingRt.Count -gt 0) {
            $rp=Panel 18 '#FFD18D'; $rv=New-Object System.Windows.Controls.StackPanel
            [void]$rv.Children.Add((Txt 'RUNTIMES MANQUANTS POUR TA CARTE' 13 '#FFD18D' 'Bold'))
            [void]$rv.Children.Add((Txt (($missingRt | ForEach-Object { $_.Label + ' : ' + $_.Use }) -join [Environment]::NewLine) 11 '#F3F6FA'))
            $rb=Button 'INSTALLER CE QUI MANQUE' { Install-MissingRuntimes } $true; $rb.Margin=[System.Windows.Thickness]::new(0,10,0,0); $rb.HorizontalAlignment='Left'; [void]$rv.Children.Add($rb)
            $rp.Child=$rv; [void]$script:Stack.Children.Add($rp)
        }
    } catch { Write-NebulaLog ('Bilan des runtimes impossible : ' + $_.Exception.Message) }
    if ($null -ne $session) {
        $sp=Panel 18 '#62D8C8'; $sv=New-Object System.Windows.Controls.StackPanel
        [void]$sv.Children.Add((Txt ('ANALYSE DE TA DERNIÈRE SESSION  •  ' + $session.When.ToString('dd/MM HH:mm')) 13 '#62D8C8' 'Bold'))
        $memory = if ($session.BudgetMb -gt 0) { ' • VRAM max ' + $session.CardMb + ' / ' + $session.BudgetMb + ' Mo' } else { '' }
        [void]$sv.Children.Add((Txt ('Images calculées par le jeu (avant Frame Generation) : ' + $session.AvgFps + ' FPS en moyenne, ' + $session.LowFps + ' au plus bas' + $memory + ' • saccades : ' + $session.Hitches) 12 '#F3F6FA' 'SemiBold'))
        [void]$sv.Children.Add((Txt ('Session ' + $session.Verdict + ' (préparation CPU ≈ ' + $session.PrepMs + ' ms par image, attente GPU dans les saccades ≈ ' + $session.GpuWaitMs + ' ms). Lu dans le journal de Nebula Engine, qui ne fait pas ce bilan lui-même.') 11 '#B2BECE'))
        if ($session.Tips.Count -gt 0) { [void]$sv.Children.Add((Txt ('• ' + ($session.Tips -join ([Environment]::NewLine + '• '))) 11 '#E9D8B8')) }
        if ([string]$script:Config.launch.rt -eq 'off') {
            [void]$sv.Children.Add((Button 'REMETTRE LE RAY TRACING (MATÉRIEL)' { Restore-RayTracing } $true))
        }
        $crash = $null; try { $crash = Get-CrashSummary } catch { }
        if ($null -ne $crash -and $crash.Week -gt 0) {
            [void]$sv.Children.Add((Txt ('CRASHS (7 DERNIERS JOURS) : ' + $crash.Week + ' • dernier le ' + $crash.Last.ToString('dd/MM à HH:mm') + ', ' + $crash.Where + '.') 11 '#F87171' 'Bold'))
            [void]$sv.Children.Add((Txt ('• ' + $crash.Tip) 11 '#A89F96'))
        }
        if (@($session.HitchCauses).Count -gt 0) {
            $parts = @($session.HitchCauses | ForEach-Object { $script:HitchCauseText[$_.Key][0] + ' ' + $_.Count + ' (≈ ' + $_.AvgMs + ' ms)' })
            [void]$sv.Children.Add((Txt ('SACCADES PAR CAUSE : ' + ($parts -join '   •   ')) 11 '#F5F2EE' 'Bold'))
            foreach ($c in @($session.HitchCauses | Where-Object { $_.Key -ne 'other' } | Select-Object -First 2)) {
                $info = $script:HitchCauseText[$c.Key]
                [void]$sv.Children.Add((Txt ('• ' + $info[0] + ' : ' + $info[1] + '. ' + $info[2]) 11 '#A89F96'))
            }
        }
        $sp.Child=$sv; $sp.Margin=[System.Windows.Thickness]::new(0,12,14,14); $sp.Visibility='Collapsed'; $script:LastDetails=$sp; [void]$script:Stack.Children.Add($sp)
    }
    $preflight = Get-LaunchPreflight $script:Ini
    if ($preflight.Count -gt 0) {
        $pf=Panel 18 '#EDB7CA'; $p=New-Object System.Windows.Controls.StackPanel
        [void]$p.Children.Add((Txt 'VÉRIFICATION AVANT LANCEMENT' 13 '#EDB7CA' 'Bold'))
        [void]$p.Children.Add((Txt ('Nebula a relu tes réglages comme Nebula Engine le fera. Nebula Engine ne le signale que dans son journal, une fois le jeu lancé :' + [Environment]::NewLine + '• ' + ($preflight -join ([Environment]::NewLine + '• '))) 11 '#F3F6FA'))
        $pf.Child=$p; [void]$script:Stack.Children.Add($pf)
    }
    $shaderHealth = Get-ShaderReplaceHealth
    if ($shaderHealth.Missing.Count -gt 0) {
        $sh=Panel 18 '#FF9D8F'; $s=New-Object System.Windows.Controls.StackPanel
        [void]$s.Children.Add((Txt 'SHADERS OPTIMISÉS DE Nebula Engine INCOMPLETS' 13 '#FF9D8F' 'Bold'))
        [void]$s.Children.Add((Txt ($shaderHealth.Missing.Count.ToString() + ' fichier(s) de liaison manquent dans shader-replace (mise à jour faite depuis l''updater 0.7.1). Nebula Engine utilise alors des shaders traduits à la place de ses 4 shaders optimisés : moins de FPS (Nebula Engine annonce +8 à +15 % avec eux). Nebula ajoute seulement les fichiers manquants, depuis la publication officielle vérifiée par SHA-256.') 11 '#F3F6FA'))
        $fix=Button 'RÉPARER LES SHADERS Nebula Engine' { Repair-ShaderReplace } $true; $fix.Margin=[System.Windows.Thickness]::new(0,10,0,0); $fix.HorizontalAlignment='Left'; [void]$s.Children.Add($fix)
        $sh.Child=$s; [void]$script:Stack.Children.Add($sh)
    }
    $legacyPlan = Get-LegacyConversion $script:Ini
    $homeInvalid = Get-InvalidVodkaSettings
    if ($homeInvalid.Count -gt 0 -or $script:DataDirDiverges -or $legacyPlan.Needed) {
        $warn=Panel 18; $w=New-Object System.Windows.Controls.StackPanel
        [void]$w.Children.Add((Txt 'NEBULA CONVERTIT CE QUE Nebula Engine IGNORERAIT' 13 '#FFD18D' 'Bold'))
        if ($legacyPlan.Notes.Count -gt 0) {
            [void]$w.Children.Add((Txt ('Ton settings.ini contient des valeurs d''une ancienne couche que ' + $script:EngineName + ' ' + $script:VodkaVersion + ' ne lit pas. Au lancement, Nebula leur applique déjà l''équivalent qui marche (sans modifier le fichier). « Convertir » les écrit pour de bon, avec une copie de sécurité :') 11 '#E9D8B8'))
            [void]$w.Children.Add((Txt ('• ' + ($legacyPlan.Notes -join ([Environment]::NewLine + '• '))) 11 '#F3F6FA'))
            $convert=Button 'CONVERTIR DANS LE FICHIER' { Convert-LegacyVodkaSettings } $true; $convert.Margin=[System.Windows.Thickness]::new(0,10,0,0); $convert.HorizontalAlignment='Left'; [void]$w.Children.Add($convert)
        } elseif ($homeInvalid.Count -gt 0) { [void]$w.Children.Add((Txt ('Valeurs refusées par Nebula Engine : ' + (($homeInvalid | Select-Object -First 4) -join ' • ') + '. Ouvre Réglages graphiques puis Appliquer pour les remplacer.') 11 '#E9D8B8')) }
        if ($script:DataDirDiverges) { [void]$w.Children.Add((Txt 'Nebula et le launcher Nebula Engine officiel utilisent deux dossiers de données différents (réglages et sauvegardes séparés). Voir Outils > Dossier de données.' 11 '#E9D8B8')) }
        $warn.Child=$w; [void]$script:Stack.Children.Add($warn)
    }
}

function Section([string]$Title,[string]$Subtitle) {
    if ($script:UiTheme -eq 'ember') { return (Section-Ember $Title $Subtitle) }
    $s=New-Object System.Windows.Controls.StackPanel; $s.Margin=[System.Windows.Thickness]::new(0,4,0,6)
    [void]$s.Children.Add((Txt $Title 18 '#F0F5F9' 'SemiBold'))
    if ($Subtitle) { $sub = Txt $Subtitle 11 '#8C9BB0'; $sub.Margin=[System.Windows.Thickness]::new(0,2,0,4); [void]$s.Children.Add($sub) }
    return $s
}

# ---------------------------------------------------------------------------------------------------------
# Nebula 1.17.2 interface: chips, icon tiles, Ember headers and sections, preset cards, MFG-Unlocker panel,
# DLSS 5 panel and the compatibility card. Everything below reads the real controls and files; nothing here
# writes a setting by itself (the existing « Appliquer » still does, after its backup).
# ---------------------------------------------------------------------------------------------------------
function Get-UiColor([string]$Hex) {
    if ($script:UiStyle -notin @('hologramme','ember')) { $Hex = Convert-NebulaAccent $Hex }
    return [System.Windows.Media.Color]([System.Windows.Media.ColorConverter]::ConvertFromString($Hex))
}
function Get-UiTint([string]$Hex,[int]$Alpha) { $c = Get-UiColor $Hex; return [System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromArgb($Alpha,$c.R,$c.G,$c.B)) }

function Set-Chip($Chip,[string]$Text,[string]$Color) {
    if ($null -eq $Chip) { return }
    $Chip.Background = Get-UiTint $Color 40; $Chip.BorderBrush = Get-UiTint $Color 0
    $Chip.Child.Text = (ConvertTo-UiCase $Text); $Chip.Child.Foreground = [System.Windows.Media.SolidColorBrush]::new((Get-UiColor $Color))
}
function New-Chip([string]$Text,[string]$Color='#FDBA74',[double]$Size=9.5) {
    $Size = [Math]::Max(11.0,$Size)
    $b = New-Object System.Windows.Controls.Border
    $b.BorderThickness = [System.Windows.Thickness]::new(1); $b.CornerRadius = [System.Windows.CornerRadius]::new(10)
    $b.Padding = [System.Windows.Thickness]::new(9,3,9,3); $b.HorizontalAlignment = 'Left'; $b.VerticalAlignment = 'Center'
    $t = New-Object System.Windows.Controls.TextBlock; $t.FontSize = $Size; $t.FontWeight = [System.Windows.FontWeights]::Bold
    $t.FontFamily = [System.Windows.Media.FontFamily]::new('Segoe UI Variable Display, Segoe UI'); $t.TextTrimming = 'CharacterEllipsis'
    $b.Child = $t; Set-Chip $b $Text $Color
    return $b
}
function Get-UiAccent { if ($script:UiTheme -eq 'ember') { return '#FB923C' }; return (Convert-LauncherPalette '#A879FF') }
# A raised card: lit from above, darker underneath, with a thicker lower edge.
function New-CardFill([string]$Color,[int]$Top=58,[int]$Bottom=16) {
    if ($script:Liquid) { return [System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromArgb(34,214,190,255)) }
    if ($script:UiTheme -ne 'ember') { $flat = [System.Windows.Media.SolidColorBrush]::new((Get-Surface 38)); $flat.Freeze(); return $flat }
    $c = Get-UiColor $Color
    $mix = { param($k,$base) [byte][Math]::Min(255,$base + $k) }
    $b = New-Object System.Windows.Media.LinearGradientBrush; $b.StartPoint = [System.Windows.Point]::new(0.3,0); $b.EndPoint = [System.Windows.Point]::new(0.7,1)
    [void]$b.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromArgb(226,(& $mix ($c.R*$Top/255*0.62) 24),(& $mix ($c.G*$Top/255*0.62) 23),(& $mix ($c.B*$Top/255*0.62) 38)),0))
    [void]$b.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromArgb(230,(& $mix ($c.R*$Bottom/255*0.3) 14),(& $mix ($c.G*$Bottom/255*0.3) 14),(& $mix ($c.B*$Bottom/255*0.3) 25)),1))
    $b.Freeze(); return $b
}
function New-CardEdge([string]$Color,[int]$Strength=200) {
    $c = Get-UiColor $Color
    $b = New-Object System.Windows.Media.LinearGradientBrush; $b.StartPoint = [System.Windows.Point]::new(0,0); $b.EndPoint = [System.Windows.Point]::new(0,1)
    [void]$b.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromArgb($Strength,$c.R,$c.G,$c.B),0))
    [void]$b.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromArgb([int]($Strength/4),$c.R,$c.G,$c.B),0.6))
    [void]$b.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromArgb($Strength,[byte]($c.R*.55),[byte]($c.G*.55),[byte]($c.B*.55)),1))
    $b.Freeze(); return $b
}
function New-IconTile([string]$Code,[string]$Color='#FB923C',[double]$Box=34) {
    $b = New-Object System.Windows.Controls.Border; $b.Width = $Box; $b.Height = $Box
    $b.CornerRadius = [System.Windows.CornerRadius]::new(10); $b.BorderThickness = [System.Windows.Thickness]::new(0)
    $tc = Get-UiColor $Color; $fill = [System.Windows.Media.LinearGradientBrush]::new([System.Windows.Media.Color]::FromArgb(90,$tc.R,$tc.G,$tc.B),[System.Windows.Media.Color]::FromArgb(18,$tc.R,$tc.G,$tc.B),[System.Windows.Point]::new(0,0),[System.Windows.Point]::new(1,1))
    $fill.Freeze(); $b.Background = $fill; $b.BorderBrush = Get-UiTint $Color 110
    $t = New-Object System.Windows.Controls.TextBlock; $t.Text = [string][char][Convert]::ToInt32($Code,16)
    $t.FontFamily = [System.Windows.Media.FontFamily]::new('Segoe Fluent Icons, Segoe MDL2 Assets'); $t.FontSize = [Math]::Round($Box * 0.46)
    $t.Foreground = [System.Windows.Media.SolidColorBrush]::new((Get-UiColor $Color)); $t.HorizontalAlignment = 'Center'; $t.VerticalAlignment = 'Center'
    $b.Child = $t
    return $b
}

# Section titles get an icon by their first word(s); unknown titles keep a neutral layers icon.
$script:SectionIcons = [ordered]@{
    'RENDU'='E7F4'; 'FLUIDITÉ'='E945'; 'FLOUS'='E890'; 'RÉGLAGES INTERNES'='E9D9'; 'MOTEUR'='E713'; 'MFG'='E945'; 'DLSS 5'='E8B9'
    'COMPATIBILITÉ'='E9D9'; 'PROFILS'='E790'; 'SAUVEGARDE'='E74E'; 'POINTS'='E74E'; 'MODS'='EA86'; 'FICHIERS'='E8B7'; 'MONITEUR'='E9D9'
}
function Section-Ember([string]$Title,[string]$Subtitle) {
    $g = New-Object System.Windows.Controls.Grid; $g.Margin = [System.Windows.Thickness]::new(0,2,0,10)
    $c0 = New-Object System.Windows.Controls.ColumnDefinition; $c0.Width = [System.Windows.GridLength]::Auto
    $c1 = New-Object System.Windows.Controls.ColumnDefinition; $c1.Width = [System.Windows.GridLength]::new(1,[System.Windows.GridUnitType]::Star)
    [void]$g.ColumnDefinitions.Add($c0); [void]$g.ColumnDefinitions.Add($c1)
    $code = 'E81E'; foreach ($k in $script:SectionIcons.Keys) { if ($Title.ToUpperInvariant().StartsWith($k)) { $code = $script:SectionIcons[$k]; break } }
    $tile = New-IconTile $code; $tile.Margin = [System.Windows.Thickness]::new(0,1,12,0); $tile.VerticalAlignment = 'Top'
    [void]$g.Children.Add($tile)
    $s = New-Object System.Windows.Controls.StackPanel
    [void]$s.Children.Add((Txt $Title 15.5 '#FFF4E8' 'SemiBold'))
    if ($Subtitle) { $sub = Txt $Subtitle 10.5 '#A8968A'; $sub.Margin = [System.Windows.Thickness]::new(0,2,0,0); [void]$s.Children.Add($sub) }
    [System.Windows.Controls.Grid]::SetColumn($s,1); [void]$g.Children.Add($s)
    return $g
}

function Header-Ember([string]$Tag,[string]$Title,[string]$Description) {
    $s = New-Object System.Windows.Controls.StackPanel; $s.Margin = [System.Windows.Thickness]::new(0,2,0,18)
    $chip = New-Chip $Tag '#FDBA74' 9.5; [void]$s.Children.Add($chip)
    $titleText = Txt $Title 34 '#FFF7ED' 'SemiBold'; $titleText.Margin = [System.Windows.Thickness]::new(0,8,0,2)
    $warm = New-Object System.Windows.Media.LinearGradientBrush; $warm.StartPoint = [System.Windows.Point]::new(0,0); $warm.EndPoint = [System.Windows.Point]::new(1,0)
    [void]$warm.GradientStops.Add([System.Windows.Media.GradientStop]::new((Get-UiColor '#FFF7ED'),0))
    [void]$warm.GradientStops.Add([System.Windows.Media.GradientStop]::new((Get-UiColor '#FDBA74'),0.55))
    [void]$warm.GradientStops.Add([System.Windows.Media.GradientStop]::new((Get-UiColor '#F97316'),1))
    $warm.Freeze(); $titleText.Foreground = $warm
    [void]$s.Children.Add($titleText)
    $d = Txt $Description 12.5 '#BCA99A'; $d.MaxWidth = 980; $d.HorizontalAlignment = 'Left'; [void]$s.Children.Add($d)
    $line = New-Object System.Windows.Controls.Border; $line.Height = 2; $line.CornerRadius = [System.Windows.CornerRadius]::new(1); $line.Margin = [System.Windows.Thickness]::new(0,12,0,0)
    $lineBrush = New-Object System.Windows.Media.LinearGradientBrush; $lineBrush.StartPoint = [System.Windows.Point]::new(0,0); $lineBrush.EndPoint = [System.Windows.Point]::new(1,0)
    [void]$lineBrush.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromArgb(255,249,115,22),0))
    [void]$lineBrush.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromArgb(150,245,158,11),0.35))
    [void]$lineBrush.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromArgb(0,245,158,11),1))
    $lineBrush.Freeze(); $line.Background = $lineBrush
    # The accent line draws itself in once per page (one short animation, no timer).
    $grow = New-Object System.Windows.Media.ScaleTransform 0.0,1.0; $line.RenderTransformOrigin = [System.Windows.Point]::new(0,0.5); $line.RenderTransform = $grow
    $anim = New-Object System.Windows.Media.Animation.DoubleAnimation 0.0,1.0,([System.Windows.Duration]::new([TimeSpan]::FromMilliseconds(650)))
    $ease = New-Object System.Windows.Media.Animation.CubicEase; $ease.EasingMode = 'EaseOut'; $anim.EasingFunction = $ease
    $grow.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleXProperty,$anim)
    [void]$s.Children.Add($line)
    return $s
}

# A small tile: caption over a chip, used by the MFG, DLSS 5 and compatibility panels.
function New-StateTile([string]$Caption,[string]$Text,[string]$Color) {
    $b = New-Object System.Windows.Controls.Border; $b.CornerRadius = [System.Windows.CornerRadius]::new(10)
    $b.Background = [System.Windows.Media.SolidColorBrush]::new($(if ($script:UiTheme -eq 'ember') { [System.Windows.Media.Color]::FromArgb(210,24,18,14) } else { (Get-Surface 28) })); $b.BorderBrush = Get-UiTint (Get-UiAccent) $(if ($script:UiTheme -eq 'ember') { 60 } else { 0 })
    $b.BorderThickness = [System.Windows.Thickness]::new(1); $b.Padding = [System.Windows.Thickness]::new(11,9,11,10); $b.Margin = [System.Windows.Thickness]::new(0,0,8,8)
    $s = New-Object System.Windows.Controls.StackPanel
    $cap = Txt $Caption 9 '#A8968A' 'Bold'; $cap.Margin = [System.Windows.Thickness]::new(0,0,0,5); [void]$s.Children.Add($cap)
    $chip = New-Chip $Text $Color 10; [void]$s.Children.Add($chip)
    $b.Child = $s; $b.Tag = $chip
    return $b
}

function New-PresetCard([string]$Title,[string]$Desc,[string]$Meter,[scriptblock]$Click,[string]$Badge='',[string]$BadgeColor='#4ADE80') {
    $s = New-Object System.Windows.Controls.StackPanel
    if ($Badge) { $chip = New-Chip $Badge $BadgeColor 9; $chip.Margin = [System.Windows.Thickness]::new(0,0,0,7); [void]$s.Children.Add($chip) }
    [void]$s.Children.Add((Txt $Title 13.5 '#FFF4E8' 'SemiBold'))
    $d = Txt $Desc 10.5 '#BCA99A'; $d.Margin = [System.Windows.Thickness]::new(0,4,0,0); [void]$s.Children.Add($d)
    if ($Meter) { $m = Txt $Meter 9.5 (Get-UiAccent) 'Bold'; $m.Margin = [System.Windows.Thickness]::new(0,8,0,0); [void]$s.Children.Add($m) }
    $b = Button '' $Click
    $b.Content = $s; $b.Width = 229; $b.MinHeight = 118; $b.Padding = [System.Windows.Thickness]::new(14,12,14,12)
    $b.HorizontalContentAlignment = 'Stretch'; $b.VerticalContentAlignment = 'Top'; $b.Margin = [System.Windows.Thickness]::new(0,0,9,9)
    $edgeColor = $(if ($Badge) { $BadgeColor } else { Get-UiAccent })
    $b.Background = New-CardFill $edgeColor 44 10; $b.BorderBrush = $(if ($Badge) { Get-UiTint $edgeColor 130 } else { [System.Windows.Media.SolidColorBrush]::new((Get-Surface 52)) }); $b.BorderThickness = [System.Windows.Thickness]::new(1)
    Add-Tilt3D $b 2.5
    return $b
}

# Short visual confirmation that a click changed something: the target fades in from half opacity.
function Show-Pulse($Element) {
    if ($null -eq $Element) { return }
    $a = New-Object System.Windows.Media.Animation.DoubleAnimation 0.35,1.0,([System.Windows.Duration]::new([TimeSpan]::FromMilliseconds(380)))
    $Element.BeginAnimation([System.Windows.UIElement]::OpacityProperty,$a)
}

# ---------------------------------------------------------------- MFG-Unlocker -----------------------------
function Get-UiValue([string]$Key,[string]$Fallback) {
    if ($script:Controls.ContainsKey($Key) -and $script:Controls[$Key] -is [System.Windows.Controls.ComboBox]) { $v = [string](Get-ComboValue $script:Controls[$Key]); if ($v) { return $v } }
    return $Fallback
}
function Get-MfgUnlockerState {
    $hw = $script:HardwareProfile
    $comp = $script:VodkaComponents | Where-Object { $_.Id -eq 'MFG' } | Select-Object -First 1
    $file = 'absent'; try { $file = Get-RuntimeFileState (Join-Path $script:CoreRoot $comp.Path) $comp.Sha } catch { }
    $gen = Get-UiValue 'frame_generator' ([string]$script:Ini['frame_generator'])
    $fg = Get-UiValue 'frame_generation' ([string]$script:Ini['frame_generation'])
    $mult = Get-UiValue 'mfgMultiplier' ([string]$script:Config.launch.mfgMultiplier)
    $nr = Get-UiValue 'neural_rendering' ([string]$script:Ini['neural_rendering'])
    $on = if ($script:Controls.ContainsKey('useMfgUnlocker')) { [bool]$script:Controls.useMfgUnlocker.IsChecked } else { [bool]$script:Config.launch.useMfgUnlocker }
    if (-not $on) { $on = Test-MfgAuto; $mult = 'auto' }
    $genOk = $gen -eq 'dlss'; $fgOk = $fg -match '^[2-4]x$'
    $active = [bool]($on -and $hw.MfgUnlockerAvailable -and -not $hw.NativeMfg -and $genOk -and $fgOk -and $file -ne 'absent')
    $factor = if ($fgOk) { [int]$fg.Substring(0,1) } else { 1 }
    if ($active -and $mult -in @('5','6')) { $factor = [int]$mult }
    # Without the Unlocker, an RTX 40 stays at DLSS 2× (the launch check limits it) and an RTX 20/30 has no DLSS FG.
    if ($genOk -and -not $active -and -not $hw.NativeMfg) { if ($hw.IsRtx40) { $factor = [Math]::Min($factor,2) } else { $factor = 1 } }
    $conflict = [bool]($nr -eq 'on' -and -not $hw.IsRtx50 -and ($fgOk -or $active) -and -not ($genOk -and $factor -le 2 -and (Test-Dlss5WithFrameGen $fg $active)))
    return [pscustomobject]@{ File=$file; Gen=$gen; Fg=$fg; Mult=$mult; On=$on; GenOk=$genOk; FgOk=$fgOk; Active=$active; Factor=$factor; Conflict=$conflict }
}

function Set-MfgMode([int]$Factor) {
    $hw = $script:HardwareProfile
    if ($Factor -le 1) {
        if ($script:Controls.ContainsKey('frame_generation')) { Select-Combo $script:Controls.frame_generation 'off' }
        if ($script:Controls.ContainsKey('mfgMultiplier')) { Select-Combo $script:Controls.mfgMultiplier 'auto' }
    } else {
        $needsUnlocker = (-not $hw.NativeMfg) -and ($Factor -gt 2 -or -not ($hw.IsRtx40 -or $hw.IsRtx50))
        if ($needsUnlocker -and -not $hw.MfgUnlockerAvailable) { Message ('Frame Generation ' + $Factor + '× : il faut MFG-Unlocker (RTX 20/30/40 avec le fichier mfg\MFGUnlocker.dll de Nebula Engine) ou une RTX 50. Ce PC ne l''a pas.') 'MFG-Unlocker' 'Information'; return }
        if ($script:Controls.ContainsKey('frame_generator')) { Select-Combo $script:Controls.frame_generator 'dlss' }
        if ($Factor -le 4) {
            if ($script:Controls.ContainsKey('frame_generation')) { Select-Combo $script:Controls.frame_generation ($Factor.ToString() + 'x') }
            if ($script:Controls.ContainsKey('mfgMultiplier')) { Select-Combo $script:Controls.mfgMultiplier 'auto' }
        } else {
            # 5× / 6× exist only in MFG-Unlocker: the engine gets 2× and the Unlocker raises it (its JSON is written at « Appliquer »).
            if ($script:Controls.ContainsKey('frame_generation')) { Select-Combo $script:Controls.frame_generation '2x' }
            if ($script:Controls.ContainsKey('mfgMultiplier')) { Select-Combo $script:Controls.mfgMultiplier ([string]$Factor) }
        }
        if ($needsUnlocker -and $script:Controls.ContainsKey('useMfgUnlocker')) { $script:Controls.useMfgUnlocker.IsChecked = $true }
    }
    Update-VramGuard
    if ($script:Controls.ContainsKey('presetStatus')) { $script:Controls.presetStatus.Text = (Get-UiTranslation $($(if ($Factor -le 1) { 'Frame Generation coupée dans Nebula. Rien n''est écrit avant « Appliquer ».' } else { 'Frame Generation ' + $Factor + '× sélectionnée' + $(if ($Factor -gt 2 -and -not $hw.NativeMfg) { ' via MFG-Unlocker' } else { '' }) + '. Rien n''est écrit avant « Appliquer ».' }))) }
    if ($null -ne $script:MfgUi) { Show-Pulse $script:MfgUi.Big }
}

function Update-MfgPanel {
    if ($null -eq $script:MfgUi -or $script:CurrentPage -ne 'graphics') { return }
    $hw = $script:HardwareProfile; $s = Get-MfgUnlockerState; $ui = $script:MfgUi
    switch ($s.File) { 'vérifié' { Set-Chip $ui.File.Tag 'VÉRIFIÉ SHA-256' '#4ADE80' } 'autre version' { Set-Chip $ui.File.Tag 'AUTRE VERSION' '#FBBF24' } default { Set-Chip $ui.File.Tag 'ABSENT' '#F87171' } }
    if ($hw.NativeMfg) { Set-Chip $ui.Card.Tag 'RTX 50 : 3×/4× NATIFS' '#4ADE80' }
    elseif ($hw.MfgUnlockerAvailable) { Set-Chip $ui.Card.Tag $(if ($hw.IsRtx40) { 'RTX 40 COMPATIBLE' } elseif ($hw.IsRtx30) { 'RTX 30 COMPATIBLE' } else { 'RTX 20 COMPATIBLE' }) '#4ADE80' }
    else { Set-Chip $ui.Card.Tag 'NON COMPATIBLE' '#F87171' }
    if ($s.GenOk) { Set-Chip $ui.Gen.Tag 'DLSS' '#4ADE80' } else { Set-Chip $ui.Gen.Tag (([string]$s.Gen).ToUpperInvariant() + ' : PAS DE MFG') '#FBBF24' }
    if ($s.FgOk) { Set-Chip $ui.Fg.Tag ($s.Fg.Replace('x','×')) '#4ADE80' } else { Set-Chip $ui.Fg.Tag 'DÉSACTIVÉE' '#FBBF24' }
    if ($s.On) { Set-Chip $ui.Switch.Tag 'ACTIVÉ' '#4ADE80' } else { Set-Chip $ui.Switch.Tag 'DÉSACTIVÉ' '#FBBF24' }
    if ($s.Active) { Set-Chip $ui.Pill ('ACTIF AU PROCHAIN LANCEMENT  •  ' + $s.Factor + '×') '#4ADE80' }
    elseif ($hw.NativeMfg) { Set-Chip $ui.Pill 'PAS NÉCESSAIRE SUR RTX 50' '#FDBA74' }
    elseif ($hw.MfgUnlockerAvailable -and $s.File -ne 'absent') { Set-Chip $ui.Pill 'PRÊT  •  PAS UTILISÉ AVEC CES RÉGLAGES' '#FBBF24' }
    else { Set-Chip $ui.Pill 'INDISPONIBLE SUR CE PC' '#F87171' }
    $ui.Big.Text = $s.Factor.ToString() + '×'
    $ui.Explain.Text = (Get-UiTranslation $($(if ($s.Factor -gt 1) { '1 vraie image + ' + ($s.Factor - 1) + ' générée' + $(if ($s.Factor -gt 2) { 's' } else { '' }) + ' : jusqu''à ' + $s.Factor + ' fois plus d''images affichées. La réactivité suit les vraies images : garde au moins 30 vraies images par seconde, sinon le mouvement se dégrade.' } else { 'Pas de Frame Generation : chaque image affichée est une vraie image (latence la plus basse).' })))
    $ui.Warn.Text = (Get-UiTranslation $($(if ($s.Conflict) { 'DLSS 5 est activé avec la Frame Generation : sur RTX 20/30/40, Nebula Engine met DLSS 5 en pause au-dessus de 2× (sur RTX 40), car la carte peut planter. Mets 2× pour voir DLSS 5.' } else { '' })))
    $ui.Warn.Visibility = $(if ($s.Conflict) { 'Visible' } else { 'Collapsed' })
    foreach ($n in @($ui.Seg.Keys)) {
        $sel = ([int]$n -eq $s.Factor) -or ([int]$n -eq 1 -and $s.Factor -le 1)
        $ui.Seg[$n].BorderBrush = $(if ($sel) { Get-UiTint (Get-UiAccent) 255 } else { Get-UiTint (Get-UiAccent) 50 })
        $ui.Seg[$n].Background = $(if ($sel) { Get-UiTint (Get-UiAccent) $(if ($script:Liquid) { 130 } else { 70 }) } else { [System.Windows.Media.SolidColorBrush]::new($(if ($script:Liquid) { [System.Windows.Media.Color]::FromRgb(50,26,105) } else { [System.Windows.Media.Color]::FromArgb(200,28,20,15) })) })
    }
}

function New-MfgPanel {
    $hw = $script:HardwareProfile
    $p = Panel 20; $body = New-Object System.Windows.Controls.StackPanel
    $head = New-Object System.Windows.Controls.Grid
    $hc0 = New-Object System.Windows.Controls.ColumnDefinition; $hc0.Width = [System.Windows.GridLength]::new(1,[System.Windows.GridUnitType]::Star)
    $hc1 = New-Object System.Windows.Controls.ColumnDefinition; $hc1.Width = [System.Windows.GridLength]::Auto
    [void]$head.ColumnDefinitions.Add($hc0); [void]$head.ColumnDefinitions.Add($hc1)
    [void]$head.Children.Add((Section 'MFG-UNLOCKER  •  MULTI FRAME GENERATION' 'Module tiers (dashdogy/MFG-Unlocker) livré avec Nebula Engine : DLSS Frame Generation 3× à 6× sur RTX 20/30/40. Non officiel NVIDIA : plus d''images affichées, parfois plus d''artefacts.'))
    $pill = New-Chip '…' '#FBBF24' 11; $pill.Padding = [System.Windows.Thickness]::new(12,5,12,5); $pill.VerticalAlignment = 'Top'
    [System.Windows.Controls.Grid]::SetColumn($pill,1); [void]$head.Children.Add($pill)
    [void]$body.Children.Add($head)

    $tiles = New-Object System.Windows.Controls.Primitives.UniformGrid; $tiles.Columns = 5; $tiles.Margin = [System.Windows.Thickness]::new(0,4,0,6)
    $tFile = New-StateTile 'FICHIER MFGUNLOCKER.DLL' '…' '#FBBF24'; $tCard = New-StateTile 'CARTE GRAPHIQUE' '…' '#FBBF24'
    $tGen = New-StateTile 'GÉNÉRATEUR D''IMAGES' '…' '#FBBF24'; $tFg = New-StateTile 'FRAME GENERATION Nebula Engine' '…' '#FBBF24'; $tSw = New-StateTile 'MFG-UNLOCKER' '…' '#FBBF24'
    foreach ($t in @($tFile,$tCard,$tGen,$tFg,$tSw)) { [void]$tiles.Children.Add($t) }
    [void]$body.Children.Add($tiles)

    $mid = New-Object System.Windows.Controls.Grid; $mid.Margin = [System.Windows.Thickness]::new(0,2,0,8)
    $m0 = New-Object System.Windows.Controls.ColumnDefinition; $m0.Width = [System.Windows.GridLength]::new(120)
    $m1 = New-Object System.Windows.Controls.ColumnDefinition; $m1.Width = [System.Windows.GridLength]::new(1,[System.Windows.GridUnitType]::Star)
    [void]$mid.ColumnDefinitions.Add($m0); [void]$mid.ColumnDefinitions.Add($m1)
    $big = Txt '1×' 44 $(if ($script:Liquid) { '#FFFFFF' } else { Get-UiAccent }) 'Bold'; $big.VerticalAlignment = 'Center'
    $bigGlow = New-Object System.Windows.Media.Effects.DropShadowEffect; $bigGlow.Color = (Get-UiColor '#A879FF'); $bigGlow.BlurRadius = 18; $bigGlow.ShadowDepth = 0; $bigGlow.Opacity = 0.45; $big.Effect = $bigGlow
    [void]$mid.Children.Add($big)
    $right = New-Object System.Windows.Controls.StackPanel; $right.VerticalAlignment = 'Center'
    $explain = Txt '' 11.5 '#E9DCCF'; [void]$right.Children.Add($explain)
    $warn = Txt '' 11 '#F87171' 'SemiBold'; $warn.Margin = [System.Windows.Thickness]::new(0,6,0,0); [void]$right.Children.Add($warn)
    [System.Windows.Controls.Grid]::SetColumn($right,1); [void]$mid.Children.Add($right)
    [void]$body.Children.Add($mid)

    $segCap = Txt 'CHOISIR EN UN CLIC (règle générateur, Frame Generation et MFG-Unlocker ensemble)' 9.5 '#A8968A' 'Bold'; $segCap.Margin = [System.Windows.Thickness]::new(0,4,0,6); [void]$body.Children.Add($segCap)
    $seg = New-Object System.Windows.Controls.WrapPanel; $segButtons = [ordered]@{}
    foreach ($n in @(1,2,3,4,5,6)) {
        $label = if ($n -eq 1) { 'SANS FG' } else { [string]$n + '×' }
        $btn = Button $label ([scriptblock]::Create("Set-MfgMode $n")); $btn.MinWidth = $(if ($n -eq 1) { 96 } else { 64 })
        if ($n -gt 2 -and -not $hw.NativeMfg -and -not $hw.MfgUnlockerAvailable) { $btn.IsEnabled = $false }
        if ($n -gt 4 -and ($hw.NativeMfg -or -not $hw.MfgUnlockerAvailable)) { $btn.IsEnabled = $false }
        if ($n -ge 2 -and -not ($hw.IsNvidiaRtx -and $hw.HasStreamline)) { $btn.IsEnabled = $false }
        $segButtons[[string]$n] = $btn; [void]$seg.Children.Add($btn)
    }
    [void]$body.Children.Add($seg)

    $ctl = New-Object System.Windows.Controls.StackPanel; $ctl.Margin = [System.Windows.Thickness]::new(0,6,0,0)
    $toggle = ToggleRow 'useMfgUnlocker' 'Activer MFG-Unlocker au lancement' $(if ($hw.IsTarget3070Profile) { 'Activé en 2× pour le profil RTX 3070 si XeMFG est vérifié; les autres RTX 30 le gardent désactivé par défaut.' } else { 'Nebula Engine charge mfg\MFGUnlocker.dll avec Streamline. Nécessaire pour 3×/4× sur RTX 40 et pour toute DLSS Frame Generation sur RTX 20/30.' }) ([bool]$script:Config.launch.useMfgUnlocker)
    $toggle.Add_Click({ Update-VramGuard })
    if (-not $hw.MfgUnlockerAvailable) { $toggle.IsEnabled = $false }
    [void]$ctl.Children.Add($toggle)
    if ($hw.MfgUnlockerAvailable -and -not $hw.NativeMfg) {
        [void]$ctl.Children.Add((ComboRow 'mfgMultiplier' 'Multiplicateur MFG-Unlocker' 'Nebula Engine s''arrête à 4×; MFG-Unlocker va jusqu''à 6× (5 images générées pour 1 vraie). Demande « DLSS » comme générateur et une Frame Generation de 2× à 4×. Choisis-le avant de lancer : MFG-Unlocker ne garde pas un changement fait en pleine partie.' @(@('Comme la Frame Generation','auto'),@('5× — MFG-Unlocker','5'),@('6× — MFG-Unlocker','6'))))
    }
    $jsonPath = Join-Path $script:CoreRoot 'RTXMFG-Universal.json'
    $jsonText = 'Fichier RTXMFG-Universal.json du moteur : absent (Nebula le crée avec le multiplicateur choisi quand tu appliques les réglages).'
    if (Test-Path -LiteralPath $jsonPath) { try { $j = Get-Content -LiteralPath $jsonPath -Raw | ConvertFrom-Json; $jsonText = 'Fichier RTXMFG-Universal.json du moteur : mode ' + [string]$j.mode + ', multiplicateur ' + [string]$j.multiplier + '×. « Appliquer » le synchronise avec le choix du panneau.' } catch { $jsonText = 'Fichier RTXMFG-Universal.json du moteur illisible : vérifie-le avant de le modifier.' } }
    $jt = Txt $jsonText 10 '#8F8072'; $jt.Margin = [System.Windows.Thickness]::new(0,4,0,0); [void]$ctl.Children.Add($jt)
    [void]$body.Children.Add($ctl)

    $script:MfgUi = @{ Pill=$pill; File=$tFile; Card=$tCard; Gen=$tGen; Fg=$tFg; Switch=$tSw; Big=$big; Explain=$explain; Warn=$warn; Seg=$segButtons }
    $p.Child = $body
    return $p
}

# ---------------------------------------------------------------- DLSS 5 -----------------------------------
# The last game where DLSS 5 ran, read from the engine's own log lines (model size, GPU time, pause). Cached per log set.
function Get-Dlss5LastRun {
    $logs = @(Get-ChildItem -LiteralPath $script:LogPath -Filter 'vodka-*.stderr.log' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 8)
    if ($logs.Count -eq 0) { return $null }
    $key = $logs[0].FullName + '|' + $logs[0].Length
    if ($null -ne $script:Dlss5RunCache -and $script:Dlss5RunCache.Key -eq $key) { return $script:Dlss5RunCache.Value }
    $found = $null
    foreach ($f in $logs) {
        try {
            $made = Select-String -LiteralPath $f.FullName -Pattern 'neural rendering: feature made' -SimpleMatch -List
            if ($null -eq $made) { continue }
            $model = if ($made.Line -match 'model=(\d+x\d+)') { $Matches[1] } else { '?' }
            $times = @(Select-String -LiteralPath $f.FullName -Pattern 'gpu_eval_us=([0-9.]+)' | ForEach-Object { [double]$_.Matches[0].Groups[1].Value })
            $ms = if ($times.Count -gt 0) { ($times | Measure-Object -Average).Average / 1000.0 } else { $null }
            $stopped = $null -ne (Select-String -LiteralPath $f.FullName -Pattern 'neural rendering: paused for|neural rendering: off for the rest' -List)
            $found = [pscustomobject]@{ When=$f.CreationTime; Model=$model; GpuMs=$ms; Stopped=$stopped }
            break
        } catch { }
    }
    $script:Dlss5RunCache = @{ Key=$key; Value=$found }
    return $found
}

function Test-EngineFeature([string]$Variable) {
    $exe = [string]$script:Config.paths.larpExe
    if ([string]::IsNullOrWhiteSpace($exe) -or -not (Test-Path -LiteralPath $exe -PathType Leaf)) { return $false }
    $item = Get-Item -LiteralPath $exe; $key = $exe + '|' + $item.Length + '|' + $item.LastWriteTimeUtc.Ticks
    if ($null -eq $script:EngineTextCache -or $script:EngineTextCache.Key -ne $key) {
        $text = ''; try { $text = [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($exe)) } catch { }
        $script:EngineTextCache = @{ Key=$key; Text=$text }
    }
    return $script:EngineTextCache.Text.Contains($Variable)
}

function Test-EngineNrTuning {
    return ((Test-EngineFeature 'LARP_NR_LOCAL_TONE') -or (Test-EngineFeature 'neural_rendering_style'))
}

# Engine 0.9+ reads the look of DLSS 5 from settings.ini and no longer reads LARP_NR_LOCAL_TONE; its own default
# (« natural », local tone 0) is the most discreet one. These are the lines for each look of Nebula.
function Get-Dlss5LookLines([string]$Look) {
    switch ($Look) {
        'vivid'    { return [ordered]@{ neural_rendering_style='cinematic'; neural_rendering_strength='100%'; neural_rendering_detail='100%'; neural_rendering_local_tone='100%' } }
        'balanced' { return [ordered]@{ neural_rendering_style='standard'; neural_rendering_strength='100%'; neural_rendering_detail='100%'; neural_rendering_local_tone='50%' } }
        'discreet' { return [ordered]@{ neural_rendering_style='natural'; neural_rendering_strength='100%'; neural_rendering_detail='100%'; neural_rendering_local_tone='0%' } }
        default    { return [ordered]@{ neural_rendering_style='standard'; neural_rendering_strength='100%'; neural_rendering_detail='100%'; neural_rendering_local_tone='100%' } }
    }
}

# DLSS 5 with DLSS Frame Generation: on an RTX 40, engine 0.9+ keeps both at 2x when MFG-Unlocker is not loaded.
# 3x to 6x need MFG-Unlocker, and the engine then pauses DLSS 5 (known GPU hang): that guard is never bypassed.
# Nebula Engine 1.3 holds that guard with MFG-Unlocker loaded too: 2x and DLSS 5 run together, above 2x DLSS 5 waits.
function Test-EngineDlss5Guard { return (Test-EngineFeature 'DLSS 5 paused: this frame generation') }
# RTX 40: the verified MFG-Unlocker is loaded by itself, so that 3x and 4x work from the launcher and from F10.
function Test-MfgAuto {
    if (-not ($script:HardwareProfile.IsRtx40 -and $script:HardwareProfile.MfgUnlockerAvailable)) { return $false }
    $comp = $script:VodkaComponents | Where-Object { $_.Id -eq 'MFG' } | Select-Object -First 1
    try { return ((Get-RuntimeFileState (Join-Path $script:CoreRoot $comp.Path) $comp.Sha) -eq 'vérifié') } catch { return $false }
}
function Test-Dlss5WithFrameGen([string]$Factor,[bool]$Unlocker) {
    if ($script:HardwareProfile.IsRtx50) { return $true }
    $guard = Test-EngineDlss5Guard
    if ($Unlocker -and (-not $guard -or (Get-UiValue 'mfgMultiplier' ([string]$script:Config.launch.mfgMultiplier)) -in @('5','6'))) { return $false }
    if ($Factor -notmatch '^[2-4]x$') { return $true }
    return [bool]($Factor -eq '2x' -and $script:HardwareProfile.IsRtx40 -and ($guard -or (Test-EngineFeature 'neural_rendering_style')))
}

# DLSS 5 on a card of 8 GB or less. Logs of 2026-12-23 (RTX 4060): with the 100 % model the engine turned DLSS 5 off for lack
# of card memory within half a second, and the player saw nothing. Returns only what has to change, for the launch.
function Get-Dlss5Fit([hashtable]$Now,[int]$VramGb) {
    $change = [ordered]@{}
    if ([string]$Now.neural_rendering -ne 'on' -or $VramGb -le 0 -or $VramGb -gt 8) { return $change }
    if ([string]$Now.neural_rendering_scale -notin @('25%','50%','0.25','0.5')) { $change.neural_rendering_scale = '50%' }
    if ([string]$Now.neural_rendering_passes -in @('2x','3x')) { $change.neural_rendering_passes = '1x' }
    if ([string]$Now.neural_rendering_preset -in @('','auto','default')) { $change.neural_rendering_preset = 'B' }
    if ([string]$Now.texture_detail -in @('','full','default')) { $change.texture_detail = '1 level down' }
    return $change
}

# The engine loads NVIDIA's frame generation only at the start; without it F10 can only answer « Restart required ».
# Returns what to do with MFG-Unlocker for this launch: 'keep', 'drop' (DLSS 5 on an RTX 40: native 2x, both work) or
# 'load' (frame generation off: the unlocker is what makes the engine load the module anyway; RTX 40: 3x/4x need it).
# $Guarded: the engine pauses DLSS 5 above 2x by itself. $Fixed: MFG-Unlocker's own 5x/6x, which the engine cannot see.
function Get-FrameGenLoad([bool]$Dlss5,[string]$Factor,[string]$Generator,[bool]$Unlocker,[bool]$UnlockerFile,$Hardware,[bool]$Guarded=$false,[bool]$Fixed=$false) {
    if (-not $Hardware.IsNvidiaRtx -or $Hardware.IsRtx50 -or $Generator -ne 'dlss') { return 'keep' }
    if ($Dlss5 -and -not ($Guarded -and $Hardware.IsRtx40 -and -not ($Unlocker -and $Fixed))) { return $(if ($Hardware.IsRtx40 -and $Unlocker) { 'drop' } else { 'keep' }) }
    if (($Factor -eq 'off' -or $Hardware.IsRtx40) -and -not $Unlocker -and $UnlockerFile) { return 'load' }
    return 'keep'
}

function Set-Dlss5Scale([string]$Scale) {
    if (-not ($script:Controls.ContainsKey('neural_rendering') -and $script:Controls.neural_rendering.IsEnabled)) { Message (Get-NeuralRenderingState).Hint 'DLSS 5' 'Information'; return }
    Select-Combo $script:Controls.neural_rendering 'on'
    Select-Combo $script:Controls.neural_rendering_scale $Scale
    Update-VramGuard
    if ($script:Controls.ContainsKey('presetStatus')) { $script:Controls.presetStatus.Text = (Get-UiTranslation $('DLSS 5 activé avec le modèle à ' + $Scale.Replace('%',' %') + '. Rien n''est écrit avant « Appliquer ».')) }
    if ($null -ne $script:Dlss5Ui) { Show-Pulse $script:Dlss5Ui.State }
}

# « DLSS 5 visible » for 8 GB RTX cards: the trial profile (Frame Generation and MFG-Unlocker off, textures one
# level down, blurs off) with the model at 50 % instead of 25 %: 4× the pixels for the network, so its changes to
# light, materials and skin show more. Its cost at 50 % is not measured yet on this PC; the session report says.
function Apply-Dlss5VisibleProfile {
    if (-not ($script:Controls.ContainsKey('neural_rendering') -and $script:Controls.neural_rendering.IsEnabled)) { Apply-Dlss5TrialProfile; return }
    Apply-Dlss5TrialProfile
    Select-Combo $script:Controls.neural_rendering_scale '50%'
    # The model's local tone at NVIDIA's own value: the part of DLSS 5 that relights the picture (engine with LARP_NR_LOCAL_TONE).
    if ($script:Controls.ContainsKey('nrLook')) { Select-Combo $script:Controls.nrLook 'nvidia' }
    Update-VramGuard
    $w = [int]$script:HardwareProfile.DisplayWidth; $h = [int]$script:HardwareProfile.DisplayHeight
    $model = if ($w -gt 0) { ([int]($w / 2)).ToString() + '×' + ([int]($h / 2)).ToString() } else { 'moitié de la sortie' }
    $small = if ($w -gt 0) { ([int]($w / 4)).ToString() + '×' + ([int]($h / 4)).ToString() } else { 'un quart' }
    if ($script:Controls.ContainsKey('presetStatus')) { $script:Controls.presetStatus.Text = (Get-UiTranslation $('DLSS 5 visible sélectionné : modèle à 50 % (' + $model + ' au lieu de ' + $small + ' à 25 %), soit 4 fois plus de pixels pour le réseau, et rendu DLSS 5 « Visible » (ton local à la valeur NVIDIA) : l''effet sur l''éclairage, les matières et la peau se voit davantage. Frame Generation et MFG-Unlocker coupés (avec eux, Nebula Engine met DLSS 5 en pause sur RTX 40). Le coût à 50 % n''est pas encore mesuré sur ton PC : le rapport de session le donnera. Rien n''est écrit avant « Appliquer ».')) }
    if ($null -ne $script:Dlss5Ui) { Show-Pulse $script:Dlss5Ui.State }
}

# One click for the RTX 4060 family (8 GB): the game at 720p for 1440p, the DLSS 5 model at 50 %, the strongest look. Logs of an RTX 4060: this model with the game at 720p ran at about 37 real frames a second (median),
# against 19 with the full model. The engine still pauses DLSS 5 when the card runs out of memory.
function Apply-Rtx4060Profile {
    if (-not ($script:Controls.ContainsKey('neural_rendering') -and $script:Controls.neural_rendering.IsEnabled)) { Apply-Dlss5TrialProfile; return }
    Apply-Dlss5TrialProfile
    $set = { param($k,$v) if ($script:Controls.ContainsKey($k) -and $script:Controls[$k] -is [System.Windows.Controls.ComboBox] -and $script:Controls[$k].IsEnabled) { Select-Combo $script:Controls[$k] $v } }
    & $set 'upscaler_mode' 'performance'
    & $set 'neural_rendering_scale' '50%'
    & $set 'nrLook' 'vivid'
    $fgText = 'Frame Generation coupée'
    Update-VramGuard
    if ($script:Controls.ContainsKey('presetStatus')) { $script:Controls.presetStatus.Text = (Get-UiTranslation $('Mode RTX 4060 sélectionné : DLSS 5 à 50 % avec le rendu « Très visible », DLSS Performance, ' + $fgText + ', MFG-Unlocker coupé (avec 3× à 6×, le moteur met DLSS 5 en pause), textures 1 niveau en moins pour la mémoire vidéo, flous coupés. Rien n''est écrit avant « Appliquer ».')) }
    if ($null -ne $script:Dlss5Ui) { Show-Pulse $script:Dlss5Ui.State }
}

function Update-Dlss5Card {
    if ($null -eq $script:Dlss5Ui -or $script:CurrentPage -ne 'graphics') { return }
    $ui = $script:Dlss5Ui
    $on = (Get-UiValue 'neural_rendering' 'default') -eq 'on'
    $scale = Get-UiValue 'neural_rendering_scale' 'default'; if ($scale -eq 'default') { $scale = '100%' }
    if (-not $ui.Ready) { Set-Chip $ui.State.Tag 'NON DISPONIBLE' '#F87171' }
    elseif ($on) { Set-Chip $ui.State.Tag ('ACTIVÉ  •  MODÈLE ' + $scale.Replace('%',' %')) '#4ADE80' }
    else { Set-Chip $ui.State.Tag 'DÉSACTIVÉ' '#FBBF24' }
    foreach ($k in @($ui.Seg.Keys)) {
        $sel = $on -and $k -eq $scale
        $ui.Seg[$k].BorderBrush = $(if ($sel) { Get-UiTint (Get-UiAccent) 255 } else { Get-UiTint (Get-UiAccent) 50 })
        $ui.Seg[$k].Background = $(if ($sel) { Get-UiTint (Get-UiAccent) $(if ($script:Liquid) { 130 } else { 70 }) } else { [System.Windows.Media.SolidColorBrush]::new($(if ($script:Liquid) { [System.Windows.Media.Color]::FromRgb(50,26,105) } else { [System.Windows.Media.Color]::FromArgb(200,28,20,15) })) })
    }
    $fg = Get-UiValue 'frame_generation' ([string]$script:Ini['frame_generation'])
    $mfgOn = $script:Controls.ContainsKey('useMfgUnlocker') -and [bool]$script:Controls.useMfgUnlocker.IsChecked
    $clash = $on -and -not (Test-Dlss5WithFrameGen $fg $mfgOn)
    $ui.Warn.Text = (Get-UiTranslation $($(if ($clash) { 'Attention : Frame Generation ' + $(if ($mfgOn) { 'ou MFG-Unlocker ' } else { '' }) + 'activé en même temps. Sur RTX 20/30/40, Nebula Engine met alors DLSS 5 en pause : l''effet ne se verra pas. Sur RTX 40, 2× marche avec DLSS 5.' } else { '' })))
    $ui.Warn.Visibility = $(if ($clash) { 'Visible' } else { 'Collapsed' })
}

function New-Dlss5Panel {
    $hw = $script:HardwareProfile
    $nr = Get-NeuralRenderingState
    $p = Panel 20; $body = New-Object System.Windows.Controls.StackPanel
    $head = New-Object System.Windows.Controls.Grid
    $hc0 = New-Object System.Windows.Controls.ColumnDefinition; $hc0.Width = [System.Windows.GridLength]::new(1,[System.Windows.GridUnitType]::Star)
    $hc1 = New-Object System.Windows.Controls.ColumnDefinition; $hc1.Width = [System.Windows.GridLength]::Auto
    [void]$head.ColumnDefinitions.Add($hc0); [void]$head.ColumnDefinitions.Add($hc1)
    [void]$head.Children.Add((Section 'DLSS 5  •  NEURAL RENDERING' 'Le réseau neuronal de NVIDIA retouche l''image finale (éclairage, matières, peau). Expérimental dans Nebula Engine. Plus le modèle est grand, plus l''effet se voit, et plus il coûte.'))
    $state = New-StateTile 'SÉLECTION ACTUELLE' '…' '#FBBF24'; $state.Margin = [System.Windows.Thickness]::new(0)
    [System.Windows.Controls.Grid]::SetColumn($state,1); [void]$head.Children.Add($state)
    [void]$body.Children.Add($head)

    $info = New-Object System.Windows.Controls.WrapPanel; $info.Margin = [System.Windows.Thickness]::new(0,4,0,6)
    [void]$info.Children.Add((New-StateTile 'DISPONIBILITÉ' $(if ($nr.Ready) { if ($hw.IsRtx50) { 'PRÊT (MODÈLE SIGNÉ NVIDIA)' } else { 'PRÊT (OPENNR, VÉRIFIÉ SHA-256)' } } else { 'PAS PRÊT' }) $(if ($nr.Ready) { '#4ADE80' } else { '#F87171' })))
    $last = $null; try { $last = Get-Dlss5LastRun } catch { }
    if ($null -ne $last) {
        $lastText = $last.When.ToString('dd/MM HH:mm') + '  •  ' + $last.Model + $(if ($null -ne $last.GpuMs) { '  •  ' + $last.GpuMs.ToString('0.0',[Globalization.CultureInfo]::GetCultureInfo('fr-FR')) + ' ms GPU' } else { '' }) + $(if ($last.Stopped) { '  •  MIS EN PAUSE' } else { '  •  A TENU' })
        [void]$info.Children.Add((New-StateTile 'DERNIÈRE PARTIE AVEC DLSS 5 (JOURNAL Nebula Engine)' $lastText $(if ($last.Stopped) { '#FBBF24' } else { '#4ADE80' })))
    } else { [void]$info.Children.Add((New-StateTile 'DERNIÈRE PARTIE AVEC DLSS 5' 'AUCUNE DANS LES 8 DERNIERS JOURNAUX' '#A8968A')) }
    [void]$body.Children.Add($info)
    if (-not $nr.Ready) { $why = Txt $nr.Hint 10.5 '#BCA99A'; $why.Margin = [System.Windows.Thickness]::new(0,0,0,8); [void]$body.Children.Add($why) }

    $cap = Txt 'TAILLE DU MODÈLE (la sortie reste à la taille de l''écran)' 9.5 '#A8968A' 'Bold'; $cap.Margin = [System.Windows.Thickness]::new(0,4,0,6); [void]$body.Children.Add($cap)
    $seg = New-Object System.Windows.Controls.WrapPanel; $segButtons = [ordered]@{}
    $w = [int]$hw.DisplayWidth; $h = [int]$hw.DisplayHeight
    $small = ([int]$hw.VramGb -gt 0 -and [int]$hw.VramGb -le 8)
    foreach ($pair in @(@('25%',0.25,'le plus sûr'),@('50%',0.5,'effet bien visible'),@('75%',0.75,'très lourd'),@('100%',1.0,'le plus lourd'))) {
        $st = New-Object System.Windows.Controls.StackPanel
        [void]$st.Children.Add((Txt ($pair[0].Replace('%',' %')) 14 '#FFF4E8' 'SemiBold'))
        if ($w -gt 0) { [void]$st.Children.Add((Txt (([int]($w * $pair[1])).ToString() + '×' + ([int]($h * $pair[1])).ToString()) 9.5 '#BCA99A')) }
        $tagText = [string]$pair[2]; if ($small -and $pair[0] -in @('75%','100%')) { $tagText = 'déconseillé sur ' + [int]$hw.VramGb + ' Go' }
        [void]$st.Children.Add((Txt $tagText 9.5 '#FB923C' 'Bold'))
        $btn = Button '' ([scriptblock]::Create("Set-Dlss5Scale '" + $pair[0] + "'")); $btn.Content = $st; $btn.Width = 132; $btn.Padding = [System.Windows.Thickness]::new(12,9,12,9); $btn.HorizontalContentAlignment = 'Left'
        if (-not $nr.Ready) { $btn.IsEnabled = $false }
        $segButtons[$pair[0]] = $btn; [void]$seg.Children.Add($btn)
    }
    [void]$body.Children.Add($seg)
    if ($hw.IsNvidiaRtx -and $small) {
        $tip = Txt ('Sur ta ' + $hw.GpuName + ' (' + [int]$hw.VramGb + ' Go) : 25 % est le réglage qui a tenu dans tes parties; 50 % rend l''effet nettement plus visible (4 fois plus de pixels pour le réseau) pour un coût GPU plus élevé, à vérifier dans le rapport de session. 100 % a donné 6 à 9 vraies images par seconde en 1440p sur une RTX 4060.') 10.5 '#E9DCCF'
        $tip.Margin = [System.Windows.Thickness]::new(0,2,0,8); [void]$body.Children.Add($tip)
    }
    $engineTunes = Test-EngineNrTuning
    $lookHint = 'Force du « ton local » du modèle DLSS 5 : c''est elle qui retouche la lumière et les contrastes par zone. Nebula Engine Beta utilise 1, la valeur par défaut du kit NVIDIA (l''ancien moteur mettait 0, effet discret). Plus haut = effet DLSS 5 plus visible, image plus éloignée de l''étalonnage d''origine du jeu.'
    if (-not $engineTunes) { $lookHint = 'Le moteur utilisé ne lit pas encore ce réglage (il faut le moteur Nebula avec réglage DLSS 5) : il est enregistré mais sans effet pour l''instant. ' + $lookHint }
    [void]$body.Children.Add((ComboRow 'nrLook' 'Rendu DLSS 5' $lookHint @(@('Très visible (cinéma)','vivid'),@('Visible (valeur NVIDIA, par défaut)','nvidia'),@('Équilibré (ton local 0,5)','balanced'),@('Discret (ancien rendu)','discreet'))))
    $warn = Txt '' 11 '#F87171' 'SemiBold'; $warn.Margin = [System.Windows.Thickness]::new(0,0,0,8); [void]$body.Children.Add($warn)
    $actions = New-Object System.Windows.Controls.WrapPanel
    if ($hw.IsNvidiaRtx -and [int]$hw.VramGb -gt 0 -and [int]$hw.VramGb -lt 16) {
        [void]$actions.Children.Add((Button 'PROFIL DLSS 5 VISIBLE (MODÈLE 50 %)' { Apply-Dlss5VisibleProfile } $true))
        [void]$actions.Children.Add((Button 'PROFIL ESSAI DLSS 5 (MODÈLE 25 %)' { Apply-Dlss5TrialProfile }))
    }
    if ($hw.IsNvidiaRtx -and -not $nr.Ready -and $nr.Hint -like '*bouton ci-dessous*') {
        $pkg = if ($hw.IsRtx50) { 'dlss-nr' } else { 'dlss-nr-compat' }
        [void]$actions.Children.Add((Button 'INSTALLER DLSS 5 (NEURAL RENDERING)' ([scriptblock]::Create("Install-VodkaRuntime '$pkg'")) $true))
    }
    if ($actions.Children.Count -gt 0) { [void]$body.Children.Add($actions) }
    $script:Dlss5Ui = @{ State=$state; Seg=$segButtons; Warn=$warn; Ready=[bool]$nr.Ready }
    $p.Child = $body
    return $p
}

# ---------------------------------------------------------------- Compatibility ----------------------------
# What this PC can really use, from the detected card and the runtime files the engine has (SHA-256 checked).
function New-CompatibilityPanel {
    $hw = $script:HardwareProfile
    $comp = @{}; foreach ($c in $script:VodkaComponents) { $comp[$c.Id] = $c }
    $state = { param($id) if (-not $comp.ContainsKey($id)) { return 'absent' }; try { Get-RuntimeFileState (Join-Path $script:CoreRoot $comp[$id].Path) $comp[$id].Sha } catch { 'absent' } }
    $rows = New-Object System.Collections.Generic.List[object]
    $dlss = & $state 'DLSS'
    [void]$rows.Add(@('DLSS Super Resolution / DLAA', $(if ($hw.IsNvidiaRtx -and $dlss -ne 'absent') { 'ok' } elseif ($hw.IsNvidiaRtx) { 'partial' } else { 'no' }), $(if ($hw.IsNvidiaRtx -and $dlss -ne 'absent') { 'Compatible. Fichier ' + $dlss + '.' } elseif ($hw.IsNvidiaRtx) { 'Carte compatible, fichier nvngx_dlss.dll absent (Outils > runtimes).' } else { 'Demande une NVIDIA RTX.' })))
    $rr = & $state 'DLSSRR'
    [void]$rows.Add(@('DLSS Ray Reconstruction', $(if ($hw.IsNvidiaRtx -and $rr -ne 'absent') { 'ok' } elseif ($hw.IsNvidiaRtx) { 'partial' } else { 'no' }), $(if ($hw.IsNvidiaRtx -and $rr -ne 'absent') { 'Compatible. Coûte de la VRAM : déconseillé sur 8 Go.' } elseif ($hw.IsNvidiaRtx) { 'Carte compatible, nvngx_dlssd.dll absent.' } else { 'Demande une NVIDIA RTX.' })))
    $fg2 = if ($hw.HasStreamline -and ($hw.IsRtx40 -or $hw.IsRtx50)) { 'ok' } elseif ($hw.HasStreamline -and $hw.MfgUnlockerAvailable) { 'partial' } else { 'no' }
    [void]$rows.Add(@('DLSS Frame Generation 2×', $fg2, $(switch ($fg2) { 'ok' { 'Officiel NVIDIA sur ta carte.' } 'partial' { 'Via MFG-Unlocker (non officiel) sur RTX 20/30.' } default { 'Pas de DLSS Frame Generation ici (FSR / XeSS 2× possibles).' } })))
    $mfg = if ($hw.HasStreamline -and $hw.NativeMfg) { 'ok' } elseif ($hw.HasStreamline -and $hw.MfgUnlockerAvailable) { 'partial' } else { 'no' }
    [void]$rows.Add(@('Multi Frame Generation 3× / 4×', $mfg, $(switch ($mfg) { 'ok' { 'Natif sur RTX 50.' } 'partial' { 'Via MFG-Unlocker uniquement (tiers, non officiel NVIDIA).' } default { 'Indisponible sur ce PC.' } })))
    $m56 = if ($hw.HasStreamline -and $hw.MfgUnlockerAvailable -and -not $hw.NativeMfg) { 'partial' } else { 'no' }
    [void]$rows.Add(@('Frame Generation 5× / 6×', $m56, $(if ($m56 -eq 'partial') { 'MFG-Unlocker seulement. Beaucoup d''images générées : artefacts plus visibles.' } else { 'Indisponible sur ce PC.' })))
    $nr = Get-NeuralRenderingState
    [void]$rows.Add(@('DLSS 5 Neural Rendering', $(if ($nr.Ready -and $hw.IsRtx50) { 'ok' } elseif ($nr.Ready) { 'partial' } else { 'no' }), $(if ($nr.Ready -and $hw.IsRtx50) { 'Modèle signé NVIDIA. Expérimental.' } elseif ($nr.Ready) { 'Via le chargeur openNR de Nebula Engine (expérimental). Pas avec la Frame Generation.' } else { $nr.Hint })))
    [void]$rows.Add(@('NVIDIA Reflex', $(if ($hw.IsNvidiaRtx) { 'ok' } else { 'no' }), $(if ($hw.IsNvidiaRtx) { 'Compatible.' } else { 'Demande une NVIDIA RTX.' })))
    $fw = $null; try { $fw = Get-FrameWarpState } catch { }
    if ($null -ne $fw) { [void]$rows.Add(@('Reflex 2 Frame Warp', $(if ($fw.Ready) { 'partial' } else { 'no' }), $(if ($fw.Ready) { 'Prêt (expérimental dans Nebula Engine).' } else { [string]$fw.Hint }))) }
    $fsr = & $state 'FSR'; $xess = & $state 'XeSS'
    [void]$rows.Add(@('AMD FSR (upscaler et FG 2×)', $(if ($fsr -ne 'absent') { 'ok' } else { 'no' }), $(if ($fsr -ne 'absent') { 'Disponible sur toute carte.' } else { 'Fichier FSR absent (Outils > runtimes).' })))
    [void]$rows.Add(@('Intel XeSS (upscaler)', $(if ($xess -ne 'absent') { 'ok' } else { 'no' }), $(if ($xess -ne 'absent') { 'Disponible sur toute carte.' } else { 'Fichier XeSS absent (Outils > runtimes).' })))

    $p = Panel 20; $body = New-Object System.Windows.Controls.StackPanel
    [void]$body.Children.Add((Section 'COMPATIBILITÉ DE TA CONFIGURATION' ($hw.GpuName + '  •  ' + [string]$hw.VramGb + ' Go de VRAM  •  pilote ' + [string]$hw.DriverVersion + '  •  écran ' + [string]$hw.DisplayWidth + '×' + [string]$hw.DisplayHeight + '  •  ' + [string]$hw.CpuName + '. Calculé d''après ta carte et les fichiers que Nebula Engine a vraiment.')))
    $grid = New-Object System.Windows.Controls.Primitives.UniformGrid; $grid.Columns = 2
    foreach ($r in $rows) {
        $row = New-Object System.Windows.Controls.Grid; $row.Margin = [System.Windows.Thickness]::new(0,0,14,8)
        $a = New-Object System.Windows.Controls.ColumnDefinition; $a.Width = [System.Windows.GridLength]::Auto
        $b = New-Object System.Windows.Controls.ColumnDefinition; $b.Width = [System.Windows.GridLength]::new(1,[System.Windows.GridUnitType]::Star)
        [void]$row.ColumnDefinitions.Add($a); [void]$row.ColumnDefinitions.Add($b)
        $color = switch ($r[1]) { 'ok' { '#4ADE80' } 'partial' { '#FBBF24' } default { '#F87171' } }
        $code = switch ($r[1]) { 'ok' { 'E73E' } 'partial' { 'E7BA' } default { 'E711' } }
        $ic = New-IconTile $code $color 28; $ic.Margin = [System.Windows.Thickness]::new(0,1,10,0); $ic.VerticalAlignment = 'Top'; [void]$row.Children.Add($ic)
        $tx = New-Object System.Windows.Controls.StackPanel
        [void]$tx.Children.Add((Txt $r[0] 12 '#FFF4E8' 'SemiBold')); [void]$tx.Children.Add((Txt $r[2] 10 '#A8968A'))
        [System.Windows.Controls.Grid]::SetColumn($tx,1); [void]$row.Children.Add($tx)
        [void]$grid.Children.Add($row)
    }
    [void]$body.Children.Add($grid)
    $legend = Txt 'Vert : officiel et prêt.  Orange : possible via un module tiers ou expérimental.  Rouge : pas sur ce PC.' 9.5 '#8F8072'; $legend.Margin = [System.Windows.Thickness]::new(0,4,0,0); [void]$body.Children.Add($legend)
    $p.Child = $body
    return $p
}

# Ember on/off switch for every ToggleRow (still a CheckBox: IsChecked, Click and saving are unchanged).
function Get-EmberSwitchTemplate {
    if ($null -eq $script:EmberSwitchTemplate) {
        $x = @'
<ControlTemplate xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" TargetType="{x:Type CheckBox}">
  <Grid Background="Transparent">
    <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
    <ContentPresenter VerticalAlignment="Center" Margin="0,0,16,0"/>
    <Border x:Name="Track" Grid.Column="1" Width="46" Height="25" CornerRadius="12.5" Background="#2B211A" BorderBrush="#4D3B2E" BorderThickness="1" VerticalAlignment="Center">
      <Ellipse x:Name="Knob" Width="17" Height="17" Fill="#A8968A" HorizontalAlignment="Left" VerticalAlignment="Center" Margin="3,0,0,0">
        <Ellipse.RenderTransform><TranslateTransform x:Name="KnobShift" X="0"/></Ellipse.RenderTransform>
      </Ellipse>
    </Border>
  </Grid>
  <ControlTemplate.Triggers>
    <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Track" Property="BorderBrush" Value="#FB923C"/></Trigger>
    <Trigger Property="IsChecked" Value="True">
      <Trigger.EnterActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="KnobShift" Storyboard.TargetProperty="X" To="21" Duration="0:0:0.16"/></Storyboard></BeginStoryboard></Trigger.EnterActions>
      <Trigger.ExitActions><BeginStoryboard><Storyboard><DoubleAnimation Storyboard.TargetName="KnobShift" Storyboard.TargetProperty="X" To="0" Duration="0:0:0.16"/></Storyboard></BeginStoryboard></Trigger.ExitActions>
      <Setter TargetName="Track" Property="Background" Value="#F97316"/>
      <Setter TargetName="Track" Property="BorderBrush" Value="#FDBA74"/>
      <Setter TargetName="Knob" Property="Fill" Value="#1A0C02"/>
    </Trigger>
    <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.45"/></Trigger>
  </ControlTemplate.Triggers>
</ControlTemplate>
'@
        if ($script:UiTheme -ne 'ember') { foreach ($pair in @(@('#2B211A','#2A2A30'),@('#4D3B2E','#3A374B'),@('#A8968A','#A19FB0'),@('#FB923C','#8B6CFF'),@('#F97316','#8155F5'),@('#FDBA74','#9D7BFF'),@('#1A0C02','#FFFFFF'))) { $x = $x.Replace($pair[0],$pair[1]) } }
        $script:EmberSwitchTemplate = [System.Windows.Markup.XamlReader]::Parse($(if ($script:UiTheme -eq 'ember') { $x } else { Convert-ThemeXaml $x }))
    }
    return $script:EmberSwitchTemplate
}

function Page-Graphics {
    [void]$script:Stack.Children.Add((Header 'CONFIGURATION / PRÉSETS' 'Image & performances' ('Chaque option ci-dessous est lue par le moteur ' + $script:EngineName + ' ' + $script:VodkaVersion + '. Rien n''est écrit avant « Appliquer », et une copie de sécurité est faite à chaque fois.')))

    $script:SettingRows = New-Object 'System.Collections.Generic.List[object]'
    [void]$script:Stack.Children.Add((New-SettingTabs))
    # Status first: what the game really uses right now, and what it ignores.
    $invalid = Get-InvalidVodkaSettings
    $state=Panel 16; $stateBody=New-Object System.Windows.Controls.StackPanel
    if ($invalid.Count -gt 0) {
        $state.BorderBrush=Brush '#FF9D8F'
        [void]$stateBody.Children.Add((Txt 'VALEURS QUE Nebula Engine IGNORERAIT • CONVERTIES PAR NEBULA' 12 '#FFD18D' 'Bold'))
        [void]$stateBody.Children.Add((Txt ('Dans le fichier : ' + ($invalid -join ' • ')) 10 '#F3F6FA'))
        if ([string]$script:Ini.upscaler -and -not (Test-VodkaValue 'upscaler' ([string]$script:Ini.upscaler))) { [void]$stateBody.Children.Add((Txt ('Avant Nebula 1.3.8, le DLSS / FSR n''était donc pas actif. Maintenant Nebula lance le jeu avec l''équivalent valide, déjà sélectionné ci-dessous (' + [string](Get-LegacyConversion $script:Ini).Edits.upscaler + ') : « Appliquer » ou « Convertir » sur l''accueil l''écrit dans le fichier.') 10 '#FFD18D' 'SemiBold')) }
    } else {
        [void]$stateBody.Children.Add((Txt 'FICHIER DE RÉGLAGES VALIDE' 12 '#6FE0C8' 'Bold'))
        [void]$stateBody.Children.Add((Txt ('Toutes les valeurs du fichier sont acceptées par ' + $script:EngineName + ' ' + $script:VodkaVersion + '.') 10 '#B2BECE'))
    }
    [void]$stateBody.Children.Add((Txt ('Fichier lu par le jeu quand Nebula le lance : ' + $script:SettingsPath) 9 '#7F8DA2'))
    if ($script:DataDirDiverges) { [void]$stateBody.Children.Add((Txt ('Attention : le launcher Nebula Engine officiel utilise un autre dossier (' + $script:VodkaLauncherDataDir + '). Voir Outils > Dossier de données.') 10 '#FFD18D' 'SemiBold')) }
    $state.Child=$stateBody; [void]$script:Stack.Children.Add($state); Set-PartTab 'avance'

    $profileBar=New-Object System.Windows.Controls.WrapPanel
    $profileTitle=Txt 'PROFILS ENREGISTRÉS' 10 '#A6B7C7' 'Bold'; $profileTitle.VerticalAlignment='Center'; [void]$profileBar.Children.Add($profileTitle)
    $profileCombo=New-Object System.Windows.Controls.ComboBox; $profileCombo.Width=250; $profileCombo.Height=34; $profileCombo.Margin=[System.Windows.Thickness]::new(14,0,8,0); $profileCombo.VerticalAlignment='Center'; $profileBar.Margin=[System.Windows.Thickness]::new(0,0,0,16)
    $profileCombo.Background=Brush '#0B1421'; $profileCombo.Foreground=Brush '#E8F0F7'; $profileCombo.BorderBrush=Brush '#34485C'
    $profileCombo = Set-DarkCombo $profileCombo
    $none=New-Object System.Windows.Controls.ComboBoxItem; $none.Content=(Get-UiTranslation $('Choisir un profil')); $none.Tag=''; $none=Style-ComboItem $none; [void]$profileCombo.Items.Add($none)
    if(Test-Path $script:ProfilePath) { try { foreach($p in @(Get-Content $script:ProfilePath -Raw | ConvertFrom-Json)) { $it=New-Object System.Windows.Controls.ComboBoxItem; $it.Content=$p.name; $it.Tag=$p; $it=Style-ComboItem $it; [void]$profileCombo.Items.Add($it) } } catch {} }
    $profileCombo.SelectedIndex=0
    $profileCombo.Add_SelectionChanged(({ if($null -ne $profileCombo.SelectedItem -and $profileCombo.SelectedItem.Tag -isnot [string]) { foreach($prop in $profileCombo.SelectedItem.Tag.values.PSObject.Properties) { $name=$prop.Name; if($name -eq 'ray_tracing'){continue}; if($script:Controls.ContainsKey($name)) { if($script:Controls[$name] -is [System.Windows.Controls.ComboBox]) { Select-Combo $script:Controls[$name] ([string]$prop.Value) } elseif($script:Controls[$name] -is [System.Windows.Controls.CheckBox]) { $script:Controls[$name].IsChecked=[bool]$prop.Value } } }; Update-VramGuard } }).GetNewClosure())
    $script:Controls['profile']=$profileCombo
    [void]$profileBar.Children.Add($profileCombo); [void]$profileBar.Children.Add((Button 'ENREGISTRER CE PROFIL' { Save-Profile }))
    [void]$script:Stack.Children.Add($profileBar); Set-PartTab 'modes'

    $script:ConsoleExtras=@{}; [void]$script:Stack.Children.Add((New-ConsoleStylePanel)); Set-PartTab 'modes'

    $quickPresets=Panel 14; $quickBody=New-Object System.Windows.Controls.StackPanel
    [void]$quickBody.Children.Add((Section 'PROFILS ADAPTÉS À TON PC' 'Un clic règle les contrôles ci-dessous; rien n''est écrit avant « Appliquer ».'))
    [void]$quickBody.Children.Add((Txt ('Calculés pour ' + $script:HardwareProfile.GpuName + ' (' + [string]$script:HardwareProfile.VramGb + ' Go) et un écran ' + [string]$script:HardwareProfile.DisplayWidth + '×' + [string]$script:HardwareProfile.DisplayHeight + '. Sortie à la taille de l''écran + ' + (Get-UpscalerWord) + ' : plus net qu''une sortie 1080p étirée. Tous coupent flou de mouvement, profondeur de champ et mirage.') 10 '#A8B7C6'))
    $hwP = $script:HardwareProfile; $vramP = [int]$hwP.VramGb
    $upName = Get-UpscalerWord
    $smallP = ($vramP -gt 0 -and $vramP -le 8)
    $quickButtons=New-Object System.Windows.Controls.WrapPanel; $quickButtons.Margin=[System.Windows.Thickness]::new(0,10,0,0)
    [void]$quickButtons.Children.Add((New-PresetCard 'ÉCONOMIE' 'Le plus de FPS : upscaler plus agressif, textures et reflets baissés, distance de dessin 80 %, foule et trafic 65 %.' 'FPS ▲▲▲   IMAGE ▲' { Apply-GraphicsPreset 'Économie' }))
    [void]$quickButtons.Children.Add((New-PresetCard 'PERFORMANCES' 'Reflets bas, distance 80 %, foule 75 %, DLSS ou FSR selon ta carte.' 'FPS ▲▲▲   IMAGE ▲▲' { Apply-GraphicsPreset 'Performances' }))
    [void]$quickButtons.Children.Add((New-PresetCard 'ÉQUILIBRÉ' ($upName + ' Qualité, distance 90 %, foule 85 %, sans flous.' + $(if ($smallP) { ' Textures un niveau plus bas pour ' + $vramP + ' Go.' } else { '' })) 'FPS ▲▲   IMAGE ▲▲' { Apply-GraphicsPreset 'Équilibré' } $(if (-not ($hwP.IsNvidiaRtx -and $smallP)) { 'RECOMMANDÉ POUR TA CARTE' } else { '' })))
    [void]$quickButtons.Children.Add((New-PresetCard 'QUALITÉ' ('Reflets hauts, distance, foule et trafic à 100 %, textures filtrées en 16×.' + $(if ($smallP) { '' } else { ' Ray Reconstruction sur RTX.' })) 'FPS ▲▲   IMAGE ▲▲▲' { Apply-GraphicsPreset 'Qualité' }))
    [void]$quickButtons.Children.Add((New-PresetCard 'QUALITÉ MAX' ('Le plus beau que ta carte tient' + $(if ($smallP) { $(if ($hwP.IsNvidiaRtx) { ' : DLSS Qualité, Ray Reconstruction sur RTX.' } else { ' : ' + $upName + ' Qualité, reflets hauts.' }) } else { $(if ($hwP.IsNvidiaRtx) { ' : rendu natif (DLAA), reflets ultra, Ray Reconstruction sur RTX.' } else { ' : rendu en pleine résolution, reflets ultra.' }) })) 'FPS ▲   IMAGE ▲▲▲▲' { Apply-GraphicsPreset 'Qualité maximale' }))
    [void]$quickButtons.Children.Add((New-PresetCard 'PLUS DE FPS' 'Garde ton mode et ta netteté : baisse seulement ce qui se voit le moins (foule, trafic, brume, objets très loin). Un deuxième clic remet tout.' 'FPS ▲   IMAGE =' { Switch-LightBoost } 'NOUVEAU' '#4ADE80'))
    [void]$quickBody.Children.Add($quickButtons)
    $specialCap = Txt 'PROFILS SPÉCIAUX' 10 '#A8968A' 'Bold'; $specialCap.Margin=[System.Windows.Thickness]::new(0,6,0,8); [void]$quickBody.Children.Add($specialCap)
    $quickButtons=New-Object System.Windows.Controls.WrapPanel
    if ($hwP.IsNvidiaRtx -and $smallP) { [void]$quickButtons.Children.Add((New-PresetCard ('NET + FLUIDE ' + $vramP + ' GO') 'DLSS Qualité, netteté RCAS, Reflex activé, réserve VRAM de 1 Go, Frame Generation limitée à 2×, sans DLSS 5 ni Ray Reconstruction.' 'FPS ▲▲   IMAGE ▲▲▲' { Apply-SharpFluidProfile } 'RECOMMANDÉ POUR TA CARTE')) }
    if ([string]$hwP.GpuName -match '(?i)RTX\s*4060') { [void]$quickButtons.Children.Add((New-PresetCard 'MODE RTX 4060' 'DLSS 5 bien visible à 50 %, DLSS Performance et Frame Generation NVIDIA 2× ensemble, réglés pour 8 Go.' 'DLSS 5 ▲▲▲   FLUIDITÉ ▲▲' { Apply-Rtx4060Profile } 'NOUVEAU' '#78E0D3')) }
    if ($hwP.IsNvidiaRtx -and $vramP -gt 0 -and $vramP -lt 16) { [void]$quickButtons.Children.Add((New-PresetCard 'DLSS 5 VISIBLE (50 %)' 'Le vrai DLSS 5 de Nebula Engine avec un modèle de 4 fois plus de pixels que l''essai à 25 %. Frame Generation et MFG-Unlocker coupés.' 'EFFET ▲▲▲   FPS ▼' { Apply-Dlss5VisibleProfile } 'NOUVEAU' '#FB923C')) }
    if ($hwP.IsNvidiaRtx -and $vramP -gt 0 -and $vramP -lt 16) { [void]$quickButtons.Children.Add((New-PresetCard ('ESSAI DLSS 5 (25 %)') 'DLSS 5 avec le plus petit modèle : effet léger, le réglage qui a tenu sur 8 Go.' 'EFFET ▲   FPS ▼' { Apply-Dlss5TrialProfile })) }
    if ($hwP.IsNvidiaRtx) { [void]$quickButtons.Children.Add((New-PresetCard 'DLSS 5 + FPS' 'Un clic : installe DLSS 5 s''il manque puis règle tout. Sous 16 Go, Nebula te propose une image nette sans DLSS 5.' 'AUTOMATIQUE' { Start-Dlss5Graphics })) }
    if (Get-LastDlss5Backup) { [void]$quickButtons.Children.Add((New-PresetCard 'REVENIR À MES RÉGLAGES D''AVANT' 'Remet les réglages copiés avant DLSS 5.' '' { Restore-BeforeDlss5 })) }
    [void]$quickButtons.Children.Add((New-PresetCard 'IMAGE NETTE' 'Coupe flou de mouvement, profondeur de champ, mirage de chaleur et vignettes; netteté RCAS et textures nettes sous DLSS.' 'NETTETÉ ▲▲▲' { Apply-SharpImage }))
    if ($smallP) { [void]$quickButtons.Children.Add((New-PresetCard ('GARDE-FOU ' + $vramP + ' GO') 'Textures un niveau plus bas, sortie limitée à ton écran, sans Ray Reconstruction ni DLSS 5, réserve VRAM de 1 Go.' 'VRAM ▼▼' { Apply-SmallVramGuard })) }
    [void]$quickBody.Children.Add($quickButtons)
    $script:Controls['presetStatus']=Txt 'Les profils changent seulement les contrôles ci-dessous. « Appliquer » écrit les fichiers après une copie de sécurité.' 10 '#91A5B8'
    [void]$quickBody.Children.Add($script:Controls['presetStatus'])
    $quickPresets.Child=$quickBody; [void]$script:Stack.Children.Add($quickPresets); Set-PartTab 'modes'
    [void]$script:Stack.Children.Add((New-CompatibilityPanel)); Set-PartTab 'avance'

    $memoryCard=Panel 14; $memoryBody=New-Object System.Windows.Controls.StackPanel
    [void]$memoryBody.Children.Add((Txt 'GARDE-FOU VRAM • ESTIMATION EN DIRECT' 12 '#60DFCE' 'Bold'))
    $script:Controls['vramFitText']=Txt '' 13 '#F0F5F9' 'SemiBold'
    [void]$memoryBody.Children.Add($script:Controls['vramFitText'])
    $fitTrack=New-Object System.Windows.Controls.Grid; $fitTrack.Height=12; $fitTrack.Margin=[System.Windows.Thickness]::new(0,7,0,6)
    $script:Controls['vramFitBar']=New-Object System.Windows.Controls.Grid
    $script:Controls['vramFitMark']=New-Object System.Windows.Controls.Grid; $script:Controls['vramFitMark'].Margin=[System.Windows.Thickness]::new(0,-2,0,-2)
    [void]$fitTrack.Children.Add($script:Controls['vramFitBar']); [void]$fitTrack.Children.Add($script:Controls['vramFitMark'])
    [void]$memoryBody.Children.Add($fitTrack)
    $script:Controls['vramFitLegend']=Txt '' 10 '#A8B7C6'
    [void]$memoryBody.Children.Add($script:Controls['vramFitLegend'])
    $script:Controls['vramFitHint']=Txt '' 10 '#D0D9E5'
    [void]$memoryBody.Children.Add($script:Controls['vramFitHint'])
    $fitButtons=New-Object System.Windows.Controls.WrapPanel; $fitButtons.Margin=[System.Windows.Thickness]::new(0,6,0,4)
    $script:Controls['vramFitTrim']=Button 'AJUSTER POUR TENIR EN VRAM' { Invoke-VramTrim } $true
    $script:Controls['vramFitUndo']=Button 'ANNULER L''AJUSTEMENT' { Undo-VramTrim }
    [void]$fitButtons.Children.Add($script:Controls['vramFitTrim']); [void]$fitButtons.Children.Add($script:Controls['vramFitUndo'])
    [void]$memoryBody.Children.Add($fitButtons)
    [void]$memoryBody.Children.Add((Txt ('Estimation du launcher ' + $script:EngineName + ' ' + $script:VodkaVersion + ' : chaque réglage lourd coûte un nombre fixe de Go (base console, taille de sortie, Ray Reconstruction, DLSS 5, Frame Generation, Frame Warp, mode DLSS), comparé à 88 % de la mémoire de la carte. Le détail par facteur suit.') 10 '#8596A8'))
    $script:Controls['vramGuardText']=Txt '' 12 '#F0F5F9' 'SemiBold'
    $script:Controls['vramGuardNotes']=Txt '' 10 '#B2BECE'
    [void]$memoryBody.Children.Add($script:Controls['vramGuardText'])
    [void]$memoryBody.Children.Add($script:Controls['vramGuardNotes'])
    [void]$memoryBody.Children.Add((Txt 'Comment c''est calculé : Nebula additionne les facteurs lourds choisis (taille de sortie, DLAA, ray tracing matériel, textures complètes, Frame Generation, Ray Reconstruction, reflets ultra) et les compare à la VRAM détectée. C''est une estimation, pas une mesure : Nebula Engine n''a pas de plafond VRAM et Nebula ne promet aucune économie chiffrée. La mesure réelle est dans le panneau F9 en jeu (et le panneau Zenix sur Insert).' 9 '#8294A7'))
    $memoryCard.Child=$memoryBody; [void]$script:Stack.Children.Add($memoryCard); Set-PartTab 'image'

    $grid=New-Object System.Windows.Controls.Grid; $c1=New-Object System.Windows.Controls.ColumnDefinition; $c2=New-Object System.Windows.Controls.ColumnDefinition; $c1.Width=[System.Windows.GridLength]::new(1,[System.Windows.GridUnitType]::Star); $c2.Width=$c1.Width; [void]$grid.ColumnDefinitions.Add($c1); [void]$grid.ColumnDefinitions.Add($c2)
    $left=Panel 20; $l=New-Object System.Windows.Controls.StackPanel
    $screen=New-Object System.Windows.Controls.StackPanel; $screen.Margin=[System.Windows.Thickness]::new(0,18,0,0); [void]$screen.Children.Add((Section 'ÉCRAN ET HDR' 'Fenêtre, luminosité HDR et champ de vision.'))
    [void]$l.Children.Add((Section 'RENDU / NETTETÉ' 'Taille de sortie, upscaler et modèle DLSS.'))
    [void]$l.Children.Add((ComboRow 'console' 'Profil console' ('Profil actuellement enregistré : ' + [string]$script:Config.launch.console + '. Series S est la référence testée par Nebula Engine.') @(@('Series S','series-s'),@('Series X','series-x'))))
    [void]$l.Children.Add((ComboRow 'resolution' 'Résolution de sortie' 'Avec Ultrawide activé, Nebula Engine utilise la taille de l''écran. Une sortie plus grande que l''écran coûte sans rendre l''image plus nette.' @(@('Auto / Default','default'),@('1080p  •  1920×1080','1920x1080'),@('1440p  •  2560×1440','2560x1440'),@('UW 1440p  •  3440×1440','3440x1440'),@('4K  •  3840×2160','3840x2160'))))
    $upscalerOptions = New-Object 'System.Collections.Generic.List[object]'
    if ($script:HardwareProfile.IsNvidiaRtx -and $script:HardwareProfile.HasDlss) { [void]$upscalerOptions.Add(@('DLSS','dlss')) }
    if ($script:HardwareProfile.HasFsr) { [void]$upscalerOptions.Add(@('FSR','fsr')) }
    if (Test-Path -LiteralPath (Join-Path $script:CoreRoot 'xess\libxess.dll')) { [void]$upscalerOptions.Add(@('XeSS','xess')) }
    [void]$upscalerOptions.Add(@('Upscaler du jeu (TAAU)','off'))
    [void]$upscalerOptions.Add(@('Défaut du fichier','default'))
    [void]$l.Children.Add((ComboRow 'upscaler' 'Upscaler' ('Conseillé ici : ' + [string]$script:HardwareProfile.PreferredUpscaler + '. Le DLSS donne une image plus stable et plus nette que l''upscaler du jeu à coût égal.') $upscalerOptions.ToArray()))
    $upscalerModeOptions = New-Object 'System.Collections.Generic.List[object]'
    if ($script:HardwareProfile.IsNvidiaRtx -and $script:HardwareProfile.HasDlss) { [void]$upscalerModeOptions.Add(@('Native / DLAA (×1.00)','native')) }
    elseif (-not $script:HardwareProfile.IsNvidiaRtx) { [void]$upscalerModeOptions.Add(@('Native (×1.00)','native')) }
    foreach($pair in @(@('Ultra Quality (×0.77)','ultra quality'),@('Quality (×0.67)','quality'),@('Balanced (×0.58)','balanced'),@('Performance (×0.50)','performance'),@('Ultra Performance (×0.33)','ultra performance'),@('Défaut','default'))) { [void]$upscalerModeOptions.Add($pair) }
    [void]$l.Children.Add((ComboRow 'upscaler_mode' 'Mode DLSS / FSR' 'Facteur de rendu interne par côté (valeurs du moteur Nebula Engine). Quality = le meilleur compromis netteté / FPS sur 8 Go en 1440p. À choisir ici, avant de jouer : changé en pleine partie avec F10, il garde environ 700 Mo de mémoire vidéo occupés jusqu''au redémarrage du jeu (mesuré sur RTX 4060).' $upscalerModeOptions.ToArray()))
    $dlssModels=@(@('Auto / moteur','default'),@('M — transformer récent','M'),@('L — transformer, ultra perf.','L'),@('K — transformer, plus léger','K'),@('J','J'))
    if (-not (Test-EngineFeature 'LARP_PRESENT_GATE')) { $dlssModels += @(@('E — CNN','E'),@('D — CNN','D'),@('C — CNN','C'),@('B — CNN','B'),@('A — CNN','A')) }
    [void]$l.Children.Add((ComboRow 'dlssPreset' 'DLSS — modèle' 'Modèles du SDK DLSS 310.x installé. M et L (transformer 2e génération) sont les plus nets; RTX 40/50 les exécutent en FP8. K est plus léger sur RTX 20/30.' $dlssModels))
    if (-not $script:HardwareProfile.IsNvidiaRtx) { $script:Controls['dlssPreset'].IsEnabled = $false }
    [void]$l.Children.Add((ComboRow 'upscaler_sharpening' 'Netteté après upscaling' 'AMD RCAS/CAS sous DLSS, RCAS sous FSR. 0.3 retire le léger voile du DLSS sans halos.' @(@('Défaut','default'),@('Off','off'),@('0.1','0.1'),@('0.2','0.2'),@('0.3','0.3'),@('0.4','0.4'),@('0.5','0.5'),@('0.6','0.6'),@('0.8','0.8'),@('1.0','1'))))
    [void]$l.Children.Add((ComboRow 'upscaler_sharpener' 'Filtre de netteté DLSS' 'RCAS : anti-halo et débruitage (conseillé). CAS : micro-contraste plus marqué. NIS : filtre de NVIDIA.' @(@('Défaut (RCAS)','default'),@('RCAS','rcas'),@('CAS','cas'),@('NIS (NVIDIA)','nis'))))
    [void]$l.Children.Add((ComboRow 'mipBias' 'Netteté des textures sous DLSS / FSR' 'LARP_MIP_BIAS de Nebula Engine. Auto applique la formule NVIDIA log2(rendu/sortie) − 1 : les textures restent aussi fines qu''en natif malgré le rendu interne réduit. Auto doux : log2(rendu/sortie). Sans upscaler, aucun effet. Peut ajouter un léger scintillement sur les grilles fines.' @(@('Défaut Nebula Engine','default'),@('Auto — formule NVIDIA (plus net)','auto'),@('Auto doux','auto-soft'),@('Désactivé (0)','0'))))
    if (Test-EngineFeature 'LARP_SMALL_CARD_AHEAD') { [void]$l.Children.Add((ComboRow 'groundSharp' 'Sol et objets plus nets sous DLSS / FSR' 'Sous DLSS ou FSR, certaines textures du sol et des objets restent plus douces que les autres : ce réglage les affine aussi. Choisis le niveau de ton mode DLSS / FSR. Attention : tous les shaders sont préparés une nouvelle fois à chaque changement de ce réglage. Peut ajouter un léger scintillement.' @(@('Désactivé (par défaut)','off'),@('Pour Quality','-0.5'),@('Pour Balanced','-0.75'),@('Pour Performance','-1')))) }
    if (Test-EngineFeature 'LARP_SMALL_CARD_AHEAD') { [void]$l.Children.Add((ComboRow 'shaderMath' 'Calculs des shaders (classique)' 'Exacts : les calculs d''image suivent ceux de la console au plus près, sans les raccourcis prévus pour NVIDIA et Intel. Les Radeon sont déjà en exact, sauf certaines RX 9000. Coûte des images par seconde : environ 11 % mesurés sur RTX 4060 avec un ancien moteur. Attention : tous les shaders sont préparés une nouvelle fois à chaque changement de ce réglage. « Shaders d''origine » n''utilise en plus aucun shader réécrit par le moteur : encore plus lent. Nouveau, pas encore essayé en jeu avec ce moteur.' @(@('Rapides (par défaut)','fast'),@('Exacts, comme la console','exact'),@('Exacts + shaders d''origine du jeu','pure')))) }
    $afHint = 'Rend nets les sols, routes et murs vus de biais (au loin) : le moteur passe à 16× les filtres de textures répétées du jeu. Les ombres, filtres « pixel » et shaders de remplacement gardent les leurs. Coût en FPS très faible sur les cartes récentes. À la première partie en 16×, les pipelines concernés sont recompilés une fois (quelques saccades), puis gardés en cache. Repris d''une proposition open source (#4136) non encore intégrée au moteur d''origine.'
    if (-not (Test-EngineFeature 'LARP_ANISOTROPY')) { $afHint = 'Le moteur utilisé ne lit pas encore ce réglage (il faut le moteur Nebula avec filtrage 16×) : enregistré mais sans effet pour l''instant. ' + $afHint }
    if (-not (Test-EngineFeature 'anisotropic_filtering')) { [void]$l.Children.Add((ComboRow 'anisotropy' 'Filtrage des textures' $afHint @(@('16× anisotrope (par défaut)','auto'),@('Filtres d''origine du jeu','off')))) }
    $rrHint = if (Test-Path -LiteralPath (Join-Path $script:CoreRoot 'dlss\nvngx_dlssd.dll')) { 'DLSS Ray Reconstruction remplace les débruiteurs du jeu pour les reflets et ombres RT : plus de détails, coût GPU en plus. Utile seulement avec le ray tracing matériel.' } else { 'nvngx_dlssd.dll absent du dossier dlss : Ray Reconstruction indisponible.' }
    [void]$l.Children.Add((ComboRow 'ray_reconstruction' 'Ray Reconstruction (DLSS-RR)' $rrHint @(@('Défaut','default'),@('Activé','on'),@('Désactivé','off'))))
    if (-not ($script:HardwareProfile.IsNvidiaRtx -and (Test-Path -LiteralPath (Join-Path $script:CoreRoot 'dlss\nvngx_dlssd.dll')))) { $script:Controls['ray_reconstruction'].IsEnabled = $false }
    $nr = Get-NeuralRenderingState
    $nrReady = $nr.Ready
    $nrHint = $nr.Hint
    [void]$l.Children.Add((ComboRow 'neural_rendering' 'DLSS 5 Neural Rendering' $nrHint @(@('Défaut (désactivé)','default'),@('Activé','on'),@('Désactivé','off'))))
    [void]$l.Children.Add((ComboRow 'neural_rendering_scale' 'Résolution du rendu neuronal' 'Taille du modèle : plus grand = effet DLSS 5 plus visible (éclairage, matières, peau), plus de travail GPU et de VRAM. La sortie reste à la même taille. Voir le panneau DLSS 5 plus bas.' @(@('Défaut (100 %)','default'),@('100 %','100%'),@('75 %','75%'),@('50 %','50%'),@('25 %  •  8 Go et moins','25%'))))
    $nrPackage = if ($script:HardwareProfile.IsRtx50) { 'dlss-nr' } else { 'dlss-nr-compat' }
    if (-not $nrReady -and $script:HardwareProfile.IsNvidiaRtx -and $nrHint -like '*bouton ci-dessous*') {
        $nrButton = Button 'INSTALLER DLSS 5 (NEURAL RENDERING)' ([scriptblock]::Create("Install-VodkaRuntime '$nrPackage'")) $true
        $nrButton.Margin=[System.Windows.Thickness]::new(0,4,0,10); $nrButton.HorizontalAlignment='Left'; [void]$l.Children.Add($nrButton)
    }
    $fw = Get-FrameWarpState
    [void]$l.Children.Add((ComboRow 'frame_warp' 'Reflex 2 Frame Warp' $fw.Hint @(@('Défaut (désactivé)','default'),@('Activé','on'),@('Désactivé','off'))))
    [void]$l.Children.Add((ComboRow 'frame_warp_reach' 'Portée du Frame Warp' 'Degrés que Frame Warp peut tourner une image. 1,9° = le noyau le plus propre de NVIDIA; au-dessus, plus de traînées sur les bords.' @(@('Défaut (1,9°)','default'),@('1,0°','1.0'),@('1,5°','1.5'),@('1,9°','1.9'),@('2,5°','2.5'),@('3,0°','3.0'),@('4,0°','4.0'))))
    if (-not $fw.Ready) { $script:Controls['frame_warp'].IsEnabled = $false; $script:Controls['frame_warp_reach'].IsEnabled = $false }
    if (-not $nrReady) { $script:Controls['neural_rendering'].IsEnabled = $false; $script:Controls['neural_rendering_scale'].IsEnabled = $false }
    [void]$l.Children.Add((ComboRow 'rt' 'Ray tracing' 'Matériel : ombres et éclairage RT du jeu (défaut Nebula Engine). Désactivé (LARP_RT=off) : DÉCONSEILLÉ. Nebula Engine prévient que le jeu compte sur son ray tracing pour l''éclairage : coupé, les intérieurs deviennent noirs avec des points blancs et le bloom brûle tout. Pris en compte au lancement.' @(@('Matériel','hardware'),@('Désactivé','off'))))
    [void]$l.Children.Add((ComboRow 'texture_detail' 'Textures' 'Chaque niveau en moins retire environ les trois quarts de la mémoire des textures proches (doc Nebula Engine). Sur 8 Go en 1440p : 1 niveau en moins évite les textures tardives.' @(@('Défaut','default'),@('Complètes','full'),@('1 niveau en moins','1 level down'),@('2 niveaux en moins','2 levels down'))))
    [void]$screen.Children.Add((ComboRow 'display_mode' 'Fenêtre' 'Sans bordure : Direct Flip et Alt+Tab instantané. Alt+Entrée bascule en jeu.' @(@('Défaut','default'),@('Sans bordure','borderless'),@('Fenêtré','windowed'))))
    [void]$screen.Children.Add((ComboRow 'hdr' 'Sortie HDR10' 'Uniquement avec un écran HDR et le HDR Windows activé.' @(@('Défaut','default'),@('Activé','on'),@('Désactivé','off'))))
    $hdrPeak = @(,@('Défaut (1000 nits)','default')) + @($script:VodkaPictureKeys['hdr_peak_brightness'] | ForEach-Object { ,@(($_ + ' nits'),$_) })
    [void]$screen.Children.Add((ComboRow 'hdr_peak_brightness' 'HDR : luminosité de crête' 'Mets la luminosité maximale de ton écran (fiche technique, souvent 400 à 1000 nits). Seulement avec HDR10 activé; réglable aussi en direct dans F10 > HDR & FX.' $hdrPeak))
    $hdrSteps = @(,@('Défaut (50)','default')) + @($script:VodkaPictureKeys['hdr_brightness'] | ForEach-Object { ,@($_,$_) })
    [void]$screen.Children.Add((ComboRow 'hdr_brightness' 'HDR : luminosité générale' 'Luminosité de toute l''image sous la crête. 50 = valeur du jeu.' $hdrSteps))
    [void]$screen.Children.Add((ComboRow 'hdr_black_level' 'HDR : niveau des noirs' 'Plus bas = noirs plus profonds. 50 = valeur du jeu.' $hdrSteps))
    $hdrHud = @(,@('Défaut (150 nits)','default')) + @($script:VodkaPictureKeys['hdr_paper_white'] | ForEach-Object { ,@(($_ + ' nits'),$_) })
    [void]$screen.Children.Add((ComboRow 'hdr_paper_white' 'HDR : luminosité du HUD' 'Luminosité de l''interface, des menus et des HUD F9/F10.' $hdrHud))
    $fovOptions = New-Object 'System.Collections.Generic.List[object]'
    [void]$fovOptions.Add(@('Défaut du jeu','default'))
    foreach ($deg in @(70,75,80,85,90,95,100,105,110,115,120)) { [void]$fovOptions.Add(@(([string]$deg + '°'),[string]$deg)) }
    [void]$screen.Children.Add((ComboRow 'first_person_fov' 'Champ de vision 1re personne' 'Option de Nebula Engine Beta (build 1.0.2.1). Degrés horizontaux en 16:9; le zoom reste actif. Réglable aussi en jeu avec F10; F7 bascule la vue 1re personne.' $fovOptions.ToArray()))
    $left.Child=$l; [System.Windows.Controls.Grid]::SetColumn($left,0); [void]$grid.Children.Add($left)

    $right=Panel 20; $r=New-Object System.Windows.Controls.StackPanel
    [void]$r.Children.Add((Section 'FLUIDITÉ / MONDE' 'Frame Generation, Reflex, plafond et densités.'))
    $frameGeneratorOptions = New-Object 'System.Collections.Generic.List[object]'
    if ($script:HardwareProfile.IsNvidiaRtx -and $script:HardwareProfile.HasStreamline) { [void]$frameGeneratorOptions.Add(@('DLSS','dlss')) }
    if ($script:HardwareProfile.HasFsr) { [void]$frameGeneratorOptions.Add(@('FSR','fsr')) }
    if ($script:HardwareProfile.HasXeSsfG -and ($script:HardwareProfile.IsNvidiaRtx -or $script:HardwareProfile.IsRadeonRdna2Plus -or $script:HardwareProfile.IsIntelArc)) { [void]$frameGeneratorOptions.Add(@('XeSS','xess')) }
    if ($frameGeneratorOptions.Count -eq 0) { [void]$frameGeneratorOptions.Add(@('FSR — runtime à installer','fsr')) }
    [void]$r.Children.Add((ComboRow 'frame_generator' 'Générateur d''images' 'DLSS (Streamline) sur RTX 40/50, ou RTX 20/30 via MFG-Unlocker; FSR et XeSS 2× sur toute carte compatible.' $frameGeneratorOptions.ToArray()))
    $frameOptions = New-Object 'System.Collections.Generic.List[object]'
    [void]$frameOptions.Add(@('Désactivé','off'))
    if ($script:HardwareProfile.MaxFrameGeneration -ne 'off') { [void]$frameOptions.Add(@('2×','2x')) }
    if ($script:HardwareProfile.MaxFrameGeneration -eq '4x') {
        $mfgLabel = if ($script:HardwareProfile.NativeMfg) { '' } else { ' — MFG-Unlocker, non officiel NVIDIA' }
        [void]$frameOptions.Add(@(('3×' + $mfgLabel),'3x')); [void]$frameOptions.Add(@(('4×' + $mfgLabel),'4x'))
    }
    $frameHint = 'Nebula Engine accepte 2× à 4×. Les images générées doublent ou triplent le compteur, pas la réactivité : vise au moins 50-60 FPS natifs avant de l''activer.'
    if ($script:HardwareProfile.IsRtx40) { $frameHint = 'RTX 40 : 2× est le mode officiel NVIDIA. 3×/4× passent par MFG-Unlocker (tiers, non officiel) : plus d''artefacts possibles. ' + $frameHint }
    [void]$r.Children.Add((ComboRow 'frame_generation' 'Frame Generation' $frameHint $frameOptions.ToArray()))
    # The MFG-Unlocker multiplier and switch live in the MFG-Unlocker panel (New-MfgPanel).
    [void]$r.Children.Add((ComboRow 'reflex' 'NVIDIA Reflex' 'Réduit la latence. Boost garde aussi la carte à sa fréquence maximale.' @(@('Boost','boost'),@('Activé','on'),@('Désactivé','off'),@('Défaut','default'))))
    if (-not $script:HardwareProfile.IsNvidiaRtx) { $script:Controls['reflex'].IsEnabled = $false }
    [void]$r.Children.Add((ComboRow 'frame_rate' 'Plafond de FPS natifs' 'Au-dessus de 60, la limite ne sert que si ta carte dépasse vraiment 60. 80, 100, 144 et 240 demandent Nebula Engine Beta 1.7. « Défaut » plafonne à 30 images calculées. Avec Frame Generation 2×, 60 natifs donnent jusqu''à 120 images affichées sur ton écran 144 Hz.' @(@('Défaut','default'),@('30 FPS','30'),@('40 FPS','40'),@('60 FPS','60'),@('80 FPS','80'),@('100 FPS','100'),@('120 FPS','120'),@('144 FPS','144'),@('240 FPS','240'))))
    [void]$r.Children.Add((ComboRow 'draw_scale' 'Distance de dessin' 'Nebula Engine va de 20 % à 150 %. Au-dessus de 100 % : plus de détails au loin, plus de charge CPU/GPU. En dessous : moins d''appels de rendu (réglable aussi avec F10).' @(@('150%','1.5'),@('125%','1.25'),@('100%','1.0'),@('90%','0.9'),@('80%','0.8'),@('70%','0.7'),@('60%','0.6'),@('50%','0.5'))))
    [void]$r.Children.Add((ComboRow 'crowd_density' 'Densité de foule' 'De 0 % à 150 % dans Nebula Engine. Moins de PNJ = moins de charge CPU (IA et rendu); plus = ville plus vivante.' @(@('150%','1.5'),@('125%','1.25'),@('100%','1.0'),@('85%','0.85'),@('75%','0.75'),@('65%','0.65'),@('50%','0.5'),@('25%','0.25'))))
    [void]$r.Children.Add((ComboRow 'traffic_density' 'Densité du trafic' 'De 0 % à 150 %. Moins de véhicules simulés = trajets plus fluides en ville.' @(@('150%','1.5'),@('125%','1.25'),@('100%','1.0'),@('85%','0.85'),@('75%','0.75'),@('65%','0.65'),@('50%','0.5'),@('25%','0.25'))))
    $reserveHint = 'Nebula Engine --card-budget : le moteur se règle sur un budget VRAM plus bas pour laisser de la place au navigateur, à Discord ou à OBS. N''agit que si la valeur est inférieure au budget que Windows donne déjà au jeu. Textures un peu plus basses possibles, moins de risque de saccades quand la carte est pleine.'
    if ([int]$script:HardwareProfile.VramGb -gt 0) { $reserveHint = ('Carte de ' + [int]$script:HardwareProfile.VramGb + ' Go. ') + $reserveHint }
    [void]$r.Children.Add((ComboRow 'vramReserveMb' 'Réserve VRAM pour les autres programmes' $reserveHint @(@('Aucune (défaut Nebula Engine)','0'),@('1 Go','1024'),@('1,5 Go','1536'),@('2 Go','2048'))))
    if ([int]$script:HardwareProfile.VramGb -le 0) { $script:Controls['vramReserveMb'].IsEnabled = $false }
    [void]$r.Children.Add((ComboRow 'gamePriority' 'Priorité du jeu (Nebula)' 'Option propre à Nebula : règle la priorité Windows du processus Nebula Engine juste après le lancement. N''affecte que cette session de jeu; aucun réglage système n''est modifié.' @(@('Normale','normal'),@('Supérieure à la normale','abovenormal'),@('Haute','high'))))
    [void]$r.Children.Add($screen); $right.Child=$r; [System.Windows.Controls.Grid]::SetColumn($right,1); [void]$grid.Children.Add($right)
    [void]$script:Stack.Children.Add($grid); Set-PartTab 'image'
    [void]$script:Stack.Children.Add((New-MfgPanel)); Set-PartTab 'dlss'
    [void]$script:Stack.Children.Add((New-Dlss5Panel)); Set-PartTab 'dlss'

    # Options of engine 0.9.1 that Nebula did not show; a row appears only if the chosen engine has the setting.
    $more=Panel 20; $mo=New-Object System.Windows.Controls.StackPanel
    [void]$mo.Children.Add((Section 'MOTEUR : IMAGE ET DLSS 5' 'Réglages du moteur, aussi dans F10. « En direct » : change pendant la partie. « Au lancement » : pris en compte au prochain démarrage du jeu.'))
    $moreGrid=New-Object System.Windows.Controls.Primitives.UniformGrid; $moreGrid.Columns=2
    $onOff=@(@('Défaut','default'),@('Activé','on'),@('Désactivé','off'))
    $pct=@(@('Défaut','default'),@('Auto','auto'),@('100 %','100%'),@('80 %','80%'),@('75 %','75%'),@('60 %','60%'),@('50 %','50%'),@('40 %','40%'),@('25 %','25%'),@('20 %','20%'),@('0 %','0%'))
    foreach($entry in @(
        @('texture_sharpness','Netteté des textures','Au lancement. Nette : toute la finesse voulue par le jeu avec DLSS. Douce : si des grilles ou tissus scintillent.',@(@('Défaut (nette)','default'),@('Nette','sharp'),@('Douce','soft'),@('Désactivée (floue)','off'))),
        @('anisotropic_filtering','Filtrage 16x des sols','Au lancement. Routes, sols et murs nets vus de biais.',@(@('Défaut (activé)','default'),@('Activé','on'),@('Désactivé','off'))),
        @('full_reflections','Reflets en pleine finesse','Au lancement. Reflets plus nets dans l''eau et le verre, coûte quelques FPS.',$onOff),
        @('raw_reflections','Reflets bruts DLSS','Au lancement, avec Ray Reconstruction. Reflets plus riches, surtout sur l''eau la nuit; environ 200 Mo de mémoire vidéo en plus.',$onOff),
        @('color_filter','Filtre du voile jaune','En direct. Réduit la teinte jaune de l''image : 0 % n''y touche pas, 100 % corrige le plus.',@(@('Défaut','default'),@('0 %','0%'),@('25 %','25%'),@('50 %','50%'),@('75 %','75%'),@('100 %','100%'))),
        @('beer_rr','Reflets ray tracing au maximum','Au lancement. Eau, routes mouillées, vitres et voitures plus nettes. Il faut une RTX, le DLSS et Ray Reconstruction; coûte des FPS et de la mémoire.',$onOff),
        @('rr_mode','Ray Reconstruction : taille de rendu','Seulement quand Ray Reconstruction est activé. Défaut : suit le mode DLSS.',@(@('Défaut','default'),@('DLAA','native'),@('Qualité','quality'),@('Équilibré','balanced'),@('Performance','performance'),@('Ultra performance','ultra performance'))),
        @('rr_preset','Ray Reconstruction : modèle','En direct. Auto prend le plus récent que ton pilote accepte.',@(@('Défaut (auto)','default'),@('Auto','auto'),@('D','d'),@('E','e'),@('F','f'))),
        @('exposure','Luminosité de la scène','En direct, en SDR comme en HDR. 0 ne change rien.',@(@('Défaut (0)','default'),@('-1','-1.0'),@('-0,5','-0.5'),@('-0,25','-0.25'),@('0','0.0'),@('+0,25','+0.25'),@('+0,5','+0.5'),@('+1','+1.0'))),
        @('gamma','Gamma','En direct. 15 = valeur du jeu.',(@(,@('Défaut (15)','default')) + @(@('9','11','12','13','14','15','16','17','18','19','21') | ForEach-Object { ,@($_,$_) }))),
        @('yellow_filter','Teinte jaune du jeu','En direct. 100 % = l''image du jeu; 0 % = sans la teinte chaude.',@(@('Défaut','default'),@('100 % — comme le jeu','100%'),@('75 %','75%'),@('50 %','50%'),@('25 %','25%'),@('0 % — aucune','0%'))),
        @('taa','Anticrénelage du jeu (TAA)','Le moteur garde ce qu''il faut quand le DLSS ou le FSR est activé.',@(@('Défaut','default'),@('0 — coupé','0'),@('1','1'),@('2','2'))),
        @('motion_blur_scale','Flou de mouvement : force','En direct, si le flou est activé. 1 = valeur du jeu.',@(@('Défaut','default'),@('×0,25','0.25'),@('×0,5','0.5'),@('×0,75','0.75'),@('×1','1'),@('×1,5','1.5'),@('×2','2'))),
        @('motion_blur_limit','Flou de mouvement : longueur','En direct, si le flou est activé. 16 = valeur du jeu.',@(@('Défaut','default'),@('4','4'),@('8','8'),@('12','12'),@('16','16'),@('24','24'),@('32','32'))),
        @('first_person','Vue à la première personne','En direct. F7 la bascule aussi pendant la partie.',$onOff),
        @('rain_fix','Correction de la pluie','En direct. Défaut : suit la case du launcher.',$onOff),
        @('panel_opacity','Fond du HUD F9','En direct. Plus bas laisse mieux voir le jeu derrière.',@(@('Défaut','default'),@('30 %','30%'),@('50 %','50%'),@('65 %','65%'),@('80 %','80%'),@('90 %','90%'),@('100 %','100%'))),
        @('neural_rendering_preset','DLSS 5 : modèle','A : le principal. B : plus léger et plus rapide, choisi par Nebula sur 8 Go.',@(@('Auto','auto'),@('A — principal','A'),@('B — plus léger','B'))),
        @('neural_rendering_passes','DLSS 5 : passes','Une carte de 8 Go reste à 1 passe, même si tu en choisis plus.',@(@('Défaut','default'),@('1','1x'),@('2','2x'),@('3','3x'))),
        @('neural_rendering_style','DLSS 5 : style','Naturel garde les couleurs du jeu. Standard et Cinéma ajoutent du contraste.',@(@('Défaut','default'),@('Naturel','natural'),@('Standard','standard'),@('Cinéma','cinematic'))),
        @('neural_rendering_strength','DLSS 5 : force','En direct. Mélange avec l''image du jeu : plus haut = effet plus visible.',$pct),
        @('neural_rendering_detail','DLSS 5 : détails','En direct. Finesse ajoutée aux matières.',$pct),
        @('neural_rendering_local_tone','DLSS 5 : éclairage','En direct. Force du nouvel éclairage : c''est ce qui se voit le plus.',$pct),
        @('neural_rendering_skin_detail','DLSS 5 : peau','En direct. Détail de la peau des personnages.',$pct),
        @('neural_rendering_auto_mask','DLSS 5 : masque auto','En direct. Traite à part les personnages et le premier plan.',$onOff)
    )) {
        if (-not (Test-EngineFeature $entry[0])) { continue }
        $allowed=@($script:VodkaPictureKeys[$entry[0]]); if ($allowed.Count -eq 0) { continue }
        $options=@($entry[3] | Where-Object { $_[1] -eq 'default' -or $_[1] -in $allowed })
        $has=[string]$script:Ini[$entry[0]]
        if ($has -and $has -in $allowed -and @($options | Where-Object { $_[1] -eq $has }).Count -eq 0) { $options += ,@($has,$has) }
        if (@($options | Where-Object { $_[1] -eq 'default' }).Count -eq 0 -and -not $has) { $options = @(,@('Défaut','default')) + $options }
        $cell=ComboRow $entry[0] $entry[1] $entry[2] $options; $cell.Margin=[System.Windows.Thickness]::new(0,9,24,9); [void]$moreGrid.Children.Add($cell)
    }
    if (-not $nrReady) { foreach($key in @('neural_rendering_preset','neural_rendering_passes','neural_rendering_style','neural_rendering_strength','neural_rendering_detail','neural_rendering_local_tone','neural_rendering_skin_detail','neural_rendering_auto_mask')) { if($script:Controls.ContainsKey($key)){ $script:Controls[$key].IsEnabled=$false } } }
    if ($moreGrid.Children.Count -gt 0) { [void]$mo.Children.Add($moreGrid); $more.Child=$mo; [void]$script:Stack.Children.Add($more); Set-PartTab 'dlss' }

    if (Test-EngineFeature 'controller_speaker_volume') {
        $padPanel=Panel 20; $pa=New-Object System.Windows.Controls.StackPanel
        [void]$pa.Children.Add((Section 'MANETTE DUALSENSE' 'Moteur 0.9.2 : gâchettes, vibrations, haut-parleur et barre lumineuse, en USB comme en Bluetooth. Aussi dans F10, page Controller, avec le changement des boutons.'))
        $padGrid=New-Object System.Windows.Controls.Primitives.UniformGrid; $padGrid.Columns=2
        $yes=@(@('Défaut','default'),@('Activé','on'),@('Désactivé','off'))
        $force=@(@('Défaut','default'),@('Désactivée','off')) + @(@('3','5','8') | ForEach-Object { ,@($_,$_) }) + @(,@('10 — comme sur PS5','10')) + @(@('12','15','20') | ForEach-Object { ,@($_,$_) })
        $ten=@(,@('Défaut','default')) + @(1..10 | ForEach-Object { ,@([string]$_,[string]$_) })
        $colors=@(@('Défaut','default'),@('Bleu','blue'),@('Rouge','red'),@('Ambre','amber'),@('Magenta','magenta'),@('Vert','green'),@('Violet','purple'),@('Blanc','white'))
        foreach($entry in @(
            @('controller_connection','Connexion','Auto : le câble s''il est branché, sinon Bluetooth.',@(@('Défaut (auto)','default'),@('Auto','auto'),@('Bluetooth','bluetooth'),@('USB','usb'))),
            @('controller_vibration_strength','Force des vibrations','S''ajoute au réglage du jeu : coupé dans le jeu, c''est coupé ici.',(@(@('Défaut','default'),@('Désactivées','off')) + @(1..10 | ForEach-Object { ,@([string]$_,[string]$_) }))),
            @('controller_haptics_boost','Vibrations renforcées','Plus fortes que sur PS5; au maximum, proche d''une manette Xbox.',@(@('Défaut','default'),@('Désactivé','off'),@('Faible','low'),@('Moyen','medium'),@('Fort','high'),@('Maximum','max'))),
            @('controller_trigger_strength','Force des gâchettes','10 = comme sur PS5. Au-dessus : plus dur, et la batterie part plus vite.',$force),
            @('controller_trigger_aim','Gâchette de visée (L2)','À pied. Défaut : suit la force des gâchettes.',$force),
            @('controller_trigger_shoot','Gâchette de tir (R2)','À pied. Défaut : suit la force des gâchettes.',$force),
            @('controller_trigger_brake','Frein (L2)','Au volant. Défaut : suit la force des gâchettes.',$force),
            @('controller_trigger_gas','Accélérateur (R2)','Au volant. Défaut : suit la force des gâchettes.',$force),
            @('controller_speaker','Haut-parleur de la manette','Téléphone, GPS et radio de la police. Coupé si un casque est branché sur la manette.',@(@('Défaut','default'),@('Manette seule','on'),@('Manette et enceintes','both'),@('Désactivé','off'))),
            @('controller_speaker_volume','Volume du haut-parleur','De 1 à 10.',$ten),
            @('controller_speaker_phone','Téléphone et GPS dans la manette','Il faut le haut-parleur activé.',$yes),
            @('controller_cop_scanner','Radio de la police dans la manette','Il faut le haut-parleur activé.',$yes),
            @('controller_light_bar','Gyrophares sur la barre lumineuse','Rouge et bleu quand la police te poursuit.',$yes),
            @('controller_light_bar_color','Couleur de la barre','Hors poursuite.',$colors),
            @('controller_light_bar_jason','Couleur avec Jason','Remplace la couleur de la barre avec Jason.',$colors),
            @('controller_light_bar_lucia','Couleur avec Lucia','Remplace la couleur de la barre avec Lucia.',$colors),
            @('controller_wanted_stars','Étoiles sur les voyants','Les petits voyants montrent ton niveau de recherche.',$yes),
            @('controller_touchpad','Pavé tactile','Un doigt déplace la carte, deux doigts zooment. Hors carte, glisser = flèches.',@(@('Défaut','default'),@('Carte','map'),@('Glissements','swipes'),@('Carte et glissements','map and swipes'),@('Désactivé','off'))),
            @('controller_touchpad_sensitivity','Sensibilité du pavé','De 1 à 10.',$ten),
            @('controller_touchpad_invert','Inverser le pavé sur la carte','Activé : ton doigt tire la carte.',$yes)
        )) {
            $options=@($entry[3]); $has=[string]$script:Ini[$entry[0]]
            if ($has -and $has -in @($script:VodkaPictureKeys[$entry[0]]) -and @($options | Where-Object { $_[1] -eq $has }).Count -eq 0) { $options += ,@($has,$has) }
            [void]$padGrid.Children.Add((ComboRow $entry[0] $entry[1] $entry[2] $options))
        }
        [void]$pa.Children.Add($padGrid); $padPanel.Child=$pa; [void]$script:Stack.Children.Add($padPanel); Set-PartTab 'manette'
    }

    $fx=Panel 20; $f=New-Object System.Windows.Controls.StackPanel
    [void]$f.Children.Add((Section 'FLOUS ET EFFETS D''ÉCRAN' 'Tous désactivables. « Image nette » les coupe d''un coup.'))
    $fxGrid=New-Object System.Windows.Controls.Primitives.UniformGrid; $fxGrid.Columns=2
    foreach($entry in @(@('motion_blur','Flou de mouvement','Flou du jeu lors des mouvements rapides.'),@('depth_of_field','Profondeur de champ','Flou d''arrière-plan (expérimental dans Nebula Engine, au prochain lancement).'),@('heat_haze','Mirage de chaleur','Ondulation de chaleur; le ciel reste intact.'),@('vignette','Vignette','Coins assombris.'),@('aim_vignette','Vignette visée / vitesse','Assombrissement en visée et à grande vitesse (build 1.0.2.1).'),@('dark_edges','Bords sombres','Option partielle : si des blocs carrés apparaissent, réactive-la.'))) {
        [void]$fxGrid.Children.Add((ComboRow $entry[0] $entry[1] $entry[2] @(@('Défaut','default'),@('Désactivé','off'),@('Activé','on'))))
    }
    [void]$f.Children.Add($fxGrid)
    $fx.Child=$f; [void]$script:Stack.Children.Add($fx); Set-PartTab 'image'

    $adv=Panel 20; $av=New-Object System.Windows.Controls.StackPanel
    [void]$av.Children.Add((Section 'RÉGLAGES INTERNES DU JEU (AVANCÉ)' 'Champs graphiques du jeu que Nebula Engine écrit mais classe « non testés » : leur effet exact sur PC n''est pas vérifié. Défaut = valeur du jeu. Le launcher officiel ne les montre pas.'))
    $advGrid=New-Object System.Windows.Controls.Primitives.UniformGrid; $advGrid.Columns=2
    $q=@(@('Défaut','default'),@('Faible','low'),@('Moyen','medium'),@('Élevé','high'),@('Ultra','ultra'))
    foreach($entry in @(@('reflection_quality','Reflets','Qualité des reflets (appliquée au démarrage : un crash a été signalé en la changeant en jeu).'),@('directional_shadow_quality','Ombres du soleil','Qualité des ombres directionnelles.'),@('local_shadow_quality','Ombres des lumières','Ombres des lampes et phares.'),@('volumetrics_quality','Volumétrie','Brouillard et rayons de lumière.'),@('water_quality','Eau','Qualité de l''eau.'),@('particle_quality','Particules','Fumée, étincelles, débris.'),@('global_illumination_quality','Illumination globale','Lumière indirecte. Nebula Engine Beta/0.7.1 a corrigé les reflets rayés et l''eau en Ultra.'),@('lighting_quality','Éclairage','Qualité de l''éclairage du jeu.'))) {
        $cell=ComboRow $entry[0] $entry[1] $entry[2] $q; $cell.Margin=[System.Windows.Thickness]::new(0,9,24,9); [void]$advGrid.Children.Add($cell)
    }
    $dist=@(@('Défaut','default'),@('×0.5','0.5'),@('×0.75','0.75'),@('×1','1'),@('×1.5','1.5'),@('×2','2'))
    [void]$advGrid.Children.Add((ComboRow 'lod_scale' 'Distance des détails d''objets' 'Plus haut = moins de changements de détail visibles au loin, plus de charge CPU/GPU.' $dist))
    [void]$advGrid.Children.Add((ComboRow 'grass_lod' 'Distance de l''herbe' 'Distance d''affichage du détail de l''herbe.' $dist))
    [void]$av.Children.Add($advGrid)
    $expander=New-Object System.Windows.Controls.Expander; $expander.Margin=[System.Windows.Thickness]::new(0,12,0,0); $expander.Foreground=Brush '#62D8C8'
    $expander.Header=(Txt ('TOUS LES CHAMPS DU JEU EXPOSÉS PAR ' + $script:EngineName + ' ' + $script:VodkaVersion + ' (' + $script:VodkaUntestedKeys.Count + ') — distances de textures, eau, ombres RT, arbres, cheveux, biais de texture…') 11 '#62D8C8' 'Bold')
    $expander.Add_Expanded({
        param($sender,$eventArgs)
        if ($null -ne $sender.Content) { return }
        $allGrid=New-Object System.Windows.Controls.Primitives.UniformGrid; $allGrid.Columns=2
        foreach ($key in $script:VodkaUntestedKeys.Keys) {
            if ($script:Controls.ContainsKey($key)) { continue }
            $info = $script:VodkaUntestedInfo[$key]
            $options = New-Object 'System.Collections.Generic.List[object]'; [void]$options.Add(@('Défaut','default'))
            foreach ($v in $script:VodkaUntestedKeys[$key]) { [void]$options.Add(@([string]$v,[string]$v)) }
            $hint = [string]$info[1] + $(if([string]$info[2] -eq 'Reset'){' (le moteur reconstruit ses ressources)'}else{''})
            [void]$allGrid.Children.Add((ComboRow $key ([string]$info[0]) $hint $options.ToArray()))
        }
        $sender.Content=$allGrid
        $pending=$script:ConsoleExtras; $script:ConsoleExtras=@{}; Set-ConsoleExtras $pending
    })
    [void]$av.Children.Add($expander)
    $adv.Child=$av; [void]$script:Stack.Children.Add($adv); Set-PartTab 'avance'

    $advanced=Panel 20; $a=New-Object System.Windows.Controls.StackPanel
    [void]$a.Children.Add((Section 'MOTEUR Nebula Engine' 'Options de lancement passées au moteur.'))
    [void]$a.Children.Add((ComboRow 'subrenderWorkers' 'Workers de rendu' ('Profil auto : ' + [string]$script:HardwareProfile.Workers + ' workers pour ' + [string]$script:HardwareProfile.CpuName + '.') @(@('Auto (Nebula Engine selon le processeur)','0'),@('5','5'),@('6','6'),@('7','7'),@('8','8'))))
    [void]$a.Children.Add((ComboRow 'shaderPrepMode' 'Préparation shaders / pipelines' 'Équilibré prépare les pipelines déjà utilisés; Complet en prépare davantage avant de jouer (moins de saccades de première visite); Rapide compile en jeu. Le cache n''est jamais vidé.' @(@('Équilibré — conseillé','balanced'),@('Complet — plus long','full'),@('Rapide — compilation en jeu','fast'))))
    $mfgHint = if($script:HardwareProfile.IsTarget3070Profile) { 'Activé en MFG 2× pour le profil RTX 3070 si XeMFG est vérifié; les autres RTX 30 le gardent désactivé par défaut.' } else { 'Option tierce (dashdogy/MFG-Unlocker) intégrée par Nebula Engine; nécessaire pour 3×/4× sur RTX 40.' }
    foreach($entry in @(@('framePacing','Images régulières (moteur classique)','Quand ta carte graphique est à fond, espace les images de façon plus régulière. Peut baisser un peu les FPS, donc coupé par défaut. Sans effet avec la Frame Generation. Pas encore mesuré en jeu : essaie avec et sans.'),@('fastSim','Simulation rapide (test)','Les passants, les voitures et les sons loin ou hors de l''image sont calculés moins souvent, pour soulager le processeur. Il faut Nebula Engine Beta 1.10. Expérimental, donc coupé par défaut. Gain pas encore mesuré.'),@('asyncCompute','Calcul asynchrone','Utiliser les files de calcul GPU en parallèle.'),@('lazyPipelines','Pipelines différés','Accélère la préparation mais crée des saccades quand un nouveau pipeline arrive; désactivé conseillé.'),@('vsync','V-Sync','Synchroniser la présentation à lʼécran.'),@('allowTearing','Autoriser le tearing','Décoché : Nebula Engine reçoit LARP_NO_TEARING=1.'),@('fpsCounter','Petit compteur FPS Nebula','Un seul chiffre en haut à droite de l''écran : les images que tu vois, Frame Generation comprise (sans Frame Generation : les vraies). Calculé depuis le journal Nebula Engine (vraies images × images affichées par vraie image), mis à jour toutes les 5 secondes. Les clics passent au travers.'),@('perfOverlay','HUD Nebula Engine au lancement','F9 bascule son affichage en jeu (FPS, temps par image, VRAM).'),@('autoMinimize','Réduire Nebula après lancement','Nebula ne dessine plus rien pendant le jeu.'),@('ultrawide','Ultrawide / taille d''écran','VI-Ultrawide intégré à Nebula Engine : sortie à la taille réelle de l''écran.'),@('weatherFix','Correctif météo','Option de compatibilité Nebula Engine.'),@('skipIntro','Ignorer lʼintroduction','Passer la séquence de démarrage.'),@('parachuteGuard','Garde-fou mission parachute','LARP_PARACHUTE_GUARD (Nebula Engine Beta) : protection facultative contre un crash connu de la mission en parachute, build Series X 1.0.2.1.'),@('recordPriority','Priorité des threads de rendu (test)','LARP_RECORD_PRIORITY (Nebula Engine Beta, expérimental) : priorité plus haute pendant l''enregistrement du rendu, dans la limite du jeu. À mesurer avec F9.'),@('instanceListGuard','Garde anti-crash : liste d''instances (Nebula Engine Beta)','LARP_INSTANCE_LIST_GUARD=1 (coupé par défaut) : le jeu 1.0.2.1 remplit une liste de taille fixe sans vérifier sa capacité; au-delà de 47 500 entrées il écrase sa propre mémoire et plante (crash reproductible à la fin du chapitre 1, hôpital). Ce garde l''empêche. Rien n''est accroché sans cette case.'),@('gpuTimes','Mesurer ce qui coûte des FPS (diagnostic)','LARP_CARD_TIMES=1 (coupé par défaut) : le moteur note dans son journal le temps de carte graphique pris par chaque effet. Active-le pour une partie de 5 minutes, puis coupe-le : la mesure elle-même coûte un peu.'),@('reflectionStripeFix','Reflets sans rayures (Nebula Engine Beta)','LARP_P11_SPLIT=0 (coupé par défaut) : la découpe « phase 11 » de Nebula Engine peut laisser des rayures dans les reflets sur certaines cartes NVIDIA; la couper les enlève, pour un léger coût CPU. La découpe de l''éclairage (LARP_LIGHTING_SPLIT) est déjà coupée par défaut depuis 0.7.7.'),@('adaptiveMipLimits','Textures rattrapées plus vite (test)','LARP_ADAPTIVE_MIP_LIMITS (Nebula Engine, expérimental, coupé par défaut) : après deux images lentes, jusqu''à 4× plus de demandes de textures par image pour rattraper le flou; garde le budget de pages du jeu et revient à la normale sous pression RAM ou VRAM.'),@('dstoragePriorityMatch','Priorité du chargement disque (test)','LARP_DSTORAGE_PRIORITY=match (Nebula Engine, coupé par défaut) : les workers de stockage prennent la priorité des traducteurs de commandes, pour que la ville charge plus tôt quand ça saccade en « Chargement du monde ».'),@('textureAtCache','Cache de textures par worker (test)','LARP_TEXTURE_AT_CACHE (Nebula Engine Beta, expérimental) : chaque worker réutilise ses recherches de textures récentes. À mesurer avec F9.'),@('gpuCrashDiagnostics','Diagnostic de crash GPU','LARP_D3D12_DRED : détails supplémentaires dans les journaux si la carte plante. Un peu de coût CPU; à activer pour enquêter sur un crash.'),@('batchDetile','Décompression des textures par vagues (test)','décompression groupée (Nebula Engine Beta, optionnel) : regroupe le détuilage GPU des textures en streaming. À comparer avec F9 en roulant vite.'),@('rainFix','Correctif pluie (Nebula Engine Beta)','LARP_RAIN_FIX : rend la pluie qui manquait en balade libre (préréglages météo humides remplacés par des pluvieux). Missions et cinématiques gardent leur météo. F10 peut le changer en direct.'),@('heapDirect','Envoi GPU direct (test)','LARP_HEAP_DIRECT (Nebula Engine Beta, optionnel) : chemin d''envoi direct vers la carte. À comparer avec F9; à couper en cas de souci.'),@('scopedBarriers','Barrières GPU ciblées (test)','barrières GPU ciblées (Nebula Engine Beta, optionnel) : attentes GPU limitées aux ressources concernées. À comparer avec F9; à couper en cas de souci.'))) {
        $toggleKey=[string]$entry[0]
        $toggle=ToggleRow $toggleKey $entry[1] $entry[2] ([bool]$script:Config.launch.$toggleKey)
        $toggle.Add_Click({ Update-VramGuard })
        [void]$a.Children.Add($toggle)
    }
    $weatherHint = 'Variée (Nebula Engine Beta) : plus de pluie, de brouillard, de nuages et d''orages en balade, par épisodes de 4 à 48 heures de jeu; 40 % du temps, le jeu garde sa propre météo. Les missions gardent la leur. Rien ne coûte en FPS. Remplace la météo corrigée pendant la partie.'
    if (-not (Test-EngineFeature 'LARP_WEATHER_VARIANCE')) { $weatherHint = 'Le moteur utilisé n''a pas encore la météo variée (il faut Nebula Engine Beta) : le choix est enregistré mais sans effet. ' + $weatherHint }
    [void]$a.Children.Add((ComboRow 'weatherMode' 'Météo' $weatherHint @(@('Corrigée (selon la case Correction météo, par défaut)','fix'),@('Variée (plus de pluie et d''orages)','varied'))))
    [void]$a.Children.Add((ComboRow 'perfOverlayMode' 'Mode du HUD F9 au lancement' 'Simple : FPS, images générées, temps par image, 1 % bas. Complet : graphe, GPU, CPU, RAM, détail VRAM, pipelines. F9 passe de l''un à l''autre en jeu.' @(@('Simple','mini'),@('Complet','medium'))))
    [void]$a.Children.Add((ComboRow 'dsInput' 'Manette PlayStation — lecture' 'Auto (défaut Nebula Engine) : HID natif, SDL en secours. Natif : lecture HID directe. SDL : si la manette ne répond plus en Auto (SDL3 à installer dans les runtimes Nebula Engine). Sans effet sur une manette Xbox.' @(@('Auto','auto'),@('Natif','native'),@('SDL','sdl'))))
    [void]$a.Children.Add((ComboRow 'perf_alerts' 'Alertes de performance (F11)' 'Auto : un bandeau seulement quand la mémoire vidéo, la mémoire du PC ou la compilation des shaders font vraiment baisser les FPS (F11 le cache). Toujours : montre en haut ce qui limite les FPS. Désactivé : rien. F9/F10 affichent aussi une ligne « Limiter: ».' @(@('Défaut (Auto)','default'),@('Auto','auto'),@('Toujours','always'),@('Désactivé','off'))))
    [void]$a.Children.Add((ComboRow 'panel_scale' 'Taille du HUD F9' 'Option de Nebula Engine Beta : agrandit ou réduit le HUD F9 et son texte.' @(@('Défaut (100 %)','default'),@('75 %','75%'),@('100 %','100%'),@('125 %','125%'),@('150 %','150%'),@('200 %','200%'))))
    $advanced.Child=$a; [void]$script:Stack.Children.Add($advanced); Set-PartTab 'avance'

    $keys=Panel 17; $k=New-Object System.Windows.Controls.StackPanel
    [void]$k.Children.Add((Txt 'TOUCHES EN JEU (VÉRIFIÉES DANS LE CODE)' 13 '#F0F5F9' 'SemiBold'))
    [void]$k.Children.Add((Txt ('F9 HUD Nebula Engine  •  F10 réglages Nebula Engine  •  F4 menu Zenix ' + $script:ZenixVersion + '  •  Insert panneau de performances Zenix  •  R1 + flèche gauche menu Zenix (manette)  •  Alt+Entrée fenêtre') 11 '#C1CEDA'))
    $keys.Child=$k; [void]$script:Stack.Children.Add($keys); Set-PartTab 'manette'
    $buttons=New-Object System.Windows.Controls.WrapPanel
    [void]$buttons.Children.Add((Button 'APPLIQUER AU PROCHAIN LANCEMENT' { if(Save-CurrentSettings) { Message 'Réglages enregistrés. La configuration précédente a été copiée dans config-backups.' 'Réglages' 'Information'; Set-Page 'graphics' } } $true))
    [void]$buttons.Children.Add((Button 'RESTAURER LES DÉFAUTS GRAPHIQUES' { Reset-GraphicsControls; Update-VramGuard }))
    [void]$buttons.Children.Add((Button 'APPLIQUER & LANCER LE JEU' { Start-GameDirect } $true))
    [void]$script:Stack.Children.Add($buttons)
    Show-SettingTab $script:SettingTab
    Update-VramGuard
}
function Save-Profile {
    $name=[Microsoft.VisualBasic.Interaction]::InputBox('Nom du profil graphique :','Enregistrer un profil','Mon profil')
    if([string]::IsNullOrWhiteSpace($name)){return}
    $profiles=@(); if(Test-Path $script:ProfilePath){try{$profiles=@(Get-Content $script:ProfilePath -Raw | ConvertFrom-Json)}catch{}}
    $profiles=@($profiles | Where-Object {$_.name -ne $name})
    $values=[ordered]@{}
    foreach($key in (@($script:LaunchComboKeys) + @($script:VodkaPictureKeys.Keys) + @($script:VodkaUntestedKeys.Keys))) {
        if($script:Controls.ContainsKey($key) -and $script:Controls[$key] -is [System.Windows.Controls.ComboBox]){ $values[$key]=Get-ComboValue $script:Controls[$key] }
    }
    foreach($key in $script:LaunchToggleKeys) { if($script:Controls.ContainsKey($key)){ $values[$key]=[bool]$script:Controls[$key].IsChecked } }
    $saved=[pscustomobject]@{name=$name.Trim();values=$values}
    $profiles+= $saved
    Save-Json $script:ProfilePath $profiles
    $profileCombo=$script:Controls['profile']
    if($null -ne $profileCombo) {
        $item=New-Object System.Windows.Controls.ComboBoxItem
        $item.Content=$saved.name; $item.Tag=$saved; $item=Style-ComboItem $item
        [void]$profileCombo.Items.Add($item); $profileCombo.SelectedItem=$item
    }
    Message "Profil « $name » enregistré dans Nebula." 'Profil enregistré' 'Information'
}

# A value changed in the game (F10) since Nebula read settings.ini wins over the old value still shown in Nebula, unless
# the player also changed that control in Nebula afterwards. Without this, Nebula wrote its old values over F10's.
function Sync-ExternalIniChanges {
    if (-not (Test-Path -LiteralPath $script:SettingsPath)) { return 0 }
    $fresh = Read-Ini $script:SettingsPath
    $taken = New-Object 'System.Collections.Generic.List[string]'
    foreach ($key in @($fresh.Keys)) {
        $new = [string]$fresh[$key]; $old = [string]$script:Ini[$key]
        if ($new -eq $old) { continue }
        if (-not $script:Controls.ContainsKey($key) -or $script:Controls[$key] -isnot [System.Windows.Controls.ComboBox]) { continue }
        $ui = Get-ComboValue $script:Controls[$key]
        if ($ui -eq $old -or ([string]::IsNullOrEmpty($old) -and $ui -eq 'default')) {
            Select-Combo $script:Controls[$key] $new
            if ((Get-ComboValue $script:Controls[$key]) -eq $new) { [void]$taken.Add("$key = $new") }
        }
    }
    $script:Ini = $fresh
    if ($taken.Count -gt 0) { Write-NebulaLog ('Réglages changés en jeu (F10) gardés : ' + ($taken -join ', ')) }
    return $taken.Count
}

function Save-CurrentSettings {
    if((Get-GameProcess).Count -gt 0){Message 'Le jeu tourne encore. Termine ta session avant dʼappliquer des paramètres.' 'Session en cours' 'Warning'; return $false}
    try { [void](Sync-ExternalIniChanges) } catch { Write-NebulaLog ('Relecture de settings.ini impossible : ' + $_.Exception.Message) }
    $guard = Get-VramGuard
    if ($guard.Level -eq 'ÉLEVÉ') {
        $why = if ($guard.Notes.Count -gt 0) { [Environment]::NewLine + '• ' + ($guard.Notes -join ([Environment]::NewLine + '• ')) } else { '' }
        $warning = $guard.Summary + $why + [Environment]::NewLine + [Environment]::NewLine + "Estimation Nebula (pas une mesure) : en ville, cette combinaison peut provoquer des saccades, des textures tardives ou une chute de FPS. Continuer quand même ?"
        $answer = [System.Windows.MessageBox]::Show($script:Window,(Get-UiTranslation $($warning)),(Get-UiTranslation $('Garde-fou VRAM')),[System.Windows.MessageBoxButton]::YesNo,[System.Windows.MessageBoxImage]::Warning)
        if ($answer -ne [System.Windows.MessageBoxResult]::Yes) { return $false }
    }
    $ini=@{}
    foreach($key in (@($script:VodkaPictureKeys.Keys) + @($script:VodkaUntestedKeys.Keys))){
        if($script:Controls.ContainsKey($key) -and $script:Controls[$key] -is [System.Windows.Controls.ComboBox]){
            $value = Get-ComboValue $script:Controls[$key]
            if ([string]::IsNullOrWhiteSpace($value)) { continue }
            # A control left on "default" keeps the file's own line untouched unless the file had a value.
            if ($value -eq 'default' -and -not $script:Ini.ContainsKey($key)) { continue }
            $ini[$key]=$value
        }
    }
    # The options of a console mode whose list the page has not opened.
    foreach ($key in @($script:ConsoleExtras.Keys)) { if (-not $script:Controls.ContainsKey($key) -and ($script:ConsoleExtras[$key] -ne 'default' -or $script:Ini.ContainsKey($key))) { $ini[$key]=$script:ConsoleExtras[$key] } }
    if($ini.frame_generator -ne 'dlss' -and $ini.frame_generation -in @('3x','4x')){$ini.frame_generation='2x'; Select-Combo $script:Controls.frame_generation '2x'}
    foreach ($key in @($ini.Keys)) {
        if (-not (Test-VodkaValue $key ([string]$ini[$key]))) { Message ("Valeur refusée par Nebula Engine : $key = " + $ini[$key] + ". Rien n'a été écrit.") 'Réglage invalide' 'Error'; return $false }
    }
    try {
        New-Item -ItemType Directory -Path $script:ConfigBackupPath -Force | Out-Null
        $stamp=Get-Date -Format 'yyyyMMdd-HHmmss'
        Copy-Item -LiteralPath $script:ConfigPath -Destination (Join-Path $script:ConfigBackupPath "launcher-config-$stamp.json")
        if(Test-Path $script:SettingsPath){Copy-Item -LiteralPath $script:SettingsPath -Destination (Join-Path $script:ConfigBackupPath "settings-$stamp.ini")}
        $prevMfgMultiplier=[string]$script:Config.launch.mfgMultiplier
        if($script:Controls.ContainsKey('mfgMultiplier')){ $script:Config.launch.mfgMultiplier=(Get-ComboValue $script:Controls.mfgMultiplier) }
        $lookBefore=[string]$script:Config.launch.nrLook
        if($script:Controls.ContainsKey('nrLook')){ $script:Config.launch.nrLook=(Get-ComboValue $script:Controls.nrLook) }
        # Written only with DLSS 5 on, and only when the look changes or the file has none: F10 changes are kept.
        if([string]$ini.neural_rendering -eq 'on' -and (Test-EngineFeature 'neural_rendering_style') -and ($lookBefore -ne [string]$script:Config.launch.nrLook -or -not $script:Ini.ContainsKey('neural_rendering_style'))){
            $lookLines=Get-Dlss5LookLines ([string]$script:Config.launch.nrLook)
            foreach($lookKey in $lookLines.Keys){ $ini[$lookKey]=$lookLines[$lookKey]; if($script:Controls.ContainsKey($lookKey)){ Select-Combo $script:Controls[$lookKey] $lookLines[$lookKey] } }
        }
        if($script:Controls.ContainsKey('anisotropy')){ $script:Config.launch.anisotropy=(Get-ComboValue $script:Controls.anisotropy) }
        $script:Config.launch.console=(Get-ComboValue $script:Controls.console)
        $script:Config.launch.resolution=(Get-ComboValue $script:Controls.resolution)
        $script:Config.launch.subrenderWorkers=[int](Get-ComboValue $script:Controls.subrenderWorkers)
        $script:Config.launch.dlssPreset=(Get-ComboValue $script:Controls.dlssPreset)
        $script:Config.launch.shaderPrepMode=(Get-ComboValue $script:Controls.shaderPrepMode)
        $script:Config.launch.perfOverlayMode=(Get-ComboValue $script:Controls.perfOverlayMode)
        if ((Get-ComboValue $script:Controls.rt) -eq 'off' -and [string]$script:Config.launch.rt -ne 'off') {
            $rtAnswer = [System.Windows.MessageBox]::Show($script:Window,(Get-UiTranslation $(('Ray tracing « Désactivé » : Nebula Engine prévient que le jeu compte sur son ray tracing matériel pour l''éclairage et les reflets. Coupé, l''éclairage des intérieurs se casse (zones noires avec des points blancs, portes et meubles qui brillent) et le bloom brûle l''image (CHANGELOG de Nebula Engine, 0.4.5).' + [Environment]::NewLine + [Environment]::NewLine + 'Oui : le couper quand même.' + [Environment]::NewLine + 'Non : garder le ray tracing matériel.'))),(Get-UiTranslation $('Ray tracing')),[System.Windows.MessageBoxButton]::YesNo,[System.Windows.MessageBoxImage]::Warning)
            if ($rtAnswer -ne [System.Windows.MessageBoxResult]::Yes) { Select-Combo $script:Controls.rt 'hardware' }
        }
        $script:Config.launch.rt=(Get-ComboValue $script:Controls.rt)
        $script:Config.launch.gamePriority=(Get-ComboValue $script:Controls.gamePriority)
        $script:Config.launch.mipBias=(Get-ComboValue $script:Controls.mipBias)
        if($script:Controls.ContainsKey('shaderMath')){ $script:Config.launch.shaderMath=(Get-ComboValue $script:Controls.shaderMath) }
        if($script:Controls.ContainsKey('groundSharp')){ $script:Config.launch.groundSharp=(Get-ComboValue $script:Controls.groundSharp) }
        $script:Config.launch.vramReserveMb=[int](Get-ComboValue $script:Controls.vramReserveMb)
        if($script:Controls.ContainsKey('dsInput')){ $script:Config.launch.dsInput=(Get-ComboValue $script:Controls.dsInput) }
        foreach($key in $script:LaunchToggleKeys){ if($script:Controls.ContainsKey($key)){ $script:Config.launch.$key=[bool]$script:Controls[$key].IsChecked } }
        $script:Config.launch.perfOverlay=[bool]($script:Controls.perfOverlay.IsChecked -and $script:Config.launch.perfOverlayMode -ne 'off')
        Save-Json $script:ConfigPath $script:Config
        $mfgConfigPath=Join-Path $script:CoreRoot 'RTXMFG-Universal.json'
        if($script:Controls.ContainsKey('useMfgUnlocker') -and [bool]$script:Controls.useMfgUnlocker.IsChecked -and (Test-Path -LiteralPath (Join-Path $script:CoreRoot 'mfg\MFGUnlocker.dll')) -and $ini.frame_generator -eq 'dlss' -and $ini.frame_generation -match '^[2-4]x$') {
            # "Comme la Frame Generation" must track 2x/3x/4x changes made in game.
            # Fixed 5x/6x remain MFG-Unlocker's own modes, with the title requesting 2x.
            $followGame=[string]$script:Config.launch.mfgMultiplier -notin @('5','6')
            $desiredMultiplier=if($followGame){[int]$ini.frame_generation.Substring(0,1)}else{[int]$script:Config.launch.mfgMultiplier}
            $desiredMode=if($followGame){'follow'}else{'fixed'}
            if(-not $followGame) { $ini.frame_generation='2x'; if($script:Controls.ContainsKey('frame_generation')) { Select-Combo $script:Controls.frame_generation '2x' } }
            if(Set-MfgUnlockerChoice $mfgConfigPath $followGame $desiredMultiplier (Join-Path $script:ConfigBackupPath "mfg-settings-$stamp.json")) { Write-NebulaLog ('MFG-Unlocker : ' + $desiredMode + ' ' + $desiredMultiplier + 'x, un seul générateur (DLSS)') }
        }
        Write-PictureIni $ini; $script:Ini=Read-Ini $script:SettingsPath; $script:ConsoleExtras=@{}
        Write-NebulaLog ('Réglages appliqués (' + $ini.Count + ' valeurs). ' + $guard.Summary)
        return $true
    } catch { Message ("Échec de lʼapplication : " + $_.Exception.Message) 'Erreur de configuration' 'Error'; return $false }
}

# MFG-Unlocker reads this file beside the engine, never in the game's folder (Nebula wrote it there up to 1.26.0).
# Its other values are kept. With DLSS chosen, its XeSS generator is turned off: both were loaded on the card at once.
# MFG-Unlocker's own shortcuts work while playing. Found on 2026-12-23: Enter was « 4x » and Down « 2x », so each « OK » in a
# menu forced 4x (23 real frames per second instead of 27), and its panel opened on Backspace, Zenix's « back ».
# Shortcuts on keys the game uses are taken away before the launch; the panel moves to End. Others are kept.
$script:GameKeyCodes = @(0x08,0x09,0x0D,0x10,0x11,0x12,0x1B,0x20,0x25,0x26,0x27,0x28) + (0x41..0x5A)
function Get-SafeMfgShortcuts([string]$Text) {
    $out = New-Object 'System.Collections.Generic.List[string]'; $removed = New-Object 'System.Collections.Generic.List[string]'
    $section = ''; $toggle = $false
    foreach ($line in ($Text -replace "`r`n","`n").TrimEnd("`n").Split("`n")) {
        if ($line -match '^\s*\[(.+)\]\s*$') {
            if ($section -eq 'Overlay' -and -not $toggle) { $out.Add('ToggleKey=35'); $removed.Add('ToggleKey'); $toggle = $true }
            $section = $Matches[1]
        } elseif ($line -match '^\s*([^=\s]+)\s*=\s*(0x[0-9A-Fa-f]+|\d+)\s*$' -and ($section -eq 'Keybinds' -or $Matches[1] -eq 'ToggleKey')) {
            $name = $Matches[1]; $raw = $Matches[2]
            $code = $(if ($raw -like '0x*') { [Convert]::ToInt32($raw.Substring(2),16) } else { [int]$raw })
            $bad = $script:GameKeyCodes -contains $code
            if ($name -eq 'ToggleKey') { $toggle = $true; if ($bad) { $out.Add('ToggleKey=35'); $removed.Add($name); continue } }
            elseif ($bad) { $removed.Add($name); continue }
        }
        $out.Add($line)
    }
    if ($section -eq 'Overlay' -and -not $toggle) { $out.Add('ToggleKey=35'); $removed.Add('ToggleKey') }
    return [pscustomobject]@{ Text=(($out -join "`r`n") + "`r`n"); Removed=@($removed) }
}
function Repair-MfgShortcuts {
    $path = Join-Path $script:CoreRoot 'RTX40MFG-UI.ini'
    if (-not (Test-Path -LiteralPath $path)) { return }
    try {
        $safe = Get-SafeMfgShortcuts ([IO.File]::ReadAllText($path))
        if ($safe.Removed.Count -eq 0) { return }
        Copy-Item -LiteralPath $path -Destination ($path + '.avant-nebula') -Force
        [IO.File]::WriteAllText($path,$safe.Text,$script:Utf8NoBom)
        Write-NebulaLog ('MFG-Unlocker : raccourcis retirés des touches du jeu (' + ($safe.Removed -join ', ') + ') ; son panneau s''ouvre avec la touche Fin.')
    } catch { Write-NebulaLog ('Raccourcis MFG-Unlocker non vérifiés : ' + $_.Exception.Message) }
}

function Set-MfgUnlockerChoice([string]$Path,[bool]$FollowGame,[int]$Multiplier,[string]$Backup) {
    $mode=if($FollowGame){'follow'}else{'fixed'}
    $config=$null
    if(Test-Path -LiteralPath $Path){ try { $config=Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json } catch { $config=$null } }
    if($null -eq $config){ $config=[pscustomobject]@{} }
    $wanted=[ordered]@{ followGame=$FollowGame; mode=$mode; multiplier=$Multiplier }
    if($null -ne $config.PSObject.Properties['xemfgStandalone']){ $wanted.xemfgStandalone=0 }
    $changed=$false
    foreach($key in $wanted.Keys){
        $now=$config.PSObject.Properties[$key]
        if($null -eq $now -or [string]$now.Value -ne [string]$wanted[$key]){ $changed=$true; $config | Add-Member -NotePropertyName $key -NotePropertyValue $wanted[$key] -Force }
    }
    if(-not $changed){ return $false }
    if(Test-Path -LiteralPath $Path){ Copy-Item -LiteralPath $Path -Destination $Backup -Force }
    # The unlocker reads plain UTF-8 without a mark.
    [IO.File]::WriteAllText($Path,($config | ConvertTo-Json -Compress),(New-Object System.Text.UTF8Encoding($false)))
    return $true
}

# One line per event in logs\nebula.log. No user name, no personal path: the profile folder is replaced.
# What other programs hold in the card's memory. Windows' « GPU Process Memory » counters can report more than the
# card has (seen: Discord « 10 GB » on an 8 GB card using 0.9 GB in all), so 1.19.0's list was wrong. Since 1.21.0 the
# card's real total (nvidia-smi) decides first; a program's figure over that total is thrown away.
$script:VramClosable = @('Discord','DiscordPTB','DiscordCanary','NVIDIA Overlay','NVIDIA Share')
$script:VramBrowsers = @('chrome','msedge','firefox','opera','opera_gx','brave','vivaldi')
function Get-GpuMemoryUsers([int]$MinMb = 300) {
    $list = New-Object System.Collections.Generic.List[object]
    if ($env:NEBULA_VRAM_CHECK -eq '0') { return $list }
    try {
        $samples = (Get-Counter '\GPU Process Memory(*)\Dedicated Usage' -ErrorAction Stop).CounterSamples
    } catch { Write-NebulaLog ('Vérification VRAM impossible : ' + $_.Exception.Message); return $list }
    $byName = @{}
    foreach ($s in $samples) {
        if ($s.CookedValue -lt 1MB) { continue }
        $m = [regex]::Match([string]$s.InstanceName,'pid_(\d+)'); if (-not $m.Success) { continue }
        $id = [int]$m.Groups[1].Value; if ($id -eq $PID) { continue }
        $proc = Get-Process -Id $id -ErrorAction SilentlyContinue; if ($null -eq $proc) { continue }
        $name = [string]$proc.ProcessName
        if ($name -in @('dwm','NebulaEngine','Nebula Engine','vodka','vodka-launcher','System','Idle','csrss')) { continue }
        if (-not $byName.ContainsKey($name)) { $byName[$name] = [pscustomobject]@{ Name=$name; Mb=0; Ids=(New-Object System.Collections.Generic.List[int]) } }
        $byName[$name].Mb += [math]::Round($s.CookedValue / 1MB)
        if (-not $byName[$name].Ids.Contains($id)) { $byName[$name].Ids.Add($id) }
    }
    foreach ($e in ($byName.Values | Sort-Object Mb -Descending)) { if ($e.Mb -ge $MinMb) { $list.Add($e) } }
    return $list
}

# Before Play on a card of 8 GB or less: says which programs hold the card's memory and, only on « Oui »,
# closes Discord and the NVIDIA overlay (both start again on their own; browsers are only named, so no tab is lost).
# Returns $false when the player cancels the launch.
function Get-CardMemoryMb {
    $smi = Join-Path $env:WINDIR 'System32\nvidia-smi.exe'
    if (-not (Test-Path -LiteralPath $smi)) { return -1 }
    try {
        $line = [string](@(& $smi '--query-gpu=memory.used' '--format=csv,noheader,nounits')[0])
        $mb = 0; if ([int]::TryParse($line.Trim(),[ref]$mb)) { return $mb }
    } catch { Write-NebulaLog ('Mémoire de la carte illisible : ' + $_.Exception.Message) }
    return -1
}

# A program's counter can pass what the card holds in all just now (part of it already moved to RAM) and still be the
# heaviest one: until 1.34.4 Roblox Studio (1.9 GB shown, 1.6 GB used in all) was dropped from the list for that.
# Only a figure larger than the whole card is nonsense (Discord « 10 GB » on 8 GB): that one is thrown away.
function Select-CardUsers($Users,[int]$CardMb,[int]$TotalMb) {
    foreach ($u in @($Users)) {
        if ($null -eq $u -or $u.Mb -gt $TotalMb) { continue }
        if ($u.Mb -gt $CardMb) { $u.Mb = $CardMb }
        $u
    }
}

# Heavy programs Nebula never closes itself (unsaved work): they are named so the player can close them.
function Get-HeavyVramText($Users) {
    $heavy = @($Users | Where-Object { $_.Mb -ge 500 -and $_.Name -notin $script:VramClosable -and $_.Name -notin $script:VramBrowsers })
    if ($heavy.Count -eq 0) { return '' }
    $names = @($heavy | ForEach-Object { $(if ($_.Name -like 'RobloxStudio*') { 'Roblox Studio' } else { $_.Name }) + ' (' + [Math]::Round($_.Mb / 1024,1) + ' Go)' })
    return 'À fermer toi-même après avoir enregistré ton travail : ' + ($names -join ', ') + '. Ouvert pendant le jeu, il prend la mémoire des textures : flou et saccades.'
}

# Windows' memory is checked whatever the card holds: in 1.34.3 this warning was skipped when the card had room.
function Confirm-Commit([string]$Commit) {
    if (-not $Commit) { return $true }
    $nl = [Environment]::NewLine
    $go = [System.Windows.MessageBox]::Show($script:Window,(Get-UiTranslation $($Commit + $nl + $nl + 'OK : lancer quand même.' + $nl + 'Annuler : revenir pour fermer un programme.')),(Get-UiTranslation $('Mémoire de Windows')),[System.Windows.MessageBoxButton]::OKCancel,[System.Windows.MessageBoxImage]::Warning)
    return ($go -eq [System.Windows.MessageBoxResult]::OK)
}

function Invoke-VramPreflight {
    $hw = $script:HardwareProfile
    $commit = Get-CommitIssue
    if ($commit) { Write-NebulaLog $commit }
    if ($null -eq $hw -or -not $hw.IsNvidiaRtx -or [int]$hw.VramGb -le 0 -or [int]$hw.VramGb -gt 8) { return (Confirm-Commit $commit) }
    if ($env:NEBULA_VRAM_CHECK -eq '0') { return (Confirm-Commit $commit) }
    # Windows and a normal desktop use about 1 GB: under 1.5 GB there is nothing worth closing.
    $cardMb = Get-CardMemoryMb
    if ($cardMb -lt 1536) { return (Confirm-Commit $commit) }
    $users = @(Select-CardUsers (Get-GpuMemoryUsers 300) $cardMb ([int]$hw.VramGb * 1024))
    if ($users.Count -eq 0) { return (Confirm-Commit $commit) }
    $closable = @($users | Where-Object { $_.Name -in $script:VramClosable })
    $browsers = @($users | Where-Object { $_.Name -in $script:VramBrowsers })
    $nl = [Environment]::NewLine
    $lines = ($users | Select-Object -First 6 | ForEach-Object { '  • ' + $_.Name }) -join $nl
    Write-NebulaLog ('Vérification VRAM avant lancement : ' + $cardMb + ' Mo utilisés en tout; ' + (($users | ForEach-Object { $_.Name + ' ' + $_.Mb + ' Mo' }) -join ', '))
    $heavyText = Get-HeavyVramText $users
    if ($commit) { $heavyText = $(if ($heavyText) { $heavyText + $nl + $nl + $commit } else { $commit }) }
    if ($heavyText -and $closable.Count -eq 0) {
        $go = [System.Windows.MessageBox]::Show($script:Window,(Get-UiTranslation $($heavyText + $nl + $nl + 'OK : lancer quand même.' + $nl + 'Annuler : revenir pour le fermer.')),(Get-UiTranslation $('Libérer la mémoire vidéo')),[System.Windows.MessageBoxButton]::OKCancel,[System.Windows.MessageBoxImage]::Warning)
        return ($go -eq [System.Windows.MessageBoxResult]::OK)
    }
    if ($closable.Count -eq 0) {
        if ($browsers.Count -gt 0) { Message ('Ces programmes gardent de la mémoire de ta carte graphique (' + [int]$hw.VramGb + ' Go) :' + $nl + $lines + $nl + $nl + 'Ferme ton navigateur avant de jouer : le jeu aura plus de mémoire vidéo, moins de saccades.') 'Mémoire vidéo' 'Information' }
        return $true
    }
    $text = 'Ta carte graphique (' + [int]$hw.VramGb + ' Go) a déjà ' + [Math]::Round($cardMb / 1024,1) + ' Go occupés avant le jeu. Programmes ouverts qui en utilisent :' + $nl + $lines + $nl + $nl + 'Oui : fermer ' + (($closable | ForEach-Object { $_.Name }) -join ' et ') + ' puis lancer (ils se rouvrent quand tu veux).' + $nl + 'Non : lancer sans rien fermer.' + $nl + 'Annuler : ne pas lancer.'
    if ($browsers.Count -gt 0) { $text += $nl + $nl + 'Ton navigateur n''est pas fermé (tu perdrais tes onglets) : ferme-le toi-même pour encore plus de mémoire.' }
    if ($heavyText) { $text += $nl + $nl + $heavyText }
    $answer = [System.Windows.MessageBox]::Show($script:Window,(Get-UiTranslation $($text)),(Get-UiTranslation $('Libérer la mémoire vidéo')),[System.Windows.MessageBoxButton]::YesNoCancel,[System.Windows.MessageBoxImage]::Question)
    if ($answer -eq [System.Windows.MessageBoxResult]::Cancel) { return $false }
    if ($answer -eq [System.Windows.MessageBoxResult]::Yes) {
        foreach ($e in $closable) {
            foreach ($id in $e.Ids) { try { Stop-Process -Id $id -ErrorAction Stop } catch { } }
            Get-Process -Name $e.Name -ErrorAction SilentlyContinue | ForEach-Object { try { $_.Kill() } catch { } }
        }
        Write-NebulaLog ('Mémoire vidéo : fermés avant le lancement (choix de l''utilisateur) : ' + (($closable | ForEach-Object { $_.Name }) -join ', '))
    }
    return $true
}

function Write-NebulaLog([string]$Text) {
    try {
        New-Item -ItemType Directory -Path $script:LogPath -Force | Out-Null
        $clean = $Text.Replace($env:USERPROFILE,'%USERPROFILE%')
        $path = Join-Path $script:LogPath 'nebula.log'
        if ((Test-Path -LiteralPath $path) -and (Get-Item -LiteralPath $path).Length -gt 1MB) { Move-Item -LiteralPath $path -Destination ($path + '.previous') -Force }
        [System.IO.File]::AppendAllText($path,(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + '  ' + $clean + [Environment]::NewLine,$script:Utf8NoBom)
    } catch { }
}
function Message([string]$Text,[string]$Title='Nebula Launcher',[string]$Icon='Information') {
    $Text = Get-UiTranslation $Text
    $Title = Get-UiTranslation $Title
    $image=switch($Icon) {
        'Warning' { [System.Windows.MessageBoxImage]::Warning }
        'Error' { [System.Windows.MessageBoxImage]::Error }
        default { [System.Windows.MessageBoxImage]::Information }
    }
    [void][System.Windows.MessageBox]::Show($script:Window,$Text,$Title,[System.Windows.MessageBoxButton]::OK,$image)
}

function Save-LocalSettings {
    Save-Json $script:LocalConfigPath $script:LocalSettings
}

function Test-ExistingVodkaPipelineCache([string]$CacheDir) {
    if ([string]::IsNullOrWhiteSpace($CacheDir)) { return $false }
    $pipelineIndex = Join-Path $CacheDir 'pipelines\created-pipelines.bin'
    if (-not (Test-Path -LiteralPath $pipelineIndex -PathType Leaf)) { return $false }
    try { return [bool]((Get-Item -LiteralPath $pipelineIndex).Length -gt 0) } catch { return $false }
}

function Get-VodkaSharedEnvironment {
    $engineFolders = Get-EngineFolders
    $launch = $script:Config.launch
    $iniNow = Read-Ini $script:SettingsPath
    $xessFg = $null
    if ([string]$iniNow.frame_generator -eq 'xess' -and [string]$iniNow.frame_generation -match '^([2-4])x$') { $xessFg = $Matches[1] }
    $mfgPath = Join-Path $script:CoreRoot 'mfg\MFGUnlocker.dll'
    $streamline = Join-Path $script:CoreRoot 'streamline'
    $modsDir = [string]$script:LocalSettings.modsDirectory
    $environment = [ordered]@{
        LARP_LOG='info'; NO_COLOR='1'
        LARP_GAME_DIR=[string]$script:Config.paths.gameDir
        LARP_CACHE_DIR=[string]$engineFolders.Cache
        LARP_SHADER_REPLACE=$(if([string]$launch.shaderMath -eq 'pure' -and (Test-EngineFeature 'LARP_SMALL_CARD_AHEAD')){'0'}else{[string]$engineFolders.Shaders})
        LARP_DATA_DIR=[string]$script:Config.paths.dataDir
        LARP_DLSS_PATH=(Join-Path $script:CoreRoot 'dlss')
        LARP_FSR_PATH=(Join-Path $script:CoreRoot 'fsr')
        LARP_XESS_PATH=(Join-Path $script:CoreRoot 'xess')
        LARP_STREAMLINE_DIR=$(if(Test-Path -LiteralPath $streamline){$streamline}else{$null})
        # XeSS frame generation replaces the DLSS multi-frame unlocker, as in the official launcher.
        LARP_MFG_UNLOCKER=$(if(-not $xessFg -and $launch.useMfgUnlocker -and (Test-Path -LiteralPath $mfgPath)){$mfgPath}else{$null})
        # Where settings.ini names no upscaler: DLSS, else FSR (since 2.1 the engine alone keeps the game's own). Older engines do so by
        # themselves, and would prepare every shader again for a variable they do not know.
        LARP_UPSCALER_AUTO=$(if(Test-EngineFeature 'LARP_UPSCALER_AUTO'){'1'}else{$null})
        LARP_RESOLUTION=$(Get-LaunchResolution $launch)
        LARP_RT=$(if([string]$launch.rt -eq 'off'){'off'}else{'hardware'})
        # DLSS 5 look (Nebula Engine 0.8.3+nr): the engine keeps the model's local tone at 0; Streamline's own default is 1.
        # 16x anisotropic filtering of the title's repeating surfaces (Nebula Engine, opt-in; adapted from the engine PR #4136).
        # Nebula Engine 0.9.1+: 16x by default; only « Filtres du jeu » is sent. Older engines read only '16'.
        LARP_ANISOTROPY=$(if([string]$launch.anisotropy -eq 'off'){'0'}elseif(-not ((Get-Command Test-EngineFeature -ErrorAction SilentlyContinue) -and (Test-EngineFeature 'for the Nebula launcher (built on Tequila')) -and [string]$launch.anisotropy -eq '16'){'16'}else{$null})
        # The name Nebula Engine reads since 1.8 (the one above did nothing there).
        LARP_ANISO_16=$(if([string]$launch.anisotropy -eq 'off'){'0'}else{'1'})
        # Nebula Engine 0.9.1+ uses NVIDIA's value (1) by default; older engines get it sent.
        LARP_NR_LOCAL_TONE=$(switch([string]$launch.nrLook){'balanced'{'0.5'}'discreet'{'0'}default{ if ((Get-Command Test-EngineFeature -ErrorAction SilentlyContinue) -and (Test-EngineFeature 'for the Nebula launcher (built on Tequila')) { $null } else { '1' } }})
        LARP_ULTRAWIDE=$(if($launch.ultrawide){'1'}else{'0'})
        LARP_MODS_DIR=$(if(-not [string]::IsNullOrWhiteSpace($modsDir)){$modsDir}else{$null})
        LARP_NO_MODS=$(if(-not $script:LocalSettings.modsEnabled){'1'}else{$null})
        LARP_MIP_BIAS=$(if(-not [string]::IsNullOrWhiteSpace([string]$launch.mipBias) -and [string]$launch.mipBias -ne 'default'){[string]$launch.mipBias}else{$null})
        # The title's own samplers in the programs of the ground and some objects, which no other setting reaches. Engine 2.1 and later: before,
        # the shaders made with it were not found again at the next start.
        # All passes but the fast maths (256, 512, 16384), as Radeon cards have it. Sent only when asked: it names other shaders.
        LARP_SHADER_OPT=$(if([string]$launch.shaderMath -in @('exact','pure') -and (Test-EngineFeature 'LARP_SMALL_CARD_AHEAD')){'0xFFFFBCFF'}else{$null})
        LARP_STATIC_SAMPLER_BIAS=$(if([string]$launch.groundSharp -in @('-0.5','-0.75','-1') -and (Test-EngineFeature 'LARP_SMALL_CARD_AHEAD')){[string]$launch.groundSharp}else{$null})
        # « 1 » writes a text for each draw and turns off barrier folding and late list closes; « hw » keeps the crash report without that.
        LARP_D3D12_DRED=$(if($launch.gpuCrashDiagnostics){'hw'}else{$null})
        LARP_DLSS_INT8=$(if(-not [string]::IsNullOrWhiteSpace([string]$launch.dlssInt8) -and [string]$launch.dlssInt8 -ne 'off'){[string]$launch.dlssInt8}else{$null})
        LARP_DLSS_INT8_DIR=$(if(-not [string]::IsNullOrWhiteSpace([string]$launch.dlssInt8) -and [string]$launch.dlssInt8 -ne 'off'){Join-Path $script:CoreRoot 'dlss-int8'}else{$null})
        # PlayStation input (the engine 0.7.0+): Native wins over SDL in the runtime, so SDL resets the HID preference.
        LARP_DUALSENSE=$(switch([string]$launch.dsInput){'native'{'native'}'sdl'{'auto'}default{$null}})
        LARP_DS_SDL=$(switch([string]$launch.dsInput){'native'{'0'}'sdl'{'1'}default{$null}})
    }
    return [pscustomobject]@{ Environment=$environment; XessFg=$xessFg }
}

function Invoke-PipelinePrewarm {
    $script:PipelinePrepStatus = 'Préparation Nebula Engine des pipelines prête.'
    if (-not (Test-Path -LiteralPath $script:CorePath) -or -not (Test-Path -LiteralPath $script:GameExe)) { $script:PipelinePrepStatus = 'Nebula Engine ou jeu non configuré; préparation ignorée.'; return }
    $cacheDir = [string](Get-EngineFolders).Cache
    if ([string]::IsNullOrWhiteSpace($cacheDir)) { $script:PipelinePrepStatus = 'Cache Nebula Engine introuvable; compilation à la demande.'; return }
    try { New-Item -ItemType Directory -Path $cacheDir -Force | Out-Null } catch { $script:PipelinePrepStatus = 'Cache Nebula Engine inaccessible; compilation à la demande.'; return }
    $gameStamp = 'unknown'
    try { $gameStamp = [string](Get-Item -LiteralPath $script:GameExe).LastWriteTimeUtc.Ticks } catch { }
    $coreStamp = 'unknown'
    try { $coreStamp = [string](Get-Item -LiteralPath $script:CorePath).LastWriteTimeUtc.Ticks } catch { }
    $mode = [string]$script:Config.launch.shaderPrepMode
    if ($mode -notin @('full','balanced','fast')) { $mode = 'balanced' }
    $vodkaPrepVersion = [version]'0.0.0'
    [void][version]::TryParse([string]$script:VodkaVersion,[ref]$vodkaPrepVersion)
    $effectiveMode = if ($vodkaPrepVersion -ge [version]'0.7.0') { $mode } else { 'full' }
    $signature = $script:HardwareProfile.GpuName + '|' + $script:HardwareProfile.DriverVersion + '|' + $gameStamp + '|' + $coreStamp + '|' + $effectiveMode
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { $key = ([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($signature)))).Replace('-','').Substring(0,16) } finally { $sha.Dispose() }
    $marker = Join-Path $cacheDir ('.nebula-pipelines-' + $key + '.ready')
    if (Test-Path -LiteralPath $marker) { $script:PipelinePrepStatus = 'Pipelines déjà préparés pour ce GPU, ce pilote et cette version du jeu.'; return }
    if (Test-ExistingVodkaPipelineCache -CacheDir $cacheDir) {
        try { [IO.File]::WriteAllText($marker,('Cache Nebula Engine existant détecté le ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + [Environment]::NewLine),[Text.UTF8Encoding]::new($false)) } catch { }
        $script:PipelinePrepStatus = 'Cache Nebula Engine existant réutilisé; seuls les éléments manquants seront compilés.'
        return
    }
    if ((Get-GameProcess).Count -gt 0) { $script:PipelinePrepStatus = 'Préparation ignorée car le jeu tourne déjà; compilation à la demande.'; return }
    $prepInfo = [pscustomobject]@{
        CorePath=$script:CorePath; CoreRoot=$script:CoreRoot; GameDir=[string]$script:Config.paths.gameDir
        DataDir=[string]$script:Config.paths.dataDir; CacheDir=$cacheDir; Jobs=[int]$script:HardwareProfile.CompileJobs; Mode=$effectiveMode; Version=[string]$vodkaPrepVersion
        LogDir=$script:LogPath; Marker=$marker; Environment=(Get-VodkaSharedEnvironment).Environment
    }
    New-Item -ItemType Directory -Path $script:LogPath -Force | Out-Null
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $outLog = Join-Path $script:LogPath ('pipeline-prewarm-' + $stamp + '.stdout.log')
    $errLog = Join-Path $script:LogPath ('pipeline-prewarm-' + $stamp + '.stderr.log')
    $form = New-Object System.Windows.Forms.Form
    $form.Text = (Get-UiTranslation $('Nebula - Préparation des pipelines'))
    $form.Width = 560; $form.Height = 170; $form.StartPosition = 'CenterScreen'; $form.FormBorderStyle = 'FixedDialog'
    $form.ControlBox = $false; $form.MaximizeBox = $false; $form.MinimizeBox = $false; $form.TopMost = $true
    $label = New-Object System.Windows.Forms.Label
    $label.Text = (Get-UiTranslation $('Préparation Nebula Engine ' + $effectiveMode + ' du cache shaders/pipelines. Le premier passage peut être long; le cache sera réutilisé ensuite.'))
    $label.AutoSize = $false; $label.Left = 22; $label.Top = 20; $label.Width = 500; $label.Height = 54
    $bar = New-Object System.Windows.Forms.ProgressBar
    $bar.Style = 'Marquee'; $bar.MarqueeAnimationSpeed = 24; $bar.Left = 22; $bar.Top = 88; $bar.Width = 500; $bar.Height = 22
    [void]$form.Controls.Add($label); [void]$form.Controls.Add($bar)
    $worker = New-Object System.ComponentModel.BackgroundWorker
    $doWork = {
        param($sender,$eventArgs)
        try {
            if ([version]$prepInfo.Version -ge [version]'0.7.0') {
                # Same flags as the the engine 0.7.6 launcher: Full = --pipelines, Balanced = --prepare-mode balanced, Fast = none.
                $argsText = 'prepare-shaders "' + $prepInfo.GameDir + '"' + $(switch($prepInfo.Mode){'balanced'{' --prepare-mode balanced'}'fast'{''}default{' --pipelines'}})
            } else {
                $argsText = 'prepare-shaders --pipelines --jobs ' + [string]$prepInfo.Jobs + ' "' + $prepInfo.GameDir + '"'
            }
            $psi = New-Object System.Diagnostics.ProcessStartInfo
            $psi.FileName = $prepInfo.CorePath; $psi.Arguments = $argsText; $psi.WorkingDirectory = $prepInfo.CoreRoot
            $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true; $psi.RedirectStandardOutput = $true; $psi.RedirectStandardError = $true
            foreach ($key in $prepInfo.Environment.Keys) {
                if ($null -eq $prepInfo.Environment[$key]) { [void]$psi.EnvironmentVariables.Remove($key) } else { $psi.EnvironmentVariables[$key] = [string]$prepInfo.Environment[$key] }
            }
            $proc = [System.Diagnostics.Process]::Start($psi)
            $stdoutTask = $proc.StandardOutput.ReadToEndAsync(); $stderrTask = $proc.StandardError.ReadToEndAsync()
            $proc.WaitForExit()
            $eventArgs.Result = [pscustomobject]@{ExitCode=$proc.ExitCode;Stdout=$stdoutTask.Result;Stderr=$stderrTask.Result;Error=''}
            $proc.Dispose()
        } catch { $eventArgs.Result = [pscustomobject]@{ExitCode=-1;Stdout='';Stderr='';Error=$_.Exception.Message} }
    }.GetNewClosure()
    $completed = {
        param($sender,$eventArgs)
        $result = $eventArgs.Result
        [IO.File]::WriteAllText($outLog,[string]$result.Stdout,[Text.UTF8Encoding]::new($false))
        [IO.File]::WriteAllText($errLog,([string]$result.Error + [Environment]::NewLine + [string]$result.Stderr),[Text.UTF8Encoding]::new($false))
        if ($result.ExitCode -eq 0) {
            [IO.File]::WriteAllText($prepInfo.Marker,((Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + [Environment]::NewLine),[Text.UTF8Encoding]::new($false))
            $script:PipelinePrepStatus = if ($prepInfo.Mode -eq 'fast') { 'Shaders traduits; les pipelines non préparés seront compilés à la demande.' } else { 'Préparation ' + $prepInfo.Mode + ' terminée; cache spécifique au GPU et au pilote.' }
        } else {
            $script:PipelinePrepStatus = 'Précompilation indisponible; Nebula Engine compilera les pipelines à la demande.'
        }
        $form.Close()
    }.GetNewClosure()
    $worker.add_DoWork($doWork); $worker.add_RunWorkerCompleted($completed)
    $shown = { param($sender,$eventArgs) $worker.RunWorkerAsync() }.GetNewClosure()
    $form.add_Shown($shown)
    [System.Windows.Forms.Application]::Run($form)
    $worker.Dispose(); $form.Dispose()
}

function Start-GameDirect {
    if(-not (Save-HomeChoice -Leaving)){return}
    if((Get-GameProcess).Count -gt 0){Message 'Le jeu tourne déjà. Ferme la session avant dʼen démarrer une autre.' 'Session en cours' 'Warning';return}
    if(Get-Process -Name 'vodka-launcher' -ErrorAction SilentlyContinue){Message 'L''ancien launcher Vodka est ouvert. Son site est abandonné et pourrait être repris par quelqu''un d''autre : ferme-le et supprime-le. Nebula n''en a pas besoin.' 'Ancien launcher ouvert' 'Warning';return}
    if(-not (Test-Path -LiteralPath $script:CorePath)){Request-EngineInstall 'Le jeu a besoin d''un moteur pour démarrer.';return}
    if($null -ne $script:EngineJob){Message 'Le moteur est en cours de mise à jour. Attends la fin, puis réessaie.' 'Moteur' 'Information';return}
    if(-not (Test-Path -LiteralPath $script:GameExe)){Message "Exécutable du jeu introuvable : $script:GameExe" 'Préparation impossible' 'Error';return}
    if(-not (Test-Path -LiteralPath (Join-Path $script:CoreRoot 'D3D12'))){Message 'Runtime Direct3D 12 Nebula Engine manquant. Le lancement est arrêté pour éviter un échec immédiat.' 'Runtime manquant' 'Error';return}
    if(-not (Test-Path -LiteralPath (Join-Path $script:CoreRoot 'shader-replace'))){Message 'Le dossier shader-replace Nebula Engine manque. Réinstalle les fichiers du runtime avant de lancer.' 'Runtime incomplet' 'Error';return}
    if(-not [string]::IsNullOrWhiteSpace([string]$script:LocalSettings.modsDirectory) -and -not (Test-Path -LiteralPath $script:LocalSettings.modsDirectory)){Message 'Le dossier de mods externe nʼexiste plus. Corrige-le dans la page Mods.' 'Pré-vérification' 'Warning';return}
    if($script:Controls.ContainsKey('upscaler') -and (Get-ComboValue $script:Controls.upscaler) -eq 'dlss' -and -not (Test-Path -LiteralPath (Join-Path $script:CoreRoot 'dlss'))){Message 'Runtime DLSS absent du dossier Nebula Engine. Vérifie les runtimes avant de lancer.' 'Runtime DLSS manquant' 'Error';return}
    if($script:Controls.ContainsKey('frame_generator') -and (Get-ComboValue $script:Controls.frame_generator) -eq 'dlss' -and (Get-ComboValue $script:Controls.frame_generation) -ne 'off' -and -not (Test-Path -LiteralPath (Join-Path $script:CoreRoot 'streamline'))){Message 'Streamline est absent. Installe ce runtime ou désactive Frame Generation avant de lancer.' 'Streamline manquant' 'Error';return}
    $frameSelection = if($script:Controls.ContainsKey('frame_generation')){Get-ComboValue $script:Controls.frame_generation}else{'off'}
    $frameGenerator = if($script:Controls.ContainsKey('frame_generator')){Get-ComboValue $script:Controls.frame_generator}else{'dlss'}
    $mfgPath = Join-Path $script:CoreRoot 'mfg\MFGUnlocker.dll'
    $mfgEnabled = $script:Controls.ContainsKey('useMfgUnlocker') -and [bool]$script:Controls.useMfgUnlocker.IsChecked -and (Test-Path -LiteralPath $mfgPath)
    $xeMfgReady = [string]$script:XeMfgStatus -like 'XeMFG prêt*'
    $frameGenSupported = $false
    if ($frameGenerator -eq 'dlss') { $frameGenSupported = [bool]($script:HardwareProfile.IsRtx40 -or $script:HardwareProfile.NativeMfg -or ($script:HardwareProfile.MfgUnlockerAvailable -and $mfgEnabled -and $xeMfgReady)) }
    elseif ($frameGenerator -eq 'fsr') { $frameGenSupported = [bool]$script:HardwareProfile.HasFsr }
    elseif ($frameGenerator -eq 'xess') { $frameGenSupported = [bool]($script:HardwareProfile.HasXeSsfG -and ($script:HardwareProfile.IsNvidiaRtx -or $script:HardwareProfile.IsIntelArc -or ($script:HardwareProfile.IsRadeonRdna2Plus -and $script:HardwareProfile.SupportsRadeonCore))) }
    if($frameSelection -ne 'off' -and -not $frameGenSupported) {
        Select-Combo $script:Controls.frame_generation 'off'
        Message 'Ce générateur ou ses runtimes ne sont pas confirmés pour cette carte et cette version de Nebula Engine. Nebula le désactive pour éviter un échec au démarrage.' 'Mode graphique compatible' 'Warning'
    } elseif($frameGenerator -eq 'dlss' -and $frameSelection -in @('3x','4x') -and -not ($script:HardwareProfile.NativeMfg -or ($script:HardwareProfile.MfgUnlockerAvailable -and (($mfgEnabled -and $xeMfgReady) -or (Test-MfgAuto))))) {
        Select-Combo $script:Controls.frame_generation '2x'
        Message 'Le mode multi-images choisi nécessite le MFG-Unlocker compatible ou une RTX 50 native. Nebula limite ce PC à 2×.' 'Frame Generation limitée' 'Warning'
    }
    $dlss5On = $script:Controls.ContainsKey('neural_rendering') -and (Get-ComboValue $script:Controls.neural_rendering) -eq 'on'
    # RTX 40: DLSS 5 and NVIDIA's own 2x work together once MFG-Unlocker is out; nothing to ask, F10 keeps both switches live.
    # Engine 1.3 and later: the player's 3x/4x is kept; the engine makes DLSS 5 wait above 2x and says so in F10.
    $dlss5Guarded = $dlss5On -and $script:HardwareProfile.IsRtx40 -and $frameGenerator -eq 'dlss' -and (Test-EngineDlss5Guard)
    if ($dlss5Guarded) {
        if ((Get-ComboValue $script:Controls.frame_generation) -in @('3x','4x')) { Write-NebulaLog 'DLSS 5 : en pause tant que la Frame Generation est au-dessus de 2x (protection de la carte).' }
    } elseif ($dlss5On -and $script:HardwareProfile.IsRtx40 -and (Test-Dlss5WithFrameGen '2x' $false) -and $frameGenerator -eq 'dlss') {
        if ((Get-ComboValue $script:Controls.frame_generation) -in @('3x','4x')) {
            Select-Combo $script:Controls.frame_generation '2x'
            Write-NebulaLog 'DLSS 5 : Frame Generation ramenée à 2x (au-dessus, le moteur met DLSS 5 en pause).'
        }
        $mfgEnabled = $false
    }
    if ($script:Controls.ContainsKey('neural_rendering') -and (Get-ComboValue $script:Controls.neural_rendering) -eq 'on' -and -not $dlss5Guarded -and -not (Test-Dlss5WithFrameGen (Get-ComboValue $script:Controls.frame_generation) $mfgEnabled)) {
        $fgAnswer = [System.Windows.MessageBox]::Show($script:Window,(Get-UiTranslation $(('DLSS 5 est activé, mais la Frame Generation (' + (Get-ComboValue $script:Controls.frame_generation) + ')' + $(if ($mfgEnabled) { ' et le MFG-Unlocker sont' } else { ' est' }) + ' aussi activés. Sur ta carte, Nebula Engine Beta met alors DLSS 5 en pause pour toute la partie (« paused for openNR with DLSS FG and MFG Unlocker ») : tu n''aurais pas DLSS 5.' + [Environment]::NewLine + [Environment]::NewLine + 'Oui : couper Frame Generation et MFG-Unlocker pour avoir DLSS 5.' + [Environment]::NewLine + 'Non : lancer quand même (sans DLSS 5).' + [Environment]::NewLine + 'Annuler : ne pas lancer.'))),(Get-UiTranslation $('DLSS 5 et Frame Generation')),[System.Windows.MessageBoxButton]::YesNoCancel,[System.Windows.MessageBoxImage]::Warning)
        if ($fgAnswer -eq [System.Windows.MessageBoxResult]::Cancel) { return }
        if ($fgAnswer -eq [System.Windows.MessageBoxResult]::Yes) {
            Select-Combo $script:Controls.frame_generation 'off'
            if ($script:Controls.ContainsKey('useMfgUnlocker')) { $script:Controls.useMfgUnlocker.IsChecked = $false }
            Write-NebulaLog 'DLSS 5 : Frame Generation et MFG-Unlocker coupés avant le lancement (choix de l''utilisateur).'
        }
    }
    # DLSS 5 on 8 GB: fitted to the card by itself (this used to ask, and « Oui » turned DLSS 5 off).
    if ($dlss5On) {
        $now = @{}
        foreach ($key in @('neural_rendering','neural_rendering_scale','neural_rendering_passes','neural_rendering_preset','texture_detail')) { $now[$key] = $(if ($script:Controls.ContainsKey($key)) { Get-ComboValue $script:Controls[$key] } else { [string]$script:Ini[$key] }) }
        $fit = Get-Dlss5Fit $now ([int]$script:HardwareProfile.VramGb)
        foreach ($key in $fit.Keys) { if ($script:Controls.ContainsKey($key)) { Select-Combo $script:Controls[$key] $fit[$key] } }
        if ($fit.Count -gt 0) { Write-NebulaLog ('DLSS 5 calé sur ' + [int]$script:HardwareProfile.VramGb + ' Go : ' + ((@($fit.Keys) | ForEach-Object { $_ + ' = ' + $fit[$_] }) -join ', ')) }
    }
    if(-not (Invoke-VramPreflight)){return}
    Repair-MfgShortcuts
    if(-not (Save-CurrentSettings)){return}
    # (Native prepares its own, in its own window.)
    if(-not (Test-NativeChosen)){Invoke-PipelinePrewarm}
    if($script:Controls.ContainsKey('modsEnabled')) {
        $script:LocalSettings.modsEnabled=[bool]$script:Controls.modsEnabled.IsChecked
        $script:LocalSettings.modsDirectory=[string]$script:Controls.modsDirectory.Text
        Save-LocalSettings
    }

    $ini=Read-Ini $script:SettingsPath
    $launch=$script:Config.launch
    $mfgPath=Join-Path $script:CoreRoot 'mfg\MFGUnlocker.dll'
    $shared=Get-VodkaSharedEnvironment
    $environment=[ordered]@{}
    foreach($key in $shared.Environment.Keys){ $environment[$key]=$shared.Environment[$key] }
    # Editions the user marked as owned in the the engine launcher (same Store IDs the official launcher sends).
    $owned=New-Object 'System.Collections.Generic.List[string]'
    if([bool]$launch.ultimateEdition){ [void]$owned.Add('9PN4LLBR8RCH') }
    if([bool]$launch.viceCityPack){ [void]$owned.Add('9PLVSSH8849X') }
    $ownedText=$(if($owned.Count -gt 0){$owned -join ','}else{$null})
    $playOnly=[ordered]@{
        LARP_MNK_BINDINGS=[string]$script:Config.paths.bindings
        LARP_XESS_FG=$shared.XessFg
        # Picture settings come from settings.ini in LARP_DATA_DIR (F10 can change them live); a variable would win over the file.
        LARP_FRAME_RATE=$null; LARP_UPSCALER=$null; LARP_UPSCALER_SCALE=$null; LARP_SHARPENING=$null
        LARP_FRAME_GENERATOR=$null; LARP_FRAME_GENERATION=$null; LARP_REFLEX=$null; LARP_TEXTURE_DETAIL=$null
        LARP_HDR=$null; LARP_DEPTH_OF_FIELD=$null; LARP_VIGNETTE=$null; LARP_AIM_VIGNETTE=$null; LARP_DARK_EDGES=$null; LARP_HEAT_HAZE=$null
        # Names older Nebula versions set that the engine does not read.
        LARP_RAY_TRACING=$null; LARP_MEMORY_SAVER=$null; LARP_ALLOW_TEARING=$null
        LARP_DLSS_PRESET=$(if($launch.dlssPreset -and $launch.dlssPreset -ne 'default' -and -not ([string]$launch.dlssPreset -match '^[A-E]$' -and (Test-EngineFeature 'LARP_PRESENT_GATE'))){[string]$launch.dlssPreset}else{$null})
        LARP_SUBRENDER_WORKERS=$(if([int]$launch.subrenderWorkers -ge 5){[string]$launch.subrenderWorkers}else{$null})
        LARP_KEEP_GRAPHICS_PIPELINES=$null
        LARP_ASYNC_COMPUTE=$(if($launch.asyncCompute){$null}else{'0'})
        LARP_LAZY_PIPELINES=$(if($launch.lazyPipelines){'1'}else{'0'})
        LARP_VSYNC=$(if($launch.vsync){'1'}else{$null})
        LARP_NO_TEARING=$(if($launch.allowTearing){$null}else{'1'})
        LARP_PERF_OVERLAY=$(if($launch.perfOverlay){if([string]$launch.perfOverlayMode -eq 'mini'){'mini'}else{'1'}}else{'0'})
        LARP_WEATHER_FIX=$(if($launch.weatherFix){'1'}else{$null})
        LARP_WEATHER=$(if([string]$launch.weatherMode -eq 'varied' -and (Test-EngineFeature 'LARP_WEATHER_VARIANCE')){'varied'}else{$null})
        # Unset when on, as in the official launcher: '1' would force the PS5 rumble curve on Xbox pads too.
        LARP_DS_TRIGGERS=$(if($launch.dsTriggers){$null}else{'0'})
        LARP_PARACHUTE_GUARD=$(if($launch.parachuteGuard){'1'}else{$null})
        VODKA_BATCH_DETILE=$(if($launch.batchDetile){'1'}else{$null})
        VODKA_SCOPED_BARRIERS=$(if($launch.scopedBarriers){'1'}else{$null})
        LARP_RAIN_FIX=$(if($launch.rainFix){'1'}else{$null})
        LARP_HEAP_DIRECT=$(if($launch.heapDirect){'1'}else{$null})
        LARP_RECORD_PRIORITY=$(if($launch.recordPriority){'1'}else{$null})
        LARP_TEXTURE_AT_CACHE=$(if($launch.textureAtCache){'1'}else{$null})
        LARP_ADAPTIVE_MIP_LIMITS=$(if($launch.adaptiveMipLimits){'1'}else{$null})
        LARP_INSTANCE_LIST_GUARD=$(if($launch.instanceListGuard){'1'}else{$null})
        LARP_FRAME_PACING=$(if($launch.framePacing){'1'}else{$null})
        LARP_FAST_SIM=$(if($launch.fastSim){'1'}else{$null})
        LARP_CARD_TIMES=$(if($launch.gpuTimes){'1'}else{$null})
        LARP_P11_SPLIT=$(if($launch.reflectionStripeFix){'0'}else{$null})
        LARP_DSTORAGE_PRIORITY=$(if($launch.dstoragePriorityMatch){'match'}else{$null})
        # Options of the official the engine launcher kept in this config (same field names): passed the same way.
        LARP_GAME_LANGUAGE=$(if(-not [string]::IsNullOrWhiteSpace([string]$launch.gameLanguage) -and [string]$launch.gameLanguage -ne 'auto'){[string]$launch.gameLanguage}else{$null})
        LARP_OWNED=$ownedText
        LARP_HIDE_PIPELINE_BANNER=$(if($launch.hidePipelineBanner){'1'}else{$null})
        LARP_DS_HAPTICS=$(if($null -ne $launch.dsHaptics -and -not $launch.dsHaptics){'0'}else{$null})
        LARP_DS_TRIGGER_STRENGTH=$(if([string]$ini.controller_trigger_strength -in @('','default') -and [string]$launch.dsTriggerStrength -in @('strong','medium','weak','off')){[string]$launch.dsTriggerStrength}else{$null})
        LARP_DS_LIGHTBAR=$(if(-not [string]::IsNullOrWhiteSpace([string]$launch.dsLightbar) -and [string]$launch.dsLightbar -ne 'dynamic'){[string]$launch.dsLightbar}else{$null})
        LARP_KEPT_MIPS_MB=$(if($launch.keptMipsMb -as [long]){[string]$launch.keptMipsMb}else{$null})
        LARP_DSTORAGE_CACHE_GB=$(if($null -ne $launch.dstorageCacheGb -and ($launch.dstorageCacheGb -as [long]) -ne $null){[string]$launch.dstorageCacheGb}else{$null})
        # Trial (1.32.0): with a file named essai-vram.txt beside runtime-config.json, the R11G11B10 targets share memory again,
        # about 200 MB less on the card (the log's « laid out » line says so). One blank: an empty list; unset, the engine isolates them.
        LARP_ALIAS_OWN=$(if(Test-Path -LiteralPath (Join-Path $script:AppDataPath 'essai-vram.txt') -PathType Leaf){' '}else{$null})
        LARP_OVERLAY_THEME=(Get-OverlayThemeEnv)
        # The engine's own texts are French or English.
        NEBULA_LANG=$(if($script:UiLanguage -eq 'fr'){$null}else{'en'})
    }
    foreach($key in $playOnly.Keys){ $environment[$key]=$playOnly[$key] }
    if($null -eq [Environment]::GetEnvironmentVariable('LARP_MOUSE_RAW_THREAD','Process') -and (Test-TrueKeysInstalled ([string]$script:Config.paths.gameDir))){ $environment['LARP_MOUSE_RAW_THREAD']='0' }
    switch (Get-FrameGenLoad ([string]$ini.neural_rendering -eq 'on') ([string]$ini.frame_generation) ([string]$ini.frame_generator) ($null -ne $environment['LARP_MFG_UNLOCKER']) $(if ($script:HardwareProfile.IsRtx40) { Test-MfgAuto } else { Test-Path -LiteralPath $mfgPath }) $script:HardwareProfile (Test-EngineDlss5Guard) ([string]$launch.mfgMultiplier -in @('5','6'))) {
        'drop' { $environment['LARP_MFG_UNLOCKER'] = $null; Write-NebulaLog 'DLSS 5 : MFG-Unlocker laissé de côté pour cette partie, Frame Generation NVIDIA 2x gardée.' }
        'load' {
            $environment['LARP_MFG_UNLOCKER'] = $mfgPath
            # Loaded by itself, it follows the game's own choice: never a 5x/6x left in its file.
            try { $null = Set-MfgUnlockerChoice (Join-Path $script:CoreRoot 'RTXMFG-Universal.json') $true $(if ([string]$ini.frame_generation -match '^([2-4])x$') { [int]$Matches[1] } else { 2 }) (Join-Path $script:ConfigBackupPath ('mfg-settings-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.json')) } catch { Write-NebulaLog ('MFG-Unlocker : fichier de choix non écrit : ' + $_.Exception.Message) }
            Write-NebulaLog 'MFG-Unlocker chargé : Frame Generation 2x, 3x et 4x au choix dans F10.'
        }
    }
    # Tequila's own default lets DLSS 5 run above 2x, a known GPU hang on RTX 20/30/40: the guard is always asked for.
    $environment['LARP_NR_DIRECT_LEGACY'] = '0'
    if ([string]$launch.mfgMultiplier -in @('5','6') -and $launch.useMfgUnlocker) { $environment['NEBULA_MFG_FIXED'] = [string]$launch.mfgMultiplier }
    # Values the engine would ignore are given their closest working equivalent for this session (the file is unchanged).
    $legacy=Get-LegacyConversion $ini
    foreach($key in $legacy.Environment.Keys){ $environment[$key]=[string]$legacy.Environment[$key] }
    if($legacy.Rt -eq 'off' -and [string]$launch.rt -ne 'off' -and [string]$ini.ray_tracing -eq 'off'){ $environment['LARP_RT']='off' }
    if($legacy.Notes.Count -gt 0){ Write-NebulaLog ('Conversion Nebula au lancement : ' + ($legacy.Notes -join ' | ')) }
    $guards=Get-EngineProtections ([string]$script:HardwareProfile.GpuName)
    foreach($key in $guards.Keys){ if($null -eq $environment[$key] -and $null -eq [Environment]::GetEnvironmentVariable($key,'Process')){ $environment[$key]=$guards[$key]; Write-NebulaLog ('Protection Nebula ajoutée au moteur : ' + $key + '=' + $guards[$key]) } }
    $stamp=Get-Date -Format 'yyyyMMdd-HHmmss-fff'
    try { Add-CareEnvironment $environment "vodka-$stamp.stderr.log" } catch { Write-NebulaLog ('Corrections non ajoutées : ' + $_.Exception.Message) }
    Add-NativeEnvironment $environment $stamp
    try { Save-DirectStart $environment; [void](Update-DirectCopy) } catch { Write-NebulaLog ('Exe du jeu non mis à jour : ' + $_.Exception.Message) }
    $oldEnvironment=@{}
    foreach($key in $environment.Keys) {
        $oldEnvironment[$key]=[Environment]::GetEnvironmentVariable($key,'Process')
    }
    try {
        foreach($key in $environment.Keys) {
            if($null -eq $environment[$key]){[Environment]::SetEnvironmentVariable($key,$null,'Process')}
            else{[Environment]::SetEnvironmentVariable($key,[string]$environment[$key],'Process')}
        }
        New-Item -ItemType Directory -Path $script:LogPath -Force | Out-Null
        $outLog=Join-Path $script:LogPath "vodka-$stamp.stdout.log"
        $errLog=Join-Path $script:LogPath "vodka-$stamp.stderr.log"
        $arguments='run "' + $script:GameExe + '" --execute --console ' + [string]$launch.console
        if($launch.streamBudget -as [long]){ $arguments += ' --stream-budget ' + [long]$launch.streamBudget }
        $reserve=[int]$launch.vramReserveMb
        if($launch.cardBudget -as [long]){ $arguments += ' --card-budget ' + [long]$launch.cardBudget }
        elseif($reserve -gt 0 -and [int]$script:HardwareProfile.VramGb -gt 0){ $arguments += ' --card-budget ' + ([int]$script:HardwareProfile.VramGb * 1024 - $reserve) }
        $arguments += ' --'
        if($launch.skipIntro){$arguments += ' -skipToIIS'}
        $process=Start-HiddenCore $script:CorePath $arguments $script:CoreRoot $outLog $errLog
        $priorityNote=''
        $priority=[string]$launch.gamePriority
        if($priority -in @('abovenormal','high')) {
            # Only the engine's process Nebula just started is touched, and only for this session.
            try {
                $process.PriorityClass=$(if($priority -eq 'high'){[System.Diagnostics.ProcessPriorityClass]::High}else{[System.Diagnostics.ProcessPriorityClass]::AboveNormal})
                $priorityNote=[Environment]::NewLine + 'Priorité processeur : ' + $(if($priority -eq 'high'){'haute'}else{'au-dessus de la normale'})
            } catch { $priorityNote=[Environment]::NewLine + 'Priorité processeur non appliquée : ' + $_.Exception.Message }
        }
        Write-NebulaLog ("Lancement Nebula Engine PID {0} console={1} rt={2} priorité={3} upscaler={4} mode={5} fg={6}" -f $process.Id,[string]$launch.console,$environment.LARP_RT,$priority,[string]$ini.upscaler,[string]$ini.upscaler_mode,[string]$ini.frame_generation)
        if($priorityNote){ Write-NebulaLog ($priorityNote.Trim()) }
        try { Start-CareWatch $process } catch { Write-NebulaLog ('Bilan de fin de partie non armé : ' + $_.Exception.Message) }
        # (Its figures come from the classic version's log; native has the F9 panel.)
        if($launch.fpsCounter -and -not (Test-NativeChosen)){ try { Start-FpsCounter $process $errLog } catch { Write-NebulaLog ('Compteur FPS non démarré : ' + $_.Exception.Message) } }
        try { Set-NebulaCardUse $true } catch { }
        try { Compress-NebulaMemory } catch { }
        if($launch.autoMinimize){$script:Window.WindowState='Minimized'}
        else { Message ("Nebula a démarré le jeu directement avec le cœur Nebula Engine. PID " + $process.Id + $priorityNote + [Environment]::NewLine + "Journaux : " + $script:LogPath) 'Lancement direct' 'Information' }
    } catch {
        Message ("Échec du lancement direct : " + $_.Exception.Message) 'Lancement échoué' 'Error'
    } finally {
        foreach($key in $environment.Keys) {
            if($null -eq $oldEnvironment[$key]){[Environment]::SetEnvironmentVariable($key,$null,'Process')}
            else{[Environment]::SetEnvironmentVariable($key,[string]$oldEnvironment[$key],'Process')}
        }
    }
}

function Refresh-Saves {
    if($null -eq $script:SaveList){return}
    $script:SaveList.Items.Clear()
    New-Item -ItemType Directory -Path $script:SaveBackupPath -Force | Out-Null
    foreach($file in (Get-ChildItem -LiteralPath $script:SaveBackupPath -Filter 'GTA6-save-*.zip' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)){
        $it=New-Object System.Windows.Controls.ListBoxItem
        $it.Content=(Get-UiTranslation $(('{0:dd/MM/yyyy HH:mm}  •  {1:N1} Mo' -f $file.LastWriteTime,($file.Length/1MB)))); $it.Tag=$file.FullName
        [void]$script:SaveList.Items.Add($it)
    }
}

function Create-SaveBackup([switch]$Quiet) {
    if(-not (Test-Path -LiteralPath $script:SaveRoot)){Message "Dossier absent : $script:SaveRoot" 'Sauvegardes' 'Warning';return}
    if((Get-GameProcess).Count -gt 0){Message 'Ferme le jeu avant de créer une archive pour garantir un point de sauvegarde cohérent.' 'Jeu encore ouvert' 'Warning';return}
    if((Get-ChildItem -LiteralPath $script:SaveRoot -Recurse -File -ErrorAction SilentlyContinue | Measure-Object).Count -eq 0){Message 'Aucune sauvegarde trouvée dans le dossier Nebula Engine.' 'Sauvegardes' 'Warning';return}
    try {
        New-Item -ItemType Directory -Path $script:SaveBackupPath -Force | Out-Null
        $name='GTA6-save-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.zip'
        $target=Join-Path $script:SaveBackupPath $name
        [System.IO.Compression.ZipFile]::CreateFromDirectory($script:SaveRoot,$target,[System.IO.Compression.CompressionLevel]::Optimal,$false)
        Refresh-Saves
        if(-not $Quiet){Message "Point de sauvegarde créé : $name"}
        return $target
    } catch { Message ("Échec de la sauvegarde : " + $_.Exception.Message) 'Sauvegarde échouée' 'Error' }
}

function Restore-SaveBackup {
    if($null -eq $script:SaveList.SelectedItem){Message 'Choisis une archive à restaurer.' 'Restauration' 'Warning';return}
    if((Get-GameProcess).Count -gt 0){Message 'Ferme le jeu avant de restaurer une sauvegarde.' 'Jeu encore ouvert' 'Warning';return}
    $answer=[System.Windows.MessageBox]::Show($script:Window,(Get-UiTranslation $('La progression actuelle sera remplacée. Nebula va dʼabord créer une copie de sécurité. Continuer ?')),(Get-UiTranslation $('Confirmer la restauration')),'YesNo','Warning')
    if($answer -ne 'Yes'){return}
    $sourceArchive=[string]$script:SaveList.SelectedItem.Tag
    $archive=Create-SaveBackup -Quiet
    if(-not $archive){return}
    try {
        $stamp=Get-Date -Format 'yyyyMMdd-HHmmss'
        $stage=$script:SaveRoot + '.restore-stage-' + $stamp
        $prior=$script:SaveRoot + '.before-restore-' + $stamp
        New-Item -ItemType Directory -Path $stage -Force | Out-Null
        Expand-Archive -LiteralPath $sourceArchive -DestinationPath $stage -Force
        if(Test-Path -LiteralPath $script:SaveRoot){[System.IO.Directory]::Move($script:SaveRoot,$prior)}
        try {[System.IO.Directory]::Move($stage,$script:SaveRoot)}
        catch {if(Test-Path -LiteralPath $prior){[System.IO.Directory]::Move($prior,$script:SaveRoot)};throw}
        Message 'Sauvegarde restaurée. Lʼétat précédent reste dans une archive et un dossier de retour.'
    } catch { Message ("Échec de restauration : " + $_.Exception.Message) 'Restauration échouée' 'Error' }
}

function Page-Saves {
    [void]$script:Stack.Children.Add((Header 'PROGRESSION / RESTORE POINTS' 'Tes sauvegardes, à lʼabri.' 'Archives locales du dossier de progression Nebula Engine.'))
    $card=Panel 22; $body=New-Object System.Windows.Controls.StackPanel
    [void]$body.Children.Add((Txt 'POINTS DE RESTAURATION' 15 '#EEF4FA' 'SemiBold'))
    $script:SaveList=New-Object System.Windows.Controls.ListBox; Set-RoundBox $script:SaveList; $script:SaveList.Height=250; $script:SaveList.Margin=[System.Windows.Thickness]::new(0,12,0,12)
    $script:SaveList.Background=[System.Windows.Media.SolidColorBrush]::new((Get-Surface 22)); $script:SaveList.BorderThickness=[System.Windows.Thickness]::new(0); $script:SaveList.Padding=[System.Windows.Thickness]::new(8); $script:SaveList.Foreground=Brush '#E1EAF2'; $script:SaveList.BorderBrush=Brush '#2B3C4F'
    [void]$body.Children.Add($script:SaveList)
    $actions=New-Object System.Windows.Controls.WrapPanel
    [void]$actions.Children.Add((Button 'CRÉER UNE SAUVEGARDE' { Create-SaveBackup } $true))
    [void]$actions.Children.Add((Button 'RESTAURER LE POINT CHOISI' { Restore-SaveBackup }))
    [void]$actions.Children.Add((Button 'OUVRIR LES ARCHIVES' { Start-Process explorer.exe $script:SaveBackupPath }))
    [void]$body.Children.Add($actions)
    [void]$body.Children.Add((Txt 'Une restauration est bloquée pendant que le jeu tourne. Avant le remplacement, Nebula crée une archive de sécurité.' 11 '#A8B7C6'))
    [void]$body.Children.Add((Txt ('Source : ' + $script:SaveRoot) 9 '#73869A'))
    $card.Child=$body; [void]$script:Stack.Children.Add($card); Refresh-Saves
}

function Refresh-ModFiles {
    if($null -eq $script:ModsList){return}
    $script:ModsList.Items.Clear()
    if(-not (Test-Path -LiteralPath $script:ModsRoot)){
        $script:ModsList.Items.Add((Get-UiTranslation 'Aucun dossier mods trouvé; il sera créé à la demande.')) | Out-Null
        return
    }
    $files=@(Get-ChildItem -LiteralPath $script:ModsRoot -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in @('.dll','.asi') })
    if($files.Count -eq 0){$script:ModsList.Items.Add((Get-UiTranslation 'Aucun module .dll ou .asi détecté.')) | Out-Null;return}
    foreach($file in $files){
        $label = $file.Extension.ToUpperInvariant() + '  •  ' + $file.Name
        $known = switch -Regex ($file.Name) { '^Zenix\.asi$' { 'menu Zenix ' + (Get-ZenixAsiVersion $file.FullName) } '^ViceHook\.dll$' { 'chargeur de Zenix' } '(?i)menyoo' { 'Menyoo' } '(?i)truekeys' { 'TrueKeys' } default { $null } }
        if (-not $known) { $v = [string]$file.VersionInfo.ProductName; if ($v) { $known = $v.Trim() + ' ' + [string]$file.VersionInfo.ProductVersion } }
        if ($known) { $label += '  —  ' + (Get-UiTranslation $known.Trim()) }
        $label += '  •  ' + $file.LastWriteTime.ToString('dd/MM/yyyy')
        $script:ModsList.Items.Add($label) | Out-Null
    }
    foreach($dir in @(Get-ChildItem -LiteralPath $script:ModsRoot -Directory -ErrorAction SilentlyContinue)){ $script:ModsList.Items.Add(((Get-UiTranslation 'DOSSIER  •') + '  ' + $dir.Name + '  —  ' + @(Get-ChildItem -LiteralPath $dir.FullName -Recurse -File -ErrorAction SilentlyContinue).Count + ' ' + (Get-UiTranslation 'fichier(s) de données'))) | Out-Null }
}

function Get-ModSummary {
    if (-not (Test-Path -LiteralPath $script:ModsRoot)) { return 'aucun dossier mods' }
    $files = @(Get-ChildItem -LiteralPath $script:ModsRoot -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in @('.dll','.asi') })
    if ($files.Count -eq 0) { return 'aucun mod' }
    $zen = $files | Where-Object Name -EQ 'Zenix.asi' | Select-Object -First 1
    return ($files.Count.ToString() + ' module(s)' + $(if ($zen) { ' dont Zenix ' + (Get-ZenixAsiVersion $zen.FullName) } else { '' }))
}

$script:ZenixVersionCache = @{}
# While the game runs, Nebula's window is drawn by the processor: its share of the card goes back to the game.
function Set-NebulaCardUse([bool]$Release) {
    $handle = [Windows.Interop.WindowInteropHelper]::new($script:Window).Handle
    $source = if($handle -ne [IntPtr]::Zero){ [Windows.Interop.HwndSource]::FromHwnd($handle) }
    if($null -eq $source -or $null -eq $source.CompositionTarget){ return }
    $source.CompositionTarget.RenderMode = $(if($Release){[Windows.Interop.RenderMode]::SoftwareOnly}else{[Windows.Interop.RenderMode]::Default})
}
function Compress-NebulaMemory {
    if (-not ('NebulaMemory' -as [type])) {
        Add-Type -TypeDefinition 'using System; using System.Runtime.InteropServices; public static class NebulaMemory { [DllImport("psapi.dll")] public static extern bool EmptyWorkingSet(IntPtr h); }'
    }
    $before = [Diagnostics.Process]::GetCurrentProcess().WorkingSet64
    [GC]::Collect(); [GC]::WaitForPendingFinalizers(); [GC]::Collect()
    [void][NebulaMemory]::EmptyWorkingSet([Diagnostics.Process]::GetCurrentProcess().Handle)
    $proc = [Diagnostics.Process]::GetCurrentProcess(); $proc.Refresh()
    Write-NebulaLog ('RAM de Nebula rendue à Windows pendant le jeu : {0:N0} Mo -> {1:N0} Mo' -f ($before / 1MB),($proc.WorkingSet64 / 1MB))
}

function Get-ZenixAsiVersion([string]$Path) {
    # Zenix (Kerosene base) embeds "KEROSENE-VERSION:x.y.z:" in its binary.
    try {
        $item = Get-Item -LiteralPath $Path -ErrorAction Stop
        $stamp = $item.FullName + '|' + $item.Length + '|' + $item.LastWriteTimeUtc.Ticks
        if ($script:ZenixVersionCache.ContainsKey($stamp)) { return $script:ZenixVersionCache[$stamp] }
        $found = $null
        $stream = [IO.File]::Open($item.FullName,'Open','Read','ReadWrite')
        try {
            $buffer = New-Object byte[] 1048576; $tail = ''
            while (($read = $stream.Read($buffer,0,$buffer.Length)) -gt 0) {
                $chunk = $tail + [Text.Encoding]::ASCII.GetString($buffer,0,$read)
                $m = [regex]::Match($chunk,'KEROSENE-VERSION:([0-9]+\.[0-9]+\.[0-9]+(?:\.[0-9]+)?):')
                if ($m.Success) { $found = $m.Groups[1].Value; break }
                $tail = $chunk.Substring([Math]::Max(0,$chunk.Length - 48))
            }
        } finally { $stream.Dispose() }
        $script:ZenixVersionCache = @{ $stamp = $found }
        return $found
    } catch { }
    return $null
}

function Update-ZenixStatus {
    if($null -eq $script:ZenixStatusText){return}
    $asi=Join-Path $script:ModsRoot 'Zenix.asi'
    $hook=Join-Path $script:ModsRoot 'ViceHook.dll'
    $data=Join-Path $script:ModsRoot 'Zenix'
    $asiExpected=[string]$script:ZenixAsiSha256
    $hookExpected=[string]$script:ViceHookSha256
    if($asiExpected -notmatch '^[0-9a-fA-F]{64}$' -or $hookExpected -notmatch '^[0-9a-fA-F]{64}$') {
        $script:ZenixStatusText.Text=(Get-UiTranslation $('Le paquet autonome n''est pas inclus dans cette version de Nebula.'))
        return
    }
    if((Test-Path -LiteralPath $asi -PathType Leaf) -and (Test-Path -LiteralPath $hook -PathType Leaf) -and (Test-Path -LiteralPath $data -PathType Container)) {
        try {
            if((Get-FileSha256 $asi) -ieq $asiExpected -and (Get-FileSha256 $hook) -ieq $hookExpected) {
                $script:ZenixStatusText.Text=(Get-UiTranslation $('Installé • Zenix ' + $script:ZenixVersion + ' • Zenix.asi et ViceHook vérifiés (SHA-256).'))
                return
            }
            $installedVersion=Get-ZenixAsiVersion $asi
            $script:ZenixStatusText.Text=(Get-UiTranslation $('Zenix ' + $(if($installedVersion){$installedVersion}else{'de version inconnue'}) + ' est installé; Nebula contient Zenix ' + $script:ZenixVersion + '. Le bouton ci-dessous le remplace après sauvegarde.'))
            return
        } catch { $script:ZenixStatusText.Text=(Get-UiTranslation $('Zenix est présent; la vérification SHA-256 a échoué.')); return }
    }
    $script:ZenixStatusText.Text=(Get-UiTranslation $('Pas encore installé dans le dossier mods de Nebula Engine.'))
}

function Install-ZenixStandalone {
    $packageHash=[string]$script:ZenixPackageSha256
    $asiExpected=[string]$script:ZenixAsiSha256
    $hookExpected=[string]$script:ViceHookSha256
    if($packageHash -notmatch '^[0-9a-fA-F]{64}$' -or $asiExpected -notmatch '^[0-9a-fA-F]{64}$' -or $hookExpected -notmatch '^[0-9a-fA-F]{64}$') {
        Message 'Cette compilation Nebula ne contient pas le paquet Zenix autonome.' 'Zenix indisponible' 'Warning'; return
    }
    if(-not [bool]$script:LocalSettings.modsEnabled) {
        Message 'Le chargement des mods est désactivé dans Nebula. Aucun fichier n''a été installé; active-le puis réessaie.' 'Mods désactivés' 'Warning'; return
    }
    $processNames=@([IO.Path]::GetFileNameWithoutExtension($script:CorePath),[IO.Path]::GetFileNameWithoutExtension($script:GameExe)) | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Select-Object -Unique
    foreach($processName in $processNames) {
        if(Get-Process -Name $processName -ErrorAction SilentlyContinue) {
            Message 'Ferme le jeu et Nebula Engine avant d''installer Zenix. Aucun fichier n''a été modifié.' 'Jeu en cours' 'Warning'; return
        }
    }
    if(-not (Test-EnginePresent)) {
        Request-EngineInstall 'Zenix s''installe dans le dossier du moteur.'; return
    }
    $package=Join-Path $script:AppDataPath 'mods\ZenixPackage.zip'
    $packageHashFile=Join-Path $script:AppDataPath 'mods\ZenixPackage.sha256'
    if(-not (Test-Path -LiteralPath $package -PathType Leaf) -or -not (Test-Path -LiteralPath $packageHashFile -PathType Leaf)) {
        Message 'Le paquet Zenix intégré est incomplet. Mets à jour Nebula puis réessaie.' 'Paquet Zenix absent' 'Error'; return
    }
    if((Get-FileSha256 $package) -ine $packageHash -or (Get-Content -LiteralPath $packageHashFile -Raw).Trim() -ine $packageHash) {
        Message 'Le contrôle SHA-256 du paquet Zenix a échoué. Aucun fichier du jeu n''a été modifié.' 'Vérification Zenix' 'Error'; return
    }

    $staging=Join-Path $script:AppDataPath ('zenix-staging-' + [guid]::NewGuid().ToString('N'))
    try { Expand-Archive -LiteralPath $package -DestinationPath $staging -Force } catch {
        Message ('Impossible d''ouvrir le paquet Zenix : ' + $_.Exception.Message) 'Paquet Zenix invalide' 'Error'; return
    }
    try {
        $sourceAsi=Join-Path $staging 'mods\Zenix.asi'
        $sourceHook=Join-Path $staging 'mods\ViceHook.dll'
        $sourceData=Join-Path $staging 'mods\Zenix'
        if(-not (Test-Path -LiteralPath $sourceAsi -PathType Leaf) -or -not (Test-Path -LiteralPath $sourceHook -PathType Leaf) -or -not (Test-Path -LiteralPath $sourceData -PathType Container) -or
           (Get-FileSha256 $sourceAsi) -ine $asiExpected -or (Get-FileSha256 $sourceHook) -ine $hookExpected) {
            Message 'Le contenu du paquet Zenix ne correspond pas à ses empreintes. Aucun fichier du jeu n''a été modifié.' 'Paquet Zenix invalide' 'Error'; return
        }
        if(Test-Path -LiteralPath (Join-Path $script:ModsRoot 'Kerosene.asi') -PathType Leaf) {
            Message 'Un ancien Kerosene.asi est encore dans le dossier mods. Mets ce fichier de côté avant installation de Zenix, pour éviter deux menus basés sur la même base.' 'Menu en double' 'Warning'; return
        }

        New-Item -ItemType Directory -Path $script:ModsRoot -Force | Out-Null
        $stamp=Get-Date -Format 'yyyyMMdd-HHmmss'
        $backupRoot=Join-Path $script:CoreRoot ('Nebula-Zenix-backups\' + $stamp)
        $destAsi=Join-Path $script:ModsRoot 'Zenix.asi'
        $destHook=Join-Path $script:ModsRoot 'ViceHook.dll'
        $keepAsi=$false
        if(Test-Path -LiteralPath $destAsi -PathType Leaf) {
            $have=$null; $new=$null
            if([version]::TryParse([string](Get-ZenixAsiVersion $destAsi),[ref]$have) -and [version]::TryParse([string](Get-ZenixAsiVersion $sourceAsi),[ref]$new)) { $keepAsi=$have -gt $new }
        }
        foreach($file in @(@{Source=$sourceAsi;Destination=$destAsi},@{Source=$sourceHook;Destination=$destHook})) {
            $replaceBackup=$null
            if(Test-Path -LiteralPath $file.Destination -PathType Leaf) {
                if((Get-FileSha256 $file.Destination) -ieq (Get-FileSha256 $file.Source)){continue}
                # A newer Zenix than the one in this launcher stays: this button once put 1.36.1 back over 1.37.0.
                if($keepAsi -and $file.Destination -eq $destAsi){continue}
                New-Item -ItemType Directory -Path $backupRoot -Force | Out-Null
                $replaceBackup=Join-Path $backupRoot ([IO.Path]::GetFileName($file.Destination))
            }
            $stagedFile=$file.Destination + '.new'
            try {
                Copy-Item -LiteralPath $file.Source -Destination $stagedFile -Force
                if($replaceBackup){[IO.File]::Replace($stagedFile,$file.Destination,$replaceBackup)}else{[IO.File]::Move($stagedFile,$file.Destination)}
            } catch {
                if(Test-Path -LiteralPath $stagedFile -PathType Leaf){Remove-Item -LiteralPath $stagedFile -Force -ErrorAction SilentlyContinue}
                throw
            }
        }

        $destData=Join-Path $script:ModsRoot 'Zenix'
        foreach($file in Get-ChildItem -LiteralPath $sourceData -File -Recurse) {
            $relative=$file.FullName.Substring($sourceData.Length).TrimStart('\')
            $target=Join-Path $destData $relative
            if($relative -match '^locales\\[^\\]+\.ini$' -and (Test-Path -LiteralPath $target -PathType Leaf)) {
                # Merge new locale keys, preserving the user's existing translations and comments.
                $known=@{}
                foreach($line in [IO.File]::ReadAllLines($target)) {
                    $equals=$line.IndexOf('=')
                    if($equals -gt 0){$known[$line.Substring(0,$equals).Trim()]=$true}
                }
                $missing=@()
                foreach($line in [IO.File]::ReadAllLines($file.FullName)) {
                    $equals=$line.IndexOf('=')
                    if($equals -le 0){continue}
                    $key=$line.Substring(0,$equals).Trim()
                    if(-not $known.ContainsKey($key)){$missing+=$line;$known[$key]=$true}
                }
                if($missing.Count -gt 0) {
                    $localeBackup=Join-Path $backupRoot ('data\' + $relative)
                    New-Item -ItemType Directory -Path ([IO.Path]::GetDirectoryName($localeBackup)) -Force | Out-Null
                    Copy-Item -LiteralPath $target -Destination $localeBackup -Force
                    [IO.File]::AppendAllText($target,[Environment]::NewLine + [string]::Join([Environment]::NewLine,$missing),[Text.UTF8Encoding]::new($false))
                }
                continue
            }
            if(-not (Test-Path -LiteralPath $target -PathType Leaf)) {
                $parent=[IO.Path]::GetDirectoryName($target)
                New-Item -ItemType Directory -Path $parent -Force | Out-Null
                Copy-Item -LiteralPath $file.FullName -Destination $target
            }
        }

        $legacyPlugin=Join-Path $script:CoreRoot 'menyooStuff\plugins\Zenix.dll'
        $legacyHash='5ef42f50e104ad8843e07ac769c0c4628f29c7c92d8e3bc3d325d5ea36788818'
        if((Test-Path -LiteralPath $legacyPlugin -PathType Leaf) -and (Get-FileSha256 $legacyPlugin) -ieq $legacyHash) {
            New-Item -ItemType Directory -Path $backupRoot -Force | Out-Null
            Move-Item -LiteralPath $legacyPlugin -Destination (Join-Path $backupRoot 'Zenix-Menyoo-plugin.dll')
        }

        if((-not $keepAsi -and (Get-FileSha256 $destAsi) -ine $asiExpected) -or (Get-FileSha256 $destHook) -ine $hookExpected) {
            Message 'La vérification après copie a échoué. Les sauvegardes sont conservées.' 'Installation Zenix' 'Error'; return
        }
        Update-ZenixStatus; $null = Remove-OldVersions
        Message 'Zenix autonome est installé dans le dossier mods du jeu. En jeu : F4 au clavier ou R1 + flèche gauche sur la manette; Insert ouvre le panneau de performances Zenix et F10 le panneau graphique Nebula. Au premier lancement Zenix, ViceHook.ini sera sauvegardé et son rechargement clavier Insert désactivé; le combo manette reste actif. Aucun réglage graphique ni fichier Menyoo n''a été modifié.' 'Zenix installé' 'Information'
    } finally {
        if(Test-Path -LiteralPath $staging){Remove-Item -LiteralPath $staging -Recurse -Force -ErrorAction SilentlyContinue}
    }
}
function Page-Mods {
    [void]$script:Stack.Children.Add((Header 'MODS / ZENIX' 'Tes mods, sous contrôle.' 'Nebula installe Zenix comme menu autonome en jeu, indépendant de Menyoo.'))
    $card=Panel 22; $body=New-Object System.Windows.Controls.StackPanel
    [void]$body.Children.Add((Txt 'ZENIX · MODE HISTOIRE' 15 '#EEF4FA' 'SemiBold'))
    $script:ZenixStatusText=Txt '' 11 '#A9B8C6'
    [void]$body.Children.Add($script:ZenixStatusText)
    [void]$body.Children.Add((Txt 'Zenix est un menu de jeu autonome pour le mode histoire, sans Menyoo. Il se charge depuis le dossier mods du moteur Nebula. Ouverture : F4 au clavier (ou la touche choisie dans mods\Zenix\settings.ini), R1 + flèche gauche à la manette. Insert affiche le panneau de performances Zenix, F10 ouvre le panneau graphique Nebula.' 10 '#A9B8C6'))
    $zenixButtons=New-Object System.Windows.Controls.WrapPanel
    [void]$zenixButtons.Children.Add((Button 'INSTALLER / METTRE À JOUR ZENIX' { Install-ZenixStandalone } $true))
    [void]$zenixButtons.Children.Add((Button 'OUVRIR LE DOSSIER MODS Nebula Engine' {
        New-Item -ItemType Directory -Path $script:ModsRoot -Force | Out-Null
        Start-Process explorer.exe $script:ModsRoot
    }))
    [void]$body.Children.Add($zenixButtons)

    [void]$body.Children.Add((Txt 'DOSSIER MODS Nebula Engine' 15 '#EEF4FA' 'SemiBold'))
    [void]$body.Children.Add((Txt ('Nebula Engine charge les fichiers .dll et .asi depuis : ' + $script:ModsRoot) 10 '#A9B8C6'))
    $script:ModsList=New-Object System.Windows.Controls.ListBox; Set-RoundBox $script:ModsList
    $script:ModsList.Height=190; $script:ModsList.Margin=[System.Windows.Thickness]::new(0,10,0,12)
    $script:ModsList.Background=[System.Windows.Media.SolidColorBrush]::new((Get-Surface 22)); $script:ModsList.BorderThickness=[System.Windows.Thickness]::new(0); $script:ModsList.Padding=[System.Windows.Thickness]::new(8); $script:ModsList.Foreground=Brush '#E1EAF2'; $script:ModsList.BorderBrush=Brush '#2B3C4F'
    [void]$body.Children.Add($script:ModsList)
    $toggle=ToggleRow 'modsEnabled' 'Autoriser le chargement des mods' 'Désactiver pour lancer le jeu sans le chargeur de mods.' ([bool]$script:LocalSettings.modsEnabled)
    [void]$body.Children.Add($toggle)
    [void]$body.Children.Add((Txt 'Dossier de mods externe optionnel' 12 '#E1E9F1' 'SemiBold'))
    $pathRow=New-Object System.Windows.Controls.WrapPanel
    $pathBox=New-Object System.Windows.Controls.TextBox; Set-RoundBox $pathBox 10
    $pathBox.Text=[string]$script:LocalSettings.modsDirectory; $pathBox.Width=540; $pathBox.Height=34
    $pathBox.Margin=[System.Windows.Thickness]::new(0,5,8,8); $pathBox.Padding=[System.Windows.Thickness]::new(8,5,8,5)
    $pathBox.Background=[System.Windows.Media.SolidColorBrush]::new((Get-Surface 22)); $pathBox.BorderThickness=[System.Windows.Thickness]::new(0); $pathBox.Foreground=Brush '#E8F0F7'; $pathBox.BorderBrush=Brush '#34485C'
    $script:Controls['modsDirectory']=$pathBox
    [void]$pathRow.Children.Add($pathBox)
    [void]$pathRow.Children.Add((Button 'CHOISIR…' {
        $dialog=New-Object System.Windows.Forms.FolderBrowserDialog
        $dialog.Description='Choisis un dossier supplémentaire pour les mods Nebula Engine.'
        if($dialog.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK){$pathBox.Text=$dialog.SelectedPath}
    }))
    [void]$body.Children.Add($pathRow)
    $buttons=New-Object System.Windows.Controls.WrapPanel
    [void]$buttons.Children.Add((Button 'ACTUALISER LA LISTE' { Refresh-ModFiles }))
    [void]$buttons.Children.Add((Button 'OUVRIR LE DOSSIER MODS' {
        New-Item -ItemType Directory -Path $script:ModsRoot -Force | Out-Null
        Start-Process explorer.exe $script:ModsRoot
    }))
    [void]$buttons.Children.Add((Button 'ENREGISTRER' {
        $script:LocalSettings.modsEnabled=[bool]$script:Controls.modsEnabled.IsChecked
        $script:LocalSettings.modsDirectory=[string]$script:Controls.modsDirectory.Text
        if(-not [string]::IsNullOrWhiteSpace($script:LocalSettings.modsDirectory) -and -not (Test-Path -LiteralPath $script:LocalSettings.modsDirectory)) {
            Message 'Le dossier externe indiqué est introuvable. Vérifie le chemin avant de sauvegarder.' 'Chemin invalide' 'Warning'; return
        }
        Save-LocalSettings; Message 'Options des mods enregistrées pour le prochain lancement.'
    } $true))
    [void]$body.Children.Add($buttons)
    [void]$body.Children.Add((Txt 'Zenix agit uniquement en mode histoire. La DLL Menyoo installée par une ancienne version de Nebula sera sauvegardée uniquement si son empreinte correspond exactement; tes configurations restent intactes.' 11 '#D1A889'))
    $card.Child=$body; [void]$script:Stack.Children.Add($card); Refresh-ModFiles; Update-ZenixStatus
}
function Get-SaveSummary([string]$DataDir) {
    $saves=Join-Path $DataDir '7952987A\saves'
    if (-not (Test-Path -LiteralPath $saves -PathType Container)) { return 'aucune sauvegarde' }
    $files=@(Get-ChildItem -LiteralPath $saves -File -Recurse -ErrorAction SilentlyContinue)
    if ($files.Count -eq 0) { return 'aucune sauvegarde' }
    $latest=($files | Sort-Object LastWriteTime -Descending | Select-Object -First 1).LastWriteTime
    return ('{0} fichier(s) de sauvegarde, dernier le {1:dd/MM/yyyy HH:mm}' -f $files.Count,$latest)
}

function Switch-NebulaDataDir([string]$Target) {
    if ([string]::IsNullOrWhiteSpace($Target) -or -not (Test-Path -LiteralPath $Target -PathType Container)) { Message 'Ce dossier est introuvable. Rien nʼa été changé.' 'Dossier de données' 'Warning'; return }
    if ((Get-GameProcess).Count -gt 0) { Message 'Ferme le jeu avant de changer de dossier de données.' 'Jeu en cours' 'Warning'; return }
    $current=[string]$script:Config.paths.dataDir
    $question = 'Nebula utilisera désormais :' + [Environment]::NewLine + $Target + [Environment]::NewLine + [Environment]::NewLine + 'Sauvegardes de ce dossier : ' + (Get-SaveSummary $Target) + [Environment]::NewLine + 'Dossier actuel conservé tel quel : ' + $current + [Environment]::NewLine + [Environment]::NewLine + 'Aucun fichier nʼest copié, déplacé ni supprimé. Continuer ?'
    if ([System.Windows.MessageBox]::Show($script:Window,(Get-UiTranslation $($question)),(Get-UiTranslation $('Changer de dossier de données')),'YesNo','Question') -ne 'Yes') { return }
    $backupDir=Join-Path $script:AppDataPath 'config-backups'
    New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
    if (Test-Path -LiteralPath $script:ConfigPath) { Copy-Item -LiteralPath $script:ConfigPath -Destination (Join-Path $backupDir ('runtime-config-before-datadir-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.json')) }
    # Bindings follow the data folder only when they were the default file of the old folder.
    $oldBindings=[string]$script:Config.paths.bindings
    if ([string]::IsNullOrWhiteSpace($oldBindings) -or $oldBindings -ieq (Join-Path $current 'bindings.ini')) { $script:Config.paths | Add-Member -NotePropertyName bindings -NotePropertyValue (Join-Path $Target 'bindings.ini') -Force }
    $script:Config.paths | Add-Member -NotePropertyName previousDataDir -NotePropertyValue $current -Force
    $script:Config.paths | Add-Member -NotePropertyName dataDir -NotePropertyValue $Target -Force
    Save-Json $script:ConfigPath $script:Config
    $script:SettingsPath = Join-Path $Target '7952987A\settings.ini'
    $script:SaveRoot = Join-Path $Target '7952987A\saves'
    $script:Ini = Read-Ini $script:SettingsPath
    $script:DataDirDiverges = [bool]($script:VodkaLauncherDataDir -and ([IO.Path]::GetFullPath($script:VodkaLauncherDataDir).TrimEnd('\') -ine [IO.Path]::GetFullPath($Target).TrimEnd('\')))
    Write-NebulaLog ('Dossier de données changé : ' + $current + ' -> ' + $Target)
    Message ('Nebula utilise maintenant ' + $Target + '. Lʼancien dossier est intact; le bouton « Revenir » de la page Outils le rétablit.') 'Dossier de données'
    Set-Page 'tools'
}

function Add-HardwareProfile {
    $disabled=Panel 18; $d=New-Object System.Windows.Controls.StackPanel
    [void]$d.Children.Add((Txt 'PROFIL MATÉRIEL DÉTECTÉ' 13 '#FFBF98' 'Bold'))
    [void]$d.Children.Add((Txt $script:HardwareProfile.FeatureNote 11 '#A8B7C7'))
    [void]$d.Children.Add((Txt ('Détecté automatiquement • jeu : ' + [string]$script:Config.paths.gameDir + ' • ' + $script:EngineName + ' ' + $script:VodkaVersion + ' : ' + $script:CoreRoot + ' • mods : ' + (Get-ModSummary)) 10 '#929FB2'))
    $disabled.Child=$d; [void]$script:Stack.Children.Add($disabled)
    $limit=Panel 18; $limitBody=New-Object System.Windows.Controls.StackPanel
    [void]$limitBody.Children.Add((Txt ('PROFIL DISPONIBLE • ' + $script:HardwareProfile.Resolution + ' • FG ' + $script:HardwareProfile.FrameGeneration) 13 '#F0F5F9' 'SemiBold'))
    [void]$limitBody.Children.Add((Txt 'Nebula choisit un profil de lancement adapté au GPU détecté. Le jeu garde ses autres options; les changements sont sauvegardés avec retour arrière.' 11 '#B6C5D2'))
    $limit.Child=$limitBody; [void]$script:Stack.Children.Add($limit)
}

function Page-Tools {
    [void]$script:Stack.Children.Add((Header 'TOOLS / RUNTIME' 'Outils & chemins' 'Nebula installe, met à jour et vérifie le moteur et ses composants depuis cette page.'))
    $paths=Panel 20; $p=New-Object System.Windows.Controls.StackPanel
    [void]$p.Children.Add((Txt 'FICHIERS ACTIFS' 15 '#F0F5F9' 'SemiBold'))
    [void]$p.Children.Add((Txt ('Moteur Nebula ' + $script:VodkaVersion + ' • ' + (Split-Path -Parent $script:CorePath)) 10 '#BBC8D6'))
    [void]$p.Children.Add((Txt ('Jeu : ' + [string]$script:Config.paths.gameDir) 10 '#BBC8D6'))
    [void]$p.Children.Add((Txt ('Paramètres : ' + $script:SettingsPath) 10 '#BBC8D6'))
    [void]$p.Children.Add((Txt ('Sauvegardes : ' + $script:SaveRoot) 10 '#BBC8D6'))
    if (Test-EnginePresent) { [void]$p.Children.Add((New-EngineFileRow)) }
    [void]$p.Children.Add((Button 'CHOISIR LE MOTEUR' { Set-Page 'engines' } $true))
    $paths.Child=$p; [void]$script:Stack.Children.Add($paths)
    Add-HardwareProfile
    $monPanel=Panel 20; $mp=New-Object System.Windows.Controls.StackPanel
    [void]$mp.Children.Add((Txt 'MONITEUR EN DIRECT' 15 '#F0F5F9' 'SemiBold'))
    [void]$mp.Children.Add((Txt 'Mis à jour toutes les 2 secondes, seulement tant que cette page est ouverte : il s''arrête quand tu changes de page ou réduis la fenêtre.' 10 '#8FA3B5'))
    $monText = Txt 'Lecture…' 12 '#E5EDF5'
    $monText.FontFamily = New-Object System.Windows.Media.FontFamily('Cascadia Mono, Consolas')
    [void]$mp.Children.Add($monText)
    $monPanel.Child=$mp; [void]$script:Stack.Children.Add($monPanel)
    Start-HwMonitor $monText
    $photoPanel=Panel 20; $pp=New-Object System.Windows.Controls.StackPanel
    [void]$pp.Children.Add((Txt 'MODE PHOTO (Nebula Engine Beta)' 15 '#F0F5F9' 'SemiBold'))
    $photoDir = Join-Path ([string]$script:Config.paths.dataDir) 'screenshots'
    $photoCount = 0; try { if (Test-Path -LiteralPath $photoDir) { $photoCount = @(Get-ChildItem -LiteralPath $photoDir -Filter *.png -File -ErrorAction Stop).Count } } catch { }
    [void]$pp.Children.Add((Txt ('Dans le mode photo du jeu, l''action de capture enregistre un PNG en pleine taille (converti en SDR si tu joues en HDR). Dossier : ' + $photoDir + ' • ' + $photoCount + ' photo(s).') 11 '#A89F96'))
    [void]$pp.Children.Add((Button 'OUVRIR MES PHOTOS' { $d = Join-Path ([string]$script:Config.paths.dataDir) 'screenshots'; if (Test-Path -LiteralPath $d) { Start-Process explorer.exe $d } else { Message 'Aucune photo pour l''instant : prends-en une avec l''action de capture du mode photo, le dossier sera créé par Nebula Engine.' 'Mode photo' } }))
    $photoPanel.Child=$pp; [void]$script:Stack.Children.Add($photoPanel)
    $languagePanel=Panel 20; $languageStack=New-Object System.Windows.Controls.StackPanel
    [void]$languageStack.Children.Add((Txt 'Langue du launcher' 15 '#F0F5F9' 'SemiBold'))
    $languageButtons=New-Object System.Windows.Controls.WrapPanel
    [void]$languageButtons.Children.Add((Button 'Français' { Set-UiLanguage 'fr' } ($script:UiLanguage -eq 'fr')))
    [void]$languageButtons.Children.Add((Button 'English' { Set-UiLanguage 'en' } ($script:UiLanguage -eq 'en')))
    [void]$languageButtons.Children.Add((Button 'Español' { Set-UiLanguage 'es' } ($script:UiLanguage -eq 'es')))
    [void]$languageButtons.Children.Add((Button 'Русский' { Set-UiLanguage 'ru' } ($script:UiLanguage -eq 'ru')))
    [void]$languageStack.Children.Add($languageButtons)
    $languagePanel.Child=$languageStack; [void]$script:Stack.Children.Add($languagePanel)
    $themePanel=Panel 20; $tp=New-Object System.Windows.Controls.StackPanel
    [void]$tp.Children.Add((Txt 'APPARENCE DU LAUNCHER' 15 '#F0F5F9' 'SemiBold'))
    [void]$tp.Children.Add((Txt ((Get-UiTranslation 'Style actuel') + ' : ' + (Get-UiTranslation $script:UiStyles[$script:UiStyle])) 10 '#A8B7C6'))
    $styleRow=New-Object System.Windows.Controls.StackPanel
    $styleRow.Orientation='Horizontal'; $styleRow.Margin=[System.Windows.Thickness]::new(0,10,0,0)
    $script:StylePreview=New-Object System.Windows.Controls.Border
    $script:StylePreview.Width=36; $script:StylePreview.Height=30; $script:StylePreview.CornerRadius=[System.Windows.CornerRadius]::new(8)
    $script:StylePreview.Margin=[System.Windows.Thickness]::new(0,0,10,0)
    $script:StylePicker=New-Object System.Windows.Controls.ComboBox
    $script:StylePicker.Width=260; $script:StylePicker.Height=36; $script:StylePicker.MaxDropDownHeight=330
    $script:StylePicker=Set-DarkCombo $script:StylePicker
    foreach ($styleKey in $script:UiStyles.Keys) {
        $item=New-Object System.Windows.Controls.ComboBoxItem
        $item.Content=Get-UiTranslation $script:UiStyles[$styleKey]; $item.Tag=[string]$styleKey
        $item=Style-ComboItem $item; [void]$script:StylePicker.Items.Add($item)
        if ($styleKey -eq $script:UiStyle) { $script:StylePicker.SelectedItem=$item }
    }
    $updateStylePreview = {
        $selected=$script:StylePicker.SelectedItem
        if ($null -ne $selected) {
            $brush=New-Object System.Windows.Media.BrushConverter
            $script:StylePreview.Background=$brush.ConvertFromString($script:StyleSwatches[[string]$selected.Tag])
        }
    }
    $script:StylePicker.Add_SelectionChanged($updateStylePreview); & $updateStylePreview
    [void]$styleRow.Children.Add($script:StylePreview); [void]$styleRow.Children.Add($script:StylePicker)
    [void]$tp.Children.Add($styleRow)
    [void]$tp.Children.Add((Txt "Le style s'applique au prochain démarrage de Nebula." 10 '#A8B7C6'))
    [void]$tp.Children.Add((Button 'Appliquer le style' {
        if ($null -ne $script:StylePicker.SelectedItem) { Set-UiTheme ([string]$script:StylePicker.SelectedItem.Tag) }
    } $true))
    foreach ($choice in @(@($script:IntroPath,'Animation au démarrage','Le N en gelée pendant que Nebula se charge. Elle se passe avec le bouton « Passer ».'),@($script:MotionPath,'Animations du launcher','Vagues et liquide des boutons. Elles s''arrêtent toutes seules quand la fenêtre n''est pas devant ou que tu joues.'))) {
        $isOn=$true; try { $isOn=-not ((Test-Path -LiteralPath $choice[0]) -and ([IO.File]::ReadAllText($choice[0])).Trim() -eq 'off') } catch { }
        $box=ToggleRow ('launcher:' + [IO.Path]::GetFileName($choice[0])) $choice[1] $choice[2] $isOn; $box.Tag=$choice[0]
        $box.Add_Click({ param($s,$e)
            [IO.File]::WriteAllText([string]$s.Tag,$(if ($s.IsChecked) { 'on' } else { 'off' }),$script:Utf8NoBom)
            if ([string]$s.Tag -eq $script:MotionPath -and $script:Visuals) { $script:StillUi=-not $s.IsChecked; [NebulaMotion]::Enabled=[bool]$s.IsChecked -and -not $script:LightUi }
        })
        [void]$tp.Children.Add($box)
    }
    $themePanel.Child=$tp; [void]$script:Stack.Children.Add($themePanel)
    $rtPanel=Panel 20; $rt=New-Object System.Windows.Controls.StackPanel
    [void]$rt.Children.Add((Txt 'RUNTIMES : TOUS LES DLSS, FSR, XESS ET LE RESTE' 15 '#F0F5F9' 'SemiBold'))
    [void]$rt.Children.Add((Txt ('Contrôlés avec les empreintes SHA-256 fixées par ' + $script:EngineName + ' ' + $script:VodkaVersion + '. « Autre version » : fichier gardé tel quel, Nebula ne le remplace jamais.') 10 '#A8B7C6'))
    foreach ($row in @(Get-RuntimeOverview)) {
        $color = switch ($row.State) { 'vérifié' { '#78E0D3' } 'autre version' { '#FFD18D' } default { if ($row.Wanted) { '#EA7694' } else { '#7C91A6' } } }
        $tail = if ($row.State -eq 'absent' -and -not $row.Wanted) { 'inutile pour ta carte' } else { $row.State }
        [void]$rt.Children.Add((Txt ($row.Label + '  —  ' + $tail.ToUpperInvariant()) 11 $color 'SemiBold'))
        [void]$rt.Children.Add((Txt ('   ' + $row.Use) 10 '#A0ADBF'))
    }
    $rtButtons=New-Object System.Windows.Controls.WrapPanel; $rtButtons.Margin=[System.Windows.Thickness]::new(0,8,0,0)
    [void]$rtButtons.Children.Add((Button 'INSTALLER LES RUNTIMES MANQUANTS' { Install-MissingRuntimes } $true))
    [void]$rtButtons.Children.Add((Button 'REVÉRIFIER' { $script:RuntimeStatusCache=@{}; Set-Page 'tools' }))
    [void]$rt.Children.Add($rtButtons)
    $rtPanel.Child=$rt; [void]$script:Stack.Children.Add($rtPanel)
    $dataPanel=Panel 20; $d=New-Object System.Windows.Controls.StackPanel
    [void]$d.Children.Add((Txt 'DOSSIER DE DONNÉES (RÉGLAGES + SAUVEGARDES)' 14 '#F0F5F9' 'SemiBold'))
    [void]$d.Children.Add((Txt ('Nebula : ' + [string]$script:Config.paths.dataDir + ' • ' + (Get-SaveSummary ([string]$script:Config.paths.dataDir))) 10 '#BBC8D6'))
    if ($script:VodkaLauncherDataDir) {
        [void]$d.Children.Add((Txt ('Launcher Nebula Engine officiel : ' + $script:VodkaLauncherDataDir + ' • ' + (Get-SaveSummary $script:VodkaLauncherDataDir)) 10 '#BBC8D6'))
    }
    if ($script:DataDirDiverges) {
        [void]$d.Children.Add((Txt 'Les deux launchers utilisent des dossiers différents : le jeu lit donc dʼautres réglages et dʼautres sauvegardes selon le launcher utilisé. Tu peux faire pointer Nebula vers le dossier du launcher officiel. Aucune sauvegarde nʼest déplacée ni supprimée; le dossier actuel reste intact et tu peux revenir en arrière.' 10 '#FFD18D' 'SemiBold'))
        [void]$d.Children.Add((Button 'UTILISER LE DOSSIER DU LAUNCHER Nebula Engine' { Switch-NebulaDataDir $script:VodkaLauncherDataDir } $true))
    } else {
        [void]$d.Children.Add((Txt 'Nebula et le launcher Nebula Engine officiel partagent le même dossier, ou le launcher officiel nʼest pas configuré.' 10 '#A8B7C6'))
    }
    $previous=[string]$script:Config.paths.previousDataDir
    if (-not [string]::IsNullOrWhiteSpace($previous) -and (Test-Path -LiteralPath $previous -PathType Container) -and $previous -ine [string]$script:Config.paths.dataDir) {
        [void]$d.Children.Add((Button ('REVENIR À ' + $previous) { Switch-NebulaDataDir ([string]$script:Config.paths.previousDataDir) }))
    }
    $dataPanel.Child=$d; [void]$script:Stack.Children.Add($dataPanel)
    $health=Panel 20; $h=New-Object System.Windows.Controls.StackPanel
    [void]$h.Children.Add((Txt 'PRÉ-VÉRIFICATION DE LANCEMENT' 14 '#F0F5F9' 'SemiBold'))
    $runtimeChecks = New-Object 'System.Collections.Generic.List[object]'
    [void]$runtimeChecks.Add(@('Cœur Nebula Engine', $script:CorePath))
    [void]$runtimeChecks.Add(@('Exécutable du jeu', $script:GameExe))
    [void]$runtimeChecks.Add(@('Direct3D 12 runtime', (Join-Path $script:CoreRoot 'D3D12')))
    [void]$runtimeChecks.Add(@('Shader replacements', (Join-Path $script:CoreRoot 'shader-replace')))
    if ($script:HardwareProfile.IsNvidiaRtx) {
        [void]$runtimeChecks.Add(@('DLSS runtime', (Join-Path $script:CoreRoot 'dlss')))
        [void]$runtimeChecks.Add(@('Streamline', (Join-Path $script:CoreRoot 'streamline')))
        [void]$runtimeChecks.Add(@('MFG-Unlocker', (Join-Path $script:CoreRoot 'mfg\MFGUnlocker.dll')))
        [void]$runtimeChecks.Add(@('XeMFG (libxess_fg + libxell)', (Join-Path $script:CoreRoot 'mfg\RTXMFG-XeSS\libxess_fg.dll')))
    }
    if ($script:HardwareProfile.HasFsr) { [void]$runtimeChecks.Add(@('FSR runtime', (Join-Path $script:CoreRoot 'fsr'))) }
    if ($script:HardwareProfile.HasXeSsfG -and ($script:HardwareProfile.IsNvidiaRtx -or $script:HardwareProfile.IsRadeonRdna2Plus -or $script:HardwareProfile.IsIntelArc)) { [void]$runtimeChecks.Add(@('XeSS Frame Generation', (Join-Path $script:CoreRoot 'xess\libxess_fg.dll'))) }
    [void]$runtimeChecks.Add(@('Dossier de progression', $script:SaveRoot))
    foreach($check in $runtimeChecks) {
        $ok=Test-Path -LiteralPath $check[1]
        $state=if($ok){'PRÉSENT'}else{'ABSENT'}
        $color=if($ok){'#6FE0C8'}else{'#FF9D8F'}
        [void]$h.Children.Add((Txt ($state + '  •  ' + $check[0]) 10 $color 'SemiBold'))
    }
    [void]$h.Children.Add((Txt 'Cette vérification contrôle les chemins, pas lʼintégrité du jeu. Elle ne peut pas garantir zéro crash ni un nombre fixe de FPS.' 10 '#A8B7C6'))
    [void]$h.Children.Add((Txt ([string]$script:XeMfgStatus) 10 $(if([string]$script:XeMfgStatus -like 'XeMFG prêt*'){'#6FE0C8'}else{'#A8B7C6'})))
    [void]$h.Children.Add((Button 'OUVRIR LES JOURNAUX' {
        New-Item -ItemType Directory -Path $script:LogPath -Force | Out-Null
        Start-Process explorer.exe $script:LogPath
    }))
    $health.Child=$h; [void]$script:Stack.Children.Add($health)
    $runtime=Panel 20; $r=New-Object System.Windows.Controls.StackPanel
    [void]$r.Children.Add((Txt 'TOUCHES EN JEU' 14 '#F0F5F9' 'SemiBold'))
    [void]$r.Children.Add((Txt ('F9  overlay performances Nebula Engine (FPS, VRAM)  •  F10  panneau Nebula Engine  •  F4 / R1 + ←  menu Zenix ' + $script:ZenixVersion + '  •  Insert  panneau performances Zenix  •  Alt+Entrée  plein écran fenêtré') 11 '#C1CEDA'))
    [void]$r.Children.Add((Txt 'Nebula utilise son moteur Nebula Engine, conserve les caches et lance directement le jeu.' 11 '#A8B7C6'))
    if ($script:HardwareProfile.IsRadeon) { [void]$r.Children.Add((Txt 'AMD Radeon RDNA 2+ : support expérimental dans Nebula Engine Beta. Profil FSR, Frame Generation FSR/XeSS 2× facultative; DLSS et Reflex restent indisponibles.' 11 '#FFBD96' 'SemiBold')) }
    $dlssVersion = $null
    try { $dlssVersion = (Get-Item -LiteralPath (Join-Path $script:CoreRoot 'dlss\nvngx_dlss.dll') -ErrorAction Stop).VersionInfo.FileVersion } catch { }
    $dlssNote = 'DLSS : Nebula Engine charge ' + $(if($dlssVersion){'nvngx_dlss ' + ($dlssVersion -replace ',\s*','.')}else{'aucun nvngx_dlss.dll trouvé'}) + '. DLSS 5 Neural Rendering (expérimental) : RTX 50 avec dlss\nvngx_dlssnr.dll signé NVIDIA, RTX 20/30/40 avec dlss-nr-compat\nvngx_dlssnr.dll (openNR, pilote 610.88+)' + $(if((Test-Path -LiteralPath (Join-Path $script:CoreRoot 'dlss\nvngx_dlssnr.dll')) -or (Test-Path -LiteralPath (Join-Path $script:CoreRoot 'dlss-nr-compat\nvngx_dlssnr.dll'))){' (présent ici)'}else{' (absent ici : installable depuis Graphiques)'}) + '. Nebula ne remplace aucune DLL; il propose seulement les modes que Nebula Engine accepte (DLSS, préréglages K/L/M, Ray Reconstruction, Frame Generation 2× officielle sur RTX 40, 3×/4× via MFG-Unlocker non officiel).'
    [void]$r.Children.Add((Txt $dlssNote 11 '#FFBD96' 'SemiBold'))
    [void]$r.Children.Add((Button 'LANCER LE JEU DIRECT' { Start-GameDirect } $true))
    $runtime.Child=$r; [void]$script:Stack.Children.Add($runtime)
}

try {
    Read-VodkaConfig
    $script:VodkaVersion = Get-VodkaVersion
    $script:HardwareProfile = Get-HardwareProfile
    $script:LightUiReason = Test-LightUi; $script:LightUi = $null -ne $script:LightUiReason
    if ($script:LightUi) { Write-NebulaLog ('Mode léger du launcher : ' + $script:LightUiReason) }
    Initialize-NewInstallGraphics
    Ensure-XeMfgRuntime -GpuName ([string]$script:HardwareProfile.GpuName)
    New-Item -ItemType Directory -Path $script:AppDataPath -Force | Out-Null
    $parsedVodkaVersion = [version]'0.0.0'
    if ([version]::TryParse([string]$script:VodkaVersion,[ref]$parsedVodkaVersion) -and $parsedVodkaVersion -lt [version]'0.6.3') { Invoke-PipelinePrewarm }
    elseif (Test-ExistingVodkaPipelineCache -CacheDir ([string](Get-EngineFolders).Cache)) { $script:PipelinePrepStatus = 'Cache Nebula Engine existant détecté; réutilisation active.' }
    else { $script:PipelinePrepStatus = 'Cache Nebula Engine vide; préparation des shaders avant la première session.' }
    [xml]$xaml=Convert-MainWindowXaml @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Nebula Launcher" Width="1320" Height="860" MinWidth="1080" MinHeight="700"
        WindowStartupLocation="CenterScreen" WindowStyle="None" ResizeMode="CanResizeWithGrip"
        AllowsTransparency="False" Background="#121212" FontFamily="Segoe UI">
  <Window.Resources>
    <Style TargetType="{x:Type ScrollBar}">
      <Setter Property="Background" Value="Transparent"/>
      <Style.Triggers>
        <Trigger Property="Orientation" Value="Vertical">
          <Setter Property="Width" Value="12"/><Setter Property="MinWidth" Value="12"/>
          <Setter Property="Template">
            <Setter.Value>
              <ControlTemplate TargetType="{x:Type ScrollBar}">
                <Border Background="Transparent" CornerRadius="6" Margin="3,4,3,4">
                  <Track x:Name="PART_Track" IsDirectionReversed="True">
                    <Track.DecreaseRepeatButton><RepeatButton Command="ScrollBar.PageUpCommand" Opacity="0" Focusable="False"/></Track.DecreaseRepeatButton>
                    <Track.IncreaseRepeatButton><RepeatButton Command="ScrollBar.PageDownCommand" Opacity="0" Focusable="False"/></Track.IncreaseRepeatButton>
                    <Track.Thumb>
                      <Thumb MinHeight="36">
                        <Thumb.Template>
                          <ControlTemplate TargetType="{x:Type Thumb}">
                            <Border x:Name="Grip" CornerRadius="3" Background="#33FFFFFF"/>
                            <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Grip" Property="Background" Value="#66FFFFFF"/></Trigger></ControlTemplate.Triggers>
                          </ControlTemplate>
                        </Thumb.Template>
                      </Thumb>
                    </Track.Thumb>
                  </Track>
                </Border>
              </ControlTemplate>
            </Setter.Value>
          </Setter>
        </Trigger>
      </Style.Triggers>
    </Style>
  </Window.Resources>
  <Border x:Name="Shell" BorderThickness="1" BorderBrush="#2C2C2C" Background="#121212" SnapsToDevicePixels="True">
    <Grid ClipToBounds="True">
      <Image x:Name="HeroArt" Stretch="UniformToFill" Opacity="0.34" IsHitTestVisible="False" RenderOptions.BitmapScalingMode="HighQuality"/>
      <Rectangle x:Name="HoloGrid" IsHitTestVisible="False" Visibility="Collapsed"/>
      <Canvas x:Name="HoloGlow" Visibility="Collapsed" IsHitTestVisible="False" Opacity="0.26" ClipToBounds="True">
        <Ellipse Width="900" Height="520" Canvas.Left="420" Canvas.Top="-300">
          <Ellipse.Fill><RadialGradientBrush><GradientStop Color="#408B6CFF" Offset="0"/><GradientStop Color="#008B6CFF" Offset="1"/></RadialGradientBrush></Ellipse.Fill>
        </Ellipse>
        <Ellipse Width="700" Height="420" Canvas.Left="860" Canvas.Top="560">
          <Ellipse.Fill><RadialGradientBrush><GradientStop Color="#30C05CFF" Offset="0"/><GradientStop Color="#00C05CFF" Offset="1"/></RadialGradientBrush></Ellipse.Fill>
        </Ellipse>
      </Canvas>
      <Grid>
        <Grid.RowDefinitions><RowDefinition Height="56"/><RowDefinition Height="*"/><RowDefinition Height="32"/></Grid.RowDefinitions>
        <Border x:Name="HeaderDrag" Grid.Row="0" Panel.ZIndex="1" Background="#191919" BorderBrush="#2C2C2C" BorderThickness="0,0,0,1">
          <DockPanel Margin="20,0,10,0" LastChildFill="True">
            <StackPanel DockPanel.Dock="Left" Orientation="Horizontal" Margin="0,0,26,0">
              <Image x:Name="LogoMark" Width="30" Height="30" RenderOptions.BitmapScalingMode="HighQuality"/>
              <TextBlock Text="Nebula" Foreground="#FFFFFF" FontFamily="Segoe UI Variable Display, Segoe UI" FontSize="17" FontWeight="SemiBold" Margin="9,0,0,1" VerticalAlignment="Center"/>
            </StackPanel>
            <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center">
              <ContentControl x:Name="SidePlay" VerticalAlignment="Center" Margin="0,0,10,0"/>
                <Button x:Name="DiscordBtn" Height="32" Margin="0,0,10,0" Cursor="Hand" Background="#5865F2" Foreground="#FFFFFF" BorderThickness="0" FontSize="13" FontWeight="SemiBold">
                  <StackPanel Orientation="Horizontal">
                    <Path Width="18" Height="14" Stretch="Uniform" Fill="#FFFFFF" Margin="0,0,9,0" VerticalAlignment="Center" Data="M20.317 4.37a19.79 19.79 0 0 0-4.885-1.515 0.074 0.074 0 0 0-0.079 0.037c-0.211 0.375-0.445 0.865-0.608 1.25-1.845-0.276-3.68-0.276-5.487 0-0.164-0.393-0.406-0.874-0.618-1.25a0.077 0.077 0 0 0-0.079-0.037 19.736 19.736 0 0 0-4.885 1.515 0.07 0.07 0 0 0-0.032 0.028C0.533 9.046-0.319 13.58 0.099 18.058a0.082 0.082 0 0 0 0.031 0.056c2.053 1.508 4.041 2.423 5.993 3.029a0.078 0.078 0 0 0 0.084-0.028c0.462-0.63 0.873-1.295 1.226-1.994a0.076 0.076 0 0 0-0.042-0.106c-0.653-0.248-1.274-0.55-1.872-0.892a0.077 0.077 0 0 1-0.008-0.128c0.126-0.094 0.252-0.192 0.372-0.291a0.074 0.074 0 0 1 0.078-0.011c3.928 1.793 8.18 1.793 12.061 0a0.074 0.074 0 0 1 0.079 0.01c0.12 0.099 0.246 0.198 0.373 0.292a0.077 0.077 0 0 1-0.007 0.128 12.299 12.299 0 0 1-1.873 0.891 0.077 0.077 0 0 0-0.041 0.107c0.36 0.698 0.772 1.363 1.225 1.993a0.076 0.076 0 0 0 0.084 0.029c1.961-0.607 3.95-1.522 6.002-3.029a0.077 0.077 0 0 0 0.031-0.055c0.5-5.177-0.838-9.674-3.549-13.66a0.061 0.061 0 0 0-0.031-0.029zM8.02 15.331c-1.183 0-2.157-1.086-2.157-2.419s0.956-2.419 2.157-2.419c1.211 0 2.176 1.095 2.157 2.419 0 1.333-0.956 2.419-2.157 2.419zm7.975 0c-1.183 0-2.157-1.086-2.157-2.419s0.955-2.419 2.157-2.419c1.211 0 2.176 1.095 2.157 2.419 0 1.333-0.946 2.419-2.157 2.419z"/>
                    <TextBlock x:Name="DiscordText" Text="Rejoindre le Discord" VerticalAlignment="Center"/>
                  </StackPanel>
                  <Button.Template>
                    <ControlTemplate TargetType="Button">
                      <Border x:Name="DiscordBorder" Background="{TemplateBinding Background}" BorderBrush="Transparent" BorderThickness="1.5" CornerRadius="6" Padding="12,0">
                        <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                      </Border>
                      <ControlTemplate.Triggers>
                        <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="DiscordBorder" Property="Background" Value="#6D78F7"/></Trigger>
                        <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="DiscordBorder" Property="BorderBrush" Value="#FFFFFF"/></Trigger>
                        <Trigger Property="IsPressed" Value="True"><Setter TargetName="DiscordBorder" Property="Background" Value="#4752C4"/></Trigger>
                      </ControlTemplate.Triggers>
                    </ControlTemplate>
                  </Button.Template>
                </Button>
                <Button x:Name="MinBtn" Content="&#xE921;" ToolTip="Réduire" FontFamily="Segoe MDL2 Assets" Width="40" Height="32" Margin="0,0,4,0" Background="Transparent" Foreground="#CBC9D6" BorderBrush="Transparent" BorderThickness="0" FontSize="10"/>
                <Button x:Name="MaxBtn" Content="&#xE922;" ToolTip="Agrandir (F11 : plein écran)" FontFamily="Segoe MDL2 Assets" Width="40" Height="32" Margin="0,0,4,0" Background="Transparent" Foreground="#CBC9D6" BorderBrush="Transparent" BorderThickness="0" FontSize="10"/>
                <Button x:Name="CloseBtn" Content="&#xE8BB;" ToolTip="Fermer" FontFamily="Segoe MDL2 Assets" Width="40" Height="32" Background="Transparent" Foreground="#CBC9D6" BorderBrush="Transparent" BorderThickness="0" FontSize="10"/>
            </StackPanel>
            <StackPanel x:Name="NavStack" Orientation="Horizontal"/>
          </DockPanel>
        </Border>
        <ContentControl x:Name="PageHost" Grid.Row="1" ClipToBounds="True"/>
        <Border x:Name="FooterBar" Grid.Row="2" Background="#191919" BorderBrush="#2C2C2C" BorderThickness="0,1,0,0">
          <Grid Margin="30,0,28,0">
            <Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
            <TextBlock x:Name="HeaderState" Visibility="Collapsed"/>
            <TextBlock x:Name="SideState" Text="Jeu fermé" Foreground="#C8C8C8" FontSize="11.5" VerticalAlignment="Center" Margin="0,0,16,0"/>
            <TextBlock x:Name="FooterFacts" Grid.Column="1" Foreground="#9A9A9A" FontSize="11.5" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/>
            <TextBlock x:Name="CreatorCredit" Grid.Column="2" Text="MADE BY ZENIXDI" Foreground="#9A9A9A" FontSize="11.5" VerticalAlignment="Center" Margin="16,0,0,0"/>
            <TextBlock x:Name="StatusText" Grid.Column="3" Text="Nebula prêt" Foreground="#9A9A9A" FontSize="11.5" VerticalAlignment="Center" Margin="16,0,0,0"/>
          </Grid>
        </Border>
      </Grid>
    </Grid>
  </Border>
</Window>
'@
    if ($script:LightUi) {
        # Small PCs: no endless blinking dot and no glow in the window itself.
        foreach ($n in @($xaml.SelectNodes('//*[local-name()="Ellipse.Triggers" or local-name()="Ellipse.Effect" or local-name()="TextBlock.Effect" or local-name()="Border.Effect"]'))) { [void]$n.ParentNode.RemoveChild($n) }
    }
    $reader=New-Object System.Xml.XmlNodeReader $xaml
    $script:Window=[System.Windows.Markup.XamlReader]::Load($reader)
    $workArea=[System.Windows.SystemParameters]::WorkArea
    $targetWidth=[Math]::Min(1320.0,$workArea.Width)
    $targetHeight=[Math]::Min(860.0,$workArea.Height)
    $script:Window.MinWidth=[Math]::Min(1080.0,$targetWidth)
    $script:Window.MinHeight=[Math]::Min(700.0,$targetHeight)
    $script:Window.Width=$targetWidth
    $script:Window.Height=$targetHeight
    $script:PageHost=$script:Window.FindName('PageHost')
    if ($script:Liquid) {
        $back=New-Object System.Windows.Media.LinearGradientBrush; $back.StartPoint=[System.Windows.Point]::new(0,0); $back.EndPoint=[System.Windows.Point]::new(0.75,1)
        foreach ($g in @(@(63,33,127,0),@(40,19,88,0.5),@(27,13,63,1))) { [void]$back.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromRgb($g[0],$g[1],$g[2]),$g[3])) }
        $back.Freeze(); $script:Window.Background=$back; $script:Window.FindName('Shell').Background=$back
        $bar=[System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromArgb(70,34,14,82)); $bar.Freeze()
        $script:Window.FindName('HeaderDrag').Background=$bar; $script:Window.FindName('FooterBar').Background=$bar
        if ($script:Visuals) {
            $edge=[System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromArgb(70,226,208,255)); $edge.Freeze(); foreach ($n in 'HeaderDrag','FooterBar') { $script:Window.FindName($n).BorderBrush=$edge }
        }
    }
    # Keep the space backdrop static and lightweight while idle.
    $gridLayer=$script:Window.FindName('HoloGrid'); if ($null -ne $gridLayer) { $gridLayer.Opacity = 0 }
    $glowLayer=$script:Window.FindName('HoloGlow'); if ($null -ne $glowLayer) { $glowLayer.Opacity = 0.55 }
    if ($script:Visuals) { [NebulaMotion]::Enabled = -not $script:LightUi -and -not $script:StillUi }
    if ($script:Liquid -and $script:Visuals -and $null -ne $glowLayer) { [NebulaGlass]::Lights($glowLayer) }
    if ($script:UiTheme -eq 'ember') {
        foreach ($holoName in @('HoloGrid','HoloSweep')) { $holo = $script:Window.FindName($holoName); if ($null -ne $holo) { $holo.Visibility = 'Collapsed' } }
        $heroDim = $script:Window.FindName('HeroArt'); if ($null -ne $heroDim) { $heroDim.Opacity = 0.13 }
        $glowLayer = $script:Window.FindName('HoloGlow')
        if ($null -ne $glowLayer) {
            $glowLayer.Opacity = 0.75
            $tints = @(@(120,249,115,22),@(70,236,72,153))
            $k = 0
            foreach ($ellipse in @($glowLayer.Children)) {
                if ($k -ge $tints.Count) { break }
                $c = $tints[$k]; $rg = New-Object System.Windows.Media.RadialGradientBrush
                [void]$rg.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromArgb($c[0],$c[1],$c[2],$c[3]),0))
                [void]$rg.GradientStops.Add([System.Windows.Media.GradientStop]::new([System.Windows.Media.Color]::FromArgb(0,$c[1],$c[2],$c[3]),1))
                $rg.Freeze(); $ellipse.Fill = $rg; $ellipse.Width = $ellipse.Width * 1.3; $ellipse.Height = $ellipse.Height * 1.4; $k++
            }
        }
    }
    $script:Emblem=$null; $emblemPath=Join-Path $script:AppDataPath 'assets\nebula-logo.png'
    if(Test-Path -LiteralPath $emblemPath -PathType Leaf) {
        try {
            $em=New-Object System.Windows.Media.Imaging.BitmapImage
            $em.BeginInit(); $em.CacheOption=[System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad; $em.UriSource=[Uri]::new($emblemPath,[UriKind]::Absolute); $em.EndInit(); $em.Freeze()
            $script:Emblem=$em; $script:Window.Icon=$em
            foreach($n in @('LogoMark')) { $script:Window.FindName($n).Source=$em }
        } catch { Write-NebulaLog ('Logo illisible : ' + $_.Exception.Message) }
    }
    $heroImage=$script:Window.FindName('HeroArt')
    # The game's picture, on the home page only; every other page has a plain background.
    $heroArtPath=Join-Path $script:AppDataPath 'assets\jason-lucia-robbery.jpg'
    if (-not (Test-Path -LiteralPath $heroArtPath -PathType Leaf)) { $heroArtPath=Join-Path $script:AppDataPath 'assets\nebula-space.jpg' }
    if(Test-Path -LiteralPath $heroArtPath -PathType Leaf) {
        $heroBitmap=New-Object System.Windows.Media.Imaging.BitmapImage
        $heroBitmap.BeginInit(); $heroBitmap.CacheOption=[System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad
        $heroBitmap.DecodePixelWidth=$(if ($script:LightUi) { 1280 } else { 1920 })
        $heroBitmap.UriSource=[Uri]::new($heroArtPath,[UriKind]::Absolute); $heroBitmap.EndInit(); $heroBitmap.Freeze()
        $heroImage.Source=$heroBitmap
        [System.Windows.Media.RenderOptions]::SetBitmapScalingMode($heroImage,[System.Windows.Media.BitmapScalingMode]::HighQuality)
    }
    $navStack=$script:Window.FindName('NavStack')
    $script:Window.FindName('DiscordText').Text = (Get-UiTranslation $('Discord'))
    if ($script:Liquid) {
        $chat=$script:Window.FindName('DiscordBtn'); $chat.Template=Get-LiquidButtonTemplate; $chat.Height=36; $chat.Padding=[System.Windows.Thickness]::new(16,0,18,0); $chat.BorderThickness=[System.Windows.Thickness]::new(1)
        $chat.Background=[System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromArgb(40,214,190,255)); $chat.BorderBrush=$(if ($script:Visuals) { [NebulaGlass]::Rim() } else { [System.Windows.Media.SolidColorBrush]::new([System.Windows.Media.Color]::FromArgb(110,194,158,255)) })
    }
    $script:Window.FindName('DiscordBtn').ToolTip = Get-UiTranslation 'Aide, nouveautés et entraide : ouvre le serveur Discord'
    [System.Windows.Automation.AutomationProperties]::SetName($script:Window.FindName('DiscordBtn'),(Get-UiTranslation 'Rejoindre le Discord'))
    $script:Window.FindName('DiscordBtn').Add_Click({
        try { Start-Process 'https://discord.gg/raoulmass' -ErrorAction Stop }
        catch { Message 'Impossible d''ouvrir le lien Discord.' 'Discord' 'Warning' }
    })
    $script:Window.FindName('MinBtn').Add_Click({$script:Window.WindowState='Minimized'})
    $script:Window.FindName('MaxBtn').ToolTip = Get-UiTranslation 'Agrandir (F11 : plein écran)'
    [System.Windows.Automation.AutomationProperties]::SetName($script:Window.FindName('MaxBtn'),(Get-UiTranslation 'Agrandir'))
    $script:Window.FindName('MaxBtn').Add_Click({ Set-WindowSize $(if ($script:Window.WindowState -eq 'Maximized') { 'normal' } else { 'work' }) })
    $script:Window.Add_StateChanged({ if ($script:Window.WindowState -ne 'Minimized') { $script:Window.FindName('MaxBtn').Content = [string][char]$(if ($script:Window.WindowState -eq 'Maximized') { 0xE923 } else { 0xE922 }) } })
    $script:Window.Add_PreviewKeyDown({ param($sender,$e)
        if ($e.Key -eq 'F11') { $e.Handled = $true; Set-WindowSize $(if ($script:FullScreen) { 'normal' } else { 'full' }) }
        elseif ($e.Key -eq 'Escape' -and $script:FullScreen) { $e.Handled = $true; Set-WindowSize 'normal' }
    })
    $script:Window.FindName('CloseBtn').Add_Click({$script:Window.Close()})
    $script:Window.FindName('HeaderDrag').Add_MouseLeftButtonDown({ param($sender,$eventArgs)
        if ($eventArgs.ClickCount -eq 2) { Set-WindowSize $(if ($script:Window.WindowState -eq 'Maximized') { 'normal' } else { 'work' }); return }
        if ($script:Window.WindowState -ne 'Maximized' -and $eventArgs.LeftButton -eq [System.Windows.Input.MouseButtonState]::Pressed) { $script:Window.DragMove() }
    })
    foreach($entry in @(@('home','Accueil'),@('graphics','Paramètres'),@('mods','Mods'),@('saves','Sauvegardes'),@('tools','Outils'))) {
        $name=$entry[0]; $button=Button '' {}
        $navContent=New-Object System.Windows.Controls.Grid; $navContent.Height=56
        $navLabel=New-Object System.Windows.Controls.TextBlock; $navLabel.Text=(Get-UiTranslation $entry[1]); $navLabel.FontSize=14; $navLabel.VerticalAlignment='Center'
        $navLine=New-Object System.Windows.Controls.Border; $navLine.Height=3; $navLine.VerticalAlignment='Bottom'; $navLine.Background=[System.Windows.Media.SolidColorBrush]::new((Get-UiColor '#8F66FF'))
        [void]$navContent.Children.Add($navLabel); [void]$navContent.Children.Add($navLine); $button.Content=$navContent; [System.Windows.Automation.AutomationProperties]::SetName($button,(Get-UiTranslation $entry[1]))
        $button.Background=[System.Windows.Media.Brushes]::Transparent; $button.BorderThickness=[System.Windows.Thickness]::new(0); $button.Margin=[System.Windows.Thickness]::new(0); $button.Padding=[System.Windows.Thickness]::new(14,0,14,0)
        $handler={Set-Page $name}.GetNewClosure(); $button.Add_Click($handler)
        $button.Template=$script:ModernButtonTemplate; $script:NavButtons[$name]=$button;
        if ($script:Liquid) { $navContent.Height=36; $navLine.Height=0; $button.Margin=[System.Windows.Thickness]::new(0,0,6,0); $button.Padding=[System.Windows.Thickness]::new(18,0,18,0); $button.VerticalAlignment='Center'; $button.MinHeight=36; $button.BorderThickness=[System.Windows.Thickness]::new(1) }
        [void]$navStack.Children.Add($button)
    }
    $sidePlay=Button 'Jouer' { Start-GameDirect } $true; $sidePlay.MinHeight=32; $sidePlay.Margin=[System.Windows.Thickness]::new(0); $sidePlay.Padding=[System.Windows.Thickness]::new(22,5,22,6); $script:Window.FindName('SidePlay').Content=$sidePlay
    $script:Window.Add_Closing({ if ($script:HomePending) { [void](Save-HomeChoice -Leaving) } })
    $script:Window.FindName('MinBtn').Template=$script:ModernButtonTemplate
    $script:Window.FindName('CloseBtn').Template=$script:ModernButtonTemplate
    $script:Window.FindName('MaxBtn').Template=$script:ModernButtonTemplate
    Set-Page 'graphics'
    Set-Page 'home'
    try { Initialize-LauncherState } catch { Write-NebulaLog ('État du launcher non affiché : ' + $_.Exception.Message) }
    try { Initialize-Parallax } catch { Write-NebulaLog ('Parallaxe non active : ' + $_.Exception.Message) }
    try { Start-UpdateWatch } catch { Write-NebulaLog ('Mise à jour non vérifiée : ' + $_.Exception.Message) }
    if ($script:Visuals) {
        [NebulaMotion]::Enabled = -not $script:LightUi -and -not $script:StillUi
        $rest={ [NebulaMotion]::Run($script:Window.IsActive -and [string]$script:Window.WindowState -ne 'Minimized') }
        $script:Window.Add_Activated($rest); $script:Window.Add_Deactivated($rest); $script:Window.Add_StateChanged($rest)
        [NebulaCurtain]::Hold($script:Window)
        if ([NebulaIntro]::Active) {
            $script:Window.FindName('Shell').Opacity=0
            $script:Window.Add_ContentRendered({
                [NebulaIntro]::Close()
                $show=New-Object System.Windows.Media.Animation.DoubleAnimation 0.0,1.0,([System.Windows.Duration]::new([TimeSpan]::FromMilliseconds(380))); $script:Window.FindName('Shell').BeginAnimation([System.Windows.UIElement]::OpacityProperty,$show); [void]$script:Window.Activate()
            })
            [NebulaIntro]::Finish()
        }
    }
    # What earlier updates left behind goes a moment after the window is there, so that opening does not wait for it.
    $script:OldVersionsTimer=New-Object System.Windows.Threading.DispatcherTimer; $script:OldVersionsTimer.Interval=[TimeSpan]::FromSeconds(5)
    $script:OldVersionsTimer.Add_Tick({ $script:OldVersionsTimer.Stop(); if ($null -eq $script:EngineJob) { $null = Remove-OldVersions } }); $script:OldVersionsTimer.Start()
    [void]$script:Window.ShowDialog()
    Stop-HwMonitor
} catch {
    if ($script:Visuals) { try { [NebulaIntro]::Close() } catch { } }
    try {
        New-Item -ItemType Directory -Path $script:AppDataPath -Force | Out-Null
        $failure=(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + [Environment]::NewLine + $_.ToString() + [Environment]::NewLine + $_.ScriptStackTrace + [Environment]::NewLine
        [System.IO.File]::AppendAllText((Join-Path $script:AppDataPath 'startup-errors.log'),$failure,$script:Utf8NoBom)
    } catch { }
    [void][System.Windows.MessageBox]::Show((Get-UiTranslation $(("Nebula ne peut pas démarrer :" + [Environment]::NewLine + $_.Exception.Message + [Environment]::NewLine + 'Détails : ' + (Join-Path $script:AppDataPath 'startup-errors.log')))),'Nebula Launcher','OK','Error')
    exit 1
}
