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
	village_lane()
	hollow()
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
	var metal:=Color("424848")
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
		box(Vector3(ex,3.93,0),.37,.59,36.,Color("897970"))
		box(Vector3(ex,3.64,0),.42,.09,36.,metal)
		# Expansion seams, flaking drip lip and bearings over the pier caps.
		for j in range(-5,6):
			var z:=j*3.
			box(Vector3(ex+side*.19,3.95,z),.018,.54,.037,metal)
			box(Vector3(ex+side*.17,4.17,z),.09,.071,2.96,Color("aaa89b"))
			box(Vector3(ex+side*.13,3.54,z),.10,.096,2.99,Color("49443c"))
		for j in range(7):
			box(Vector3((j-3)*1.41,2.98,side*5.86),.92,.17,.81,Color("323439"))
		for j in range(6):
			box(Vector3(side*4.68,.64+j*.36,side*5.86),.06,.023,.88,Color("505756"))
		for j in range(3):
			var post:=Vector3(side*4.44,4.,side*(23.+j*21.))
			rod(post,post+Vector3.UP*6.,.119,metal)
			rod(post+Vector3.UP*5.92,post+Vector3(-side*1.25,6.65,0),.078,metal)
			box(post+Vector3(-side*1.35,6.65,0),.68,.125,.23,metal)
		for z in [-17.8,-11.8,-5.86,0.,5.86,11.8,17.8]:
			box(Vector3(ex,4.55,z),.12,1.06,.12,rail)
			box(Vector3(ex,4.24,z),.19,.13,.2,metal)
		for y in [4.34,4.91]:
			box(Vector3(ex,y,0),.066,.062,35.7,rail)
		rod(Vector3(ex,5.08,-18.3),Vector3(ex,5.08,18.3),.091,Color("282f2f"))
		for j in range(-88,89):
			box(Vector3(ex,4.61,j*.2),.021,.57,.021,rail)
		for k in [-1,1]:
			var end:=Vector3(ex,5.08,18.3*k)
			rod(end,end+Vector3(0,-.17,.18*k),.091,Color("282f2f"))
			rod(end+Vector3(0,-.17,.18*k),end+Vector3(0,-.94,.18*k),.091,Color("282f2f"))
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
	if z>25.:
		h=3.14
		paint=Color("c58b3a") if style==0 else Color("664132")
		if style==3:paint=Color("a7c7b9")
		roof=[Color("2d3634"),Color("4b4d52"),Color("374148"),Color("576e6a"),Color("704631")][style]
		if x==93.:
			w=10.6
			d=9.4
			h=3.78
	var rise:=w*(.38 if style!=2 else .29)
	if z>25. and x!=74.:rise*=.78+.23*sin(x)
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
	if z>25.:
		for side in [-1,1]:
			var slope:=atan2(rise,w*.5)
			for j in range(15):
				box(Vector3(side*w*.25,h+rise*.5+.10,(d+.7)*(j/14.-.5)),Vector2(w*.5,rise).length()+.71,.031,.037,roof.darkened(.3),-side*slope)
		for i in range(16):
			box(Vector3(0,.69+i*.15,d*.5+.011),w,.019,.028,paint.darkened(.32))
		for j in range(2):
			rod(Vector3(2.,5.,1.),Vector3(2.,8.,1.),.04,Color("514f49"))
			rod(Vector3(1.37,7.8-.22*j,1.),Vector3(2.63,7.8-.22*j,1.),.029,Color("514f49"))
		frame=Transform3D.IDENTITY
		return
	for k in range(-2,3):
		if k==0:continue
		box(Vector3(k*2.77,.84,d*.5+4.),2.66,1.38,.093,Color("948c76"))
		box(Vector3(k*2.77+1.35,.9,d*.5+4.),.135,1.65,.14,Color("b8ad96"))
	frame=Transform3D.IDENTITY

func settlement() -> void:
	for row in [[-49,-86,1],[-28,-89,0],[-8,-84,1],[9,-79,0],[24,-78,2],[40,-79,0],[60,-85,1],[79,-74,0],[95,-70,1],[111,-74,3],[128,-67,2],[176,-59,1],[196,-60,0],[-171,-75,2],[-149,-77,4]]:
		cottage(row[0],row[1]-35.,row[2],rng.randf_range(-.62,.35))
	# Corrugated multi-bay grey shed in front of the house row.
	frame=Transform3D(Basis(Vector3.UP,-.27),Vector3(91.,bank.height_at(91.,-82.)-.26,-82.))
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
	frame=Transform3D(Basis(Vector3.UP,-.4),Vector3(197,bank.height_at(197.,-88.)-.16,-88.))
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
	for pos in [Vector2(65,-110),Vector2(101,-65),Vector2(142,-38),Vector2(156,6.6),Vector2(160,23.64)]:
		var foot:=Vector3(pos.x,bank.height_at(pos.x,pos.y),pos.y)
		var top:=foot+Vector3.UP*8.46
		var wood:=Color("534535")
		rod(foot,top,.23,wood)
		box(foot+Vector3.UP*.62,.38,1.62,.35,Color("65655c"))
		if pos.x==156 or pos.x==101:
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
	for i in range(85):
		var x:=rng.randf_range(-375.,375.)
		var h:=rng.randf_range(6.,13.)
		var z:=rng.randf_range(-197.,-144.) if i%2==0 else rng.randf_range(56.,84.)
		if absf(x-X)>12.:scene.cluster(2,x,z,h,h*1.52,rng.randf_range(.4,.71))
	for group in [[-192,-42,10],[-140,-47,8],[-106,-65,9],[-91,25,11],[-67,-41,9],[-64,39,13],[-33,-85,8],[-14,-75,10],[13,-52,8],[37,-79,6],[66,-102,6],[126,-95,7],[147,-93,5],[178,-92,8],[213,-86,10],[145,48,12],[15,45,11]]:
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
			var h:=rng.randf_range(5.,12.)
			scene.cluster(2,x,z,h,h*1.47,rng.randf_range(.41,.70),1.55)
	for pos in [Vector2(-94.,16.),Vector2(-93.,-28.),Vector2(-72.,-36.),Vector2(214.,-81.),Vector2(179.,42.)]:
		for a in [0.,1.02,2.17]:
			scene.cluster(1 if pos.x< -85. else 2,pos.x,pos.y,12.,14.,.72,a)
	for j in range(69):
		var x:=rng.randf_range(-209.,-131.)
		scene.cluster(2,x,rng.randf_range(-51.,-34.),rng.randf_range(3.,6.3),8.,.54,rng.randf()*.7)
	# Broken stretches of willows and low bushes along the outer loops.
	for x in [-183.,-140.,-116.,-94.,-36.,87.]:
		var z:float=bank.far_shore(x)-rng.randf_range(5.5,12.)
		var h:=rng.randf_range(5.,9.)
		for a in [0.,1.16,2.14]:scene.cluster(1,x,z,h,h*1.26,.68,a)
		for j in range(9):scene.cluster(2,x+rng.randf_range(-5.,5.),z+3.,2.8,4.,.55,rng.randf()*PI)

func shore_plants() -> void:
	preload("res://scripts/marsh.gd").new().grow(bank)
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

func hollow() -> void:
	var bark:=Color("59422c")
	var base:=Vector3(41.,-.06,bank.shore(41.)+.95)
	for j in range(10):
		var a:=j*2.39
		var side:=Vector3(cos(a),0,sin(a))
		var mid:=base+side*.27+Vector3.UP*.74
		var tip:=base+side*rng.randf_range(.43,1.08)+Vector3.UP*rng.randf_range(1.18,2.04)
		rod(base+side*.12,mid,.036,bark)
		rod(mid,tip,.013,bark)
		rod(tip,tip+side.rotated(Vector3.UP,.8)*.21+Vector3.UP*.26,.006,bark)
		for k in range(3):
			var t:=mid.lerp(tip,.3*k)
			rod(t,t+side.rotated(Vector3.UP,1.6*k)*.24+Vector3.UP*.34,.007,bark)
	scene.cluster(2,41.,base.z,1.36,1.57,.70,.9)
	var stump:=Vector3(44.2,.35,bank.shore(44.2)+1.58)
	rod(stump,stump+Vector3(.1,.76,0),.45,bark)
	rod(stump+Vector3(.1,.76,0),stump+Vector3(.115,.79,0),.34,Color("ce9b58"))
	var last:=stump+Vector3(.1,.68,0)
	for i in range(1,9):
		var p:=stump+Vector3(-i*.37,.16+.52*exp(-i*.75),sin(i*.7)*.23)
		rod(last,p,.14-i*.012,bark)
		rod(p,p+Vector3(-.57,.11,.4*sin(i)),.035,bark)
		last=p

var crowns:Array[Transform3D]=[]
var crown_colors:Array[Color]=[]

func street_tree(x:float,z:float,h:float) -> void:
	var p:=Vector3(x,.55,z)
	bank.trunks.append(Vector2(x,z))
	var fork:=p+Vector3(.26*sin(x),1.85+cos(x)*.24,-.34)
	var bark:=Color("4c4031")
	rod(p,fork,.48,bark)
	for j in range(5):
		var a:=Vector3.RIGHT.rotated(Vector3.UP,j*1.257)
		rod(p+Vector3.UP*.43,p+a*.64,.21,bark)
	if x<70:rod(p,p.lerp(fork,.56),.49,Color("cbc6af"))
	for j in range(6):
		var a:=j*2.39
		var arm:=Vector3(cos(a),0,sin(a))*h*.23
		var top:=fork+arm+Vector3.UP*h*rng.randf_range(.22,.39)
		rod(fork,top,.18,bark)
		rod(top,top+arm*.46+Vector3.UP,.086,bark)
		# Use the crown only. A complete tree sprite here would leave a cut trunk in the air.
		var size:=Vector3(.88*h,.63*h,1.)
		var b:=Basis(Vector3.UP,a).scaled_local(size)
		crowns.append(Transform3D(b,top+Vector3.UP*h*.105))
		var v:=.52+.046*j
		crown_colors.append(Color(v,v,v*.95))

func village_lane() -> void:
	# Road parallel to the meadow with a side street and an open verge.
	var road:=Color("555552")
	var pole:=Color("484137")
	var silver:=Color("9fa19b")
	var gate:=Color("2d6c60")
	box(Vector3(76.,.67,19.5),233.,.128,5.3,road)
	box(Vector3(58.5,.67,44.32),5.41,.128,44.4,road)
	for x in [-35.,-14.,8.,28.,44.,74.,93.,110.,129.,149.,170.]:
		var style:=0 if x==74. else (3 if x==28. else (4 if x==110. else 1))
		var turn:=PI+rng.randf_range(-.11,.11)
		if x in [93.,-14.,8.,129.]:turn+=PI*.5
		cottage(x,34.8+1.3*sin(x),style,turn)
		if x!=74.:
			scene.cluster(2,x-7.,28.4,6.1,7.3,.57,.53)
			scene.cluster(2,x-6.,28.,4.7,5.1,.55,1.54)
	# Low corrugated lean-to at the end of the ochre cottage.
	box(Vector3(81.,2.03,31.7),4.8,2.86,6.,Color("566c66"))
	box(Vector3(81.,3.69,31.7),5.26,.15,6.52,Color("718086"),.13)
	box(Vector3(81.,2.62,28.69),3.7,.97,.15,Color("acc6bf"))
	for j in range(5):box(Vector3(79.4+j*.79,2.62,28.59),.67,.82,.09,Color("2c4547"))
	for j in range(33):
		var a:=rng.randf_range(24.,105.)
		scene.cluster(2,a,13.32,rng.randf_range(1.6,3.8),4.5,.58,rng.randf()*PI)
	for pos in [Vector2(-39.,19.5),Vector2(185.,19.5),Vector2(57.,63.)]:
		for i in range(4):scene.cluster(2,pos.x,pos.y,9.,17.,.49,.79*i)
	for j in range(80):
		var x:=j*2.76-34.
		if absf(x-58.5)<4.4:continue
		var c:Color=gate if x>61. and x<89. else [Color("785749"),Color("516d6b"),Color("645746")][(j/7)%3]
		box(Vector3(x,1.51,24.91),2.75,1.64,.11,c)
		box(Vector3(x,2.33,24.91),2.77,.036,.16,c.lightened(.23))
		box(Vector3(x-1.36,1.56,24.88),.12,1.8,.16,c.darkened(.28))
		if x>61. and x<89.:
			for k in range(13):box(Vector3(x-1.28+.21*k,1.51,24.84),.038,1.59,.05,c.lightened(.08))
	for i in range(119):
		var x:=49.+i*.176
		var h:=rng.randf_range(1.25,1.6)
		if i%11==0:continue
		box(Vector3(x,.69+h*.5,15.35),.149,h,.084,Color("746453").lerp(silver,rng.randf()*.6),rng.randf_range(-.065,.065))
	for y in [1.01,1.68]:box(Vector3(59.45,y,15.23),21.,.12,.1,pole)
	for x in [15.,24.,32.,41.,49.,56.,63.,69.,82.,107.,116.,126.,171.]:
		street_tree(x,13.43,rng.randf_range(6.,9.2))
	var canopy:=ShaderMaterial.new()
	canopy.shader=preload("res://shaders/tree.gdshader")
	canopy.set_shader_parameter("foliage",scene.GROVES)
	canopy.set_shader_parameter("tile",Vector2(0.,.5))
	canopy.set_shader_parameter("crown",true)
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	G.batch(scene,quad,canopy,crowns,crown_colors).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Slim blue-green standpipe and the small tripod above the round cover.
	var pump:=Vector3(58.65,.73,16.18)
	rod(pump,pump+Vector3.UP*1.16,.112,gate)
	rod(pump+Vector3.UP*1.09,pump+Vector3(0,1.09,.29),.076,silver)
	rod(pump+Vector3(0,1.09,.29),pump+Vector3(0,.98,.29),.073,silver)
	rod(pump+Vector3.UP*1.16,pump+Vector3(-.28,1.23,0),.04,pole)
	var cap:=Vector3(40.,.69,15.36)
	rod(cap,cap+Vector3.UP*.157,1.11,Color("776955"))
	var knot:=cap+Vector3.UP*1.43
	for j in range(3):
		var shift:=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/3.)
		var next:=shift.rotated(Vector3.UP,TAU/3.)
		rod(cap+shift*.58,knot-shift*.06,.029,pole)
		for f in [.43,.52]:
			var center:=cap.lerp(knot,f)
			rod(center+shift*.58*(1.-f),center+next*.58*(1.-f),.032,Color("ede7da"))
		triangle(knot+shift*.09,knot+next*.09,knot+shift*.19-Vector3.UP*.41,Color("08735a"))
	rod(knot,knot+Vector3(.1,.24,0),.072,Color("eceade"))
	var prev:=Vector3.ZERO
	for x in [-38.,-6.,27.,64.,96.,128.,160.,192.]:
		var foot:=Vector3(x,.69,23.64)
		var top:=foot+Vector3.UP*7.82
		rod(foot,top,.201,pole)
		if x==64. or x==160.:
			rod(foot+Vector3(1.96,0,0),top-Vector3.UP*1.2,.18,pole)
			bank.trunks.append(Vector2(x+1.96,foot.z))
		bank.trunks.append(Vector2(x,foot.z))
		rod(top-Vector3.UP*.48,top+Vector3(0,.04,-1.34),.065,pole)
		box(top+Vector3(0,.04,-1.53),.24,.132,.63,silver)
		for k in range(4):
			var offset:=Vector3(0,-.17-k*.32,.41*(-1 if k%2 else 1))
			rod(top+Vector3.UP*offset.y,top+offset,.058,pole)
			rod(top+offset,top+offset+Vector3.UP*.15,.105,silver)
			if prev==Vector3.ZERO:continue
			var last:=prev+offset
			for i in range(1,13):
				var t:=i/12.
				var p:=prev.lerp(top,t)+offset-Vector3.UP*3.48*t*(1.-t)
				rod(last,p,.022,Color("1e2324"))
				last=p
		prev=top
