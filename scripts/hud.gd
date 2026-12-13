class_name Hud
extends CanvasLayer
## An on-screen status line and a bottom tool bar.

## Emitted when the Fly/Stop button is pressed. `mode` is a FlightController.Mode.
signal fly_toggled(enabled: bool, mode: int)
## Emitted when the Look Back button is toggled (Realistic flight only).
signal look_back_toggled(enabled: bool)
## Emitted when the Names choice changes; `mode` is a StarLabels.Mode.
signal names_mode_changed(mode: int)
## Emitted when the Constellations toggle changes.
signal constellations_toggled(visible: bool)
## Emitted when the Sol toggle (Sol's geodesic sphere) changes.
signal sol_shape_toggled(visible: bool)
## Emitted while the brightness slider moves; 1 is normal.
signal brightness_changed(value: float)

var _status_label := Label.new()
var _fly_button := Button.new()
var _mode_picker := OptionButton.new()
var _look_back_button := Button.new()
var _names_picker := OptionButton.new()
var _constellations_button := Button.new()
var _sol_button := Button.new()
var _brightness_slider := HSlider.new()


func _ready() -> void:
	_build_text()
	_build_tool_bar()


## Shows saved choices on the controls without emitting their change signals.
func apply_settings(names_mode: int, constellations_on: bool, sol_shape_on: bool, brightness: float) -> void:
	_names_picker.select(_names_picker.get_item_index(names_mode))
	_constellations_button.set_pressed_no_signal(constellations_on)
	_sol_button.set_pressed_no_signal(sol_shape_on)
	_brightness_slider.set_value_no_signal(brightness)


## Sets the status line.
func show_status(status: String) -> void:
	_status_label.text = status


func _build_text() -> void:
	_status_label.position = Vector2(12.0, 8.0)
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.7))
	add_child(_status_label)


func _build_tool_bar() -> void:
	var bar := PanelContainer.new()
	var bar_background := StyleBoxFlat.new()
	bar_background.bg_color = Color(0.5, 0.5, 0.5)  # Medium gray.
	bar.add_theme_stylebox_override("panel", bar_background)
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

	_fly_button.text = "Fly"
	_fly_button.toggle_mode = true
	_fly_button.focus_mode = Control.FOCUS_NONE
	_fly_button.toggled.connect(_on_fly_toggled)
	row.add_child(_fly_button)

	_mode_picker.add_item("Realistic", FlightController.Mode.REALISTIC)
	_mode_picker.add_item("SF", FlightController.Mode.SF)
	_mode_picker.select(_mode_picker.get_item_index(FlightController.Mode.SF))
	_mode_picker.focus_mode = Control.FOCUS_NONE
	row.add_child(_mode_picker)

	_look_back_button.text = "Look Back"
	_look_back_button.toggle_mode = true
	_look_back_button.disabled = true  # Only available during a Realistic flight.
	_look_back_button.focus_mode = Control.FOCUS_NONE
	_look_back_button.toggled.connect(look_back_toggled.emit)
	row.add_child(_look_back_button)
	row.add_child(VSeparator.new())

	_names_picker.add_item("All Names", StarLabels.Mode.ALL)
	_names_picker.add_item("100 Brightest", StarLabels.Mode.BRIGHTEST)
	_names_picker.add_item("No Names", StarLabels.Mode.NONE)
	_names_picker.focus_mode = Control.FOCUS_NONE
	_names_picker.item_selected.connect(
		func(index: int) -> void: names_mode_changed.emit(_names_picker.get_item_id(index)))
	row.add_child(_names_picker)
	_add_overlay_toggle(row, _constellations_button, "Constellations", constellations_toggled)
	_add_overlay_toggle(row, _sol_button, "Sol", sol_shape_toggled)
	row.add_child(VSeparator.new())

	var brightness_label := Label.new()
	brightness_label.text = "Brightness"
	row.add_child(brightness_label)
	_brightness_slider.min_value = 0.0
	_brightness_slider.max_value = 2.0
	_brightness_slider.step = 0.05
	_brightness_slider.value = 1.0
	_brightness_slider.custom_minimum_size.x = 160.0
	_brightness_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_brightness_slider.focus_mode = Control.FOCUS_NONE
	_brightness_slider.value_changed.connect(brightness_changed.emit)
	row.add_child(_brightness_slider)
	add_child(bar)


## Adds a toggle button that starts on and reports each change through `changed`.
func _add_overlay_toggle(row: HBoxContainer, button: Button, title: String, changed: Signal) -> void:
	button.text = title
	button.toggle_mode = true
	button.button_pressed = true
	button.focus_mode = Control.FOCUS_NONE
	button.toggled.connect(changed.emit)
	row.add_child(button)


## Resets the Fly button and unlocks the mode picker once a flight has come to rest.
func show_flight_finished() -> void:
	_fly_button.set_pressed_no_signal(false)
	_fly_button.text = "Fly"
	_mode_picker.disabled = false
	_look_back_button.set_pressed_no_signal(false)
	_look_back_button.disabled = true


func _on_fly_toggled(flying: bool) -> void:
	_fly_button.text = "Stop" if flying else "Fly"
	_mode_picker.disabled = true  # Stays locked until the flight has fully stopped.
	_look_back_button.disabled = not flying or _mode_picker.get_selected_id() != FlightController.Mode.REALISTIC
	fly_toggled.emit(flying, _mode_picker.get_selected_id())
