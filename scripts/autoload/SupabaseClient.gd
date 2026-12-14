extends Node

signal request_completed(request_id: int, result: int, response_code: int, response_headers: PackedStringArray, data: Variant)
signal authentication_changed(user: Dictionary)
signal configuration_error(message: String)

const SESSION_PATH := "user://supabase_session.cfg"

@export var supabase_url: String = ""
@export var publishable_key: String = ""

var access_token: String = ""
var refresh_token: String = ""
var current_user: Dictionary = {}
var token_expires_at: int = 0

var _next_request_id: int = 1
var _pending_requests: Dictionary = {}

func _ready() -> void:
    if supabase_url.is_empty():
        supabase_url = str(ProjectSettings.get_setting("supabase/url", ""))
    if publishable_key.is_empty():
        publishable_key = str(ProjectSettings.get_setting("supabase/publishable_key", ProjectSettings.get_setting("supabase/anon_key", "")))
    authentication_changed.connect(_on_authentication_changed)
    _load_session()

func configure(project_url: String, public_api_key: String) -> void:
    supabase_url = project_url.strip_edges().trim_suffix("/")
    publishable_key = public_api_key.strip_edges()

func is_configured() -> bool:
    return not supabase_url.is_empty() and not publishable_key.is_empty()

func is_authenticated() -> bool:
    return not access_token.is_empty()

func sign_up(email: String, password: String) -> int:
    return _auth_request("signup", {"email": email.strip_edges(), "password": password}, "auth")

func sign_in(email: String, password: String) -> int:
    return _auth_request("token?grant_type=password", {"email": email.strip_edges(), "password": password}, "auth")

func refresh_session() -> int:
    if refresh_token.is_empty():
        configuration_error.emit("Er is geen refresh-token opgeslagen.")
        return -1
    return _auth_request("token?grant_type=refresh_token", {"refresh_token": refresh_token}, "auth")

func sign_out() -> int:
    if access_token.is_empty():
        _clear_session()
        return -1
    return _send_request("/auth/v1/logout", HTTPClient.METHOD_POST, {}, "sign_out", true)

func fetch_active_level(active_date: String) -> int:
    if active_date.is_empty():
        configuration_error.emit("Geef de actieve datum op als YYYY-MM-DD.")
        return -1
    var endpoint := "/rest/v1/daily_levels?active_date=eq.%s&select=*&limit=1" % active_date.uri_encode()
    return _send_request(endpoint, HTTPClient.METHOD_GET, {}, "", true)

func fetch_own_profile() -> int:
    if current_user.is_empty() or str(current_user.get("id", "")).is_empty():
        configuration_error.emit("Log eerst in om het profiel op te halen.")
        return -1
    var user_id := str(current_user["id"])
    return _send_request("/rest/v1/profiles?id=eq.%s&select=*" % user_id.uri_encode(), HTTPClient.METHOD_GET, {}, "profile", true)

func fetch_own_rewards() -> int:
    if current_user.is_empty() or str(current_user.get("id", "")).is_empty():
        configuration_error.emit("Log eerst in om beloningen op te halen.")
        return -1
    var user_id := str(current_user["id"])
    var endpoint := "/rest/v1/rewards?user_id=eq.%s&select=*&order=final_expires_at.asc" % user_id.uri_encode()
    return _send_request(endpoint, HTTPClient.METHOD_GET, {}, "", true)

func submit_score(level_id: String, gifts_destroyed: int, started_at: String, use_powerup: bool = false) -> int:
    var parameters := {
        "p_level_id": level_id,
        "p_gifts_destroyed": gifts_destroyed,
        "p_started_at": started_at,
        "p_use_powerup": use_powerup,
    }
    return _send_request("/rest/v1/rpc/submit_score", HTTPClient.METHOD_POST, parameters, "score", true)

func _auth_request(path: String, payload: Dictionary, action: String) -> int:
    return _send_request("/auth/v1/%s" % path, HTTPClient.METHOD_POST, payload, action, false)

func _send_request(endpoint: String, method: int, payload: Dictionary, action: String, use_access_token: bool) -> int:
    if not is_configured():
        configuration_error.emit("Vul supabase/url en supabase/publishable_key in project.godot in.")
        return -1

    var request_id := _next_request_id
    _next_request_id += 1

    var http := HTTPRequest.new()
    http.timeout = 30.0
    add_child(http)
    http.request_completed.connect(_on_http_request_completed.bind(request_id), CONNECT_ONE_SHOT)
    _pending_requests[request_id] = {"http": http, "action": action}

    var headers := PackedStringArray([
        "apikey: %s" % publishable_key,
        "Accept: application/json",
        "Content-Type: application/json",
    ])
    if use_access_token and not access_token.is_empty():
        headers.append("Authorization: Bearer %s" % access_token)
    var body := "" if payload.is_empty() else JSON.stringify(payload)
    var error := http.request(supabase_url + endpoint, headers, method, body)
    if error != OK:
        _pending_requests.erase(request_id)
        http.queue_free()
        request_completed.emit(request_id, error, 0, PackedStringArray(), {"error": "HTTP request kon niet worden gestart."})
    return request_id

func _on_http_request_completed(result: int, response_code: int, response_headers: PackedStringArray, body: PackedByteArray, request_id: int) -> void:
    var pending: Dictionary = _pending_requests.get(request_id, {})
    _pending_requests.erase(request_id)
    var data: Variant = {}
    var body_text := body.get_string_from_utf8()
    if not body_text.is_empty():
        var parsed: Variant = JSON.parse_string(body_text)
        data = parsed if parsed != null else {"raw": body_text}

    var action := str(pending.get("action", ""))
    if result == HTTPRequest.RESULT_SUCCESS and response_code >= 200 and response_code < 300:
        if action == "auth":
            _store_auth_response(data)
        elif action == "sign_out":
            _clear_session()
        elif action == "profile":
            _apply_profile(data)
        elif action == "score":
            GameState.complete_attempt(data)
    var http: HTTPRequest = pending.get("http")
    if is_instance_valid(http):
        http.queue_free()
    request_completed.emit(request_id, result, response_code, response_headers, data)

func _apply_profile(data: Variant) -> void:
    if data is Array and not data.is_empty() and data[0] is Dictionary:
        GameState.set_profile(data[0])

func _on_authentication_changed(user: Dictionary) -> void:
    if user.is_empty():
        GameState.clear_user()
    else:
        GameState.set_authenticated_user(user)

func _store_auth_response(data: Variant) -> void:
    if not data is Dictionary:
        return
    var new_access_token := str(data.get("access_token", ""))
    if new_access_token.is_empty():
        return
    access_token = new_access_token
    refresh_token = str(data.get("refresh_token", ""))
    current_user = data.get("user", {})
    token_expires_at = int(data.get("expires_at", Time.get_unix_time_from_system() + int(data.get("expires_in", 0))))
    _save_session()
    authentication_changed.emit(current_user.duplicate(true))

func _load_session() -> void:
    var config := ConfigFile.new()
    if config.load(SESSION_PATH) != OK:
        return
    access_token = str(config.get_value("auth", "access_token", ""))
    refresh_token = str(config.get_value("auth", "refresh_token", ""))
    current_user = config.get_value("auth", "user", {})
    token_expires_at = int(config.get_value("auth", "expires_at", 0))
    if not access_token.is_empty():
        authentication_changed.emit(current_user.duplicate(true))

func _save_session() -> void:
    var config := ConfigFile.new()
    config.set_value("auth", "access_token", access_token)
    config.set_value("auth", "refresh_token", refresh_token)
    config.set_value("auth", "user", current_user)
    config.set_value("auth", "expires_at", token_expires_at)
    var error := config.save(SESSION_PATH)
    if error != OK:
        push_warning("Supabase-sessie kon niet lokaal worden opgeslagen.")

func _clear_session() -> void:
    access_token = ""
    refresh_token = ""
    current_user = {}
    token_expires_at = 0
    _save_session()
    authentication_changed.emit({})
