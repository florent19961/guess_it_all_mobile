# Revue r1 — L-MALUS (`feat/retours-malus`)

Revue Codex statique (lecture seule) du patch `retours-malus-patch-r1.diff`. Codex n'a pas pu écrire son
rapport : résumé transcrit par l'implémenteur à partir du compte rendu de l'orchestrateur.

**Verdict : READY**

Aucun BLOCKER, aucun MAJOR. Mutations : M1 à M12, M14 et M15 tués ; M13 (garde de `leaveMalusStep`) jugé équivalent.

## MINOR

1. `lib/providers/CLAUDE.md:35` : « `validateWords` va toujours à `screenTransition` » en fin de manche ; il passe
   d'abord par `screenMalusStep` quand un malus est utilisable. Correction : préciser le détour.
2. `lib/models/fiesta/modifier_instance.dart:16` et `:27` : la doc de `fromTeamId` et de `sentTurnIndex` parle
   encore d'envoi / d'annulation « sur l'écran avant le tour ». Correction : reformuler pour l'étape de fin de tour.
3. `test/providers/fiesta_malus_step_test.dart:79` : après l'app tuée sur l'étape, le retour vers la vérification
   n'est pas vérifié. Résidu assumé : chemin couvert par le test 2 (retour depuis l'étape) et par la recette device 4.
