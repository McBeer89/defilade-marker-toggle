extends Node
## Marker Toggle: in first person with the mod Foot Soldier, a key hides the game's markers over towns and bases and
## shows them again. It is a mod of the Defilade Script Extender, which calls the first two functions below.
##
## The game draws these markers on one layer, together with the icons of units: the names of towns, what is being
## built, a base's ammo, outposts, and who is taking a place. The icons stay, and so does all in the command view.

## Beside End, with which Foot Soldier hides its whole display. The game doesn't use it, and that mod only to page
## through its scoreboard.
const KEY := KEY_HOME
const SETTING := "hidden"
const FOOT_SOLDIER := ^"/root/FootSoldierRuntime"
## On a marker that is hidden: the color it had.
const COLOR := &"marker_toggle_color"

var _api: Object = null
var _hidden := false
var _was_down := false


func _mod_init(api: Object) -> void:
	_api = api
	process_mode = Node.PROCESS_MODE_ALWAYS
	_hidden = api.register_setting(SETTING, {
		"type": "bool",
		"label": "Hide town and base markers in first person",
		"description": "The Home key does the same in first person.",
		"default": false,
		"callback": func(on: bool) -> void: _hidden = on,
	})


## Turned off in the extender's menu, or about to be loaded anew.
func _mod_unload() -> void:
	set_process(false)
	_show(true)


func _process(_delta: float) -> void:
	var first_person := _in_first_person()
	# Foot Soldier takes every key press for itself there. So this looks at the key, and not at its events.
	var down := Input.is_physical_key_pressed(KEY)
	if down and not _was_down and first_person and not _typing():
		_api.set_setting(SETTING, not _hidden)
		_api.notify("Town and base markers %s" % ("hidden" if _hidden else "shown"))
	_was_down = down
	_show(not (_hidden and first_person))


## As a soldier and in Foot Soldier's free camera.
func _in_first_person() -> bool:
	var mod := get_node_or_null(FOOT_SOLDIER)
	return mod != null and mod.get("_fp") == true and not _api.is_online_mp()


func _typing() -> bool:
	var focus := get_viewport().gui_get_focus_owner()
	return focus is LineEdit or focus is TextEdit


## Foot Soldier puts copies of its own in place of some markers and hides or shows both. So this leaves that alone and
## only makes them transparent.
func _show(on: bool) -> void:
	for marker: CanvasItem in _markers():
		if on and marker.has_meta(COLOR):
			marker.modulate = marker.get_meta(COLOR)
			marker.remove_meta(COLOR)
		elif not on:
			if not marker.has_meta(COLOR):
				marker.set_meta(COLOR, marker.modulate)
			marker.modulate.a = 0.0


## All that is on the layer beside the icons of units.
func _markers() -> Array:
	var game: Variant = _api.get_game()
	var command: Variant = game.get("command") if is_instance_valid(game) else null
	var icons: Variant = command.get("_overlay") if is_instance_valid(command) else null
	if not is_instance_valid(icons) or not icons.get_parent() is CanvasLayer:
		return []
	return icons.get_parent().get_children().filter(func(n: Node) -> bool: return n is CanvasItem and n != icons)
