# Correction r2 — L-UPDATE

| # | Sévérité | Décision | Preuve |
|---|---|---|---|
| 1 | BLOCKER | **Corrigé (par prudence).** Vérifié : `Upgrader.sendUserToAppStore` → `canLaunchUrl` ; `url_launcher_ios` 6.3.3 `URLLauncherPlugin.canLaunchUrl` → `Launcher.canOpenURL` → `UIApplication.shared.canOpenURL(url)` (`Launcher.swift:25`). Ajout de `LSApplicationQueriesSchemes` = `https`, `http` en fin de dict, rien d'autre touché (plist relu par `plistlib`). | `ios/Runner/Info.plist` ; `docs/releases-stores.md` §Bouton |

## Mutants survivants proposés par Codex — résidu assumé (orchestrateur)

- `_hasStoreLink` sans la clause « hôte non vide » : aucun test ne fournit d'URL sans hôte.
- `_hasStoreLink` sans `http` (https seul) : aucun test ne fournit d'URL `http`.
- `initialize()` retiré de l'`initState` du gate : les tests appellent `initialize()` eux-mêmes avant de pomper
  (même Future réutilisé), le câblage n'est donc pas épinglé.

Pas de nouveau test (tests minimaux ; ces chemins relèvent de la recette device).

## Recette device ajoutée

- **iPhone** : écran bloquant affiché → « Mettre à jour » ouvre bien la fiche App Store de Guess It All.
