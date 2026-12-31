extends RefCounted
# Grounded winter silhouettes for the horizon and branching meshes for the footpaths.
const G=preload("res://scripts/geom.gd")
var r:=RandomNumberGenerator.new()
var st:SurfaceTool
var count:=0
var ink:Image
var trees:Array=[[],[],[]]
var groups:Array=[[],[],[]]
var bank:Node3D

func plant(x:float,z:float,h:float,span:float,kind:int,solid:bool) -> void:
	var y:float=bank.height_at(x,z)-.06
	var b:=Basis(Vector3.UP,r.randf()*TAU).scaled_local(Vector3(span,h,span))
	if solid:
		trees[kind].append(Transform3D(b,Vector3(x,y,z)))
		if z>bank.shore(x) and h>3.5:bank.trunks.append(Vector2(x,z))
	else:
		var rot:=r.randf()*PI
		for i in range(2):
			b=Basis(Vector3.UP,rot+PI*.5*i).scaled_local(Vector3(span,h,1.))
			groups[kind].append(Transform3D(b,Vector3(x,y+.46*h,z)))

func twig(p:Vector2,v:Vector2,thick:float,depth:int) -> void:
	var end:=p+v
	# Thin new growth, including the twigs seen against the sky.
	var k:=floori(thick)
	var n:=ceili(v.length())+1
	for j in range(n):
		var center:=Vector2i(p.lerp(end,j/float(n)))
		for i in range(-k,k+1):
			for t in range(-k,k+1):
				var u:=center.x+i
				var w:=center.y+t
				if u>1 and w>1 and u<510 and w<510:ink.set_pixel(u,w,Color("483b34"))
	if depth==0:return
	for i in [-1,1]:
		var a:float=r.randf_range(.13,.82)*i
		var d:=v.rotated(a)*r.randf_range(.56,.765)
		d.y-=v.length()*.13
		twig(end,d,thick*.58,depth-1)

func bare(kind:int) -> ImageTexture:
	ink=Image.create(512,512,false,Image.FORMAT_RGBA8)
	var root:=Vector2(256,499)
	var base:=104. if kind!=2 else 21.
	twig(root,Vector2(0,-base),7. if kind!=2 else 3.,0)
	for j in range(10):
		var a:=(j/9.-.5)*2.65
		var v:=Vector2(sin(a)*59.,-cos(a)*71.-18.)
		if kind==1:v.x*=.56
		if kind==2:v.y*=1.14
		twig(root-Vector2(0,base-3.),v*r.randf_range(.77,1.04),2.8,6)
	ink.fix_alpha_edges()
	ink.generate_mipmaps()
	return ImageTexture.create_from_image(ink)

func stem(p:Vector3,q:Vector3,width:float,white:bool) -> void:
	var v:=(q-p).normalized()
	var side:=v.cross(Vector3.RIGHT).normalized()
	var n:=5 if width>.005 else 3
	var c:=Color("c4bcb0") if white else Color("42372e").lightened(r.randf()*.065)
	for k in range(n):
		var normal:=side.rotated(v,k*TAU/n)
		st.set_normal(normal)
		st.set_color(c)
		st.add_vertex(p+normal*width)
		st.set_color(c.lightened(.025) if q.y>.66 else c)
		st.add_vertex(q+normal*width*.63)
		var a:=2*k
		var b:=2*((k+1)%n)
		for j in [a,a+1,b,b,a+1,b+1]:st.add_index(count+j)
	count+=2*n

func limb(p:Vector3,v:Vector3,w:float,depth:int) -> void:
	var end:=p+v
	stem(p,end,w,false)
	if depth==0:return
	var axis:=Vector3.UP.rotated(Vector3.FORWARD,r.randf_range(.3,1.4))
	for j in [-1,1]:
		var next:=v.rotated(axis,r.randf_range(.24,.97)*j)*r.randf_range(.53,.8)
		next.y+=v.length()*.10
		limb(end,next,w*.62,depth-1)

func tree(kind:int) -> Mesh:
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	count=0
	var base:=Vector3(.013,.216 if kind!=2 else .055,-.017)
	stem(Vector3.ZERO,base,.032 if kind==0 else .023,kind==1)
	for i in range(11):
		var a:=i*2.399
		var reach:=r.randf_range(.026,.119)
		var v:=Vector3(cos(a)*reach,.139+.082*sin(i*.88),sin(a)*reach)
		if kind==2:v.y*=1.25
		limb(base,v,.013 if kind!=2 else .007,5)
	return st.commit()

func finish(parent:Node3D) -> void:
	for i in range(3):
		var mat:=StandardMaterial3D.new()
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.roughness=.95
		mat.vertex_color_use_as_albedo=true
		var all:Array[Transform3D]=[]
		all.assign(trees[i])
		var model:=tree(i)
		for k in range(-7,7):
			var chunk:Array[Transform3D]=[]
			for tr in all:
				if floori(tr.origin.x/72.)==k:chunk.append(tr)
			if not chunk.is_empty():
				var batch:=G.batch(parent,model,mat,chunk)
				batch.visibility_range_end=175.
				batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var far_mat:=StandardMaterial3D.new()
		far_mat.albedo_texture=bare(i)
		far_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		far_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		far_mat.alpha_scissor_threshold=.175
		far_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		all.assign(groups[i])
		G.batch(parent,QuadMesh.new(),far_mat,all).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
