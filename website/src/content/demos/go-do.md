---
title: Go Do
description: A desktop task manager that keeps each workspace in a folder you choose. Organize projects, find tasks and edit their details in one view.
platform: Desktop
capabilities:
  - Reactive project and task lists
  - Native text input and buttons
  - Structured local JSON workspaces
source:
  label: View Go Do source
  href: https://github.com/papercraftgames/estragon-demos/tree/640ed698ab14b1c2ca6c2f023dfc9c3407db8445/go-do
launch:
  label: Run Go Do in Godot
  href: "#run"
poster:
  src: /demos/media/go-do-workspace.png
  width: 2400
  height: 1560
  alt: "Go Do shows projects on the left, library tasks in the middle and the selected volunteer rota in the detail pane."
  caption: "Go Do running in Godot 4.7 with a fictional library workspace."
---

## Run Go Do locally

Use Godot 4.7 with Compatibility rendering and Node.js with Corepack. Open the
reviewed source above and check out the revision shown there. From `go-do/`,
install the locked addon and compile the authored Gogo:

```sh
corepack yarn@1.22.22 install --frozen-lockfile --ignore-scripts
"$GODOT_BIN" --headless --path . --script res://tests/build.gd
```

Set `GODOT_BIN` to your Godot executable. Import `go-do/project.godot`, then run
the project. Add a project and a task, change its status or notes, and choose
**Save changes**. Reopen the workspace folder to see the saved changes.

Go Do uses the desktop folder picker and reads and writes `workspace.json`
in the selected folder. Its desktop workflow requires local filesystem access.
Use a disposable folder for a first run.

[Full setup, capture instructions and source rights](https://github.com/papercraftgames/estragon-demos/blob/640ed698ab14b1c2ca6c2f023dfc9c3407db8445/go-do/README.md)
