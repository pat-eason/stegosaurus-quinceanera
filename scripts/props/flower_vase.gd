class_name FlowerVase
extends Node3D

var puffing: Array[Vector3] = []
var _body := Node3D.new()
var _flowers := Node3D.new()
var _petals: MultiMesh
var _flight := 2.0
var _gust := false
var _speed := 0.0
var _wait := 0.0
var _next := 0


func _ready() -> void:
	add_child(_body)
	Felt.contact_shadow(self,.26)
	Felt.add(_body,Pantry.turned([0,305,138,305,145,271,118,249,191,170,181,81,118,0]),Pantry.plain("247f91"))
	Felt.stitch_ring(_body,Vector3.UP*.284,.144,18,Vector3(.028,.011,.012))
	for i in 6:
		var patch := Node3D.new()
		_body.add_child(patch)
		patch.rotation.y = i*PI/3
		var at := Vector3(0,.146,.189)
		var tilt := Vector3(0,0,32 if i%2 else -27)
		Felt.add(patch,Felt.pill(.034,.15),Pantry.plain("ffcb8a"),at,Vector3(1,1,.39),tilt)
		Felt.add(patch,Felt.box(Vector3(.05,.05,.012)),Pantry.plain("fff0ca"),at+Vector3.BACK*.014,Vector3.ONE,tilt)
	for i in 7:
		var a := i*PI/3
		var head := Vector3(sin(a)*.183,.414+.034*(i%2),cos(a)*.183) if i < 6 else Vector3.UP*.507
		var stem := head-Vector3.UP*.24
		var green := Pantry.plain("568232")
		var stalk := Felt.add(_body,Felt.pill(.017,stem.length()),green,head-stem*.5)
		stalk.quaternion = Quaternion(Vector3.UP,stem.normalized())
		Felt.add(_body,Felt.leaf(.045,.18,.014),green,Vector3.UP*.29,Vector3.ONE,Vector3(63,i*60+25,0))
		for j in 3:
			var color: String = ["ef3874","ff81a1","cc2253"][j] if i == 6 else ("ffad10" if i%2 else "f87313")
			Felt.add(_flowers,Pantry.turned([0,38,69,26,105,4,89,-22,0,-30],6 if i==6 else 10,16),Pantry.plain(color),
				head+Vector3.UP*.024*j,Vector3.ONE*(1-.23*j),Vector3(19 if i < 6 else 8,j*32+i*60,0))
	Felt.merge(_body)
	_body.add_child(_flowers)
	Felt.merge(_flowers)
	var cloth := Pantry.plain("ffffff").duplicate() as ShaderMaterial
	cloth.set_shader_parameter(&"painted",true)
	Pantry.batch(self,Felt.ball(.053),cloth,[])
	_petals = (get_child(-1) as MultiMeshInstance3D).multimesh
	_petals.use_colors = true


func boing(amount := -3.0) -> void:
	_speed += amount


func puff_toward(world_point: Vector3) -> void:
	_puff(world_point,1.0)


func _puff(target: Vector3, size: float) -> void:
	var puff := Node3D.new()
	add_child(puff)
	puff.set_meta("goal",target)
	puff.set_meta("age",0.0)
	puff.set_meta("size",size)
	for i in 6:
		Felt.add(puff,Felt.ball(.078),Pantry.plain("ffdf32"),Vector3(cos(i*2.4),sin(i*2.4),i%2)*.071)
	Felt.merge(puff)
	puff.position.y = .53
	puff.scale = Vector3.ONE*size


func go_bald() -> void:
	burst()
	_gust = true


func burst() -> void:
	if not _flowers.visible:
		return
	_flowers.hide()
	_gust = false
	_flight = 0
	_petals.instance_count = 36
	for i in _petals.instance_count:
		_petals.set_instance_color(i,Color("ff79af") if i%5 == 0 else Color("ffb41c"))
	_scatter()
	boing()


func regrow() -> void:
	_flowers.show()
	_petals.instance_count = 0
	_flight = 2


func _scatter() -> void:
	for i in _petals.instance_count:
		var t := minf(1,_flight/(1.18+.13*(i%6)))
		var a := i*2.4
		var p := Vector3(cos(a),0,sin(a))*(.15+(1.2+.18*(i%4))*t)
		if _gust:
			p.z = p.z*.42-t*1.25
		p.y = lerpf(.46,.017,t)+t*(1-t)*(2.6+.55*(i%4))
		_petals.set_instance_transform(i,Pantry.pose(p,Vector3(540*t,i*51,0),Vector3(1.03,.36,1.61)))


func _process(delta: float) -> void:
	if Pace.ticks(delta):
		var dt := Pace.delta
		_speed += (1-_body.scale.y)*dt*86
		_speed *= exp(-8*dt)
		var h := clampf(_body.scale.y+_speed*dt,.68,1.03)
		_body.scale = Vector3(1/sqrt(h),h,1/sqrt(h))
		if _flight < 2:
			_flight += dt
			_scatter()
		if not puffing.is_empty() and _flowers.visible:
			_wait -= dt
			if _wait <= 0:
				_puff(puffing[_next%puffing.size()],.59)
				_next += 1
				_wait = .45
		for puff: Node3D in get_children():
			if not puff.has_meta("goal"):
				continue
			var t: float = puff.get_meta("age")+dt*.86
			puff.set_meta("age",t)
			puff.position = (Vector3.UP*.53).lerp(to_local(puff.get_meta("goal")),t)+Vector3(.071*sin(9*t),.25*sin(PI*t),0)
			puff.scale = Vector3.ONE*float(puff.get_meta("size"))*(1.48 if t>.89 else 1.0)
			if t>=1:
				puff.queue_free()
