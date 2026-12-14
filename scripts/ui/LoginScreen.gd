extends Control

var email_input: LineEdit
var password_input: LineEdit
var status_label: Label
var login_button: Button
var signup_button: Button
var _auth_request_id := -1
var _auth_action := ""
var _game_starting := false

func _ready() -> void:
    _build_ui()
    SupabaseClient.request_completed.connect(_on_request_completed)
    SupabaseClient.authentication_changed.connect(_on_authentication_changed)
    SupabaseClient.configuration_error.connect(_on_configuration_error)
    if SupabaseClient.is_authenticated():
        _on_authentication_changed(SupabaseClient.current_user)
        _continue_to_game.call_deferred()
    if DisplayServer.get_name() != "headless":
        email_input.call_deferred("grab_focus")

func _build_ui() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var background := ColorRect.new()
    background.color = Color("#10251e")
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(background)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(center)

    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(420, 0)
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color("#1b4332")
    panel_style.set_corner_radius_all(14)
    panel.add_theme_stylebox_override("panel", panel_style)
    center.add_child(panel)

    var margin := MarginContainer.new()
    margin.add_theme_constant_override("margin_left", 30)
    margin.add_theme_constant_override("margin_top", 28)
    margin.add_theme_constant_override("margin_right", 30)
    margin.add_theme_constant_override("margin_bottom", 28)
    panel.add_child(margin)

    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 14)
    margin.add_child(layout)

    var title := Label.new()
    title.text = "Vakantie-Slingshot"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 30)
    title.add_theme_color_override("font_color", Color("#f4f1de"))
    layout.add_child(title)

    var subtitle := Label.new()
    subtitle.text = "Log in of maak een account om te spelen."
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_color_override("font_color", Color("#d8e2dc"))
    layout.add_child(subtitle)

    email_input = LineEdit.new()
    email_input.placeholder_text = "E-mailadres"
    email_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    layout.add_child(email_input)

    password_input = LineEdit.new()
    password_input.placeholder_text = "Wachtwoord"
    password_input.secret = true
    password_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    password_input.text_submitted.connect(_on_password_submitted)
    layout.add_child(password_input)

    login_button = Button.new()
    login_button.text = "Inloggen"
    login_button.pressed.connect(_on_login_pressed)
    layout.add_child(login_button)

    signup_button = Button.new()
    signup_button.text = "Account maken"
    signup_button.pressed.connect(_on_signup_pressed)
    layout.add_child(signup_button)

    status_label = Label.new()
    status_label.text = ""
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status_label.add_theme_color_override("font_color", Color("#f4f1de"))
    layout.add_child(status_label)

func _on_login_pressed() -> void:
    _start_auth_request(false)

func _on_signup_pressed() -> void:
    _start_auth_request(true)

func _on_password_submitted(_text: String) -> void:
    _start_auth_request(false)

func _start_auth_request(create_account: bool) -> void:
    var email := email_input.text.strip_edges()
    var password := password_input.text
    if email.is_empty() or password.is_empty():
        _show_status("Vul je e-mailadres en wachtwoord in.", true)
        return
    if not SupabaseClient.is_configured():
        _show_status("Supabase is nog niet geconfigureerd in project.godot.", true)
        return

    _set_busy(true)
    _auth_action = "signup" if create_account else "login"
    _show_status("Account wordt aangemaakt…" if create_account else "Je wordt ingelogd…")
    _auth_request_id = SupabaseClient.sign_up(email, password) if create_account else SupabaseClient.sign_in(email, password)
    if _auth_request_id < 0:
        _set_busy(false)

func _on_request_completed(request_id: int, result: int, response_code: int, _headers: PackedStringArray, data: Variant) -> void:
    if request_id != _auth_request_id:
        return
    _auth_request_id = -1
    _set_busy(false)
    if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
        _show_status(_response_message(data), true)
        return
    if SupabaseClient.is_authenticated():
        var email := str(SupabaseClient.current_user.get("email", email_input.text.strip_edges()))
        var message := "Account aangemaakt en ingelogd als %s." if _auth_action == "signup" else "Succesvol ingelogd als %s."
        _show_status(message % email)
        password_input.clear()
        _continue_to_game.call_deferred()
    elif _auth_action == "signup":
        _show_status("Account aangemaakt. Je kunt nu inloggen.")
    else:
        _show_status("Er is geen actieve sessie ontvangen.", true)

func _on_authentication_changed(user: Dictionary) -> void:
    if user.is_empty():
        return
    var email := str(user.get("email", ""))
    _show_status("Ingelogd als %s." % email)
    _continue_to_game.call_deferred()

func _on_configuration_error(message: String) -> void:
    _set_busy(false)
    _show_status(message, true)

func _response_message(data: Variant) -> String:
    if data is Dictionary:
        for field in ["msg", "message", "error_description", "error"]:
            if data.has(field) and not str(data[field]).is_empty():
                return str(data[field])
    return "Aanvraag mislukt. Controleer de verbinding en probeer opnieuw."

func _show_status(message: String, is_error: bool = false) -> void:
    status_label.text = message
    status_label.add_theme_color_override("font_color", Color("#ffb4a2") if is_error else Color("#f4f1de"))

func _set_busy(busy: bool) -> void:
    login_button.disabled = busy
    signup_button.disabled = busy
    email_input.editable = not busy
    password_input.editable = not busy

func _continue_to_game() -> void:
    if _game_starting or not SupabaseClient.is_authenticated():
        return
    _game_starting = true
    var error := get_tree().change_scene_to_file("res://main.tscn")
    if error != OK:
        _game_starting = false
        push_error("Kon de game-scene niet openen: %s" % error_string(error))
