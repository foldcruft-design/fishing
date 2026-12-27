extends RefCounted

const LIMIT:=180.
const PEG_X:=[-48.,0.,48.,-168.,-108.,108.,168.]
const ORDER:=[3,4,0,1,2,5,6]
const NAMES:=[
	["Каменная коса","Парусный плёс","Мелководье","Западный пляж","Бухта яхт","Волнорез","Тихая бухта"],
	["Залив","Песчаный мыс","Свал","Сухостой","Хвойный берег","Каменка","Дальний мыс"],
	["Старая ива","Пойма","Протока","Излучина","Луговая коса","Песчаная отмель","Затон"],
	["Сосновый бор","Отмель","Гряда","Северный плёс","Дикий пляж","Белый песок","Край бора"],
	["Валуны","Перекат","Под мостом","Крутой берег","Каменистая бровка","Стрежень","Поворот реки"],
	["Кувшинки","Старица","Край камыша","Ольшаник","Лесная заводь","Низкий берег","Заросший плёс"]]
const TAGS:=["Водохранилище","Водохранилище","Река","Озеро","Река","Река"]
const HINT:=[
	"Паруса на открытой воде, каменные косы и пологие пляжи. Веди блесну вдоль бровки.",
	"Лесные мысы, затопленные стволы и глубокий свал. Попробуй джиг с паузами.",
	"Ивняк и низкая песчаная пойма. Облови границу протоки и мелководья.",
	"Светлое песчаное дно и прозрачная вода. На отмели веди лёгкую блесну медленно.",
	"Быстрый поток у подвесного моста. Ищи голавля за валунами и на границе струй.",
	"Лесистая излучина с тихими заводями. Пробуй короткие рывки у кувшинок."]
const BASE:=[208.,158.,85.,430.,85.,61.]
const FOG:=[.0019,.002,.0035,.0029,.0014,.0042]
const SKY_TURN:=[.03,.26,.54,.67,.85,.39]
const WIND:=[.45,.31,.16,.48,.42,.13]
const GRADE:=[.85,1.26,.39,.53,1.62,.65]

static func nearest(x:float) -> int:
	var found:=1
	for i in range(PEG_X.size()):
		if absf(x-PEG_X[i])<absf(x-PEG_X[found]):found=i
	return found

static func hill(x:float,center:float,width:float) -> float:
	var t:=(x-center)/width
	return exp(-t*t)

static func coast(id:int,x:float) -> float:
	var ripple:=.13*sin(x*.73+id)+.26*sin(x*.29-id)
	match id:
		0:return ripple+sin(x*.037)*3.2-4.1*hill(x,-49.,15.)+3.*hill(x,165.,21.)
		1:return ripple+8.*sin(x*.047)-5.8*cos(x*.075)+4.*sin(x*.013)
		2:return ripple+11.*sin(x*.032)+4.2*sin(x*.064)-3.5*hill(x,110.,30.)
		3:return ripple*.35+3.1*sin(x*.018)+1.2*sin(x*.058)
		4:return ripple+8.*sin(x*.026)+1.9*sin(x*.105)-2.5*hill(x,-47.,8.)
		_:return ripple+10.*sin(x*.046)+3.6*sin(x*.11)+3.*cos(x*.021)

static func opposite(id:int,x:float) -> float:
	var base:float=-BASE[id]+sin(.091*x+id)*1.6
	match id:
		0:return base+sin(x*.016)*28.+hill(x,-152.,52.)*76.
		1:return base+hill(x,-58.,48.)*105.+hill(x,142.,61.)*86.+13.*sin(x*.06)
		2:return base+sin(x*.033)*13.+hill(x,-46.,22.)*28.+hill(x,92.,42.)*19.
		3:return base+hill(x,223.,81.)*283.+sin(.012*x)*12.
		4:return base+13.*sin(x*.027-.3)+3.7*sin(x*.068)
		_:return base+16.*sin(x*.046-.6)+3.3*cos(x*.102)+12.*hill(x,19.,31.)

static func depth(id:int,x:float,d:float) -> float:
	var slope:=0.
	match id:
		0:slope=.76+3.2*smoothstep(7.,32.,d)
		1:slope=.92+4.9*smoothstep(5.,21.,d+sin(x*.043)*4.)
		2:slope=.65+3.6*smoothstep(12.,34.,d)-.54*hill(d,12.+sin(x*.07)*4.,5.)
		3:slope=.43+2.7*smoothstep(10.,41.,d)
		4:slope=.63+3.4*smoothstep(5.,26.,d)-.32*cos(x*.16+d*.71)
		_:slope=.92+3.6*smoothstep(4.,28.,d+sin(x*.08)*3.)
	var bumps:=sin(x*.31-d*.08+id)*.23+cos(d*.66+x*.17)*.13
	return maxf(.08,minf(1.,d*.24)*(slope+bumps))

static func flow(id:int,x:float,d:float) -> float:
	match id:
		2:return .34+.72*smoothstep(2.,21.,d)+.14*sin(x*.057)
		4:return .61+.79*smoothstep(2.,17.,d)+.27*sin(x*.13+d*.24)
		5:return .16+.48*smoothstep(1.,17.,d)+.12*sin(x*.047)
		_:return [ .08,.14,.85,.04,1.1,.45 ][id]
