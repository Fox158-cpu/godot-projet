# Final Randonnée 10 – Jean Luc Edition (Godot 4)

Portage 3D du jeu [Final Randonnée 10](https://fox158-cpu.github.io/final-randonnee-10/) dans **Godot 4.7**.

![Capture du tableau 1](docs/capture_etape1.png)

## Lancer
1. Télécharger Godot 4.7 : https://godotengine.org/download
2. Ouvrir `project.godot`, puis **F5**.

Commandes : **ZQSD** ou flèches (manette : stick gauche) pour marcher, **B** pour le sac, **Entrée** pour faire défiler les textes.

## Étape 1 (cette branche) : le tableau 1 jouable en 3D
- Sentier forestier généré : clairières reliées d'ouest en est, impasses avec sacs oubliés et sources (même logique que `genMap` dans l'original).
- La file : 4 compagnons devant, Jean-Luc en dernier, aux couleurs du jeu d'origine. Le joueur guide la tête, les autres marchent dans ses pas.
- Endurance de Jean-Luc : 26 PE, 1 PE perdu tous les 9 m. Pom'Pote automatique s'il s'évanouit, game over s'il n'y en a plus.
- Sac (gourde, barre, crème, pansement, saucisson), sources, bavardages de Jean-Luc, musique `t1`.
- Ennemis et Tréant Grincheux visibles sur le sentier. Les combats arrivent à l'étape 2 ; pour l'instant le groupe les contourne.

## Ce qui est utilisé, et pourquoi
| Outil | Rôle à l'étape 1 | Installation |
|---|---|---|
| Jolt Physics | Collisions du meneur avec le sol et les troncs | Intégré à Godot 4.4+, déjà activé |
| FastNoise Lite | Relief et densité de la forêt | Intégré à Godot (classe `FastNoiseLite`) |

Aucun dépôt externe n'est nécessaire pour cette étape. Les extensions Terrain3D, Effekseer et Voxel Tools ont été retirées de cette branche ; elles reviendront à l'étape où elles servent.

## Plan
1. **Tableau 1 en 3D** : exploration, endurance, sac, sources. *(fait)*
2. **Combats ATB** : jauges, compétences des 6 compagnons, ennemis et Tréant, XP et niveaux. Recast (navigation intégrée) pour les déplacements en combat.
3. **Choix de l'équipe** : écran de sélection des 4 compagnons parmi 6.
4. **Les 4 autres tableaux** : alpage, pierrier, crête, arête sommitale, avec **Terrain3D** (grands reliefs peints, torrent, vide de la crête) et des textures faites dans **Material Maker**.
5. **Effets** : coups, soins, statuts avec **Effekseer**.
6. **Personnages modélisés et animés** (squelettes + AnimationTree de Godot), cinématique de la Sainte Pom'Pote avec la voix de Margot.
7. **Secrets** : objets légendaires, booster Pokémon de Flo, paradis de Nuria.
8. **Finitions** : menus, sauvegarde, réglages, export PC et Android (LOD automatiques de Godot, qui utilisent meshoptimizer).

Non retenus : **bgfx** (moteur de rendu concurrent de celui de Godot), **ozz-animation** (bibliothèque C++ que Godot remplace par son système d'animation), **Voxel Tools** (pensé pour des mondes en cubes destructibles, inutile pour des sentiers).

## Organisation
- `scripts/donnees.gd` : personnages, ennemis, tableaux, objets, dialogues (repris de `index.html`).
- `scripts/partie.gd` : état de la partie (PE, sac, équipe).
- `scripts/terrain_sentier.gd` : génération du tableau.
- `scripts/randonneur.gd` : un membre du groupe (forme, marche, bulle).
- `scripts/tableau.gd` : déroulé du tableau, événements, caméra.
- `scripts/hud.gd` : interface.
- `scripts/vegetation.gdshader` : ouvre un « trou » dans les arbres qui cachent le groupe.
