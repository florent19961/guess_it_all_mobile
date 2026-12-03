# Revue r2 — L-UPDATE — Codex (résumé transcrit par la lane)

Codex n'a pas pu écrire ce fichier (bac à sable en lecture seule) : résumé transmis par l'orchestrateur.

**Verdict : NOT READY** — un seul BLOCKER. Corrections r1 (points 2, 3, 5) validées ; aucun MAJOR ni MINOR.

1. **BLOCKER** — `ios/Runner/Info.plist` : pas de `LSApplicationQueriesSchemes`. `sendUserToAppStore()` passe par
   `canLaunchUrl` → `UIApplication.canOpenURL` sur iOS, qui peut rendre `false` pour un schéma non déclaré :
   écran bloquant + « Mettre à jour » sans effet.

Mutants proposés comme survivants : hôte vide accepté, `http` accepté, `initialize()` du gate retiré.

## Arbitrages de l'orchestrateur

- BLOCKER : à corriger par prudence (`https` + `http` dans `LSApplicationQueriesSchemes`, rien d'autre dans le
  plist), doc `docs/releases-stores.md`, recette device iPhone.
- Mutants survivants : résidu assumé, pas de nouveau test.
- Pas de revue r3 : vérification par l'orchestrateur.
