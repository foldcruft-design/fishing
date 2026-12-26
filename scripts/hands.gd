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

func setup() -> void:
	sleeve=G.gear_mat(4,Color(0.13,0.19,0.18),0.92)
	cuff=G.gear_mat(4,Color(0.06,0.08,0.08),0.76)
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
	var p:=Vector3(0.032,-0.033,0.101) if pose_name=="cup" else Vector3(0.043,-0.023,0.101)
	G.path(root,[p-Vector3(0,0,.009),p,p+Vector3(0,0,.024),p+Vector3(0,0,.05)],[Vector2(.039,.032),Vector2(.041,.033),Vector2(.040,.034),Vector2(.042,.036)],cuff,32)
	# A closed elastic cuff bridges the rotating sleeve at all wrist angles.
	G.ball(root,Vector3(.087,.077,.081),p+Vector3(0,0,.033),cuff,32)
	for z in [0.002,0.019,0.023]:
		var band:=G.ring(root,p+Vector3(0,0,z),.041,.0015,sleeve)
		band.rotation.x=PI/2
		band.scale.z=.82
	root.scale.x=side
	return root

func make_arm() -> MeshInstance3D:
	var pts:=[Vector3(0,0,-.013),Vector3(0,0,-.009)]
	var radii:=[.001,.031]
	for i in range(40):
		var t:=i/39.0
		pts.append(Vector3(0,0,t*.70))
		var r:=.04+.037*sqrt(t)+.0035*sin(t*78.)*exp(-t*3.)
		radii.append(Vector2(r,r*.92))
	return G.path(self,pts,radii,sleeve,28)

func place_arm(node:MeshInstance3D,wrist:Vector3,elbow:Vector3) -> void:
	var direction:=elbow-wrist
	var z:=direction.normalized()
	var x:=Vector3.UP.cross(z).normalized()
	if x.length()<0.1:x=Vector3.RIGHT
	var y:=z.cross(x).normalized()
	node.global_transform=Transform3D(Basis(x,y,z*direction.length()/0.70),wrist)

func pose(cam:Camera3D,grip:Transform3D,reel_knob:Vector3,active:float,reel_active:float,dt:float) -> void:
	grip_amount=lerpf(grip_amount,active,1.0-exp(-dt*12.0))
	reel_amount=lerpf(reel_amount,reel_active,1.0-exp(-dt*15.0))
	visible=grip_amount>0.04 and not catch_mode
	if not visible:return
	var ct:=cam.global_transform
	right.global_transform=grip
	right.position=right.position.lerp(to_local(ct*Vector3(0.55,-0.53,-0.45)),(1.0-grip_amount)*0.65)
	var l_basis:=grip.basis*Basis(Vector3.UP,0.24)
	var left_rest:=ct*Vector3(-0.23,-0.46,-0.55)
	var lp:=left_rest.lerp(reel_knob,reel_amount)
	left.global_transform=Transform3D(l_basis,lp)
	left.visible=reel_amount>0.05
	place_arm(right_arm,right.global_transform*Vector3(0.042,-0.025,0.13),ct*Vector3(0.72,-0.70,0.05))
	place_arm(left_arm,left.global_transform*Vector3(-0.042,-0.025,0.13),ct*Vector3(-0.62,-0.67,0.12))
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
