# Export a selected Gogo scene with Godot

A Gogo application exports through Godot's normal export presets. Build
the current authored sources through Estragon first and let Godot import
the generated scripts and project assets. An exported scene attaches its
generated GDScript. Its GGX factories preload addon scripts and resources,
and authored code can preload other generated scripts and imported assets.

A scene-only selection can include the attached generated Script while
omitting its preloads. The resulting PCK can export successfully and then
fail at launch. Use **Export selected resources (and dependencies)** to
select a scene together with its explicit runtime dependency set.
[Godot export presets](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_projects.html)

## Preset

In the Godot export dialog choose the project's target preset and select:

1. The launch scene and any other scenes the game opens by path.
2. The generated `.gd` for its Gogo host and each authored child component
   or model it uses, including inherited scripts.
3. The installed addon's `runtime/` scripts and resources. The tested recipe
   selects every `.gd` and `.tres` under that directory within the one
   addon installation. This covers compiler-injected `composition/element.gd`,
   `composition/state.tres`, and their native dependencies.
4. Project assets and other runtime resources referenced by application code,
   including imported textures. Select the original imported resource in
   the dialog. Godot emits its import remap and platform payload.

The corresponding preset uses `export_filter="resources"` and enumerates
`res://` paths in `export_files=PackedStringArray(...)`. Use the runtime
directory under `res://addons/estragon` for a ZIP installation, or under
`res://node_modules/@papercraftgames/estragon/addons/estragon` for direct
Yarn. Keep `include_filter` and `exclude_filter` empty unless the application
requires additional non-resource data. The proof selected scene, generated
scripts, native resources and an imported texture, and inspected the emitted
PCK for the absence of the compiler, editor, Gogo source and source maps.

For this tested preset set the following project option before exporting.

```ini
[editor]
export/convert_text_resources_to_binary=false
```

Merge the option into the existing `[editor]` section. The verified profiles
use normal separate executable and PCK output, with the official platform
debug template matching the installed editor. The proof's Gogo asset preload
uses its imported UID. Estragon resolves the UID at compile time to the native
resource path, and Godot packages the imported payload and the project's
UID cache. Keep generated script UID sidecars and imported asset metadata
stable in the project.
[Godot text-resource export setting](https://docs.godotengine.org/en/4.7/classes/class_projectsettings.html#class-projectsettings-property-editor-export-convert-text-resources-to-binary)

## IDE adoption

An IDE can stage a user-approved preset with this explicit resource set
after the ordinary current-revision build and import. Keep the user's
existing presets and unrelated project settings under their control.
Resolve project-authored dependencies at the staged paths, retain the
matching engine and template pin, and launch and inspect the separate PCK
artifact before advertising the profile. Dynamic resource paths still need
an explicit caller selection. The recorded proof is Linux x86-64 Debug.
[IDE export scope #66](https://github.com/papercraftgames/estragon-ide/issues/66) ·
[Upstream verification](evidence/SDK_PRE_RELEASE_02.md)
