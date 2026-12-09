extends "res://dev/fixtures/kite_weir/int02_capture.gd"
## Use the existing six-Watcher timing drive and hardware counters unchanged.
const Library := preload("res://dev/art_studio/library.gd")
var study: Dictionary
var hero_id: StringName

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	hero_id = StringName(args[0])
	destination = args[1]
	var library := Library.new()
	library.discover()
	if not library.errors.is_empty():
		quit(2)
		return
	var matches := library.assets.filter(func(asset: Dictionary) -> bool: return asset.asset==hero_id)
	if matches.size()!=1:
		quit(2)
		return
	var samples: Array = [{}]+matches[0].candidates.slice(0,3)
	var result := {"hero":hero_id,"samples":[],"passed":true}
	for choice: Dictionary in samples:
		study = choice
		checks.clear()
		receipts.clear()
		for low: bool in [false,true]:
			await _benchmark_time(low)
		var passed: bool = checks.size()==2 and not checks.values().has(false)
		result.samples.append({"id":choice.get("id","STYLE-01B"),"revision":choice.get("revision","d6bffd56e1ffed7344a25a744381e4267214b137"),
			"passed":passed,"checks":checks.duplicate(true),"timing":receipts.duplicate(true)})
		result.passed = result.passed and passed
		var out := FileAccess.open(destination.path_join("performance.json"),FileAccess.WRITE)
		out.store_string(JSON.stringify(result,"\t"))
		out.close()
	quit(0 if result.passed else 1)

func _outfit(_index: int, reduced: bool = false) -> void:
	if is_instance_valid(pilot):
		pilot.free()
	pilot = SCENE.instantiate() as Pilot
	pilot.hero = hero_id
	pilot.weapon = &"W03"
	pilot.runes.assign([&"R02",&"R03"])
	pilot.group_size = 6
	pilot.set_night(true,true)
	if not study.is_empty():
		pilot.candidate_script = load(study.resource)
		pilot.candidate_label = study.label
	root.add_child(pilot)
	pilot.set_graphics(reduced)
	await process_frame
