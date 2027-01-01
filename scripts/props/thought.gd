class_name Thought
extends Node3D

const INK := "492741"
const CREAM := "fff4d7"
var _art := Node3D.new()
var _age := 0.0
var _leaving := false


func _ready() -> void:
	add_child(_art)
	hide()


func show_wish(wish: String, met: bool) -> void:
	for child in _art.get_children():
		child.free()
	_age = 0
	_leaving = false
	_art.scale = Vector3.ONE*.1
	show()
	_cloud(met)
	# Add new picture pairs here, facing +Z.
	match wish:
		"see":
			_dot(-.147,0,.065,.13,.101,INK)
			_dot(-.147,0,.08,.111,.083,"ffffff")
			_dot(-.14,0,.104,.061,.074,INK)
			_dot(-.119,.028,.129,.017,.017,CREAM)
			_face(.124)
		"far:flowers":
			_dot(.203,0,.082,.072,.079,"e02c3c")
			_dot(.182,.028,.106,.019,.014,CREAM)
		"walk":
			_face(.155)
			_dot(-.237,.031,.08,.047,.066,INK,22)
			_dot(-.249,-.046,.08,.016,.078,INK)
			_dot(-.179,-.026,.08,.113,.033,INK,-44)
			_dot(-.115,-.088,.08,.086,.037,INK)
			_dot(-.113,-.055,.105,.04,.025,"cf2857",24)
			for i in 4:
				_dot(-.108+i*.038,.038+.061*sin(i*.88),.08,.013,.024,INK,-31-i*38)
		"far:dots", "near:stripes":
			var near := wish == "near:stripes"
			_balloon(-.102 if near else -.202,near)
			_dress(.099 if near else .193)
	const THINGS := {"seat": "party_chair", "near:food": "pan_dulce", "near:balloons": "balloons", "far:music": "jukebox"}
	if wish == "alone": # Somebody sound asleep, with room on both sides.
		_face(0.0)
		for i in 3:
			_dot(.11+i*.05,.05+i*.045,.1,.022+i*.004,.008,INK,18)
			_dot(.11+i*.05,.035+i*.045,.1,.008,.02,INK,-40)
		for s in [-1,1]:
			_dot(s*.235,-.03,.08,.045,.012,INK)
			_dot(s*.262,-.012,.08,.022,.009,INK,s*-45)
			_dot(s*.262,-.048,.08,.022,.009,INK,s*45)
	elif wish == "cake": # What nobody small may see.
		for s in [-1,1]:
			_dot(-.17+s*.05,.02,.08,.042,.05,"ffffff")
			_dot(-.16+s*.05,.02,.105,.02,.026,INK)
		_dot(-.17,.02,.125,.13,.014,"c92f72",-32)
	elif THINGS.has(wish) or wish == "far:garland":
		_face(.15 if not wish.begins_with("far:") else .2)
	if wish.begins_with("far:"):
		for s in [-1,1]:
			for y in [-1,1]:
				_dot(s*.064,y*.025,.087,.015,.047,INK,s*y*46)
	Felt.merge(_art)
	if THINGS.has(wish):
		var family := Things.family_of(THINGS[wish])
		var piece := Things.make(family,THINGS[wish],0)
		_art.add_child(piece)
		var size: Vector3 = Things.facts(family,THINGS[wish]).size
		piece.scale = Vector3.ONE*.26/maxf(size.x,size.y)
		piece.position = Vector3(-.15,-.02-size.y*piece.scale.x*.5,.12)
		piece.rotation.y = -.35
	if wish.ends_with(":flowers") or wish == "far:garland":
		var flowers := FlowerVase.new()
		_art.add_child(flowers)
		flowers.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.43),Vector3(-.203,-.124,.107))
		flowers.set_process(false)
	elif wish == "cake" or wish.ends_with(":cake"):
		var cake := Cake.new()
		_art.add_child(cake)
		cake.position = Vector3(.078,-.154,.081)
		cake.scale = Vector3.ONE*.34
		cake.rotation.y = PI # The front of the cake is -Z.
		cake.set_process(false)


func _face(x: float) -> void:
	_dot(x,-.018,.08,.116,.111,"629947")
	for side in [-1,1]:
		_dot(x+side*.049,.008,.107,.017,.026,INK)
	_dot(x,-.065,.115,.106,.052,"a9d765")
	for side in [-1,1]:
		_dot(x+side*.037,-.061,.14,.012,.009,INK)
	for i in 3:
		_dot(x-.06+i*.06,.11,.084,.032,.058 if i==1 else .042,"ffad0a",30-i*30)


func _dress(x: float) -> void:
	var at := Vector3(x,0,.089)
	Felt.add(_art,Pantry.turned([0,130,82,107,61,27,121,-102,0,-102]),Pantry.plain(INK),at-Vector3.BACK*.018,Vector3(1,1,.28))
	var cloth := Felt.wrapped(Felt.Pattern.STRIPES,Tia.CREAM,Tia.BERRY,5)
	Felt.add(_art,Pantry.turned([0,120,70,103,49,27,108,-94,0,-94]),cloth,at,Vector3(1,1,.32),Vector3(0,18,0))
	for s: int in [-1,1]:
		_dot(x+s*.068,.076,.085,.03,.051,"bf2a66",s*32)
	_dot(x,.116,.121,.035,.023,CREAM)
	_dot(x,.021,.121,.06,.016,INK)
	_dot(x,-.094,.122,.113,.019,"bf2a66")


func _balloon(x: float, striped: bool) -> void:
	_dot(x,-.096,.076,.011,.068,INK,-12)
	_dot(x,-.063,.088,.029,.02,INK)
	if striped:
		_dot(x,.047,.066,.113,.122,INK)
		var cloth := Felt.wrapped(Felt.Pattern.STRIPES,Tia.CREAM,Tia.BERRY,5)
		Felt.add(_art,Felt.ball(.101),cloth,Vector3(x,.047,.09),Vector3(1,1.1,.4))
	else:
		_dot(x,.047,.086,.1,.108,"007779")
		for i in 4:
			_dot(x+.046*cos(i*PI/2+.4),.047+.052*sin(i*PI/2+.4),.109,.024,.024,CREAM)


func _dot(x: float,y: float,z: float,w: float,h: float,color: String,angle := 0.0) -> void:
	Felt.add(_art,Felt.ball(1),Pantry.plain(color),Vector3(x,y,z),Vector3(w,h,.023),Vector3(0,0,angle))


func _cloud(met: bool) -> void:
	for i in 2:
		_dot(-.16-i*.079,-.25-i*.083,0,.062-i*.024,.052-i*.021,CREAM)
	for layer in 2:
		if not met and layer == 0:
			continue
		var pad := .026 if layer==0 and met else 0.0
		var color := INK if pad else CREAM
		for i in 10:
			var a := TAU*i/10
			_dot(.242*cos(a),.113*sin(a),layer*.027,.125+pad,.116+pad,color)
		_dot(0,0,layer*.027,.32,.204,color)
	for i in 36:
		var a := TAU*i/36
		var r := .006*cos(10*a)
		_dot((.346+r)*cos(a),(.208+r)*sin(a),.045,.008,.024,INK,rad_to_deg(a)+(90 if met else 14*sin(i*4)))
	if met:
		for s in [-1,1]:
			_dot(.267+s*.026,-.15,.074,.049,.085,"ce2150",-s*36)
			_dot(.267+s*.027,-.18,.096,.005,.019,CREAM,-s*36)
	else:
		for i in 12:
			_dot(.255+.026*sin(i*.56),-.143-i*.016,.063,.011,.017,INK,42*cos(i*.56))


func go_away() -> void:
	if not _leaving:
		_age = 0
		_leaving = true


func _process(delta: float) -> void:
	if not visible:
		return
	var camera := get_viewport().get_camera_3d()
	if camera:
		global_basis = camera.global_basis.orthonormalized()
	if Pace.ticks(delta):
		_age += Pace.delta
		var size := 1-exp(-10*_age)*cos(24*_age)
		if _leaving:
			size = 1+.19*sin(_age*17)-pow(_age/.29,3)
			if size <= 0:
				hide()
		_art.scale = Vector3.ONE*maxf(.001,size)
