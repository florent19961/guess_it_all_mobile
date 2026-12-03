# Revue r1 — L-ENSEMBLES — Codex (statique)

Rapport transmis par l'orchestrateur ; le bac à sable de Codex lui interdisait l'écriture, la lane le recopie.

**Verdict : NOT READY**

## MAJOR

1. `lib/screens/settings_screen.dart:428` — la cible tactile de la ligne « Ensemble : … › » fait environ 22 px de
   haut (padding 6 + une ligne de texte 12 px), sous les 44 px minimum. Contrainte : les Paramètres tiennent sans
   défiler à 360 × 740. Élargir la zone touchable sans grossir la mise en page visible si possible ; sinon prendre
   le maximum qui tient et le justifier.

## MINOR

2. Références obsolètes à « Explosif » : `test/screens/fiesta_v4_screens_test.dart:372`,
   `test/providers/fiesta_cartridges_test.dart:172`.
3. « Pro Player » reste dans `test/services/fiesta_ensemble_service_test.dart:157`.
