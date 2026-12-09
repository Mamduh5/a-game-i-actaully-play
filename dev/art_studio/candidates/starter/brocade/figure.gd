extends "../vessel.gd"

func _init() -> void:
	paint = preload("paint.png")
	articulation = preload("articulation.png")
	cut = 0
	pigments = ["29202b","732739","a54442","e6b375","533346","dca382"]
	head_size = Vector2(0.36,0.39)
	coat_size = Vector2(0.62,1.05)
	tempo = 0.85
	idle_offsets = [[1,0,-1,2,-9,4,5,5],[0,-1,2,0,-3,12,-5,-8],[-2,1,0,-2,9,6,-9,12],[1,1,-1,1,3,-3,3,0]]
	stride_offsets = [[2,-1,3,-6,-10,6,2,-7],[-2,2,9,-1,4,-5,-5,10],[1,-1,-4,5,11,-8,3,15],[-1,1,-8,2,-3,7,6,-8]]
