# Revue r1 — L-UPDATE — Codex (résumé transcrit par la lane)

Codex n'a pas pu écrire ce fichier (bac à sable en lecture seule) : résumé transmis par l'orchestrateur,
recopié ici tel quel.

**Verdict : NOT READY**

1. **BLOCKER** — `lib/widgets/common/force_update_gate.dart:62` : la relecture du store au retour au premier plan
   n'a pas de timeout. App déjà bloquée + requête pendante ⇒ le blocage ne tombe jamais.
2. **BLOCKER** — `force_update_gate.dart:83`, `:109` : une version plus récente sans URL de store exploitable
   (iOS : `trackViewUrl` absent ou invalide) bloque l'app sans issue, `sendUserToAppStore` ne faisant rien.
3. **MAJOR** — `force_update_gate.dart:62` : une préférence `lastTimeAlerted` illisible de l'ancien popup fait
   échouer `Upgrader.initialize()` (`DateTime.parse` non gardé dans `getSavedPrefs`) : détection et observateur
   de reprise perdus pour la session.
4. **MINOR** — les tests contournent le câblage de production (initialisation, binding, `kDebugMode`).
5. **MINOR** — `docs/notes_pour_plus_tard.md:23`, `:33` : parle encore d'`UpgradeAlert`.

## Arbitrages de l'orchestrateur

- 1 : pas un blocker (une version plus récente existe, le blocage est légitime) → résidu assumé.
- 2 : à corriger (bloquer seulement si version plus récente ET URL http(s) valide) + un test URL `null`.
- 3 : à corriger (sous-classe d'`Upgrader`, `getSavedPrefs()` neutralisé) + un test `lastTimeAlerted: 'corrompu'`.
- 4 : résidu assumé, pas de refactor d'injection dans `GuessItAllApp`.
- 5 : à corriger.
