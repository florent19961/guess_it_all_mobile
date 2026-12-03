# Revue r2 — L-UPDATE (`feat/retours-update`) — tier STANDARD

Tu es reviewer, en LECTURE SEULE. Revue **STATIQUE** : ne lance ni test ni flutter, ne lance pas `git diff`.
Lis `retours-update-patch-r2.diff` (même dossier ; diff cumulé de la branche depuis `origin/main`, hors
`_bmad-output/`), `retours-update-review-r1.md` (findings r1 + arbitrages de l'orchestrateur) et
`retours-update-fix-r1.md` (décisions et preuves). Code dans `/home/florent19961/guess-it-all-retours-update`,
source du paquet dans `~/.pub-cache/hosted/pub.dev/upgrader-11.5.1/lib/src/`.

Spec : `_bmad-output/specs/fiesta/retours-2026-12-03.md` §D4. Le contexte complet (mécanisme, invariants) est dans
`retours-update-prompt-r1.md` : ne le re-relis pas en entier, concentre-toi sur les corrections.

**Ne rouvre pas** les findings 1 (pas de timeout sur la relecture au premier plan) et 4 (tests hors câblage
`GuessItAllApp`) : résidus assumés par l'orchestrateur.

## Points précis à vérifier

1. **Finding 2 — pas de blocage sans lien store exploitable** (`force_update_gate.dart`, `_hasStoreLink` et le
   calcul de `blocked`).
   - La garde couvre-t-elle `null`, chaîne vide, URL non parsable, schéma autre que `http`/`https`, hôte vide ?
   - Le lien testé (`currentAppStoreListingURL`, soit `state.versionInfo?.appStoreListingURL`) est-il bien celui
     qu'ouvre `sendUserToAppStore` ?
   - Play Store : `lookupURLById` produit-il toujours un lien `https` quand la version est lue ? App Store :
     `trackViewUrl` est-il en `https` ?
   - Un lien présent mais que `canLaunchUrl` refuse reste un bouton sans effet. Est-ce suffisamment couvert par le
     `<queries>` Android ajouté en r1 et par iOS (`https` sans `LSApplicationQueriesSchemes`) ?
2. **Finding 3 — `ForceUpdateUpgrader.getSavedPrefs()` neutralisé.**
   - Plus aucun chemin d'`initialize()` ne peut lever sur une donnée persistée ?
   - Le neutraliser change-t-il un comportement utilisé ailleurs ? Lis `isTooSoon`, `alreadyIgnoredThisVersion`,
     `_hasAlerted` et `shouldDisplayUpgrade` : sont-ils encore appelés quelque part ?
   - `lib/app.dart` utilise-t-il bien la sous-classe ?
   - Le constructeur ne transmet que `storeController`, `upgraderOS` et `languageCode` : rien d'utile n'est perdu
     (`durationUntilAlertAgain` est sans objet) ?
3. **Finding 5 et docs** : `docs/notes_pour_plus_tard.md`, `docs/releases-stores.md`,
   `lib/widgets/common/CLAUDE.md`. Reste-t-il une mention d'`UpgradeAlert` présentée comme actuelle, dans tout le
   dépôt hors historique (`docs/tracking_evolution.md`, `_bmad-output/`) ?
4. **Tests ajoutés** (`test/widgets/force_update_gate_test.dart`, 2 nouveaux, 8 au total).
   - Valeur de chaque test : redondant ou échafaudage = finding.
   - Le helper avale désormais l'erreur d'`initialize()` (`catchError`) : un mutant peut-il passer grâce à ça ?
   - Mutants déjà joués par la lane (tous tués) : voir `retours-update-fix-r1.md`. Propose ceux qui
     survivraient selon toi.
5. Régression : les corrections cassent-elles un invariant validé en r1 ?
   - Blocage au lancement et à la reprise.
   - Retour système absorbé.
   - Aucun blocage hors ligne, en debug ou en test.

## Format attendu du rapport

Écris `retours-update-review-r2.md` dans ce dossier. Si ton bac à sable l'interdit, rends le rapport en texte.

- Verdict : **READY** ou **NOT READY**.
- Findings classés **BLOCKER / MAJOR / MINOR**, chacun avec :
  - `fichier:ligne` ;
  - le problème ;
  - le scénario concret qui le déclenche, plateforme comprise ;
  - la correction proposée.
- Mutants proposés : le mutant, le test censé le tuer, et ta prédiction (tué ou survivant).
