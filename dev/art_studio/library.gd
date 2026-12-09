extends RefCounted
## Manifests belong to the developer checkout. Feedback is a separate append-only local journal.
const REGISTRY := "res://dev/art_studio/registry"
const STUDY_VIEWS := ["Front", "Rear", "Gameplay oblique", "Combat pose", "Life Harvest · Passive", "Siphon Pulse + Life Harvest"]
const MAX_COLUMNS := 5
var assets: Array[Dictionary] = []
var errors: PackedStringArray = []


func discover() -> void:
	assets.clear()
	errors.clear()
	var identities := {}
	var files := DirAccess.get_files_at(REGISTRY)
	files.sort()
	for file: String in files:
		if file.get_extension() != "json":
			continue
		var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(REGISTRY.path_join(file)))
		if not value is Dictionary or not _valid(value, identities):
			errors.append(file)
			continue
		assets.append(value)
	if not errors.is_empty():
		assets.clear()


func _valid(asset: Dictionary, identities: Dictionary) -> bool:
	for field: String in ["asset", "category", "title", "stage"]:
		if not asset.get(field) is String or asset[field].is_empty():
			return false
	if identities.has(asset.asset) or asset.stage not in ["study", "reference", "landed", "production"]:
		return false
	identities[asset.asset] = true
	if asset.stage in ["landed","production"]:
		if not _review_record(asset.get("technical_record")) or not asset.get("acceptance") is String or asset.acceptance.is_empty():
			return false
	if asset.stage == "production":
		for gate: String in ["art_record","owner_acceptance"]:
			if not _review_record(asset.get(gate)):
				return false
	if not asset.get("candidates") is Array or asset.candidates.is_empty():
		return false
	if asset.has("matrix") and not _valid_matrix(asset):
		return false
	for item: Variant in asset.candidates:
		if not item is Dictionary:
			return false
		for field: String in ["id", "revision", "label", "resource", "adapter"]:
			if not item.get(field) is String or item[field].is_empty():
				return false
		var key := "%s@%s" % [item.id, item.revision]
		if identities.has(key) or item.revision.length() != 40 or not item.revision.is_valid_hex_number(false):
			return false
		identities[key] = true
		var path := str(item.resource)
		var prefix := "res://src/" if asset.stage in ["landed","production"] else "res://dev/"
		if not path.begins_with(prefix) or path.simplify_path() != path or not ResourceLoader.exists(path):
			return false
		if not item.get("inputs") is Dictionary or not item.inputs.has(path):
			return false
		for input: String in item.inputs:
			if input.simplify_path() != input or not input.begins_with(prefix) or FileAccess.get_sha256(input) != item.inputs[input] or str(item.inputs[input]).length() != 64:
				return false
		if item.has("painting"):
			var plate: Variant = item.painting
			if not plate is String or not item.inputs.has(plate) or not ResourceLoader.exists(plate,"Texture2D"):
				return false
			if not plate.begins_with(path.get_base_dir()+"/") or plate.simplify_path()!=plate:
				return false
		if item.adapter not in ["figure", "clock", "texture", "scene"]:
			return false
		if item.adapter == "figure" and int(item.get("kind", -1)) not in range(4):
			return false
	return true


func _valid_matrix(asset: Dictionary) -> bool:
	if asset.stage != "study" or not asset.matrix is Dictionary:
		return false
	for axis: String in ["concept", "family"]:
		var labels: Variant = asset.matrix.get(axis)
		if not labels is Array or labels.size() not in range(2,MAX_COLUMNS+1):
			return false
		for label: Variant in labels:
			if not label is String or label.is_empty() or labels.count(label) != 1:
				return false
	if asset.candidates.size() != asset.matrix.concept.size()*asset.matrix.family.size():
		return false
	var cells := {}
	for item: Variant in asset.candidates:
		if not item is Dictionary or item.get("adapter") != "texture" or item.has("court_candidate"):
			return false
		for axis: String in ["concept", "family"]:
			var coordinate: Variant = item.get(axis)
			if not _whole_number(coordinate) or int(coordinate) not in range(asset.matrix[axis].size()):
				return false
		var cell := Vector2i(int(item.concept),int(item.family))
		if cells.has(cell):
			return false
		cells[cell] = true
		if not item.get("views") is Array or item.views.size() != STUDY_VIEWS.size():
			return false
		for region: Variant in item.views:
			if not region is Array or region.size() != 4:
				return false
			for value: Variant in region:
				if not _whole_number(value) or value < 0:
					return false
			if region[2] == 0 or region[3] == 0:
				return false
	return true


func _whole_number(value: Variant) -> bool:
	return (value is float or value is int) and floorf(float(value)) == value


func _review_record(path: Variant) -> bool:
	return path is String and path.begins_with("res://docs/records/") and path.simplify_path()==path and FileAccess.file_exists(path)


func _wall_millis() -> int:
	return int(Time.get_unix_time_from_system()*1000)


## Claim a journal position with atomic mkdir. A crashed writer leaves an occupied
## position; other sessions can still append. Old timestamp-nonce files remain readable.
func _claim_position(directory: String) -> String:
	var order := _wall_millis()
	for name: String in DirAccess.get_files_at(directory):
		if name.ends_with(".json"):
			order = maxi(order, name.get_slice("-",0).to_int()+1)
	while true:
		var stem := directory.path_join("%013d-entry" % order)
		var claim := stem+".pending"
		var result := DirAccess.make_dir_absolute(claim)
		if result == OK:
			if not FileAccess.file_exists(stem+".json"):
				return stem
			DirAccess.remove_absolute(claim)
		elif result != ERR_ALREADY_EXISTS and not DirAccess.dir_exists_absolute(claim) and not FileAccess.file_exists(stem+".json"):
			return ""
		order += 1
	return ""


func record(directory: String, asset: Dictionary, choice: String, candidate: Dictionary, feedback: String, preview: Dictionary) -> Error:
	if not assets.has(asset) or asset.stage != "study" or choice not in ["select", "reject-all", "refine"]:
		return ERR_INVALID_PARAMETER
	if (choice=="select" or (choice=="refine" and not candidate.is_empty())) and not asset.candidates.has(candidate):
		return ERR_INVALID_PARAMETER
	if choice == "refine" and feedback.strip_edges().is_empty():
		return ERR_INVALID_PARAMETER
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		return ERR_CANT_CREATE
	var stem := _claim_position(directory)
	if stem.is_empty():
		return ERR_CANT_CREATE
	var temp := (stem+".pending").path_join("event.part")
	var handle := FileAccess.open(temp, FileAccess.WRITE)
	if handle == null:
		return FileAccess.get_open_error()
	var event := {"schema":1, "utc":Time.get_datetime_string_from_system(true),
		"asset":asset.asset, "choice":choice, "candidate":candidate if choice in ["select","refine"] else {},
		"compared":preview.slots, "feedback":feedback, "preview":preview}
	var stored := handle.store_string(JSON.stringify(event, "\t") + "\n")
	handle.close()
	if not stored:
		return ERR_FILE_CANT_WRITE
	var result := DirAccess.rename_absolute(temp,stem+".json")
	if result==OK:
		DirAccess.remove_absolute(stem+".pending")
	return result


func history(directory: String, asset_id: String) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if not DirAccess.dir_exists_absolute(directory):
		return entries
	var files := DirAccess.get_files_at(directory)
	files.sort()
	for name: String in files:
		if name.get_extension() == "json":
			var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(directory.path_join(name)))
			if value is Dictionary and value.get("asset") == asset_id:
				entries.append(value)
	return entries
