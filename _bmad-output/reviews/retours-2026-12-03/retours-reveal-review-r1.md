# Revue r1 — L-REVEAL (`feat/retours-reveal`) — Codex, statique

Verdict : READY

Aucun finding (ni BLOCKER, ni MAJOR, ni MINOR).

Vérifiés :
- la musique ne démarre qu'au bouton « Lancer la révélation », jamais à l'ouverture ;
- la garde contre le double toucher sur le bouton (`_launch`, `if (_launched) return`) ;
- les animations réduites : phase équipes, puis la fin directement, sans son ;
- l'index des couleurs : la carte i prend `_colors[i]`, la couleur de la courbe i ;
- le bouton hors de la zone qui défile, toujours visible ;
- les tests adaptés au tracé de 7 s (6900 / 7100 ms).

Arbitrages de la lane retenus par l'orchestrateur : seul le bouton lance la révélation ; les autres écarts à la
maquette sont acceptés.
