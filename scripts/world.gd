extends Node3D
const G = preload("res://scripts/geom.gd")
var location: Dictionary
var water_mat: ShaderMaterial
var env: Environment
var sun: DirectionalLight3D
var camera: Camera3D
var rng := RandomNumberGenerator.new()
var clock := 7.5
var wind := 0.6
var weather := 0
var yaw := 0.0
var pitch := -0.07
var zoom := 0.0
var ripple_time := 100.0
var water_edge := 0.0

func shore(x: float) -> float:
	return sin(x*0.033)*2.1 + sin(x*0.085)*0.65
func far_shore(x: float) -> float:
	return -float(location.bank)+sin(x*0.031)*7.0+sin(x*0.079)*3.2
func height_at(x: float,z: float) -> float:
	var near := z-shore(x)
	var far := far_shore(x)-z
	var h := maxf(near,far)
	if h < 0: return maxf(-float(location.depth),h*0.18)
	var rise := 0.78*(1.0-exp(-h*0.47))
	var noise := (sin(x*0.19)*cos(z*0.13)*0.30+sin(x*0.43+z*0.23)*0.13)*smoothstep(3.0,12.0,h)
	return rise + noise + maxf(h-18.0,0.0)*0.018

func setup(l: Dictionary) -> void:
	location = l
	rng.seed = int(l.seed)
	environment()
	terrain()
	water()
	vegetation()
	camera = Camera3D.new()
	add_child(camera)
	camera.fov = 69.0
	camera.near = 0.045
	camera.far = 340.0
	camera.current = true
	move_camera(0,0,0)
	update_weather(0)

func environment() -> void:
	var world := WorldEnvironment.new()
	add_child(world)
	env = Environment.new()
	var sk := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.19,0.39,0.61)
	sm.sky_horizon_color = Color(0.79,0.82,0.77)
	sm.ground_bottom_color = Color(0.18,0.22,0.19)
	sm.ground_horizon_color = Color(0.73,0.76,0.71)
	sm.sun_angle_max = 20.0
	sk.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sk
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.70,0.79,0.91)
	env.ambient_light_energy = 0.46
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.70,0.75,0.73)
	env.fog_density = 0.0025
	world.environment = env
	sun = DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-29,-38,0)
	sun.light_energy = 1.12
	sun.light_color = Color(1.0,0.88,0.69)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55.0
	# High cloud streaks, with no external textures.
	var cloud := G.mat(Color(0.83,0.86,0.85),1.0)
	cloud.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(13):
		var x := rng.randf_range(-220,220)
		var z := rng.randf_range(-290,-110)
		var y := rng.randf_range(70,105)
		var c := G.ball(self,Vector3(rng.randf_range(23,51),rng.randf_range(1.2,3.8),rng.randf_range(8,21)),Vector3(x,y,z),cloud,16)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func terrain() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ground.gdshader")
	mat.set_shader_parameter("sand",location.sand)
	mat.set_shader_parameter("grass",Color(0.24,0.34,0.15) if int(location.seed)!=222 else Color(0.27,0.37,0.21))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := 2.0
	for ix in range(-95,95):
		for iz in range(-125,23):
			var x := ix*step
			var z := iz*step
			var a := Vector3(x,height_at(x,z),z)
			var b := Vector3(x+step,height_at(x+step,z),z)
			var c := Vector3(x,height_at(x,z+step),z+step)
			var d := Vector3(x+step,height_at(x+step,z+step),z+step)
			for v in [a,b,c,b,d,c]:
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	G.mesh(self,st.commit(),mat)

func water() -> void:
	var p := PlaneMesh.new()
	p.size = Vector2(380,280)
	water_mat = ShaderMaterial.new()
	water_mat.shader = preload("res://shaders/water.gdshader")
	water_mat.set_shader_parameter("water_color",location.water)
	water_mat.set_shader_parameter("flow",location.current)
	var w := G.mesh(self,p,water_mat,Vector3(0,0.02,-105))
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func vegetation() -> void:
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.10
	trunk_mesh.bottom_radius = 0.24
	trunk_mesh.height = 1.0
	trunk_mesh.radial_segments = 7
	var leaf_mesh := SphereMesh.new()
	leaf_mesh.radial_segments = 10
	leaf_mesh.rings = 5
	leaf_mesh.radius = 0.5
	leaf_mesh.height = 1.0
	var pine_mesh := CylinderMesh.new()
	pine_mesh.top_radius = 0.12
	pine_mesh.bottom_radius = 0.65
	pine_mesh.height = 1.0
	pine_mesh.radial_segments = 8
	var trunks: Array[Transform3D] = []
	var leaves: Array[Transform3D] = []
	var leaf_colors: Array[Color] = []
	var pines: Array[Transform3D] = []
	var pine_colors: Array[Color] = []
	for i in range(int(location.trees)):
		var far := i < int(location.trees)*0.76
		var x := rng.randf_range(-150,150)
		var z := far_shore(x)-rng.randf_range(3,27) if far else rng.randf_range(11,44)
		if not far and absf(x)<8: continue
		var y := height_at(x,z)
		var h := rng.randf_range(3.2,8.5)
		var pine := rng.randf()< (0.72 if int(location.seed)==222 else 0.28)
		trunks.append(Transform3D(Basis.IDENTITY.scaled(Vector3(h*0.21,h*0.76,h*0.21)),Vector3(x,y+h*0.36,z)))
		if pine:
			for j in range(3):
				var s := h*(0.66-j*0.13)
				var sc := Vector3(s*0.72,s,s*0.72)
				pines.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(sc),Vector3(x,y+h*(0.42+j*0.20),z)))
				pine_colors.append(Color(0.34,0.45,0.27).lightened(rng.randf_range(0,0.16)))
		else:
			for j in range(4):
				var pos := Vector3(x+rng.randf_range(-h*0.18,h*0.18),y+h*(0.69+j*0.07),z+rng.randf_range(-h*0.18,h*0.18))
				var r := h*rng.randf_range(0.45,0.74)
				leaves.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(r,r*0.95,r)),pos))
				leaf_colors.append(Color(0.35,0.46,0.21).lightened(rng.randf_range(0,0.22)))
	G.batch(self,trunk_mesh,G.mat(Color(0.32,0.24,0.16)),trunks)
	var leaf_mat := G.mat(Color.WHITE)
	leaf_mat.vertex_color_use_as_albedo = true
	G.batch(self,leaf_mesh,leaf_mat,leaves,leaf_colors)
	G.batch(self,pine_mesh,leaf_mat,pines,pine_colors)
	# Reed clusters along shore, grass tufts, pebbles.
	var blade := CylinderMesh.new()
	blade.top_radius = 0.0
	blade.bottom_radius = 0.025
	blade.height = 1.0
	blade.radial_segments = 3
	var blades: Array[Transform3D] = []
	var blade_cols: Array[Color] = []
	var stones: Array[Transform3D] = []
	var stone_cols: Array[Color] = []
	var rock := SphereMesh.new()
	rock.radial_segments = 7
	rock.rings = 3
	for i in range(1600):
		var x := rng.randf_range(-43,43)
		var z := shore(x)+rng.randf_range(1.1,14.0)
		if absf(x)<2.6 and z<8: continue
		var y := height_at(x,z)
		var h := rng.randf_range(0.12,0.40)
		if z-shore(x)<2.5 and absf(x)>3.0: h *= 3.6
		for j in range(2):
			var b := Basis(Vector3(0.2,0,1.0).normalized(),rng.randf_range(-0.25,0.25)).scaled(Vector3(1,h,1))
			blades.append(Transform3D(b,Vector3(x+rng.randf_range(-0.1,0.1),y+h*0.44,z)))
			blade_cols.append(Color(0.38,0.46,0.18).lightened(rng.randf_range(0,0.18)))
		if i%10==0:
			var r := rng.randf_range(0.08,0.38)
			stones.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(r,r*0.47,r*0.72)),Vector3(x,y+0.02,z)))
			stone_cols.append(Color(0.48,0.47,0.41).darkened(rng.randf_range(0,0.2)))
	var vm := G.mat(Color.WHITE)
	vm.vertex_color_use_as_albedo = true
	G.batch(self,blade,vm,blades,blade_cols).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	G.batch(self,rock,vm,stones,stone_cols)

func update_weather(mode: int) -> void:
	weather = mode
	wind = [0.42,0.85,1.1][mode]
	water_mat.set_shader_parameter("wind",wind)
	env.fog_density = [0.0025,0.006,0.010][mode]
	update_time(clock)

func update_time(hour: float) -> void:
	clock = hour
	var day := clampf(sin((clock-5.0)/15.0*PI),0.05,1.0)
	var warm := Color(1.0,0.75,0.53).lerp(Color(1.0,0.96,0.87),day)
	sun.light_color = warm
	sun.light_energy = (0.30+day*1.10)*(1.0-0.28*weather)
	sun.rotation_degrees = Vector3(-12-day*53,-78+(clock-6)*11,0)
	env.ambient_light_energy = (0.30+day*0.26)*(1.0-0.12*weather)
	var sky := env.sky.sky_material as ProceduralSkyMaterial
	sky.sky_top_color = Color(0.15,0.23,0.34).lerp(Color(0.23,0.47,0.72),day).lerp(Color(0.48,0.54,0.59),float(weather)*0.24)
	sky.sky_horizon_color = Color(0.89,0.65,0.46).lerp(Color(0.78,0.84,0.87),day)

func move_camera(new_yaw: float,new_pitch: float,new_zoom: float) -> void:
	yaw = clampf(new_yaw,-0.87,0.87)
	pitch = clampf(new_pitch,-0.48,0.28)
	zoom = clampf(new_zoom,0,1)
	camera.position = Vector3(-0.35, height_at(-0.35,5.1)+1.27,5.1)
	camera.rotation = Vector3(pitch-0.12,yaw,0)
	camera.fov = lerpf(69.0,44.0,zoom)

func ripple(p: Vector3) -> void:
	ripple_time = 0
	water_mat.set_shader_parameter("ripple_center",p)

func tick(delta: float) -> void:
	ripple_time += delta
	water_mat.set_shader_parameter("ripple_age",ripple_time)
