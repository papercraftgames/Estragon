---
title: "Estragon — Build without waiting."
description: "Estragon is a layout-first Godot addon. Compose reactive native Node2D UI and bounded Node3D layouts in Gogo and GGX."
navigation:
  - { label: Docs, href: "https://github.com/papercraftgames/Estragon/blob/main/docs/GOGO_LANGUAGE.md" }
  - { label: API, href: "https://github.com/papercraftgames/Estragon/blob/main/docs/NODE_UI.md" }
  - { label: Examples, href: "https://github.com/papercraftgames/Estragon/tree/main/examples" }
  - { label: Demos, href: "#demo" }
  - { label: GitHub, href: "https://github.com/papercraftgames/Estragon" }
explore:
  - { label: Language, href: "https://github.com/papercraftgames/Estragon/blob/main/docs/GOGO_LANGUAGE.md" }
  - { label: Native UI, href: "https://github.com/papercraftgames/Estragon/blob/main/docs/NODE_UI.md" }
  - { label: Examples, href: "https://github.com/papercraftgames/Estragon/tree/main/examples" }
  - { label: Demos, href: "#demo" }
hero:
  label: "Open-source UI for Godot / Public beta"
  lead: "Build without"
  posterWord: "waiting."
  statement: "Your scene. Your interface."
  intro: "Compose reactive, native Godot interfaces in Gogo and GGX. Let Estragon handle the layout."
example:
  heading: ["Describe", "the scene."]
  summary: "Gogo is a GDScript-like language. Use GGX to describe real Node2D UI and compose text, buttons and responsive layouts. Estragon also supports bounded Node3D layout and adapters."
  compiler: "The bundled compiler emits typed, source-mapped GDScript inside Godot. When a bindable value changes, Estragon updates the view and retains compatible Nodes. Godot handles the SceneTree, rendering and input."
  liveView: "The editor provides highlighting, completion and diagnostics. Live View refreshes compatible GGX methods during local debug Play. Changes to fields, imports or ordinary methods require restarting Play."
  language: { label: Meet Gogo, href: "https://github.com/papercraftgames/Estragon/blob/main/docs/GOGO_LANGUAGE.md" }
  liveViewDocs: { label: Live View and restart boundaries, href: "https://github.com/papercraftgames/Estragon/blob/main/docs/EDITOR.md#gogo-live-view" }
  source: { label: Read the source, href: "https://github.com/papercraftgames/Estragon/blob/main/examples/counter/Counter.gogo" }
  scene: { label: Open the scene file, href: "https://github.com/papercraftgames/Estragon/blob/main/examples/counter/Counter.tscn" }
start:
  title: "Start here."
  intro: "Install the beta in the root of your Godot project, enable the addon, and run your first component."
  package: { label: View the package on npm, href: "https://www.npmjs.com/package/@papercraftgames/estragon" }
  license: { label: MIT license, href: "https://github.com/papercraftgames/Estragon/blob/main/LICENSE" }
footer:
  publisher: { label: PaperCraft Games, href: "https://papercraft.games/" }
  source: { label: GitHub, href: "https://github.com/papercraftgames/Estragon" }
---

Keep the package where Yarn installs it in `node_modules` and point Godot directly
at that location. If your project already has an `[editor_plugins]` section,
append the plugin path to its `enabled` array.
Open Godot after saving the setting. Godot handles editing and Play from then on.

Follow the [package Counter walkthrough](https://github.com/papercraftgames/Estragon/blob/main/packages/estragon/README.md#run-the-counter)
to run the example in your own project. Its relative preloads resolve from
`examples/counter/generated/`, where Godot writes the compiled script.
If you’re working from this repository, open the Counter scene and choose **Run Current Scene**.
