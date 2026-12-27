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
var seat:=.255
var flex_shape:=1.8
var bend_state:=0.0
var bend_speed:=0.0
var angle_state:=0.35
var yaw_state:=-0.07
var rot_phase:=0.0
var reel_size:=1.0
var tip_tangent:=Vector3.FORWARD
var tip_yaw:=0.
var sweep:=0.
var roller:Node3D
var drag_knob:Node3D
var bail_flip:Node3D
var load_target:=Vector3.ZERO
var tracking:=false
var taut:=false
var arc:=0.
var clutch_setting:=.48
var bail_open:=0.
var line_entry:=Vector3.ZERO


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
	var profile:Array=C.PROFILES[rod_index]
	seat=float(profile[0])*.001
	flex_shape=profile[2]
	var butt:=float(profile[1])*.0005
	var end:=.00048+.00004*float(C.RODS[rod_index].test)
	var accent:=G.gear_mat(3,Color(profile[3]),.27,.42)
	var blank_tip:=G.mat(Color(0.92,0.45,0.07),0.48)
	var silver:=G.mat(Color(0.70,0.71,0.67),0.25,0.72)
	var segments:=44
	for i in range(segments):
		var t:=float(i)/segments
		var dist:=t*rod_len
		var r:=lerpf(butt,end,pow(t,1.05))
		var m:Material=carbon if i<9 else lacquer
		if i>=42 and rod_index in [0,1]:m=blank_tip
		var endr:=lerpf(butt,end,pow(float(i+1)/segments,1.05))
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
			var wrap:=G.ring(holder,Vector3(0,0,dz),lerpf(butt,end,f),.00054,accent)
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
	var spec:Array=C.PROFILES[rod_index]
	var trim:=G.gear_mat(3,Color(spec[3]),.22,.58)
	var r:=float(spec[0])
	var eva:=G.gear_mat(2,Color("28292d"),.75,.04)
	var woven:=G.gear_mat(8,Color("3c4148"),.25,.36)
	var clamps:=[]
	match rod_index:
		8: # Long Air, 200 mm continuous woven tube including the locking collars
			lathe(reel_root,[[-45,4],[-41,9],[-36,10],[r-4,9.3],[r-1,8.8],[r,.1]],woven)
			clamps=[-31,34]
			lathe(reel_root,[[r-4,9.5],[r-2,9.5],[r,8.5],[r+1,.1]],graphite)
		7: # Zero, exposed carbon between the short seat and rear EVA bulb
			lathe(reel_root,[[-40,3],[-37,9],[-30,10.6],[-20,10],[18,10],[33,11.3],[44,10],[48,4]],eva)
			lathe(reel_root,[[r-44,3],[r-40,8],[r-23,9.5],[r-8,11],[r-2,9],[r,.1]],eva)
			lathe(reel_root,[[r-42,7],[r-39,8.4],[r-37,8.5]],trim)
			clamps=[-23,26]
		5:
			lathe(reel_root,[[-46,4],[-43,9.8],[-34,11],[27,11],[42,10],[46,4]],woven)
			lathe(reel_root,[[r-19,4],[r-17,9],[r-3,10],[r,.1]],graphite)
			clamps=[-36,34]
		6:
			lathe(reel_root,[[-62,4],[-60,8],[-42,12],[32,11],[58,13],[71,11],[76,4]],eva)
			lathe(reel_root,[[r-65,4],[r-61,9],[r-16,13],[r-5,13],[r,.1]],eva)
			clamps=[-42,42,61]
		_:
			var fore:float=[50.,54.,60.,65.,72.][rod_index]
			var tail:float=[42.,54.,77.,63.,92.][rod_index]
			var width:=11.+rod_index*.45
			lathe(reel_root,[[-fore,5],[-fore+4,width-2],[-38,width],[-15,11],[24,11],[fore+9,width],[fore+21,10],[fore+23,5]],eva)
			lathe(reel_root,[[r-tail,5],[r-tail+4,10],[r-15,width+1],[r-5,width],[r,.1]],eva)
			clamps=[-34,34,fore+6]
			for j in range(rod_index+1):
				lathe(reel_root,[[r-14-j*4,width+1.3],[r-13-j*4,width+1.3]],graphite)
	for z in clamps:
		var w:=11. if rod_index==8 else (11.8 if rod_index in [5,7] else 13.7)
		lathe(reel_root,[[z-8,9],[z-6,w],[z+6,w],[z+8,9]],housing)
		for j in [-5,-3,3,5]:
			lathe(reel_root,[[z+j-.42,w+.23],[z+j+.42,w+.23]],trim if abs(j)==5 else graphite)
	lathe(reel_root,[[r-6,9.9],[r-4,10.1]],trim)
	var lettering:String=["CROSTAGE   S702UL","CROSTAGE   S762UL","CROSTAGE   S792UL","CROSTAGE   T732L","CROSTAGE   T762ML","BLACK STAR EXTRA TUNED","MIFINE   MICROBITE","CRAZY FISH   NANO ZERO","CRAZY FISH   NANO LONG AIR"][rod_index]
	var radius:=float(spec[1])*.00047
	engraving(reel_root,lettering,Vector3(-radius,0,-.116),.0056,Color("ebcc98") if rod_index==5 else Color("dedfdf"))
	engraving(reel_root,"%.1f – %.1f g"%[C.RODS[rod_index].low,C.RODS[rod_index].test],Vector3(-radius,0,-.185),.0042,Color(spec[3]))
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
	# Both pivots sit on the same transverse axis.
	bail_flip=Node3D.new()
	rotor.add_child(bail_flip)
	bail_flip.position.z=-.039
	var pts:=[]
	var wire:=[]
	for i in range(41):
		var a:=i*PI/40.
		pts.append(Vector3(.031*cos(a),.024*sin(a),-.036*sin(a)))
		wire.append(.00086)
	G.path(bail_flip,pts,wire,chrome,12)
	G.tube(rotor,Vector3(-.031,0,-.039),Vector3(-.031,.006,-.047),.0042,metal,.0034,24)
	roller=Node3D.new()
	rotor.add_child(roller)
	roller.position=Vector3(-.031,.006,-.047)
	for j in [-1,0,1]:
		var start:=Vector3(0,j*.0021-.001,0)
		G.tube(roller,start,start+Vector3.UP*.002,.0028 if j==0 else .0038,chrome if j==0 else anodized,-1.,18)
	spool=Node3D.new()
	case_root.add_child(spool)
	spool.position.z=-.036
	lathe(spool,[[-22,0],[-21,22],[-19,23.5],[-17,20],[0,20],[2,23],[6,23.3],[16,23.5],[17,22.7],[17.1,17]],housing)
	lathe(spool,[[-22,21],[-21,23.6],[-19,23.65],[-18,23]],anodized)
	lathe(spool,[[-22,19],[-21.9,21.2]],chrome)
	lathe(spool,[[-26,0],[-25,12],[-23,16],[-21,17]],graphite)
	drag_knob=Node3D.new()
	spool.add_child(drag_knob)
	lathe(drag_knob,[[-29,.1],[-28,8],[-26,11],[-25,12]],graphite)
	G.ball(drag_knob,Vector3(.006,.026,.008),Vector3(0,0,-.027),metal,24)
	for j in range(14):
		var theta:=TAU*j/14.
		var ridge:=G.box(drag_knob,Vector3(.002,.0012,.003),Vector3(.0104*cos(theta),.0104*sin(theta),-.026),housing)
		ridge.rotation.z=theta
	G.box(drag_knob,Vector3(.0015,.005,.0008),Vector3(0,.009,-.030),anodized)
	lathe(spool,[[-18.6,22.95],[-18.2,22.95]],chrome)
	var braid:=G.gear_mat(7,Color("424956") if index==4 else Color("556752"),.58,.13)
	lathe(spool,[[-18,20],[-17,22.4],[-1,22.4],[0,20]],braid)
	for z in [2,13]:
		lathe(spool,[[z,23.55],[z+1.25,23.55]],anodized)
	var vents:=8 if index==4 else (12 if index<2 else 10)
	for j in range(vents):
		var a:=(j+.5)*TAU/vents
		var slot:=G.ball(spool,Vector3(.002,.003 if index==4 else .0018,.012),Vector3(.0232*cos(a),.0232*sin(a),.010),graphite)
		slot.rotation.z=a
	for offset in [3.7,11.8,15.1]:
		lathe(spool,[[offset,23.68],[offset+.27,23.68]],chrome)
	engraving(spool,"LONG  STROKE",Vector3(.02385,0,.008),.0023,Color("d4d7db"),PI/2)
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
	G.path(handle,[Vector3(-.011,arm*.25,.004),Vector3(-.018,arm*.66,.0038),Vector3(-.027,arm,.003)],[.0006,.001,.0005],chrome,12)
	knob=Node3D.new()
	handle.add_child(knob)
	knob.position=Vector3(-.046,arm,0)
	G.ball(knob,Vector3(.031,.017,.022) if index>=3 else Vector3(.026,.015,.020),Vector3.ZERO,black,32)
	G.tube(knob,Vector3(-.011,0,0),Vector3(-.014,0,0),.006,chrome,.005,24)
	G.tube(knob,Vector3(-.014,0,0),Vector3(-.016,0,0),.0038,graphite,.0033,20)

	for k in range(4):
		var shaft:=Vector3(-.006+k*.0034,0,0)
		G.tube(knob,shaft,shaft+Vector3.RIGHT*.00085,.0084,graphite,-1.,20)
	# Whippings and clearcoat edges at the spigot joint.
	var ferrule:MeshInstance3D=rod_segments[21]
	var ferrule_radius:float=(ferrule.mesh as CylinderMesh).top_radius
	for j in range(4):
		var y:=.47-j*.052
		var wrap:=G.tube(ferrule,Vector3(0,y-.024,0),Vector3(0,y,0),ferrule_radius+.00036,trim if j==0 or j==3 else graphite,-1.,16)
		wrap.position.y=y-.012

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
	elif idx==11:
		body.scale=Vector3(.009,.009,.012)
		G.ring(lure_node,Vector3(0,.006,0),.002,.00065,chrome)
		G.path(lure_node,[Vector3.ZERO,Vector3(0,.001,.01),Vector3(-.004,0,.022),Vector3(.002,.003,.031)],[.003,.003,.002,.0008],G.mat(Color("b53835")),10)
	elif l.kind==1:
		G.ball(lure_node,Vector3.ONE*.013,Vector3(0,0,-.021),metal)
		G.path(lure_node,[Vector3(0,0,.014),Vector3(0,.005,.034),Vector3(.003,.002,.048)],[.005,.002,.006],paint,10)
	else:
		for side in [-1,1]:
			G.ball(lure_node,Vector3.ONE*.004,Vector3(.005*side,.003,-.012),black)
		if l.kind==2:G.box(lure_node,Vector3(.013,.002,.016),Vector3(0,-.004,-.024),chrome).rotation.x=-.48
	if idx==10:lure_node.scale=Vector3.ONE*.56
	if idx==12:lure_node.scale=Vector3(.78,.89,.61)
	for side in [-1] if idx in [10,11] else [-1,1]:
		G.path(lure_node,[Vector3(0,0,.019),Vector3(0,0,.032),Vector3(.005*side,-.002,.036),Vector3(.009*side,-.002,.031),Vector3(.008*side,0,.025)],[.0007,.0007,.0007,.0006,.0001],chrome,8)

func orientation(dir:Vector3) -> Basis:
	var z:=-dir.normalized()
	var x:=Vector3.UP.cross(z).normalized()
	if x.length()<0.01:x=Vector3.RIGHT
	return Basis(x,z.cross(x).normalized(),z)

func rod_pose(bend:float,new_angle:float,new_yaw:float,side_bend:=0.) -> void:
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
		var base:=(seat+.083)/rod_len
		var factor:=pow(clampf((float(i+1)/rod_segments.size()-base)/(1.-base),0.,1.),flex_shape)
		var a:=maxf(-1.51,angle-bend*factor)
		tip_yaw=rod_yaw+side_bend*factor
		dir=Vector3(-sin(tip_yaw),0,-cos(tip_yaw))
		var d:=dir*cos(a)+Vector3.UP*sin(a)
		tip_tangent=d
		var pt:=previous+d*step
		G.align_tube(rod_segments[i],previous-d*0.0006,pt+d*0.0006)
		rod_points.append(pt)
		if guide_idx<guide_steps.size() and i==guide_steps[guide_idx]:
			var guide:=guides[guide_idx]
			guide.transform=Transform3D(orientation(d),pt)
			var radius:=lerpf(0.015,.0025,float(i)/43.0)
			guide_points.append(guide.transform*Vector3(0,-radius-lerpf(.006,.001,i/43.),0))
			guide_idx+=1
		if i==0:
			reel_root.transform=Transform3D(orientation(d),origin+d*seat)
			grip_pose=Transform3D(orientation(d),origin+d*seat)
		previous=pt
	tip=previous

func animate(cam:Camera3D,dt:float,bend:float,new_angle:float,new_yaw:float,turns:float,cranking:float,bob:float) -> void:
	var ct:=cam.global_transform
	# Solve from the hand, not the camera. The last guide and the line
	# must point to the same bearing even when the fish crosses the rod.
	var hand:Vector3=ct*Vector3(.138,-.184+bob,-.566)
	if taut:
		var gap:=load_target-ct.origin
		var tuck:=1.-smoothstep(.85,1.56,Vector2(gap.x,gap.z).length()/(rod_len-seat))
		hand+=ct.basis*Vector3(.045*tuck,.055*tuck,.256*tuck)
	var pull:=load_target-hand
	var span:=Vector2(pull.x,pull.z).length()
	var reach:=rod_len-seat
	var close:=1.-smoothstep(.72,1.42,span/reach)
	var aim_y:=atan2(-pull.x,-pull.z)
	if tracking:
		var reserve:=clampf(.27+.61*bend,.25,1.08)
		new_yaw=aim_y+clampf(angle_difference(aim_y,new_yaw),-.63,.63)*reserve*(1.-close)
		if taut:new_angle+=.19*bend-.087
		new_angle=minf(1.48,new_angle+close*(.56+.12*bend))
		if span<reach*1.04:
			var clearance:=acos(clampf(span*.94/reach,.02,1.))+.38*bend_state
			new_angle=maxf(new_angle,minf(1.48,clearance))
	bend_speed+=(bend-bend_state)*136.*dt
	bend_speed*=exp(-dt*12.5)
	bend_state=clampf(bend_state+bend_speed*dt,-.27,2.1)
	angle_state=lerpf(angle_state,new_angle,1.-exp(-dt*16.))
	yaw_state=lerp_angle(yaw_state,new_yaw,1.-exp(-dt*18.))
	if tracking:
		yaw_state=aim_y+clampf(angle_difference(aim_y,yaw_state),-.68,.68)*(1.-close)
	var base_dir:=Vector3(-sin(yaw_state)*cos(angle_state),sin(angle_state),-cos(yaw_state)*cos(angle_state))
	origin=hand-base_dir*seat
	sweep=0.
	var deflection:=bend_state
	if tracking:
		# Iterate the endpoint, accounting for the lateral offset of each curved segment.
		var step:=rod_len/rod_segments.size()
		var base:=(seat+.083)/rod_len
		sweep=angle_difference(yaw_state,aim_y)
		# Solve elevation as well as bearing. Match the tip tangent to the
		# line at the last guide while retaining the length of every section.
		for iteration in range(7):
			var end:=origin
			for i in range(rod_segments.size()):
				var t:=float(i+1)/rod_segments.size()
				var f:=pow(clampf((t-base)/(1.-base),0.,1.),flex_shape)
				var az:=yaw_state+sweep*f
				var el:=maxf(-1.51,angle_state-deflection*f)
				end+=Vector3(-sin(az)*cos(el),sin(el),-cos(az)*cos(el))*step
			var el_end:=maxf(-1.51,angle_state-deflection)
			var frame:=Vector3(-sin(yaw_state+sweep)*cos(el_end),sin(el_end),-cos(yaw_state+sweep)*cos(el_end))
			var line_dir:=load_target-end+orientation(frame).y*.0035
			var horizontal:=Vector2(line_dir.x,line_dir.z).length()
			if taut:
				var pitch_line:=atan2(line_dir.y,horizontal)
				var target_curve:=clampf(angle_state-pitch_line,0.,angle_state+1.51)
				deflection=lerpf(deflection,target_curve,.78)
			if span<reach*.86:continue
			var residual:=angle_difference(yaw_state+sweep,atan2(-line_dir.x,-line_dir.z))
			sweep=clampf(sweep+residual*clampf((span-reach*.73)/span,.34,1.),-1.42,1.42)
	rod_pose(deflection,angle_state,yaw_state,sweep)
	arc=base_dir.angle_to(tip_tangent)
	rot_phase=turns*TAU
	handle.rotation.x=rot_phase
	knob.rotation.x=-rot_phase
	bail_flip.rotation.x=lerpf(bail_flip.rotation.x,bail_open*1.52,1.-exp(-dt*19.))
	drag_knob.rotation.z=clutch_setting*TAU*1.6
	rotor.rotation.z=rot_phase*ratio
	spool.position.z=-.036+sin(rot_phase*1.3)*.0075
	hands.pose(cam,grip_pose,knob.global_position,1.,cranking,dt)

func draw_line(target:Vector3,slack:float,active:bool) -> void:
	line_mesh.clear_surfaces()
	if not active:return
	line_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	# The pickup revolves around the spool. During flight the line clears the lip.
	var radial:=Vector3.LEFT.rotated(Vector3.BACK,rotor.rotation.z)
	line_mesh.surface_add_vertex(spool.global_position+spool.global_basis.z*(-.009*reel_size)+case_radial(radial)*.0224)
	if bail_open<.5:line_mesh.surface_add_vertex(roller.to_global(Vector3(0,0,-.0028)))
	else:line_mesh.surface_add_vertex(spool.to_global(Vector3(0,.023,-.021)))
	for point in guide_points:line_mesh.surface_add_vertex(point)
	var start:=guide_points.back() as Vector3 if not guide_points.is_empty() else tip
	line_entry=target
	var prev:=start
	for i in range(1,33):
		var t:=i/32.0
		var p:=start.lerp(target,t)
		p.y-=sin(t*PI)*slack
		if prev.y>.035 and p.y<=.035:
			line_entry=prev.lerp(p,(prev.y-.035)/(prev.y-p.y))
			line_mesh.surface_add_vertex(line_entry)
			break
		line_mesh.surface_add_vertex(p)
		prev=p
	line_mesh.surface_end()

func case_radial(radial:Vector3) -> Vector3:
	return reel_root.global_basis*radial*reel_size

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
