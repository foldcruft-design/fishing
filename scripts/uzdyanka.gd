extends RefCounted
# Summer study of the river from the bridge to the small settlement.
# Coordinates are local to the game. Z decreases across the channel.
const Geo=preload("res://scripts/geography.gd")
const G=preload("res://scripts/geom.gd")
const X:=Geo.BRIDGE_X
var scene:Node3D
var bank:Node3D
var rng:RandomNumberGenerator
var frame:=Transform3D.IDENTITY
var ends:=SurfaceTool.new()

func populate(parent:Node3D) -> void:
	scene=parent
	bank=parent.bank
	rng=parent.rng
	ends.begin(Mesh.PRIMITIVE_TRIANGLES)
	bridge()
	settlement()
	overhead()
	groves()
	shore_plants()
	var m:=G.mat(Color.WHITE)
	m.vertex_color_use_as_albedo=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	G.mesh(scene,ends.commit(),m)

func box(p:Vector3,w:float,h:float,d:float,paint:Color,roll:=0.) -> void:
	var basis:=Basis(Vector3.BACK,roll).scaled_local(Vector3(w,h,d))
	scene.beams.append(frame*Transform3D(basis,p))
	scene.beam_tints.append(paint)

func rod(a:Vector3,b:Vector3,width:float,c:Color) -> void:
	scene.beam(frame*a,frame*b,width,width,c,true)

func triangle(a:Vector3,b:Vector3,c:Vector3,paint:Color) -> void:
	ends.set_normal(frame.basis*(b-a).cross(c-a).normalized())
	ends.set_color(paint)
	for p in [a,b,c]:ends.add_vertex(frame*p)

func bridge() -> void:
	frame.origin=Vector3(X,0,-5.)
	var wall:=Color("828682")
	var metal:=Color("59605c")
	var rail:=Color("edece2")
	# Low three-span concrete road bridge, dark stringers and overhanging fascia.
	box(Vector3(0,3.8,0),10.,.38,36.,wall)
	box(Vector3(0,4.,0),8.65,.085,180.,Color("494945"))
	for side in [-1,1]:
		box(Vector3(side*3.86,4.05,0),.115,.012,179.,rail)
		for j in range(2):
			box(Vector3(0,4.051,side*(3.+j*7.)),.10,.01,3.,rail)
		box(Vector3(0,1.98,side*17.64),10.,3.97,.78,wall)
		box(Vector3(0,1.55,side*5.86),9.35,3.85,.89,Color("636965"))
		box(Vector3(0,2.73,side*5.86),9.64,.42,1.34,wall)
		box(Vector3(0,.27,side*5.86),9.55,.29,1.06,Color("3c4640"))
		var ex:float=4.88*side
		box(Vector3(ex,3.93,0),.37,.59,36.,Color("a29e91"))
		box(Vector3(ex,3.64,0),.42,.09,36.,metal)
		for z in [-17.8,-11.8,-5.86,0.,5.86,11.8,17.8]:
			box(Vector3(ex,4.55,z),.12,1.06,.12,rail)
			box(Vector3(ex,4.24,z),.19,.13,.2,metal)
		for y in [4.34,4.91]:
			box(Vector3(ex,y,0),.066,.062,35.7,rail)
		rod(Vector3(ex,5.08,-18.3),Vector3(ex,5.08,18.3),.08,metal)
		for j in range(-88,89):
			box(Vector3(ex,4.61,j*.2),.037,.57,.036,rail)
		for k in [-1,1]:
			var end:=Vector3(ex,5.08,18.3*k)
			rod(end,end+Vector3(0,-.17,.18*k),.08,metal)
			rod(end+Vector3(0,-.17,.18*k),end+Vector3(0,-.94,.18*k),.08,metal)
			box(Vector3(ex,4.56,k*30.),.14,.28,23.,Color("bbc1bf"))
			for j in range(9):box(Vector3(ex,4.29,k*(18.7+2.7*j)),.1,.72,.11,metal)
	for j in range(-3,4):
		box(Vector3(j*1.41,3.29,0),.52,.68,35.5,Color("656e70"))
		box(Vector3(j*1.41,3.,0),.85,.14,35.7,metal)
	frame=Transform3D.IDENTITY

func window(p:Vector3,w:float,h:float) -> void:
	box(p,w+.21,h+.20,.13,Color("ece9d9"))
	box(p+Vector3.BACK*.077,w,h,.055,Color("3c5861"))
	box(p+Vector3.BACK*.117,.062,h,.043,Color("d4d7cc"))
	box(p+Vector3(0,h*.22,.115),w,.045,.04,Color("d4d7cc"))
	box(p+Vector3(0,-h*.5-.12,.04),w+.38,.095,.31,Color("babeb6"))

func cottage(x:float,z:float,style:int,turn:float) -> void:
	var w:=rng.randf_range(7.5,10.)
	var d:=rng.randf_range(8.,13.)
	var h:=4.9 if style==2 else 3.32
	var roof:Color=[Color("56605a"),Color("899292"),Color("4b5553"),Color("3f6586"),Color("874c36")][style]
	var paint:Color=[Color("dfd6ba"),Color("dedbd3"),Color("afa297"),Color("e2d9be"),Color("d4b69c")][style]
	var rise:=w*(.38 if style!=2 else .29)
	frame=Transform3D(Basis(Vector3.UP,turn),Vector3(x,bank.height_at(x,z)-.23,z))
	box(Vector3(0,h*.5,0),w,h,d,paint)
	box(Vector3(0,.38,0),w+.12,.78,d+.12,Color("827b70"))
	for side in [-1,1]:
		var f:float=side*.5*d
		triangle(Vector3(-w*.5,h,f),Vector3(w*.5,h,f),Vector3(0,h+rise,f),paint)
		var slope:=atan2(rise,w*.5)
		box(Vector3(side*w*.25,h+rise*.5,0),Vector2(w*.5,rise).length()+.76,.18,d+.97,roof,-side*slope)
		box(Vector3(side*w*.25,h+rise*.5,d*.5+.5),Vector2(w*.5,rise).length()+.76,.14,.08,Color("eadfc9"),-side*slope)
		for k in range(3):
			var p:=Vector3(side*w*.5,2.14,k*2.7-2.7)
			box(p,.16,1.48,1.37,Color("deded6"))
			box(p+Vector3.RIGHT*side*.088,.06,1.24,1.18,Color("33484c"))
		box(Vector3(side*(w*.5+.18),h*.5,d*.42),.11,h,.12,roof)
	for k in [-1,0,1]:
		var pos:=Vector3(w*.303*k,2.12,d*.5)
		if k==0:
			box(Vector3(0,1.54,d*.5),1.25,2.27,.13,Color("5c5246"))
			box(Vector3(0,.53,d*.5+.58),1.98,.97,1.36,Color("918984"))
			box(Vector3(0,2.85,d*.5+.52),2.06,.14,1.16,roof)
		else:window(pos,1.46,1.42)
		if style==2:window(pos+Vector3.UP*2.,1.16,1.24)
	if style!=2:window(Vector3(0,h+rise*.32,d*.5),1.26,1.14)
	box(Vector3(w*.17,h+rise-.3,-1.7),.68,2.3,.73,Color("884e3a"))
	box(Vector3(w*.17,h+rise+.88,-1.7),.84,.12,.87,Color("57534f"))
	for k in range(-2,3):
		if k==0:continue
		box(Vector3(k*2.77,.84,d*.5+4.),2.66,1.38,.093,Color("948c76"))
		box(Vector3(k*2.77+1.35,.9,d*.5+4.),.135,1.65,.14,Color("b8ad96"))
	frame=Transform3D.IDENTITY

func settlement() -> void:
	for row in [[-49,-86,1],[-28,-89,0],[-8,-84,1],[9,-79,0],[24,-78,2],[40,-79,0],[60,-85,1],[79,-74,0],[95,-70,1],[111,-74,3],[128,-67,2],[176,-59,1],[196,-60,0],[-171,-75,2],[-149,-77,4]]:
		cottage(row[0],row[1],row[2],rng.randf_range(-.62,.35))
	# Corrugated multi-bay grey shed in front of the house row.
	frame=Transform3D(Basis(Vector3.UP,-.27),Vector3(54.,bank.height_at(54.,-53.)-.26,-53.))
	box(Vector3(0,2.39,0),29.,4.78,11.,Color("758180"))
	for side in [-1,1]:
		var sheet:=Basis(Vector3.RIGHT,side*.138).scaled_local(Vector3(30.3,.22,6.12))
		scene.beams.append(frame*Transform3D(sheet,Vector3(0,5.2,side*2.85)))
		scene.beam_tints.append(Color("a5aca9"))
		for k in range(-17,18):
			box(Vector3(side*14.54,2.37,k*.31),.12,4.74,.048,Color("566562"))
	for k in range(7):
		var x:float=(k-3)*4.
		box(Vector3(x,2.3,5.57),3.8,4.42,.14,Color("49514e") if k!=5 else Color("262c29"))
		for i in range(-6,7):box(Vector3(x+i*.285,2.38,5.67),.038,4.28,.045,Color("77807b"))
		box(Vector3(x-1.96,2.4,5.78),.16,4.8,.22,Color("b4b1a2"))
		box(Vector3(x,2.3,5.77),.08,4.56,.082,Color("393f3c"))
		if k in [1,4,6]:continue
		for j in range(2+k%3):
			var a:=Vector3(x-1.5,.4+j*.48,8.+rng.randf())
			rod(a,a+Vector3(3.1,0,.19),.44,Color("695540"))
	# Pale building with a colonnaded porch at the end of the meadow.
	frame=Transform3D(Basis(Vector3.UP,-.4),Vector3(151,bank.height_at(151.,-43.)-.16,-43.))
	var cream:=Color("f4edd9")
	box(Vector3(0,2.,0),17.,4.,8.,cream)
	box(Vector3(0,.32,5.),18.,.69,3.4,Color("86837d"))
	for i in range(-3,4):
		var x:=i*2.57
		box(Vector3(x,2.25,6.15),.41,3.62,.41,cream)
		if i!=0:window(Vector3(x,2.07,4.),1.6,2.06)
		else:box(Vector3(0,1.82,4.1),1.75,2.52,.17,Color("453c32"))
	box(Vector3(0,4.,4.8),18.3,.34,4.,cream)
	triangle(Vector3(-9.,4.,6.6),Vector3(9.,4.,6.6),Vector3(0,6.32,6.6),cream)
	for side in [-1,1]:box(Vector3(side*4.5,5.14,1.1),9.74,.21,11.63,Color("63716b"),-side*.25)
	frame=Transform3D.IDENTITY

func overhead() -> void:
	var last:=Vector3.ZERO
	for pos in [Vector2(12,-70),Vector2(42,-34),Vector2(74,-20),Vector2(121,5.6),Vector2(146,25),Vector2(168,42),Vector2(202,60)]:
		var foot:=Vector3(pos.x,bank.height_at(pos.x,pos.y),pos.y)
		var top:=foot+Vector3.UP*8.46
		var wood:=Color("534535")
		rod(foot,top,.23,wood)
		box(foot+Vector3.UP*.62,.38,1.62,.35,Color("65655c"))
		if pos.x==121 or pos.x==42:
			var leg:=foot+Vector3(1.7,-.19,-1.14)
			rod(leg,top-Vector3.UP*.69,.21,wood)
			box(leg+Vector3.UP*.64,.38,1.48,.38,Color("67675d"))
			rod(foot+Vector3(-.12,2.,.09),foot+Vector3(-.18,2.,.16),.39,Color("ac4b36"))
			rod(foot+Vector3(-.18,2.,.16),foot+Vector3(-.202,2.,.18),.32,Color("eee5ce"))
		if pos.y>bank.shore(pos.x):bank.trunks.append(pos)
		for line in range(3):
			var v:=Vector3([-.48,.45,.37][line],-.12-line*.33,.05)
			rod(top+Vector3.UP*(v.y-.14),top+v-Vector3.UP*.14,.065,Color("3e4344"))
			rod(top+v-Vector3.UP*.16,top+v,.13,Color("8da19a"))
			if last!=Vector3.ZERO:
				var prior:=last+v
				for j in range(1,15):
					var t:=j/14.
					var p:=last.lerp(top,t)+v-Vector3.UP*(4.*t*(1.-t)*(.87+line*.084))
					rod(prior,p,.028,Color("272d2c"))
					prior=p
		last=top

func groves() -> void:
	# Leave the open floodplain and the view to the shed clear. Layer the
	# silhouettes behind the village instead of planting a wall by the water.
	for i in range(145):
		var x:=rng.randf_range(-375.,375.)
		var h:=rng.randf_range(8.,18.)
		var z:=rng.randf_range(-151.,-102.) if i%2==0 else rng.randf_range(56.,84.)
		if absf(x-X)>12.:scene.cluster(2,x,z,h,h*1.52,rng.randf_range(.4,.71))
	for group in [[-192,-24,14],[-140,-47,12],[-106,-35,12],[-91,25,11],[-67,-32,9],[-64,39,13],[-33,-55,11],[-14,-39,12],[13,-42,10],[31,-65,7],[79,-55,8],[100,-53,11],[118,-48,6],[164,-41,14],[187,-23,10],[145,38,12],[15,45,11]]:
		var x:float=group[0]
		var z:float=group[1]
		var h:float=group[2]
		for k in range(3):
			var a:=k*PI/3.
			scene.cluster(1 if k==1 and x< -40 else 2,x+sin(a)*2.,z+cos(a)*1.3,h*(1.-k*.09),h*rng.randf_range(.78,1.31),rng.randf_range(.56,.82),a)
		for j in range(5):
			scene.cluster(2,x+rng.randf_range(-9.,9.),z+3.,rng.randf_range(1.7,3.8),5.2,.53,.2*j)
	# Curved ends of the fishing reach close against distant river woods.
	for side in [-1,1]:
		for i in range(56):
			var x:float=side*rng.randf_range(221.,276.)
			var z:=rng.randf_range(-102.,75.)
			var h:=rng.randf_range(7.,18.)
			scene.cluster(2,x,z,h,h*1.47,rng.randf_range(.41,.70),1.55)
	for pos in [Vector2(-104.,14.),Vector2(-100.,-22.),Vector2(-72.,-28.),Vector2(69.,-40.),Vector2(179.,32.)]:
		for a in [0.,1.02,2.17]:
			scene.cluster(1 if pos.x< -85. else 2,pos.x,pos.y,12.,14.,.72,a)
	# Broken stretches of willows and low bushes along the outer loops.
	for x in [-177.,-151.,-116.,-94.,-9.,89.,148.,179.]:
		var z:float=bank.far_shore(x)-rng.randf_range(5.5,12.)
		var h:=rng.randf_range(5.,9.)
		for a in [0.,1.16,2.14]:scene.cluster(1,x,z,h,h*1.26,.68,a)
		for j in range(9):scene.cluster(2,x+rng.randf_range(-5.,5.),z+3.,2.8,4.,.55,rng.randf()*PI)

func shore_plants() -> void:
	var reeds:Array[Transform3D]=[]
	var tint:Array[Color]=[]
	# Staggered gaps at the bends. Most of the tall vegetation is on the far bank.
	for i in range(7300):
		var x:=rng.randf_range(-215.,215.)
		var near_side:=i%11==0
		if absf(x-X)<5.4:continue
		if near_side and (bank.opening(x) or sin(x*.34)<.35):continue
		var b:=rng.randf_range(-.24,1.82)
		var z:float=bank.shore(x)+b*.42 if near_side else bank.far_shore(x)-b
		var h:float=rng.randf_range(.6,1.63)*(.78+.27*sin(x*.13)+.18*cos(x*.62))
		var y:float=bank.height_at(x,z)
		if i%5==0 and not near_side:
			scene.cluster(3,x,z,h*1.24,h*1.65,rng.randf_range(.39,.66),rng.randf_range(-1.48,1.48),y-.09)
		else:
			reeds.append(Transform3D(Basis(Vector3.UP,rng.randf()*PI).scaled_local(Vector3(.62*h,h*1.28,.68*h)),Vector3(x,y-.07,z)))
			tint.append(Color("35481b").lerp(Color("7f8e32"),rng.randf()*.72))
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/vegetation.gdshader")
	mat.set_shader_parameter("is_reed",1.)
	bank.plant_mats.append(mat)
	bank.section_grass(bank.blade_mesh(true),mat,reeds,tint)
	for i in range(990):
		var x:=rng.randf_range(-213.,210.)
		if absf(x-X)<9.:continue
		var z:float=bank.far_shore(x)-rng.randf_range(4.,24.)
		scene.cluster(3,x,z,rng.randf_range(.58,1.24),rng.randf_range(1.3,3.8),rng.randf_range(.42,.72),rng.randf_range(-1.4,1.4))
	# Short floating leaf margins, never a carpet across the casting lanes.
	var leaves:Array[Transform3D]=[]
	var pad:=CylinderMesh.new()
	pad.height=.008
	pad.bottom_radius=.11
	pad.top_radius=.11
	pad.radial_segments=12
	for x0 in [-171.,-141.,-125.,-45.,-33.,-14.,6.,39.,68.,75.,98.,110.,131.,163.]:
		for i in range(27):
			var x:float=x0+rng.randf_range(-2.2,2.2)
			var z:float=bank.far_shore(x)+rng.randf_range(.18,1.36)
			var size:=rng.randf_range(.44,1.1)
			leaves.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(size,1.,size*.82)),Vector3(x,.038+rng.randf()*.007,z)))
	var water_leaf:=ShaderMaterial.new()
	water_leaf.shader=preload("res://shaders/river.gdshader")
	water_leaf.set_shader_parameter("pad",true)
	G.batch(scene,pad,water_leaf,leaves)
