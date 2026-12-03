# Correctifs r1 — L-MALUS

| # | Finding | Décision | Correction |
|---|---|---|---|
| MINOR 1 | `lib/providers/CLAUDE.md:35`, fin de manche « toujours `screenTransition` » | corrigé | `screenTransition`, en passant d'abord par `screenMalusStep` si un malus est utilisable (jamais à la fin de M3) |
| MINOR 2 | `modifier_instance.dart` : doc de `fromTeamId` / `sentTurnIndex` sur l'écran avant le tour | corrigé | `fromTeamId` : étape « Infliger un malus » en fin de tour (avant le 2026-12-03 : l'avant-tour) ; `sentTurnIndex` : avec l'envoyeur et `round`, identifie l'étape qui peut seule l'annuler |
| MINOR 3 | retour vers la vérification après une app tuée sur l'étape non testé | résidu assumé, pas de test | couvert par le test 2 de `fiesta_malus_step_test.dart` et la recette device 4 |

Vérification : `flutter analyze` (doc et commentaires seulement, pas de suite complète, sur décision de l'orchestrateur).
