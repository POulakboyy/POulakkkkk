# Appli de virées entre potes : conception

Date : 28 décembre 2026. Statut : **validé le 28 décembre 2026**, avec Android dès la première version. Nom de travail : **Virée** (provisoire, à remplacer quand on veut).

Les décisions marquées **[demandé]** viennent du porteur du projet. Celles marquées **[proposé]** sont des choix faits en rédigeant, à corriger si besoin.

## Pourquoi

Rouler à moto ou en voiture avec ses potes, se voir en direct, se rejoindre, se lancer de petits défis, organiser des sorties, et garder les statistiques de chaque trajet. **[demandé]**

Liberty Rider fait déjà le partage de position et les itinéraires. L'ambition : un Waze amélioré pour une communauté qui aime rouler et veut s'entraider. **[demandé]** Ce qui doit distinguer Virée :

1. le groupe de potes : se voir, se rejoindre, se défier, partir ensemble ;
2. la station habituelle, proposée toute seule dès qu'on planifie un trajet qui passe par là. Waze n'accepte qu'un arrêt par trajet, ajouté à la main ;
3. les infos sur les virages et l'état des routes, partagées entre gens qui roulent. Elles restent utiles longtemps, même avec peu d'utilisateurs.

**C'est réussi si** une bande de 3 à 10 potes fait une sortie complète avec l'appli, sans trou dans leur tracé et sans avoir à toucher le téléphone en roulant.

**C'est raté si** l'appli pousse à rouler plus vite, vide la batterie avant la fin de la balade, ou montre à quelqu'un où un membre habite.

## Périmètre

**Dans la première version :** suivi de trajet, bilan et statistiques, points, profil public et abonnements **[demandé]**, groupes, carte en direct, rejoindre un pote, planificateur avec arrêts habituels, signalements, sorties, défis. Sur **iPhone et Android** **[demandé]**.

**Pas dans la première version :**

| Écarté | Raison |
|---|---|
| Guidage vocal maison | Le plus gros morceau, pour un résultat moins bon que Waze ou Plans |
| Détection de chute | Peu fiable, elle donnerait une fausse sécurité |
| CarPlay | Demande l'accord d'Apple ; à faire ensuite, sans rien bloquer d'ici là |
| Messagerie, photos, commentaires libres, abonnement payant | Hors de l'idée de départ, et à modérer |

**Jamais :** de points, de défi ou de classement fondés sur la vitesse. La règle 1.4.5 d'Apple permet de refuser les applis dont les défis poussent à prendre des risques.

## Approches envisagées

| Approche | Pour | Contre |
|---|---|---|
| **A. Expo (React Native), retenue [demandé]** | Aucun Mac nécessaire, iPhone et Android avec le même code, logique testable automatiquement | Un peu moins direct pour CarPlay ; le suivi s'arrête si l'appli est complètement fermée |
| B. Swift, iPhone uniquement | Meilleure intégration à l'iPhone et à CarPlay | Mac obligatoire, et le porteur du projet n'en a pas ; exclut les potes sur Android |
| C. Site web | Rien à installer | Perd la position dès que l'écran se verrouille |

## L'appli, écran par écran

Quatre onglets : **Rouler**, **Potes**, **Planifier**, **Profil**. La liste complète des trajets s'ouvre depuis le profil.

### Rouler

- Choix moto ou voiture (le dernier choix est gardé), choix de qui me voit : un ou plusieurs groupes, ou personne.
- Un gros bouton **Démarrer**.
- En route : la carte, les km, la durée, la vitesse moyenne, et les potes en train de rouler. Chiffres très grands, un seul bouton (**Terminer**, à maintenir appuyé), écran allumé tant que l'appli est affichée.
- Dès qu'on roule, et jusqu'à un vrai arrêt (plus d'une minute), les autres onglets sont remplacés par l'écran de route. Un feu rouge ou un ralentissement ne change rien : le bouton **Terminer** ne bouge jamais sous le doigt. **[proposé]**
- Le suivi continue téléphone verrouillé, dans la poche ou avec Waze au premier plan.

```
┌──────────────────────────┐
│  [ carte + potes ]       │
│   ● Toi     ○ Sam        │
│                          │
│   84,2 km                │
│   1 h 32    moy. 61 km/h │
│                          │
│  [ Maintenir : Terminer ]│
└──────────────────────────┘
```

**Fin de trajet.** Le partage s'arrête quand on termine. Après 10 min sans bouger, une notification demande « Trajet terminé ? ». Ensuite **[proposé]** :

- après 45 min d'arrêt, le trajet passe **en pause** et le partage est suspendu : les potes voient « en pause », sans position ;
- il reprend tout seul si on repart en véhicule (30 s au total au-dessus de 20 km/h, feux rouges non compris) dans les 2 h, avec une notification. Un repas pendant une sortie ne coupe donc rien ;
- au-delà de 2 h, ou après 10 min d'arrêt dans une zone privée, il se termine, à l'heure du dernier mouvement.

**Si l'appli a été fermée ou a planté**, elle propose à la réouverture de reprendre ou de terminer, et continue seule si on roule déjà. Le trou est affiché sur le tracé, et n'est compté ni en km ni en temps de roulage. Si plus aucune position n'arrive pendant 15 min, le téléphone prévient de lui-même, même si l'appli a été tuée.

### Potes

- La carte en direct des membres qui roulent : prénom, moto ou voiture, km parcourus, moyenne, et âge de la dernière position.
- Un pote sans réseau reste affiché en gris, avec « il y a 3 min ». Si on ouvre la carte pendant sa coupure, on voit « en attente de position » : le serveur n'en garde aucune.
- Toucher un pote ouvre **Rejoindre** : sa position actuelle ou, s'il suit un trajet planifié partagé, son prochain arrêt. L'itinéraire s'ouvre dans Plans ou Waze.
- Les groupes : création, invitation par lien ou par code, 20 membres au maximum, départ libre. Le créateur peut retirer un membre et renouveler le code. S'il part, le plus ancien membre prend sa place.

- Le fil : les trajets que les gens que je suis ont choisi de partager, du plus récent au plus ancien. Un seul geste possible, **Bravo**. Pas de commentaires.

### Profil **[demandé]**

- Nom, moto ou voiture, abonnés, abonnements, km des 12 derniers mois, nombre de trajets, points et km sinueux. Tout cela est public.
- **Suivre demande l'accord de la personne [proposé].** Les statistiques se voient sans être accepté ; les trajets partagés, seulement après. Un trajet montre où quelqu'un roule et quand : il ne doit pas être ouvert à des inconnus.
- **Jamais publics [proposé] :** vitesse de pointe, moyenne, durée d'un trajet et heure de départ. Avec la distance et la durée, on retrouve la moyenne.
- **Trajet par trajet :** rien n'est partagé sans l'avoir choisi à la fin du trajet. Les zones privées sont coupées avant l'envoi.
- Le portrait est la forme d'une route du profil, pas une photo : rien à modérer.
- Signaler et bloquer un profil, retirer un abonné, supprimer son compte. Apple l'exige dès que des gens se voient entre eux.

### Planifier

- Départ, arrivée, et jusqu'à 14 arrêts ou points de passage, réordonnables. Options : éviter autoroutes, éviter péages.
- Résultat : tracé, distance, durée estimée **sans trafic**, ce qui est affiché clairement.
- Le trajet est enregistré et peut être partagé avec un groupe.
- **Partir** ouvre le guidage :
  - **Plans** reçoit tous les arrêts d'un coup ;
  - **Waze** n'en accepte qu'un : l'appli ouvre le premier, puis, une fois arrêté sur place, une notification propose d'ouvrir le suivant.
- L'application de guidage peut choisir une autre route entre deux arrêts. Pour imposer une route, on ajoute un **point de passage**. Waze ne reçoit que les vrais arrêts, pas ces points : l'appli le signale et conseille Plans pour ces trajets.

**Arrêts habituels [demandé].** On enregistre un lieu (essence, pause, autre) avec un sens de circulation :

- depuis le bilan d'un trajet, en touchant un arrêt : le sens est repris du trajet ;
- depuis la carte : on tourne une flèche, ou on choisit « peu importe le sens ».

La proposition se fait en planifiant, jamais en roulant. À chaque calcul d'itinéraire, l'appli cherche les arrêts habituels situés à moins de 2 km du tracé et dans le bon sens (écart de 60° au plus). Elle calcule le détour réel et le propose s'il fait moins de 5 min :

> Ta station est sur la route : +2 min. **Ajouter** · **Toujours l'ajouter** · Pas cette fois

« Toujours l'ajouter » la met d'office dans les prochains trajets, avec un bouton pour la retirer. Elle est placée au bon endroit entre les autres arrêts.

### Signalements

**Trois familles [demandé] :**

| Famille | Exemples | Durée de vie sans confirmation |
|---|---|---|
| Virage et route | virage qui se referme, mauvais revêtement, belle route | permanente, jusqu'à contradiction |
| Danger | gravillons, gasoil, trou, animaux, accident | 3 h (accident), 3 jours (gravillons, gasoil, animaux), 30 jours (trou) |
| Contrôle | police, radar mobile, radar fixe | 45 min (police), 2 h (radar mobile), permanente (radar fixe) |

**Signaler sans se mettre en danger [proposé].** L'écran de route a deux très gros boutons, utilisables avec des gants si le téléphone est sur un support :

- **Attention** envoie tout de suite un danger à cet endroit ;
- **Contrôle** envoie tout de suite un contrôle.

Le détail (gravillons, virage qui se referme, radar ou police) se précise à l'arrêt suivant. Téléphone en poche, on ajoute ses signalements après coup, en touchant le tracé du bilan.

**Être prévenu.** Annonce vocale dans le casque, environ 10 s avant, même téléphone verrouillé ou avec Waze devant : « Gravillons dans 200 mètres ». Seulement dans le bon sens de circulation. Chaque famille peut être coupée. « Belle route » n'est pas annoncée : elle s'affiche sur la carte et dans le planificateur.

**Fiabilité.** Chacun peut confirmer, ou toucher « Plus là ». Deux avis contraires de personnes différentes masquent le signalement. 20 signalements au plus par jour et par personne. Aucun texte libre, donc rien à modérer à la main.

**Qui voit quoi.** Les signalements sont visibles par tous les utilisateurs de l'appli, sans le nom de l'auteur. Les positions et les statistiques restent réservées aux groupes.

**Radars et police selon le pays.** Cette famille ne s'active que dans les pays d'une liste autorisée, d'après la position ; ailleurs, ni boutons, ni affichage, ni annonce. Au lancement : **Belgique et Pays-Bas**.

| Pays | Règle trouvée le 28 décembre 2026, à revérifier avant publication |
|---|---|
| Belgique | Applis communautaires autorisées ; seuls les détecteurs d'ondes sont interdits ([SPF Mobilité](http://mobilit.belgium.be/fr/faq/la-recidive-sapplique-lusage-dun-detecteur-de-radar-puis-je-utiliser-mon-coyote)) |
| Pays-Bas | Autorisées, selon l'ANWB (source indirecte) |
| France | Emplacement exact des radars interdit ; le signalement de certains contrôles peut être bloqué (Code de la route, L130-11) |
| Allemagne, Luxembourg | Usage interdit au conducteur, avec une exception partielle au Luxembourg ([ADAC](https://www.adac.de/verkehr/recht/verkehrsvorschriften-deutschland/radarwarner/)) |

Apple interdit d'afficher les contrôles d'alcoolémie non publiés par la police (règle 1.4.4). L'appli ne propose donc que « contrôle », sans jamais en préciser le motif. Virages et dangers fonctionnent dans tous les pays.

**Données de départ.** Les radars fixes sont repris d'OpenStreetMap, à la couverture inégale. Les signalements de Waze ne sont pas repris.

**Limite connue.** La police en direct n'est fiable qu'avec beaucoup d'utilisateurs au même endroit. Au début, Waze restera meilleur sur ce point.

### Sorties

Dans l'onglet Potes, par groupe : titre, lieu et heure de rendez-vous, trajet planifié (facultatif), réponses oui, peut-être ou non. Rappel une heure avant. Le jour J, **Démarrer avec le groupe** lance le trajet, partagé avec ce groupe et rattaché à la sortie.

### Défis et classement

Un défi appartient à un groupe et se choisit parmi quatre modèles, sur une semaine ou un mois :

1. le plus de km sur des routes jamais faites ;
2. le plus de km sinueux ;
3. le plus de sorties en groupe ;
4. un objectif commun : « 2 000 km à nous tous ».

Pas de défi à texte libre, qui servirait vite à parier sur la vitesse. **[proposé]** Le groupe a aussi un classement de points du mois.

### Trajets

- **Bilan :** tracé, distance, durée totale, temps de roulage, moyenne en roulant, **vitesse de pointe avec son emplacement**, arrêts et leur durée, détail des points.
- **Statistiques :** par mois, par an et depuis le début, filtrables moto ou voiture. La liste est rangée par mois, avec les km et la moyenne de chacun.
- Le véhicule d'un trajet se corrige depuis son bilan.
- Un trajet peut être supprimé ; ses points le sont aussi.

## Règles de calcul

Tous les seuils sont des réglages de départ **[proposé]**, regroupés à un seul endroit du code pour être ajustés après de vrais trajets.

**Mesure.** Une position par seconde. Celles dont la précision est pire que 30 m sont ignorées pour la distance. On est à l'arrêt sous 3 km/h pendant plus de 60 s, et on en sort au-dessus de 10 km/h pendant 3 s : marcher jusqu'à la caisse de la station ne relance pas le trajet. Un arrêt figure au bilan à partir de 3 min. La moyenne en roulant exclut les arrêts. Quand on se gare puis qu'on marche, la marche ne compte pas ; un bouchon lent compte, tant qu'on y dépasse 7 km/h de temps en temps. Plus lent que ça, rien ne le distingue de la marche. Un saut de position incompatible avec la vitesse GPS est ignoré. Si l'horloge du téléphone est fausse, c'est celle du GPS qui sert.

**Vitesse de pointe [demandé].** Vitesse mesurée par le GPS, pas déduite de l'écart entre deux points. Une pointe compte si elle est tenue sur trois mesures consécutives couvrant au moins 2 s, avec une précision de 15 m ou mieux, et si elle reste cohérente avec la distance parcourue à 20 % près. La valeur retenue est la plus basse des trois.

**Points.**

| Élément | Points |
|---|---|
| Chaque km | 1 |
| Km sur une route jamais faite | +1 |
| Km sinueux | +1 |
| Sortie en groupe (au moins deux membres partis pour la même sortie) | points de route × 1,2 |
| Signaler un virage ou une route **[demandé : plus de points]** | +10 |
| Signaler un danger ou un contrôle | +5 |
| Chaque confirmation de mon signalement par quelqu'un d'autre | +2, jusqu'à +10 |

- Au-delà de 400 km dans la journée, plus aucun point de route : l'appli ne doit pas récompenser la fatigue. Un trajet qui passe minuit est réparti entre les deux jours.
- **Route jamais faite :** la carte est découpée en cases d'environ 50 m ; un km est neuf si ses cases et leurs voisines n'ont jamais été traversées. Calcul fait sur le téléphone, à partir de ses propres trajets.
- **Km sinueux :** d'après la forme du tracé (somme des changements de direction par km), jamais d'après la façon de prendre le virage. Les demi-tours, ronds-points et rues de ville ne doivent pas compter comme sinueux.
- **Signalements :** 10 au plus rapportent des points par jour, et deux avis contraires annulent les points. Signaler au hasard ne paie pas. Ces points sont comptés par le serveur.
- Les points de route sont calculés sur le téléphone. Tricher est possible ; entre potes, c'est accepté.

## Vie privée

| Donnée | Où | Qui la voit |
|---|---|---|
| Tracé détaillé | Téléphone | Moi |
| Vitesse de pointe **[demandé : la voir ; proposé : la garder privée]** | Téléphone, jamais envoyée | Moi |
| Zones privées | Téléphone | Moi |
| Arrêts habituels | Téléphone | Moi, sauf quand j'en mets un dans un trajet partagé |
| Position en direct | Transmise, **jamais enregistrée** sur le serveur | Les groupes choisis au départ |
| Résumé du trajet (date, véhicule, km, durée, moyenne, points) | Serveur | Les groupes choisis au départ ; les totaux de points et de défis, tous mes groupes |
| Profil : nom, véhicule, km par mois, trajets, points, km sinueux | Serveur | Tout le monde |
| Trajet partagé au fil : date, tracé coupé, km, km sinueux | Serveur | Mes abonnés acceptés |
| Signalements | Serveur, avec leur auteur | Tout le monde, sans l'auteur |
| Trajets planifiés partagés, sorties, défis | Serveur | Le groupe |

- **Zones privées :** domicile et autres lieux, 300 m de rayon, centre légèrement décalé pour ne pas trahir l'adresse. À l'intérieur, aucune position ni aucun signalement n'est transmis ; les potes voient « position masquée ». L'appli propose d'en créer une avant le premier partage.
- **Trajet partagé qui commence, finit ou passe dans une zone privée :** cette partie est coupée sur le téléphone avant l'envoi. Le groupe voit « départ masqué » et le reste du tracé.
- Un trajet roulé sans partage n'envoie aucun résumé et ne compte pas pour les défis.
- Les tracés suivent la sauvegarde iPhone. Sans sauvegarde, ils sont perdus avec le téléphone : l'appli le dit.
- Serveur en Europe. Suppression du compte depuis l'appli, avec effacement de tout ce qui est sur le serveur.

## Construction

- **Appli :** Expo et TypeScript, dans un dossier autonome `viree/` de ce dépôt, indépendant des autres projets. Carte MapLibre avec les données d'OpenStreetMap, identique sur iPhone et Android, sans clé ni compte (la carte de Google en demande un sur Android). Interface en français, textes regroupés pour pouvoir traduire.
- **Calculs** (distance, arrêts, pointe, points, arrêts habituels) : code pur, séparé des écrans, testé avec des trajets simulés.
- **Téléphone :** base locale, chaque position écrite au fil de l'eau pour survivre à un plantage. Un trajet se fait entièrement sans réseau ; le résumé part au retour de la connexion.
- **Serveur :** Supabase (comptes, base, temps réel). Chaque table et chaque canal en direct sont protégés pour que seuls les membres du groupe y accèdent.
- **Direct :** une position toutes les 3 s jusqu'à 10 personnes dans le groupe qui roulent, 5 s au-delà, et toutes les 15 s à l'arrêt. L'offre gratuite de Supabase (2 millions de messages par mois, 100 par seconde) couvre ainsi environ 65 h par mois de sortie à 5, ou 16 h à 10.
- **Itinéraires et recherche de lieux :** openrouteservice, 2 000 itinéraires gratuits par jour et 50 points par trajet. Appelé par le serveur, pour que la clé ne soit pas dans l'appli.
- **Connexion :** « Se connecter avec Apple » sur iPhone, compte Google sur Android. Aucun compte n'est demandé pour rouler seul.
- **Dépôt public :** aucune clé, adresse ou trace réelle dans le code ou les tests.

**Limites connues.** Fermer complètement l'appli arrête le suivi. Un ferry est compté comme de la route. Une rue de ville qui tourne à 45-60° peut compter comme sinueuse. Les points sont arrondis trajet par trajet. La localisation « Lorsque l'app est active » suffit, car le trajet est lancé à la main, mais elle doit être exacte. Le projet Supabase gratuit se met en pause après une semaine sans activité et doit alors être relancé à la main ; la formule à 25 $ par mois l'évite.

## Ordre de construction

Chaque lot a son propre plan et donne une appli utilisable.

1. **Rouler seul :** suivi, bilan, pointe, statistiques, points. Sans serveur ni compte.
2. **Potes :** compte, profil, abonnements, fil et zones privées d'abord ; groupes, direct et rejoindre ensuite.
3. **Planifier :** arrêts, arrêts habituels, ouverture dans Plans et Waze.
4. **Signalements :** virages, dangers, contrôles, annonces vocales.
5. **Sorties et défis.**

**À fournir par le porteur du projet :** un compte Expo (gratuit, 15 compilations iPhone comprises) ; un compte développeur Apple (99 $ par an) pour installer sur un iPhone ; rien de plus pour un téléphone Android ; un projet Supabase et une clé openrouteservice à partir des lots 2 et 3.

**Installation chez les potes :** sur iPhone, par TestFlight, l'outil de test d'Apple, avec un lien ; sur Android, par un fichier à installer. Aucune publication publique n'est nécessaire à ce stade. Ouvrir l'appli à toute la communauté demandera de la publier sur l'App Store, une fois les cinq lots éprouvés entre potes. Les versions TestFlight expirent au bout de 90 jours : il faut en renvoyer une avant.

**Vérification.** Calculs : tests automatiques. Écrans : captures dans un navigateur. Suivi en poche, batterie, notifications et qualité du GPS : uniquement sur un vrai iPhone, en roulant. Un lot n'est annoncé « terminé » qu'après cet essai. Objectif batterie : moins de 10 % par heure, écran éteint.

## Laissé au constructeur

Bibliothèques, structure du code et de la base, style visuel précis, textes, réglage fin des seuils après essais, et mode d'envoi des positions en arrière-plan.
