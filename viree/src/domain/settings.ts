/** Tous les seuils de calcul, à ajuster après de vrais trajets. */
const kmh = (v: number) => v / 3.6;
const min = (v: number) => v * 60_000;

export const S = {
  // Positions
  maxAccuracyM: 30,
  minStepM: 5,
  maxPlausibleMps: 100,
  maxRejectedInARow: 5,
  /** Au-delà, la vitesse GPS d'une position ne décrit plus tout l'intervalle. */
  sparseMs: 10_000,
  /** Au-delà, ce n'est plus un tunnel : on ne sait pas ce qui s'est passé. */
  maxSignalLossMs: min(5),

  // Arrêts
  slowMps: kmh(3),
  stopAfterMs: min(1),
  leaveMps: kmh(10),
  leaveHoldMs: 3_000,
  listedStopMs: min(3),
  sameStopM: 150,

  /** Sans vitesse GPS, on la mesure sur cette durée : le tremblement d'une position ne compte plus. */
  speedWindowMs: 10_000,
  /** Presque arrêté aussi longtemps, puis jamais au-dessus de 10 km/h : on s'est garé et on marche. */
  parkedHintMs: 20_000,
  parkedAfterMs: min(5),
  /** En roulant, au-delà de cette durée sans position fiable, on est sans doute garé à couvert. */
  noFixStopMs: min(10),

  // Fin de trajet
  askEndMs: min(10),
  pauseMs: min(45),
  resumeMps: kmh(20),
  resumeHoldMs: 30_000,
  autoEndMs: min(120),
  minRideM: 200,

  // Vitesse de pointe
  topAccuracyM: 15,
  topMinFixes: 3,
  topMinSpanMs: 1_900, // 2 s, avec la marge d'une horloge GPS à 1 Hz
  topMaxStepMs: 2_500,
  topMaxMismatch: 0.2,

  // Points
  sampleM: 25,
  cellM: 50,
  /** Repasser sur une case plus de 1 km après : c'est une route déjà faite. */
  sameTripRepeatM: 1_000,
  dailyCapM: 400_000,

  // Sinuosité
  bendMinTurnDeg: 5,
  bendMinTotalDeg: 20,
  cornerTurnDeg: 75,
  hairpinTotalDeg: 130,
  windingBlockM: 500,
  windingShare: 0.4,

  // Reprise et stockage
  staleMs: min(1),
  keepRawFixesMs: 30 * 24 * 60 * 60_000,
  simplifyM: 4,
  /** Au-dessus, seul l'écran de route reste accessible. */
  lockUiMps: kmh(10),
} as const;
