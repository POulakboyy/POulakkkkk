# Virée

Appli iPhone et Android pour rouler, seul ou entre potes. Faite avec Expo.

**Lot 1, rouler seul :** trajet enregistré téléphone verrouillé, km et moyenne en direct, arrêts, vitesse de pointe GPS, points (km, routes jamais faites, routes sinueuses), carte et statistiques. Tout reste sur le téléphone.

La conception complète est dans [`docs/superpowers/specs`](../docs/superpowers/specs/2026-12-28-virees-entre-potes-design.md).

## Aperçu dans un navigateur

```bash
npm install
npx expo start --web
```

Les trajets y sont inventés et le GPS simulé. La carte n'y a pas de fond.

## Installer sur un téléphone

Il faut un compte Expo gratuit. La construction se fait dans le cloud : pas besoin de Mac.

```bash
npm install
npx eas-cli@latest login
npx eas-cli@latest build --profile essai --platform android
```

À la fin, un lien s'affiche. L'ouvrir sur le téléphone Android installe l'appli.

Pour l'iPhone, il faut en plus un compte Apple Developer (99 $ par an) :

```bash
npx eas-cli@latest device:create
npx eas-cli@latest build --profile essai --platform ios
```

L'appli ne marche pas dans Expo Go, à cause de la carte et du suivi en arrière-plan.

## Vérifier

```bash
npm test
npm run typecheck
npm run lint
```

## Où sont les choses

- `src/domain` : les calculs (trajet, vitesse de pointe, points, bilan). Aucun lien avec le téléphone, tout est testé. Les seuils sont dans `settings.ts`.
- `src/storage` : la base du téléphone.
- `src/tracking` : le GPS en arrière-plan, les notifications et la reprise après une coupure.
- `src/ui`, `src/app` : les écrans. Les textes sont dans `src/i18n/fr.ts`.
- Les fichiers `.web` ne servent qu'à l'aperçu.

## Le dessin

L'idée : une route de nuit en pose longue. Le rouge des feux arrière s'éclaircit jusqu'au blanc des phares, et ce dégradé sert partout : tracé, grands nombres, tour des boutons.

- **Virée Trace** (titres, boutons) et **Virée Phares** (chiffres à trois lignes) sont dessinées pour l'appli par `design/police.py`. Relancer le script après une retouche : il écrit les `.ttf` dans `assets`.
- En roulant, le compteur prend des chiffres pleins : ils se lisent plus vite que les chiffres à trois lignes.
- Le verre (`src/ui/Glass.tsx`) est le Liquid Glass d'Apple à partir d'iOS 26. Ailleurs, c'est un verre fumé sans flou.
- L'icône vient de `design/icone.svg`.

La carte utilise OpenFreeMap et OpenStreetMap, dont la mention doit rester visible.
