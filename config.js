/* Après chaque modification de ce fichier : python gen.py (sinon le navigateur le refuse).
   Tout ce qui change d'une version à l'autre est ici.
   Laisse url vide ("") et le bouton affiche « Téléchargement indisponible ». */
window.NEBULA = {
  nom: "Nebula Launcher",
  version: "1.54.1",
  depot: "https://github.com/nebulabeta/NebulaLauncher",
  // Avant cette heure, les boutons du .exe sont bloqués. Mets "" pour ouvrir tout de suite.
  ouverture: "2026-12-25T23:50:00+01:00",
  telechargements: [
    {
      nom: "Nebula Launcher",
      description: "Le launcher complet dans un seul fichier, avec les modes PS5 et PS5 Pro, le réglage auto et quatre langues.",
      fichier: "NebulaLauncher.exe",
      url: "https://github.com/nebulabeta/NebulaLauncher/releases/download/v1.54.1/NebulaLauncher.exe",
      version: "1.54.1",
      taille: "33,1 Mo",
      systeme: "Windows",
      sha256: "2f58b44552e7e359c63285ed3f5642ee3cfe46e8e99247f59fe8dd23b0462db7"
    }
  ],
  source: "https://github.com/nebulabeta/NebulaLauncher/archive/refs/tags/v1.54.1.zip",
  captures: {
    accueil:    { image: "assets/accueil",    legende: "Tous les réglages importants sont sur l'accueil : mode, DLSS, qualité et Frame Generation." },
    graphiques: { image: "assets/graphiques", legende: "Series S, Series X, PS5 et PS5 Pro, puis cinq profils calculés pour ta carte." },
    mods:       { image: "assets/mods",       legende: "Zenix s'installe d'un clic. Chaque fichier est contrôlé par son empreinte." },
    outils:     { image: "assets/outils",     legende: "Les chemins, le matériel détecté et l'état du PC en direct, au même endroit." }
  }
};
