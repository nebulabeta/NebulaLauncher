/* Après chaque modification de ce fichier : python gen.py (sinon le navigateur le refuse).
   Tout ce qui change d'une version à l'autre est ici.
   Laisse url vide ("") et le bouton affiche « Téléchargement indisponible ». */
window.NEBULA = {
  nom: "Nebula Launcher",
  version: "1.51.0",
  depot: "https://github.com/nebulabeta/NebulaLauncher",
  // Avant cette heure, les boutons du .exe sont bloqués. Mets "" pour ouvrir tout de suite.
  ouverture: "2026-12-25T23:50:00+01:00",
  telechargements: [
    {
      nom: "Nebula Launcher",
      description: "Le launcher complet dans un seul fichier, avec les modes PS5 et PS5 Pro, le réglage auto et quatre langues.",
      fichier: "NebulaLauncher.exe",
      url: "https://github.com/nebulabeta/NebulaLauncher/releases/download/v1.51.0/NebulaLauncher.exe",
      version: "1.51.0",
      taille: "32,9 Mo",
      systeme: "Windows",
      sha256: "1a0370130c5a8c9ff7da52712cb8cf5852ddfef016119de51dad8f138c075288"
    }
  ],
  source: "https://github.com/nebulabeta/NebulaLauncher/archive/refs/tags/v1.51.0.zip",
  captures: {
    accueil:    { image: "assets/accueil",    legende: "Tous les réglages importants sont sur l'accueil : mode, DLSS, qualité et Frame Generation." },
    graphiques: { image: "assets/graphiques", legende: "Series S, Series X, PS5 et PS5 Pro, puis cinq profils calculés pour ta carte." },
    mods:       { image: "assets/mods",       legende: "Zenix s'installe d'un clic. Chaque fichier est contrôlé par son empreinte." },
    outils:     { image: "assets/outils",     legende: "Les chemins, le matériel détecté et l'état du PC en direct, au même endroit." }
  }
};
