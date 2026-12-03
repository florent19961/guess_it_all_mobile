# Revue r1 — L-ENSEMBLES (`feat/retours-ensembles`) — tier standard, sans mutation testing

Lecture seule, revue STATIQUE : ne lance ni test ni `flutter`. Lis le patch
`_bmad-output/reviews/retours-2026-12-03/retours-ensembles-patch-r1.diff` (ne lance pas `git diff` toi-même ;
pour le contexte, lis les fichiers du worktree ou `git show origin/main:<chemin>`).
Écris ton rapport dans `_bmad-output/reviews/retours-2026-12-03/retours-ensembles-review-r1.md`.

## Objectif (spec `_bmad-output/specs/fiesta/retours-2026-12-03.md`, section D3 — ne pas re-trancher)

Ensembles fournis, dans cet ordre :

| id | Nom | Réglages |
|---|---|---|
| `provided_classic` (défaut) | Fiesta classique | `dropFrequency: sometimes` (1/4), `balance: true`, `allCount: 1` |
| `provided_strategist` (nouveau) | Fiesta stratège | `allCount: 3`, `balance: true` |
| `provided_pro` | Que des 10 dans ma team (ex-Pro Player) | inchangé |
| `provided_straight` | Droit au but | inchangé |
| `provided_pictionary` | Pictionnary | inchangé |
| `provided_bilingual` | Bilingue | inchangé |

Retirés : `provided_last`, `provided_explosive`, `provided_expert`. Un `lastUsedId` vers un retiré retombe sur Fiesta
classique (`_lastUsedEnsembleRules`, déjà `firstOrNull ?? classicEnsemble`). Règle 7 assouplie (2026-12-03) : aucune
migration ; seul garde-fou, pas de crash au démarrage.

Paramètres : la ligne « Ensemble : <nom> » sous l'interrupteur s'affiche **seulement en Fiesta**, pour **tout**
ensemble (Fiesta classique compris, masqué jusqu'ici), nom **cliquable** (petite flèche) → `screenFiestaEnsembles`,
qui ramène aux Paramètres. La ligne « Ensemble Fiesta » d'Avancés reste.

## Ce que fait le patch

- `lib/models/fiesta/fiesta_ensemble.dart` : `_provided(...)` gagne `dropFrequency` (défaut `never`) ; liste des 6.
- `lib/models/fiesta/ensemble_summary.dart` : textes de `classic` (nouveau) et `strategist`, entrées retirées.
- `lib/screens/fiesta_ensembles_screen.dart` : icône `Icons.psychology_outlined` pour `strategist`, 3 retirées.
- `lib/screens/settings_screen.dart` : `_buildEnsembleLine(provider, name)` sans la garde `!= classicEnsemble.name` ;
  `GestureDetector` → `provider.goToScreen(AppConstants.screenFiestaEnsembles)` (sans `Navigator.pop`, contrairement à
  `_buildEnsembleRow` qui ferme la feuille Avancés) ; `Row` « Ensemble : » + nom `Flexible` ellipsé + chevron 16 px.
  Import `fiesta_ensemble.dart` devenu inutile retiré.
- Tuto Fiesta (carte « Les ensembles ») et aide de l'interrupteur (`help_content.dart`) : le chemin d'accès devient
  « touche son nom sous Classique / Fiesta ».
- `fiesta_rules.dart` : commentaire de `kMaxAllCount` qui citait Explosif (constante inchangée).
- Docs : `CLAUDE.md`, `lib/models/CLAUDE.md`, `lib/screens/CLAUDE.md`, `docs/tracking_evolution.md`.
- Tests : aucun ajouté, aucun retiré. Modifiés : ids/noms des fournis (`ensemble_validation_test`, renommages
  « Pro Player » dans 5 fichiers), texte généré de la copie de classic (`ensemble_summary_test`), « Classique : aucune
  ligne ; Fiesta classique : la sienne » (`retours_parcours_test`), le test du nom « Les derniers… » devient « chaque
  nom fourni se lit en entier à 360 px », la fiche de la paire Bruitages / drap passe par un ensemble perso (plus
  aucun fourni ne porte la paire). Suite complète verte (611).

## Arbitrages de la lane (non couverts par la spec)

1. Icône de Fiesta stratège : `Icons.psychology_outlined` ; Fiesta classique garde le dé.
2. Textes : classic court « 1 cartouche à chaque manche, d'autres qui tombent » (49 car., budget 57) ; long en trois
   phrases (1 par manche, tombées parfois, équilibrage). Stratège = ancien texte de classic avec 3.
3. Ligne des Paramètres : toujours conditionnée à `ensembleName != null` (inchangé), donc « tout ensemble nommé ».
4. Aide de l'interrupteur réécrite (elle disait « se change dans Avancés ») ; la fiche « Avancés » garde
   « En Fiesta : changer d'ensemble », toujours vrai.

## Points à vérifier

1. Les pastilles écrites à la main de `classic` et `strategist` disent les mêmes règles que `rulesSummary` (le test
   compare des ensembles : ordre libre). `_dropsLabel(DropFrequency.sometimes)` donne bien « Cartouches qui tombent :
   parfois ».
2. `settingsKey` des 6 distincts ; `validateEnsemble` accepte `balance` + `allCount` + `dropFrequency` ensemble.
3. Le moteur joue réellement `dropFrequency` d'un ensemble fourni : rien ne suppose qu'un fourni n'a pas de chute
   (recherche `isProvided`, `kProvidedEnsembles`, `dropFrequency` dans `lib/`).
4. Fallback d'un `lastUsedId` retiré : `game_provider.dart` `_lastUsedEnsembleRules` et tout autre lecteur de
   `lastUsedId` (`FiestaEnsembleService`, `fiesta_ensembles_screen.dart` présélection) — aucun crash, aucune liste vide.
5. Ligne des Paramètres : le tap sans `pop` est correct (aucune route poussée sur `SettingsScreen` à ce moment) ;
   retour de la liste (bouton, système, « Valider ») → Paramètres ; zone tactile suffisante ; l'écran « sans
   défilement » (360 × 740 utiles) tient maintenant que la ligne apparaît aussi en Fiesta classique.
6. Références mortes : `provided_last|explosive|expert`, « Pro Player », « Explosif », « Mimeur expert », « Les
   derniers seront les premiers » hors historique (`docs/tracking_evolution.md`, `_bmad-output/`).
7. Collisions attendues avec L-MALUS (tuto / aide Fiesta) : la modification du tuto se limite-t-elle à la carte
   « Les ensembles » ?
8. Valeur des tests modifiés : chacun garde-t-il son sens (ex. `fiesta_ensembles_flow_test` « nom déjà pris » tape
   bien un nom fourni existant) ?

## Format attendu

Verdict **READY** / **NOT READY**, puis findings classés **BLOCKER / MAJOR / MINOR**, chacun avec `fichier:ligne`,
l'affirmation et comment la vérifier. Pas de finding cosmétique.
