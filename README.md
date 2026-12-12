# Estragon

Estragon is a layout-first [Godot](https://godotengine.org/) addon with native Node2D UI and bounded Node3D layout and adapters. Write components in **Gogo**, a GDScript-like language with **GGX** syntax for describing Godot Nodes. The addon compiles Gogo to typed, source-mapped GDScript inside Godot. Godot owns the SceneTree, rendering, input, transforms and physics.

## Get started

In the root of a Godot project, install the [public beta from npm](https://www.npmjs.com/package/@papercraftgames/estragon):

```sh
yarn add --exact --ignore-scripts @papercraftgames/estragon@beta
```

Before opening Godot, add this configuration to `project.godot`. If `[editor_plugins]` already exists, append the path to its `enabled` array.

```ini
[editor_plugins]
enabled=PackedStringArray("res://node_modules/@papercraftgames/estragon/addons/estragon/editor/plugin.cfg")
```

Keep one installation in Yarn's `node_modules`. After installation, Godot handles editing and Play with the bundled compiler. The published GitHub prerelease tag sets both the npm version and the installed plugin version. Source checkouts use the development marker. [Installation and package contract](docs/PACKAGING.md).

If the [GitHub release](https://github.com/papercraftgames/Estragon/releases) includes a versioned `estragon-*.zip` asset, you can use it with Godot alone. Extract it beside `project.godot` and enable **Estragon** in **Project > Project Settings > Plugins**. Keep one addon tree. [Standalone installation and Counter walkthrough](packages/estragon/ZIP-README.md).

- **Try the Counter.** Use the [package Counter walkthrough](packages/estragon/README.md#run-the-counter) in your project. In this repository, enable `res://addons/estragon/editor/plugin.cfg` and run [examples/counter/Counter.tscn](examples/counter/Counter.tscn) directly.
- **Create your own scene.** Choose **Project > Tools > New Gogo Component (2D)…**, then select a Node2D scene root and use **Attach/Change Gogo Component…** in the Inspector. The starter's grouping node gives you a place to add GGX content. The Inspector's **Open Gogo Source** opens the authored file. Relative preloads resolve from the generated script's directory. [Component creation and scene attachment](docs/EDITOR.md#create-a-script).

## Authoring and Live View

A Node host composes its `build_view() -> Element`. Functions that contain GGX react to bindable reads. Render-time calls reuse results by explicit arguments, so pass changing state into ordinary helpers. The reconciler retains compatible Nodes across conditional, keyed and property updates. Typed Gogo `@bindable` models support `ArrayCollection[T]` notifications, compatible plain-data hydration and `to_data()`. Raw Array and Dictionary mutations emit no automatic notifications. [Gogo/GGX](docs/GOGO_LANGUAGE.md) · [Render calls](docs/CORE01_REACTIVITY.md) · [Typed data](docs/TYPED_DATA.md).

Supported controls bind implicitly through writable observable typed paths, such as `<EstragonCheckbox value={self.enabled} />`. Computed values are one-way. Tags use canonical native class names or explicit Script aliases. An unimported `Button` is Godot's Button. Named IDs and reusable layout presets are available in authored Gogo. [Two-way values](docs/TWO_WAY_BINDINGS.md) · [Component IDs](docs/COMPONENT_IDS.md) · [Layout presets](docs/LAYOUT_DECLARATIONS.md).

The editor provides highlighting, completion, formatting and authored diagnostics. While local debug Play is running, save a compatible GGX edit in a named render method to refresh the running view. The Counter's title is a quick test after clicking **+**. Compatible nodes and input state can survive the refresh. Application fields, ordinary method bodies, imports and incompatible render or preset contracts require restarting Play. A rejected save leaves the last accepted view available while you repair the source. [Live View and restart boundaries](docs/EDITOR.md#gogo-live-view).

To export a Gogo game with a scoped Godot preset, select the scene, generated
scripts, installed runtime and project assets. [Selected-scene export guide](docs/SELECTED_SCENE_EXPORT.md)

## UI and layout

Use Estragon text, rects, buttons, checkboxes, text input, radio, select and numeric controls, or supported native Godot Controls. Box, Wrap and Grid provide intrinsic measurement, unit lengths, scrolling and responsive layout. Explicit application-relative positions can escape intermediate Estragon clips inside the nearest independent Entry2D, which still owns the outer boundary. Native Viewports and unsupported branches keep their native boundaries. [Native UI](docs/NODE_UI.md) · [Text](docs/TEXT.md) · [Responsive layout](docs/RESPONSIVE_LAYOUT.md) · [Geometry and clip escape](docs/ABSOLUTE_POSITIONING.md#application-clip-boundaries--layout-02d-262) · [3D and adapters](docs/NODE_RUNTIME.md).

Estragon targets Godot 4.0+. Current native proof covers official Linux 4.0.4 and pinned Linux 4.7. The beta has bounded completion, input and accessibility coverage. See the editor and UI contracts for exact limits. [Architecture](docs/ARCHITECTURE.md) · [Testing](docs/TESTING.md) · [Current work status](docs/WORK_STATUS.md) · [Contributing](CONTRIBUTING.md).

MIT. See [LICENSE](LICENSE) for the original attribution.
