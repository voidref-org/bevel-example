# Bevel Demo

Create and edit 3D level geometry directly in Godot.

Includes the released Bevel tools, with a limit of 128 authored faces per scene, including scene instances. Saving and game exports are unrestricted. Free for personal and commercial projects. [Get full Bevel](https://voidref.itch.io/bevel) to remove the face limit; existing scenes need no conversion.

## Requirements

Godot **4.7+**. The editor supports Linux and Windows x86-64, and macOS Apple Silicon.

## Install

1. Close Godot.
2. Extract this archive into your project folder, beside `project.godot`.
3. Check that `addons/bevel/bevel.gdextension` exists in your project.
4. Reopen the project and let Godot import the addon.
5. Open the **3D** workspace. Bevel registers automatically. If editing is off,
   press **Tab** with the pointer over the viewport.

## Create your first box

Choose **Box**, drag a footprint, release, set the height, and click to confirm.
Press **Escape** to cancel an active gesture or return an idle tool to **Select**.
Save your scene to keep your geometry.

## Update

Back up your project and save your scenes. Close Godot, replace `addons/bevel/`
with the new version, and reopen the project. Keep your own materials and assets
outside the addon folder.

## Export

Save your scenes after updating bevel meshes or collision. Use Godot's matching
stock export templates for your target. Keep the saved scenes, resources, and
their script and asset dependencies in the export. Exclude
`addons/bevel/bevel.gdextension`, `addons/bevel/bin/*`,
`addons/bevel/src/editor/*`, and
`addons/bevel/assets/materials/prototype/prototype.tres` in the export preset.
See [Export your game](https://bevel.voidref.dev/manual/export/) for the steps.

## Documentation and support

[Documentation](https://bevel.voidref.dev/) ·
[Installation and troubleshooting](https://bevel.voidref.dev/manual/installation/) ·
[Get help on Discord](https://discord.gg/9BZ6XgswMZ)

## License

Obtaining an official copy grants a free license to use this Demo in personal, commercial, and client projects. No purchase or activation is required. You own your created content and may ship it in your games without royalties. Sharing or reselling the editor package is prohibited.

See [LICENSE](LICENSE) for the full terms and third-party notices. Include the
license and applicable notices when redistributing runtime components or assets.
