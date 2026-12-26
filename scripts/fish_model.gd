extends Node3D
const G=preload("res://scripts/geom.gd")
const C=preload("res://scripts/catalog.gd")
const ATLAS=preload("res://assets/materials/shore_atlas.jpg")
var body_mat:ShaderMaterial
var fins:Array[ShaderMaterial]=[]
var fish_length:=0.4
var body_depth:=0.12
var species:=0

func create(id:int,weight:float) -> void:
	species=id
	var info:Dictionary=C.FISH[id]
	fish_length=clampf(pow(weight/0.85,1.0/3.0)*0.37,0.16,0.84)
	if id==1:fish_length*=1.33
	var L:=fish_length
	var profile:float=info.body
	# Anatomical cross-sections, tail root to snout. Bream has a high back,
	# roach/ide narrow head, carp a deep body and thick caudal peduncle.
	var width:=0.105 if id in [0,3,4] else .078
	body_depth=L*0.18*profile
	body_mat=ShaderMaterial.new()
	body_mat.shader=preload("res://shaders/fish.gdshader")
	body_mat.set_shader_parameter("skin_atlas",ATLAS)
	body_mat.set_shader_parameter("species_color",info.color)
	body_mat.set_shader_parameter("body_height",body_depth)
	body_mat.set_shader_parameter("length",L)
	body_mat.set_shader_parameter("species_id",id)
	var sections=[
		Vector4(-0.455,0.035,0.048,-0.020),
		Vector4(-0.37,0.055,0.075,-0.022),
		Vector4(-0.25,0.082,0.132,-0.015),
		Vector4(-0.09,0.112,0.176,0.005),
		Vector4(0.08,0.124,0.195,0.012),
		Vector4(0.22,0.117,0.166,0.004),
		Vector4(0.33,0.086,0.115,-0.005),
		Vector4(0.43,0.052,0.063,-0.016),
		Vector4(0.485,0.024,0.031,-0.032),
		Vector4(0.50,0.006,0.014,-0.034)
	]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts:Array[PackedVector3Array]=[]
	var steps:=56
	var sides:=36
	for i in range(steps+1):
		var t:=float(i)/steps*(sections.size()-1)
		var k:=mini(floori(t),sections.size()-2)
		var a:Vector4=sections[maxi(k-1,0)]
		var b:Vector4=sections[k]
		var c:Vector4=sections[k+1]
		var d:Vector4=sections[mini(k+2,sections.size()-1)]
		var u:=clampf(t-k,0,1)
		var s:Vector4=0.5*((2.0*b)+(-a+c)*u+(2.0*a-5.0*b+4.0*c-d)*u*u+(-a+3.0*b-3.0*c+d)*u*u*u)
		var ring:=PackedVector3Array()
		for j in range(sides+1):
			var angle:=j*TAU/sides
			var y:=sin(angle)*maxf(s.z,0.008)*profile+s.w
			if id==1 and s.x>.31:y=y*.7-.007
			var z:=cos(angle)*maxf(s.y,0.008)*width/0.125
			ring.append(Vector3(s.x,y,z)*L)
		pts.append(ring)
	for i in range(steps):
		for j in range(sides):
			for pair in [[i,j],[i,j+1],[i+1,j],[i,j+1],[i+1,j+1],[i+1,j]]:
				st.set_uv(Vector2(float(pair[0])/steps,float(pair[1])/sides))
				st.add_vertex(pts[pair[0]][pair[1]])
	st.index()
	st.generate_normals()
	st.generate_tangents()
	G.mesh(self,st.commit(),body_mat)
	var fincol:=Color(0.47,0.21,0.13) if id in [0,3,4] else (Color(0.36,0.28,0.18) if id in [3,4] else Color(0.32,0.35,0.30))
	# Fan-shaped, gently cambered fins with individual radial rays.
	fin(Vector3(-0.438,0,0),[Vector3(-0.60,0.151,0.0),Vector3(-0.57,0.061,0.0),Vector3(-0.52,0,0),Vector3(-0.57,-0.061,0.0),Vector3(-0.61,-0.145,0)],L,fincol)
	var dr:=0.28*profile
	var dorsal_end: float = -0.27 if id==1 else -0.16
	fin(Vector3(-0.025,0.152*profile,0),[Vector3(0.09,0.175*profile,0),Vector3(0.015,dr,0),Vector3(-0.085,dr*0.88,0),Vector3(dorsal_end,0.138*profile,0)],L,fincol.darkened(0.13))
	var anal_end:float=-0.34 if id in [1,5] else -0.25
	fin(Vector3(-0.045,-0.155*profile,0),[Vector3(-0.14,-0.24*profile,0),Vector3(-0.23,-0.19*profile,0),Vector3(anal_end,-0.085*profile,0)],L,fincol)
	for sign in [-1,1]:
		fin(Vector3(0.20,-0.055*profile,sign*0.075),[Vector3(0.06,-0.155*profile,sign*0.14),Vector3(-0.10,-0.13*profile,sign*0.16),Vector3(-0.01,-0.07*profile,sign*0.12)],L,fincol)
		fin(Vector3(-0.02,-0.13*profile,sign*0.045),[Vector3(-0.12,-0.225*profile,sign*0.10),Vector3(-0.18,-0.14*profile,sign*0.085)],L,fincol)
		# Flush eye socket, iris and glossy pupil; no protruding cartoon eye.
		var eye_pos:=Vector3(0.356,0.041*profile,sign*0.066*width/0.125)*L
		var socket:=G.mat(Color(0.25,0.26,0.21),0.40)
		G.ball(self,Vector3(0.069,0.069,0.019)*L,eye_pos,socket,24)
		var iris:=G.mat(Color(0.57,0.26,0.10) if id==0 else Color(0.62,0.51,0.28),0.22,0.15)
		G.ball(self,Vector3(0.056,0.056,0.017)*L,eye_pos+Vector3(0,0,sign*0.009*L),iris,24)
		G.ball(self,Vector3(0.031,0.033,0.010)*L,eye_pos+Vector3(0.002*L,0,sign*0.017*L),G.mat(Color(0.012,0.015,0.012),0.13),20)
		var gillmat:=G.mat(info.color.darkened(0.42),0.52)
		var points:Array=[]
		for p in [Vector3(0.29,0.108*profile,0.050),Vector3(0.246,0.045*profile,0.092),Vector3(0.225,-0.045*profile,0.099),Vector3(0.276,-0.124*profile,0.050)]:
			points.append(Vector3(p.x,p.y,p.z*sign*width/0.125)*L)
		G.path(self,points,[0.001*L,0.003*L,0.0028*L,0.001*L],gillmat,8)
		var lippts:Array=[Vector3(0.485,-0.034,sign*0.017)*L,Vector3(0.500,-0.034,sign*0.009)*L,Vector3(0.508,-0.038,0)*L]
		G.path(self,lippts,[0.002*L,0.003*L,0.0015*L],G.mat(info.color.darkened(0.38),0.50),8)
	if id in [0,2]:
		var fan:=[]
		for j in range(15):
			var t:=j/14.
			fan.append(Vector3(.203-.218*t,(.195+.109*sin(PI*(.16+.84*t))+.035*(j%2))*profile,0))
		fin(Vector3(.105,.142*profile,0),fan,L,fincol.darkened(.32))
	G.layer_tree(self,4)

func fin(root_point:Vector3,edge:Array,L:float,c:Color) -> void:
	var m:=ShaderMaterial.new()
	m.shader=preload("res://shaders/fish.gdshader")
	m.set_shader_parameter("skin_atlas",ATLAS)
	m.set_shader_parameter("fin_color",c)
	m.set_shader_parameter("length",L)
	m.set_shader_parameter("is_fin",1.0)
	fins.append(m)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(edge.size()-1):
		for j in range(7):
			var a:Vector3=edge[i].lerp(edge[i+1],j/7.0)
			var b:Vector3=edge[i].lerp(edge[i+1],(j+1)/7.0)
			var ra:=root_point.lerp(a,0.54)+Vector3(0,0,0.006*sin(j*1.7))
			var rb:=root_point.lerp(b,0.54)+Vector3(0,0,0.006*sin((j+1)*1.7))
			var u:float=(float(i)+float(j)/7.0)/maxf(1,edge.size()-1)
			for p in [[root_point,Vector2(u,0)],[ra,Vector2(u,0.54)],[rb,Vector2(u+0.014,0.54)],[ra,Vector2(u,0.54)],[a,Vector2(u,1)],[b,Vector2(u+0.014,1)],[ra,Vector2(u,0.54)],[b,Vector2(u+0.014,1)],[rb,Vector2(u+0.014,0.54)]]:
				st.set_uv(p[1]);st.add_vertex(p[0]*L)
	st.generate_normals()
	G.mesh(self,st.commit(),m)
func animate(phase:float,strength:float) -> void:
	body_mat.set_shader_parameter("swim",strength)
	body_mat.set_shader_parameter("phase",phase)
	for m in fins:
		m.set_shader_parameter("swim",strength)
		m.set_shader_parameter("phase",phase)
