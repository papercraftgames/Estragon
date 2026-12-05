---
section: docs
slug: editor
order: 7
title: Editor and Live View
description: Edit the authored Gogo file, follow diagnostics and choose when to restart Play.
sources: [docs/EDITOR.md, docs/PACKAGING.md, README.md, examples/counter/Counter.gogo, examples/counter/Counter.tscn]
snippets:
  - {"id":"live-title","title":"Counter title for a Live View save","note":"Edit the title text in the full running Counter scene. This line omits the surrounding view and its imports.","path":"examples/counter/Counter.gogo","from":20,"to":20,"sha256":"5d433b594ed55786fc01dc205f4d23eea7027e1c52b4be29155e2f15bda4e9b6","lang":"gogo"}
---

## Edit authored source

Use Godot's script editor with the Estragon plugin enabled. The editor provides Gogo highlighting, completion, formatting and authored diagnostics. Open a component's `.gogo` through **Open Gogo Source**. Resource inspection of the generated Script remains available as a separate native editor action.

Use **Create a script** tools or the FileSystem entry offered by your supported editor version. Attach the Gogo component to an ordinary compatible scene root. Keep the owning scene in Godot and use explicit scene-child borrowing when needed.

## Save and Play

Save the source before Play. The plugin saves current Gogo buffers for both main and current scene Play and validates the generated output in its actual path. Repair authored diagnostics before retrying. A failed publication keeps the prior accepted generated artifacts and maps available.

Godot 4.0.4 performs actual-path validation and rollback with no isolated preflight. If a restored Gogo tab has never been associated with its source, reveal and activate it to attach highlighting. See the reviewed editor contract for navigation, completion and diagnostic boundaries.

## Refresh a running view

While local debug Play runs, save a compatible change to a named render method containing GGX. In the Counter, click **+** first, then edit the title text and save. The compatible native view can refresh while retaining the count. A rejected edit leaves the previous accepted view available while you repair it.

Restart Play for new or changed fields, imports, ordinary method bodies, and incompatible render or preset contracts. Live View applies to eligible named render methods during local debug Play. It does not initialize new application state in a running process.

**Project > Tools > Toggle Gogo Live View** controls this project's pairing for the next Play. The Gogo panel reports applied and rejected revisions. Remote debug sessions, exported games and local sessions beyond the first pair fall outside the workflow.
