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
			_dot(.124,-.018,.08,.116,.111,"629947")
			for side in [-1,1]:
				_dot(.124+side*.049,.008,.107,.017,.026,INK)
			_dot(.124,-.065,.115,.106,.052,"a9d765")
			for side in [-1,1]:
				_dot(.124+side*.037,-.061,.14,.012,.009,INK)
			for i in 3:
				_dot(.064+i*.06,.11,.084,.032,.058 if i==1 else .042,"ffad0a",30-i*30)
		"far:flowers":
			_dot(.203,0,.082,.072,.079,"e02c3c")
			_dot(.182,.028,.106,.019,.014,CREAM)
		"walk":
			for i in 2:
				_dot(i*.18-.09,i*.096-.048,.08,.067,.11,INK,15-i*30)
				_dot(i*.18-.09,i*.096-.16,.08,.054,.028,INK)
	if wish.begins_with("far:"):
		for s in [-1,1]:
			for y in [-1,1]:
				_dot(s*.064,y*.025,.087,.015,.047,INK,s*y*46)
	Felt.merge(_art)
	if wish.ends_with(":flowers"):
		var flowers := FlowerVase.new()
		_art.add_child(flowers)
		flowers.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.43),Vector3(-.203,-.124,.107))
		flowers.set_process(false)
	elif wish.ends_with(":cake"):
		var cake := Cake.new()
		_art.add_child(cake)
		cake.position = Vector3(.078,-.154,.081)
		cake.scale = Vector3.ONE*.34
		cake.rotation.y = PI # The front of the cake is -Z.
		cake.set_process(false)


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
