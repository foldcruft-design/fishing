extends RefCounted

static func mat(c: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m

static func mesh(parent: Node3D, shape: Mesh, material: Material, p := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = shape
	n.material_override = material
	parent.add_child(n)
	n.position = p
	return n

static func box(parent: Node3D, size: Vector3, p: Vector3, m: Material) -> MeshInstance3D:
	var s := BoxMesh.new()
	s.size = size
	return mesh(parent,s,m,p)

static func ball(parent: Node3D, size: Vector3, p: Vector3, m: Material, segments := 12) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = segments
	s.rings = 6
	var n := mesh(parent,s,m,p)
	n.scale = size
	return n

static func tube(parent: Node3D, a: Vector3, b: Vector3, r: float, m: Material, top := -1.0, segments := 10) -> MeshInstance3D:
	var s := CylinderMesh.new()
	s.top_radius = r if top < 0 else top
	s.bottom_radius = r
	s.radial_segments = segments
	s.height = maxf(a.distance_to(b),0.001)
	var n := mesh(parent,s,m)
	align_tube(n,a,b)
	return n

static func align_tube(n: MeshInstance3D,a: Vector3,b: Vector3) -> void:
	var direction := b-a
	n.position = (a+b)*0.5
	if direction.length_squared() < 0.000001: return
	var y := direction.normalized()
	var axis := Vector3.RIGHT if absf(y.dot(Vector3.FORWARD)) > 0.95 else Vector3.FORWARD
	var x := y.cross(axis).normalized()
	var z := x.cross(y).normalized()
	n.basis = Basis(x,y,z)
	n.scale.y = direction.length()/maxf((n.mesh as CylinderMesh).height,0.001)

static func ring(parent: Node3D,p: Vector3,r: float,t: float,m: Material) -> MeshInstance3D:
	var mesh_shape := TorusMesh.new()
	mesh_shape.inner_radius = maxf(r-t,0.001)
	mesh_shape.outer_radius = r+t
	mesh_shape.rings = 12
	mesh_shape.ring_segments = 8
	return mesh(parent,mesh_shape,m,p)

static func batch(parent: Node3D, shape: Mesh, m: Material, transforms: Array[Transform3D], colors: Array[Color] = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = shape
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i,transforms[i])
		if mm.use_colors: mm.set_instance_color(i,colors[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = m
	parent.add_child(n)
	return n
