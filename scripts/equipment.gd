extends Node3D
const G=preload("res://scripts/geom.gd")
const C=preload("res://scripts/catalog.gd")
const Fish=preload("res://scripts/fish_model.gd")
const Hands=preload("res://scripts/hands.gd")
var rod_segments:Array[MeshInstance3D]=[]
var guides:Array[Node3D]=[]
var guide_steps:Array[int]=[]
var guide_points:Array[Vector3]=[]
var chair_root:Node3D
var rod_root:Node3D
var reel_root:Node3D
var handle:Node3D
var knob:Node3D
var rotor:Node3D
var spool:Node3D
var feeder:Node3D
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
var landing_net:Node3D

func setup(r:=0,re:=0,ch:=0,f:=0) -> void:
	metal=G.gear_mat(3,Color(0.46,0.49,0.49),0.31,0.69)
	chrome=G.gear_mat(3,Color(0.77,0.78,0.76),0.19,0.72)
	black=G.gear_mat(2,Color(0.045,0.051,0.047),0.82)
	cloth=G.gear_mat(4,Color(0.19,0.23,0.16),0.92)
	cork=G.gear_mat(1,Color(0.65,0.49,0.30),0.87)
	line_mat=G.mat(Color(0.64,0.70,0.63),0.55)
	line_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	line=G.mesh(self,line_mesh,line_mat)
	line.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rebuild(r,re,ch,f)
	build_accessories()
	hands=Hands.new()
	add_child(hands)
	hands.setup()
	G.layer_tree(self,4)

func rebuild(rod_index:int,reel_index:int,chair_index:int,feeder_index:int) -> void:
	for n in [rod_root,chair_root,feeder]:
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
		var r:=lerpf(0.015,0.0025,pow(t,0.85))
		var m:Material=carbon
		if dist<0.37:r=0.019;m=cork
		elif dist<0.56:r=0.017;m=black
		elif dist<0.71:r=0.019;m=lacquer
		elif dist<0.91:r=0.018;m=cork
		elif i>=segments-6:m=blank_tip if i%2==0 else G.mat(Color(0.13,0.15,0.12),0.5)
		elif i in [11,23,34]:m=accent
		var endr:=r*0.985
		rod_segments.append(G.tube(rod_root,Vector3.ZERO,Vector3.UP,r,m,endr,20 if i<12 else 12))
	# Guide feet, wraps, ceramic inserts and polished ring frames.
	for i in [10,16,21,26,30,34,37,40,43]:
		var f:=float(i)/43.0
		var radius:=lerpf(0.041,0.0075,f)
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
			var wrap:=G.ring(holder,Vector3(0,0,dz),lerpf(0.013,0.0035,f),0.0017,accent)
			wrap.rotation.x=PI/2
		guides.append(holder);guide_steps.append(i)
	build_reel(reel_index,rod_index,silver)
	build_chair(chair_index)
	build_feeder(feeder_index)
	G.layer_tree(rod_root,4)
	G.layer_tree(chair_root,4)
	G.layer_tree(feeder,4)
	rod_pose(0.0,0.39,-0.07)

func build_reel(index:int,rod_index:int,silver:Material) -> void:
	reel_root=Node3D.new()
	rod_root.add_child(reel_root)
	reel_size=0.90+index*0.12
	var S:=reel_size
	var housing:=G.gear_mat(3,Color(0.095,0.12,0.12),0.30,0.56)
	var gold:=G.gear_mat(3,Color(0.60,0.40,0.15) if rod_index<2 else Color(0.37,0.41,0.41),0.25,0.68)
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
	knob=Node3D.new()
	handle.add_child(knob)
	knob.position=Vector3(-0.095,0.064,0.018)*S
	G.ball(knob,Vector3(0.063,0.037,0.044)*S,Vector3.ZERO,black,24)
	var mark:=Label3D.new()
	mark.text=str(4000+index*1000)
	mark.font_size=42
	mark.pixel_size=0.00045
	mark.modulate=Color(0.82,0.79,0.63)
	mark.position=Vector3(0,-0.109,0.123)*S
	reel_root.add_child(mark)

func build_chair(index:int) -> void:
	chair_root=Node3D.new()
	add_child(chair_root)
	chair_root.position=Vector3(0,get_parent().height_at(0,5.1),5.10)
	var w:=0.54+index*0.075
	var depth:=0.54
	var h:=0.46
	var leg_r:=0.018 if index==0 else 0.024
	for x in [-1,1]:
		for z in [-1,1]:
			var p:=Vector3(x*w*0.46,0,z*depth*0.48)
			G.tube(chair_root,p,Vector3(p.x,h,p.z),leg_r,metal,leg_r,16)
			G.tube(chair_root,p+Vector3.UP*0.04,p+Vector3.UP*0.29,leg_r*0.74,chrome)
			G.tube(chair_root,p+Vector3.UP*0.26,p+Vector3.UP*0.31,leg_r*1.35,black)
			G.tube(chair_root,p+Vector3.UP*0.015,p+Vector3.UP*0.04,0.062,black,0.055,24)
			G.tube(chair_root,p+Vector3.UP*0.285,p+Vector3(0.06,0.285,0),0.012,black)
	for z in [-1,1]:
		G.tube(chair_root,Vector3(-w/2,h,z*depth/2),Vector3(w/2,h,z*depth/2),leg_r,metal)
	G.box(chair_root,Vector3(w,0.075,depth),Vector3(0,h,0),cloth)
	var pad:=G.gear_mat(4,Color(.27,.32,.24),.94)
	for j in range(6):
		var z:float=-.21+j*.083
		G.path(chair_root,[Vector3(-w*.5,h+.044,z),Vector3(-w*.43,h+.049,z),Vector3(0,h+.039,z),Vector3(w*.43,h+.049,z),Vector3(w*.5,h+.044,z)],[.017,.044,.043,.044,.017],pad,20)
		if index<2:
			var y:float=h+.085+j*.087
			var dz:float=.227+j*.015
			G.path(chair_root,[Vector3(-w*.49,y,dz),Vector3(-w*.40,y,dz),Vector3(0,y,dz+.015),Vector3(w*.4,y,dz),Vector3(w*.49,y,dz)],[.026,.05,.05,.05,.026],pad,20)
	for side in [-1,1]:
		var anchor:=Vector3(side*w*.46,h-.058,-.24)
		G.tube(chair_root,anchor,anchor+Vector3(side*.15,.15,-.27),.019,black)
		G.tube(chair_root,anchor-Vector3.UP*.04,anchor+Vector3.UP*.04,.036,black)
		G.tube(chair_root,anchor,anchor+Vector3(side*.071,0,0),.012,chrome)
		G.tube(chair_root,anchor+Vector3(side*.069,0,0),anchor+Vector3(side*.092,0,0),.027,black)
	G.tube(chair_root,Vector3(-w*.46,h,-.24),Vector3(-.91,.64,-.75),.017,metal)
	for x in [-1,1]:
		G.tube(chair_root,Vector3(x*w/2,h+0.04,-depth*0.46),Vector3(x*w/2,h+0.04,depth*0.46),0.012,black)
	if index<2:
		var back:=G.box(chair_root,Vector3(w,0.57,0.077),Vector3(0,h+0.29,depth*0.55),cloth)
		back.rotation.x=-0.13
		for x in [-1,1]:
			G.tube(chair_root,Vector3(x*w/2,h,depth*0.49),Vector3(x*w/2,h+0.63,depth*0.64),leg_r,metal)
			G.tube(chair_root,Vector3(x*w/2,h+0.19,-depth*0.45),Vector3(x*w/2,h+0.19,depth*0.46),0.029,black)
	else:
		G.box(chair_root,Vector3(w,0.10,depth*0.90),Vector3(0,h-0.09,-0.02),black)
		G.box(chair_root,Vector3(w,0.06,0.45),Vector3(0,0.12,-0.52),metal)
		for j in range(9):G.tube(chair_root,Vector3(-w*0.43,0.157,-0.72+j*0.045),Vector3(w*0.43,0.157,-0.72+j*0.045),0.005,black)

func build_feeder(index:int) -> void:
	feeder=Node3D.new()
	add_child(feeder)
	var r:=.026+mini(index,5)*.003
	var h:=.055+mini(index,5)*.007
	var coat:=G.mat(Color(0.20,0.23,0.18),0.67,0.27)
	if index==6:
		G.ball(feeder,Vector3(.069,.018,.105),Vector3.ZERO,coat,24)
		G.ball(feeder,Vector3(.061,.034,.093),Vector3.UP*.014,cork,24)
		for i in range(3):
			var arch:=G.ring(feeder,Vector3(0,.006,(i-1)*.025),.029,.002,black)
			arch.rotation.x=PI/2
			arch.scale.z=.82
		G.tube(feeder,Vector3(0,0,-.077),Vector3(0,0,.062),.004,black)
		feeder.visible=false
		return
	if index==7:
		for side in [-1,1]:G.tube(feeder,Vector3(0,side*h*.46,0),Vector3(0,side*h*.55,0),r,coat,r,24)
	for i in range(7):
		G.ring(feeder,Vector3(0,-h/2+i*h/6,0),r,0.0018,coat)
	for i in range(14):
		var a:=i*TAU/14
		var p:=Vector3(cos(a)*r,-h/2,sin(a)*r)
		G.tube(feeder,p,p+Vector3(0,h,0),0.0017,coat,0.0017,8)
	G.box(feeder,Vector3(r*1.35,0.012,h),Vector3(0,0,r*0.75),black)
	if index==2:G.tube(feeder,Vector3(0,-h/2-0.026,0),Vector3(0,-h/2,0),0.010,metal,r,18)
	if index in [3,4]:
		for i in range(4):G.tube(feeder,Vector3(-r,-h/2+i*h/3,r*0.75),Vector3(-r-0.015,-h/2+i*h/3,r*0.84),0.002,metal)
	G.ball(feeder,Vector3(r*1.72,h*0.92,r*1.72),Vector3.ZERO,G.gear_mat(1,Color(0.34,0.25,0.13),0.97),24)
	var swivel:=G.ring(feeder,Vector3(0,h/2+0.025,0),0.008,0.0015,chrome)
	swivel.rotation.x=PI/2
	G.tube(feeder,Vector3(0,h/2,0),Vector3(0,h/2+0.020,0),0.0015,black)
	feeder.visible=false

func build_accessories() -> void:
	# Cantilever fixed to the front right leg. The fork follows the supported blank.
	G.tube(self,Vector3(.25,1.10,4.86),Vector3(.44,1.24,4.43),.023,metal)
	G.tube(self,Vector3(.44,1.24,4.43),Vector3(.35,1.48,3.55),.018,black)
	G.tube(self,Vector3(.35,1.48,3.55),Vector3(.35,1.55,3.55),.015,chrome)
	G.tube(self,Vector3(.10,1.55,3.55),Vector3(.60,1.55,3.55),.026,black)
	for i in range(16):
		var b:=G.ring(self,Vector3(.11+i*.032,1.55,3.55),.027,.0026,metal)
		b.rotation.z=PI/2
	var tray:=Node3D.new()
	add_child(tray)
	tray.position=Vector3(-.92,.70,4.35)
	for x in [-0.29,0.29]:
		G.tube(tray,Vector3(x,0,0),Vector3(x,0.66,0),0.019,metal)
		G.tube(tray,Vector3(x,0,0),Vector3(x,0.04,0),0.050,black)
	G.box(tray,Vector3(0.75,0.045,0.49),Vector3(0,0.66,0),black)
	for x in [-0.21,0.15]:
		G.box(tray,Vector3(0.25,0.09,0.32),Vector3(x,0.73,0),G.gear_mat(2,Color(0.24,0.29,0.18),0.85))
		G.box(tray,Vector3(0.22,0.010,0.28),Vector3(x,0.78,0),G.gear_mat(1,Color(0.48,0.34,0.17),0.95))
		for z in [-0.16,0.16]:
			G.box(tray,Vector3(0.25,0.014,0.018),Vector3(x,0.784,z),black)
		for j in range(9):
			G.ball(tray,Vector3(0.012,0.009,0.018),Vector3(x-0.08+(j%3)*0.075,0.79,-0.075+(j/3)*0.055),G.mat(Color(0.70,0.53,0.21)),12)
	var bucket:=CylinderMesh.new()
	bucket.top_radius=0.16
	bucket.bottom_radius=0.12
	bucket.height=0.28
	bucket.radial_segments=40
	G.mesh(self,bucket,G.gear_mat(2,Color(0.20,0.25,0.15),0.85),Vector3(-1.12,0.88,2.95))
	G.ring(self,Vector3(-1.12,1.025,2.95),0.158,0.009,black)
	G.tube(self,Vector3(-1.12,1.024,2.95),Vector3(-1.12,1.026,2.95),0.151,G.gear_mat(1,Color(0.39,0.28,0.14),0.96),0.151,32)
	var handlepts:Array=[]
	var handles:Array=[]
	for i in range(17):
		var a:=i/16.0*PI
		handlepts.append(Vector3(-1.12+cos(a)*0.163,0.96+sin(a)*0.19,2.95));handles.append(0.0038)
	G.path(self,handlepts,handles,metal,10)
	landing_net=Node3D.new()
	add_child(landing_net)
	landing_net.position=Vector3(-1.20,0.83,3.90)
	G.tube(landing_net,Vector3.ZERO,Vector3(-0.52,-0.52,-3.15),0.016,carbon)
	G.tube(landing_net,Vector3.ZERO,Vector3(-0.10,-0.10,-0.61),0.023,black)
	var net_center:=Vector3(-0.58,-0.52,-3.33)
	net(landing_net,net_center,0.30,0.24,0.28)
	var keep:=Node3D.new()
	add_child(keep)
	keep.position=Vector3(1.95,0.24,0.20)
	keep.rotation=Vector3(PI*0.40,0,0)
	net(keep,Vector3.ZERO,0.25,0.31,1.15)
	G.layer_tree(self,4)

func net(parent:Node3D,p:Vector3,w:float,d:float,depth:float) -> void:
	var thread:=G.mat(Color(0.16,0.20,0.16),0.8)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_LINES)
	var rings:=9
	var sides:=36
	for i in range(rings):
		var t:=float(i)/(rings-1)
		var shrink:=1.0-t*0.72
		var v:=p+Vector3.DOWN*depth*t
		if i in [0,3,6,8]:
			var ri:=G.ring(parent,v,w*shrink,0.006,metal);ri.scale.z=d/w
		for j in range(sides):
			var a:=j*TAU/sides
			var b:=(j+1)*TAU/sides
			var pos:=v+Vector3(cos(a)*w*shrink,0,sin(a)*d*shrink)
			st.add_vertex(pos);st.add_vertex(v+Vector3(cos(b)*w*shrink,0,sin(b)*d*shrink))
			if i<rings-1:
				var s2:=1.0-(i+1.0)/(rings-1)*0.72
				st.add_vertex(pos);st.add_vertex(v+Vector3(cos(b)*w*s2,-depth/(rings-1),sin(b)*d*s2))
	G.mesh(parent,st.commit(),thread)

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
			var radius:=lerpf(0.041,0.0075,float(i)/43.0)
			guide_points.append(guide.transform*Vector3(0,-radius-0.006,0))
			guide_idx+=1
		if i==6:
			reel_root.transform=Transform3D(orientation(d),previous)
		if i==4:
			grip_pose=Transform3D(orientation(d),previous)
		previous=pt
	tip=previous

func animate(cam:Camera3D,dt:float,bend:float,new_angle:float,new_yaw:float,hold:float,reel_speed:float,cast_phase:float) -> void:
	grip_state=lerpf(grip_state,hold,1.0-exp(-dt*9.0))
	var ct:=cam.global_transform
	var desired:=ct*Vector3(0.235,-0.37,-0.49)
	origin=rest_origin.lerp(desired,grip_state)
	new_yaw=lerpf(.095,new_yaw,grip_state)
	new_angle=lerpf(.225,new_angle,grip_state)
	var stiffness:=58.0
	bend_speed+=(bend-bend_state)*stiffness*dt
	bend_speed*=exp(-dt*9.5)
	bend_state=clampf(bend_state+bend_speed*dt,-0.27,1.85)
	angle_state=lerpf(angle_state,new_angle,1.0-exp(-dt*12.0))
	yaw_state=lerpf(yaw_state,new_yaw,1.0-exp(-dt*9.0))
	rod_pose(bend_state,angle_state,yaw_state)
	if absf(reel_speed)>0.01:
		rot_phase+=dt*reel_speed*10.0
		handle.rotation.x=rot_phase
		rotor.rotation.z=rot_phase*4.9
		spool.position.z=-0.051*reel_size+sin(rot_phase*1.3)*0.016*reel_size
	if is_instance_valid(hands):
		hands.pose(cam,grip_pose,knob.global_position if is_instance_valid(knob) else origin,grip_state,clampf(reel_speed*1.3,0,1),dt)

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
