# @papercraftgames/estragon

A Godot addon for native Node2D UI and bounded Node3D layout and adapters. Gogo is a GDScript-like language with GGX Node composition. The bundled editor and compiler emit typed, source-mapped GDScript. After installation, Godot handles authoring and Play.

## Install in a Godot project

For a Godot-only install, check the [GitHub release assets](https://github.com/papercraftgames/Estragon/releases) for a versioned `estragon-*.zip`. When available, extract it beside `project.godot` and enable **Estragon** in **Project > Project Settings > Plugins**. Keep one addon tree. [Standalone installation and Counter walkthrough](https://github.com/papercraftgames/Estragon/blob/main/packages/estragon/ZIP-README.md).

### Install with Yarn

From the project root, install the beta explicitly:

```sh
yarn add --exact --ignore-scripts @papercraftgames/estragon@beta
```

Keep the package in Yarn's `node_modules`. Before opening Godot, add its full configuration path to the `[editor_plugins]` section in `project.godot`. Append it to the existing `enabled` array if you already have plugins.

```ini
[editor_plugins]
enabled=PackedStringArray("res://node_modules/@papercraftgames/estragon/addons/estragon/editor/plugin.cfg")
```

Install dependencies before opening the project, keep one Estragon tree and retain the installed `.gd.uid` sidecars. Commit your package manifest, lockfile and plugin setting. The Godot Plugins panel searches under `addons/`. The project setting enables the full path in `node_modules`. The published GitHub prerelease tag supplies both the npm and installed Godot plugin version. A source checkout or local development pack uses the development marker. [Package contract](https://github.com/papercraftgames/Estragon/blob/main/docs/PACKAGING.md).

## Run the Counter

1. Get `Counter.gogo` and `Counter.tscn` from the [source Counter](https://github.com/papercraftgames/Estragon/tree/5478f0e6b4a23069db85e60ef7ad11566dc16865/examples/counter). Place both under `examples/counter/` in your Godot project. The npm package contains the addon, so get these two example files from the repository.
2. In `Counter.gogo`, replace the preload prefix `../../../addons/estragon/` with `../../../node_modules/@papercraftgames/estragon/addons/estragon/`. Relative imports resolve from `examples/counter/generated/`, where the addon writes `Counter.gd`.
3. Open the project with the plugin enabled. Open and save `Counter.gogo` to build it if needed, then open `Counter.tscn` and choose **Run Current Scene**. If you have configured `gogo.config.json`, include `examples/counter` in its source roots.
4. Click **+**, then change the title text in the `.gogo` file and save while the local debug game is running. The title refreshes and the counter value stays.

For your own scene, use **Project > Tools > New Gogo Component (2D)…**, then use **Attach/Change Gogo Component…** on a Node2D in the Inspector. Edit the `.gogo` source. The scene references the generated script and its map associates it with the authored component. [Editor and scene workflow](https://github.com/papercraftgames/Estragon/blob/main/docs/EDITOR.md).

## What the beta includes

- GGX functions react to bindable reads, and render-time calls cache results by explicit arguments. Compatible keyed Nodes retain identity. Gogo typed models support class-wide or per-field `@bindable`, optional `ArrayCollection[T]`, plain-data hydration and `to_data()`. Raw Array and Dictionary mutations do not notify automatically. [Language](https://github.com/papercraftgames/Estragon/blob/main/docs/GOGO_LANGUAGE.md) · [Typed data](https://github.com/papercraftgames/Estragon/blob/main/docs/TYPED_DATA.md).
- Current widgets include `EstragonText`, `EstragonButton`, Checkbox, Input, radio, select and numeric controls. Supported observable typed paths bind implicitly, for example `<EstragonCheckbox value={self.enabled} />`. Computed values are one-way. An unimported `Button` remains Godot's native Button. [Native UI](https://github.com/papercraftgames/Estragon/blob/main/docs/NODE_UI.md) · [Bindings](https://github.com/papercraftgames/Estragon/blob/main/docs/TWO_WAY_BINDINGS.md).
- GGX IDs, layout presets, Box/Wrap/Grid, unit lengths, wrapping text and scoped 2D application-relative clip escape are available. The nearest independent Entry2D still bounds clip escape. Godot retains normal ownership of outer native clips and Viewports. [IDs](https://github.com/papercraftgames/Estragon/blob/main/docs/COMPONENT_IDS.md) · [Presets](https://github.com/papercraftgames/Estragon/blob/main/docs/LAYOUT_DECLARATIONS.md) · [Geometry and clip escape](https://github.com/papercraftgames/Estragon/blob/main/docs/ABSOLUTE_POSITIONING.md#application-clip-boundaries--layout-02d-262).
- The editor provides native highlighting, completion, formatting and authored diagnostics. Live View refreshes compatible named GGX render methods in local debug Play while retaining compatible Nodes and state. Changes to imports, fields, ordinary methods or incompatible render contracts require restarting Play. [Live View](https://github.com/papercraftgames/Estragon/blob/main/docs/EDITOR.md#gogo-live-view).

The target is Godot 4.0+. Current native evidence covers official Linux 4.0.4 and pinned Linux 4.7. The editor's [known highlighter boundary](https://github.com/papercraftgames/Estragon/issues/44), bounded static completion, and input and accessibility limits remain documented. MIT. The package retains the original attribution in LICENSE.
