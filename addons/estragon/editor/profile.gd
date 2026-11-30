@tool
extends Resource
## Explicit opt-in editor evidence. Disabled: no clocks, samples or logging.
var enabled := false
var counts: Dictionary = {}
var timings: Dictionary = {}
var maxima: Dictionary = {}
const SAMPLE_LIMIT := 4096
func is_enabled() -> bool:
	return enabled
func set_enabled(value: bool) -> void:
	enabled = value
func reset() -> void:
	counts.clear()
	timings.clear()
	maxima.clear()
func add(key: String, amount: int = 1) -> void:
	counts[key] = int(counts.get(key,0))+amount
func elapsed(key: String, start: int) -> void:
	var duration := Time.get_ticks_usec()-start
	add(key)
	maxima[key] = maxi(maxima.get(key,0),duration)
	if not timings.has(key): timings[key] = []
	if timings[key].size()<SAMPLE_LIMIT: timings[key].append(duration)
func snapshot() -> Dictionary:
	return {"counts":counts.duplicate(),"timings_us":timings.duplicate(true),"max_us":maxima.duplicate(),"sample_limit":SAMPLE_LIMIT}
