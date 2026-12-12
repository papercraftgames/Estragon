# Native Gogo editor workflow

Enable the Estragon plugin in a Godot project containing the addon. For a direct Yarn install, enable `res://node_modules/@papercraftgames/estragon/addons/estragon/editor/plugin.cfg` in `[editor_plugins] enabled=PackedStringArray(...)` in `project.godot`. Keep the addon inside `node_modules`; no copy, symlink or `.gdignore` over the package is needed. Dependency installation alone does not enable a Godot plugin. See [packaging](PACKAGING.md).

Author GDScript-first `.gogo` files and run scenes normally. Save and both main/current Play paths compile with Godot alone; normal editing needs no Node/Bun executable, external compiler or language server. `gogo.config.json` source roots are authoritative; otherwise discovery uses the documented project exclusions.

## Create a script

On **Godot 4.7**, right-click a folder in FileSystem and choose **Create New > Gogo Component (2D)…** or **Gogo Component (3D)…**. The selected folder prepopulates the native save dialog. Right-clicking empty FileSystem space offers **New Gogo Component (2D)…** and **New Gogo Component (3D)…**, starting at `res://`; root folder creation also starts there. Enter a name such as `Home` or `Home.gogo`, using the host type preselected by the action; the shared dialog also lets you switch between Node2D and Node3D. Configured source-root restrictions still apply; select a permitted destination if the project root is excluded.

**Project > Tools > New Gogo Component (2D)…** and **New Gogo Component (3D)…** open the same dialog using the current FileSystem directory. This is the **Godot 4.0.4 fallback**: its public EditorPlugin API has no FileSystem context-menu hook. The newer adapter is loaded only when the native class and registration/removal methods exist; production does not search or inject internal menus. Disable removes the owned registration and dialog; enable registers once.

Godot 4.7 uses `EditorFileDialog`; 4.0 registers that class as abstract, so a capability-checked public `FileDialog` provides the native save workflow there. New components include `extends Node2D` or `extends Node3D`, one required `Element` import and a minimal `build_view() -> Element` returning `<Node2D />` or `<Node3D />`. That description mounts one ordinary native grouping node, which draws nothing and has no configured names, sizes or viewport scales. It is not an Estragon Entry/layout scope. Add content to the function when ready; choose an Entry scope deliberately for a screen when needed. The current reconciler requires an Element root and accepts null only in child slots, so the starter returns a valid description rather than null. Completion/import assistance computes needed resource paths relative to the generated `.gd` directory and actual installed resources, including direct Yarn and relocated addons. Creation rescans and opens the authored `.gogo` with existing highlighting, completion and diagnostics. Use the scene actions below to attach the authored component to a matching native host. Cancellation writes nothing; existing files, unsuitable extensions, invalid/traversing/excluded paths and destinations outside configured source roots are rejected. The service adds `.gogo` only to extensionless names; the dialog does not silently append it to an explicit wrong extension. Godot 4.0's native overwrite warning remains, followed by Estragon's refusal to overwrite.

The dialog appends `.gogo` when no extension is supplied. It rejects another extension, existing files/directories, missing directories, unsafe/excluded paths and locations outside configured source roots. It never overwrites source; cancel writes nothing. Godot 4.0 FileDialog lacks the overwrite-warning toggle: confirming its native warning still leads to Estragon’s refusal, without modifying the existing file. Fix invalid configuration or choose an eligible directory before creating a file. The addon scans the filesystem and opens the new source in the stock Script Editor.

## Use a Gogo component in a scene (E05)

Select a local scene Node and use **Attach/Change Gogo Component…** in the Inspector. Choose the authored source, such as `res://app/Screens/Home.gogo`. Estragon saves authenticated Gogo buffers and validates the existing native build before attaching its Script. The host must match the component's native base: Node2D components need a Node2D host (or subclass), and Node3D components need Node3D. Replacing any existing script requires confirmation. Cancel, compilation failure, a changed target or an incompatible host leaves the scene untouched. Native scene Undo/Redo restores the previous Script and its stored script properties.

A child added through the Scene dock remains a native child of its authored host. Use `{get_children()}` inside that host's GGX to [borrow the existing scene children into a chosen layout slot](SCENE_CHILDREN.md). This keeps the same instances, parents/owners/paths and native scene editing/UndoRedo; `<Settings />` instead constructs a new managed source component. Plain Sprite2D children keep native positioning unless deliberately authored under a bounded adapter. There is no new placeholder tag or implicit `children` property.

The Inspector shows the full **Gogo source** path and **Open Gogo Source** opens the original authored file. The ordinary native Script property remains available and refers to generated GDScript. That native Script reference plus the existing compiler source map is the durable association; no extra metadata or helper Nodes are added to scene Nodes. Save/reopen retains native ownership, ordinary children and transforms. Keep source maps with generated output; restore a deleted source or attach its replacement before Play. Both Play paths reject missing/excluded component sources as well as invalid/unsaved builds, rather than running orphan generated code. The scene gate checks the live edited tree and native PackedScene/dependency metadata for other open/main scenes, including inherited and instanced scenes.

To create a child instead, use Godot's **Add Child Node / Create New Node** dialog and search for **Home (Gogo Component)**. Successful builds register eligible project-authored native Node components through public `EditorPlugin.add_custom_type` on both tested engines. Duplicate filenames include their source directory. Non-Node models, abstract scripts where supported and required-constructor scripts are excluded; discovery never constructs authored Nodes. Native bases must be constructible. The ordinary native creation dialog inserts an owned Node with the generated Script already attached.

**Add Gogo Child…** in the Inspector provides a source-oriented alternative and supports choosing a different native dimension from its parent. **Project > Tools > Attach/Change Gogo Component…** and **Add Gogo Component…** provide the same supported picker for the single selected local Node on both engines. These actions use native scene UndoRedo and ownership, without replacing the SceneTree dock or ordinary Attach Script picker. Remote Nodes and descendants owned by another scene are not edited through these actions.

The registry follows successful existing builds and source filesystem updates; failed builds remove registrations. Editing an authenticated Gogo buffer immediately suspends its native creation entry until a saved successful build. Background disk builds do not re-register dirty buffers. Native Create Node refreshes its list when reopened; an already-open native dialog is not patched or privately refreshed. The source-oriented picker always saves and revalidates again before applying. Move/delete removes the old registry entry and does not silently retarget saved scenes; restore or reattach to repair. Disabling the addon removes its controls, dialogs and registrations while native Scripts and pending scene undo remain usable; re-enable/restart reconstructs the registry.

Run `tools/check-editor-ux.ts --scenes` with approved Linux engines and a new absolute output directory for focused stock-editor attachment, native creation, replacement/undo, source lifecycle, restart, direct-Yarn and rendered Play evidence. The small existing direct/relocated/standard template probes remain included. This profile does not run the unrelated #123 reproduction or full editor/release regression. See [E05 evidence](evidence/E05_SCENE_COMPONENTS.md) for exact results and limits.

## Highlighting and completion

Authenticated Gogo tabs use theme colors for GDScript keywords/types, annotations, functions, numbers, strings/comments and symbols, plus GGX tags, attributes and embedded expressions. A tolerant line cache carries multiline string/comment/tag/expression state, rescanning the changed suffix. Incomplete code remains editable without a successful compile. Quoted markup and `<` comparisons remain code/string contexts. Undo, redo and buffer replacement invalidate the cache. GGX owns complete token spans, including quote openers, tag endings and expression-closing delimiters. Native GDScript sees a column-preserving masked preview; GGX overlays remove interior native color changes and return runs in increasing column order for native drawing. The existing native GDScript highlighter remains authoritative where instantiable (4.7); the existing theme-aware fallback covers 4.0.4. Colors come from actual editor preferences. [Exact boundaries, rendered themes and edit/format/restart proof](evidence/GOGO01_HIGHLIGHTING.md).

Use Godot's completion shortcut (**Ctrl+Space** in the default Linux keymap) or type a member dot, tag opener, annotation or identifier. Suggestions appear in the native CodeEdit popup; native selection, insertion and undo/redo apply. Coverage includes keywords, annotations, declarations, known native/global classes, imported constructible Node aliases, closing tags, writable native/lexical attributes and signals, `key`, typed `value` where exposed by the component, `self` and explicitly typed members, including inside GGX expressions. Closing-tag candidates include `/` because native CodeEdit treats it as part of the replacement word. Comments, strings and plain markup text do not request code suggestions.

Completion reads ClassDB and lexical declarations/imports; it never instantiates authored scripts. It refreshes for buffer, import/filesystem, source-path and scene-context changes. This is bounded static assistance, not GDScript language-server parity: unknown receivers, arbitrary return-type inference, dynamic collections and complex nested scopes have no promised member inference. Native built-in value types do not expose ClassDB member metadata; their names use native Variant IDs and the compiler’s existing compatible type-name map. Unknown information must not invent members. Ordinary `.gd` tabs retain their native services.

## Diagnostics, save and Play

After a short idle, lightweight native parser/bindable analysis marks authored source lines with a dedicated **!** gutter. The Gogo bottom panel labels this **syntax-only typing feedback**, separate from verified build/semantic validation. Click a panel diagnostic or gutter marker to navigate to its authored `.gogo` line/column; UTF-16 compiler columns are converted to Godot Unicode caret columns. Repair clears the markers. No debugger breakpoints or unrelated editor marks are changed. Godot 4.0's public API does not expose arbitrary language-service squiggles on a stock CodeEdit, so the visible line gutter is the supported presentation.

The plugin saves current Gogo buffers before both Play paths even with native autosave disabled. Unsavable files, syntax/type/handler failures block stale execution and retain authored diagnostic messages. Staged multi-file publication validates actual-path semantics, generated code/maps and dependent resources, refreshes existing Scripts in place and restores bytes/maps/timestamps/cache identity on failure. Repair recovers normal Play. Stable UIDs and no-op output identity are preserved. F04 uses one description compiler for all GGX; retired Node-returning view declarations are rejected. See [cutover](F04_CUTOVER.md).

## Native API boundaries and lifecycle

The public ScriptEditor API on 4.0 has no TextFile-opening entry point. Creation/navigation therefore use a bounded bridge: FileSystemDock selects an exact full path, then the selected public Tree/ItemList emits its native activation signal. No private editor method, guessed basename or menu injection is used. This bridge is version-bounded to Godot 4.0–4.7, with fresh evidence only on the two approved engines; unknown newer versions select the file without pretending to open it. The preexisting owner-accepted hidden never-associated tab limitation [#44](https://github.com/papercraftgames/Estragon/issues/44) remains: reveal and activate that tab to authenticate it. No fix/PASS claim is made for that case.

Godot 4.0 clones highlighters without constructor arguments; authentication explicitly restores their EditorSettings reference so theme changes work there too.

Disable removes the tool action/dialogs, completion handlers and owned gutters, restoring each CodeEdit's prior completion settings. Multiple visible/previously associated Gogo tabs and project restart are covered by focused editor tests. The text-file extension preference is global and persists after disabling; preserve existing values and never erase user preferences.

Native GGX builds at startup before scene restoration. Isolated preflight is unavailable on 4.0.4; mandatory actual-path validation and rollback remain. Builds publish validated generated source for Play. During local debug Play, [Gogo Live View](#gogo-live-view) applies supported saved edits to the running game. Debugger remapping remains future work. Persistent native scenes use [stock Godot tools](#edit-02--native-scenes-after-prototype-retirement).

## Focused verification

`tools/check-editor-ux.ts` packs exact tracked addon bytes, installs with Yarn directly into a fresh isolated project and drives the real stock editor/menu/dialog/CodeEdit and main/current child games. It checks completion insertion/undo/redo, highlighting, diagnostics, ordinary `.gd` isolation, plugin lifecycle/restart, rejected creation and failed-Play identity preservation. Two additional template-only path probes cover ordinary `addons/estragon` and a nonstandard location; these are not repeated editor certification suites. Package bytes/UIDs must remain unchanged.

The opt-in **Focused Gogo editor UX** workflow runs Linux 4.7 development checks or bounded 4.0.4/4.7 acceptance by explicit PR label. It does not expand routine CI or the seven-stage release gate. Software OpenGL/Xvfb supplies the editor display; Mesa software Vulkan satisfies stock 4.7's startup RenderingDevice capability probe even under OpenGL. Native errors fail the run; only expected failed-build callbacks and the exact native save-error message inside marked unsavable-source negative cases are accepted. Exact results, screenshots, source/engine hashes and manual-interactive smoke status belong to [#115](https://github.com/papercraftgames/Estragon/issues/115)/its sole PR. Physical keypress tests are not required. Tests use isolated settings and never enable the addon or change preferences in this checkout. See [testing](TESTING.md) and [CI budget](CI_PERFORMANCE.md).

## E03: discover components and accept imports

In a blank Gogo screen, type `extends Node2D` and `func build_view() -> Element:`, then request completion after `<Ent`, `<VB` or `<Te`. The popup identifies the installed **Entry2D**, **VBox** and **Text — EstragonText (native widget)** resources. Accepting a framework candidate inserts its explicit `const … = preload(…)`; an unbound `Element` return annotation receives the composition import too. The original source is not saved during completion. Save/Play still performs the existing authoritative semantic transaction.

The installed catalog contains `Text`, `Rect`, `Button`, `VBox`, `HBox`, `Entry2D`, `Entry3D`, and `Element` as a code type. Entries/widgets are suggested for the known host dimension; explicit custom Node preloads and real Godot Nodes remain supported. Resource/model types are never GGX tags. **Button is source-selected**: deliberate Estragon completion inserts `const Button = preload(...)`; without it, Button remains Godot Button. Add Missing Imports never inserts this import merely because a native Button tag exists. These friendly aliases are source declarations, not compiler/runtime remapping. The popup shows canonical identity/origin, reuses a manually declared alias for the same resource, and chooses a stable canonical/suffixed name on collision without replacing authored declarations. Ctrl-click/symbol lookup on an imported alias opens its actual resource path.

Paths are calculated with the compiler's existing Source/Build helpers from the actual generated `.gd` directory to the installed Script resource. No addon, node_modules or project root is assumed. Listing, filtering, requesting or cancelling a popup inserts nothing. Acceptance synchronously groups token replacement and imports with public TextEdit complex operations; native undo/redo restores the edit and caret. Single selected prefixes are supported. The adapter handles one caret; multi-caret confirmation is conservatively cancelled instead of applying a plan in unrelated contexts. It does not perform general native GDScript snippet/auto-brace synthesis. All popup navigation and confirmation gestures use Godot's normal key bindings and mouse handling.

The documented `CodeEdit._confirm_code_completion` virtual is implemented by a tiny tool script attached only to otherwise scriptless, authenticated Gogo CodeEdits. An existing third-party CodeEdit script is preserved; import-bearing suggestions are suppressed there. **Project > Tools > Add Missing Gogo Imports** is an explicit, undoable repair for unbound catalog tags and an `Element` annotation, including already typed code. It never guesses imports for arbitrary unknown names or replaces a collision. It is also the safe alternative when another editor plugin owns acceptance. Disabling/closing removes owned callbacks, hints, lookup behavior and adapter script; `.gd` editing remains native and unchanged.

Resource completion is restricted to string arguments of `preload`/`load` and script `extends` contexts. It lists existing project resources using ResourceLoader-recognized extensions and existing directories; relative paths resolve from the emitted output directory. User/absolute external paths and hidden entries are excluded. Symlink detection uses the public DirAccess capability where available; 4.0 lacks it, so only resource-namespace containment and hidden-path checks can be asserted there. Ordinary strings/comments do not receive resources or tags. Directory listing is bounded to the current segment, not a project-wide scan per keystroke.

## Native reuse and verified API boundaries

The integration does **not delegate Gogo buffers to Godot's GDScript completion analyzer**. The public CodeEdit popup and acceptance virtual are presentation/editing APIs. ScriptLanguageExtension's `_complete_code` is an extension-author protocol, not a callable service for the builtin GDScript language. The bound API inventory is recorded in the focused run artifacts; no private analyzer method, external compiler or LSP is called. [Public CodeEdit API](https://docs.godotengine.org/en/4.0/classes/class_codeedit.html), [public Script metadata](https://docs.godotengine.org/en/4.0/classes/class_script.html), [upstream ScriptLanguage API](https://github.com/godotengine/godot/blob/4.7/core/object/script_language.cpp).

| Capability | Official 4.0.4 | Pinned 4.7.0 | Gogo behavior |
| --- | --- | --- | --- |
| CodeEdit popup, keyboard/mouse selection and public acceptance virtual | Supported | Supported | Synchronous explicit imports and one undo group; no delayed text mutation |
| Builtin GDScript completion analyzer as a public callable service | Unavailable | Unavailable | Bounded lexical/ClassDB/live-source adapter; no native analyzer parity claim |
| GDScript-specific native syntax highlighter | Not publicly constructible | Publicly constructible | 4.7 uses the documented GDScriptSyntaxHighlighter on a same-column text carrier; GGX is masked/overlaid. 4.0 retains the tolerant shared-lexer fallback |
| Native class/property/method/signal metadata and builtin type names | Supported | Supported | ClassDB supplies engine metadata; the existing compiler map names native Variant IDs on both engines; native callable signatures use CodeEdit's public hint API |
| Already-cached Script property/method metadata | Supported | Supported | Read text-identical already-held Scripts (and public cached-reference API where present); unsaved Gogo declarations take precedence; no authored `new`, reload or load |
| GDScript builtin value-method/global-function analyzer introspection | Not exposed as a service | Not exposed as a service | No invented String/collection inference or full free-function catalog |
| Existing resource/path metadata | Supported | Supported | ResourceLoader extensions and bounded safe directory listing, not arbitrary string completion |
| Removing a native inner class during keep-state reload preserves dependency identity | Native failure reproduced | Identity preserved in the same probe | Separate engine limitation [#123](https://github.com/papercraftgames/Estragon/issues/123); no cache repair or arbitrary class-removal hot-reload guarantee |

The [native GDScript highlighter](https://github.com/godotengine/godot/blob/4.7/modules/gdscript/doc_classes/GDScriptSyntaxHighlighter.xml) is capability-checked through public ClassDB APIs, so 4.0 never references an unavailable constructor (its runtime class exists but is not publicly constructible). It sees code with GGX spans masked while retaining code-point columns/newlines, then the shared context adapter overlays tags, attributes, GGX comments and `@bindable`. A text carrier is not compiled, saved or added to an authored scene. It is freed with the highlighter. Normal native GDScript theme rules apply where the native backend exists; the fallback uses EditorSettings colors.

Live Gogo buffers, including other authenticated tabs, provide imports, typed declarations and signals even before a successful build. Saved/cached native script metadata is reused only when its source text matches: 4.0 borrows already-held ScriptEditor/catalog references, and engines exposing ResourceLoader.get_cached_ref can borrow that reference too. Completion never calls ResourceLoader.load for authored code, initializes user Nodes or runs user constructors. ClassDB signatures provide useful native call hints; arbitrary expression return inference, complex nested-scope analysis, inherited new-field running-app initialization and complete GDScript language-server parity remain outside this bounded adapter. Cache invalidation covers edits, source path/import/filesystem and scene changes; reopen and addon reload rebuild catalog/model state.

A measured stock 4.7 gutter issue affects short tabs: `TextEdit::Text::remove_gutter` checks the gutter index against text-line count. Estragon inserts its named gutter at index zero (also a supported 4.0 operation), so removal stays valid for empty/single-line buffers without clearing undo, padding source or suppressing errors. [Upstream implementation](https://github.com/godotengine/godot/blob/4.7/scene/gui/text_edit.cpp#L581). The accepted #44 hidden never-associated-tab boundary remains unchanged.

Focused E03 evidence extends the existing editor-UX runner: a direct Yarn blank first screen, real popup acceptance/imports/undo, keyboard selection, aliases/collisions, live typed sources, resource paths, API inventories, actual attached main/current game execution and a rendered text frame. Standard/nonstandard locations receive only bounded import-path compile/load probes. Exact source/engine hashes, errors, timing, captures and manual-interactive status are on [#121](https://github.com/papercraftgames/Estragon/issues/121)/its sole PR. Routine CI and the P04 release workflow are separate and unchanged.

A separate native-only reproduction removes a nested GDScript class, then loads another consumer of its still-live Script dependency. On 4.0.4, reload returns OK but the original dependency loses its resource path and a different Script is loaded; the same probe preserves identity on 4.7. This also affected a development fixture that replaced a generated UI template with code-only model source. The live-metadata fixture now begins with a code-only model; the independent failing native reproduction remains recorded in `native-class-removal.json`. This is a **known failure**, not a passing identity guarantee or an E03 cache workaround. [#123](https://github.com/papercraftgames/Estragon/issues/123) records exact evidence, the removed first-publication experiment and the inferred upstream cache mechanism. Production build/publication validation remains unchanged.

## E04 focused verification

Run `tools/check-editor-ux.ts --creation` with the normal approved `--engine` and new absolute `--output` arguments. This scoped mode retains native creation/menu input, completion/highlighting/diagnostics, ordinary `.gd`, rendered main/current Play, lifecycle/restart and direct-Yarn/template-location audits. The default full editor regression profile remains available; E04 skips its deliberate unsavable-file-as-directory scenarios and the unrelated #123 probe. Local Docker/Xvfb/Openbox verification was owner-approved. See [historical E04 evidence](evidence/E04_CREATION.md) and [current #132 starter-stub evidence](evidence/E04_STARTER_STUBS.md) for exact commands, engine/package hashes, native logs, captures and limits. The focused creation mode verifies exact nonrendering 2D/3D starters and their one-native-leaf main/current Play before explicitly authoring test UI; it also checks the two dimension-specific actions. Routine CI and publication certification are unchanged.

## E07 — project Gogo tag discovery and imports

Type `<Sett` to see **Settings — Gogo Component**, including the authored source path and native base (Node2D/Node3D/other Node). Newly saved sources are indexed without requiring generated output or E05 Create Node registration. Deliberate native CodeEdit acceptance inserts the tag plus a source-visible alias preload when needed, in one undo/redo operation. It preserves existing declarations and never imports on a cancelled popup. Duplicate source names are separate path-qualified choices; selecting one explicitly chooses that resource. Colliding bare native/global suggestions are not offered as if they would compile unambiguously.

**Project > Tools > Add Missing Gogo Imports** now includes unique project tags alongside installed Estragon aliases. It does not guess between duplicates or replace an authored declaration. Symbol lookup opens a project tag's original `.gogo`, including after explicit completion import. Manual `<Settings />` compiles on save and both Play paths without either popup acceptance or the repair action; source-visible imports are optional disambiguation, not a prerequisite for runtime behavior.

Discovery caches filesystem/source-root state and overlays authenticated Gogo buffers. Typing does not scan project directories or load/construct authored Scripts; ordinary Script inheritance uses the same lexical metadata walk. Structural suggestions remain bounded assistance: the saved-source native build is the semantic authority. Source edits, filesystem changes, addon reload and restart refresh the index. Deleted sources cannot remain available through orphan generated output. Ordinary `.gd` editor services remain native.

A property or signal query on an explicit Script or native alias uses the
selected type and its inheritance chain. A generated preload path resolves to
the authored `.gogo` even before the Script exists, and live source overrides
take precedence over disk. Bare names still check for project name collisions.
Tag suggestions and missing imports can request discovery as needed.
[Cold completion replay](EDITOR_PERFORMANCE.md#resolved-ggx-completion)

Project components share native property/signal checks, generated output/maps/UIDs and transactional dependency validation. See [naming, explicit aliases, UID imports and layout boundaries](GOGO_LANGUAGE.md#project-component-tags-e07). L03 [#137](https://github.com/papercraftgames/Estragon/issues/137) now bridges a registered Gogo host’s managed participant root into parent layout; ordinary native Nodes and independent Entries retain their boundaries. Minimal templates remain neutral. See [current layout contract](NODE_UI.md#l03--nested-gogo-views-in-parent-layout); E07 evidence retains its historical boundary result.

Focused verification: `tools/check-editor-ux.ts --components` with the approved Linux `--engine` arguments and a fresh absolute `--output`. It runs cold source/compiler/runtime checks, a direct-Yarn stock editor with actual completion/import/cancel/undo, source navigation, unsaved dependency main/current Play and invalid rollback, source/live-buffer/global-class/lifecycle/restart checks, and small source/import-only standard/relocated probes. `--components --probe-only` is the local development source/runtime subset. It is not full73 or release certification; routine CI and publication gates remain unchanged. Exact evidence and public API limits are on [#135](https://github.com/papercraftgames/Estragon/issues/135)/its sole PR.

## E09 — authored source and generated Script inspection

**Edit `.gogo`; inspect generated `.gd`.** Attaching a Gogo component still uses a real native Script. Clicking its Script in the Inspector, selecting it in the Script list, or following a debugger line can therefore show the compiled GDScript. Estragon keeps that native inspection available rather than redirecting debugger navigation. The existing Inspector **Open Gogo Source** action remains available.

A verified compiled tab is read-only and displays a **Generated: Settings.gogo** menu in the editor toolbar while the Script workspace is visible. Open that menu for the read-only explanation and **Open Gogo Source**, which opens the exact authored file. Gogo and ordinary GDScript tabs remain editable; an arbitrary `generated/` directory is not sufficient to trigger protection. Authentication reuses the E05 source-map/output identity, requires an existing Gogo source and verifies compiled content. New v1 maps carry `generatedHash`; older v1 maps can be authenticated by deterministic emission of their recorded source and diagnostic identity. Broken or unrelated maps cannot authorize protection or synchronization.

If an already-open generated buffer contains edits when protection starts, Estragon writes and independently verifies the exact buffer bytes in `user://estragon/generated-edits/` **before** restoring compiled content or marking it saved. Recovery filenames distinguish the physical project location, output path and revision. The toolbar visibly changes to **Generated · edit recovered**; its **View Recovered Edit** action opens a selectable, read-only copy and shows the absolute recovery path. Copy intended changes into the Gogo source. Previous recovered versions remain in that directory across plugin reload and editor restart; they are never automatically applied or deleted. If preservation fails, the original buffer remains intact, **Recovery failed!** is visible, and Estragon blocks build/Play until recovery can succeed. It never treats an unpreserved edit as saved.

Successful builds synchronize protected views through public TextEdit line operations, retaining caret/scroll and existing native gutters rather than wholesale buffer assignment. Source buffers, source-map diagnostics, native Script identity/UIDs and transactional failed-build rollback remain authoritative. Native debugger line navigation and breakpoint inspection remain available; relocating breakpoints after changes to generated code remains Godot's responsibility. No private ScriptEditor menus or debugger internals are rewritten.

A previously verified tab retains an inspect-only status if its source/map disappears, with nonexistent source navigation disabled. On first opening a Script whose map claims a missing Gogo source, an unverified missing-source notice is informational; it does not lock or rewrite that tab. Repair/rebuild restores the verified association. Disabling the addon removes its menu/viewer/signals and restores each CodeEdit's original editability; generated edits made while the addon is disabled are preserved when it is enabled again. No persistent editability preference is changed.

Run `tools/check-editor-ux.ts --generated` with the approved Linux engines and a fresh absolute output directory for the focused E09 direct-Yarn editor/restart workflow and bounded installed-location probes. `ESTRAGON_EDITOR_VERBOSE=1` adds native editor verbosity for local diagnostics. See #139/its sole PR for exact source/engine evidence, captures, development failures and limits; routine CI and release controls are unchanged.

Verified implementation/evidence: [E09 generated-editor acceptance](evidence/E09_GENERATED_EDITORS.md), including native source/recovery menu and bounded recovery-view captures on both approved engines.
## E10 — statically typed method-return chains

Gogo completion resolves the declared return type of native calls: `get_tree().qu` offers SceneTree's `quit`, `queue_delete` and any other matching native members rather than treating get_tree as a variable. Accepting `quit` inserts `quit()` in the existing CodeEdit popup, with one-operation undo/redo and caret restoration; an already present `(` is retained. `get_tree().quit(` shows the native signature using the same receiver resolver. `SceneTree.quit()` is the exit API; no SceneTree.exit() is invented.

Supported bounded chains include `self.get_tree().`, `get_viewport().`, conservative Node returns from `get_node("Path").`, typed properties/arguments/locals, native returned properties and further method calls, grouping, nested opaque arguments and multiline balanced calls. Explicit typed source-method returns and recognized imported/native/global Script classes use lexical declaration metadata and current authenticated unsaved buffers. Arguments are not evaluated. No authored Script is loaded/reloaded/instantiated, no getter is invoked, and no live SceneTree is consulted for a more specific get_node type.

The postfix parser consumes the existing cached lexical tokens, bounded to 16 lines/4096 characters/256 tokens and 24 recursive steps. Source declarations are indexed on buffer changes; repeated requests reuse their index and ClassDB member cache. Function-local typed names do not leak into other functions or earlier declaration positions. Comments and ordinary string contents suppress code suggestions; GGX tags/properties keep their existing completion and code inside attribute expressions uses the same chain resolver.

Unknown/Variant/void/dynamic returns, unsupported indexing/operators/casts, unresolved qualified types, over-budget chains and malformed chains produce no speculative members. Call hints follow a statically resolved callable. Actual-path native build remains the semantic authority for overloads, argument values and unfinished syntax.

Focused verification: `tools/check-editor-ux.ts --chains` with only official Linux4.0.4/pinned4.7.0 and a fresh absolute output directory. This runs source chain probes, real direct-Yarn native CodeEdit acceptance/hints/undo/navigation, compiled actual button->quit main/current Play and restart, ordinary `.gd`/GGX preservation and bounded standard/relocated source/import probes. Exact source/engine/package evidence, screenshots and limits are recorded in E10 #141/its sole PR. No runtime/compiler/layout or routine CI/release changes.

Identifiable signal/Callable GGX attributes keep member functions as references rather than inserting invocation parentheses. Exact final E10 commands, source/engine/package hashes, native popup/game captures and limits: [method-chain evidence](evidence/E10_METHOD_CHAINS.md).

### Inferred receiver completion

An ordinary initializer such as `var box_material := StandardMaterial3D.new()`
supplies the receiver type at `box_material.`, including inherited native
properties, methods and signals. An explicit annotation takes precedence.
Local and class declarations can use constructor calls on constructible native
classes or known Script aliases, authoritative method returns, and earlier
references whose type is known. Untyped `=` declarations can supply a type
when the declaration index sees no reassignment. A text Resource preload can
supply the native type of a valid constant without loading the resource.

The shared API uses the current authored text, lexical declaration order and
block visibility. It resolves dependencies against the caller's current
source snapshot or editor overlay, and caches initializer results for that
revision. It reads only the referenced Script or Resource metadata. It leaves
ambiguous expressions and dynamic writes unknown, and uses ClassDB to check
native constructor availability. It never executes an initializer, authored
Script or method. Native build still checks constant-expression rules, argument
types and unsupported expression shapes.

### Native build diagnostics

ClassDB sometimes reports a comma-separated Inspector Resource choice list in
the property class field. GGX emits one typed parameter for that property,
using the native setter's type where available and the common ClassDB ancestor
on Godot 4.0. For example, `MeshInstance3D.material_override` passes a single
`Material` argument, preserving the original Resource and typed validation.

On engines with native Logger capture, a typed GGX argument error identifies
the authored property or expression and uses the native expected and actual
types. A generated factory arity inconsistency is identified as an internal
compiler error and points at the owning GGX expression. The structured
`source_diagnostics` entry retains its existing fields and can also carry
`native` with the raw message, generated path and line. Godot 4.0 still rejects
invalid generated GDScript at its actual path and prints the engine diagnostic.
Its Build report uses an explicit location-unavailable fallback for native
errors that the SDK cannot capture. Frontend errors retain their authored ranges.

## E11 — native negative gutter-index output

Godot4.7 can report `TextEdit::set_line_gutter_item_color: p_gutter = -1` when idle validation reaches a hidden, never-activated native Script tab whose cached line-number gutter has not been initialized. The exact failure reproduces without Estragon or any button; the four gutters in that repro belong to the native Script editor. It is tracked by [Godot#124489](https://github.com/godotengine/godot/issues/124489), with proposed upstream [#124551](https://github.com/godotengine/godot/pull/124551) still unmerged when investigated. This is distinct from the earlier short-buffer gutter-removal issue and accepted#44.

After restoring a script layout, select each restored native Script tab once before Save All or Play. Normal tab activation initializes Godot's own indexes; the subsequent equivalent edit/idle validation is clean in the focused proof. Clearing Output alone does not initialize them. This mitigation preserves native diagnostics, line numbers, breakpoints, source navigation and preferences. Estragon does not force-activate hidden tabs, rewrite private indexes or disable gutters to hide errors. [E11 evidence, exact limits and two-engine results](evidence/E11_GUTTER_INDEX.md). The owner's macOS report is retained; fresh proof uses only official Linux4.0.4/pinned4.7.0. No production addon patch or engine upgrade is claimed.

## Format Gogo / Auto Indent

Use **Project → Tools → Format Gogo / Auto Indent**, or **Cmd+I / Ctrl+I** while an authored `.gogo` CodeEdit has focus. The command indents the whole unsaved buffer using its configured tabs/spaces, with one native Undo/Redo operation and retained selection, carets and scroll. It does not save or edit generated scripts/maps. Repeating is a no-op. Ambiguous/malformed structure is refused with a diagnostic. Literal contents and layout matrix row boundaries are preserved. See [the formatter contract and bounds](GOGO_FORMATTING.md); this supported Tools action is separate from Godot's GDScript-only Auto Indent menu.

### Layout presets and component auto-imports

Tag/property assistance understands visible layout presets, but presets are not reusable preload aliases. Selecting an Estragon or project component imports that actual Script, reusing only a genuine lexical alias that is unshadowed at the caret. Visible preset names remain occupied: a preset named Box therefore leaves the actual Box candidate a distinct noncolliding alias. Ordinary preset tag/property completion, native Button versus explicit Estragon Button choice, relative generated-directory paths, cancel behavior and one-step tag+import undo remain unchanged.

**Add Missing Gogo Imports** repairs unbound component uses independently of any earlier completion request on the buffer. It leaves layout declarations and visible preset uses intact. The action never renames user presets or performs background source rewriting. Regression proof for #237 extends the existing EL02 frontend/native CodeEdit fixtures and E03 probe in the installed direct-Yarn two-engine `tools/check-layouts.ts --editor` acceptance.

### Paired GGX tag names

In an active authored Gogo editor, typing, deleting, replacing or pasting a component name updates its structurally matched partner in either direction. An empty intermediate name retains its original pair without emptying the partner. Deliberate completion uses the final component/import alias and puts both names and any import in one native undo operation. Contiguous typing forms one rename group; undo/redo never mirrors another edit. A paired closing name also offers explicit component/import choices.

Only the two name spans change. Nested identical tags, layout declarations, multiline headers and expression islands use the shared tolerant lexer; valid names use the compiler's name reader. Self-closing tags, missing/preexisting mismatched pairs, structural changes and ambiguous multicaret edits receive normal native editing. Caret movement, completion requests/cancellation, diagnostics, formatting, programmatic text replacement, save and Play do not synchronize names. Ordinary `.gd` tabs are unaffected. Compiler mismatch diagnostics remain authoritative.

The existing authenticated editor service owns pairing and native undo state. Its context-menu slot wraps and calls the CodeEdit's original native operation synchronously, restores that exact connection on detach, and releases all owned state on close/disable/reload. No project-wide symbol rename, missing-tag synthesis or compiler/runtime semantics change is involved. Focused installed-addon proof uses the existing EL02/E03 acceptance on the two approved Linux engines.

## CORE-03 — named native components

Literal GGX IDs declare typed instance members, published from actual retained Nodes after successful own reconciliation. Positional/key identity is independent; repeated declarations select the last current normalized occurrence. Every effective Gogo view provides the native zero-argument `render_complete` signal. Native id properties use ordinary spreads. See [the exact declaration, ownership, lifecycle, collision and editor contract](COMPONENT_IDS.md) and [runnable gallery](../examples/core_reactivity/Named.tscn). Live issue #243 and its sole PR record review/verification status; owner merge only.

## EDIT-PERF — revision-aware interactive work

Caret/selection/scroll changes reuse lexical state; semantic declarations/Script reads/layout results are cached within an exact source/dependency revision. Warm tab switches do not schedule builds. Actual edits coalesce on the existing timer; hidden syntax work waits for activation, while explicit completion and save/Play use current source. See [work policy, profiling and measured limitations](EDITOR_PERFORMANCE.md). These caches never authorize stale Play or replace native transaction validation.

Background filesystem checks now compare saved source/dependency/configuration and compiler-expected artifact content before invalidating or building. Unchanged application focus return preserves caches; explicit save/Play always validates. See [EDIT-PERF-02](EDITOR_PERFORMANCE.md#edit-perf-02--background-content-checks) for static-dependency scope, transaction and diagnostic rules, real focus proof and platform limits.

Native format actions now reuse exact structural results/tokens and apply one line patch per changed row. No-op formatting retains history and dirty state; changed actions coalesce through one logical revision. Necessary saved changes still compile/maps/validate; only equivalent lexical dependency discovery is cached. [Formatter/refocus work contract and measured limits](EDITOR_PERFORMANCE.md#edit-perf-03--native-formatting-and-post-format-refocus).

## Shared Script identity when removing GGX

Generated GGX factories refer lexically to a private Element preload on the root Script. The private name includes the source-name hash to preserve native inheritance. This avoids Godot4.0.4 evicting shared Element from its Script cache when a removed inner factory owns the preload. A sibling document can remove every GGX expression/import without invalidating unchanged Counter or addon re-enable. Explicit return-alias validation and mandatory transactional actual-path save/Play validation remain unchanged. See [EDITOR-247 native controls, regressions and limits](evidence/EDITOR247_ELEMENT_IDENTITY.md).

## Gogo Live View

The editor uses the shared [Live View SDK](LIVE_VIEW_SDK.md). Trusted local
debug tools can use the same planner and receiver in a standalone workflow.

Start local debug Play using **Run Project** or **Run Current Scene**, then
save a supported edit in the `.gogo` tab. The Gogo panel reports connection,
applied revisions, rejected builds and edits that require restarting Play.
The changed view appears in the actual Game workspace or game window.
For a quick check, run the Counter, click **+**, and save a change to the
literal `Title` text or `font_size` in `Counter.gogo`. The counter value
stays in the same running process.

Live View is enabled by default for ordinary local Play. **Project > Tools >
Toggle Gogo Live View** opts out for this project on this editor. Turning it
back on takes effect on the next Play. While paired, Estragon temporarily
pauses Godot’s **Synchronize Script Changes** and restores its previous
state when Play stops or the addon is disabled. Changing that stock menu
item deliberately ends the pairing. A killed editor can leave the stock
toggle paused. Remote debug, multi-instance pairing beyond the first local
session, and exported games are outside the Live View workflow.

Live View refreshes GGX inside a compatible named top-level render method. A body can
change text, property values and geometry, including percent lengths. Use
the usual GGX text bodies, attributes, spreads, keyed children and Gogo
expressions. Named layout preset defaults can refresh while their generated
layout structure and instance contract stay compatible. An imported Gogo
view has its own boundary. A direct-path two-way binding can move to another
compatible observable field. Computed expressions run on subsequent model
changes through the same dependency collection as the initial view.

The Gogo panel names the boundary or dependency that needs a restart. Play
again after changing application fields, ordinary method bodies, render
entry points, imports or preset interfaces. The detached native compiler
also rejects unsupported receiver operations such as `super` and ambiguous
lexical names. Repair a failed build or preflight and save again. Independent
compatible changes can apply while another boundary requires a restart.
Explicit keys retain compatible native instances. A removed key or changed
node type uses the usual native lifecycle.

Removing an explicit shared paint attribute restores the native value from
before the attribute took ownership, provided the widget still holds the last
authored value. A supplying spread still provides its value. Imperative paint
changes survive omission, and layout and binding fields keep their own rules.

If a screen's launch Script is absent from the running game's resource
cache, Live View defers that screen and proceeds with eligible independent
changes. Its first ordinary load can use the latest validated files on disk.
A Script loaded from a newer disk version needs a Play restart before Live
View can refresh it against a new launch contract. Reverting its source on
disk does not replace the already loaded Script. A paused debugger receives
the latest queued compatible revision on continuation.

Estragon checks saved Gogo bytes when associating a tab, processing observed
source changes and preparing Play. A clean stale buffer refreshes from disk.
If the Gogo build guard detects unsaved edits against changed disk bytes, it
preserves both versions and blocks the build. Godot handles Save, Save All
and its optional save-before-running step, which precedes the addon build.
The addon has no cancellable hook for those native writes. Godot can miss
an external write with an unchanged timestamp. After an external edit to a
dirty tab, copy your unsaved text aside, reopen the disk version and merge
your edits before Save or Play.

Saved GDScript and range maps still publish transactionally. The local
debugger carries accepted revision identifiers and digests for compiler
artifacts in the project's hidden cache. No loaded application Script is
replaced. Both approved engines use the same native compiler and retained
composition path.
[Architecture decision](DECISIONS.md#adr-0033--gogo-live-preview-uses-the-running-game) · [Verified edit classes, timings and limits](evidence/HOT01_REFRESH_BOUNDARIES.md)

### Warm save compilation

The editor can reuse a consumer's generated GDScript and source map for an
imported component's single-line GGX text or supported quoted presentation
or geometry edit. Reuse requires the current source and artifact witness
and an import read that depends only on component metadata, data shape or
return signatures. Declarations, IDs, presets, unclassified edges and
project or native dependency changes can trigger additional compilation.

Within a compilation, lowering shares the original authored lexical scope.
Live View also reuses emitted tokens for eligible method fingerprints.
Fingerprints still account for diagnostic masking, method boundaries and
lambda indentation. The compatibility contract uses its separately masked
source. [Large-file measurements and equivalence proof](evidence/HOT01_FOCUSED_PERFORMANCE.md#large-file-analysis-reuse-on-the-merged-performance-baseline).

The editor still validates all native output paths before publication.
Ordinary Play always performs full compilation and actual-path validation.
Runtime compatibility and debugger delivery continue to depend on the
accepted compiled revision. See [paired latency, CPU and validation evidence](evidence/HOT01_FOCUSED_PERFORMANCE.md).

## EDIT-02 — Native scenes after prototype retirement

[Issue #208](https://github.com/papercraftgames/Estragon/issues/208) retires the
scene-owned visual-authoring prototype. Godot's stock 2D editor handles picking.
Create Node lists the native global classes Godot indexes for that dialog and
eligible project-authored Gogo components. Some installed Scripts with
relative inheritance can be missing from the native index's Node results.
Their canonical classes and explicit imports remain usable in code.

Existing PackedScenes retain their native nodes, ownership, and authored
Inspector properties. Native Estragon layout still arranges participating
nodes under an entry. A parent can reassign a participating child's
transform, so author persistent placement through its layout position or edge
properties where applicable. See [position authority](ABSOLUTE_POSITIONING.md).

Use **Project > Tools > Attach/Change Gogo Component…** or **Add Gogo
Component…** for authored Gogo Scripts. Generated Scripts remain read-only in
the Script Editor. During Play, Gogo creates the transient nodes declared in
GGX and can place persistent authored children through explicit
`{get_children()}` [borrowing](SCENE_CHILDREN.md), which preserves their native
parent, owner and identity.

The [code-first live preview decision](DECISIONS.md#adr-0033--gogo-live-preview-uses-the-running-game) supersedes the visual editor proposal recorded in ADR-0032. See the [historical prototype](evidence/EDIT02_NATIVE_AUTHORING.md) and
[follow-up](evidence/EDIT02_NATIVE_USABILITY.md) evidence.
