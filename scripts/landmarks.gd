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
	name=["Marina","Inlets","Floodplain","Narach","Mosty","Backwater"][region]
	for i in range(195):
		var x:=rng.randf_range(-393.,393.)
		var h:=rng.randf_range(7.,16.)
		var d:=rng.randf_range(1.7,22.)
		var id:int=[2,0,1,0,2,2][region]
		if region==2:
			if sin(x*.047)<.46:continue
			h*=.46
		if region==0 and absf(x)<88.:continue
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
		var tree:int=[2,0,1,0,2,2][region]
		var y:=rng.randf_range(11.,33.)
		cluster(tree,x,z+y,h,h*.94,.75,rng.randf_range(-PI,PI))
		if i%2==0 and not bank.opening(x) and region!=3:
			cluster(3,x,z+.29,1.44,4.,.78,1.42)
	match region:
		0:marina()
		1:snags()
		2:floodplain()
		3:beach()
		4:bridge()
		5:backwater()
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
	var m:=G.mat(Color.WHITE,.74)
	m.vertex_color_use_as_albedo=true
	if not beams.is_empty():G.batch(self,BoxMesh.new(),m,beams,beam_tints)
	if not posts.is_empty():
		var cyl:=CylinderMesh.new()
		cyl.height=1.
		cyl.radial_segments=10
		G.batch(self,cyl,m,posts,post_tints)
	kinds=beams.size()+posts.size()

func pier(x:float,length:float) -> void:
	var z:float=bank.shore(x)-.12
	blocked.append(Rect2(x-1.,z-length,2.,length+.2))
	for j in range(ceili(length/.24)):
		var p:=Vector3(x,.46,z-j*.24)
		beam(p-Vector3.RIGHT*.87,p+Vector3.RIGHT*.87,.228,.088,Color("94704d").darkened(rng.randf()*.18))
		if j%8==0:
			for side in [-1,1]:
				var foot:Vector3=p+Vector3(.76*side,0,0)
				beam(foot-Vector3.UP*1.3,foot+Vector3.UP*.42,.16,.16,Color("493426"),true)
	for side in [-1,1]:
		var root:=Vector3(x+.64*side,.35,z)
		beam(root,root+Vector3.FORWARD*length,.14,.18,Color("613d28"))

func marina() -> void:
	for x in [-122.,-91.,-76.,10.,133.]:pier(x,17. if x==10. else 21.)
	for j in range(22):
		var x:=rng.randf_range(-79.,70.)
		var z:float=bank.far_shore(x)-12.
		var h:=rng.randf_range(4.,11.)
		var root:=Vector3(x,0,z)
		beam(root,root+Vector3.UP*h,7.,8.,Color("7c7c75"))
		for k in range(2,int(h),3):
			beam(root+Vector3(-3.9,k,3.57),root+Vector3(3.9,k,3.57),.12,.96,Color("546975"))
	for x in [-80.,-63.,-43.,-24.,-16.,31.,53.,79.,113.]:
		var p:=Vector3(x,.25,-rng.randf_range(46.,76.))
		beam(p-Vector3.RIGHT*2.7,p+Vector3.RIGHT*2.7,1.5,.57,Color("eae4cf"))
		beam(p,p+Vector3.UP*8.6,.09,.09,Color("eff2dd"))
		beam(p+Vector3.LEFT*2.45,p+Vector3.UP*8.6,.027,.027,Color("dad5ca"))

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
	for i in range(56):
		var x:=rng.randf_range(4.5,13.)
		var p:=Vector3(x,.025,bank.shore(x)-rng.randf_range(0.,3.8))
		var r:=rng.randf_range(.09,.67)
		var stone:=G.mat(Color("7f766c").darkened(rng.randf()*.5),.67)
		G.ball(self,Vector3(r,r*.58,r*1.38),p-Vector3.UP*.14*r,stone,10)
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
	for x in [-121.,-38.,-9.,61.,133.]:pier(x,7.)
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
