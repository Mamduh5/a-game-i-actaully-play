extends "res://dev/fixtures/art_04d/preview.gd"
## Uses the calibrated camera, input, foot registration and atmosphere playback.

const Vault := preload("site.gd")


func _ready() -> void:
	super()
	_help.text = "Move  WASD / arrows / right-click    Light  4–6    Cycle  O    Canopy rain  P"
	_help.text += "\nZoom  Z / X / C    Warnings  T    Pause  M    Labels  H    Reset  R    Exit  Esc"
	get_window().title = "ART-04E | The Root Vault"


func set_region(index: int) -> void:
	if index != 0 or site != null:
		return
	region = index
	site = Vault.new()
	site.name = "The Root Vault"
	canvas.add_child(site)
	site.compose(index)
	if not (site as Vault).vault_ground.valid:
		process_mode = Node.PROCESS_MODE_DISABLED
		return
	_geometry = RealmGeometry.new(&"art04e_root_vault")
	_contacts()
	reset_preview()
