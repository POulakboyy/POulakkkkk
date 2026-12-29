# Virée, lot 1 : rouler seul. Plan de construction

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Enregistrer un trajet moto ou voiture, téléphone verrouillé, et en montrer le bilan, la vitesse de pointe, les points et les statistiques, sans compte ni réseau.

**Architecture:** Les calculs sont des fonctions pures (`src/domain`) appliquées à la suite des positions enregistrées. L'état d'un trajet se reconstruit toujours en rejouant ses positions depuis la base : c'est ce qui permet de survivre à un plantage. Les écrans lisent un contrôleur unique (`src/tracking/controller.ts`) alimenté par une source de positions interchangeable (téléphone, ou simulation dans le navigateur).

**Tech Stack:** Expo SDK 58, TypeScript, expo-router, expo-location, expo-task-manager, expo-sqlite, expo-notifications, MapLibre, Vitest.

**Spec:** `docs/superpowers/specs/2026-12-28-virees-entre-potes-design.md`

## Global Constraints

- Tout vit dans `viree/`, sans dépendance vers le reste du dépôt.
- iPhone et Android. Aucune clé, adresse ou trace réelle dans le dépôt (il est public).
- Interface en français, textes réunis dans `src/i18n/fr.ts`.
- Tous les seuils sont dans `src/domain/settings.ts`, et nulle part ailleurs.
- La vitesse ne rapporte jamais de points. La vitesse de pointe ne quitte pas le téléphone.
- Installer les paquets avec `npx expo install`. Ne jamais éditer `ios/` ou `android/`.

## Review Focus

1. Positions arrivant par paquets, en double ou dans le désordre après un réveil du téléphone : ni km en trop, ni plantage (tâche 1).
2. Tunnel de 2 km sans GPS : la distance est comptée, sans fausse pointe à la sortie (tâches 1 et 2).
3. Plein d'essence en marchant dans la station : un seul arrêt, pas de km (tâche 1).
4. Appli tuée en roulant puis rouverte 20 min plus tard : le trou n'est compté ni en km ni en temps (tâches 1 et 5).
5. « Démarrer » touché par erreur puis « Terminer » : aucun trajet vide dans la liste (tâche 5).

## Fichiers

| Fichier | Rôle |
|---|---|
| `src/domain/types.ts`, `settings.ts`, `geo.ts` | Types, seuils, géométrie |
| `src/domain/ride.ts` | État d'un trajet, position après position |
| `src/domain/topSpeed.ts` | Vitesse de pointe |
| `src/domain/points.ts` | Routes neuves, sinuosité, points |
| `src/domain/summary.ts`, `stats.ts`, `format.ts` | Bilan, statistiques, mise en forme |
| `src/storage/` | Base locale |
| `src/tracking/` | Source de positions, tâche de fond, contrôleur, notifications |
| `src/app/`, `src/ui/` | Écrans et composants |

### Task 1: Trajet, distance et arrêts

**Files:** Create `src/domain/{types,settings,geo,ride}.ts` ; Test `src/domain/ride.test.ts`, helper `src/domain/testing/simulate.ts`

**Interfaces — Produces:**
- `Fix = { t: number; lat: number; lon: number; acc: number | null; speed: number | null; seg: number }` (ms, degrés, m, m/s)
- `RideState` avec `distanceM, movingMs, restMs, phase: 'waiting' | 'moving' | 'stopped' | 'paused' | 'ended', stops: Stop[], path: PathPoint[], firstMoveAt, lastMoveAt`
- `newRide(startedAt: number): RideState`, `step(state: RideState, fix: Fix): RideEvent[]` (modifie `state`), `tick(state, now): RideEvent[]`
- `RideEvent = 'askEnd' | 'paused' | 'resumed' | 'autoEnd'`

- [ ] Tests : ligne droite de 10 km à 90 km/h donne 10 km à 1 % près et la bonne durée ; position à 50 m de précision ignorée ; doublons et désordre ignorés ; saut de 2 km en 1 s ignoré ; feu rouge de 40 s compté en roulage ; plein de 6 min avec marche à 5 km/h donne un seul arrêt et 0 m ; tunnel de 80 s compté ; changement de `seg` ou trou de plus de 5 min ni en km ni en temps ; `askEnd` à 10 min, `paused` à 45 min, `resumed` après 30 s au-dessus de 20 km/h, `autoEnd` à 2 h.
- [ ] Les voir échouer (`npx vitest run src/domain/ride.test.ts`), implémenter, les voir passer, commit.

### Task 2: Vitesse de pointe

**Files:** Create `src/domain/topSpeed.ts` ; Test `src/domain/topSpeed.test.ts`

**Interfaces — Produces:** `TopSpeed = { mps: number; lat: number; lon: number; t: number }`, `topSpeed(fixes: Fix[]): TopSpeed | null`

- [ ] Tests : plateau de 3 s à 130 km/h donne 130 ; pic isolé à 240 ignoré ; précision de 20 m ignorée ; vitesse incohérente de plus de 20 % avec la distance ignorée ; jamais à cheval sur deux `seg` ni sur un tunnel ; la plus basse des mesures de la fenêtre est retenue.
- [ ] Échec, implémentation, succès, commit.

### Task 3: Routes neuves, sinuosité et points

**Files:** Create `src/domain/points.ts` ; Test `src/domain/points.test.ts`

**Interfaces — Produces:** `analyseTrack(path: PathPoint[], isKnown: (cell: string) => boolean): TrackAnalysis` (échantillons tous les 25 m avec `isNew`, `isWinding`, plus `cells: string[]`), `candidateCells(path): string[]`, `scorePoints(analysis, alreadyTodayM: number): Points`, `Points = { km, newRoad, winding, total, cappedM }`

- [ ] Tests : route inconnue neuve à 100 %, la même refaite à 0 %, même décalée de 10 m ; aller-retour neuf seulement à l'aller ; ligne droite bruitée, quadrillage de ville et rond-point isolé non sinueux ; suite de virages de 60 m de rayon sinueuse ; même tracé à 40 ou 120 km/h donne les mêmes points ; plafond de 400 km par jour.
- [ ] Échec, implémentation, succès, commit.

### Task 4: Bilan, statistiques et base

**Files:** Create `src/domain/{summary,stats,format}.ts`, `src/storage/{store,sqlStore}.ts` ; Test à côté de chacun, avec `node:sqlite`

**Interfaces — Produces:**
- `RideSummary = { startedAt, endedAt, totalMs, movingMs, distanceM, avgMps, top: TopSpeed | null, stops, points, path, windingM, newRoadM }`, `summarize(fixes, startedAt, ctx): RideSummary | null` (`null` sous 200 m)
- `computeStats(rides, filter: { vehicle?: Vehicle; period: 'month' | 'year' | 'all'; now: number }): Stats`
- `RideStore` : `startRide`, `appendFixes`, `activeRide`, `bumpSegment`, `fixesOf`, `finishRide`, `discardRide`, `listRides`, `getRide`, `deleteRide`, `knownCells`, `distanceOnDay`, `purgeRawFixes`, `getPref`, `setPref`

- [ ] Tests, dont : supprimer un trajet efface ses cases et ses points ; base rouverte après coupure retrouve toutes les positions ; positions brutes effacées après 30 jours, bilan conservé.
- [ ] Échec, implémentation, succès, commit.

### Task 5: Suivi en arrière-plan

**Files:** Create `src/tracking/{controller,source,source.web,task,notify,notify.web}.ts` ; Test `src/tracking/controller.test.ts` avec une source factice

**Interfaces — Produces:** `RideController` : `start(vehicle)`, `finish(): Promise<number | null>`, `resume()`, `restore()`, `ingest(fixes)`, `subscribe(fn)`, `snapshot(): LiveRide | null`

- [ ] Tests : trajet complet enregistré ; redémarrage à froid reconstruit l'état ; dernière position vieille de plus de 60 s demande « reprendre ou terminer » et ouvre un nouveau segment ; plus de 2 h termine tout seul ; faux départ non enregistré ; `autoEnd` arrête la source.
- [ ] Échec, implémentation, succès, commit.

### Task 6: Écrans

**Files:** Create `src/app/{_layout,index,trajets,trajet/[id]}.tsx`, `src/ui/*`, `src/i18n/fr.ts` ; config `app.json`, `eas.json`

- [ ] Onglets Rouler et Trajets ; écran de route plein écran au-dessus de 10 km/h ; « Maintenir pour terminer » ; bilan avec carte, ruban de route et pointe ; statistiques filtrables ; suppression confirmée ; demandes d'autorisation expliquées ; messages de refus utiles.
- [ ] Vérifier au navigateur avec un trajet simulé (`npx expo export -p web`), captures en clair et en sombre, puis `npx tsc --noEmit` et `npx expo export -p ios -p android`.
- [ ] README avec la marche à suivre pour installer l'appli. Commit.

**Fin du lot :** « terminé » seulement après un vrai trajet, téléphone en poche.
