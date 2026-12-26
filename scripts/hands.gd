extends Node3D
const G=preload("res://scripts/geom.gd")
var right:Node3D
var left:Node3D
var right_arm:MeshInstance3D
var left_arm:MeshInstance3D
var skin:ShaderMaterial
var sleeve:ShaderMaterial
var cuff:ShaderMaterial
var nail:StandardMaterial3D
var grip_amount:=0.0
var reel_amount:=0.0
var catch_mode:=false

func setup() -> void:
	skin=G.gear_mat(5,Color(0.61,0.40,0.29),0.66)
	sleeve=G.gear_mat(4,Color(0.165,0.205,0.17),0.92)
	cuff=G.gear_mat(4,Color(0.09,0.105,0.09),0.94)
	nail=G.mat(Color(0.75,0.55,0.46),0.48)
	right=make_hand(1)
	left=make_hand(-1)
	right_arm=make_arm()
	left_arm=make_arm()
	G.layer_tree(self,4)
	visible=false

func make_hand(sign:int) -> Node3D:
	var root:=Node3D.new()
	add_child(root)
	# Wrist and palm: progressively shaped cross-sections, not assembled spheres.
	G.path(root,[Vector3(sign*0.042,-0.025,0.115),Vector3(sign*0.033,-0.024,0.080),Vector3(sign*0.025,-0.021,0.038),Vector3(sign*0.027,-0.025,-0.017),Vector3(sign*0.033,-0.021,-0.042)],[Vector2(0.026,0.020),Vector2(0.032,0.022),Vector2(0.038,0.024),Vector2(0.032,0.021),Vector2(0.011,0.010)],skin,20)
	# Four fingers curled around the grip, with rounded joints and tapered tips.
	for i in range(4):
		var z:=0.032-i*0.024
		var r:=0.0105-(0.0016 if i==3 else 0.0)
		var p:Array=[
			Vector3(sign*0.038,-0.030,z),
			Vector3(sign*0.014,-0.037,z-0.002),
			Vector3(-sign*0.014,-0.026,z-0.004),
			Vector3(-sign*0.021,-0.002,z-0.007),
			Vector3(-sign*0.010,0.013,z-0.009),
			Vector3(sign*0.003,0.015,z-0.010)
		]
		G.path(root,p,[r*1.04,r*1.04,r,r*0.89,r*0.78,r*0.52],skin,12)
		var n:=G.ball(root,Vector3(0.011,0.004,0.014),p[4]+Vector3(0,0.004,0),nail,12)
		n.rotation.z=sign*0.25
	# Thumb arcs across the top of the handle.
	G.path(root,[Vector3(sign*0.045,-0.009,0.065),Vector3(sign*0.042,0.014,0.038),Vector3(sign*0.024,0.028,0.012),Vector3(sign*0.003,0.024,-0.012),Vector3(-sign*0.009,0.015,-0.020)],[0.017,0.016,0.014,0.011,0.007],skin,16)
	G.ball(root,Vector3(0.014,0.005,0.016),Vector3(sign*0.001,0.027,-0.011),nail,14)
	G.path(root,[Vector3(sign*0.042,-0.025,0.106),Vector3(sign*0.045,-0.026,0.145)],[Vector2(0.029,0.024),Vector2(0.034,0.028)],cuff,18)
	return root

func make_arm() -> MeshInstance3D:
	return G.path(self,[Vector3(0,0,0),Vector3(0,0,0.13),Vector3(0,0,0.35),Vector3(0,0,0.70)],[Vector2(0.034,0.032),Vector2(0.045,0.042),Vector2(0.056,0.051),Vector2(0.069,0.061)],sleeve,22)

func place_arm(node:MeshInstance3D,wrist:Vector3,elbow:Vector3) -> void:
	var direction:=elbow-wrist
	var z:=direction.normalized()
	var x:=Vector3.UP.cross(z).normalized()
	if x.length()<0.1:x=Vector3.RIGHT
	var y:=z.cross(x).normalized()
	node.global_transform=Transform3D(Basis(x,y,z).scaled(Vector3(1,1,direction.length()/0.70)),wrist)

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
	visible=true
	right.visible=true
	left.visible=true
	right_arm.visible=true
	left_arm.visible=true
	var ct:=cam.global_transform
	var b:=ct.basis*Basis(Vector3.FORWARD,-0.35)
	right.global_transform=Transform3D(b,fish.global_position+ct.basis*Vector3(L*0.26,-L*0.11,0.035))
	left.global_transform=Transform3D(ct.basis*Basis(Vector3.FORWARD,0.42),fish.global_position+ct.basis*Vector3(-L*0.27,-L*0.085,0.035))
	place_arm(right_arm,right.global_transform*Vector3(0.042,-0.025,0.11),ct*Vector3(0.53,-0.72,0.04))
	place_arm(left_arm,left.global_transform*Vector3(-0.042,-0.025,0.11),ct*Vector3(-0.64,-0.68,0.04))

func release_catch() -> void:
	catch_mode=false
	visible=false
