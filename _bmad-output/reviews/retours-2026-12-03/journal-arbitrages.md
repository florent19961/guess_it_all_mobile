# Journal d'arbitrages — retours 2026-12-03 (mode délégué)

date · story · question · choix · raison · état

- 2026-12-03 · cadrage · Stories 1 (malus en fin de tour) et 2 (avant-tour réduit aux bonus) séparées ? · fusionnées en L-MALUS · même mécanisme, mêmes fichiers (`game_provider.dart`, `turn_cartridges.dart`) · appliqué
- 2026-12-03 · cadrage · Règle 7 : que garder ? · seul garde-fou « pas de crash au démarrage » · sinon l'écran de mise à jour obligatoire ne peut pas s'afficher · appliqué
- 2026-12-03 · L-REVEAL · Durée du tracé · 7 s (Florent : « ralentir un peu ») · proposé à Florent sans objection · appliqué
- 2026-12-03 · L-ENSEMBLES · Id de Fiesta stratège · `provided_strategist` ; Fiesta classique garde `provided_classic` (défaut) · Florent : le nouveau classique « devient celui qui garde » · appliqué
- 2026-12-03 · release · Numéro de version · `1.6.0+15` · nouvelles règles de jeu → mineure ; +N strictement croissant après 14 · appliqué
- 2026-12-03 · L-ENSEMBLES · Icône de Fiesta stratège · `Icons.psychology_outlined` (cerveau) ; Fiesta classique garde le dé · distinguer stratégie et hasard · appliqué
- 2026-12-03 · L-ENSEMBLES · Textes de Fiesta classique · court « 1 cartouche à chaque manche, d'autres qui tombent » ; stratège reprend l'ancien texte avec 3 · décrit les nouveaux réglages · appliqué
- 2026-12-03 · L-ENSEMBLES · Cible tactile de la ligne Ensemble (revue Codex, MAJOR) · 44 px, 5 px de plus en Fiesta ; Paramètres tiennent à 360×740 avec 3 px de marge · accessibilité sans défilement · appliqué, recette device
- 2026-12-03 · L-REVEAL · Toucher hors bouton pendant « Qui joue avec qui ? » · sans effet (avant : allait aux résultats) · un doigt posé en lisant ne saute pas la révélation · appliqué
- 2026-12-03 · L-REVEAL · Écarts à la maquette · cartes d'un coup, sans glyphe de courbe ni légende sous le bouton, cartes en haut · simplicité · appliqué
- 2026-12-03 · L-UPDATE · Relecture du store pendante au retour au premier plan (Codex BLOCKER r1) · résidu assumé · le blocage est légitime : une version plus récente existe · appliqué
- 2026-12-03 · L-UPDATE · Version plus récente sans lien de store valide · pas de blocage · sinon bouton sans effet et app bloquée sans issue · appliqué
- 2026-12-03 · L-UPDATE · Préférences de l'ancien popup illisibles · ignorées (`ForceUpdateUpgrader.getSavedPrefs` no-op) · elles cassaient la détection · appliqué
- 2026-12-03 · L-UPDATE · iOS `LSApplicationQueriesSchemes` http/https (Codex BLOCKER r2) · ajouté · `canOpenURL` sinon refusé · appliqué, recette iPhone
- 2026-12-03 · L-UPDATE · App reprise hors ligne après un blocage · le blocage tombe jusqu'à la prochaine reprise en ligne · « aucun blocage hors ligne » · appliqué
- 2026-12-03 · L-MALUS · Stock proposé à l'étape de fin de manche · celui détenu à l'instant ; les cartouches de N+1 arrivent avec la transition · simplicité · appliqué
- 2026-12-03 · L-MALUS · Navigation sur l'étape · pas d'accueil ; retour système sans effet ; bouton retour → vérification (envois annulés) · évite de contourner l'étape · appliqué
- 2026-12-03 · L-MALUS · Libellés des personnes grisées · « équipe trop petite », « équipe déjà visée », « déjà −10 s », « déjà un mime », « déjà <malus> » · courts et lisibles à 360 px · appliqué
- 2026-12-03 · L-MALUS · Bouton de l'étape · « Passer », puis « Continuer » après un envoi · appliqué
- 2026-12-03 · lot · Revue d'epic · sautée : une seule story sur le point de collision `game_provider.dart` (orchestration §7) · appliqué
