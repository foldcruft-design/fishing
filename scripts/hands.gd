extends Node3D
const G=preload("res://scripts/geom.gd")
var right:Node3D
var left:Node3D
var right_arm:MeshInstance3D
var left_arm:MeshInstance3D
var grip_r:Node3D
var grip_l:Node3D
var cup_r:Node3D
var cup_l:Node3D
var sleeve:ShaderMaterial
var cuff:ShaderMaterial
var grip_amount:=0.0
var reel_amount:=0.0
var catch_mode:=false
const RIGHT_WRIST:=Vector3(.064,-.021,.08)
const LEFT_WRIST:=Vector3(-.06,-.027,.078)
var watch:Label3D
var watch_sec:=-1

func setup() -> void:
	sleeve=G.gear_mat(4,Color("364550"),0.92)
	cuff=G.gear_mat(4,Color("192127"),0.76)
	right=Node3D.new()
	left=Node3D.new()
	add_child(right)
	add_child(left)
	grip_r=make_hand(right,"grip",1)
	grip_l=make_hand(left,"crank",-1)
	cup_r=make_hand(right,"cup",1)
	cup_l=make_hand(left,"cup",-1)
	switch_pose(false)
	right_arm=make_arm()
	left_arm=make_arm()
	G.layer_tree(self,4)
	visible=false

func switch_pose(cupped:bool) -> void:
	grip_r.visible=not cupped
	grip_l.visible=not cupped
	cup_r.visible=cupped
	cup_l.visible=cupped

func make_hand(parent:Node3D,pose_name:String,side:int) -> Node3D:
	var root:=Node3D.new()
	parent.add_child(root)
	var material:=ShaderMaterial.new()
	material.shader=preload("res://shaders/glove.gdshader")
	material.set_shader_parameter("cupped",pose_name=="cup")
	var f:=FileAccess.open("res://assets/hd/"+pose_name+".glove",FileAccess.READ)
	if f:
		var nv:=f.get_32()
		var ni:=f.get_32()
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=f.get_buffer(nv*12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL]=f.get_buffer(nv*12).to_vector3_array()
		a[Mesh.ARRAY_INDEX]=f.get_buffer(ni*4).to_int32_array()
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		G.mesh(root,mesh,material)
	else:
		push_error("Missing mesh. Run python tools/gloves.py")
	material.set_shader_parameter("pinch",pose_name=="crank")
	if pose_name=="cup":
		root.scale.x=side
	return root

func watch_time(seconds:float) -> void:
	if not watch or watch_sec==int(seconds):return
	watch_sec=int(seconds)
	watch.text="%02d:%02d"%[(watch_sec/60)%100,watch_sec%60]

func wrist_trim(arm:MeshInstance3D,with_watch:bool) -> void:
	var rim:=G.gear_mat(3,Color("798588"),.39,.39)
	var strap:=G.gear_mat(2,Color("172127"),.73,.05)
	G.path(arm,[Vector3(0,0,-.025),Vector3(0,0,-.017),Vector3(0,0,.012),Vector3(0,0,.049)],[.024,.033,.036,.038],cuff,32)
	for z in [-.013,.003,.039]:
		var band:=G.ring(arm,Vector3(0,0,z),.033 if z<0 else (.036 if z<.01 else .039),.0014,strap)
		band.rotation.x=PI*.5
	if not with_watch:return
	G.tube(arm,Vector3(0,0,.008),Vector3(0,0,.034),.0375,strap,.039,32)
	var case:=Node3D.new()
	arm.add_child(case)
	case.position=Vector3(0,.035,.021)
	case.rotation.z=-.20
	G.tube(case,Vector3.ZERO,Vector3.UP*.009,.022,strap,.023,40)
	G.tube(case,Vector3.UP*.009,Vector3.UP*.011,.022,rim,.021,40)
	G.tube(case,Vector3.UP*.011,Vector3.UP*.012,.019,G.mat(Color("0a1417")),.019,40)
	for side in [-1,1]:
		G.tube(case,Vector3(side*.02,.005,0),Vector3(side*.024,.005,0),.0025,rim)
	watch=Label3D.new()
	case.add_child(watch)
	watch.rotation.x=-PI*.5
	watch.position=Vector3(0,.013,0)
	watch.font_size=42
	watch.pixel_size=.00021
	watch.outline_size=0
	watch.modulate=Color("cee9c3")
	watch_time(0.)

func make_arm() -> MeshInstance3D:
	var pts:=[]
	var radii:=[]
	for i in range(60):
		var t:=i/59.
		pts.append(Vector3(0,0,.031+t*.62))
		var fold:=sin(t*91.+sin(t*46.)*1.6)*.004+sin(t*147.)*.002
		var r:=.035+.021*smoothstep(.0,.06,t)+.028*sqrt(t)+fold*exp(-t*3.)
		radii.append(Vector2(r,r*.92))
	var arm:=G.path(self,pts,radii,sleeve,40)
	wrist_trim(arm,right_arm!=null)
	return arm

func place_arm(node:MeshInstance3D,wrist:Vector3,elbow:Vector3) -> void:
	var direction:=elbow-wrist
	var z:=direction.normalized()
	var x:=Vector3.UP.cross(z).normalized()
	if x.length()<0.1:x=Vector3.RIGHT
	var y:=z.cross(x).normalized()
	node.global_transform=Transform3D(Basis(x,y,z),wrist)

func pose(cam:Camera3D,grip:Transform3D,reel_knob:Vector3,active:float,reel_active:float,dt:float) -> void:
	grip_amount=lerpf(grip_amount,active,1.0-exp(-dt*12.0))
	reel_amount=lerpf(reel_amount,reel_active,1.0-exp(-dt*15.0))
	visible=grip_amount>0.04 and not catch_mode
	if not visible:return
	var ct:=cam.global_transform
	right.global_transform=grip
	right.position=right.position.lerp(to_local(ct*Vector3(0.55,-0.53,-0.45)),(1.0-grip_amount)*0.65)
	# Keep the pinch centred on the horizontal spindle while the crank turns.
	var l_basis:=grip.basis*Basis(Vector3.RIGHT,-.24)
	var left_rest:=ct*Vector3(-0.23,-0.46,-0.55)
	var lp:=left_rest.lerp(reel_knob,smoothstep(.05,.81,reel_amount))
	left.global_transform=Transform3D(l_basis,lp)
	left.visible=reel_amount>0.05
	place_arm(right_arm,right.global_transform*RIGHT_WRIST,ct*Vector3(0.72,-0.70,0.05))
	place_arm(left_arm,left.global_transform*LEFT_WRIST,ct*Vector3(-0.62,-0.67,0.12))
	left_arm.visible=left.visible

func show_catch(cam:Camera3D,fish:Node3D,L:float) -> void:
	catch_mode=true
	switch_pose(true)
	visible=true
	right.visible=true
	left.visible=true
	right_arm.visible=true
	left_arm.visible=true
	var ct:=cam.global_transform
	var b:=ct.basis*Basis(Vector3.FORWARD,-0.13)
	var depth:float=fish.body_depth
	right.global_transform=Transform3D(b,fish.global_position+ct.basis*Vector3(L*0.222,-depth*.97-.006,L*.05))
	left.global_transform=Transform3D(ct.basis*Basis(Vector3.FORWARD,0.15),fish.global_position+ct.basis*Vector3(-L*0.251,-depth*.86-.004,L*.04))
	place_arm(right_arm,right.global_transform*Vector3(0.032,-0.033,0.125),ct*Vector3(0.53,-0.72,0.04))
	place_arm(left_arm,left.global_transform*Vector3(-0.032,-0.033,0.125),ct*Vector3(-0.64,-0.68,0.04))

func release_catch() -> void:
	catch_mode=false
	switch_pose(false)
	visible=false
