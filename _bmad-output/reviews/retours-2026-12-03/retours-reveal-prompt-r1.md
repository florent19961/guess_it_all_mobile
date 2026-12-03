# Revue r1 — L-REVEAL (`feat/retours-reveal`) — tier standard, sans mutation testing

Lecture seule, revue STATIQUE (ne lance ni `flutter test` ni `git diff`). Lis le patch
`_bmad-output/reviews/retours-2026-12-03/retours-reveal-patch-r1.diff` (calculé sur la merge-base 5fa3898), puis le
code à la source dans le worktree pour le contexte. Écris ton rapport dans
`_bmad-output/reviews/retours-2026-12-03/retours-reveal-review-r1.md`.

## Objectif (spec `_bmad-output/specs/fiesta/retours-2026-12-03.md`, section D2 — ne pas re-trancher)

- Avant la courbe de `ScoreRevealScreen`, une phase « Qui joue avec qui ? » (maquette
  https://claude.ai/artifact/Nc1tf64mWo87UJ76SYotaS) : une carte par équipe, bordure et titre à la couleur de sa
  courbe (`AppColors.getTeamColor`), joueurs en pastilles de cette couleur. Bouton « Lancer la révélation » :
  musique et courbe démarrent ensemble (attente musique ≤ 0,8 s, comportement existant).
- Tracé de 4,5 s à 7 s ; musique re-rendue pour que le gong tombe à 7 s (`scripts/render_reveal_music.py`,
  `SEC = 7`).
- Animations réduites : la phase équipes s'affiche quand même, puis la fin directement, sans son. Retour système :
  aux résultats, comme aujourd'hui.

## Mécanisme choisi

- Un booléen `_launched` dans `_ScoreRevealScreenState` : faux → `_buildTeams()` (en-tête + cartes dans un
  `SingleChildScrollView`, bouton `AppButton` hors du défilement, toujours visible) ; vrai → l'écran existant
  (`_buildContent`). Pas d'écran ni de route de plus : `EndOfGameScreen` et les chemins vers les résultats sont
  intacts.
- Le démarrage qui vivait dans `didChangeDependencies` (garde `_started`) passe dans `_launch()`, appelé par le
  bouton, gardé contre un double appel. Animations réduites : `_finished = true` avant `_controller.value = 1`
  (le listener de statut sort tôt).
- `dispose` : fondu seulement si `_launched && !_finished` (aucune musique n'est partie pendant la phase équipes).
- `_duration` 4500 → 7000 ms. `_players` (prénoms par équipe) extrait pour servir aux cartes et à `revealLabels`.
- Musique : `SEC = 7` (35 pas de 0,2 s, la mélodie boucle comme avant), docstrings mises à jour. `reveal_music.mp3`
  régénéré (binaire : « Binary files differ »). Mesure faite après rendu (décodage ffmpeg, enveloppe par fenêtres de
  10 ms) : durée 10,20 s, pic global à 7,00 s (27704 contre 1021 à 6,90 s).
- Tests : aucun ajouté, aucun retiré ; `test/screens/score_reveal_screen_test.dart` adapté (helper `launch`, la
  musique attend le bouton, durées 6900/7100 ms, phase équipes vérifiée dans les tests de débordement 4 équipes ×
  texte ×1,3 / ×2 / paysage). Suite complète verte (611).

## Arbitrages de la lane (non couverts par la spec)

1. Pendant la phase équipes, seul le bouton lance ; un toucher ailleurs ne fait rien (avant : un toucher n'importe
   où allait aux résultats). Raison : ne pas sauter toute la révélation d'un doigt posé en lisant les cartes. Le
   retour système, lui, va aux résultats à toute étape.
2. Cartes affichées d'un coup, sans apparition échelonnée (la spec le permettait sans l'exiger).
3. Écarts à la maquette : pas de petit glyphe de courbe à côté du nom, pas de légende « Musique et courbe démarrent
   ensemble » sous le bouton, cartes en haut d'une zone défilante (pas centrées verticalement), titre avec l'ombre
   rose du thème (`AppTextStyles.subtitle`). Nom d'équipe en Bangers sans ombre, compteur « N joueur(s) ».
4. App tuée pendant la phase équipes : comme pendant le tracé aujourd'hui, la partie rouvre sur les résultats
   (`scoreRevealSeen` déduit de `currentScreen`, `lib/models/game_state.dart` ~389). Inchangé, mais la phase équipes
   attend un toucher sans limite : plus exposée qu'un tracé de 4,5 s.

## Points à vérifier

1. Cycle de vie de la musique : aucun chemin ne lance `startMusic` avant le bouton ; aucun fondu/arrêt intempestif
   pendant la phase équipes (`dispose`, `didChangeAppLifecycleState` → `stopMusic` sur un player statique
   éventuellement d'une partie précédente : risque ?). Double toucher sur le bouton.
2. Animations réduites : le passage `_launch()` → `_controller.value = 1` ne double pas le `setState` et ne lance
   aucun son ; la carte de fin apparaît sans animation.
3. `onTap` du `GestureDetector` racine : `_launched && !_finished ? _goToResults : null` — le bouton « Suivant » et
   « Lancer la révélation » restent touchables (l'`AppButton` est un `GestureDetector` enfant).
4. Mise en page phase équipes : 4 équipes, beaucoup de joueurs, noms longs, texte ×2, paysage : pas de débordement
   (`Row` nom + compteur, `Wrap` de pastilles), bouton toujours visible.
5. Couleurs : la carte i utilise `_colors[i]` = la couleur de la courbe i (`ScoreRevealPainter.teamColors`).
6. Script musique : `SEC = 7` (entier) ne casse rien (`int(sec / st)`, `np.ceil(steps / 16)`), docstrings
   cohérentes ; aucun reste de « 4,5 s » hors historique (`docs/tracking_evolution.md` entrée d'origine).
7. Valeur des tests adaptés : un test qui nomme une garantie (« la musique attend le bouton », « environ 7 s »)
   l'exerce-t-il ? Redondance ?
8. Parité Android ↔ iOS : rien de spécifique à une plateforme (iOS n'a pas de retour système ; le geste de retour
   iOS est bloqué par `PopScope(canPop: false)` comme avant).

## Format attendu

Verdict **READY** / **NOT READY**, puis findings classés **BLOCKER / MAJOR / MINOR**, chacun avec `fichier:ligne`,
l'affirmation et comment la vérifier. Pas de finding cosmétique.
