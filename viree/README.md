# Virée

Appli iPhone et Android pour rouler, seul ou entre potes. Faite avec Expo.

**Lot 1, rouler seul :** trajet enregistré téléphone verrouillé, km et moyenne en direct, arrêts, vitesse de pointe GPS, points (km, routes jamais faites, routes sinueuses), carte et statistiques. Tout reste sur le téléphone.

**Lot 2, potes et profil :** les écrans sont dessinés et se visitent dans l'aperçu, avec des personnes inventées (`src/social/demo.ts`). Sur un téléphone, `social` vaut `null` tant que le serveur n'existe pas : le profil n'affiche que tes trajets, et l'onglet Potes est masqué.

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

Pour passer par TestFlight, sans enregistrer chaque iPhone :

```bash
npx eas-cli@latest build --profile testflight --platform ios
npx eas-cli@latest submit --platform ios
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
- `src/social` : mon profil, mes statistiques publiques et ce que les autres partagent.
- `src/ui`, `src/app` : les écrans. Les textes sont dans `src/i18n/fr.ts`.
- Les fichiers `.web` ne servent qu'à l'aperçu.

## Le dessin

Sobre : du bitume, de l'encre et des filets. La seule couleur est la route parcourue, du rouge des feux arrière au blanc des phares.

- **Virée Trace**, la police du nom et des nombres, est dessinée pour l'appli par `design/police.py`. Relancer le script après une retouche : il écrit le `.ttf` dans `assets`. Le reste est en Instrument Sans.
- Le verre (`src/ui/Glass.tsx`) est réservé à ce qui flotte : barre d'onglets, bouton retour, panneau de route. C'est le Liquid Glass d'Apple à partir d'iOS 26, une surface unie ailleurs.
- Le portrait d'une personne est la forme d'une route, pas une photo.
- L'icône vient de `design/icone.svg`. `assets/notification-icon.png` est le même tracé en blanc sur fond transparent, comme Android le demande.

La carte utilise OpenFreeMap et OpenStreetMap, dont la mention doit rester visible.
