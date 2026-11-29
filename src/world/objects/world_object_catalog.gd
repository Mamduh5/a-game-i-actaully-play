class_name WorldObjectCatalog
extends Resource

@export var revision: int = 1
@export var profiles: Array[WorldObjectProfile] = []


func is_valid() -> bool:
	if revision <= 0:
		return false
	var ids: Dictionary[StringName, bool] = {}
	var kinds: Dictionary[WorldObjectProfile.Kind, bool] = {}
	var regions: Dictionary[StringName, bool] = {}
	for profile: WorldObjectProfile in profiles:
		if profile == null or not profile.is_valid() or ids.has(profile.id):
			return false
		ids[profile.id] = true
		if not profile.region.is_empty():
			regions[profile.region] = true
			continue
		if kinds.has(profile.kind):
			return false
		kinds[profile.kind] = true
	return kinds.size() == WorldObjectProfile.Kind.size() and regions.size() == WorldTopology.REGIONS.size()


func lookup(id: StringName) -> WorldObjectProfile:
	for profile: WorldObjectProfile in profiles:
		if profile != null and profile.id == id:
			return profile
	return null
