extends "../painted_actor.gd"

func _init() -> void:
	sample_name = "graft"
	cycle_seconds = 0.97
	stand_sheet = preload("turn.png")
	acting_sheet = preload("acting.png")
	directions = [preload("walk0.png"),preload("walk.png"),preload("walk2.png"),preload("walk3.png"),preload("walk4.png"),preload("walk5.png"),preload("walk6.png"),preload("walk7.png")]
	stride_bases = [preload("walk0-legs.png"),preload("walk-legs.png"),preload("walk2-legs.png"),preload("walk3-legs.png"),preload("walk4-legs.png"),preload("walk5-legs.png"),preload("walk6-legs.png"),preload("walk7-legs.png")]
	bow_cardinal = preload("cardinalbow.png")
	bow_diagonal = preload("diagonalbow.png")
	walk_sheet = preload("walk.png")
	stride_cardinal = preload("cardinal.png")
	stride_diagonal = preload("diagonal.png")
	hit_cardinal = preload("cardinalstrike.png")
	hit_diagonal = preload("diagonalstrike.png")
	attachment_data = preload("sockets.json").data
