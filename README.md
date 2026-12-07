# godot-projet

Projet **Godot 4.7** préconfiguré avec :

| Élément | Version | Où |
|---|---|---|
| Jolt Physics | intégré à Godot (4.4+) | `Projet > Paramètres > Physics > 3D > Physics Engine = Jolt Physics` (déjà réglé) |
| Terrain3D | 1.1.0 | `addons/terrain_3d` (plugin activé) |
| Effekseer for Godot 4 | 1.80.5.1 | `addons/effekseer` (plugin activé) |
| Voxel Tools (GDExtension) | 1.7 | `addons/zylann.voxel` |
| Recast Navigation | intégré à Godot | `NavigationRegion3D` + `NavigationAgent3D` (le serveur de navigation 3D de Godot utilise Recast/Detour) |

## Démarrer
1. Télécharger Godot 4.7 : https://godotengine.org/download
2. Ouvrir `project.godot`. Au premier lancement, Godot importe les extensions ; redémarrer l'éditeur si demandé.
3. Effets Effekseer : créer les `.efkefc` avec l'outil Effekseer (https://effekseer.github.io/) puis utiliser le nœud `EffekseerEmitter3D`.

## Remarques
- L'extension séparée *godot-jolt* n'est plus nécessaire (elle s'arrête à Godot 4.6) : Jolt est natif.
- Voxel Tools en GDExtension est signalé « peu testé » par son auteur ; la version module (éditeur Godot recompilé) est plus stable.
- Licences : voir le fichier LICENSE de chaque dossier `addons/`.
