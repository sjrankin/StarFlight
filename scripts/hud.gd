class_name Hud
extends CanvasLayer
## On-screen status line, fading help text and a bottom tool bar.

const HELP := """Drag: rotate    Ctrl/Cmd/Shift+drag: drag the stars    Right-drag or Q/E: roll
Wheel / pinch / +-: zoom    Arrow keys: rotate    Home or H: return to Sol"""

const HELP_VISIBLE_SECONDS := 15.0
const HELP_FADE_SECONDS := 1.5

var _status_label := Label.new()
var _help_label := Label.new()
var _help_button := Button.new()
var _fade_tween: Tween


func _ready() -> void:
	_build_text()
	_build_tool_bar()
	_help_label.text = HELP
	_help_button.set_pressed_no_signal(true)
	_fade_help_after_delay()


## Shows `status` on the top line, which stays on screen.
func show_status(status: String) -> void:
	_status_label.text = status


func _build_text() -> void:
	var column := VBoxContainer.new()
	column.position = Vector2(12.0, 8.0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for label in [_status_label, _help_label]:
		label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.7))
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(label)
	add_child(column)


func _build_tool_bar() -> void:
	var bar := PanelContainer.new()
	# Pin to the bottom edge and grow upward so the bar is as tall as its contents.
	bar.anchor_left = 0.0
	bar.anchor_right = 1.0
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	# Keep drags that start on the bar from turning the scene.
	bar.mouse_filter = Control.MOUSE_FILTER_STOP

	var row := HBoxContainer.new()
	bar.add_child(row)

	_help_button.text = "Help"
	_help_button.toggle_mode = true
	_help_button.focus_mode = Control.FOCUS_NONE  # Keep arrow keys and Q/E for the camera.
	_help_button.toggled.connect(_on_help_toggled)
	row.add_child(_help_button)
	add_child(bar)


func _on_help_toggled(showing: bool) -> void:
	_kill_fade()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_help_label, "modulate:a", 1.0 if showing else 0.0, 0.25)


## Fades the help out after it has been up for a while, and releases the Help button.
func _fade_help_after_delay() -> void:
	_kill_fade()
	_help_label.modulate.a = 1.0
	_fade_tween = create_tween()
	_fade_tween.tween_interval(HELP_VISIBLE_SECONDS)
	_fade_tween.tween_property(_help_label, "modulate:a", 0.0, HELP_FADE_SECONDS)
	_fade_tween.tween_callback(_help_button.set_pressed_no_signal.bind(false))


func _kill_fade() -> void:
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
