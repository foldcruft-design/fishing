extends Node3D
const G = preload("res://scripts/geom.gd")
const C = preload("res://scripts/catalog.gd")
var rod_segments: Array[MeshInstance3D] = []
var guides: Array[MeshInstance3D] = []
var chair_root: Node3D
var rod_root: Node3D
var reel_root: Node3D
var handle: Node3D
var feeder: Node3D
var line: MeshInstance3D
var line_mesh := ImmediateMesh.new()
var fish: Node3D
var rod_len := 3.66
var origin := Vector3(0.75,1.22,4.35)
var tip := Vector3.ZERO
var angle := 0.39
var rod_yaw := -0.07
var rod_color := Color(0.15,0.2,0.2)
var metal: StandardMaterial3D
var black: StandardMaterial3D
var cloth: StandardMaterial3D
var line_mat: StandardMaterial3D

func setup(r:=0,re:=0,ch:=0,f:=0) -> void:
	metal = G.mat(Color(0.49,0.53,0.51),0.32,0.78)
	black = G.mat(Color(0.055,0.061,0.057),0.69)
	cloth = G.mat(Color(0.19,0.23,0.16),0.95)
	line_mat = G.mat(Color(0.78,0.85,0.82),0.6)
	line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line = G.mesh(self,line_mesh,line_mat)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rebuild(r,re,ch,f)
	feeder.visible = false
	build_accessories()

func rebuild(rod_index: int,reel_index: int,chair_index: int,feeder_index: int) -> void:
	for n in [rod_root,chair_root,feeder]:
		if is_instance_valid(n):
			remove_child(n)
			n.queue_free()
	rod_segments.clear()
	guides.clear()
	rod_root = Node3D.new()
	add_child(rod_root)
	rod_len = C.RODS[rod_index].length
	rod_color = C.RODS[rod_index].color
	var carbon := G.mat(rod_color,0.32,0.28)
	var orange := G.mat(Color(0.94,0.49,0.08),0.38)
	var cork := G.mat(Color(0.65,0.51,0.32),0.94)
	for i in range(18):
		var r := lerpf(0.013,0.0026,float(i)/17.0)
		var m := cork if i<3 else (orange if i>=15 else carbon)
		rod_segments.append(G.tube(rod_root,Vector3.ZERO,Vector3.UP,r*(1.9 if i<3 else 1.0),m,r*0.92*(1.9 if i<3 else 1.0)))
		if i>=3:
			var guide := G.ring(rod_root,Vector3.ZERO,lerpf(0.034,0.009,float(i)/17.0),0.0025,metal)
			guides.append(guide)
	reel_root = Node3D.new()
	rod_root.add_child(reel_root)
	var body_size := 1.0+reel_index*0.11
	G.ball(reel_root,Vector3(0.098,0.14,0.11)*body_size,Vector3(0,-0.099,0.02),black)
	G.tube(reel_root,Vector3(0,-0.10,0.005),Vector3(0,-0.10,-0.086),0.058*body_size,metal,0.061*body_size)
	G.tube(reel_root,Vector3(0,-0.1,-0.02),Vector3(0,-0.10,-0.077),0.052*body_size,G.mat(Color(0.30,0.39,0.31),0.5))
	G.tube(reel_root,Vector3(0,-0.09,0),Vector3(0,0,0),0.012,metal)
	var bail := G.ring(reel_root,Vector3(0,-0.1,-0.06),0.073*body_size,0.004,metal)
	bail.rotation.x = PI/2.0
	handle = Node3D.new()
	reel_root.add_child(handle)
	handle.position = Vector3(0.05,-0.10,0.03)
	G.tube(handle,Vector3.ZERO,Vector3(0.08,0.02,0.02),0.009,metal)
	G.tube(handle,Vector3(0.08,0.02,0.02),Vector3(0.08,0.02,0.066),0.018,black)
	build_chair(chair_index)
	build_feeder(feeder_index)
	rod_pose(0.0,0.39,-0.07)

func build_chair(index: int) -> void:
	chair_root = Node3D.new()
	add_child(chair_root)
	chair_root.position = Vector3(-1.35,0.70,4.9)
	chair_root.rotation.y = -0.13
	var w := 0.53+index*0.075
	var depth := 0.52
	var h := 0.46
	var leg_r := 0.019 if index==0 else 0.025
	for x in [-1,1]:
		for z in [-1,1]:
			var p := Vector3(x*w*0.46,0,z*depth*0.48)
			G.tube(chair_root,p,Vector3(p.x,h,p.z),leg_r,metal)
			G.box(chair_root,Vector3(0.12,0.035,0.12),p+Vector3(0,0.02,0),black)
	for z in [-1,1]:
		G.tube(chair_root,Vector3(-w/2,h,z*depth/2),Vector3(w/2,h,z*depth/2),leg_r,metal)
	G.box(chair_root,Vector3(w,0.072,depth),Vector3(0,h,0),cloth)
	G.box(chair_root,Vector3(w,0.035,depth*0.87),Vector3(0,h+0.048,0),G.mat(Color(0.25,0.30,0.21)))
	if index<2:
		var back := G.box(chair_root,Vector3(w,0.57,0.07),Vector3(0,h+0.29,depth*0.55),cloth)
		back.rotation.x = -0.13
		for x in [-1,1]:
			G.tube(chair_root,Vector3(x*w/2,h,depth*0.49),Vector3(x*w/2,h+0.63,depth*0.64),leg_r,metal)
			G.tube(chair_root,Vector3(x*w/2,h+0.19,-depth*0.45),Vector3(x*w/2,h+0.19,depth*0.46),0.029,black)
	else:
		G.box(chair_root,Vector3(w,0.1,depth*0.9),Vector3(0,h-0.09,-0.02),black)
		G.box(chair_root,Vector3(w,0.06,0.45),Vector3(0,0.12,-0.52),metal)

func build_feeder(index: int) -> void:
	feeder = Node3D.new()
	add_child(feeder)
	var r := 0.034+index*0.003
	var h := 0.06+index*0.006
	for i in range(3):
		G.ring(feeder,Vector3(0,-h/2+i*h/2,0),r,0.0028,metal)
	for i in range(8):
		var a := i*TAU/8
		var p := Vector3(cos(a)*r,-h/2,sin(a)*r)
		G.tube(feeder,p,p+Vector3(0,h,0),0.0025,metal)
	G.box(feeder,Vector3(r*1.1,0.015,h),Vector3(0,-h/2,-r*0.55),black)
	G.ball(feeder,Vector3(r*1.52,h*0.91,r*1.52),Vector3.ZERO,G.mat(Color(0.49,0.34,0.18)),8)
	feeder.visible = false

func build_accessories() -> void:
	# Telescopic feeder arm and adjustable rest.
	G.tube(self,Vector3(0.63,0.72,3.8),Vector3(0.63,1.17,3.8),0.019,metal)
	G.tube(self,Vector3(0.63,1.10,3.8),Vector3(0.80,1.23,3.2),0.018,metal)
	G.tube(self,Vector3(0.66,1.23,3.18),Vector3(0.94,1.23,3.18),0.025,black)

	# Bait side tray, dampened groundbait bowl, keepnet and landing net.
	var tray := Node3D.new()
	add_child(tray)
	tray.position = Vector3(-2.10,0.73,3.0)
	for x in [-0.29,0.29]:
		G.tube(tray,Vector3(x,0,0),Vector3(x,0.66,0),0.019,metal)
	G.box(tray,Vector3(0.75,0.045,0.49),Vector3(0,0.66,0),black)
	for x in [-0.21,0.15]:
		G.box(tray,Vector3(0.25,0.09,0.32),Vector3(x,0.73,0),G.mat(Color(0.28,0.31,0.22)))
		G.box(tray,Vector3(0.21,0.012,0.28),Vector3(x,0.78,0),G.mat(Color(0.51,0.37,0.20)))
	var bucket := CylinderMesh.new()
	bucket.top_radius = 0.15
	bucket.bottom_radius = 0.12
	bucket.height = 0.28
	G.mesh(self,bucket,G.mat(Color(0.23,0.29,0.18)),Vector3(-1.38,0.9,3.15))
	G.tube(self,Vector3(-1.3,0.83,4.0),Vector3(-1.85,0.30,0.55),0.016,black)
	var net := G.ring(self,Vector3(-1.85,0.30,0.4),0.27,0.012,metal)
	net.rotation = Vector3(0.12,0,0.14)
	for i in range(8):
		var p := Vector3(-1.85+cos(i*TAU/8)*0.27,0.30,0.4+sin(i*TAU/8)*0.27)
		G.tube(self,p,Vector3(-1.85,0.09,0.4),0.0028,black)
	for i in range(4):
		var n := G.ring(self,Vector3(2.15,0.24-i*0.045,0.15-i*0.38),0.24,0.009,black)
		n.rotation.x = PI*0.43
		for j in range(8):
			var a := float(j)*TAU/8
			if i==3: continue
			var p := Vector3(2.15+cos(a)*0.24,0.24-i*0.045+sin(a)*0.23,0.15-i*0.38)
			G.tube(self,p,p+Vector3(0,-0.045,-0.38),0.002,black)

func rod_pose(bend: float,new_angle: float,new_yaw: float) -> void:
	angle = new_angle
	rod_yaw = new_yaw
	var dir := Vector3(-sin(rod_yaw),0,-cos(rod_yaw))
	var previous := origin
	for i in range(18):
		var t := float(i+1)/18.0
		var dist := rod_len*t
		var pt := origin+dir*(cos(angle)*dist-bend*0.14*t*t)+Vector3.UP*(sin(angle)*dist-bend*pow(t,2.4))
		G.align_tube(rod_segments[i],previous,pt)
		if i>=3:
			var guide := guides[i-3]
			guide.position = pt - Vector3.UP*lerpf(0.04,0.012,t)
			guide.rotation = Vector3(PI/2-angle,rod_yaw,0)
		if i==3:
			reel_root.position = previous
			reel_root.rotation = Vector3(angle,rod_yaw,0)
		previous = pt
	tip = previous

func draw_line(target: Vector3,slack: float,active: bool) -> void:
	line_mesh.clear_surfaces()
	if not active: return
	line_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in range(25):
		var t := i/24.0
		var p := tip.lerp(target,t)
		p.y -= sin(t*PI)*slack
		line_mesh.surface_add_vertex(p)
	line_mesh.surface_end()

func show_fish(id: int, weight: float) -> void:
	hide_fish()
	var info: Dictionary = C.FISH[id]
	fish = Node3D.new()
	add_child(fish)
	var length := clampf(0.25+pow(weight,0.40)*0.31,0.25,0.90)
	var body := G.mat(info.color,0.44,0.18)
	var dorsal := G.mat(info.color.darkened(0.32),0.58)
	var belly := G.mat(info.color.lightened(0.22),0.44)
	var fin_color := G.mat(Color(0.53,0.25,0.18) if id==1 or id==5 else info.color.darkened(0.24),0.55)
	G.ball(fish,Vector3(length*0.77,length*0.34*info.body,length*0.22),Vector3.ZERO,body,24)
	G.ball(fish,Vector3(length*0.58,length*0.20*info.body,length*0.18),Vector3(-length*0.04,-length*0.09,0),belly,20)
	G.ball(fish,Vector3(length*0.22,length*0.22,length*0.18),Vector3(length*0.29,0,0),body,16)
	G.ball(fish,Vector3(length*0.16,length*0.10,length*0.10),Vector3(-length*0.41,0,0),dorsal)
	fin(Vector3(-length*0.40,0,0),Vector3(-length*0.65,length*0.19,0),Vector3(-length*0.57,0,0),fin_color)
	fin(Vector3(-length*0.40,0,0),Vector3(-length*0.65,-length*0.19,0),Vector3(-length*0.57,0,0),fin_color)
	fin(Vector3(-length*0.23,length*0.12,0),Vector3(length*0.08,length*0.30*info.body,0),Vector3(length*0.15,length*0.10,0),dorsal)
	fin(Vector3(-length*0.05,-length*0.07,length*0.07),Vector3(-length*0.16,-length*0.22,length*0.1),Vector3(length*0.13,-length*0.09,length*0.04),fin_color)
	for z in [-1,1]:
		G.ball(fish,Vector3(length*0.062,length*0.062,length*0.028),Vector3(length*0.31,length*0.052,z*length*0.085),G.mat(Color(0.63,0.43,0.12),0.3))
		G.ball(fish,Vector3(length*0.037,length*0.037,length*0.018),Vector3(length*0.315,length*0.052,z*length*0.099),black)
	# Small overlapping scales rendered as subtle flattened ellipsoids on each flank.
	for row in range(4):
		for col in range(8):
			var x := length*(-0.24+col*0.058)
			var y := length*(-0.10+row*0.053)
			var f: float = sqrt(maxf(0.0,1.0-pow(x/(length*0.40),2)-pow(y/(length*0.20*info.body),2)))
			if f<0.25: continue
			for z in [-1,1]:
				G.ball(fish,Vector3(length*0.055,length*0.045,length*0.012),Vector3(x,y,z*length*0.111*f),body,8)
	fish.position = Vector3(-0.15,1.43,3.60)
	fish.rotation.y = 0.12

func fin(a:Vector3,b:Vector3,c:Vector3,m:StandardMaterial3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [a,b,c,a,c,b]: st.add_vertex(p)
	st.generate_normals()
	G.mesh(fish,st.commit(),m)

func hide_fish() -> void:
	if is_instance_valid(fish):
		remove_child(fish)
		fish.queue_free()
	fish = null
