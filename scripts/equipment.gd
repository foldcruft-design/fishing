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
		var r:=lerpf(.0056,.00085,pow(t,1.05))
		var m:Material=carbon if i<9 else lacquer
		if i>=42 and rod_index in [0,1,7]:m=blank_tip
		var endr:=r*0.985
		rod_segments.append(G.tube(rod_root,Vector3.ZERO,Vector3.UP,r,m,endr,20 if i<12 else 12))
	# Guide feet, wraps, ceramic inserts and polished ring frames.
	for i in ([14,21,27,32,36,39,41,43] if rod_index>=5 else [12,18,23,28,32,36,39,41,43]):
		var f:=float(i)/43.0
		var radius:=lerpf(0.015,.0025,f)
		var holder:=Node3D.new()
		rod_root.add_child(holder)
		var line_center:=Vector3(0,-radius-lerpf(.006,.001,f),0)
		var ring:=G.ring(holder,line_center,radius,lerpf(.0013,.0006,f),chrome)
		ring.rotation.x=PI/2
		var insert:=G.ring(holder,line_center,radius*0.89,lerpf(.001,.00055,f),black)
		insert.rotation.x=PI/2
		G.tube(holder,Vector3(0,0,-0.032),Vector3(-radius*0.75,-radius*0.60,0),.00085,metal)
		G.tube(holder,Vector3(0,0,-0.032),Vector3(radius*0.75,-radius*0.60,0),.00085,metal)
		G.tube(holder,Vector3(0,0,0.032),Vector3(0,-radius*0.32,0),.00085,metal)
		for dz in [-0.027,0.025]:
			var wrap:=G.ring(holder,Vector3(0,0,dz),lerpf(.0056,.00085,f),.00065,accent if rod_index!=5 else metal)
			wrap.rotation.x=PI/2
		guides.append(holder);guide_steps.append(i)
	build_reel(reel_index,rod_index,silver)
	build_lure(lure_index)
	G.layer_tree(rod_root,4)
	G.layer_tree(lure_node,4)
	rod_pose(0.0,0.39,-0.07)

func engraving(parent:Node3D,caption:String,p:Vector3,height:float,ink:Color,roll:=0.) -> void:
	var mark:=Label3D.new()
	mark.text=caption
	mark.font_size=54
	mark.pixel_size=height/54.
	mark.outline_size=0
	mark.modulate=ink
	mark.position=p
	mark.rotation.y=-PI/2
	mark.rotate_object_local(Vector3.BACK,roll)
	parent.add_child(mark)

# Parts in millimetres. The spindle is parallel to the blank, the handle axle is transverse.
func lathe(parent:Node3D,profile:Array,m:Material) -> void:
	var points:=[]
	var radii:=[]
	for pt in profile:
		points.append(Vector3(0,0,pt[0]*.001))
		radii.append(pt[1]*.001)
	G.path(parent,points,radii,m,48)

func build_reel(index:int,rod_index:int,silver:Material) -> void:
	reel_root=Node3D.new()
	rod_root.add_child(reel_root)
	var data:Dictionary=C.REELS[index]
	reel_size=[.915,.915,.935,1.,1.][index]
	ratio=data.ratio
	var housing:=G.gear_mat(3,Color("30333f"),.26,.59)
	var graphite:=G.gear_mat(3,Color("181921"),.22,.48)
	var anodized:=G.gear_mat(3,Color("c22235"),.23,.54)
	var gold:=G.gear_mat(3,Color("c5a771"),.21,.52)
	var trim:=gold if rod_index==5 else (anodized if rod_index==7 else chrome)
	var r:=float(rod_len*6./44.)*1000.
	var grip:Material=carbon if rod_index==5 else (cork if rod_index in [1,3] else black)
	lathe(reel_root,[[r-25,5],[r-19,10],[r-4,11],[r-1,10],[r,0]],grip)
	lathe(reel_root,[[r-5,11.1],[r-3,11.1]],trim)
	lathe(reel_root,[[-49,5],[-44,11],[-31,12],[-15,12],[12,11],[35,12],[58,13],[71,10],[73,5]],grip)
	for z in [-39,-21,48,64]:
		lathe(reel_root,[[z-2,11],[z-1,12.7],[z+1,12.7],[z+2,11]],trim)
	for z in [-32,55]:
		lathe(reel_root,[[z-7,12],[z-6,13],[z+6,13],[z+7,12]],housing)
		for j in range(3):
			lathe(reel_root,[[z-4+j*4,13.2],[z-3+j*4,13.2]],metal)
	var lettering:String=["CROSTAGE","CROSTAGE","CROSTAGE","CROSTAGE","CROSTAGE","BLACK STAR EXTRA TUNED","MIFINE   MICROBITE","CRAZY FISH   NANO ZERO"][rod_index]
	engraving(reel_root,lettering,Vector3(-.0058,0,-.106),.0064,Color("ebcc98"))
	engraving(reel_root,C.RODS[rod_index].name.split(" ")[-1],Vector3(-.0058,0,.108),.005,Color("d4d0c4"))
	var body:=Node3D.new()
	reel_root.add_child(body)
	body.scale=Vector3.ONE*reel_size
	G.ball(body,Vector3(.013,.008,.077),Vector3(0,-.012,0),graphite,28)
	G.path(body,[Vector3(0,-.012,0),Vector3(0,-.015,0),Vector3(0,-.021,0),Vector3(0,-.027,.001),Vector3(0,-.033,.004),Vector3(0,-.041,.014),Vector3(0,-.048,.023),Vector3(0,-.055,.028),Vector3(0,-.060,.027)],[Vector2(.007,.017),Vector2(.006,.010),Vector2(.005,.007),Vector2(.005,.006),Vector2(.005,.006),Vector2(.005,.006),Vector2(.007,.009),Vector2(.009,.013),Vector2(.01,.014)],housing,24)
	# Tapered magnesium-style casing with side inlays and a separate heel guard.
	var case_root:=Node3D.new()
	body.add_child(case_root)
	case_root.position.y=-.072
	G.path(case_root,[Vector3(0,0,-.006),Vector3.ZERO,Vector3(0,0,.016),Vector3(0,.001,.025),Vector3(0,-.002,.036),Vector3(0,-.006,.044),Vector3(0,-.008,.047)],[Vector2(.013,.014),Vector2(.016,.017),Vector2(.016,.020),Vector2(.015,.021),Vector2(.011,.016),Vector2(.008,.010),Vector2(.001,.002)],housing,32)
	for side in [-1,1]:
		var dir:Vector3=Vector3.RIGHT*side
		var axis:=Vector3(0,0,.019)
		G.path(case_root,[Vector3(side*.008,.018,.02),Vector3(side*.013,.011,.029),Vector3(side*.012,-.002,.036),Vector3(side*.009,-.010,.041),Vector3(side*.004,-.016,.039),Vector3(0,-.019,.025)],[.0004,.0011,.0015,.0029,.0038,.001],chrome,14)
		G.tube(case_root,axis+dir*.012,axis+dir*.017,.012,graphite,.010,32)
		G.tube(case_root,axis+dir*.017,axis+dir*.018,.0098,anodized,.0096,32)
		G.tube(case_root,axis+dir*.018,axis+dir*.021,.0085,metal,.0072,32)
		G.tube(case_root,axis+dir*.021,axis+dir*.022,.0069,graphite,.005,24)
	rotor=Node3D.new()
	case_root.add_child(rotor)
	lathe(rotor,[[-23,13],[-22,16],[-13,17],[-12,21],[-9,23],[-6,22],[-2,18],[0,13]],graphite)
	for side in [-1,1]:
		var edge:=Vector3(side*.031,0,-.039)
		G.path(rotor,[Vector3(side*.015,0,-.005),Vector3(side*.022,0,-.007),Vector3(side*.028,0,-.014),Vector3(side*.030,0,-.026),edge,edge+Vector3.FORWARD*.006],[Vector2(.005,.009),Vector2(.005,.011),Vector2(.004,.01),Vector2(.003,.007),Vector2(.004,.007),Vector2(.001,.001)],housing,24)
		G.path(rotor,[Vector3(side*.018,0,-.001),Vector3(side*.027,0,-.007),Vector3(side*.032,0,-.016),Vector3(side*.033,0,-.033)],[.0005,.0021,.0017,.00045],chrome,12)
		G.tube(rotor,edge,edge+Vector3.RIGHT*side*.006,.006,graphite,.0048,24)
		G.tube(rotor,edge+Vector3.RIGHT*side*.006,edge+Vector3.RIGHT*side*.007,.0022,metal,.002,6)
	var pts:=[]
	var wire:=[]
	for i in range(41):
		var a:=i*PI/40.
		pts.append(Vector3(.031*cos(a),.024*sin(a),-.039-.036*sin(a)))
		wire.append(.00086)
	G.path(rotor,pts,wire,chrome,12)
	G.tube(rotor,Vector3(-.031,0,-.039),Vector3(-.031,.006,-.047),.0042,metal,.0034,24)
	spool=Node3D.new()
	case_root.add_child(spool)
	spool.position.z=-.036
	lathe(spool,[[-22,0],[-21,22],[-19,23.5],[-17,20],[0,20],[2,23],[6,23.3],[16,23.5],[17,22.7],[17.1,17]],housing)
	lathe(spool,[[-22,21],[-21,23.6],[-19,23.65],[-18,23]],anodized)
	lathe(spool,[[-22,19],[-21.9,21.2]],chrome)
	lathe(spool,[[-26,0],[-25,12],[-23,16],[-21,17]],graphite)
	G.ball(spool,Vector3(.006,.026,.008),Vector3(0,0,-.025),metal,24)
	var braid:=G.gear_mat(7,Color("424956") if index==4 else Color("556752"),.58,.13)
	lathe(spool,[[-18,20],[-17,22.4],[-1,22.4],[0,20]],braid)
	for z in [2,13]:
		lathe(spool,[[z,23.55],[z+1.25,23.55]],anodized)
	var vents:=8 if index==4 else (12 if index<2 else 10)
	for j in range(vents):
		var a:=(j+.5)*TAU/vents
		var slot:=G.ball(spool,Vector3(.002,.003 if index==4 else .0018,.012),Vector3(.0232*cos(a),.0232*sin(a),.010),graphite)
		slot.rotation.z=a
	engraving(spool,data.size,Vector3(-.0238,0,.008),.0035,Color.WHITE,PI/2)
	handle=Node3D.new()
	case_root.add_child(handle)
	handle.position=Vector3(-.020,0,.019)
	var arm:float=data.arm*.001/reel_size
	G.tube(handle,Vector3.ZERO,Vector3.LEFT*.009,.0063,housing,.006,24)
	G.tube(handle,Vector3.LEFT*.007,Vector3.LEFT*.009,.0065,chrome,.006,24)
	for side in [-1,1]:
		var start:=Vector3(0,-.012,.013)
		G.tube(case_root,start+Vector3.RIGHT*side*.011,start+Vector3.RIGHT*side*.015,.0024,metal,.002,16)
		G.tube(case_root,start+Vector3.RIGHT*side*.015,start+Vector3.RIGHT*side*.016,.0015,graphite,.0014,6)

	G.path(handle,[Vector3.ZERO,Vector3(-.007,.001,0),Vector3(-.011,.006,0),Vector3(-.014,arm*.39,0),Vector3(-.020,arm*.72,0),Vector3(-.026,arm-.004,0),Vector3(-.029,arm,0)],[.007,.007,.005,.0046,.0036,.003,.0045],housing,24)
	G.tube(handle,Vector3(-.026,arm,0),Vector3(-.046,arm,0),.004,chrome,.003,24)
	knob=Node3D.new()
	handle.add_child(knob)
	knob.position=Vector3(-.046,arm,0)
	G.ball(knob,Vector3(.031,.017,.022) if index>=3 else Vector3(.026,.015,.020),Vector3.ZERO,black,32)
	G.tube(knob,Vector3(-.011,0,0),Vector3(-.014,0,0),.006,chrome,.005,24)
	G.tube(knob,Vector3(-.014,0,0),Vector3(-.016,0,0),.0038,graphite,.0033,20)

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
		var a:=angle-bend*pow(maxf(0.,(t-.17)/.83),1.85)
		var d:=dir*cos(a)+Vector3.UP*sin(a)
		var pt:=previous+d*step
		G.align_tube(rod_segments[i],previous-d*0.0006,pt+d*0.0006)
		rod_points.append(pt)
		if guide_idx<guide_steps.size() and i==guide_steps[guide_idx]:
			var guide:=guides[guide_idx]
			guide.transform=Transform3D(orientation(d),pt)
			var radius:=lerpf(0.015,.0025,float(i)/43.0)
			guide_points.append(guide.transform*Vector3(0,-radius-lerpf(.006,.001,i/43.),0))
			guide_idx+=1
		if i==6:
			reel_root.transform=Transform3D(orientation(d),previous)
		if i==5:
			grip_pose=Transform3D(orientation(d),previous)
		previous=pt
	tip=previous

func animate(cam:Camera3D,dt:float,bend:float,new_angle:float,new_yaw:float,turns:float,cranking:float,bob:float) -> void:
	var ct:=cam.global_transform
	origin=ct*Vector3(.197,-.218+bob,-.307)
	bend_speed+=(bend-bend_state)*84.*dt
	bend_speed*=exp(-dt*9.5)
	bend_state=clampf(bend_state+bend_speed*dt,-.27,1.7)
	angle_state=lerpf(angle_state,new_angle,1.-exp(-dt*16.))
	yaw_state=lerp_angle(yaw_state,new_yaw,1.-exp(-dt*18.))
	rod_pose(bend_state,angle_state,yaw_state)
	rot_phase=turns*TAU
	handle.rotation.x=rot_phase
	rotor.rotation.z=rot_phase*ratio
	spool.position.z=-.036+sin(rot_phase*1.3)*.0075
	hands.pose(cam,grip_pose,knob.global_position,1.,cranking,dt)

func draw_line(target:Vector3,slack:float,active:bool) -> void:
	line_mesh.clear_surfaces()
	if not active:return
	line_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	line_mesh.surface_add_vertex(spool.to_global(Vector3(-.022,0,-.009)))
	line_mesh.surface_add_vertex(rotor.to_global(Vector3(-.031,.006,-.047)))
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
	var near:=maxf(.42,fish.fish_length*1.13)
	fish.global_transform=Transform3D(ct.basis*Basis(Vector3.UP,0.13)*Basis(Vector3.FORWARD,-0.04),ct*Vector3(-.24*near,-.055*near,-near))
	fish.animate(phase,0.013)
	hands.show_catch(cam,fish,fish.fish_length)
func hide_fish() -> void:
	if is_instance_valid(fish):
		remove_child(fish);fish.queue_free()
	fish=null
	if is_instance_valid(hands):hands.release_catch()
