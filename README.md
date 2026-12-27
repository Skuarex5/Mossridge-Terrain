<p align="center"><img src="docs/cover.png" width="760" alt="Mossridge Terrain for Godot 4.8"></p>

# Mossridge Terrain

Sculpt hills, paint animated streams and scatter several models in one stroke inside Godot. The plugin includes a river valley demo and a project-wide brush library.

**Godot 4.8 · GDScript · MIT · English / Español**

[Guía en español](addons/mossridge/README.md) · [English manual](addons/mossridge/GUIDE.md) · [License](LICENSE)

![Water brush painting a winding stream through a grassy valley](docs/water.png)

## Try the demo

Import the repository's `project.godot` in Godot 4.8 and press F6 with `addons/mossridge/Valley.tscn` open. To edit the landscape, open the **Mossridge** workspace and click **Demo**.

## Quick start

1. Copy the entire `addons/mossridge` directory into your project's `addons` directory. Keep the folder name unchanged.
2. In **Project → Project Settings → Plugins**, enable **Mossridge Terrain**.
3. Open **Mossridge** in the top bar. Choose **Demo** to open the river valley, **New** for an empty terrain scene, or **Add to scene** for the current 3D scene.
4. Choose **Raise** to shape a hill. Smooth its edges, flatten a path and paint **Soil** along it. Save your scene with Ctrl + S. For experiments, save a copy of the demo first.

The editor uses its own camera. The demo includes a fixed game camera for F6. Add a camera to any new scene you want to run. Choose **English**, **Español** or **Auto** in the toolbar. Auto follows the editor language and defaults to English outside Spanish locales. The choice is saved per project. New nodes are named **Terrain** in English and **Terreno** in Spanish. Switching languages preserves existing names.

## Controls

| Input | Action |
| --- | --- |
| Left drag | Apply the active tool |
| Shift + left drag | Erase or reverse the tool |
| Ctrl + wheel | Change brush radius |
| Right drag / middle drag | Orbit / pan |
| Wheel | Zoom |
| Esc | Cancel the current stroke |
| Ctrl + Z | Undo a stroke |

## Paint a mixed grove

![Pine and boulder brush mix in the Vegetation panel](docs/scatter.png)

In **Demo**, choose **Vegetation → Pine**. Open **Mix models**, check **Rock · Boulder** and drag over a riverbank. Each round uses every selected model once in random order. The primary brush controls spacing, scale and rotation. Shift erases only the models in the mix.

For your own brush, choose **New brush**, select **3D model** and drop a Mesh or a scene with a Node3D root. Name it and choose **Add and select**. Meshes use MultiMesh batches per sector. Scene instances retain their scripts and collisions. Use trusted scenes and avoid player controllers or cameras in props.

Choose **Terrain color** instead to paint a tint. All color brushes share a layer. Shift removes tint while preserving the terrain underneath. Switch back to **Default** for the built-in tools.

Project brushes are saved in `res://MossridgeBrushes/biblioteca.tres`. Commit that file and your models with your game. Uncheck **Save to project** for a terrain-local model. The mix selection lasts while editing the same terrain. Placed instances and strokes are saved with the scene.

## Scope

![Sculpt tools and sector landscape](docs/sculpt.png)

Each terrain is 256 × 256 m with 32 m sectors, 1 m elevation samples and 0.5 m paint samples. Keep node scale at 1. The terrain generates collision and mesh detail levels. Default trees and mesh brushes are decorative. Water follows the surface and has no simulated depth or swimming. Flatten a basin before painting a lake. For flowing streams adjust the current and direction in the terrain Inspector.

## Credits

Mossridge Terrain by Skuarex. The screenshots show the included demo in Godot 4.8 using the Compatibility renderer. AI tools assisted with code and the logo. [MIT license](LICENSE).
