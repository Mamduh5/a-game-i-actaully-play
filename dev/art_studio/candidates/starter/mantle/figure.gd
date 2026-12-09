extends "../vessel.gd"

func _init() -> void:
	paint = preload("paint.png")
	articulation = preload("articulation.png")
	cut = 1
	pigments = ["29292b","344e51","e8d8b5","f8e7bf","485d60","e7b996"]
	head_size = Vector2(0.35,0.41)
	coat_size = Vector2(0.72,1.15)
	tempo = 0.73
	idle_offsets = [[0,-1,1,-2,6,-8,4,4],[-3,-1,3,-1,13,-4,11,-5],[0,1,-2,2,1,4,-2,9],[2,0,-1,1,-6,-3,-6,0]]
	stride_offsets = [[0,-1,-4,4,2,-8,-2,6],[2,2,4,-3,10,1,-7,-5],[-1,0,3,-7,-1,7,4,-6],[0,2,-5,4,-8,0,6,5]]
