# Correction r1 — L-UPDATE

Commit `fix(update): revue r1 …` sur `feat/retours-update`. Chaque finding re-tracé dans le code avant correction.

| # | Sévérité | Décision | Preuve |
|---|---|---|---|
| 1 | BLOCKER → arbitré | **Résidu assumé** (orchestrateur). Vérifié : `Upgrader.didChangeAppLifecycleState` → `updateVersionInfo` → `store.getVersionInfo` sans timeout (`upgrader.dart`, `ITunesSearchAPI`/`PlayStoreSearchAPI` : `client.get` nu). Le blocage n'est maintenu que si une version plus récente a déjà été lue : il est légitime. Aucun code. | — |
| 2 | BLOCKER | **Corrigé.** Vérifié : `UpgraderAppStore` prend `trackViewUrl` (peut être `null`) ; `sendUserToAppStore` sort sans rien faire sur URL vide ou `canLaunchUrl` faux. Le gate ne bloque plus que si `isUpdateAvailable()` **et** `_hasStoreLink()` (URL parsable, schéma `http`/`https`, hôte non vide). | `force_update_gate.dart:86`, `:108` ; test « version plus récente sans lien vers le store : aucun blocage » |
| 3 | MAJOR | **Corrigé.** Vérifié : `getSavedPrefs` fait `DateTime.parse(lastTimeAlerted)` sans `try`, en tête du Future d'`initialize()` ⇒ ni `PackageInfo`, ni `updateVersionInfo`, ni `addObserver`. `ForceUpdateUpgrader extends Upgrader` neutralise `getSavedPrefs()` (ces préférences ne servent plus : la décision n'utilise ni `isTooSoon` ni `alreadyIgnoredThisVersion`). `lib/app.dart` l'utilise. | `force_update_gate.dart:34` ; test « préférence de l'ancien popup illisible : la détection tient quand même » |
| 4 | MINOR | **Résidu assumé** (orchestrateur) : les tests montent `ForceUpdateGate` dans un `MaterialApp.builder` avec `enabled: true` et un Upgrader injecté ; le câblage `GuessItAllApp` (`enabled: !kDebugMode`, `_upgrader` statique) n'est vérifié que par la recette device. Pas de refactor d'injection. | — |
| 5 | MINOR | **Corrigé.** `UpgradeAlert` → `ForceUpdateGate` (« ex-`UpgradeAlert` »), esquisse (b) marquée faite via `enabled: !kDebugMode`. | `docs/notes_pour_plus_tard.md:23`, `:33` |

Docs alignées : `docs/releases-stores.md` (pas de blocage sans lien http(s), prefs de l'ancien popup ignorées),
`lib/widgets/common/CLAUDE.md`.

## Tests

+2 (total 8 dans `test/widgets/force_update_gate_test.dart`), aucun retiré.

Mutation testing (joué par la lane) :

| Mutant | Test censé le tuer | Résultat |
|---|---|---|
| `getSavedPrefs()` → `super.getSavedPrefs()` | préférence illisible | **tué** |
| `isUpdateAvailable() && _hasStoreLink()` → `isUpdateAvailable()` | sans lien vers le store | **tué** |
| (r1) `isUpdateAvailable` → `shouldDisplayUpgrade` | version plus récente (test 1) | tué |
| (r1) `didPopRoute` → `false` | version plus récente (test 1) | tué |

Note : avec `ForceUpdateUpgrader`, le test 1 (prefs « ignorer / plus tard » de l'ancien popup) épingle désormais
une garantie doublement tenue (prefs non relues + `shouldDisplayUpgrade` non utilisé).
