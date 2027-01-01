extends Node

## 72-Hour survival countdown clock with day/night zombie aggression multipliers.

signal hour_changed(hour_index: int, is_night: bool)
signal day_night_changed(is_night: bool)
signal countdown_expired()

const TOTAL_HOURS: float = 72.0
const START_HOUR_OF_DAY: float = 6.0
const NIGHT_START_HOUR: int = 19
const NIGHT_END_HOUR: int = 6

var elapsed_hours: float = 0.0
var time_scale_hours_per_sec: float = 1.0 / 60.0
var expired: bool = false
var _last_hour_index: int = -1
var _last_is_night: bool = false

func reset_clock() -> void:
	elapsed_hours = 0.0
	expired = false
	_last_hour_index = int(floorf(elapsed_hours))
	_last_is_night = is_night()

func advance_hours(hours: float) -> void:
	if expired or hours <= 0.0:
		return
	elapsed_hours = minf(TOTAL_HOURS, elapsed_hours + hours)
	var current_hour_idx: int = int(floorf(elapsed_hours))
	var now_night: bool = is_night()
	if now_night != _last_is_night:
		_last_is_night = now_night
		day_night_changed.emit(now_night)
	if current_hour_idx != _last_hour_index:
		_last_hour_index = current_hour_idx
		hour_changed.emit(current_hour_idx, now_night)
	if elapsed_hours >= TOTAL_HOURS and not expired:
		expired = true
		countdown_expired.emit()

func step(delta: float) -> void:
	advance_hours(delta * time_scale_hours_per_sec)

func get_hours_remaining() -> float:
	return maxf(0.0, TOTAL_HOURS - elapsed_hours)

func get_current_day() -> int:
	return int(floorf((START_HOUR_OF_DAY + elapsed_hours) / 24.0)) + 1

func get_hour_of_day() -> int:
	return int(floorf(START_HOUR_OF_DAY + elapsed_hours)) % 24

func is_night() -> bool:
	var h: int = get_hour_of_day()
	return h >= NIGHT_START_HOUR or h < NIGHT_END_HOUR

func get_aggression_profile() -> Dictionary:
	if is_night():
		return {
			"phase": "NIGHT",
			"speed_mult": 1.55,
			"damage_mult": 1.50,
			"aggro_radius_mult": 1.45,
			"spawn_rate_mult": 1.75,
		}
	return {
		"phase": "DAY",
		"speed_mult": 1.0,
		"damage_mult": 1.0,
		"aggro_radius_mult": 1.0,
		"spawn_rate_mult": 1.0,
	}

func get_formatted_time() -> String:
	var total_mins: int = int(roundf((START_HOUR_OF_DAY + elapsed_hours) * 60.0))
	var day: int = (total_mins / (24 * 60)) + 1
	var rem_mins: int = total_mins % (24 * 60)
	var hh: int = rem_mins / 60
	var mm: int = rem_mins % 60
	return "DAY %d | %02d:%02d | %.1fh LEFT" % [day, hh, mm, get_hours_remaining()]
