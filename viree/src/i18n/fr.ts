/** Tous les textes de l'appli. */
export const fr = {
  app: 'Virée',
  tabs: { ride: 'Rouler', trips: 'Trajets' },
  vehicle: { moto: 'Moto', voiture: 'Voiture' },

  ride: {
    start: 'Démarrer',
    starting: 'Recherche du GPS',
    lastTrip: 'Dernier trajet',
    empty: 'Ta première route s’écrira ici. Démarre, range ton téléphone et roule.',
    tooShort: 'Trajet de moins de 200 m : il n’a pas été enregistré.',
  },

  live: {
    waiting: 'Prêt. Le compteur part quand tu roules.',
    stopped: 'À l’arrêt',
    lost: (since: string) => `Signal GPS perdu depuis ${since}. Les km repartent dès qu’il revient.`,
    paused: 'En pause. Le trajet reprend quand tu repars.',
    duration: 'Durée',
    average: 'Moyenne',
    hold: 'Maintenir pour terminer',
    holding: 'Garde le doigt appuyé',
    interrupted: 'Le suivi a été coupé',
    interruptedBody: 'L’appli a été fermée pendant ce trajet. La partie manquante ne sera pas comptée.',
    resume: 'Reprendre le trajet',
    finish: 'Terminer ici',
  },

  denied: {
    title: 'Virée n’a pas accès à ta position',
    body: 'Sans elle, impossible de mesurer un trajet. Autorise la position exacte dans les réglages du téléphone, puis démarre à nouveau.',
    settings: 'Ouvrir les réglages',
  },
  off: {
    title: 'La localisation est désactivée',
    body: 'Active-la dans les réglages du téléphone, puis démarre à nouveau.',
  },
  failed: {
    title: 'Le GPS n’a pas démarré',
    body: 'Réessaie. Si ça recommence, redémarre le téléphone.',
  },
  close: 'Fermer',

  trips: {
    period: { month: 'Ce mois', year: 'Cette année', all: 'Tout' },
    allVehicles: 'Tous',
    empty: 'Rien à afficher ici. Change les filtres, ou va rouler.',
    moving: 'de roulage',
    average: 'de moyenne',
    longest: 'au plus long',
    backup: 'Tes trajets sont gardés dans ce téléphone, et nulle part ailleurs. Si tu le perds, ils sont perdus aussi.',
  },

  trip: {
    missing: 'Ce trajet n’existe plus.',
    back: 'Trajets',
    moving: 'Temps de roulage',
    total: 'Durée totale',
    average: 'Moyenne en roulant',
    top: 'Vitesse de pointe GPS',
    topAt: (km: string, time: string) => `Au km ${km}, à ${time}. Toi seul la vois.`,
    noTop: 'Pas assez de mesures fiables sur ce trajet.',
    road: 'La route, du départ à l’arrivée',
    legendNew: 'Jamais faite',
    legendKnown: 'Déjà faite',
    legendWinding: 'Sinueuse',
    legendStop: 'Arrêt',
    legendTop: 'Pointe',
    points: 'Points',
    pointsKm: 'Kilomètres',
    pointsNew: 'Routes jamais faites',
    pointsWinding: 'Routes sinueuses',
    capped: (km: string) => `${km} au-delà de 400 km dans la journée : sans points. Repose-toi.`,
    stops: 'Arrêts',
    stopAt: (km: string) => `Au km ${km}`,
    remove: 'Supprimer ce trajet',
    removeTitle: 'Supprimer ce trajet ?',
    removeBody: 'Son tracé et ses points seront perdus.',
    cancel: 'Garder',
    confirm: 'Supprimer',
  },

  tracking: {
    title: 'Trajet en cours',
    body: 'Virée enregistre ta route.',
  },
  notify: {
    channel: 'Trajet en cours',
    askEnd: { title: 'Trajet terminé ?', body: 'Tu es à l’arrêt depuis 10 min. Ouvre Virée pour le terminer.' },
    resumed: { title: 'Trajet repris', body: 'Tu roules à nouveau, le compteur aussi.' },
    autoEnded: { title: 'Trajet terminé', body: 'Aucun mouvement depuis 2 h. Le bilan t’attend.' },
  },
};
