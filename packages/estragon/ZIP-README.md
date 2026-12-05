# Estragon for Godot

Estragon is a Godot addon for native Node2D UI and bounded Node3D layout. The bundled editor and compiler let you author Gogo and GGX directly in Godot.

## Install

1. Extract the ZIP into the folder that contains your `project.godot`. If installing from the Godot Asset Store, select the addon files for installation in your project.
2. Confirm that `addons/estragon/editor/plugin.cfg` exists. Open the project in Godot and enable **Estragon** in **Project > Project Settings > Plugins**.
3. Keep the `.gd.uid` files and one copy of Estragon. If migrating from Yarn, disable and remove the old plugin entry and uninstall the npm copy, then update authored imports that point into `node_modules`. Relative preloads resolve from the generated script's folder. Save your Gogo files and recompile before running.

## Run the Counter

1. Open the [Estragon releases](https://github.com/papercraftgames/Estragon/releases), follow the tag matching the version in `editor/plugin.cfg`, and open `examples/counter` in that source revision. Copy `Counter.gogo` and `Counter.tscn` to `examples/counter/` in your project. These files already use the standard addon path.
2. Open and save `Counter.gogo` in Godot if it needs compiling. If you use a custom `gogo.config.json`, include `examples/counter` in its source roots.
3. Open `Counter.tscn`, choose **Run Current Scene**, and click **+**. To try Live View, change the title string inside `build_view()` and save during local debug Play. The new title appears while the count stays.

Godot 4.0+ is the target. Linux verification covers official 4.0.4 and pinned 4.7.0. Live View supports compatible edits to named GGX render functions. Changes to imports, fields, ordinary methods, or incompatible render contracts require restarting Play. See the [editor guide](https://github.com/papercraftgames/Estragon/blob/main/docs/EDITOR.md#gogo-live-view) and [known highlighter limit](https://github.com/papercraftgames/Estragon/issues/44).

[Source and issue tracker](https://github.com/papercraftgames/Estragon) · [Estragon guides](https://estragon.papercraft.games/docs/) · MIT, with the original copyright in LICENSE.
