extends Node3D
const G=preload("res://scripts/geom.gd")
const ATLAS=preload("res://assets/fish.jpg")
# Cross sections in skin coordinates: X, dorsal edge, belly edge, half beam.
const PROFILES=[
	[[97,166,210,6],[146,161,213,16],[205,150,224,28],[282,116,256,47],[348,103,274,56],[448,94,275,61],[536,102,268,57],[595,131,254,45],[658,160,235,34],[693,182,220,19],[702,192,212,7],[702,202,203,0]],
	[[826,172,212,6],[875,171,213,14],[911,164,218,23],[986,135,240,34],[1080,135,244,42],[1200,135,247,45],[1307,140,243,40],[1365,152,238,38],[1419,166,232,31],[1459,182,226,25],[1501,191,217,20],[1520,202,210,7],[1521,206,207,0]],
	[[102,492,550,6],[155,494,545,16],[225,481,551,28],[330,453,578,42],[439,445,583,51],[537,445,578,50],[603,462,572,44],[675,487,562,33],[723,505,552,21],[742,518,542,8],[743,530,531,0]],
	[[876,486,543,8],[924,478,542,21],[984,468,549,33],[1070,449,586,53],[1176,429,595,62],[1280,433,601,66],[1360,444,591,60],[1430,466,574,49],[1496,491,546,34],[1518,507,530,14],[1519,518,519,0]],
	[[120,801,865,8],[169,794,868,21],[221,787,878,32],[301,765,925,52],[395,735,936,67],[470,735,939,70],[567,755,927,62],[630,782,906,51],[690,813,885,34],[725,841,860,11],[726,850,851,0]],
	[[858,809,865,6],[916,803,861,20],[975,797,870,31],[1063,782,908,50],[1172,760,919,58],[1270,763,923,59],[1368,776,917,52],[1451,802,885,40],[1500,817,865,25],[1520,831,851,9],[1521,844,845,0]]
]
# Each membrane has its own attachment and a curved outer edge, in pixels.
const FINS=[
	[[151,188,23,113,62,121,125,158],[151,188,23,113,42,190,23,269,68,254,130,214],[347,125,179,143,247,69,314,110],[454,127,307,111,335,66,365,45,406,26,459,19,507,27,535,58,540,107],[249,238,191,235,196,295,231,292,284,255],[456,255,410,286,411,340,455,316,497,267]],
	[[868,192,741,129,789,138,856,168],[868,192,741,129,769,200,745,263,787,254,859,212],[948,174,889,154,871,123,902,95,940,102,1005,135],[950,215,883,245,897,283,938,277,987,241],[1110,237,1065,256,1067,293,1100,277,1132,241],[1309,233,1268,263,1278,306,1309,282,1327,238]],
	[[141,521,18,438,53,446,134,490],[141,521,18,438,40,520,19,605,63,588,136,548],[274,496,174,481,271,407,344,455],[444,477,348,454,379,408,427,382,492,372,537,394,550,452],[267,546,216,568,251,620,286,604,320,575],[492,565,450,604,458,641,497,631,536,576]],
	[[928,513,775,439,816,446,904,476],[928,513,775,439,812,519,782,606,820,592,913,544],[1114,456,1043,438,1069,372,1120,392,1176,429],[1002,533,956,561,972,630,1003,619,1054,583],[1164,582,1119,603,1126,647,1151,640,1194,595]],
	[[167,829,25,731,66,743,153,794],[167,829,25,731,65,834,19,936,60,920,150,869],[334,782,263,752,302,681,348,698,393,735],[257,867,198,880,213,927,206,974,242,956,295,924],[404,911,362,949,362,996,397,977,441,936]],
	[[908,832,758,744,797,755,895,803],[908,832,758,744,806,835,758,933,797,917,896,862],[1111,790,1058,769,1065,739,1060,710,1101,722,1174,760],[1006,854,945,872,973,924,969,953,1002,941,1050,908],[1182,899,1138,929,1134,980,1169,961,1207,919]]
]
const EYES=[[639,179,11],[1417,179,9],[683,510,10],[1467,504,12],[680,837,11],[1470,825,9]]
var body_mat:ShaderMaterial
var fins:Array[ShaderMaterial]=[]
var fish_length:=0.4
var body_depth:=0.12
var species:=0
var center:Vector2
var unit:float

func skin(fin:bool) -> ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=preload("res://shaders/fish.gdshader")
	m.set_shader_parameter("skin_atlas",ATLAS)
	m.set_shader_parameter("span",fish_length)
	m.set_shader_parameter("membrane",fin)
	return m

func vertex(st:SurfaceTool,v:Vector3) -> void:
	st.set_uv(Vector2(v.x,v.y)/Vector2(1536,1024))
	st.add_vertex(Vector3(v.x-center.x,center.y-v.y,v.z)*unit)

func create(id:int,weight:float) -> void:
	species=id
	fish_length=clampf(pow(weight/.85,1./3.)*float([.36,.51,.44,.37,.36,.43][id]),.155,.99)
	var sections:Array=PROFILES[id]
	var tail:float=FINS[id][0][2]
	var nose:float=sections.back()[0]
	center=Vector2((tail+nose)*.5,float(FINS[id][0][1]))
	unit=fish_length/(nose-tail)
	body_depth=unit*float([87,53,66,81,98,77][id])
	body_mat=skin(false)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev:=PackedVector3Array()
	var eye:Array=EYES[id]
	var eye_z:=0.
	var nearest:=INF
	for i in range((sections.size()-1)*8+1):
		var k:=mini(i>>3,sections.size()-2)
		var t:=i/8.-k
		var vals:=[]
		for j in range(4):
			vals.append(cubic_interpolate(sections[k][j],sections[k+1][j],sections[maxi(k-1,0)][j],sections[mini(k+2,sections.size()-1)][j],t))
		var mid:float=(vals[1]+vals[2])*.5
		var h:=maxf(.1,mid-vals[1])
		var w:=maxf(0.,vals[3])
		if absf(vals[0]-eye[0])<nearest:
			nearest=absf(vals[0]-eye[0])
			eye_z=w*sqrt(maxf(0.,1.-pow((eye[1]-mid)/h,2.)))
		var ring:=PackedVector3Array()
		for j in range(49):
			var a:=j*TAU/48.
			ring.append(Vector3(vals[0],mid-sin(a)*h,cos(a)*w))
		if i>0:
			for j in range(48):
				for point in [prev[j],prev[j+1],ring[j],prev[j+1],ring[j+1],ring[j]]:
					vertex(st,point)
		prev=ring
	st.index()
	st.generate_normals()
	G.mesh(self,st.commit(),body_mat)
	var iris:=G.mat(Color("171812"),.12,.13)
	for side in [-1,1]:
		var radius:float=eye[2]*unit
		G.ball(self,Vector3(radius*1.6,radius*1.6,radius*.79),Vector3(eye[0]-center.x,center.y-eye[1],side*eye_z)*unit,iris,24)
	var m:=skin(true)
	fins.append(m)
	for spec in FINS[id]:
		var paired:bool=spec==FINS[id].back()
		for side in ([-1,1] if paired else [0]):
			membrane(spec,side,m)
	G.layer_tree(self,4)

func membrane(spec:Array,side:int,m:Material) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base:=Vector3(spec[0],spec[1],side*9)
	for i in range(2,spec.size()-2,2):
		var a:=Vector3(spec[i],spec[i+1],side*54)
		var b:=Vector3(spec[i+2],spec[i+3],side*54)
		for j in range(8):
			var start:=a.lerp(b,j/8.)
			var end:=a.lerp(b,(j+1)/8.)
			var p:=base.lerp(start,.58)+Vector3.BACK*(sin(j*PI*.75)*1.7+side*7.)
			var q:=base.lerp(end,.58)+Vector3.BACK*(sin((j+1)*PI*.75)*1.7+side*7.)
			for v in [base,p,q,p,start,end,p,end,q]:vertex(st,v)
	st.index()
	st.generate_normals()
	G.mesh(self,st.commit(),m)

func animate(phase:float,strength:float) -> void:
	for m in [body_mat,fins[0]]:
		m.set_shader_parameter("swim",strength)
		m.set_shader_parameter("phase",phase)
