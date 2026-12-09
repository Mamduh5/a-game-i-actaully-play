extends "../painted_actor.gd"

func _init() -> void:
	sample_name = "nacre"
	cycle_seconds = 1.16
	stand_sheet = preload("turn.png")
	acting_sheet = preload("acting.png")
	directions = [preload("walk0.png"),preload("walk.png"),preload("walk2.png"),preload("walk3.png"),preload("walk4.png"),preload("walk5.png"),preload("walk6.png"),preload("walk7.png")]
	bow_cardinal = preload("cardinalbow.png")
	bow_diagonal = preload("diagonalbow.png")
	walk_sheet = preload("walk.png")
	stride_cardinal = preload("cardinal.png")
	stride_diagonal = preload("diagonal.png")
	hit_cardinal = preload("cardinalstrike.png")
	hit_diagonal = preload("diagonalstrike.png")
	attachment_data = preload("sockets.json").data
