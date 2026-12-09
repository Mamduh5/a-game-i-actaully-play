extends "../painted_actor.gd"

func _init() -> void:
	sample_name = "nacre"
	cycle_seconds = 1.16
	stand_sheet = preload("turn.png")
	acting_sheet = preload("acting.png")
	walk_sheet = preload("walk.png")
	stride_cardinal = preload("cardinal.png")
	stride_diagonal = preload("diagonal.png")
	hit_cardinal = preload("cardinalstrike.png")
	hit_diagonal = preload("diagonalstrike.png")
	attachment_data = preload("sockets.json").data
