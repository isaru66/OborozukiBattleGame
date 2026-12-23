extends Node2D

var stage: int = 0
var clock: float = 0.0

const BARK = Color("#744957")
const WOOD = Color("#b16a50")
const HONEY = Color("#ffc566")
const VANILLA = Color("#fff1bb")
const PINE = Color("#225467")
const LEAF = Color("#378678")
const LIME = Color("#a8ce61")
const ROOF = Color("#397584")
const TILE = Color("#dc6351")

var frame := Transform2D.IDENTITY

func _at(x: float, y: float, size := 1.0, angle := 0.0) -> void:
	frame = Transform2D(angle, Vector2.ONE * size, 0, Vector2(x, y))
	draw_set_transform_matrix(frame)

func _points(coords: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(0, coords.size(), 2):
		points.append(Vector2(coords[i], coords[i+1]))
	return points

func _shape(coords: Array, fill: Color, edge := Color.TRANSPARENT, width := 2.0) -> void:
	var points := _points(coords)
	draw_colored_polygon(points, fill)
	if edge.a:
		points.append(points[0])
		draw_polyline(points, edge, width, true)

func _stroke(coords: Array, color: Color, width := 2.0) -> void:
	draw_polyline(_points(coords), color, width, true)

func _oval(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_set_transform_matrix(frame * Transform2D(0, Vector2(w, h), 0, Vector2(x, y)))
	draw_circle(Vector2.ZERO, 1, color)
	draw_set_transform_matrix(frame)

func _draw() -> void:
	var sky: Color = [Color("#57bfdf"), Color("#679edc"), Color("#927ec6")][stage]
	var light: Color = [Color("#fff5bd"), Color("#ffe9b3"), Color("#ffb47e")][stage]
	_at(0, 0)
	draw_polygon(_points([0,0, 1280,0, 1280,720, 0,720]), PackedColorArray([sky,sky,light,light]))
	var sun := Vector2(868, 202)
	for radius in [192, 142, 101, 83]:
		draw_circle(sun, radius, Color("fff7ce28"))
	draw_circle(sun, 69, Color("#fff9d6"), true, -1, true)
	for i in 7:
		var x := fposmod(226*i + clock*(3 + i%3), 1660) - 180
		_cloud(x, 100 + (i*73)%215, 0.55 + 0.22*(i%4))
	for i in 5:
		_at(260+41*i+22*sin(clock*0.24), 196-18*sin(i*1.3+clock*0.32), 0.8+i%2*0.3)
		var lift := -5+3*sin(clock*3+i)
		_stroke([-9,lift, -3,-3, 0,0, 3,-3, 9,lift], Color("507b9488"), 2)
	for i in 6:
		_distant(40+i*254, 285+(i*63)%109+5*sin(clock*0.4+i), 0.52+0.16*(i%3))
	for i in 7:
		_cloud(i*233-63+19*cos(clock*0.14+i), 487+(i*53)%103, 1.6)
	if stage == 0:
		_island(885, 403, 0.91)
		_gate(885, 393)
		_island(297, 431, 0.67)
		_mill(297, 423, 0.57)
	elif stage == 1:
		_island(452, 397, 0.96)
		_mill(452, 388, 1.05)
		_island(1016, 385, 0.59)
		_mill(1016, 378, 0.57)
	else:
		_island(641, 421, 1.3)
		_tower()
	_at(0, 0)
	draw_rect(Rect2(0, 0, 1280, 720), Color("fff0ce18"))
	_tree(13, 565, 1.13, 1)
	_tree(1273, 565, 1.02, -1)
	_bridge()
	for i in 10:
		_bough(i*152-37, 740-75*pow(absf(i-4.5)/4.5, 3), i)

func _cloud(x: float, y: float, size: float) -> void:
	_at(x, y, size)
	var shadow := Color("#d7eeee")
	var cream := Color("#fff9df")
	_oval(0, 0, 133, 15, shadow)
	_oval(-24, -13, 97, 16, cream)
	for puff in [Vector3(-69,-16,24), Vector3(-26,-28,43), Vector3(14,-22,29), Vector3(49,-11,21)]:
		_oval(puff.x, puff.y, puff.z, puff.z*0.86, shadow)
		_oval(puff.x-4, puff.y-7, puff.z*0.95, puff.z*0.76, cream)
	_oval(91,-4, 68,5, cream)
	_oval(-105,21, 52,3, cream)

func _distant(x: float, y: float, size: float) -> void:
	_at(x,y,size)
	var rock := Color("#86b8c4")
	var haze := Color("#abd4cd")
	_shape([-97,0, 92,0, 67,44, 43,56, 25,101, -12,128, -35,73, -76,51], rock)
	_shape([-92,0, -28,0, -10,100, -36,62, -70,45], haze)
	_shape([-25,0, -23,-65, -14,-83, -5,-65, 0,0], rock)
	_shape([3,0, 4,-94, 15,-126, 26,-94, 27,0], rock)
	_shape([9,-87, 14,-97, 14,-66, 9,-66], haze)
	for i in 7:
		_oval(-79+i*26,-7,22,16+(i*11)%22,haze)
	_oval(0,0,108,12,haze)
	_oval(42,76,59,4,Color("fffae7bc"))

func _island(x: float, y: float, size: float) -> void:
	_at(x,y,size)
	_shape([-182,0, 185,0, 159,53, 113,71, 73,138, 54,130, 5,180, -48,123, -79,119, -86,83, -148,68], Color("#537387"))
	_shape([-170,4, -79,21, -48,109, -94,65, -137,58], Color("#b38778"))
	_shape([-96,5, 32,8, 6,162, -32,101], Color("#887585"))
	_shape([44,0, 120,0, 66,113, 47,100], Color("#73697d"))
	for i in 12:
		_oval(i*30-165, 5, 34, 19+13*sin(i*17), LEAF)
	_oval(0,-4,190,23,LIME)
	_oval(-11,-9,156,16,Color("#e0dd86"))
	for i in [-1,1]:
		var tx: int = 133*i
		_stroke([tx,0, tx-6,-42, tx+7,-71],BARK,10)
		_oval(tx,-55,39,33,LEAF)
		_oval(tx-17,-69,31,29,Color("#77b55d"))
		_oval(tx+9,-84,30,25,LIME)
		_oval(tx-16,-56,7,8,TILE)
		_oval(tx+12,-73,6,7,HONEY)
		_oval(tx+25,-42,6,7,TILE)
	_oval(87,94,97,6,Color("fff6dfce"))

func _gate(x: float, y: float) -> void:
	_at(x,y)
	for side in [-1,1]:
		var dx: int = 76*side
		_shape([dx-13,0, dx-9,-149, dx+10,-149, dx+14,0], WOOD, BARK)
		_stroke([dx-6,-5, dx-4,-144], HONEY, 4)
		for h in [-29,-119,-142]:
			_shape([dx-16,h, dx+16,h, dx+15,h+9, dx-15,h+9], ROOF, BARK)
	_shape([-117,-139, -110,-159, 110,-159, 117,-139], WOOD, BARK)
	_shape([-133,-171, -101,-167, -40,-190, 0,-218, 37,-192, 100,-166, 133,-171, 107,-146, -107,-146], ROOF, PINE, 4)
	_stroke([-129,-169, -103,-155, 103,-155, 129,-169], HONEY, 5)
	_stroke([-103,-167, -38,-189, 0,-216, 39,-190, 103,-167], Color("#72b9a5"), 7)
	_stroke([-82,-130, -43,-106, 0,-100, 43,-106, 82,-130], BARK, 4)
	for i in [-47,47]:
		_shape([i-11,-109, i+10,-109, i+10,-63, i,-73, i-10,-63], TILE, BARK)
		_oval(i,-93,5,5,VANILLA)
	_chime(0,-102,0.74)

func _mill(x: float,y: float,size: float) -> void:
	_at(x,y,size)
	_shape([-67,0, -44,-160, 44,-160, 67,0], Color("#ffdfa0"), BARK,3)
	_shape([21,-160, 44,-160, 67,0, 38,0], Color("#d48d63"))
	_shape([-64,-145, -36,-177, 0,-214, 28,-183, 62,-145], TILE, BARK, 3)
	_stroke([-60,-143, 60,-143], BARK, 8)
	_oval(0,-43,20,20,ROOF)
	_shape([-20,-44, 20,-44, 20,0, -20,0],ROOF)
	_stroke([-62,-78, 62,-78],WOOD,8)
	_stroke([-70,-9, 70,-9],WOOD,6)
	for i in 4:
		_at(x,y-142*size,size,clock*0.31+i*PI/2+0.5)
		_shape([12,0, 127,0, 114,37, 32,14], VANILLA, BARK, 2.5)
		_shape([100,1, 126,1, 114,36, 92,30],TILE)
		_stroke([0,0, 130,0],BARK,6)
		_stroke([64,0, 61,21],WOOD,2)
	_oval(0,0,17,17,BARK)
	_oval(0,0,12,12,HONEY)

func _tower() -> void:
	_at(641,412)
	_shape([-86,0, -67,-176, 67,-176, 86,0], Color("#c88664"), BARK,4)
	_shape([-65,0, -52,-172, 42,-172, 51,0], Color("#f4c987"))
	_oval(0,-88,62,62,ROOF)
	_oval(0,-88,52,52,VANILLA)
	for i in 12:
		var v := Vector2.from_angle(i*PI/6)
		draw_line(Vector2(0,-88)+v*40,Vector2(0,-88)+v*48,BARK,3,true)
	_stroke([-26,-108, 0,-88, 23,-122], BARK, 6)
	_oval(0,-88,7,7,TILE)
	for x in [-62,62]:
		_stroke([x,-167,x,-264],BARK,21)
		_stroke([x-3,-167,x-3,-264],HONEY,9)
	_shape([-105,-251, -56,-276, 0,-344, 56,-276, 105,-251, 88,-237, -85,-237],ROOF,PINE,4)
	_stroke([-104,-250, 0,-246, 105,-250],HONEY,6)
	_shape([-94,-175, 94,-175, 81,-154, -81,-154], ROOF, BARK,4)
	_oval(0,-344,9,10,HONEY)
	_chime(0,-238,1.04)

func _chime(x: float, y: float, size: float) -> void:
	var old := frame
	frame = frame * Transform2D(0.13*sin(clock*1.5),Vector2.ONE*size,0,Vector2(x,y))
	draw_set_transform_matrix(frame)
	_oval(0,59,10,11,BARK)
	_oval(0,24,25,22,BARK)
	_oval(0,24,22,19,HONEY)
	_shape([-23,22, -28,44, -38,52, -37,58, 37,58, 38,52, 28,44, 23,22], HONEY)
	_stroke([-23,20, -28,44, -38,52, -37,58, 37,58, 38,52, 28,44, 23,20], BARK,3)
	_stroke([-13,16,-17,39],VANILLA,6)
	_stroke([-30,47,30,47],WOOD,4)
	frame = old
	draw_set_transform_matrix(frame)

func _tree(x: float, y: float, size: float, side: int) -> void:
	_at(x,y,size)
	frame = frame.scaled_local(Vector2(side,1))
	draw_set_transform_matrix(frame)
	_shape([-80,0, -50,-432, 6,-434, 24,-290, 98,-339, 139,-420, 151,-380, 121,-313, 35,-244, 48,-117, 19,-42, 97,0], BARK)
	_shape([-31,-379, 6,-265, 101,-321, 18,-233, 31,-112, -6,-40, 4,-129], WOOD)
	_stroke([18,-195, 24,-142, 18,-110],Color("#e79b62"),4)
	for i in 9:
		var cx := -41.0 + i%5*61
		var cy := -358.0 - floorf(i/5.0)*113 - 29*sin(i*2.1) - 0.32*cx
		_oval(cx,cy,84,78,PINE)
		_oval(cx+8,cy-13,81,73,LEAF)
		_oval(cx+30,cy-34,58,54,Color("#70ad59"))
		_oval(cx+51,cy-44,40,33,LIME)
		for j in 3:
			var dx := cx+42*cos(i*3+j*2)
			var dy := cy+38*sin(i*3+j*2)
			_shape([dx-12,dy-7, dx+4,dy-6, dx+13,dy+7, dx-4,dy+5],Color("#c5d964"))
	for i in 10:
		var px := 13.0+i%5*52+13*cos(i*7)
		var py := -315.0-floorf(i/5.0)*100-0.31*px+30*sin(i*5)
		var sway := 3*sin(clock*1.4+i)
		_stroke([px+4,py-26,px+sway,py],BARK,3)
		_shape([px,py-12, px+7,py-23, px+21,py-24, px+13,py-13], LIME,PINE)
		_oval(px+sway,py,15,16,BARK)
		_oval(px+sway,py,13,14,Color("#df4850"))
		_oval(px+3+sway,py-4,10,9,Color("#ff8450"))
		_oval(px+7+sway,py-7,3,4,VANILLA)

func _bridge() -> void:
	_at(0,0)
	for i in 6:
		var x := i*240-80
		for h in [467, 615]:
			var rope := PackedVector2Array()
			for j in 25:
				rope.append(Vector2(x+j*10,h+(1-pow(j/12.0-1,2))*44))
			draw_polyline(rope,BARK,8,true)
			draw_polyline(rope,Color("#e6aa66"),4,true)
		for j in 5:
			var dx := x+40*(j+1)
			var dy := 467+(1-pow((j+1)/3.0-1,2))*44
			var sway := 4*sin(clock*2+j+i)
			_shape([dx-12,dy-2, dx+12,dy, dx+sway,dy+22], TILE if (i+j)%2 else HONEY, WOOD,1)
		_shape([x-12,644, x-14,450, x-7,442, x+12,445, x+15,648], WOOD, BARK,3)
		_stroke([x-7,451,x-4,639],Color("#e59959"),5)
		_oval(x,446,13,5,HONEY)
		for j in 3:
			_stroke([x-16,462+j*6, x+15,466+j*6],VANILLA,4)
	_shape([0,547, 1280,547, 1280,617, 0,617],BARK)
	for i in range(-1,24):
		var x := i*57
		var top := 543+int(2*sin(i*4))
		var bottom := 593+int(3*cos(i*7))
		var inset := (640-x)*0.043
		_shape([x,578, x+57,578, x+55,bottom, x+2,bottom+2],WOOD,BARK,3)
		_shape([x+inset,top, x+56+inset,top, x+57,579, x,579],Color("#e8aa69") if i%3 else Color("#f3bc75"), BARK,2)
		_stroke([x+3,576, x+52,576],VANILLA,3)
		_stroke([x+11+inset,top+6, x+22,562, x+33,566],Color("#d38c5a"),2)
		_oval(x+45,571,3,2,BARK)
		_oval(x+45,570,2,1,VANILLA)
	_stroke([0,605,1280,605],WOOD,7)
	for x in range(-40,1330,120):
		_shape([x,588, x+24,588, x+21,625, x+10,635, x-3,624],ROOF,PINE,3)
		_oval(x+10,607,5,5,HONEY)

func _bough(x: float, y: float, index: int) -> void:
	_at(x,y,1.0,0.03*sin(clock*1.3+index))
	_oval(0,25,105,49,PINE)
	for i in 6:
		var dx := i*28-74
		var dy := -24.0+20*sin(i*13+index)
		_shape([dx-16,16, dx-24,dy+12, dx-18,dy-23, dx+9,dy, dx+16,20],LEAF if i%2 else PINE)
		_stroke([dx-14,dy-7, dx,14],Color("#579b76"),3)
		if (index+i)%4 == 0:
			for j in 5:
				_oval(dx+9*cos(j*TAU/5),dy+9*sin(j*TAU/5),7,7,VANILLA)
			_oval(dx,dy,6,6,HONEY)
