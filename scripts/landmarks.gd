extends Node3D
const G=preload("res://scripts/geom.gd")
const GROVES=preload("res://assets/materials/groves.webp")
var bank:Node3D
var region:int
var rng:=RandomNumberGenerator.new()
var beams:Array[Transform3D]=[]
var beam_tints:Array[Color]=[]
var posts:Array[Transform3D]=[]
var post_tints:Array[Color]=[]
var blocked:Array[Rect2]=[]
var grove:=[[],[],[],[]]
var tints:=[[],[],[],[]]
var kinds:=0
var flotilla:Array[Node3D]=[]
var swell:=0.
const Geo=preload("res://scripts/geography.gd")

func beam(a:Vector3,b:Vector3,width:float,height:float,c:Color,round_post:=false) -> void:
	var direction:=b-a
	var y:=direction.normalized()
	var x:=Vector3.RIGHT if absf(y.x)<.001 else y.cross(Vector3.UP).normalized()
	var pose:=Transform3D(Basis(x*width,direction,x.cross(y)*height),(a+b)*.5)
	if round_post:
		posts.append(pose)
		post_tints.append(c)
	else:
		beams.append(pose)
		beam_tints.append(c)

func cluster(id:int,x:float,z:float,height:float,wide:float,shade:float,angle:=0.,base:=-99.) -> void:
	var y:float=bank.height_at(x,z) if base< -90. else base
	var b:=Basis(Vector3.UP,angle).scaled_local(Vector3(wide,height,1.))
	grove[id].append(Transform3D(b,Vector3(x,y+height*(.39 if id==3 else .448),z)))
	tints[id].append(Color(shade,shade,shade*.97))

func build(world:Node3D) -> void:
	bank=world
	region=world.region
	rng.seed=bank.location.seed*343
	name=["Marina","Inlets","Floodplain","Narach","Mosty","Backwater","Braslav","Vitebsk","Svityaz"][region]
	for i in range(195):
		var x:=rng.randf_range(-393.,393.)
		var h:=rng.randf_range(7.,16.)
		var d:=rng.randf_range(1.7,22.)
		var id:int=[2,0,1,0,2,2,0,2,0][region]
		if region==2:
			if sin(x*.047)<.46:continue
			h*=.46
		if region in [0,7] and absf(x)<88.:continue
		if region==5 and sin(x*.096)<-.52:continue
		cluster(id,x,bank.far_shore(x)-d,h,h*rng.randf_range(.8,1.7),rng.randf_range(.44,.8),rng.randf_range(-.4,.4))
	# Short, staggered layers cover the waterline without a straight row of billboards.
	for i in range(380):
		var x:=rng.randf_range(-269.,269.)
		var h:=rng.randf_range(.92,2.1)
		if region==3 or (region==1 and x>0.):continue
		if region in [0,4] and i%3!=0:continue
		cluster(3,x,bank.far_shore(x)-rng.randf_range(.0,1.),h,4.*h,.68)
	for i in range(122):
		var x:=rng.randf_range(-205.,205.)
		var z:float=bank.shore(x)
		if region==2 and sin(x*.15)<.67:continue
		var h:=rng.randf_range(5.4,11.)
		var tree:int=[2,0,1,0,2,2,0,2,0][region]
		var y:=rng.randf_range(11.,33.)
		cluster(tree,x,z+y,h,h*.94,.75,rng.randf_range(-PI,PI))
		if i%2==0 and not bank.opening(x) and region!=3:
			cluster(3,x,z+.29,1.44,4.,.78,1.42)
	for dock in Geo.PIERS[region]:pier(dock[0],dock[1])
	match region:
		0:marina()
		1:snags()
		2:floodplain()
		3:beach()
		4:bridge()
		5:backwater()
		6:
			island(-63.,-89.,32.)
			island(77.,-129.,54.)
			boat(16.,-34.,true,.48,1.2)
			boat(-24.,-54.,true,-.52,.88)
			boat(117.,bank.shore(115.)-7.,false,1.51,1.)
		7:embankment()
		8:
			boat(-4.42,bank.shore(-6.)-5.8,false,1.35,1.)
			snags()
	for i in range(4):
		if grove[i].is_empty():continue
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://shaders/tree.gdshader")
		mat.set_shader_parameter("foliage",GROVES)
		mat.set_shader_parameter("tile",Vector2(float(i%2)*.5,floorf(i*.5)*.5))
		mat.set_shader_parameter("brightness",.81)
		var coords:Array[Transform3D]=[]
		var shade:Array[Color]=[]
		coords.assign(grove[i])
		shade.assign(tints[i])
		var quad:=QuadMesh.new()
		quad.size=Vector2.ONE
		G.batch(self,quad,mat,coords,shade).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m:=ShaderMaterial.new()
	m.shader=preload("res://shaders/landmark.gdshader")
	if not beams.is_empty():G.batch(self,BoxMesh.new(),m,beams,beam_tints)
	if not posts.is_empty():
		var cyl:=CylinderMesh.new()
		cyl.height=1.
		cyl.radial_segments=10
		G.batch(self,cyl,m,posts,post_tints)
	kinds=beams.size()+posts.size()

func pier(x:float,length:float) -> void:
	var z:float=bank.shore(x)-.12
	blocked.append(Rect2(x-.86,z-length,1.72,length+1.68))
	for i in range(1,8):
		var mid:=Vector3(x,.46-.042*maxi(0,i-2),z+i*.235)
		beam(mid-Vector3.RIGHT*.87,mid+Vector3.RIGHT*.87,.228,.088,Color("947451").darkened(i*.022))
	for j in range(ceili(length/.24)):
		var p:=Vector3(x,.46,z-j*.24)
		beam(p-Vector3.RIGHT*.87,p+Vector3.RIGHT*.87,.228,.088,Color("94704d").darkened(rng.randf()*.18))
		if j%8==0:
			for side in [-1,1]:
				var foot:Vector3=p+Vector3(.76*side,0,0)
				beam(foot-Vector3.UP*1.3,foot+Vector3.UP*.42,.16,.16,Color("493426"),true)
				beam(foot+Vector3.UP*.4,foot+Vector3.UP*.44,.174,.174,Color("baa07c"),true)
				for k in range(3):
					var a:=foot+Vector3.UP*(.27+k*.026)
					beam(a,a+Vector3.UP*.022,.18,.18,Color("c4ac87"),true)
				if j%24==0:
					var f:=foot+Vector3(.22*side,-.16,0.)
					beam(f-Vector3.UP*.19,f+Vector3.UP*.19,.16,.16,Color("e5dfce"),true)
					beam(foot+Vector3.UP*.3,f+Vector3.UP*.2,.018,.018,Color("c7baa8"),true)
		if j%2==0:
			for side in [-1,1]:
				var bolt:=p+Vector3(.64*side,.043,0)
				beam(bolt,bolt+Vector3.UP*.004,.02,.02,Color("473b32"),true)
	for side in [-1,1]:
		var root:=Vector3(x+.64*side,.35,z)
		beam(root,root+Vector3.FORWARD*length,.14,.18,Color("613d28"))

func marina() -> void:

	for j in range(22):
		var x:=rng.randf_range(-79.,70.)
		var z:float=bank.far_shore(x)-12.
		var h:=rng.randf_range(4.,11.)
		var root:=Vector3(x,0,z)
		beam(root,root+Vector3.UP*h,7.,8.,Color("7c7c75"))
		for k in range(2,int(h),3):
			beam(root+Vector3(-3.9,k,3.57),root+Vector3(3.9,k,3.57),.12,.96,Color("546975"))
	for x in [-80.,-43.,-16.,31.,53.,79.,113.]:
		boat(x,-rng.randf_range(42.,76.),true,rng.randf_range(-.7,.7),rng.randf_range(.84,1.3))
	boat(12.1,bank.shore(10.)-8.,false,1.51,1.)

func snags() -> void:
	for i in range(42):
		var x:float=[-151.,-16.,23.,89.,154.][i%5]+rng.randf_range(-6.,6.)
		var root:=Vector3(x,-.25,bank.shore(x)-rng.randf_range(4.,21.))
		var top:=root+Vector3(rng.randf_range(-1.,1.),rng.randf_range(.48,2.25),rng.randf_range(-.7,.7))
		var bark:=Color("594839").darkened(rng.randf()*.21)
		var knee:=root.lerp(top,.67)+Vector3(rng.randf_range(-.24,.24),0,.05)
		var r:=rng.randf_range(.095,.21)
		beam(root,knee,r,r,bark,true)
		beam(knee,top,r*.61,r*.61,bark,true)
		for j in range(i%4):
			var twig:=knee+Vector3(rng.randf_range(-.73,.73),rng.randf_range(.16,.88),rng.randf_range(-.45,.45))
			beam(knee,twig,r*.34,r*.34,bark,true)
			beam(twig,twig+Vector3(.1,.2,.08),.024,.024,bark,true)
	for x in [-116.,-33.,5.]:
		cluster(0,x,bank.far_shore(x)-2.,17.,21.,.55)

func floodplain() -> void:
	for x in [-159.,-63.,-7.,36.,121.,178.]:
		var z:float=bank.shore(x)
		cluster(1,x,z+.8,7.9,10.6,.88,.44)
		cluster(1,x,z+.8,7.9,10.6,.71,-.33)
		var root:=Vector3(x,0,z+.8)
		for j in range(7):
			var joint:=root+Vector3(.14,1.1,.04)
			var tip:=joint+Vector3(cos(j*2.4)*1.6,2.,sin(j*2.4)*1.3)
			beam(joint,tip,.11,.14,Color("413427"),true)
		beam(root,root+Vector3(.14,1.1,.04),.34,.32,Color("45352b"),true)
		bank.trunks.append(Vector2(x,z+.8))
	for x in [-51.,19.,79.,166.]:
		var edge:float=bank.far_shore(x)
		var sand:=G.mat(Color("b59d72"),.98)
		G.ball(self,Vector3(37.,1.05,16.),Vector3(x,-.15,edge+3.),sand,44)
		for j in range(5):cluster(3,x+j*2.-6.,edge+4.,1.15,4.,.77,0.,.26)

func beach() -> void:
	for i in range(22):
		var x:float=-127.+i*12.7
		var p:=Vector3(x,.04,-53.-cos(x*.042)*3.)
		G.ball(self,Vector3(.48,.65,.48),p,G.mat(Color("ee5927") if i%4==0 else Color("eee3c5")),12)
	for x in [-172.,-82.,-19.,75.,156.]:
		var z:float=bank.shore(x)
		for i in range(6):
			var root:=Vector3(x+rng.randf_range(-4.,4.),0,z+rng.randf_range(3.,9.))
			var h:=rng.randf_range(8.,16.)
			beam(root,root+Vector3.UP*h*.73,.28,.28,Color("7c553a"),true)
			cluster(0,root.x,root.z,h*.66,h*.56,.77,.15,h*.37)
			bank.trunks.append(Vector2(root.x,root.z))

func bridge() -> void:
	var a:=Vector3(44.,5.6,20.)
	var b:=Vector3(1.,5.6,-112.)
	var across:=Vector3.UP.cross((b-a).normalized())
	var iron:=Color("375359")
	var rail:=Color("c48650")
	beam(a,b,3.12,.44,Color("645349"))
	for side in [-1,1]:
		var offset:Vector3=across*(1.46*side)
		beam(a+offset+Vector3.UP,b+offset+Vector3.UP,.085,.12,rail)
		var last:=a+offset
		for j in range(81):
			var t:=j/80.
			var p:=a.lerp(b,t)+offset
			var h:=1.6+10.3*pow((t-.5)/.35,2.) if t>=.15 and t<=.85 else lerpf(-3.,11.9,minf(t,1.-t)/.15)
			var q:=p+Vector3.UP*h
			if j>0:beam(last,q,.135,.135,iron,true)
			if j%2==0 and h>0.:beam(p,q,.064,.064,iron)
			beam(p,p+Vector3.UP,.072,.077,rail)
			last=q
	for t in [.15,.85]:
		var at:=a.lerp(b,t)
		for side in [-1,1]:
			var p:Vector3=at+across*(1.78*side)
			beam(p-Vector3.UP*7.,p+Vector3.UP*12.55,.69,.74,iron)
			beam(p-Vector3.UP*7.,p-Vector3.UP*3.1,1.8,1.8,Color("88837d"))
			beam(p+Vector3.UP*7.,at-across*(1.78*side)+Vector3.UP*11.7,.25,.25,iron)
			bank.trunks.append(Vector2(p.x,p.z))
		beam(at-across*2.15+Vector3.UP*12.,at+across*2.15+Vector3.UP*12.,.82,.64,iron)
	for t in [0.,.075,.925,1.]:
		var at:=a.lerp(b,t)
		beam(at-Vector3.UP*6.,at,2.2,1.8,Color("81786c"))

func backwater() -> void:
	boat(-11.,bank.shore(-9.)-3.8,false,1.48,1.)
	for x in [-135.,-31.,21.,94.,162.]:
		var p:=Vector3(x,0,bank.far_shore(x)-1.9)
		for side in [-1,1]:
			for d in [-1,1]:
				var post:=p+Vector3(2.6*side,0,1.7*d)
				beam(post-Vector3.UP*1.1,post+Vector3.UP*1.7,.23,.23,Color("493e31"))
			beam(p+Vector3(0,4.8,0),p+Vector3(3.7*side,3.55,0),5.5,.2,Color("723b28"))
		beam(p+Vector3.UP,p+Vector3.UP*3.6,4.4,6.1,Color("8b613d"))
		beam(p+Vector3.LEFT*2.8+Vector3(0,2.5,2.24),p+Vector3.RIGHT*2.8+Vector3(0,2.5,2.24),.15,.88,Color("24383a"))
		for k in range(7):
			var start:=p+Vector3(k*.91-2.75,2.,2.34)
			beam(start,start+Vector3.UP,.085,.11,Color("aa9067"))
		beam(p+Vector3(-2,3.8,0),p+Vector3(-2,5.3,0),.43,.47,Color("6a4732"))
	for i in range(175):
		var x:=rng.randf_range(-198.,198.)
		if bank.opening(x):continue
		cluster(3,x,bank.shore(x)-rng.randf_range(.2,2.1),rng.randf_range(1.,1.8),3.7,.76,0.,-.16)

func island(x:float,z:float,r:float) -> void:
	G.ball(self,Vector3(r*2.,5.,r*.91),Vector3(x,-1.34,z),G.mat(Color("514e30")),44)
	for i in range(32):
		var dx:=rng.randf_range(-r*.89,r*.89)
		var h:=rng.randf_range(4.,12.)*(1.-absf(dx/r)*.45)
		cluster(0 if i%3 else 2,x+dx,z+rng.randf_range(-5.,5.),h,h*.85,rng.randf_range(.55,.88),rng.randf_range(-.3,.3),.19)
		cluster(3,x+dx,z+r*.26,1.9,6.,.73,0.,.07)

func embankment() -> void:
	var concrete:=Color("8a8275")
	var zinc:=Color("424f57")
	for j in range(13):
		var a:=Vector3(-19.-j*4.,6.,-j*13.)
		var b:=a+Vector3(-4.,0.,-13.)
		beam(a,b,10.,1.1,concrete)
		for edge in [-1,1]:
			var rail:=Vector3(4.7*edge,1.5,-1.45*edge)
			beam(a+rail,b+rail,.13,.11,zinc)
			for k in range(10):
				var top:=a.lerp(b,k*.1)+rail
				beam(top-Vector3.UP,top,.072,.072,zinc)
		if j%2==1:
			beam(a-Vector3.UP*7.,a,3.8,7.,concrete)
			beam(a+Vector3.UP*.4,a+Vector3.UP*6.,.13,.13,zinc)
	for j in range(-18,18):
		var x:=float(j*6)
		var a:=Vector3(x,.9,bank.far_shore(x))
		var b:=Vector3(x+6.,.9,bank.far_shore(x+6.))
		beam(a,b,1.8,2.4,concrete)
		var h:=rng.randf_range(6.,12.)
		var root:=a+Vector3(0,0,-14.-2.*sin(j*3.4))
		if j%4==0 or absf(x-19.)<14.:
			cluster(2,x,a.z-5.,9.,10.,.57,.14,.95)
			continue
		var pastel:=Color(["a17057","bea779","9b8064","a59c80","9f7762"][abs(j)%5])
		beam(root,root+Vector3.UP*h,6.,9.,pastel)
		var peak:=root+Vector3.UP*(h+2.6)
		for side in [-1,1]:
			beam(peak,root+Vector3(3.21*side,h,0),9.2,.3,Color("713e31"))
		beam(root+Vector3(1.7,h,2.),root+Vector3(1.7,h+2.3,2.),.57,.64,Color("683e34"))
		if j%3==0:cluster(0,x+1.,a.z-3.1,8.5,6.6,.72,0.,1.1)
		beam(root+Vector3.UP*h,root+Vector3.UP*(h+.63),6.1,9.3,Color("524941"))
		for k in range(3,int(h),3):
			for l in [-1,1]:
				var w:=root+Vector3(l*1.35,k,4.52)
				beam(w,w+Vector3.UP*1.6,1.1,.12,zinc)
			var ledge:=root+Vector3(0,k+1.94,4.55)
			beam(ledge-Vector3.RIGHT*3.,ledge+Vector3.RIGHT*3.,.22,.19,Color("dbbe97"))
	var ivory:=Color("c4b599")
	var cap:=G.mat(Color("436765"),.41,.18)
	var base:=Vector3(19,0,-128)
	beam(base,base+Vector3.UP*18.,25.,19.,ivory)
	for i in range(-4,5):
		var pier_base:=base+Vector3(i*2.7,1.,9.54)
		beam(pier_base,pier_base+Vector3.UP*17.,.49,.62,Color("e1d5bc"))
		for k in [4.,11.]:
			var sill:=pier_base+Vector3(1.3,k,.04)
			beam(sill,sill+Vector3.UP*3.5,1.18,.19,zinc)
	for j in [-1,0,1]:
		var tower:=base+Vector3(j*9.,16.,8. if j!=0 else -2.)
		var h:=11. if j!=0 else 15.
		beam(tower,tower+Vector3.UP*h,6.,6.,ivory)
		for k in [3,8]:
			var p:Vector3=tower+Vector3.UP*k
			beam(p,p+Vector3.UP*.6,6.7,6.7,Color("c0ae85"))
			beam(p+Vector3(0,-2.6,3.05),p+Vector3(0,-.4,3.05),1.6,.15,zinc)
		var crown:=tower+Vector3.UP*h
		G.ball(self,Vector3(7.,7.,7.),crown,cap,24)
		beam(crown-Vector3.UP*.51,crown,6.8,6.8,Color("876e47"))
		G.tube(self,crown+Vector3.UP*2.,crown+Vector3.UP*8.,2.5,cap,.11,20)
		beam(crown+Vector3.UP*8.,crown+Vector3.UP*10.,.21,.21,Color("d4ac56"))
		beam(crown+Vector3(-.72,9.,0),crown+Vector3(.72,9.,0),.21,.21,Color("d4ac56"))

func rock_boats(dt:float) -> void:
	swell+=dt
	for craft in flotilla:
		var t:=swell*1.36+craft.position.x
		craft.position.y=.045+.027*sin(t)
		craft.rotation.x=.033*sin(t*.71)
		craft.rotation.z=.014*cos(t*.96)

func sail_panel(craft:Node3D,foot:float,cloth:Material) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(9):
		for col in range(10):
			for ij in [Vector2.ZERO,Vector2.DOWN,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE,Vector2.RIGHT]:
				var u:float=(col+ij.x)/10.
				var v:float=(row+ij.y)/9.
				st.add_vertex(Vector3(.5+foot*u*(1.-v),1.24+v*6.1+u*.16,.42*sin(u*PI)*(1.-v)))
	st.generate_normals()
	G.mesh(craft,st.commit(),cloth)

func boat(x:float,z:float,sail:bool,angle:float,factor:float) -> void:
	var craft:=Node3D.new()
	add_child(craft)
	flotilla.append(craft)
	craft.position=Vector3(x,.05,z)
	craft.rotation.y=angle
	craft.scale=Vector3.ONE*factor*(1. if sail else .65)
	var hull:=G.mat(Color("ece7d7") if sail else Color("305357"),.54)
	var stripe:=G.mat(Color("923325") if sail else Color("c48c4c"))
	var wood:=G.mat(Color("986948"))
	var steel:=G.mat(Color("a9b5b4"),.35,.42)
	var glass:=G.mat(Color("214054"),.23,.33)
	var ribs:=[[-3.,.57,.58],[-2.8,.81,.54],[-1.9,1.,.51],[-.65,1.1,.48],[.5,1.08,.5],[1.5,.9,.57],[2.5,.51,.68],[3.3,.015,.82]]
	var shell:=SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1,1]:
		var last:=[]
		for rib in ribs:
			var a:=Vector3(rib[0],rib[2],side*rib[1])
			var section:=[a,Vector3(a.x,.03,a.z*.83),Vector3(a.x,-.43,a.z*.51),Vector3(a.x,-.51,0.)]
			if last.size()>0:
				for k in range(3):
					for pt in [last[k],section[k],last[k+1],last[k+1],section[k],section[k+1]]:shell.add_vertex(pt)
				G.tube(craft,last[0],a,.034,wood, -1.,6)
				G.tube(craft,last[0].lerp(last[1],.35),a.lerp(section[1],.35),.041,stripe,-1.,6)
			last=section
		for i in range(1,ribs.size()-1):
			var rib:Array=ribs[i]
			G.tube(craft,Vector3(rib[0],.07,side*rib[1]*.77),Vector3(rib[0],rib[2],side*rib[1]),.033,wood)
	shell.generate_normals()
	hull.cull_mode=BaseMaterial3D.CULL_DISABLED
	G.mesh(craft,shell.commit(),hull)
	G.box(craft,Vector3(.09,.71,1.14),Vector3(-2.98,.2,0),hull)
	for j in range(-6,7):
		var len_v:=5.-absf(j)*.25
		G.box(craft,Vector3(len_v,.055,.123),Vector3(-.29,.116,.13*j),wood)
	if not sail:
		for j in [-1.9,-.35,1.25]:G.box(craft,Vector3(.35,.07,1.8),Vector3(j,.39,0),wood)
		G.tube(craft,Vector3(-2.,.52,-.72),Vector3(1.6,.57,.6),.04,wood)
		G.box(craft,Vector3(.8,.04,.2),Vector3(-1.9,.53,-.68),wood).rotation.y=-.35
		bake_boat(craft)
		return
	G.box(craft,Vector3(2.58,.51,1.52),Vector3(-.26,.62,0),hull)
	G.box(craft,Vector3(2.22,.27,1.36),Vector3(-.26,.92,0),glass)
	G.box(craft,Vector3(2.39,.09,1.42),Vector3(-.26,1.08,0),hull)
	G.tube(craft,Vector3(.5,.4,0),Vector3(.5,7.6,0),.046,steel)
	G.tube(craft,Vector3(.5,1.26,0),Vector3(-2.67,1.4,0),.052,steel)
	for point in [Vector3(-3.,.58,0),Vector3(3.3,.82,0),Vector3(.35,.5,1.)]:
		G.tube(craft,point,Vector3(.5,7.52,0),.015,steel)
	sail_panel(craft,-3.07,hull)
	sail_panel(craft,2.46,hull)
	bake_boat(craft)

# Keep the boat pivot for the swell. Merge the static pieces into one draw call.
func bake_boat(craft:Node3D) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for child in craft.get_children():
		var part:=child as MeshInstance3D
		var m:=part.material_override as StandardMaterial3D
		var data:=part.mesh.surface_get_arrays(0)
		var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
		var ids:Variant=data[Mesh.ARRAY_INDEX]
		var normal_basis:=part.basis.inverse().transposed()
		for index in range(points.size()) if ids==null else ids:
			st.set_color(m.albedo_color)
			st.set_normal((normal_basis*normals[index]).normalized())
			st.add_vertex(part.transform*points[index])
		part.free()
	st.index()
	var paint:=G.mat(Color.WHITE,.54)
	paint.vertex_color_use_as_albedo=true
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	G.mesh(craft,st.commit(),paint)
