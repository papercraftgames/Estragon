extends SceneTree
const Session = preload("res://addons/estragon/runtime/composition/live_session.gd")
const Protocol = preload("res://addons/estragon/runtime/composition/live_protocol.gd")
const Mailbox = preload("mailbox.gd")
const SOURCES = "res://addons/estragon/runtime/composition/source_provenance.gd"
var mail := Mailbox.new()
var token := OS.get_environment(Protocol.LOCAL_ENV).get_slice(":", 0)
var counter: Node
var connected := false
var sources: Script

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if FileAccess.file_exists(SOURCES):
		sources = load(SOURCES)
		sources.enable()
	var wrong := Session.connect_local("wrong", acknowledge)
	connected = Session.connect_local(token, acknowledge, drawn)
	var duplicate := Session.connect_local(token, acknowledge)
	root.title = "HOT-02 Standalone Counter"
	root.show()
	DisplayServer.window_set_title(root.title)
	root.size = Vector2i(640, 385)
	counter = load("res://app/generated/Counter.gd").new()
	root.add_child(counter)
	await process_frame
	await process_frame
	mail.json("game-ready.json", {"connected": connected, "wrong": wrong, "duplicate": duplicate,
		"debugger": EngineDebugger.is_active(), "capabilities": Session.capabilities()})
	while true:
		var command := mail.command("game-command")
		match command:
			"apply":
				mail.json("game-reply.json", {"queued": deliver(mail.read("packet"))})
			"invalid":
				var received := []
				for packet in mail.read("invalid"):
					received.append(deliver(packet))
				mail.json("game-reply.json", {"queued": received})
			"observe":
				var ui := counter.get_node("UI")
				var title := ui.get_node("Panel/Title")
				var button := ui.get_node("Panel/Actions/Increment")
				mail.json("game-reply.json", {"pid": OS.get_process_id(), "counter": counter.get_instance_id(),
					"title_id": title.get_instance_id(), "button": button.get_instance_id(), "text": title.text,
					"count": counter.get("count")})
			"source":
				var button := counter.get_node("UI/Panel/Actions/Increment")
				mail.json("game-reply.json", sources.lookup(button) if sources!=null else {"status":"unavailable"})
			"arm-commit-fault":
				# An imperative duplicate of the next declarative listener causes
				# a real native connect error only during the commit phase.
				var button := counter.get_node("UI/Panel/Actions/Increment")
				mail.json("game-reply.json", {"armed": button.connect("pressed", Callable(counter, "reset_count")) == OK})
			"stop":
				var wrong_stop := Session.stop("wrong")
				var stopped := Session.stop(token)
				mail.json("game-reply.json", {"wrong": wrong_stop, "stopped": stopped,
					"again": Session.stop(token), "reconnected": Session.connect_local(token, acknowledge)})
			"quit":
				quit()
				return
		await create_timer(0.02).timeout

func deliver(packet: Array) -> bool:
	return Session.receive(packet[0], packet[1], packet[2], packet[3])

func acknowledge(key: String, revision: int, result: Dictionary) -> void:
	mail.write("ack", [key, revision, result])
	mail.json("ack.json", {"revision": revision, "result": result})

func drawn(_key: String, revision: int, elapsed: int) -> void:
	mail.json("shown.json", {"revision": revision, "elapsed_usec": elapsed})
