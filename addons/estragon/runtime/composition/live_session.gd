extends RefCounted
## Explicit, opt-in entry for a local debug game's chosen transport adapter.
const Protocol = preload("live_protocol.gd")
const Composition = preload("state.tres")

static func capabilities() -> Dictionary:
	return Protocol.capabilities()

static func connect_local(token: String, acknowledge: Callable, drawn: Callable = Callable()) -> bool:
	return Composition.live_view.start_local(Composition, token, acknowledge, drawn)

static func receive(token: String, revision: int, modules: Dictionary, removed: Array) -> bool:
	return Composition.live_view.receive(token, revision, modules, removed)

static func stop(token: String) -> bool:
	return Composition.live_view.stop_session(token)
