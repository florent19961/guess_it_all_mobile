# Revue r1 — L-MALUS (`feat/retours-malus`) — tier RISQUÉ

Tu es reviewer, en LECTURE SEULE. Lis le patch `retours-malus-patch-r1.diff` (même dossier), puis le code qu'il touche
dans le worktree `/home/florent19961/guess-it-all-retours-malus`. Ne lance pas `git diff` toi-même. Revue statique :
ne lance ni test ni flutter ; le mutation testing est fait (`retours-malus-mutations-r1.md`), juge-le.

## Objectif

Spec `_bmad-output/specs/fiesta/retours-2026-12-03.md` §D1 (lis l'en-tête : la règle 7 est assouplie, pas de
migration, seulement pas de crash au démarrage). Les malus quittent l'avant-tour : ils s'infligent sur une nouvelle
étape « Infliger un malus », juste après « Valider ».

## Décisions de la spec (ne pas re-trancher)

- Avant-tour : la réserve n'affiche plus que les bonus (ni malus, ni grisés, ni « Envoyé »).
- Étape après « Valider », seulement si l'équipe qui vient de jouer a un malus utilisable ; facultative, plusieurs
  malus possibles, chacun annulable tant qu'on est sur l'étape.
- Envoyeur = l'équipe et le joueur qui viennent de jouer ; `ChargeUse.turn` = le tour joué.
- Retour vers la vérification : snapshot restauré, les envois disparaissent.
- Fin de manche : l'étape passe avant la transition et propose les malus de la manche suivante. Une continuation a
  aussi son étape. Pas d'étape à la fin de M3 ni pour un joueur piégé.
- Étape persistée (app tuée → retour sur l'étape).
- Feuille « Sur qui ? » : sous chaque prénom grisé, un mini-libellé permanent ; le toucher montre toujours la phrase.
- Textes (aide, tutoriel Fiesta, `help_content`) à jour.

## Mécanisme choisi

- `AppConstants.screenMalusStep` (`'malusStep'`), routé dans `app.dart` vers `MalusStepScreen`
  (`lib/screens/malus_step_screen.dart`).
- `validateWords` ne change pas son calcul : en fin de méthode, si `malusReserve.any((c) => c.usable)`, il remplace
  `currentScreen` par l'étape. Le snapshot d'avant validation (pris avant) précède donc l'étape.
- Envoyeur : `_malusSender` = `history.lastOrNull` (équipe, joueur, tour). La continuation y recopie ceux de sa
  première partie. Jamais `getCurrentTeam()` (déjà avancée). Aucun champ persisté de plus.
- `_atRoundEnd` = `remainingWords.isEmpty` ; `_malusRound` = manche + 1 en fin de manche ; règles de N+1 lues sur
  `_transitionPlan?.draw`. `malusReserve` vide sans Fiesta, sans envoyeur ou à la fin de M3.
- `inflictMalus` n'agit que sur l'étape (`_onMalusStep`) : instance `fromTeamId`/`fromPlayerId` de l'envoyeur,
  `round` = manche courante, `sentTurnIndex` = `currentTurnIndex` ; `ChargeUse.turn` = tour de l'envoyeur.
- `sentOnStep` (remplace `sentThisTurn`/`_sentBy`) : instances `fromTeamId == envoyeur`, `round == currentRound`
  et `sentTurnIndex == currentTurnIndex`, seulement sur l'étape. `cancelSent` s'y limite.
- `leaveMalusStep` → `screenTransition` si les mots sont épuisés, sinon `screenGame`.
- `targetRefusal` garde la phrase ; `targetRefusalLabel` (nouveau) donne les quelques mots sous le prénom
  (`_refusal` renvoie le couple).
- `ReplacedChoices` ne garde que les bonus (clé `sent` ancienne ignorée) ; `confirmGiverBlock` et
  `reuseReplacedChoices` ne touchent plus aux malus.
- UI : `FiestaTurnZone` réduit aux bonus ; `FiestaMalusZone` (même fichier) pour l'étape ; mixin `_CartridgeActions`
  partagé. Aide `malusStepHelp(MalusStepKeys)`.

## Arbitrages de l'implémenteur (à challenger)

1. Stock proposé à l'étape de fin de manche = ce que l'équipe détient à cet instant ; les cartouches au hasard de N+1
   n'arrivent qu'avec `nextRound`.
2. Instance et `ChargeUse` de l'étape de fin de manche datés de la manche courante (N), pas N+1.
3. Pas de bouton accueil sur l'étape ; retour système neutralisé (`PopScope(canPop: false)`) ; retour = vers la
   vérification (`showBackToVerificationDialog`).
4. Pas de maquette : mise en page de l'étape choisie par l'implémenteur (titre « INFLIGER UN MALUS », « Prénom ·
   Équipe » à la couleur de l'équipe, zone, bouton « Passer » / « Continuer »).
5. Mini-libellés : « équipe trop petite », « équipe déjà visée », « déjà −10 s », « déjà un mime », « déjà <nom du
   malus en minuscules> ».
6. `ReplacedChoices.sent` supprimé (règle 7 assouplie : relu sans crash, ignoré).
7. Bulle du malus bloqué : « La cartouche te reste pour plus tard ».
8. Plus d'en-tête de colonne BONUS dans la réserve d'avant-tour (elle n'a plus qu'une colonne).
9. Identité d'une étape = envoyeur + (manche, `currentTurnIndex`) : `validateWords` avance l'index, sauf en fin de
   manche avec report ; une continuation qui vide aussi la manche suivante garde le même index, seule la manche
   distingue alors les deux étapes (test « report enchaîné »).

## Points précis à vérifier

1. Envoyeur : aucun lecteur de l'étape (`malusReserve`, `opponents`, `targetRefusal*`, `inflictMalus`, `sentOnStep`,
   `MalusStepScreen`) ne lit l'équipe/le joueur courant. Cas : continuation, remplaçant après le piège, 3-4 équipes.
2. Retour arrière (`restorePreValidationState`) depuis l'étape ET depuis l'avant-tour/la transition suivants :
   aucune instance ni `ChargeUse` envoyés ne survivent ; l'étape revient à la nouvelle validation.
3. App tuée sur l'étape : retour sur l'étape, `sentOnStep` identique, pas de double `ChargeUse` ; `canGoBackToVerification`
   après un kill (snapshot en mémoire seulement ?) : l'écran le gère-t-il ?
4. Fin de manche : `_transitionPlan?.draw` est-il le tirage que `nextRound` appliquera vraiment (même graine) ? Un
   malus bloqué en N+1 (mime vs Dessiner) est grisé ; aucun malus utilisable → pas d'étape, transition directe.
5. Unicité de l'étape (`sentOnStep`) : deux étapes d'une même équipe ne partagent jamais (manche, `currentTurnIndex`) ; un
   envoi de la fin de manche n'est pas annulable depuis l'étape de la continuation (et inversement).
6. Fin de M3 : aucune étape ; dernier tour → transition/résultats inchangés. Joueur piégé : pas d'étape pour lui.
7. Orphelins : plus aucun lecteur de `sentThisTurn`, `_sentBy`, `ReplacedChoices.sent`, `FiestaPreTurnKeys.reserveMalus`
   / `.sent` ; `inflictMalus` n'est plus appelé depuis l'avant-tour.
8. Persistance (règle 7 assouplie) : une partie écrite par la 1.5.0 (malus envoyés depuis l'avant-tour, `replaced`
   avec `sent`, `sentTurn` d'avant-tour) se relit sans crash et se joue.
9. Aide : « élément affiché = une étape l'explique » sur l'étape (`MalusStepKeys` : reserve, firstUnusable, sent, back,
   next) ; WIRING à jour ; textes d'avant-tour qui ne parlent plus d'envoyer un malus.
10. Tests : 5 nouveaux (`test/providers/fiesta_malus_step_test.dart`), adaptations, 2 retirés (voir rapport) :
    valeur, redondance ; mutant survivant M13 jugé équivalent (voir mutations).
11. Docs : `lib/providers/CLAUDE.md`, `lib/screens/CLAUDE.md`, `lib/widgets/CLAUDE.md`, `lib/models/CLAUDE.md`,
    `lib/widgets/help/WIRING.md`, `docs/tracking_evolution.md`.

## Format attendu

Rapport dans `retours-malus-review-r1.md` (même dossier) : verdict **READY** / **NOT READY**, puis findings
**BLOCKER / MAJOR / MINOR**, chacun avec `fichier:ligne`, le scénario concret et la correction proposée.
