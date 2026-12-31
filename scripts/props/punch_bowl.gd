class_name PunchBowl
extends Node3D

const SURFACE := 0.42
const PINK := "ed164b"
var _juice := Node3D.new()
var _fruit: Array[Node3D] = []
var _crest := Node3D.new()
var _shower: MultiMeshInstance3D
var _rain: MultiMesh
var _foam := Node3D.new()
var _time := 2.0
var _power := 1.0
var _air := 2.0


func _ready() -> void:
	Felt.contact_shadow(self, 1.05)
	Felt.add(self, Pantry.turned([0,24,940,24,946,8,0,8], 18, 45), Pantry.plain("248985"))
	Felt.stitch_ring(self, Vector3.UP * .027, .855, 42, Vector3(.077,.014,.018))
	Felt.add(self, Pantry.turned([680,395,714,545,760,550,770,502,660,214,410,80,430,30,0,30]), Pantry.plain("ffc6cf"))
	Felt.add(self, Pantry.turned([716,520,730,563,776,556,780,495,730,485], 20, 16), Pantry.plain("fff0d4"))
	for i in 12:
		var a := TAU * i / 12
		Felt.button(self, Vector3(sin(a)*.713,.331,cos(a)*.713), Vector3(110,30*i,0), .072, Color("ffad36"))
	var silver := Felt.shiny(Color("a4d5df"))
	Felt.add(self, Felt.hoop(.112,.144), silver, Vector3(.411,.446,-.22))
	Felt.add(self, Felt.pill(.042,.75), silver, Vector3(.731,.711,-.22), Vector3.ONE,Vector3(0,0,-38))
	Felt.add(self, Felt.ball(.073), Pantry.plain("258982"), Vector3(.95,.99,-.22))
	Felt.merge(self)
	add_child(_juice)
	_juice.position.y = SURFACE
	Felt.add(_juice, Felt.tube(.66,.707,.102), Felt.shiny(Color(PINK),.23), Vector3.DOWN*.051)
	for i in 5:
		var piece := Node3D.new()
		_juice.add_child(piece)
		_fruit.append(piece)
		piece.position = Vector3(sin(i*1.31-.7),0,cos(i*1.31-.7))*.46
		if i % 2 == 0:
			Felt.add(piece,Felt.tube(.146,.146,.052),Pantry.plain("ff8612"))
			Felt.add(piece,Felt.tube(.125,.125,.012),Pantry.plain("ffbe24"),Vector3.UP*.028)
			for j in 3:
				Felt.add(piece,Felt.box(Vector3(.249,.009,.015)),Pantry.plain("fff6ce"),Vector3.UP*.035,Vector3.ONE,Vector3(0,j*60,0))
		else:
			Felt.add(piece,Felt.ball(.084),Pantry.plain("940733"),Vector3.UP*.04)
			Felt.add(piece,Felt.pill(.012,.16),Pantry.plain("45532b"),Vector3(.03,.159,0),Vector3.ONE,Vector3(0,0,-22))
		Felt.merge(piece)
	add_child(_crest)
	_crest.position.y = SURFACE
	for i in 10:
		var arm := Node3D.new()
		_crest.add_child(arm)
		arm.rotation.y = TAU*i/10
		var h := .57 + .43*(i%2) + .11*sin(i*4.4)
		Felt.add(arm, Felt.ball(.19), Pantry.plain(PINK), Vector3(0,h*.42,.535),Vector3(1,h*3.2,.71),Vector3(39,0,0))
		var tip := Vector3(0,h*.85,.535+h*.35)
		Felt.add(arm,Felt.ball(.15),Pantry.plain("ff3961"),tip)
		Felt.add(arm,Felt.ball(.046),Pantry.plain("ffd4cc"),tip+Vector3(-.044,.111,.081),Vector3(1,.56,1.4))
	Felt.merge(_crest)
	_crest.hide()
	Pantry.batch(self,Felt.ball(.1),Pantry.plain(PINK),[])
	_shower = get_child(-1) as MultiMeshInstance3D
	_rain = _shower.multimesh
	add_child(_foam)
	for i in 3:
		Felt.add(_foam,Felt.ball(.09),Felt.shiny(Color("ff97b8"),.12),Vector3(i*.22-.22,0,.14*sin(i*4)))
	_foam.hide()


func splash(power := 1.0) -> void:
	_power = clampf(power,.12,1.6)
	_time = 0
	_rain.instance_count = 16 if _power >= .25 else 0
	_pose()


## Keeps falling punch out of a close-up. What has landed stays landed.
func screen_off(hidden: bool) -> void:
	_shower.visible = not hidden


func dry() -> void:
	_shower.show()
	_time = 2
	_rain.visible_instance_count = -1
	_rain.instance_count = 0
	_air = 2
	_foam.hide()
	_pose()


func bubble() -> void:
	_air = 0
	_foam.show()
	_bubbles()


func _process(delta: float) -> void:
	if Pace.ticks(delta):
		if _time < 1.5:
			_time += Pace.delta
			_pose()
		if _air < 1.2:
			_air += Pace.delta
			_bubbles()


func _bubbles() -> void:
	for i in 3:
		var bead := _foam.get_child(i) as Node3D
		var t := (_air-i*.19)/.73
		bead.visible = t >= 0 and t < 1
		bead.position.y = SURFACE + .52*t
		bead.scale = Vector3.ONE * (1.47 if t > .85 else .81+.24*t)


func _pose() -> void:
	var lift := clampf(minf(.32+_time*5,2.25-_time*5),.001,1)
	_crest.visible = _time < .45
	_crest.scale = Vector3(1,lift*_power,1)
	_juice.rotation.z = .088*sin(_time*17)*maxf(0,1-_time)
	for i in _fruit.size():
		var t := clampf((_time-.08)/(1.24 if i == 0 else .73+.061*i),0,1)
		_fruit[i].position.y = 4*t*(1-t)*_power*(2.12 if i == 0 else .99+.24*(i%3))
		_fruit[i].rotation.x = TAU*t
		_fruit[i].rotation.z = sin(PI*t)*.72
	for i in _rain.instance_count:
		# One last fat drop lands late.
		var t := clampf((_time-.31)/(1.16 if i == 0 else .66+.12*(i%4)),0,1)
		var a := TAU*i/16 + .09*sin(i*2.2)
		var pos := Vector3(sin(a),0,cos(a)) * (.74+t*(.45+.22*(i%5))*maxf(.73,_power))
		pos.y = lerpf(.94,.021,t)+4*t*(1-t)*(1.52 if i == 0 else .51+.19*(i%3))*_power
		var radius := 1.64 if i == 0 else .7+.23*(i%4)
		var size := Vector3(.86,1.48,.86)*radius if t < 1 else Vector3(1.68*radius,.19,1.25*radius)
		var tilt := Vector3(145*t+31,rad_to_deg(a),0) if t < 1 else Vector3.ZERO
		_rain.set_instance_transform(i,Pantry.pose(pos,tilt,size))
	_rain.visible_instance_count = 16 if _time >= .31 and _rain.instance_count else 0
