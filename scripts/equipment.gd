extends Node3D
const G=preload("res://scripts/geom.gd")
const C=preload("res://scripts/catalog.gd")
const Fish=preload("res://scripts/fish_model.gd")
const Hands=preload("res://scripts/hands.gd")
var rod_segments:Array[MeshInstance3D]=[]
var guides:Array[Node3D]=[]
var guide_steps:Array[int]=[]
var guide_points:Array[Vector3]=[]
var ratio:=5.1
var rod_root:Node3D
var reel_root:Node3D
var handle:Node3D
var knob:Node3D
var rotor:Node3D
var spool:Node3D
var lure_node:Node3D
var line:MeshInstance3D
var line_mesh:=ImmediateMesh.new()
var fish:Node3D
var hands:Node3D
var rod_len:=3.66
var origin:=Vector3(0.75,1.22,4.35)
var rest_origin:=Vector3(.44,1.32,4.78)
var tip:=Vector3.ZERO
var angle:=0.39
var rod_yaw:=-0.07
var rod_color:=Color(0.15,0.2,0.2)
var metal:Material
var black:Material
var cloth:Material
var line_mat:StandardMaterial3D
var cork:Material
var carbon:Material
var chrome:Material
var rod_points:Array[Vector3]=[]
var grip_pose:=Transform3D.IDENTITY
var grip_state:=0.0
var bend_state:=0.0
var bend_speed:=0.0
var angle_state:=0.35
var yaw_state:=-0.07
var rot_phase:=0.0
var reel_size:=1.0


func setup(r:=0,re:=0,f:=0) -> void:
	metal=G.gear_mat(3,Color(0.46,0.49,0.49),0.31,0.69)
	chrome=G.gear_mat(3,Color(0.77,0.78,0.76),0.19,0.72)
	black=G.gear_mat(2,Color(0.045,0.051,0.047),0.82)
	cloth=G.gear_mat(4,Color(0.19,0.23,0.16),0.92)
	cork=G.gear_mat(1,Color(0.65,0.49,0.30),0.87)
	line_mat=G.mat(Color(0.64,0.70,0.63),0.55)
	line_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	line=G.mesh(self,line_mesh,line_mat)
	line.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rebuild(r,re,f)
	hands=Hands.new()
	add_child(hands)
	hands.setup()
	G.layer_tree(self,4)

func rebuild(rod_index:int,reel_index:int,lure_index:int) -> void:
	for n in [rod_root,lure_node]:
		if is_instance_valid(n):
			remove_child(n);n.queue_free()
	rod_segments.clear()
	guides.clear()
	guide_steps.clear()
	guide_points.clear()
	rod_root=Node3D.new()
	add_child(rod_root)
	rod_len=C.RODS[rod_index].length
	rod_color=C.RODS[rod_index].color
	carbon=G.gear_mat(0,rod_color.darkened(0.22),0.32,0.22)
	var lacquer:=G.gear_mat(0,rod_color,0.29,0.26)
	var accent:=G.mat(Color(0.91,0.41,0.08) if rod_index<2 else Color(0.70,0.10,0.09),0.39)
	var blank_tip:=G.mat(Color(0.92,0.45,0.07),0.48)
	var silver:=G.mat(Color(0.70,0.71,0.67),0.25,0.72)
	var segments:=44
	for i in range(segments):
		var t:=float(i)/segments
		var dist:=t*rod_len
		var r:=lerpf(0.008,0.0014,pow(t,0.85))
		var m:Material=carbon
		if dist<.066:r=.019;m=black
		elif dist<.15:r=.009;m=lacquer
		elif dist<.27:r=.017;m=black if rod_index%2==0 else cork
		elif dist<.35:r=.015;m=metal if i==6 else black
		elif dist<.40:r=.012;m=black
		elif i in [9,20,36,41]:m=accent
		elif i>=42:m=blank_tip
		var endr:=r*0.985
		rod_segments.append(G.tube(rod_root,Vector3.ZERO,Vector3.UP,r,m,endr,20 if i<12 else 12))
	# Guide feet, wraps, ceramic inserts and polished ring frames.
	for i in [10,16,21,26,30,34,37,40,43]:
		var f:=float(i)/43.0
		var radius:=lerpf(0.024,0.0045,f)
		var holder:=Node3D.new()
		rod_root.add_child(holder)
		var line_center:=Vector3(0,-radius-lerpf(0.010,0.004,f),0)
		var ring:=G.ring(holder,line_center,radius,lerpf(0.0028,0.0016,f),chrome)
		ring.rotation.x=PI/2
		var insert:=G.ring(holder,line_center,radius*0.89,lerpf(0.0021,0.0011,f),black)
		insert.rotation.x=PI/2
		G.tube(holder,Vector3(0,0,-0.032),Vector3(-radius*0.75,-radius*0.60,0),0.0029,metal)
		G.tube(holder,Vector3(0,0,-0.032),Vector3(radius*0.75,-radius*0.60,0),0.0029,metal)
		G.tube(holder,Vector3(0,0,0.032),Vector3(0,-radius*0.32,0),0.0032,metal)
		for dz in [-0.027,0.025]:
			var wrap:=G.ring(holder,Vector3(0,0,dz),lerpf(0.008,0.002,f),0.0017,accent)
			wrap.rotation.x=PI/2
		guides.append(holder);guide_steps.append(i)
	build_reel(reel_index,rod_index,silver)
	build_lure(lure_index)
	G.layer_tree(rod_root,4)
	G.layer_tree(lure_node,4)
	rod_pose(0.0,0.39,-0.07)

func build_reel(index:int,rod_index:int,silver:Material) -> void:
	reel_root=Node3D.new()
	rod_root.add_child(reel_root)
	reel_size=.69+index*.034
	ratio=C.REELS[index].ratio
	var S:=reel_size
	var housing:=G.gear_mat(3,Color(0.095,0.12,0.12),0.30,0.56)
	var gold:=G.gear_mat(3,Color(0.60,0.40,0.15) if index%2==0 else Color(.71,.14,.08),0.25,0.68)
	# Reel seat, lock rings and foot.
	for j in range(9):
		var m:=metal if j%2==0 else black
		var ring:=G.ring(reel_root,Vector3(0,0,0.045-j*0.014),0.021,0.002,m)
		ring.rotation.x=PI/2
	G.path(reel_root,[Vector3(0,0,0.035),Vector3(0,-0.038,0.034),Vector3(0,-0.084,0.051),Vector3(0,-0.115,0.064)],[Vector2(0.017,0.026),Vector2(0.015,0.017),Vector2(0.018,0.021),Vector2(0.027,0.025)],housing,18)
	G.ball(reel_root,Vector3(0.109,0.128,0.147)*S,Vector3(0,-0.108,0.047)*S,housing,32)
	# Smooth taper and stepped front rotor.
	G.path(reel_root,[Vector3(0,-0.112,0.074)*S,Vector3(0,-0.110,0.016)*S,Vector3(0,-0.108,-0.027)*S],[Vector2(0.040,0.047)*S,Vector2(0.049,0.050)*S,Vector2(0.051,0.046)*S],housing,32)
	for sign in [-1,1]:
		var hub:=G.tube(reel_root,Vector3(sign*0.038,-0.112,0.050)*S,Vector3(sign*0.055,-0.112,0.050)*S,0.035*S,metal,0.033*S,24)
		G.ball(reel_root,Vector3(0.013,0.047,0.047)*S,Vector3(sign*0.056,-0.112,0.050)*S,black,20)
		for j in range(4):
			var a:=j*TAU/4
			G.ball(reel_root,Vector3(0.006,0.007,0.007)*S,Vector3(sign*0.059,-0.112+cos(a)*0.024,0.050+sin(a)*0.024)*S,silver,10)
	rotor=Node3D.new()
	reel_root.add_child(rotor)
	rotor.position=Vector3(0,-0.108,-0.028)*S
	G.tube(rotor,Vector3(0,0,0.016)*S,Vector3(0,0,-0.025)*S,0.052*S,housing,0.057*S,32)
	for sign in [-1,1]:
		G.path(rotor,[Vector3(sign*0.039,0,0.018)*S,Vector3(sign*0.067,0,-0.009)*S,Vector3(sign*0.071,0,-0.064)*S],[0.012*S,0.013*S,0.009*S],housing,16)
		G.ball(rotor,Vector3(0.022,0.025,0.025)*S,Vector3(sign*0.068,0,-0.063)*S,metal,16)
	var bailpts:Array=[]
	var bailrs:Array=[]
	for i in range(29):
		var a:=i/28.0*PI
		bailpts.append(Vector3(cos(a)*0.069,sin(a)*0.069,-0.066-sin(a)*0.012)*S)
		bailrs.append(0.0031*S)
	G.path(rotor,bailpts,bailrs,chrome,12)
	G.tube(rotor,Vector3(-0.070,-0.009,-0.062)*S,Vector3(-0.070,0.010,-0.062)*S,0.010*S,gold,0.010*S,20)
	spool=Node3D.new()
	reel_root.add_child(spool)
	spool.position=Vector3(0,-0.108,-0.051)*S
	var linecolor:=G.gear_mat(3,Color(0.26,0.34,0.24),0.62,0.04)
	G.tube(spool,Vector3(0,0,0.013)*S,Vector3(0,0,-0.060)*S,0.041*S,metal,0.043*S,32)
	G.tube(spool,Vector3(0,0,-0.005)*S,Vector3(0,0,-0.055)*S,0.047*S,linecolor,0.047*S,40)
	for j in range(22):
		var wrap:=G.ring(spool,Vector3(0,0,-0.006-j*0.0021)*S,0.047*S,0.00052*S,linecolor);wrap.rotation.x=PI/2
	for z in [-0.058,0.006]:
		G.tube(spool,Vector3(0,0,z)*S,Vector3(0,0,z-0.007)*S,0.056*S,gold,0.054*S,40)
	G.tube(spool,Vector3(0,0,-0.064)*S,Vector3(0,0,-0.077)*S,0.032*S,black,0.026*S,32)
	for j in range(15):
		var a:=j*TAU/15
		G.ball(spool,Vector3(0.010,0.008,0.006)*S,Vector3(cos(a)*0.045,sin(a)*0.045,-0.065)*S,black,10)
	handle=Node3D.new()
	reel_root.add_child(handle)
	handle.position=Vector3(-0.058,-0.112,0.05)*S
	G.path(handle,[Vector3.ZERO,Vector3(-0.034,0.014,0.002)*S,Vector3(-0.047,0.059,0.016)*S,Vector3(-0.071,0.064,0.018)*S],[0.010*S,0.009*S,0.008*S,0.008*S],chrome,14)
	handle.scale=Vector3(1.,float(C.REELS[index].arm)/44.,1.)
	knob=Node3D.new()
	handle.add_child(knob)
	knob.position=Vector3(-0.095,0.064,0.018)*S
	G.ball(knob,Vector3(0.063,0.037,0.044)*S,Vector3.ZERO,black,24)
	var mark:=Label3D.new()
	mark.text=C.REELS[index].size
	mark.font_size=42
	mark.pixel_size=0.00029
	mark.modulate=Color(0.82,0.79,0.63)
	mark.position=Vector3(0,-0.109,0.125)*S
	reel_root.add_child(mark)

func build_lure(idx:int) -> void:
	lure_node=Node3D.new()
	add_child(lure_node)
	var l:Dictionary=C.LURES[idx]
	var paint:=G.mat(Color(l.tint),.24,.32)
	var body:=G.ball(lure_node,Vector3(.013,.015,.048),Vector3.ZERO,paint,24)
	if l.kind in [0,3]:
		body.scale=Vector3(.016,.004,.029)
		body.rotation.x=.44
		G.tube(lure_node,Vector3(0,0,-.023),Vector3(0,0,.023),.001,chrome)
		G.ball(lure_node,Vector3(.008,.008,.015),Vector3(0,0,.014),metal)
	elif l.kind==1:
		G.ball(lure_node,Vector3.ONE*.013,Vector3(0,0,-.021),metal)
		G.path(lure_node,[Vector3(0,0,.014),Vector3(0,.005,.034),Vector3(.003,.002,.048)],[.005,.002,.006],paint,10)
	else:
		for side in [-1,1]:
			G.ball(lure_node,Vector3.ONE*.004,Vector3(.005*side,.003,-.012),black)
		if l.kind==2:G.box(lure_node,Vector3(.013,.002,.016),Vector3(0,-.004,-.024),chrome).rotation.x=-.48
	for side in [-1,1]:
		G.path(lure_node,[Vector3(0,0,.019),Vector3(0,0,.032),Vector3(.005*side,-.002,.036),Vector3(.009*side,-.002,.031),Vector3(.008*side,0,.025)],[.0007,.0007,.0007,.0006,.0001],chrome,8)

func orientation(dir:Vector3) -> Basis:
	var z:=-dir.normalized()
	var x:=Vector3.UP.cross(z).normalized()
	if x.length()<0.01:x=Vector3.RIGHT
	return Basis(x,z.cross(x).normalized(),z)

func rod_pose(bend:float,new_angle:float,new_yaw:float) -> void:
	angle=new_angle
	rod_yaw=new_yaw
	var dir:=Vector3(-sin(rod_yaw),0,-cos(rod_yaw))
	var previous:=origin
	var step:=rod_len/rod_segments.size()
	rod_points.clear()
	guide_points.clear()
	rod_points.append(origin)
	var guide_idx:=0
	for i in range(rod_segments.size()):
		var t:=(i+0.5)/rod_segments.size()
		var a:=angle-bend*pow(t,1.9)
		var d:=dir*cos(a)+Vector3.UP*sin(a)
		var pt:=previous+d*step
		G.align_tube(rod_segments[i],previous-d*0.0006,pt+d*0.0006)
		rod_points.append(pt)
		if guide_idx<guide_steps.size() and i==guide_steps[guide_idx]:
			var guide:=guides[guide_idx]
			guide.transform=Transform3D(orientation(d),pt)
			var radius:=lerpf(0.024,0.0045,float(i)/43.0)
			guide_points.append(guide.transform*Vector3(0,-radius-0.006,0))
			guide_idx+=1
		if i==6:
			reel_root.transform=Transform3D(orientation(d),previous)
		if i==4:
			grip_pose=Transform3D(orientation(d),previous)
		previous=pt
	tip=previous

func animate(cam:Camera3D,dt:float,bend:float,new_angle:float,new_yaw:float,turns:float,cranking:float,bob:float) -> void:
	var ct:=cam.global_transform
	origin=ct*Vector3(.213,-.297+bob,-.40)
	bend_speed+=(bend-bend_state)*84.*dt
	bend_speed*=exp(-dt*9.5)
	bend_state=clampf(bend_state+bend_speed*dt,-.27,1.7)
	angle_state=lerpf(angle_state,new_angle,1.-exp(-dt*16.))
	yaw_state=lerp_angle(yaw_state,new_yaw,1.-exp(-dt*18.))
	rod_pose(bend_state,angle_state,yaw_state)
	rot_phase=turns*TAU
	handle.rotation.x=rot_phase
	rotor.rotation.z=rot_phase*ratio
	spool.position.z=-.051*reel_size+sin(rot_phase*1.3)*.016*reel_size
	hands.pose(cam,grip_pose,knob.global_position,1.,cranking,dt)

func draw_line(target:Vector3,slack:float,active:bool) -> void:
	line_mesh.clear_surfaces()
	if not active:return
	line_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	line_mesh.surface_add_vertex(spool.global_position if is_instance_valid(spool) else origin)
	for point in guide_points:line_mesh.surface_add_vertex(point)
	var start:=guide_points.back() as Vector3 if not guide_points.is_empty() else tip
	for i in range(1,33):
		var t:=i/32.0
		var p:=start.lerp(target,t)
		p.y-=sin(t*PI)*slack
		line_mesh.surface_add_vertex(p)
	line_mesh.surface_end()

func show_fish(id:int,weight:float) -> void:
	hide_fish()
	fish=Fish.new()
	add_child(fish)
	fish.create(id,weight)
	fish.position=Vector3(-0.15,1.43,3.6)
func present_fish(cam:Camera3D,phase:float) -> void:
	if not is_instance_valid(fish):return
	var ct:=cam.global_transform
	var near:=maxf(0.60,fish.fish_length*1.48)
	fish.global_transform=Transform3D(ct.basis*Basis(Vector3.UP,0.13)*Basis(Vector3.FORWARD,-0.04),ct*Vector3(-0.18,-0.13,-near))
	fish.animate(phase,0.013)
	hands.show_catch(cam,fish,fish.fish_length)
func hide_fish() -> void:
	if is_instance_valid(fish):
		remove_child(fish);fish.queue_free()
	fish=null
	if is_instance_valid(hands):hands.release_catch()
