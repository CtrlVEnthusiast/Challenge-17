extends Node

signal user_changed(user_id: String, email: String)
signal active_level_changed(level: Dictionary)
signal attempt_started(started_at: String, requested_powerup: bool)
signal attempt_finished(attempt: Dictionary, reward: Dictionary)

var user_id: String = ""
var user_email: String = ""
var active_level_data: Dictionary = {}
var attempt_started_at: String = ""
var is_official_attempt: bool = false
var requested_powerup: bool = false
var has_retry_powerup: bool = false
var last_attempt_data: Dictionary = {}
var reward_data: Dictionary = {}

func set_authenticated_user(user: Dictionary) -> void:
    user_id = str(user.get("id", ""))
    user_email = str(user.get("email", ""))
    user_changed.emit(user_id, user_email)

func clear_user() -> void:
    user_id = ""
    user_email = ""
    has_retry_powerup = false
    user_changed.emit(user_id, user_email)

func set_active_level(level: Dictionary) -> void:
    active_level_data = level.duplicate(true)
    active_level_changed.emit(active_level_data.duplicate(true))

func set_profile(profile: Dictionary) -> void:
    has_retry_powerup = bool(profile.get("has_retry_powerup", false))

func begin_attempt(official: bool = true, use_powerup: bool = false) -> bool:
    if use_powerup and not has_retry_powerup:
        return false
    is_official_attempt = official and not use_powerup
    requested_powerup = use_powerup
    attempt_started_at = _utc_timestamp()
    last_attempt_data = {}
    reward_data = {}
    attempt_started.emit(attempt_started_at, requested_powerup)
    return true

func complete_attempt(response: Variant) -> void:
    var result: Dictionary = {}
    if response is Dictionary:
        result = response.duplicate(true)
    elif response is Array and not response.is_empty() and response[0] is Dictionary:
        result = response[0].duplicate(true)
    last_attempt_data = result
    reward_data = {}
    if result.get("reward_id", null) != null:
        reward_data = {
            "id": result.get("reward_id"),
            "personal_code": result.get("personal_code", ""),
            "instant_value": result.get("instant_value", 0),
            "standard_value": result.get("standard_value", 0),
        }
    if requested_powerup and not result.is_empty():
        has_retry_powerup = false
    attempt_finished.emit(last_attempt_data.duplicate(true), reward_data.duplicate(true))
    attempt_started_at = ""
    requested_powerup = false

func clear_level_state() -> void:
    active_level_data = {}
    attempt_started_at = ""
    is_official_attempt = false
    requested_powerup = false
    last_attempt_data = {}
    reward_data = {}

func _utc_timestamp() -> String:
    var dt := Time.get_datetime_dict_from_system(true)
    return "%04d-%02d-%02dT%02d:%02d:%02dZ" % [dt.year, dt.month, dt.day, dt.hour, dt.minute, dt.second]
