extends Control
## Responsive single-thumb mobile Virtual Joystick for Portrait 9:16 touch input.
## Compatible with mouse drag in Godot Editor via emulate_touch_from_mouse=true.

@export var max_radius: float = 82.0
@export var deadzone: float = 0.12

var _output: Vector2 = Vector2.ZERO
var _touch_index: int = -1
var _base_pos: Vector2 = Vector2.ZERO
var _knob_pos: Vector2 = Vector2.ZERO
var _active: bool = false


func get_output() -> Vector2:
	return _output


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			_touch_index = event.index
			_active = true
			_base_pos = event.position
			_knob_pos = event.position
			_output = Vector2.ZERO
			queue_redraw()
		elif not event.pressed and event.index == _touch_index:
			_reset_stick()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		var delta_vec: Vector2 = event.position - _base_pos
		if delta_vec.length() > max_radius:
			delta_vec = delta_vec.normalized() * max_radius
		_knob_pos = _base_pos + delta_vec
		var norm: Vector2 = delta_vec / max_radius
		_output = norm if norm.length() >= deadzone else Vector2.ZERO
		queue_redraw()


func _reset_stick() -> void:
	_touch_index = -1
	_active = false
	_output = Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	var center := _base_pos if _active else (size * Vector2(0.5, 0.78))
	var knob := _knob_pos if _active else center
	draw_circle(center, max_radius, Color(0.05, 0.08, 0.14, 0.35))
	draw_arc(center, max_radius, 0.0, TAU, 40, Color(1.0, 0.85, 0.2, 0.75), 4.0)
	draw_circle(knob, 34.0, Color(1.0, 0.82, 0.15, 0.88))
