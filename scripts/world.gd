extends Node3D
const G = preload("res://scripts/geom.gd")
const ATLAS = preload("res://assets/materials/shore_atlas.jpg")
const Pack=preload("res://scripts/material_pack.gd")
var ground:ShaderMaterial
var loaded_quality:=-1
var sky_id:=-1
var walking:=true
var foot:=Vector2(0,5.1)
var bob:=0.0
var eye_height:=1.64
var trunks:Array[Vector2]=[]
var location: Dictionary
var water_mat: ShaderMaterial
var sky_mat: ShaderMaterial
var env: Environment
var sun: DirectionalLight3D
var camera: Camera3D
var reflect_view: SubViewport
var reflect_camera: Camera3D
var reflect_clock := 0.0
var reduced:=false
var slow_time:=0.
var rng := RandomNumberGenerator.new()
var clock := 7.25
var wind := 0.45
var weather := 0
var yaw := 0.0
var pitch := -0.07
var zoom := 0.0
var ripple_time := 100.0
var water_edge := 0.0
var quality:=1
var time_update := 0.0
var plant_mats: Array[ShaderMaterial] = []
var splashes: Array[Dictionary] = []
var texture_tree: Texture2D

const Geo=preload("res://scripts/geography.gd")
var region:=0
var foliage_sections:=[]
var crossing:=false
var far_bank:=false
var landmarks:Node3D

func shore(x:float) -> float:
	return Geo.coast(region,x)
func far_shore(x:float) -> float:
	return Geo.opposite(region,x)

func height_at(x:float,z:float) -> float:
	return surface(x,z,z-shore(x),far_shore(x)-z)

func surface(x:float,z:float,near:float,far:float)->float:
	var h:=maxf(near,far)
	if h<0.:return h*.32
	if region==Geo.UZ:
		var low:=.48*(1.-exp(-h*1.13))+.022*minf(67.,maxf(0.,h-6.))
		low+=smoothstep(.2,4.,h)*(.10*sin(x*.23+z*.39)+.062*cos(z*.8-x*.32)+.03*sin(x*1.66))
		# Broken lip of the floodplain and a waterlogged hollow around the willow.
		low+=smoothstep(.0,.45,h)*(1.-smoothstep(1.3,3.,h))*(.049*sin(x*4.6+z*2.7)+.043*sin(7.*z-x*2.1))
		var footway:=Geo.path(x)
		var cart:=Geo.track(x)
		if near>0.:
			low-=.57*Geo.hill(x,41.,2.74)*Geo.hill(h,1.08+.33*sin(x*2.),.72)
			for center in [-156.,-15.,103.,244.,-299.,325.]:
				if absf(x-center)<10.:low-=.52*Geo.hill(x,center,3.8)*Geo.hill(h,.76+.42*sin(x*1.6),.61)
			low-=.074*Geo.hill(near,footway,.42)+.081*Geo.hill(absf(near-cart),.68,.29)
			low-=.049*Geo.hill(x,Geo.cut(z),.68)*smoothstep(8.,13.,z)
			if x> -61. and x<225.:
				var lane:=smoothstep(Geo.STREET+7.,Geo.STREET+12.,z)*smoothstep(-61.,-44.,x)*(1.-smoothstep(200.,225.,x))
				low=lerpf(low,.685,lane)
		var ramp:=(1.-smoothstep(4.9,17.,absf(x-Geo.BRIDGE_X)))*smoothstep(10.5,17.,absf(z+5.))
		var bank_y:=lerpf(.026+low,3.99,ramp)
		if x>=-77. and x< -40. and absf(z-51.5)<9.:
			var grade:=lerpf(3.99,.70,smoothstep(-77.,-43.,x))
			bank_y=lerpf(grade,bank_y,smoothstep(3.8,9.,absf(z-51.5)))
		return bank_y
	var scale_h:float=Geo.GRADE[region]
	var rough:=sin(x*.18+region)*cos(z*.16)*.36+sin(x*.43+z*.23)*.12
	var hill:=maxf(0.,h-5.)*.036*(1.+sin(x*.048+region))
	if far>near:
		if region==2:return .37*(1.-exp(-h*.15))+.13*rough
		if region==1:hill+=smoothstep(.2,14.,h)*3.5
		if region==4:hill+=smoothstep(.2,12.,h)*2.1
		if region==3:hill+=smoothstep(.2,31.,h)*4.6
	var small:=(sin(x*2.35+z*1.74)*.029+sin(x*.8-z*1.06)*.037)*smoothstep(.5,2.,h)
	return .022+scale_h*(.72*(1.-exp(-h*.41))+rough*smoothstep(2.,10.,h)+hill)+small

func setup(l:Dictionary,initial_weather:=0) -> void:
	location=l
	region=[43,105,83,222,151,336,613,714,815,923].find(int(l.seed))
	rng.seed=int(l.seed)
	environment()
	terrain()
	water()
	vegetation()
	details()
	landmarks=preload("res://scripts/landmarks.gd").new()
	add_child(landmarks)
	landmarks.build(self)
	camera=Camera3D.new()
	add_child(camera)
	camera.fov=65.0
	camera.near=0.035
	camera.far=670.0
	camera.current=true
	move_camera(0,0,0)
	setup_reflection()
	update_weather(initial_weather)

func environment() -> void:
	var world := WorldEnvironment.new()
	add_child(world)
	env=Environment.new()
	var sk:=Sky.new()
	sk.radiance_size=Sky.RADIANCE_SIZE_128
	sky_mat=ShaderMaterial.new()
	sky_mat.shader=preload("res://shaders/sky.gdshader")
	if ResourceLoader.exists("res://assets/materials/sky.jpg"):
		sky_mat.set_shader_parameter("sky_photo",load("res://assets/materials/sky.jpg"))
		sky_mat.set_shader_parameter("photo_strength",0.86)
	sk.sky_material=sky_mat
	env.background_mode=Environment.BG_SKY
	env.sky=sk
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color(0.72,0.79,0.85)
	env.ambient_light_energy=0.58
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.fog_enabled=true
	env.fog_light_color=Color(0.67,0.76,0.79)
	env.fog_density=0.0015
	env.fog_sky_affect=0.08
	world.environment=env
	sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-35,-38,0)
	sun.light_energy=0.95
	sun.light_color=Color(1.0,0.94,0.83)
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=65.0
	sun.shadow_bias=0.035
	sun.shadow_normal_bias=0.8
	var bounce:=DirectionalLight3D.new()
	add_child(bounce)
	bounce.light_cull_mask=4
	bounce.rotation_degrees=Vector3(-23,-24,0)
	bounce.light_color=Color(.89,.94,1.)
	bounce.light_energy=.61
	bounce.light_specular=.48
	bounce.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY

func terrain() -> void:
	var mat:=ShaderMaterial.new()
	ground=mat
	mat.shader=preload("res://shaders/ground.gdshader")
	mat.set_shader_parameter("atlas",ATLAS)
	mat.set_shader_parameter("sand",location.sand)
	mat.set_shader_parameter("grass",Color(0.32,0.43,0.20))
	mat.set_shader_parameter("region",region)
	# Strips follow the true edge on both banks. Coarser ground behind the trail.
	for i in range(-12 if region==Geo.UZ else -5,12 if region==Geo.UZ else 5):
		var rows:=[-3.,0.,.4,.8,1.2,1.6,2.,2.5,3.,3.5,4.,5.,6.,7.,8.,9.,10.,11.,12.,13.,14.,15.,16.,17.,18.,19.,20.,21.,22.,24.,26.,28.,30.,34.,38.,44.,52.,64.,80.]
		if region==Geo.UZ:rows=[-3.,-.3,0.,.18,.36,.56,.78,1.,1.2,1.4,1.6,1.8,2.,2.3,2.6,3.,3.5,4.,4.5,5.,5.5,6.,6.5,7.,7.5,8.,8.5,9.,9.5,10.,11.,12.,13.,14.,15.,16.,17.,18.,19.,20.,21.,22.,24.,26.,28.,30.,34.,38.,40.,42.,44.,46.,48.,50.,52.,54.,56.,58.,60.,62.,64.,74.,86.,110.,150.]
		ribbon(i*48.,48.,(.375 if abs(i)<4 else .6) if region==Geo.UZ else .75,rows,false,mat)
	if region==Geo.UZ:
		for i in range(-12,12):
			ribbon(i*48.,48.,.6,[-4.,-.3,0.,.35,.8,1.2,1.6,2.,2.6,3.,4.,5.,6.,7.,8.,9.,11.,13.,15.,17.,19.,21.,24.,28.,34.,41.,53.,66.,80.,98.,126.,168.,220.],true,mat)
		return
	ribbon(-560.,1120.,2.,[-5.,0.,.7,1.5,2.5,4.,6.,9.,12.,16.,21.,27.,33.,42.,58.,72.,98.],true,mat)

func ribbon(x0:float,width:float,step:float,rows:Array,distant:bool,mat:Material) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ix in range(roundi(width/step)+1):
		var x:=x0+ix*step
		var sz:=shore(x)
		var fz:=far_shore(x)
		var edge:=fz if distant else sz
		for j in range(rows.size()):
			var z:float=edge+rows[j]*(-1. if distant else 1.)
			st.add_vertex(Vector3(x,surface(x,z,z-sz,fz-z),z))
			if j==0 or ix==0:continue
			var d:=ix*rows.size()+j
			var b:=d-rows.size()
			for k in ([b-1,b,d-1,d-1,b,d] if distant else [b-1,d-1,b,b,d-1,d]):
				st.add_index(k)
	st.generate_normals()
	G.mesh(self,st.commit(),mat)

func water() -> void:
	var p:=PlaneMesh.new()
	p.size=Vector2(1500,1000)
	water_mat=ShaderMaterial.new()
	water_mat.shader=preload("res://shaders/water.gdshader")
	water_mat.set_shader_parameter("water_color",location.water)
	water_mat.set_shader_parameter("flow",location.current)
	water_mat.set_shader_parameter("region",region)
	var coastline:=Image.create(2048,1,false,Image.FORMAT_RF)
	for i in range(2048):coastline.set_pixel(i,0,Color(shore(i*.5-512.),0.,0.))
	var river_edge:=ImageTexture.create_from_image(coastline)
	water_mat.set_shader_parameter("coastline",river_edge)
	ground.set_shader_parameter("bank_edge",river_edge)
	if region==Geo.UZ:
		for i in range(2048):coastline.set_pixel(i,0,Color(far_shore(i*.5-512.),0.,0.))
		water_mat.set_shader_parameter("other_edge",ImageTexture.create_from_image(coastline))
	var w:=G.mesh(self,p,water_mat,Vector3(0,0.025,-143))
	w.layers=2
	w.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func setup_reflection() -> void:
	reflect_view=SubViewport.new()
	reflect_view.size=Vector2i(640,360)
	reflect_view.world_3d=get_world_3d()
	reflect_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	reflect_view.msaa_3d=Viewport.MSAA_DISABLED
	add_child(reflect_view)
	reflect_camera=Camera3D.new()
	reflect_view.add_child(reflect_camera)
	reflect_camera.current=true
	reflect_camera.cull_mask=1
	reflect_camera.near=0.04
	reflect_camera.far=670.0
	water_mat.set_shader_parameter("reflection_map",reflect_view.get_texture())
	set_quality(quality)
	update_reflection()

func set_quality(mode:int) -> void:
	quality=clampi(mode,0,2)
	reduced=false
	slow_time=0.
	if OS.has_feature("mobile"):
		var h:=maxf(1.,get_viewport().get_visible_rect().size.y)
		get_viewport().scaling_3d_scale=clampf([720.,900.,1080.][quality]/h,.55,1.)
	if loaded_quality!=quality and ground:
		Pack.terrain(ground,int(location.seed),quality)
		loaded_quality=quality
	for group in foliage_sections:
		var mesh:MultiMesh=group[0].multimesh
		mesh.visible_instance_count=int(mesh.instance_count*[.44,.78,1.][quality])
	water_mat.set_shader_parameter("reflection_strength",0.0 if quality==0 else 0.79)
	reflect_view.render_target_update_mode=SubViewport.UPDATE_DISABLED if quality==0 else SubViewport.UPDATE_ONCE
	get_viewport().msaa_3d=Viewport.MSAA_DISABLED if quality==0 or (quality==1 and OS.has_feature("mobile")) else Viewport.MSAA_2X
	sun.directional_shadow_max_distance=35.0 if quality==0 else 65.0
# Reduce render targets without re-decoding large textures during memory pressure.
func ease_gpu() -> void:
	if reduced:return
	reduced=true
	get_viewport().msaa_3d=Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale=minf(.76,get_viewport().scaling_3d_scale)
	sun.directional_shadow_max_distance=27.
	reflect_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	water_mat.set_shader_parameter("reflection_strength",0.)
	for group in foliage_sections:
		var mesh:MultiMesh=group[0].multimesh
		mesh.visible_instance_count=int(mesh.instance_count*.4)

func update_reflection() -> void:
	if reduced or not is_instance_valid(reflect_camera) or quality==0: return
	var t:=camera.global_transform
	var x:=Vector3(t.basis.x.x,-t.basis.x.y,t.basis.x.z)
	var y:=Vector3(-t.basis.y.x,t.basis.y.y,-t.basis.y.z)
	var z:=Vector3(t.basis.z.x,-t.basis.z.y,t.basis.z.z)
	reflect_camera.global_transform=Transform3D(Basis(x,y,z),Vector3(t.origin.x,0.05-t.origin.y,t.origin.z))
	reflect_camera.fov=camera.fov
	var size:=get_viewport().get_visible_rect().size
	if size.y>0:
		var width:=384 if quality==1 else 640
		var h:=maxi(160,roundi(width*size.y/size.x))
		if reflect_view.size!=Vector2i(width,h):reflect_view.size=Vector2i(width,h)
	reflect_view.render_target_update_mode=SubViewport.UPDATE_ONCE

func vegetation() -> void:
	if region==Geo.UZ:return # The meadow has its own grouped vegetation.
	if ResourceLoader.exists("res://assets/materials/vegetation.webp"):
		texture_tree=load("res://assets/materials/vegetation.webp")
	var types: Array[Array] = [[],[],[],[]]
	var colors: Array[Array] = [[],[],[],[]]
	for i in range(int(location.trees)*3):
		var far := i < int(location.trees)*2.55
		var x := rng.randf_range(-450,450) if far else rng.randf_range(-235,235)
		var z := far_shore(x)-rng.randf_range(1.3,36.0) if far else shore(x)+rng.randf_range(27,65)
		if far and region==7 and absf(x)<88.:continue
		if far and region==2 and sin(x*.047)<.56 and i%18!=0:continue
		if far and region==0 and absf(x)<85. and i%6!=0:continue
		if far and region==5 and sin(x*.096)<-.52:continue
		var y:=height_at(x,z)
		if far and i%3==0:
			var bush_height:=rng.randf_range(1.7,4.6)
			var bush_z:=far_shore(x)-1.4
			types[2].append(Transform3D(Basis.IDENTITY.scaled(Vector3(bush_height*2.15,bush_height,1)),Vector3(x,bush_height*.4,bush_z)))
			colors[2].append(Color(.57,.64,.53))
		var size:=rng.randf_range(3.,7.5) if region==2 else rng.randf_range(5.1,14.8)*(1.03+0.29*sin(x*.053+location.seed))
		var r:=rng.randf()
		var tree_type:=0
		if int(location.seed) in [222,105,613,815]:tree_type=1 if r<0.76 else 0
		elif int(location.seed) in [83,336]:tree_type=2 if r<0.63 else 0
		else:tree_type=1 if r<0.34 else (2 if r>0.84 else 0)
		var w:float=size*([0.71,0.60,1.05][tree_type])
		var pos:=Vector3(x,y+size*0.5-0.18,z)
		var b:=Basis(Vector3.UP,rng.randf_range(-0.25,0.25)).scaled_local(Vector3(w,size,1))
		types[tree_type].append(Transform3D(b,pos))
		colors[tree_type].append(Color.WHITE.darkened(rng.randf_range(0.0,0.24)))
		if not far:
			types[tree_type].append(Transform3D(Basis(Vector3.UP,PI/2).scaled(Vector3(w,size,1)),pos))
			colors[tree_type].append(Color.WHITE.darkened(0.12))
	# Two natural reed belts that leave an open fishing peg.
	for i in range(575):
		var x:=rng.randf_range(-210,210)
		if opening(x):continue
		var z:=shore(x)+rng.randf_range(-0.02,1.5)
		var h:=rng.randf_range(0.8,1.95)
		var b:=Basis(Vector3.UP,rng.randf_range(-0.5,0.5)).scaled(Vector3(h*0.90,h,1))
		types[3].append(Transform3D(b,Vector3(x,height_at(x,z)+h*0.37,z)))
		colors[3].append(Color.WHITE.darkened(rng.randf_range(0.0,0.20)))
	if texture_tree:
		var quad:=QuadMesh.new()
		quad.size=Vector2.ONE
		for i in range(4):
			var m:=ShaderMaterial.new()
			m.shader=preload("res://shaders/tree.gdshader")
			m.set_shader_parameter("foliage",texture_tree)
			m.set_shader_parameter("tile",Vector2(float(i%2)*0.5,float(i/2 if i%2==0 else (i-1)/2)*0.5))
			var transforms:Array[Transform3D]=[]
			var tint:Array[Color]=[]
			transforms.assign(types[i])
			tint.assign(colors[i])
			var mm:=G.batch(self,quad,m,transforms,tint)
			mm.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		# Dense textured crown mesh fallback; game still works without optional atlas.
		var leaf:=SphereMesh.new()
		leaf.radial_segments=12
		leaf.rings=8
		var tr:Array[Transform3D]=[]
		var cc:Array[Color]=[]
		for i in range(3):
			for t:Transform3D in types[i]:
				for j in range(7):
					var pos:=t.origin+Vector3(rng.randf_range(-2,2),rng.randf_range(-1,2),rng.randf_range(-2,2))
					tr.append(Transform3D(Basis.IDENTITY.scaled(Vector3(2.5,3.8,2.5)),pos))
					cc.append(Color(0.16,0.26,0.10).lightened(rng.randf_range(0,0.16)))
		var mat:=G.mat(Color.WHITE)
		mat.vertex_color_use_as_albedo=true
		G.batch(self,leaf,mat,tr,cc)
	near_grove()
	grass_and_stones()

func blade_mesh(reed:bool) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count:=6 if reed else 8
	for i in range(count):
		var a:=float(i)*TAU/count+rng.randf_range(-0.22,0.22)
		var dir:=Vector3(cos(a),0,sin(a))
		var side:=Vector3(-sin(a),0,cos(a))
		var h:=rng.randf_range(0.55,1.0)
		var width:=rng.randf_range(0.020,0.038) if reed else rng.randf_range(0.014,0.036)
		var prev_left:=Vector3.ZERO
		var prev_right:=Vector3.ZERO
		for j in range(5):
			var t:=j/4.0
			var center:=dir*(t*t*(0.43 if reed else 0.34))+Vector3.UP*h*t
			var w:=width*(1.0-t*0.98)*(0.65+sin(t*PI)*0.5)
			var left:=center-side*w
			var right:=center+side*w
			if j>0:
				for p in [[prev_left,Vector2(0,(j-1)/4.0)],[left,Vector2(0,t)],[right,Vector2(1,t)],[prev_left,Vector2(0,(j-1)/4.0)],[right,Vector2(1,t)],[prev_right,Vector2(1,(j-1)/4.0)]]:
					st.set_uv(p[1]);st.add_vertex(p[0])
			prev_left=left
			prev_right=right
	st.generate_normals()
	return st.commit()

func grass_and_stones() -> void:
	var normal_blades:=blade_mesh(false)
	var reeds:=blade_mesh(true)
	var grass_mat:=ShaderMaterial.new()
	grass_mat.shader=preload("res://shaders/vegetation.gdshader")
	plant_mats.append(grass_mat)
	var reed_mat:=ShaderMaterial.new()
	reed_mat.shader=grass_mat.shader
	reed_mat.set_shader_parameter("is_reed",1.0)
	plant_mats.append(reed_mat)
	var gt:Array[Transform3D]=[]
	var gc:Array[Color]=[]
	var rt:Array[Transform3D]=[]
	var rc:Array[Color]=[]
	var stone_t:Array[Transform3D]=[]
	var stone_c:Array[Color]=[]
	for i in range(46000):
		var x:=rng.randf_range(-187,187)
		var z:=shore(x)+rng.randf_range(0.20,9.5 if i%3==0 else 26.)
		var is_reed:=z-shore(x)<1.9 and not opening(x)
		if region==Geo.UZ:
			if absf(x-Geo.BRIDGE_X)<5.:continue
			if absf(z-shore(x)-2.9-.38*sin(x*.32))<.43 and rng.randf()<.96:continue
			is_reed=is_reed and z-shore(x)<.62 and sin(x*.34)>.28
		if region!=Geo.UZ and opening(x) and z-shore(x)<(4. if region==3 else 3.) and rng.randf()<0.986:continue
		var y:=height_at(x,z)
		var h:=rng.randf_range(0.15,0.46) if not is_reed else rng.randf_range(0.65,1.52)
		if region==Geo.UZ and not is_reed:
			var margin:=z-shore(x)
			h*=1.08 if margin>3.6 else (.72 if margin>2.2 else 1.23)
			if absf(x-Geo.PEG_X[Geo.nearest(x)])<2.1:h*=.65
		var b:=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(h,h,h))
		var t:=Transform3D(b,Vector3(x,y-0.02,z))
		var color:=Color(0.19,0.29,0.10).lerp(Color(0.44,0.48,0.21),rng.randf_range(0.0,0.62))
		if region==Geo.UZ:
			color*=.70+.14*sin(x*.53+z*.91)
			color.a=1.
		if is_reed:rt.append(t);rc.append(color)
		else:gt.append(t);gc.append(color)
		if i%30==0 and region!=Geo.UZ:
			var r:=rng.randf_range(0.05,0.32)
			stone_t.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(r,r*0.5,r*0.76)),Vector3(x,y+0.01,z)))
			stone_c.append(Color(0.36,0.34,0.29).lightened(rng.randf_range(0,0.25)))
	if region==Geo.UZ:
		# Tufts of fine fescue and sedges on both edges of the towpath.
		for i in range(12500):
			var x:=rng.randf_range(-187.,187.)
			var off:=rng.randf_range(.04,2.52)
			if absf(x-Geo.BRIDGE_X)<5.2 or off>2.48+.38*sin(x*.32):continue
			var z:=shore(x)+off
			var h:=rng.randf_range(.19,.62)*(.81+.22*sin(x*1.41+off))
			if absf(x-Geo.PEG_X[Geo.nearest(x)])<1.6:h*=.55
			var b:=Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(.56,h,.56))
			gt.append(Transform3D(b,Vector3(x,height_at(x,z)-.028,z)))
			gc.append(Color("364622").lerp(Color("87923d"),rng.randf()*.74))
	section_grass(normal_blades,grass_mat,gt,gc)
	section_grass(reeds,reed_mat,rt,rc)
	# Distinct cattail heads above the blades along the waterline.
	var stems:Array[Transform3D]=[]
	var heads:Array[Transform3D]=[]
	for i in range(460):
		var x:=rng.randf_range(-185.,185.)
		if opening(x):continue
		if region==Geo.UZ and (sin(x*.34)<.28 or absf(x-Geo.BRIDGE_X)<6.):continue
		var z:=shore(x)+rng.randf_range(-.25,.42 if region==Geo.UZ else 1.15)
		var root:=Vector3(x,height_at(x,z),z)
		var h:=rng.randf_range(.8,1.69)
		var b:=Basis(Vector3.FORWARD,rng.randf_range(-.22,.22))
		stems.append(Transform3D(b.scaled_local(Vector3(.009,h,.009)),root+b.y*h*.5))
		heads.append(Transform3D(b.scaled_local(Vector3(.037,.21,.037)),root+b.y*(h-.035)))
	var stalk:=CylinderMesh.new()
	stalk.height=1.
	stalk.bottom_radius=.62
	stalk.top_radius=.46
	stalk.radial_segments=6
	G.batch(self,stalk,reed_detail(Color(.33,.37,.11)),stems)
	var seed_head:=CapsuleMesh.new()
	seed_head.radial_segments=8
	seed_head.rings=2
	seed_head.height=1.
	seed_head.radius=.49
	G.batch(self,seed_head,reed_detail(Color(.32,.17,.075)),heads)
	var rock:=SphereMesh.new()
	rock.radial_segments=8
	rock.rings=4
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/river.gdshader")
	G.batch(self,rock,mat,stone_t,stone_c)

func update_weather(mode:int) -> void:
	weather=mode
	wind=Geo.WIND[region]+[0.,.25,.51][mode]
	water_mat.set_shader_parameter("wind",wind)
	for m in plant_mats:m.set_shader_parameter("wind",wind)
	env.fog_density=Geo.FOG[region]+[0.,.001,.005][mode]
	sky_mat.set_shader_parameter("rotation_offset",Geo.SKY_TURN[region])
	sky_mat.set_shader_parameter("overcast",[0.04,0.60,0.85][mode])
	update_time(clock)
func update_time(hour:float) -> void:
	clock=hour
	var key:=2 if region==Geo.UZ or weather>0 else (0 if hour<8.5 else (3 if hour>17.5 else 1))
	if key!=sky_id:
		sky_id=key
		var sky_tex:=Pack.texture("sky"+str(key),4096)
		if sky_tex:
			sky_mat.set_shader_parameter("sky_photo",sky_tex)
			sky_mat.set_shader_parameter("panorama",true)
			sky_mat.set_shader_parameter("photo_strength",0.97)
	var day:=clampf(sin((clock-5.0)/15.0*PI),0.10,1.0)
	sun.light_color=Color(1.0,0.72,0.48).lerp(Color(1.0,0.96,0.90),day)
	sun.light_energy=(0.50+day*0.66)*(1.0-0.30*weather)
	if region==Geo.UZ:
		env.fog_light_color=Color("abb9be")
		env.fog_density=[.0051,.0074,.012][weather]
		env.fog_sky_affect=.26
		env.ambient_light_color=Color("d4dce4")
		sun.light_energy*=.38
		sun.light_color=Color("eee9df")
		sun.shadow_opacity=.49
		sky_mat.set_shader_parameter("winter",true)
	sun.rotation_degrees=Vector3(-8-day*47,152+(clock-6)*11,0)
	env.ambient_light_energy=(0.46+day*0.19)*(1.0-0.13*weather)
	if region==Geo.UZ:env.ambient_light_energy=.77+.14*day
	sky_mat.set_shader_parameter("daylight",day)
	var direction:=sun.global_transform.basis.z.normalized()
	sky_mat.set_shader_parameter("sun_direction",direction)
	water_mat.set_shader_parameter("sun_direction",direction)
	water_mat.set_shader_parameter("horizon_color",Vector3(0.66,0.76,0.80).lerp(Vector3(0.55,0.58,0.60),weather*0.22))

func move_camera(new_yaw:float,new_pitch:float,new_zoom:float) -> void:
	yaw=new_yaw
	pitch=clampf(new_pitch,-1.30,1.15)
	zoom=clampf(new_zoom,0,1)
	var floor_y:=4.046 if crossing else height_at(foot.x,foot.y)
	var dock:=pier_at(foot)
	if dock.has_area():
		var entry:=smoothstep(0.,1.24,dock.end.y-foot.y)
		floor_y=lerpf(floor_y,.504,entry)
	camera.position=Vector3(foot.x,floor_y+eye_height+bob,foot.y)
	camera.rotation=Vector3(pitch-0.09,yaw,0)
	camera.fov=lerpf(64.0,34.7,zoom)

func ripple(p:Vector3) -> void:
	ripple_time=0
	water_mat.set_shader_parameter("ripple_center",p)
	if p.distance_to(camera.position)>24.0:return
	var effect:=Node3D.new()
	add_child(effect)
	effect.position=p
	var mat:=G.mat(Color(0.71,0.84,0.85),0.24,0.1)
	var drops:Array[MeshInstance3D]=[]
	var velocities:Array[Vector3]=[]
	for i in range(13):
		var drop:=G.ball(effect,Vector3(0.022,0.038,0.022),Vector3.ZERO,mat,8)
		drop.layers=2
		drops.append(drop)
		velocities.append(Vector3(rng.randf_range(-0.65,0.65),rng.randf_range(0.6,1.75),rng.randf_range(-0.65,0.65)))
	splashes.append({"node":effect,"age":0.0,"drops":drops,"vel":velocities})
func tick(delta:float) -> void:
	landmarks.rock_boats(delta)
	ripple_time+=delta
	water_mat.set_shader_parameter("ripple_age",ripple_time)
	reflect_clock+=delta
	if OS.has_feature("mobile") and not reduced:
		slow_time=clampf(slow_time+(minf(delta,.08) if delta>.048 else -delta*1.6),0.,3.)
		if slow_time>=2.5:ease_gpu()
	if reflect_clock>(.16 if quality==1 else .10):
		reflect_clock=0.0
		update_reflection()
	for i in range(splashes.size()-1,-1,-1):
		var s:Dictionary=splashes[i]
		s.age+=delta
		var t:float=s.age
		for j in range(s.drops.size()):
			s.drops[j].position=s.vel[j]*t+Vector3.DOWN*4.9*t*t
			s.drops[j].visible=s.drops[j].position.y>0.0
		if t>0.65:
			s.node.queue_free()
			splashes.remove_at(i)


# A continuous walking strip follows the same heightfield that draws the visible bank.
func pier_at(point:Vector2) -> Rect2:
	if is_instance_valid(landmarks):
		for rect in landmarks.blocked:
			if rect.has_point(point):return rect
	return Rect2()

func on_deck() -> bool:
	var dock:=pier_at(foot)
	return dock.has_area() and foot.y<dock.end.y-1.23

func walk_to(p:Vector2) -> void:
	if region==Geo.UZ:
		walk_winter(p)
		for group in foliage_sections:group[0].visible=absf(foot.x-group[1])<54.
		return
	p.x=clampf(p.x,-Geo.LIMIT,Geo.LIMIT)
	var dock:=pier_at(foot)
	# Lock the sides only over water. Travel and shore spawns remain free.
	if dock.has_area() and p.distance_to(foot)<.8 and foot.y<dock.end.y-.87:
		p.x=clampf(p.x,dock.position.x+.29,dock.end.x-.29)
		p.y=maxf(p.y,dock.position.y+.26)
	elif not pier_at(p).has_area() or p.distance_to(foot)>.8:
		p.y=clampf(p.y,shore(p.x)+.35,shore(p.x)+26.)
		for obstacle in trunks:
			var delta:=p-obstacle
			if delta.length()<.48:p=obstacle+delta.normalized()*.48
		p.y=clampf(p.y,shore(p.x)+.35,shore(p.x)+26.)
	else:
		dock=pier_at(p)
		if p.y<dock.end.y-.87:p.x=clampf(p.x,dock.position.x+.29,dock.end.x-.29)
	foot=p
	for group in foliage_sections:
		group[0].visible=absf(p.x-group[1])<54.

func bank_distance()->float:
	if crossing:return 99.
	if far_bank:return far_shore(foot.x)-foot.y
	return foot.y-shore(foot.x)

func walk_winter(p:Vector2)->void:
	var limit:=Geo.WINTER_LIMIT
	p.x=clampf(p.x,-limit,limit)
	var dx:=absf(p.x-Geo.BRIDGE_X)
	var local:=p.distance_to(foot)<.9
	# Two levels at the same XZ. Enter the deck only by its approaches.
	if not local:crossing=false
	if crossing:
		if p.y>13.8 or p.y< -23.8:
			crossing=false
			far_bank=p.y<0.
		else:
			p.x=clampf(p.x,Geo.BRIDGE_X-4.48,Geo.BRIDGE_X+4.48)
			foot=p
			return
	if local and dx<4.53 and ((not far_bank and foot.y>=13.8 and p.y<=13.8) or (far_bank and foot.y<=-23.8 and p.y>=-23.8)):
		crossing=true
		foot=p
		return
	for obstacle in trunks:
		var delta:=p-obstacle
		if delta.length_squared()<.23:
			p=obstacle+delta.normalized()*.49
	p.x=clampf(p.x,-limit,limit)
	if far_bank:
		p.y=clampf(p.y,far_shore(p.x)-38.,far_shore(p.x)-.36)
	else:
		var stop:=56.1 if p.x> -48. and p.x<195. else 59.
		p.y=clampf(p.y,shore(p.x)+.35,stop)
		if p.x>49. and p.x<70. and absf(p.y-47.35)<.46:
			p.y=47.35+(.47 if foot.y>47.35 else -.47)
	dx=absf(p.x-Geo.BRIDGE_X)
	var along:=(-p.y-10.) if far_bank else p.y
	var old:=(-foot.y-10.) if far_bank else foot.y
	if dx<5.4 and along<13.8:
		if local and old>5.1 and along>5.1:
			p.x=Geo.BRIDGE_X+signf(foot.x-Geo.BRIDGE_X)*5.41
		elif far_bank:
			p.y=clampf(p.y,-15.1,minf(-11.82,far_shore(p.x)-.36))
		else:p.y=clampf(p.y,maxf(1.82,shore(p.x)+.35),5.1)
	foot=p

func near_grove() -> void:
	var bark:=G.gear_mat(2,Color(.25,.21,.16),.95)
	var white:=G.gear_mat(2,Color(.66,.65,.56),.93)
	var foliage:=ShaderMaterial.new()
	foliage.shader=preload("res://shaders/tree.gdshader")
	foliage.set_shader_parameter("foliage",texture_tree)
	foliage.set_shader_parameter("tile",Vector2(.5,0) if region in [1,3,6,8] else Vector2.ZERO)
	foliage.set_shader_parameter("brightness",.67)
	var cards:Array[Transform3D]=[]
	for i in range(136):
		var x:=rng.randf_range(-192,192)
		var z:=shore(x)+rng.randf_range(6.,31.)
		if region==2 and sin(x*.062)<.65:continue
		if i<4:
			x=[-4.1,5.4,-7.2,9.3][i]
			z=shore(x)+[3.8,4.2,2.2,3.7][i]
		var base:=Vector3(x,height_at(x,z)-.1,z)
		trunks.append(Vector2(x,z))
		var h:=rng.randf_range(6.,11.)
		var lean:=Vector3(rng.randf_range(-.7,.7),h,rng.randf_range(-.6,.6))
		var mat:=white if i%3==0 else bark
		G.tube(self,base,base+lean*.76,.14,mat,.05,12)
		for j in range(4):
			var a:=j*2.39+i
			var dir:=Vector3(cos(a),0,sin(a))
			var fork:=base+lean*(.26+j*.088)
			G.tube(self,fork,fork+dir*1.25+Vector3.UP*1.4,.056,bark,.016,8)
			var pos:=base+lean*(.61+j*.05)+dir*.86
			cards.append(Transform3D(Basis(Vector3.UP,a+1.4).scaled_local(Vector3(.61*h,h*.83,1)),pos))
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	G.batch(self,quad,foliage,cards)

func opening(x:float) -> bool:
	if region==Geo.UZ:return absf(x-Geo.PEG_X[Geo.nearest(x)])<5.2
	return absf(x-Geo.nearest_pier(region,x)[0])<1.38 or absf(x-Geo.PEG_X[Geo.nearest(x)])<4.2 or region==3 or (region==0 and sin(x*.064)>.14)

func details() -> void:
	if region==Geo.UZ:return
	var id:=int(location.seed)
	if region>=0:
		var rock:=SphereMesh.new()
		rock.radial_segments=12
		rock.rings=7
		var stones:Array[Transform3D]=[]
		for i in range(125):
			var x:=rng.randf_range(-189.,189.)
			var z:=shore(x)-rng.randf_range(.2,8. if id==151 else 2.)
			var r:=rng.randf_range(.16,.88) if id==151 else rng.randf_range(.1,.45)
			if opening(x) and i%6!=0:continue
			stones.append(Transform3D(Basis(Vector3.UP,rng.randf()*PI).scaled_local(Vector3(r*1.7,r*.73,r)),Vector3(x,-r*.12,z)))
		for group in range(13):
			var cx:=rng.randf_range(-177.,177.)
			if region==3 and group==0:cx=6.1
			if absf(cx-Geo.nearest_pier(region,cx)[0])<2.1:continue
			for i in range(14):
				var r:=rng.randf_range(.17,.95)*(1. if i<4 else .41)
				var x:=cx+rng.randf_range(-1.6,1.6)
				var z:=shore(x)+rng.randf_range(-2.2,.34)
				stones.append(Transform3D(Basis(Vector3.UP,rng.randf()*PI).scaled_local(Vector3(r*1.52,r*.86,r)),Vector3(x,-r*.08,z)))
		var stone:=ShaderMaterial.new()
		stone.shader=preload("res://shaders/river.gdshader")
		G.batch(self,rock,stone,stones)
	if id in [336,83,815]:
		var leaf:=CylinderMesh.new()
		leaf.height=.01
		leaf.top_radius=.12
		leaf.bottom_radius=.12
		leaf.radial_segments=12
		var pads:Array[Transform3D]=[]
		for j in range(42 if region in [5,8] else 17):
			var x:=rng.randf_range(-183.,183.)
			if opening(x):continue
			var z:=shore(x)-rng.randf_range(.45,4.6)
			for i in range(22):
				var scale_v:=rng.randf_range(.55,1.3)
				var p:=Vector3(x+rng.randf_range(-1.6,1.6),.04+rng.randf()*.01,z+rng.randf_range(-.65,.65))
				pads.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(scale_v,1.,scale_v*.8)),p))
				if i==0:
					for k in range(6):
						var a:=k*PI/3
						var petal:=G.ball(self,Vector3(.048,.038,.085),p+Vector3(sin(a)*.026,.018,cos(a)*.026),G.mat(Color(.95,.90,.76)))
						petal.rotation.y=a
		var pad:=ShaderMaterial.new()
		pad.shader=preload("res://shaders/river.gdshader")
		pad.set_shader_parameter("pad",true)
		G.batch(self,leaf,pad,pads)
func reed_detail(tint:Color) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/gear.gdshader")
	mat.set_shader_parameter("kind",6)
	mat.set_shader_parameter("base_color",tint)
	return mat

func section_grass(mesh:Mesh,mat:Material,poses:Array[Transform3D],colors:Array[Color]) -> void:
	# Partition once. Iterating every blade for each cell is costly on a long river.
	var cells:={}
	for i in range(poses.size()):
		var cell:=floori(poses[i].origin.x/24.)
		if not cells.has(cell):
			var local:Array[Transform3D]=[]
			var shade:Array[Color]=[]
			cells[cell]=[local,shade]
		cells[cell][0].append(poses[i])
		cells[cell][1].append(colors[i])
	for cell in cells:
		var batch:=G.batch(self,mesh,mat,cells[cell][0],cells[cell][1])
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		foliage_sections.append([batch,cell*24.+12.])

func clear_cast(start:Vector3,aim:Vector3) -> bool:
	if region==Geo.UZ:
		# Overhead spinning cast cannot pass through the bridge slab.
		if minf(start.x,aim.x)<Geo.BRIDGE_X+5.25 and maxf(start.x,aim.x)>Geo.BRIDGE_X-5.25:return false
	var own:=pier_at(Vector2(start.x,start.z))
	if pier_at(Vector2(aim.x,aim.z)).has_area():return false
	for i in range(1,33):
		var p:=start.lerp(aim,i/32.)
		if p.z>=shore(p.x) or p.z<=far_shore(p.x):return false
		for rect in landmarks.blocked:
			if rect!=own and rect.has_point(Vector2(p.x,p.z)):return false
	return true
