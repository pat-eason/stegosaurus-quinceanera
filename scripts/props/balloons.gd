class_name Balloons
extends Node3D

const DOT_COUNT := 5
const TIE := Vector3(0,.161,.223)
const MILK := Color("fff4d7")
const VIEW := Vector3(0,.8,.6)
var _body := Node3D.new()
var _striped := false
var _left := 3
var _speed := 0.0
var _floating := false
var _time := 0.0
var _flight := -1.0
var _goal: Vector3
var _spots: MultiMesh
var _starts: Array[Transform3D] = []
var _heads: Array[Node3D] = []
var _knots: Array[Vector3] = []
var _ages: Array[float] = [-1.,-1.,-1.]
var _skins: Array[Node3D] = []
var _stars: Array[Node3D] = []
var _bits: Array[MultiMesh] = []


static func create(kind: StringName) -> Balloons:
	var bunch := Balloons.new()
	bunch._striped = kind == &"stripes"
	bunch._build()
	return bunch


func _build() -> void:
	add_child(_body)
	Felt.contact_shadow(self,.18,TIE*Vector3.BACK)
	var thread := Felt.material(MILK,false)
	var berry := Felt.material(Tia.BERRY,false)
	Felt.add(_body,Pantry.turned([0,143,76,133,131,85,130,36,102,0,0,0],7,9),berry,TIE*Vector3.BACK)
	for s: int in [-1,1]:
		Felt.add(_body,Felt.hoop(.021,.042),thread,TIE+Vector3(.05*s,.014,0),Vector3(1.42,1,.85),Vector3(48,0,s*24))
		Felt.add(_body,Felt.pill(.012,.1),thread,TIE+Vector3(.029*s,-.023,.046),Vector3.ONE,Vector3(-56,0,s*26))
	Felt.button(_body,TIE+Vector3(0,0,.016),Vector3(37,0,0),.036,Color("ffbd25"))
	var places: Array[Vector3] = [Vector3(0,.912,-.185),Vector3(-.222,.737,.033),Vector3(.222,.739,.043)]
	if _striped:
		places = [Vector3(-.222,.898,-.138),Vector3(.222,.898,-.138),Vector3(0,.69,.119)]
	for i in 3:
		var knot := places[i]-Vector3.UP*.254
		_knots.append(knot)
		var last := TIE
		for j in range(1,21):
			var t := j/20.0
			var p := TIE.lerp(knot,t)+Vector3(sin(12*t+i),0,cos(12*t+i))*.055*sin(PI*t)
			var cord := Felt.add(_body,Felt.tube(.009,.009,p.distance_to(last)+.005),thread,(p+last)/2)
			cord.quaternion = Quaternion(Vector3.UP,(p-last).normalized())
			last = p
	Felt.merge(_body)
	for i in 3:
		_make_head(i,places[i])
	if not _striped:
		Pantry.batch(_body,Felt.ball(1),thread,_starts)
		_spots = (_body.get_child(-1) as MultiMeshInstance3D).multimesh


func _group(at: Vector3) -> Node3D:
	var node := Node3D.new()
	_body.add_child(node)
	node.position = at
	return node


func _make_head(i: int, at: Vector3) -> void:
	var head := _group(at)
	_heads.append(head)
	var color := Tia.BERRY if _striped else (Color("df8c0b") if i==0 else Color("007d80"))
	var cloth := Felt.material(color,false)
	var shell := Felt.wrapped(Felt.Pattern.STRIPES,Tia.CREAM,Tia.BERRY,5) if _striped else cloth
	var shape := Pantry.turned([0,236,78,224,150,184,202,115,218,43,208,-39,166,-130,93,-195,29,-225,0,-232])
	Felt.add(head,shape,shell,Vector3.ZERO,Vector3.ONE,Vector3(0,18,0))
	Felt.add(head,Felt.tube(.047,.016,.055),cloth,Vector3.DOWN*.243)
	Felt.merge(head)
	if not _striped:
		for j in DOT_COUNT:
			var a := TAU*j/4+.78+i*.24
			if i==0:
				a = TAU*j/4
			var n := VIEW if j==DOT_COUNT-1 else VIEW*.71+(Vector3.RIGHT*cos(a)+Vector3(0,.6,-.8)*sin(a))*.704
			var basis := Basis(Quaternion(Vector3.BACK,n.normalized()))
			_starts.append(Transform3D(basis*Basis.from_scale(Vector3(.059,.059,.016)),at+n*.215+Vector3.UP*.013))
	var skin := _group(_knots[i])
	_skins.append(skin)
	Felt.add(skin,Felt.tube(.016,.043,.048),cloth)
	for s: int in [-1,1]:
		Felt.add(skin,Felt.ball(.048),cloth,Vector3(s*.022,-.081,.01),Vector3(.81,1.72,.46),Vector3(-18,0,s*21))
	Felt.merge(skin)
	skin.hide()
	var star := _group(at)
	_stars.append(star)
	star.rotation.x = deg_to_rad(-53)
	for j in 9:
		var a := j*TAU/9
		var ray := Felt.add(star,Felt.tube(.095,.006,.254),Pantry.plain("ff9c10"))
		ray.transform = Transform3D(Basis(Vector3.BACK,a),Vector3.ZERO)*Pantry.pose(Vector3.UP*.183,Vector3.ZERO,Vector3(1,1,.32))
	Felt.add(star,Felt.ball(.16),Felt.material(MILK,false),Vector3.BACK*.025,Vector3(1,1,.26))
	Felt.merge(star)
	star.hide()
	Pantry.batch(_body,Felt.box(Vector3(.057,.087,.016)),cloth,[])
	_bits.append((_body.get_child(-1) as MultiMeshInstance3D).multimesh)


func boing(amount := -3.0) -> void:
	_speed += amount


func pop_next() -> bool:
	if _left == 0:
		return false
	_left -= 1
	_heads[_left].hide()
	if _spots and _flight < 0:
		_spots.visible_instance_count = _left*DOT_COUNT
	_burst(_left,0)
	return _left > 0


func _burst(i: int, t: float) -> void:
	_ages[i] = t if t < .95 else -1.
	var star := _stars[i]
	star.visible = t < .16
	star.scale = Vector3.ONE*(.72 if t < .08 else 1.23)
	star.rotation.z = 0 if t < .08 else .35
	var skin := _skins[i]
	skin.show()
	var fall := minf(1,t/.39)
	skin.rotation.x = -2.92*(1-fall*fall)-sin(19*t)*exp(-4*t)
	skin.scale.y = 1+.63*(1-fall)
	var bits := _bits[i]
	bits.instance_count = 9 if .08 <= t and t < .72 else 0
	for j in bits.instance_count:
		var a := TAU*j/9
		var p := _heads[i].position+Vector3(cos(a),sin(a)+.7,sin(a*3))*t*.99
		p.y = maxf(.04,p.y-2.81*t*t)
		bits.set_instance_transform(j,Pantry.pose(p,Vector3(t*510,j*47,t*360),Vector3.ONE*minf(1,(.72-t)*5)))


func shed_dots(world_point: Vector3) -> void:
	if _spots and _flight < 0:
		_goal = world_point
		_flight = 0


func lift_off() -> void:
	_floating = true


func regrow() -> void:
	_left = 3
	_time = 0
	_speed = 0
	_floating = false
	_body.transform = Transform3D.IDENTITY
	_flight = -1
	for i in 3:
		_heads[i].show()
		_stars[i].hide()
		_skins[i].hide()
		_bits[i].instance_count = 0
		_ages[i] = -1
	if _spots:
		_spots.visible_instance_count = -1
		for j in _starts.size():
			_spots.set_instance_transform(j,_starts[j])


func _process(delta: float) -> void:
	if Pace.ticks(delta):
		_step(Pace.delta)


func _step(dt: float) -> void:
	if _floating:
		_time += dt
		_body.position.y = .21*(1-exp(-6*_time))+.047*sin(4*_time)
		_body.rotation.z = .08*sin(3*_time)
	_speed = (_speed+(1-_body.scale.y)*dt*86)*exp(-8*dt)
	var h := clampf(_body.scale.y+_speed*dt,.68,1.03)
	_body.scale = Vector3(minf(1.014,1/sqrt(h)),h,1/sqrt(h))
	for i in 3:
		if _ages[i]>=0:
			_burst(i,_ages[i]+dt)
	if _flight >= 0 and _flight < 1.2:
		_flight += dt
		var target := _body.to_local(_goal)
		for j in _starts.size():
			var t := clampf((_flight-.028*j)/.79,0,1)
			var pose := _starts[j]
			pose.origin = pose.origin.lerp(target,t)+Vector3(.32*sin(j*4),.45+.073*(j%5),.19*cos(j))*sin(PI*t)
			pose.basis *= minf(1,(1-t)*8)
			_spots.set_instance_transform(j,pose)
		if _flight>=1.2:
			_spots.visible_instance_count = 0
