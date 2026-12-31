extends RefCounted

const UZ:=9
const BRIDGE_X:=-81.
const LIMIT:=180.
const WINTER_LIMIT:=480.
const STREET:=32.
static func extent(id:int)->float:
	return WINTER_LIMIT if id==UZ else LIMIT

# Distance from the bank to each tread. Keep the two lines together where
# the trodden path merges into the cart track.
static func track(x:float)->float:
	return 5.4+3.1*pow(sin(x*.049+.5),2.)+.54*sin(.14*x)+2.4*hill(x,61.,15.)

static func path(x:float)->float:
	return 1.65+.37*sin(x*.32)+.64*cos(.135*x)+3.6*hill(x,41.,6.)+1.6*hill(x,137.,8.)

static func cut(z:float)->float:
	return 44.-.34*(z-10.)+1.61*sin(z*.23)

const PEG_X:=[-48.,0.,48.,-168.,-108.,108.,168.]
const ORDER:=[3,4,0,1,2,5,6]
const NAMES:=[
	["Каменная коса","Парусный плёс","Мелководье","Западный пляж","Бухта яхт","Волнорез","Тихая бухта"],
	["Залив","Песчаный мыс","Свал","Сухостой","Хвойный берег","Каменка","Дальний мыс"],
	["Старая ива","Пойма","Протока","Излучина","Луговая коса","Песчаная отмель","Затон"],
	["Сосновый бор","Отмель","Гряда","Северный плёс","Дикий пляж","Белый песок","Край бора"],
	["Валуны","Перекат","Под мостом","Крутой берег","Каменистая бровка","Стрежень","Поворот реки"],
	["Кувшинки","Старица","Край камыша","Ольшаник","Лесная заводь","Низкий берег","Заросший плёс"],
	["Край острова","Яхтенная бухта","Под соснами","Отмель","Западный мыс","Лодочная","Пролив"],
	["У моста","Набережная","Купола","Изгиб русла","Гранитный спуск","У парка","Стрежень"],
	["Тихий плёс","Лесной причал","Коряжник","Бор","Кувшинки","На отмели","Тростниковый мыс"],
	["Перед мостом","Луговая излучина","У ангара","Камышовая стена","За мостом","Под проводами","У белого дома"]]
const TAGS:=["Водохранилище","Водохранилище","Река","Озеро","Река","Река","Озеро","Река","Озеро","Река"]
const HINT:=[
	"Паруса на открытой воде, каменные косы и пологие пляжи. Веди блесну вдоль бровки.",
	"Лесные мысы, затопленные стволы и глубокий свал. Попробуй джиг с паузами.",
	"Ивняк и низкая песчаная пойма. Облови границу протоки и мелководья.",
	"Светлое песчаное дно и прозрачная вода. На отмели веди лёгкую блесну медленно.",
	"Быстрый поток у подвесного моста. Ищи голавля за валунами и на границе струй.",
	"Лесистая излучина с тихими заводями. Пробуй короткие рывки у кувшинок.",
	"Острова и паруса у Браслава. На выходе из бухты попробуй виброхвост.",
	"Мост и старый город на высоком берегу. Ищи жереха на быстрой струе.",
	"Утренний лес, мостки и кувшинки. Лёгкий крэнк проведи вдоль травы.",
	"Оттепель. С улицы сверни на тропу у треноги. По мосту можно перейти на другой берег. Крупную рыбу ищи у камыша."]
const BASE:=[208.,158.,85.,430.,85.,61.,245.,116.,280.,11.]
const FOG:=[.0019,.002,.0035,.0029,.0014,.0042,.002,.0012,.0017,.0025]
const SKY_TURN:=[.03,.26,.54,.67,.85,.39,.6,.19,.78,.08]
const WIND:=[.45,.31,.16,.48,.42,.13,.36,.28,.08,.105]
const GRADE:=[.85,1.26,.39,.53,1.62,.65,.79,1.16,.85,.58]

# Centreline and reach from the shoreline. Used for meshes, navigation and travel.
const PIERS:=[
	[[-122.,21.],[-91.,21.],[-76.,21.],[10.,17.],[133.,21.]],
	[[-68.,11.],[18.,9.]],[[28.,6.]],[[12.,13.],[-82.,15.]],[[73.,8.]],
	[[-121.,7.],[-38.,7.],[-9.,7.],[61.,7.],[133.,7.]],
	[[-98.,11.],[7.,19.],[115.,14.]],[[18.,10.]], [[-66.,7.],[-6.,10.],[88.,6.]],[]]

static func nearest_pier(id:int,x:float) -> Array:
	if PIERS[id].is_empty():return []
	var result:Array=PIERS[id][0]
	for dock in PIERS[id]:
		if absf(x-dock[0])<absf(x-result[0]):result=dock
	return result

static func nearest(x:float) -> int:
	var found:=1
	for i in range(PEG_X.size()):
		if absf(x-PEG_X[i])<absf(x-PEG_X[found]):found=i
	return found

static func hill(x:float,center:float,width:float) -> float:
	var t:=(x-center)/width
	return exp(-t*t)

# Relative control points every 20 metres. The channel narrows at the
# concrete span, opens out at the reeds, then bends towards the village.
const UZ_NEAR:=[-5.,-3.,6.,11.,6.,-3.,-4.,1.24,2.1,-1.7,3.8,5.6,1.,-5.,-12.,-13.,-5.,2.,.7,-8.,-6.,1.,6.]
const UZ_WIDTH:=[10.,8.,9.,14.,12.,10.,11.,10.,9.,10.,11.,14.,11.,9.,9.,12.,10.,8.,10.,14.,11.,9.,12.]

static func channel(profile:Array,x:float) -> float:
	if absf(x)>180.:
		var side:=signf(x)
		var d:=absf(x)-180.
		var edge:float=profile[20 if side>0. else 2]
		if profile[0]>0.:return edge+2.35*sin(.059*d)+1.55*sin(.139*d)
		return edge+side*(7.4*sin(d*.037)+3.75*sin(d*.076)+1.2*sin(d*.129))
	var t:=clampf(11.+x/20.,1.,19.9999)
	var i:=floori(t)
	return cubic_interpolate(profile[i],profile[i+1],profile[i-1],profile[i+2],t-i)

static func coast(id:int,x:float) -> float:
	var ripple:=.13*sin(x*.73+id)+.26*sin(x*.29-id)
	match id:
		UZ:
			var margin:=channel(UZ_NEAR,x)+ripple*.74+.068*sin(x*1.94)+.04*sin(x*4.34)
			return margin+1.68*hill(x,-61.,6.)-1.6*hill(x,-35.,5.)+1.74*hill(x,8.,6.)-1.3*hill(x,39.,4.)
		0:return ripple+sin(x*.037)*3.2-4.1*hill(x,-49.,15.)+3.*hill(x,165.,21.)
		1:return ripple+8.*sin(x*.047)-5.8*cos(x*.075)+4.*sin(x*.013)
		2:return ripple+11.*sin(x*.032)+4.2*sin(x*.064)-3.5*hill(x,110.,30.)
		3:return ripple*.35+3.1*sin(x*.018)+1.2*sin(x*.058)
		4:return ripple+8.*sin(x*.026)+1.9*sin(x*.105)-2.5*hill(x,-47.,8.)
		6:return ripple+8.*sin(x*.054)-6.*hill(x,68.,11.)+5.*hill(x,-108.,13.)
		7:return ripple*.15+4.*sin(x*.023)
		8:return ripple+5.*cos(x*.039)+2.5*sin(x*.073)
		_:return ripple+10.*sin(x*.046)+3.6*sin(x*.11)+3.*cos(x*.021)

static func opposite(id:int,x:float) -> float:
	var base:float=-BASE[id]+sin(.091*x+id)*1.6
	match id:
		UZ:
			var edge:=channel(UZ_NEAR,x)-channel(UZ_WIDTH,x)+.43*sin(.24*x)+.18*sin(.92*x)+.065*cos(3.12*x)
			return edge+4.38*hill(x,-70.,6.4)-2.4*hill(x,-51.,6.)+2.6*hill(x,18.,7.)-2.6*hill(x,32.,6.)
		0:return base+sin(x*.016)*28.+hill(x,-152.,52.)*76.
		1:return base+hill(x,-58.,48.)*105.+hill(x,142.,61.)*86.+13.*sin(x*.06)
		2:return base+sin(x*.033)*13.+hill(x,-46.,22.)*28.+hill(x,92.,42.)*19.
		3:return base+hill(x,223.,81.)*283.+sin(.012*x)*12.
		4:return base+13.*sin(x*.027-.3)+3.7*sin(x*.068)
		6:return base+109.*hill(x,130.,51.)+98.*hill(x,-184.,70.)
		7:return base+9.*sin(x*.021+.2)
		8:return base+122.*hill(x,-120.,73.)+96.*hill(x,159.,41.)
		_:return base+16.*sin(x*.046-.6)+3.3*cos(x*.102)+12.*hill(x,19.,31.)

static func depth(id:int,x:float,d:float) -> float:
	var slope:=0.
	match id:
		UZ:
			var pool:=.51*hill(x,BRIDGE_X+7.,10.)+.65*hill(x,5.,14.)+.41*hill(x,138.,12.)
			return maxf(.08,smoothstep(0.,3.8,d)*(1.26+pool+.12*sin(x*.13)+.085*cos(x*.45+d)))
		0:slope=.76+3.2*smoothstep(7.,32.,d)
		1:slope=.92+4.9*smoothstep(5.,21.,d+sin(x*.043)*4.)
		2:slope=.65+3.6*smoothstep(12.,34.,d)-.54*hill(d,12.+sin(x*.07)*4.,5.)
		3:slope=.43+2.7*smoothstep(10.,41.,d)
		4:slope=.63+3.4*smoothstep(5.,26.,d)-.32*cos(x*.16+d*.71)
		6:slope=.62+3.9*smoothstep(6.,24.,d)-1.2*hill(d,14.+cos(x*.13)*5.,3.)
		7:slope=1.2+4.4*smoothstep(4.,25.,d)+.36*cos(x*.061)
		8:slope=.43+4.4*smoothstep(9.,32.,d+3.*sin(x*.057))
		_:slope=.92+3.6*smoothstep(4.,28.,d+sin(x*.08)*3.)
	var bumps:=sin(x*.31-d*.08+id)*.23+cos(d*.66+x*.17)*.13
	return maxf(.08,minf(1.,d*.24)*(slope+bumps))

static func flow(id:int,x:float,d:float) -> float:
	match id:
		UZ:return .055+smoothstep(.1,3.7,d)*(.18+.21*hill(x,BRIDGE_X,12.)+.036*cos(.16*x))
		2:return .34+.72*smoothstep(2.,21.,d)+.14*sin(x*.057)
		4:return .61+.79*smoothstep(2.,17.,d)+.27*sin(x*.13+d*.24)
		5:return .16+.48*smoothstep(1.,17.,d)+.12*sin(x*.047)
		7:return .42+.83*smoothstep(3.,19.,d)+.19*cos(x*.068)
		_:return [ .08,.14,.85,.04,1.1,.45,.09,.92,.02 ][id]
