# Revue r1 — L-UPDATE (`feat/retours-update`) — tier STANDARD (cycle de vie de l'app : prudence)

Tu es reviewer, en LECTURE SEULE. Lis le patch `retours-update-patch-r1.diff` (même dossier), puis le code
qu'il touche dans le worktree `/home/florent19961/guess-it-all-retours-update`. Ne lance pas `git diff` toi-même.
Revue **STATIQUE** : ne lance ni test ni flutter. Le source du paquet est lisible dans
`~/.pub-cache/hosted/pub.dev/upgrader-11.5.1/lib/src/` (`upgrader.dart`, `upgrade_store_controller.dart`,
`upgrade_os.dart`, `upgrade_alert.dart`) : vérifie les affirmations ci-dessous contre lui, pas de mémoire.

## Objectif

Spec `_bmad-output/specs/fiesta/retours-2026-12-03.md` §D4 (lis aussi l'en-tête : règle 7 assouplie).
Le popup `UpgradeAlert` (Ignorer / Plus tard, muet 3 jours) devient une mise à jour **obligatoire** : si le store
annonce une version plus récente que celle installée, écran plein écran « Une nouvelle version est disponible »
+ bouton « Mettre à jour » (App Store sur iOS, Play Store sur Android).

## Décisions de la spec (ne pas re-trancher)

- On garde la **détection** d'upgrader, on remplace son popup par notre écran.
- Revient à **chaque ouverture** et au **retour au premier plan** ; aucun moyen de le fermer (ni bouton, ni retour
  système, ni toucher hors zone).
- **Aucun blocage** hors ligne, si la lecture du store échoue, ni en debug / tests.
- Store choisi par `defaultTargetPlatform`, jamais `Platform.*` (règle 8).
- Le blocage ne vaut qu'à partir de la première version qui le contient.

## Mécanisme choisi

- `lib/widgets/common/force_update_gate.dart` : `ForceUpdateGate` posé dans `MaterialApp.builder` (`lib/app.dart`),
  donc au-dessus du Navigator (couvre dialogues, bottom sheets et routes poussées).
- Décision = `upgrader.isUpdateAvailable()` recalculé à chaque événement de `stateStream` (et au build initial
  via `initialData`). Jamais `shouldDisplayUpgrade()` : il passe par `isTooSoon()` / `alreadyIgnoredThisVersion()`,
  qui relisent `lastTimeAlerted` / `userIgnoredVersion` déjà écrits sur les téléphones par l'ancien popup.
  Ni `saveIgnored` ni `saveLastAlerted` ne sont appelés.
- Reprise : l'`Upgrader` s'abonne lui-même au cycle de vie (`didChangeAppLifecycleState(resumed)` →
  `updateVersionInfo` → `stateStream`) ; pas de second observateur de cycle de vie.
- `initialize()` n'est jamais attendu (l'app s'affiche tout de suite) et ses erreurs sont avalées (`catchError`).
- Bloqué : l'app reste montée sous un `Offstage` + `TickerMode(enabled: false)`, l'écran est posé au-dessus dans un
  `Stack`. Retour système : le gate est un `WidgetsBindingObserver` dont `didPopRoute` rend `true` tant que
  bloqué ; il émet `NavigationNotification(canHandlePop: true)` (post-frame) et avale celles du Navigator caché,
  pour le retour prédictif d'Android 16 (targetSdk 36 via Flutter 3.44).
- `TargetPlatformOS extends UpgraderOS` : `isAndroid` / `isIOS` via `defaultTargetPlatform` → choix du store par
  `UpgraderStoreController` et mode d'ouverture dans `sendUserToAppStore`.
- `enabled: !kDebugMode` : en debug et en `flutter test`, rien n'est initialisé ni lu.
- `AndroidManifest.xml` : `<queries>` + `VIEW`/`https`, car `sendUserToAppStore` passe par `canLaunchUrl`, qui sur
  Android 11+ rend `false` sans requête de visibilité (`url_launcher_android` 6.3.14 : `resolveActivity`).

## Arbitrages de l'implémenteur (à challenger)

1. **Reprise hors ligne après un blocage** : le store renvoie un `UpgraderVersionInfo` sans `appStoreVersion`,
   `isUpdateAvailable()` rend `false`, le blocage tombe (l'app réapparaît intacte). Conforme à « aucun blocage hors
   ligne » ; à la reprise suivante en ligne, il revient.
2. Écran : `Material` fond `backgroundMain`, icône `system_update` cyan, titre Bangers, `AppButton` large rose.
   Pas de texte de version ni de notes de version (la spec ne demande que le titre et le bouton).
3. App gardée montée sous l'écran plutôt que démontée (rien n'est perdu si le blocage tombe). Contrepartie : le
   `didPopRoute` du `WidgetsApp` (enregistré avant le gate) passe d'abord par `navigator.maybePop()` du Navigator
   caché : un retour peut fermer un dialogue invisible sous l'écran, sans rien révéler.
4. Après un blocage levé, le `canHandlePop: true` émis reste en vigueur jusqu'à la prochaine notification du
   Navigator : au pire, un retour à la racine passe par `didPopRoute` puis `SystemNavigator.pop` (comportement
   historique).
5. Pas d'abonnement `NavigationNotification` en dehors du blocage ; `enableOnBackInvokedCallback` absent du
   manifest (inchangé).

## Points précis à vérifier

1. **Invariant 2 (aucun « ignorer » mémorisé)** : un chemin du code d'upgrader effectivement appelé ici peut-il
   encore lire `userIgnoredVersion` / `lastTimeAlerted` et empêcher le blocage ? (`willDisplayUpgrade`, `blocked()`,
   `getSavedPrefs` qui fait un `DateTime.parse` non gardé : le `catchError` suffit-il pour ne jamais bloquer
   l'affichage de l'app ?)
2. **Invariant 3 (hors ligne)** : `updateVersionInfo` quand `packageInfo` est nul ou la version illisible
   (`copyWithNull(versionInfo: null)` passe `null`, pas `true` : l'ancien `versionInfo` est conservé). Un blocage
   peut-il rester affiché à tort, ou un blocage légitime tomber à tort ? `_updateAvailable` n'est jamais remis à
   `null` dans `isUpdateAvailable` sur exception : conséquence ?
3. **Invariant 1 (indéfermable)** : Android (bouton retour classique, retour prédictif Android 16), iOS (geste de
   retour : aucune route au-dessus de l'écran ?). Un dialogue ou bottom sheet ouvert **après** le blocage (timer
   de tour qui tourne sous `TickerMode` coupé ? `Timer` Dart non affecté par `TickerMode`) peut-il apparaître
   au-dessus ? Le `Offstage` empêche-t-il bien le hit-test et le rendu de tout l'Overlay du Navigator ?
4. **Invariant 4 (bon store)** : `TargetPlatformOS.currentOSType` sur iOS et Android réels (les autres getters
   `isFuchsia`, `isLinux`… restent sur `os_detect`) ; `sendUserToAppStore` (lien vide → rien ; `LaunchMode`).
   Le `<queries>` ajouté est-il nécessaire et suffisant ? iOS : `canLaunchUrl` sur `https` sans
   `LSApplicationQueriesSchemes` ?
5. **Invariant 5 (debug / tests)** : `enabled: false` → aucun `initialize()`, aucun observateur ajouté ;
   `dispose` appelle `removeObserver` sans `addObserver` (sans effet ?). Les tests existants qui pompent
   `GuessItAllApp` ne touchent plus du tout upgrader.
6. Effet de bord dans `build` (`_blocked = blocked`) et post-frame callback : risque de notification émise en
   boucle ou perdue ? `this.context` (gate) est-il bien sous le `NotificationListener<NavigationNotification>` du
   `WidgetsApp` (`MaterialApp.builder`) ?
7. Démarrage (règle 7) : une donnée illisible ne crashe pas le démarrage — le gate ajoute-t-il un chemin de crash
   (préférences upgrader corrompues, `PackageInfo` qui lève) ?
8. Tests `test/widgets/force_update_gate_test.dart` (6) : valeur de chacun (redondant / échafaudage = finding).
   Mutation testing **déjà joué par la lane** (Codex ne lance pas de test) : `isUpdateAvailable` →
   `shouldDisplayUpgrade` tué par le test 1 ; `didPopRoute` → `false` tué par le test 1. Propose les mutants qui,
   selon toi, survivraient (ex. `Offstage` retiré, `TargetPlatformOS` retiré de `app.dart`, `enabled: true` en
   dur) : l'orchestrateur les fera jouer.
9. Docs : `docs/releases-stores.md` §« Mise à jour obligatoire » et §« Ce que la mise à jour obligatoire implique »,
   `CLAUDE.md` (règle 8, table), `lib/CLAUDE.md`, `lib/widgets/common/CLAUDE.md`, `docs/tracking_evolution.md`.
   Une skill maison (`.claude/skills/guessitall-*`) décrit-elle un comportement que ce diff change ?

## Format attendu du rapport

Écris `retours-update-review-r1.md` dans ce dossier :

- Verdict : **READY** ou **NOT READY**.
- Findings classés **BLOCKER / MAJOR / MINOR**, chacun avec `fichier:ligne`, le problème, le scénario concret qui
  le déclenche (plateforme comprise), et la correction proposée.
- Mutants proposés (mutant, test censé le tuer, ta prédiction : tué ou survivant).
