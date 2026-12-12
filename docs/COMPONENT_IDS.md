# Named native components — CORE-03

A literal GGX `id` declares a typed observable instance member in the Gogo class that authors the expression. It refers to the actual retained native Node after that component successfully composes. Import component types normally; IDs do not change component resolution or require a wrapper.

```gogo
func build_view() -> Element:
    return <Input id="search_input" value={self.query} />

func _ready() -> void:
    render_complete.connect(initialize_controls)

func initialize_controls() -> void:
    if self.search_input != null:
        self.search_input.get_focus_control().grab_focus()
```

The compiler hoists `search_input` with the actual resolved Input Script type, initially null. Reconciliation owns the non-exported slot. Native methods, properties and signals remain usable. The [Named components gallery](../examples/core_reactivity/Named.tscn) demonstrates native input focus, two-way String editing, conditional removal and repeated keyed buttons.

## Pass a native target directly to another component

```gogo
func build_view() -> Element:
    return <Node3D>
        <MeshInstance3D id="cube" mesh={BoxMesh.new()} />
        <Anim target={self.cube} />
    </Node3D>
```

`Anim` is an ordinary Gogo node. The example declares `@bindable var target: Node3D = null` and starts or stops its native tween when that property changes. Either authored order works. The first description sees null. The first successful commit publishes the actual mesh and queues the interested render through the existing scheduler. The follow-up updates the same mounted `Anim` instance. [Open the animation example](../examples/core_reactivity/AnimatedTarget.tscn).

Reads through `self.cube`, the unqualified `cube`, or a typed receiver in a tracked render observe reference identity. Movement or property edits on the same Node leave that ID dependency clean. Ordinary helpers still cache their explicit evaluated arguments. Pass the ID to a helper as an argument when it needs the current reference. [CORE-01 caching rules](CORE01_REACTIVITY.md).

The compiler also declares a native typed signal, `cube_changed(previous: MeshInstance3D, value: MeshInstance3D)`. Both arguments may be null. The signal fires on changes to the selected native identity, independently of `render_complete`. IDs are reconciliation-owned references and are excluded from exports, typed data and implicit two-way bindings.

## Declarations and ownership

Use a nonempty quoted identifier (`id="search_input"`), including supported Unicode identifiers and underscores. Expressions, numeric/empty/invalid names, shorthand and native reserved names reject at the authored declaration. Two different declaration sites in one class must have different IDs. The ID name and its generated `<id>_changed` name must be distinct from existing and inherited fields, constants, imports, methods, signals, class-level presets and other generated names. Static/inner-class contexts and layout defaults cannot declare instance IDs. `_GOGO_COMPONENT_IDS*` is private compiler metadata, not an authored namespace.

Declarations are collected across instance methods, locals, closures and helpers, including functions not executed. Forward uses are typed. The same declaration site can execute repeatedly and its descriptions can be cached or reused. Evaluating or discarding a description does not allocate a Node or assign any ID member. A class with no active occurrence keeps null in that field.

IDs belong to the lexical declaring instance, including inherited instance methods invoked on a derived host. The owner's own successful reconciliation publishes them. An ID-bearing description created by another instance rejects before native edits when mounted by a foreign host; an ID-free description continues to cross ordinary component boundaries. A parent's ID on a nested Gogo component refers to that child host. The child's internal IDs belong to the child and are published by its independent computation.

## Repeated IDs and lifetime

One declaration in a helper or map can mount several native instances. The member selects the last currently mounted occurrence in normalized depth-first authored order, parent before children, after Array flattening and null holes. Keys retain sibling identity; IDs do not participate in matching. Reordering retained keyed instances updates the winner even without allocations. Removing the winner selects the last remaining live occurrence; removing every occurrence clears the field.

Compatible rerenders retain the actual instance. An allowed identity replacement publishes the new typed instance. A rejected desired tree, invalid native property or foreign ownership leaves the previous committed tree and fields unchanged and emits no completion. After reconciliation has applied authored properties, handlers, bindings and child order and updated projection and layout registration, it writes all current ID slots before emitting any ID change signal. An ordinary replacement reports a single old-to-new transition. Unchanged selections emit nothing, even on successful commits. If the previous Node has already been destroyed, the signal supplies null for that argument.

Native tree exits synchronously clear or repair the selected slot. Notifications from an external exit are delivered after the native exit and coalesced to the final selection, including when an ancestor takes multiple occurrences out of the tree. Suspend or disposal clears inactive fields, and successful reentry republishes its live selections. A managed replacement detaches the previous target during commit and lets Godot free it after deferred work so the already evaluated description can safely hand off. Signal arguments carry native references without extending their lifetime. PackedScene stores the authored host, not transient managed nodes or live ID pointers. There is no per-frame validity poll, native-name lookup, ref container or node metadata. Imperative methods/properties are supported; IDs do not transfer ownership of managed structure or authorize destroying/reparenting it behind reconciliation.

## `render_complete`

Every Gogo component with an effective `build_view()` gets a zero-argument native `render_complete` signal, including components without IDs. Derived Gogo components inherit the signal. A conflicting authored declaration or incompatible inherited member rejects with a source diagnostic.

The signal fires exactly once after each successful actual own reconciliation, after ID change notifications and including initial mount and retained commits with unchanged IDs. All current own ID members and native properties/order/bindings are ready when handlers run. A connection made in normal `_ready()` observes first completion because composition remains queued from native READY. Availability in `_init()`, `_enter_tree()`, `_ready()` itself or child native ready callbacks during an unfinished commit is not promised.

Handlers may inspect/use the committed native instances and change bindable application state. Changes use the existing coalesced follow-up and bounded feedback guard; handlers that invalidate themselves indefinitely remain unsupported. Description cache evaluation alone, idle frames, failed validation, suspension and teardown emit nothing. This is not a GPU-frame, settled-layout/scroll/animation or whole-application barrier. Descendant Gogo components complete independently and provide their own signal.

## A native property named `id`

Explicit `id="my_node"` always declares a member, even if the target has a real native property named id. To set that property, use an ordinary spread:

```gogo
<SomeNativeNode id="my_node" {...{"id": "Some Value"}} />
```

Both values are independently validated regardless of attribute order. Spreads cannot declare or replace component IDs. The native value uses its normal type, snapshot/order, ownership and removal/reset semantics; a missing/read-only/incompatible property gets the ordinary native property diagnostic. A signal named id is not a property escape. No `native:id`, new equality form or type-dependent interpretation is used.

Attribute completion shows **id — Declare component variable**. A target with a writable native id additionally offers **id (native property via spread)**, inserting the spread with an editable native value placeholder and one undo/redo operation. The visible labels and hints explain the collision immediately; requesting a popup does not edit source. Invalid explicit IDs include the concrete spread escape in diagnostics.

The existing source-only editor index provides unqualified/self-qualified typed ID members, native method/property/signal suggestions, authored declaration lookup for both the ID and its change signal, declaration diagnostics and `render_complete` before save/build. It reads lexical source and public type metadata without executing authored code or constructing dummy Nodes. Ordinary completion/import/preset selection and paired-tag editing retain their existing behavior and bounds. Actual-path native compilation remains semantic authority.

Native endpoint focus acquired before layout settles is validated by the existing event-driven focus registry after the native transition. Endpoints do not synchronously release/reacquire from inside `focus_entered`; that can recurse in Godot. This preserves clipped/disabled eligibility checks and allows the initial completion example without a user-deferred callback or an added layout/frame barrier.

Generated ID storage is not a writable declarative native attribute target, even when a component member is literally named `id`. Ordinary spread validation protects that storage; an authored native Script's real writable `id` property remains available. Source completion uses the same Unicode identifier characters as declarations.

An immediate `grab_focus()` is subject to normal native visibility and layout eligibility. In a pending geometry transition, the existing focus registry can release that early request; `render_complete` does not turn into a layout barrier. The gallery initializes a native Control tooltip in its first completion handler and attempts focus, then verifies later focus actions after geometry settles. Applications needing settled geometry can use the existing native layout notifications; no deferral is needed merely to obtain committed ID members.

## Generated output and Live View

Rebuild Gogo output to enable observation. Older generated scripts in a mixed tree retain their plain typed slots and existing selection rules. Their slots lack the generated observation getter and change signal contract. Live View uses the existing generated shell compatibility check for ID declarations and their signals. Changes to that shell require a normal build and restart. Rejected Live View preflight leaves committed IDs and notifications untouched.
