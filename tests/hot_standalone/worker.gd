extends SceneTree
const Workspace = preload("res://addons/estragon/development/live_workspace.gd")
const Protocol = preload("res://addons/estragon/runtime/composition/live_protocol.gd")
const Mailbox = preload("mailbox.gd")
var workspace := Workspace.new()
var mail := Mailbox.new()
var token := OS.get_environment(Protocol.LOCAL_ENV).get_slice(":", 0)
var report: Dictionary
var packet: Array

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var baseline := workspace.build()
	if not workspace.open(baseline, token):
		printerr("Fixture worker could not open a validated baseline: ", baseline.get("diagnostics"))
		quit(1)
		return
	mail.json("worker-ready.json", {"pid": OS.get_process_id(), "capabilities": Workspace.capabilities(), "outputs": baseline.outputs})
	while true:
		var command := mail.command("worker-command")
		if command == "stop":
			workspace.close()
			mail.json("worker-reply.json", {"closed": true})
			quit()
			return
		if not command.is_empty():
			mail.json("worker-reply.json", execute(command))
		await create_timer(0.02).timeout

func execute(command: String) -> Dictionary:
	match command:
		"build":
			report = workspace.build()
			var accepted := workspace.offer(report)
			var planned := stage()
			return {"ok": report.ok, "accepted": accepted, "planned": planned,
				"revision": workspace.serial(), "status": workspace.status, "outcome": workspace.outcome, "diagnostics": report.diagnostics}
		"next":
			return {"planned": stage(), "outcome": workspace.outcome}
		"ack":
			var ack: Array = mail.read("ack")
			var accepted := workspace.acknowledge(ack[0], ack[1], ack[2])
			return {"accepted": accepted, "status": workspace.status, "outcome": workspace.outcome, "result": workspace.last_result}
		"bad-ack":
			var ack: Array = mail.read("ack")
			return {"stale": workspace.acknowledge(ack[0], ack[1] - 1, ack[2]),
				"wrong_token": workspace.acknowledge("wrong", ack[1], ack[2]), "in_flight": workspace.in_flight()}
		"stale-report":
			return {"accepted": workspace.offer(report)}
		"mismatched-report":
			var other := workspace.build()
			other.live_project = "/different-project"
			return {"accepted": workspace.offer(other)}
		"unoffered-build":
			report = workspace.build()
			return {"ok": report.ok}
		"offer":
			return {"accepted": workspace.offer(report)}
		"invalid-packets":
			var module: String = packet[2].keys()[0]
			var family: String = packet[2][module].methods.keys()[0]
			var malformed: Dictionary = packet[2].duplicate(true)
			malformed[module].methods[family] = "_live_unknown"
			mail.write("invalid", [
				["wrong", packet[1], packet[2], packet[3]],
				[packet[0], packet[1], {"../generated/Counter.gd": packet[2][module]}, []],
				[packet[0], packet[1], malformed, []],
				[packet[0], packet[1], {}, ["app/Counter.gogo::unknown"]]])
			return {"ready": true}
		"tamper", "missing":
			var module: String = packet[2].keys()[0]
			var path := Protocol.artifact(token, packet[1], module)
			if command == "missing":
				return {"changed": DirAccess.remove_absolute(path) == OK}
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_string("extends RefCounted\n")
			return {"changed": true}
	return {"unknown": command}

func stage() -> bool:
	var next := workspace.next_revision()
	if next.is_empty():
		return false
	packet = next
	mail.write("packet", packet)
	return true
