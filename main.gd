extends Control

var status_text := "Klik/tik op het scherm om invoer te testen."

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    queue_redraw()

func _draw() -> void:
    var viewport_size := get_viewport_rect().size
    draw_rect(Rect2(Vector2.ZERO, viewport_size), Color("#10251e"))
    draw_rect(Rect2(Vector2(24, 24), viewport_size - Vector2(48, 48)), Color("#1b4332"), false, 3.0)

    var font := ThemeDB.fallback_font
    var title := "Vakantie-Slingshot"
    var title_size := 42
    var title_width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
    draw_string(font, Vector2((viewport_size.x - title_width) / 2.0, viewport_size.y * 0.43), title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, Color("#f4f1de"))

    var subtitle := "Godot 4  |  GDScript  |  Webexport-proef"
    var subtitle_size := 22
    var subtitle_width := font.get_string_size(subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, subtitle_size).x
    draw_string(font, Vector2((viewport_size.x - subtitle_width) / 2.0, viewport_size.y * 0.52), subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, subtitle_size, Color("#d8e2dc"))

    var status_size := 18
    var status_width := font.get_string_size(status_text, HORIZONTAL_ALIGNMENT_LEFT, -1, status_size).x
    draw_string(font, Vector2((viewport_size.x - status_width) / 2.0, viewport_size.y * 0.65), status_text, HORIZONTAL_ALIGNMENT_LEFT, -1, status_size, Color("#f4f1de"))

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed:
        status_text = "Muis/touch-invoer werkt."
        queue_redraw()
    elif event is InputEventScreenTouch and event.pressed:
        status_text = "Touch-invoer werkt."
        queue_redraw()
