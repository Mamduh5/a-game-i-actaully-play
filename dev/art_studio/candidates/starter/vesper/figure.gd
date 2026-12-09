extends "../vessel.gd"

func _init() -> void:
	paint = preload("paint.png")
	articulation = preload("articulation.png")
	cut = 2
	pigments = ["292336","53354d","75506d","cc9c9d","4a3b52","ca9779"]
	head_size = Vector2(0.37,0.39)
	coat_size = Vector2(0.58,0.91)
	tempo = 1.05
	idle_offsets = [[-2,0,4,-3,-9,9,-8,12],[0,1,0,0,-15,4,-3,-9],[3,0,-2,3,3,-10,7,-16],[1,2,1,-1,13,2,2,5]]
	stride_offsets = [[-4,1,7,-5,15,-11,-5,12],[3,2,-3,3,6,-5,7,0],[4,1,-5,8,-7,12,5,-10],[-2,2,2,-4,-13,4,-7,-3]]
