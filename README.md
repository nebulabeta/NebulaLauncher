# Nebula Launcher

Site et téléchargement : https://nebulabeta.github.io/NebulaLauncher/

Lanceur Windows avec détection matérielle, profils graphiques, options HDR, alertes de performance, mise à jour contrôlée et menu Zenix. Il ne contient aucun fichier du jeu ni aucune sauvegarde personnelle. Le moteur, Nebula Engine Beta, s'installe à part, d'un clic. Projet de fans indépendant, sans lien avec Rockstar Games ni Take-Two Interactive.

## For testers (English)

- The launcher is our own work. The engine is **Tequila 1.1.0 by recompdev, modified by us** (GPL-3.0-or-later). Full source: `engine/`, build steps: `ENGINE.md`, credits: `CREDITS.md`.
- **A fresh install runs the console's Series S settings:** 1920x1080 output, the game's own upscaler and texture filtering, full textures, no sharpening, Frame Generation off, 60 FPS cap. The profiles (DLSS, FSR, PS5...) change these when the player picks one. No profile turns Frame Generation on. Players who update keep their own settings. The engine's translated shaders use simplified maths, not the console's to the bit.
- To test the engine alone, use the `NebulaEngineBeta-2.0.0.zip` archive of release `moteur-2.0.0`: it holds our engine program, without the launcher or its profiles. The shaders and vendor DLLs come from the official Tequila 0.8.1 release. Alone, it starts with DLSS (FSR on other cards), sharpening 0.2 and 16x texture filtering: turn these off before comparing it with a build at default settings. Replacement shaders are used.

## Licence

Launcher et moteur : GPL-3.0-or-later (`LICENSE`). Zenix : MIT (`Zenix/LICENSE`). Crédits : `CREDITS.md`.

## Installation

Téléchargez `NebulaLauncher.exe` depuis la dernière publication GitHub et placez-le dans un dossier utilisateur. Il faut votre propre copie du jeu : Nebula ne la fournit pas. Si aucun moteur n'est sur le PC, le bouton **Installer** de l'accueil télécharge Nebula Engine Beta (environ 425 Mo une fois installé sur une RTX 40), le vérifie et le range. Au premier lancement, Nebula réutilise la configuration existante si elle est présente. Sinon, il demande le dossier du jeu une seule fois.

Sur une installation neuve, Nebula démarre en mode **Series S** : le jeu comme sur la console, sans DLSS ni netteté ajoutée. Les réglages existants gardent leur image : rien n'est réécrit au démarrage. Sur un PC déjà configuré, les profils restent un choix manuel et le bouton d'application sauvegarde d'abord les fichiers actuels.

## Profils graphiques

La page **Configuration** propose **Économie**, **Équilibré**, **Qualité**, **Qualité maximale** et **Performances**. Ils adaptent résolution, DLSS/FSR disponible, détails de textures, reflets, ray tracing, densités et plafond natif de 30/40/60 FPS à la VRAM détectée. Ils changent d'abord les contrôles à l'écran; le bouton **Appliquer au prochain lancement** sauvegarde réellement les valeurs après avoir créé une copie de sécurité. **Restaurer les défauts graphiques** remet les valeurs neutres dans l'interface sans écrire les fichiers.

**Aucun profil n'active la Frame Generation.** Elle se met à l'accueil ou dans les paramètres.

Le réglage auto « 60 FPS » peut la proposer, sans rien changer sans un clic. Les images générées ne valent pas autant d'images calculées par le jeu : pour comparer des FPS, coupe-la d'abord. Nebula Engine 0.7+ permet aussi de régler la qualité des reflets (Low, Medium, High ou Ultra), qui s'applique au prochain lancement.

Nebula n'impose pas de plafond VRAM : Nebula Engine n'en expose pas. Les profils limitent plutôt la résolution, la qualité des textures, les reflets et le ray tracing. **Mémoire système** agit sur la RAM, pas sur la VRAM; les mesures réelles se consultent dans le HUD F9 du jeu. Nebula Engine prend en charge les réglages qu'il expose; Nebula n'ajoute pas de faux curseurs pour l'anti-aliasing, le filtrage anisotrope ou la résolution dynamique.

## Mises à jour

Nebula vérifie le manifeste HTTPS de la dernière publication à chaque démarrage et affiche une demande de confirmation si une version plus récente existe. **Oui** télécharge l'exécutable, vérifie son SHA-256, l'installe après fermeture puis relance Nebula. **Non** ouvre la version actuelle sans installer la mise à jour. Aucune mise à jour du launcher ne s'installe sans confirmation. Les paramètres et caches locaux sont conservés.

Pour publier une version, créez une publication GitHub avec un tag `vX.Y.Z`; GitHub Actions compile l'exécutable, calcule le SHA-256 et ajoute le manifeste et le binaire à la publication.

Le moteur est téléchargé seulement quand on clique sur **Installer** :

- Nebula Engine Beta vient de la publication `moteur-2.0.0` de ce dépôt. C'est Tequila 1.1.0 (recompdev) modifié, moteur classique et version native, sous licence GPL-3.0-or-later. Son code complet est dans `engine/` (voir `ENGINE.md`). L'archive contient aussi la licence, les crédits et nos changements (`SOURCE.md`).
- Les shaders viennent de la publication officielle de Tequila 0.8.1, et ceux qui ont changé depuis sont dans notre archive.
- Les DLL de NVIDIA, AMD, Intel, Microsoft, SDL et MFG-Unlocker viennent de leurs auteurs. Nebula ne les redistribue pas, sauf `D3D12Core.dll` (DirectX 12 Agility SDK de Microsoft) : le programme du moteur la porte, sans la changer, avec sa licence (`licenses/D3D12-LICENSE.txt`).

Chaque fichier téléchargé est vérifié par SHA-256.

## Natif ou classique

À l'accueil, **Natif** fait préparer le jeu une fois pour ton PC, à partir de ta propre copie (version 1.0.2.1, 7,5 Go libres), puis charge ce qui est prêt. **Classique** traduit les shaders pendant le jeu. Ce que le natif fabrique reste sur ton PC et ne doit pas être partagé.

**Poser l'exe** met « Nebula Engine.exe » dans le dossier du jeu : un double-clic lance le jeu en natif, avec les sauvegardes et les réglages de Nebula.

## Limites

Le profil choisit les options disponibles dans le moteur récupéré par Nebula et selon le matériel détecté. Une préparation des shaders peut réduire les saccades de première visite, mais ne peut pas éliminer chaque freeze; pilotes, mods, stockage et scènes chargées comptent aussi. Frame Generation augmente les images affichées sans accélérer au même niveau le rendu du jeu et peut ajouter latence ou artefacts.

## Profil net / stable

Le profil **Qualité** change des réglages du jeu selon le matériel : DLSS sur RTX ou FSR sur Radeon si leurs fichiers sont installés, rendu limité à 60 FPS, netteté 0,3, filtrage 16×, flou de mouvement, profondeur de champ et brume de chaleur coupés. Jusqu'à 8 Go, les textures baissent d'un niveau. La sortie est en 1440p à partir de 8 Go et en 4K à partir de 12 Go si l'écran le permet, sinon en 1080p. La distance de dessin, la foule et le trafic restent à 100 %, le ray tracing reste actif et Frame Generation reste désactivée. **Qualité maximale** adapte ces limites : jusqu'à 8 Go, pas de 4K et textures un cran plus bas; sous 8 Go ou VRAM inconnue, sortie en 1080p; jusqu'à 6 Go, textures deux crans plus bas. Le ray tracing reste actif. L'enregistrement d'une combinaison manuelle risquée affiche un avertissement, que l'utilisateur peut outrepasser. Cela ne constitue pas un plafond matériel strict : Nebula Engine ne fournit pas cette API.

Sur RTX 20/30, le modèle DLSS K garde un bon équilibre de qualité et de coût GPU; M/L restent proposés pour comparaison, mais peuvent coûter davantage sans FP8. Sur RTX 40/50, Auto laisse le moteur et le pilote choisir un modèle selon le mode. DLSS propose Ultra Quality, Quality, Balanced, Performance, Ultra Performance et DLAA quand le runtime le permet.

Avec Nebula Engine 0.7+, les Radeon RDNA 2 et ultérieures sont prises en charge à titre expérimental et le profil choisit FSR. Sur Intel Arc, XeSS Super Resolution se choisit à la main si le runtime `libxess.dll` est installé. Les GPU Intel restent à vérifier sur du matériel réel. La génération XeSS (2× sur NVIDIA/AMD, jusqu'à 4× sur Intel Arc) reste une option séparée, désactivée par défaut. Le HUD F9 intégré affiche FPS et mesures sans installer d'overlay tiers.

## Pipelines

Avec Nebula Engine 0.7+, Nebula peut préparer les shaders avant de lancer le jeu : **Équilibré** prépare les compute shaders et les pipelines déjà utilisés; **Complet** fait plus de travail en amont; **Rapide** traduit sans précompiler les pipelines. Le cache est conservé et les marqueurs sont propres au GPU, pilote, moteur et mode choisi. Nebula reconnaît maintenant le manifeste Nebula Engine déjà présent et le réutilise; Nebula Engine complète les shaders manquants si nécessaire. Nebula laisse Nebula Engine adapter le travail de fond à la mémoire disponible et ne force aucun budget VRAM ni rétention supplémentaire.

## XeMFG

Sur les GPU RTX, Nebula vérifie les runtimes Intel XeSS requis par XeMFG. Sur Radeon, l'installation initiale récupère les runtimes officiels FSR et XeSS pour les options de Nebula Engine 0.7+. Les téléchargements et composants sont vérifiés par le script officiel; Nebula ne redistribue pas ces DLL sur GitHub.

## Serveurs — AmericasM

La page **Serveurs** montre les serveurs publics d'[AmericasM](https://americasm.tech), un multijoueur qui est un programme à part. **Rejoindre** ouvre l'AmericasM installé sur le PC, qui se connecte et lance le jeu avec ses propres réglages : le moteur, les profils et les mods de Nebula n'y servent pas. Nebula ne contient pas AmericasM et ne le télécharge pas. La liste est demandée à `americasm.tech` à l'ouverture de cette page ou avec **Actualiser**, jamais au démarrage.

## Zenix — menu autonome en jeu

L'onglet **Mods** propose **Installer / mettre à jour Zenix**. Nebula vérifie les empreintes du paquet, de `Zenix.asi` et de `ViceHook.dll`, vérifie que Nebula Engine et le jeu sont fermés, puis installe le menu et ses données dans le dossier `mods` du moteur sélectionné. Les réglages du jeu, de Nebula Engine et de Menyoo restent intacts. Le vieux `Zenix.dll` Menyoo installé par une version précédente n'est déplacé vers `Nebula-Zenix-backups` que si son empreinte correspond exactement à cette ancienne version.

Zenix est sa propre interface de menu en jeu, indépendante de Menyoo. Pour l'ouvrir sous Nebula Engine : **F4** au clavier ou **R1 + flèche gauche** sur une manette PlayStation. Le panneau de performances Zenix s'ouvre ou se ferme avec **Insert** et affiche FPS, temps par image, 1 % faible, CPU/RAM du processus, ainsi que l'utilisation VRAM attribuée au jeu lorsque Windows DXGI la fournit. **F10 reste au panneau de réglages Nebula Engine.** Lors de la première utilisation sous Nebula Engine, Nebula sauvegarde `ViceHook.ini` puis désactive seulement sa touche de rechargement Insert; le combo manette reste. Les raccourcis se changent dans **Zenix > Settings > Hotkeys**.

Zenix est un menu de mode histoire hors ligne basé sur Kerosene (MIT), avec ViceHook (MIT). Les crédits et licences tierces sont inclus dans le code source et `ZenixPackage.zip`. Il ne permet pas de tricher en ligne. Les options de graphismes/DLSS de Nebula restent liées aux fonctions que Nebula Engine expose réellement; Zenix n'invente pas de réglages du moteur.

Zenix 1.17.7 conserve les fonctions publiées en 1.17.6 : **Delta Force** et **Ratnik** comme tenues complètes enregistrables pour Jason et Lucia dans **Wardrobe > Tactical Outfit Pack**. Les tirs réels CC0 optionnels sont dans **Weapons > Weapon Sound Mod**; ce sont des couches pour les tirs du personnage et les sons originaux restent audibles. **Vehicle Spawner > Sound Mods** garde le prototype moteur synthétique désactivé par défaut. Les profils graphiques nets/stables sont dans **Graphiques** et restent adaptés au GPU, à la VRAM et à l'écran détectés; Nebula ne promet pas un nombre fixe de FPS. Le thème par défaut est « Nebula Violet • Liquide » : boutons en relief, vagues et un N en 3D. Une courte animation s'affiche au démarrage; elle se passe avec « Passer » et se coupe dans **Outils**. Les autres styles restent au choix.

La version 1.10.0 pousse **Police Mode** plus loin : les appels mènent à des braquages de banque ou de commerce avec deux suspects et un otage à secourir. Un agent d'accueil apparaît au commissariat pour ouvrir le casier de service. Les modèles de police se chargent pendant le service, et les interventions ont des repères dédiés. Zenix ne peut pas sauter directement une mission ; l'action Mission force un échec normal pour que le jeu affiche ses propres choix de reprise ou de saut.

La version actuelle ajoute aussi une action facultative **Appliquer le style moderne** (elle ne remplace pas l'apparence enregistrée avant sélection), un accès direct à la recherche de PNJ et au modèle Mandy, un Dominator Buggy présent dans les données du jeu, et une bascule rapide des balles explosives. Les véhicules et skins personnalisés nécessitent leurs propres fichiers de modèle et de texture compatibles.
## Compilation locale

Sur Windows avec les assemblages de référence .NET Framework 4.8 (présents dans Visual Studio/Build Tools):

```powershell
    cmd /c "cd /d Zenix && build.bat < nul"
    .\Build-Release.ps1 -Version 1.17.7 -Repository nebulabeta/NebulaLauncher -ViceHookPath Zenix\build\ViceHook.dll
```

La compilation crée `dist\NebulaLauncher.exe`, `dist\ZenixPackage.zip` et `dist\NebulaUpdate.json`. `ViceHook.dll` doit provenir du paquet Nebula Engine compatible publié et être vérifié par SHA-256; le workflow GitHub épingle sa source et contrôle l'empreinte.
Le script repère le compilateur .NET Framework classique, Roslyn dans Visual Studio ou le compilateur Roslyn du SDK .NET.
