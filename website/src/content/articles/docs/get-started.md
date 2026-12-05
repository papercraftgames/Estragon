---
section: docs
slug: get-started
order: 1
title: Install Estragon
description: Enable the public beta, run the Counter and create a native Gogo component.
sources: [README.md, packages/estragon/README.md, docs/PACKAGING.md, docs/EDITOR.md, examples/counter/Counter.gogo, examples/counter/Counter.tscn]
snippets:
  - {"id":"yarn-install","title":"Install the beta","note":"Run from the Godot project root with Yarn and a package manifest.","path":"README.md","from":10,"to":10,"sha256":"d0116f30a18ade9ecd2e97875fee703b9ab7196275e1a1d912a793c4bed21c20","lang":"text"}
  - {"id":"enable-plugin","title":"Enable Godot’s editor plugin","note":"This is the complete setting for a fresh editor_plugins section. Retain any existing enabled entries.","path":"README.md","from":16,"to":17,"sha256":"bcb39b95841db687a815339660eecdfefa7bc391fd239bd1d8a05e46a148d03f","lang":"text"}
---

## Install and enable

To add the published beta to an existing project, install Godot, Node.js and Yarn first. Open a terminal in the folder containing your `project.godot` and `package.json`, then use the [copyable install block](/#start). Keep the package in its installed `node_modules` location. Set the [full plugin path](#enable-plugin) in `project.godot`. If `[editor_plugins]` already exists, append the path to its `enabled` array and keep the other entries. Godot handles editing, compiling and Play after installation.

## Run the Counter

1. Open the [packaged Counter walkthrough](#source-revision) for the example files and installation paths. Put `Counter.gogo` and `Counter.tscn` under `examples/counter/` in your project.
2. In `Counter.gogo`, replace the preload prefix `../../../addons/estragon/` with `../../../node_modules/@papercraftgames/estragon/addons/estragon/`. Relative preloads resolve from `examples/counter/generated/`, where the addon writes `Counter.gd`.
3. Open Godot with the plugin enabled. Save `Counter.gogo` if it needs compiling, then open `Counter.tscn` and choose **Run Current Scene**. Include `examples/counter` in the source roots if you use a custom `gogo.config.json`.
4. Click **+**. The named handler increments a bindable integer, and the text updates on the retained native view.

For a fresh or existing Estragon checkout, use the [native Counter commands](/examples/counter/#run-this-scene). That checkout already includes the addon and the generated example.

Follow the [Counter walkthrough](/examples/counter/) to trace the source, native handlers and expected result.

## Create your first component

Choose **Project > Tools > New Gogo Component (2D)…**, select a Node2D scene root, and use **Attach/Change Gogo Component…** in the Inspector. Open the authored file with **Open Gogo Source**. The starter declares a `build_view()` method. Use [GGX composition](/docs/ggx/) to add native child Nodes. Keep scene resource references to the generated Script and edit the `.gogo` source.
