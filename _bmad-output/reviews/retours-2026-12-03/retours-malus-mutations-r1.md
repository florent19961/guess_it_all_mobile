# Mutation testing r1 — L-MALUS (`feat/retours-malus`)

Fait par l'implémenteur (la revue Codex est statique). Un mutant à la fois, remplacement exact de texte dans
`lib/providers/game_provider.dart`, contre les fichiers de test indiqués
(`scripts/with-test-slot.sh flutter test …`), fichier restauré après chaque run.

| # | Mutant | Fichiers lancés | Résultat | Test qui le tue |
|---|---|---|---|---|
| M1 | envoyeur = `getCurrentTeam()` au lieu de `history.last` | fiesta_malus_step | tué | « envoyeur = l'équipe et le joueur qui viennent de jouer… », « fin de manche… » |
| M2 | `ChargeUse.turn` = `currentTurn` | fiesta_malus_step | tué | « envoyeur… » |
| M3 | `fromPlayerId` = joueur courant | fiesta_malus_step | tué | « envoyeur… » |
| M4 | `_malusRound` = manche courante même en fin de manche | fiesta_malus_step | tué | « fin de manche… » (mime proposé à la fin de M2) |
| M5 | règles de fin de manche lues sur N au lieu de `_transitionPlan.draw` | fiesta_cartridges | tué | « Mime de la réserve grisé si un mime de manche est en jeu là où il pèserait… » |
| M6 | étape aussi à la fin de M3 | fiesta_malus_step | tué | « fin de manche… » |
| M7 | étape jamais ouverte | fiesta_malus_step | tué | les 3 premiers |
| M8 | étape ouverte dès qu'il y a un malus, même inutilisable | fiesta_cartridges, fiesta_v4 | tué | « Mime de la réserve grisé… » (après renforcement : l'écran est vérifié avant de quitter) |
| M9 | `leaveMalusStep` toujours vers l'avant-tour | fiesta_malus_step | tué | « fin de manche… » |
| M10 | `inflictMalus` sans garde « sur l'étape » | fiesta_malus_step | tué | « envoyeur… » (envoi hors étape refusé) |
| M11 | `sentOnStep` sans `sentTurnIndex` (manche gardée) | fiesta_malus_step | tué | « malus qui attend (sa cible ne fait pas deviner au tour suivant)… » |
| M11b | `sentOnStep` sans la manche (index gardé) | fiesta_malus_step | tué | « report enchaîné (la continuation vide aussi M2, même index de tour)… » |
| M12 | `cancelSent` sans garde `sentOnStep` | fiesta_cartridges | tué | « Annulation sur l'étape… ; l'étape quittée, l'envoi n'est plus annulable » |
| M13 | `leaveMalusStep` sans garde `_onMalusStep` | fiesta_malus_step, fiesta_cartridges | **survit** | — |
| M14 | mini-libellé `déjà −10 s` changé | fiesta_cartridges | tué | « Malus que personne ne peut recevoir… » |
| M15 | réserve d'avant-tour avec les malus | fiesta_malus_step | tué | « envoyeur… » (`reserve` vide au départ) |

M13 : garde défensive. Hors de l'étape, l'écran n'appelle jamais `leaveMalusStep` ; appelé sans garde depuis
l'avant-tour ou la transition, il réécrit le même écran (`_atRoundEnd` décide entre les deux). Seul un appel depuis
un autre écran (résultats, tour) le distinguerait : aucun chemin de l'app ne le fait. Pas de test ajouté (tests
minimaux du tier).
