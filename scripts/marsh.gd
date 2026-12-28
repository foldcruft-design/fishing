extends RefCounted
# Build the small blade atlases once per visit, then draw whole stands in cells.
const Geo=preload("res://scripts/geography.gd")
var r:=RandomNumberGenerator.new()
var bank:Node3D
var poses:Array[Transform3D]=[]
var tint:Array[Color]=[]

func blade(im:Image,x:float,h:float,lean:float,droop:float,width:float,c:Color) -> void:
	var size:=float(im.get_width())
	var old:=Vector2(x,size-1.)
	for i in range(1,13):
		var t:=i/12.
		var p:=Vector2(x+lean*t*(.23+.77*t),size-1.-h*t*(1.-t*droop))
		var steps:=ceili(p.distance_to(old))
		var k:=maxi(0,roundi(width*(1.-t)))
		var color:=c*(.55+.53*t)
		color.a=1.
		for j in range(steps):
			var q:=old.lerp(p,float(j)/steps)
			var iy:=int(q.y)
			if iy<0 or iy>=size:continue
			for dx in range(-k,k+1):
				var ix:=int(q.x)+dx
				if ix>0 and ix<size-1:im.set_pixel(ix,iy,color)
		old=p

func grass_texture(tall:bool) -> ImageTexture:
	var im:=Image.create(384,384,false,Image.FORMAT_RGBA8)
	for i in range(92 if tall else 100):
		var x:=r.randf_range(64.,320.)
		var h:=r.randf_range(168.,370.)
		var a:=r.randf_range(-1.,1.)
		h*=1.-.49*pow(absf(x-192.)/132.,2.)
		var c:=Color("8da653").lerp(Color("e5da7d"),r.randf()*.83)
		if i%6==0:c=Color("dfb874")
		if tall:
			blade(im,x,h,95.*a,r.randf_range(.01,.5)*absf(a),r.randf_range(1.,2.15),c)
		else:
			blade(im,x,h*1.37,115.*a+31.,.32+.49*absf(a),r.randf_range(.9,1.96),c)
	im.fix_alpha_edges()
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func vert(st:SurfaceTool,p:Vector3,c:Color,u:float,v:float) -> void:
	st.set_normal(Vector3.UP)
	st.set_color(c)
	st.set_uv(Vector2(u,v))
	st.add_vertex(p)

func panels() -> ArrayMesh:
	# Two folded fans, deliberately offset at the base.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(2):
		var b:=Basis(Vector3.UP,k*1.41)
		for j in range(3):
			var x:=j*.5-.5
			for i in range(2):
				vert(st,b*Vector3(x*(.68+i*.32),i,x*x*.48-.07+i*.21),Color.WHITE,x+.5,1.-i)
		for a in [0,1,2,2,1,3,2,3,4,4,3,5]:st.add_index(a+k*6)
	return st.commit()

func sedge() -> ArrayMesh:
	# Strip geometry breaks the silhouettes even when the player looks straight down.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(10):
		var b:=Basis(Vector3.UP,j*2.39)
		var lean:=r.randf_range(.18,.44)
		var h:=r.randf_range(.48,.97)
		var c:=Color("84933f").lerp(Color("e5c670"),r.randf())
		for i in range(4):
			var t:=i/3.
			for side in [-1,1]:
				var p:=b*Vector3(.013*side*(1.-t*t),h*t-.55*t*t*t,.03+lean*t)
				p.z+=.14*t*t
				vert(st,p,c,t,t)
			if i>0:
				for a in [0,1,2,2,1,3]:st.add_index(j*8+(i-1)*2+a)
	return st.commit()

func rush() -> ArrayMesh:
	# Long, tapering leaves with arching tips around an upright spike.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(8):
		var b:=Basis(Vector3.UP,2.4*j)
		var lean:=r.randf_range(.08,.38)
		var h:=r.randf_range(.59,1.08)
		var c:=Color("4f722b").lerp(Color("abb343"),r.randf())
		for i in range(5):
			var t:=i*.25
			for side in [-1,1]:
				vert(st,b*Vector3(side*.016*(1.-t*t),h*t-lean*.88*t*t*t,.018+t*t*lean),c,t,t)
			if i>0:
				for a in [0,1,2,2,1,3]:st.add_index(j*10+(i-1)*2+a)
	var rings:=[[0.,.008],[.79,.006],[.798,.018],[.962,.016],[.974,.006],[1.,.002]]
	for i in range(rings.size()):
		var h:float=rings[i][0]
		var col:=Color("868939") if i<2 else (Color("412116") if i<4 else Color("daae6f"))
		for j in range(5):
			var a:=j*TAU/5.
			vert(st,Vector3(.105*h+cos(a)*rings[i][1],h,sin(a)*rings[i][1]),col,h,h)
			if i>0:
				var p:=80+(i-1)*5
				var k:=(j+1)%5
				for at in [j,k,k+5,j,k+5,j+5]:st.add_index(p+at)
	return st.commit()

func stamp(x:float,z:float,h:float,w:float,c:Color,angle:float) -> void:
	var y:float=bank.height_at(x,z)
	var b:=Basis(Vector3.UP,angle).scaled_local(Vector3(w,h,w))
	poses.append(Transform3D(b,Vector3(x,y-.065,z)))
	tint.append(c)

func draw(mesh:Mesh,solid:bool,tall:bool) -> void:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/marsh.gdshader")
	mat.set_shader_parameter("volume",solid)
	if not solid:mat.set_shader_parameter("blades",grass_texture(tall))
	bank.plant_mats.append(mat)
	bank.section_grass(mesh,mat,poses,tint)
	poses.clear()
	tint.clear()

func grow(world:Node3D) -> void:
	bank=world
	r.seed=23245
	var fan:=panels()
	for i in range(31500):
		var x:=r.randf_range(-190.,190.)
		if absf(x-Geo.BRIDGE_X)<5.35:continue
		var off:=r.randf_range(-.09,2.8) if i%2==0 else r.randf_range(.28,23.)
		var far:=i%5==1 or i%5==2
		var z:float=bank.far_shore(x)-off if far else bank.shore(x)+off
		if x> -43. and z>16.45:continue
		var h:=r.randf_range(.49,.94)*(.83+.19*sin(2.4*x+z)+.17*sin(z*1.8))
		if off<.32:h*=.66
		if not far:
			h*=.44+.56*smoothstep(.15,.83,absf(off-2.9-.38*sin(.32*x)))
			if z>13. and x> -43.:h*=.48
		var c:=Color("7d974d").lerp(Color("b2ba66"),r.randf())
		if off<1.6 and r.randf()<.31:c=Color("c49b58")
		stamp(x,z,h,r.randf_range(.87,1.51),c,r.randf_range(-1.5,1.5))
	draw(fan,false,false)
	for j in range(9500):
		var x:=r.randf_range(-189.,189.)
		if absf(x-Geo.BRIDGE_X)<5.35:continue
		var z:float=bank.shore(x)+r.randf_range(.05,2.1)
		if j%5==1:z=bank.far_shore(x)-r.randf_range(.05,1.2)
		if j%7==0 and x> -39.:z=r.randf_range(14.86,16.79)
		var h:=r.randf_range(.38,.93)*(.89+.16*cos(x*2.1))
		if z>14.:h*=.55
		stamp(x,z,h,r.randf_range(.77,1.22),Color("b1ba73").lerp(Color("728339"),r.randf()),r.randf()*TAU)
	draw(sedge(),true,false)
	for layer in [0,1]:
		for i in range(5100 if layer==0 else 2450):
			if i<210:
				var patch_x:=r.randf_range(-188.,-148.)
				var margin:float=bank.far_shore(patch_x)
				stamp(patch_x,margin-r.randf_range(-.24,1.8),r.randf_range(1.25,1.96),1.22,Color("869639") if layer==0 else Color.WHITE,r.randf()*TAU)
				continue
			var x:=r.randf_range(-190.,190.)
			var near:=i%4==0
			if absf(x-Geo.BRIDGE_X)<5.3:continue
			var bridge:=x> -76. and x< -54.
			if near and not bridge and (bank.opening(x) or sin(x*.29)<.64):continue
			var high:=x< -145. or (x>8. and x<34.) or (near and bridge)
			var power:=.68+.21*sin(x*.25)+.16*sin(x*1.18)
			if high:power=1.+.11*sin(x*.94)
			if not near and (bridge or (x> -15. and x<6.) or x>136.):power*=.31
			if power<.32:continue
			var off:=r.randf_range(-.36,1.75) if layer==0 else r.randf_range(-.49,.72)
			if near:off*=.48
			var z:float=bank.shore(x)+off if near else bank.far_shore(x)-off
			var h:=power*r.randf_range(1.25,1.98)
			if layer==0:
				stamp(x,z,h,1.32,Color("748844").lerp(Color("b5b95e"),r.randf()*.81),r.randf()*PI)
			else:
				stamp(x,z,h*1.13,.97,Color.WHITE,r.randf()*TAU)
		draw(fan if layer==0 else rush(),layer==1,true)
