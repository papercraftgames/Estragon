# Counter Web export

The site publishes a separate build of the native Counter from Estragon commit
`ab6b1c337441af80aa402b6023c35155dcaee7c1`. Its authored Gogo and scene are
the same public example linked by the walkthrough. The export recipe recompiles
Gogo using Estragon's native compiler and then stages the scene, generated
GDScript and runtime resources in a temporary project. The Web project uses a
500 × 280 logical viewport with canvas-item stretch and an expanding aspect
ratio so the original scene fits narrow screens.

Use Linux x86-64, Node.js 22.23.5, Git, tar and unzip. Download and unpack the
official Godot 4.7 stable Linux binary, and download the corresponding export
templates archive. The script authenticates both inputs and extracts only the
single-thread Web release template.

- [Official 4.7 downloads](https://github.com/godotengine/godot/releases/tag/4.7-stable)
- [Godot Web requirements and hosting](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_web.html)

From a full Estragon checkout:

```sh
node --experimental-strip-types website/demo-export/build-counter.ts \
  /absolute/path/Godot_v4.7-stable_linux.x86_64 \
  /absolute/path/Godot_v4.7-stable_export_templates.tpz \
  /absolute/path/new-empty-output
```

The output directory must be new. Review the six files named in
[SHA256SUMS](SHA256SUMS) beginning with `demos/play/counter/index.`. Copy them
byte for byte to [the public player directory](../public/demos/play/counter/).
The other engine-generated icon and splash PNGs are unused by the custom shell.
The PCK contains the generated script, scene, runtime and engine resource
metadata. It excludes the compiler, editor, other demos, raw Gogo and source
maps. Use the site preview to confirm the launch and fallback with nested URLs
before refreshing the checksums.

[The distributed notices](../public/demos/play/counter/notices.txt) combine
the [Estragon MIT license](../../LICENSE), the
[Godot 4.7 license](https://github.com/godotengine/godot/blob/4.7-stable/LICENSE.txt)
and the [Godot 4.7 third-party notices](https://github.com/godotengine/godot/blob/4.7-stable/COPYRIGHT.txt).
Keep the notices with the export. Go Do is a separate reviewed native source
project with its own rights notice.

The static site build consumes the reviewed assets without running this recipe.
The single-thread player uses relative asset requests and runs without
cross-origin isolation. Pages can serve it at `/demos/play/counter/`; the
surrounding page waits for explicit launch before creating the player.
