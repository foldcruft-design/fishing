extends RefCounted

const LOCATIONS = [
	{"name":"Минское море", "region":"Заславское водохранилище · Минский район", "description":"Широкая водная гладь, пологие берега, умеренный ветер. Хорошая стартовая точка.", "current":0.08, "bank":125.0, "depth":3.4, "seed":43, "trees":220, "water":Color(0.17,0.35,0.36), "sand":Color(0.45,0.40,0.29), "species":[0,0,1,2,4]},
	{"name":"Вилейское водохранилище", "region":"Минская область · Вилейский район", "description":"Дальние забросы, обширные плёсы, песчаные участки и перепады глубины.", "current":0.14, "bank":170.0, "depth":5.2, "seed":105, "trees":270, "water":Color(0.12,0.29,0.34), "sand":Color(0.56,0.47,0.32), "species":[0,1,2,2,4]},
	{"name":"Припять", "region":"Полесье · район Турова", "description":"Речной пейзаж с поймой, камышом и заметным течением. Работай вдоль кромки травы.", "current":0.85, "bank":54.0, "depth":4.3, "seed":83, "trees":340, "water":Color(0.21,0.31,0.24), "sand":Color(0.37,0.31,0.22), "species":[0,1,2,3,4,5]},
	{"name":"Нарочь", "region":"Минская область · Мядельский район", "description":"Открытое озеро, светлая вода, песчаный берег и сосновый лес вдали.", "current":0.04, "bank":195.0, "depth":6.2, "seed":222, "trees":310, "water":Color(0.12,0.40,0.44), "sand":Color(0.62,0.54,0.37), "species":[0,0,1,2,4]},
	{"name":"Неман","region":"Гродненская область · Мосты","current":1.1,"bank":46.,"depth":3.1,"seed":151,"trees":315,"water":Color(.15,.31,.30),"sand":Color(.37,.33,.23),"species":[0,1,2,3,3,5]},
	{"name":"Березина","region":"Минская область · Борисов","current":.45,"bank":66.,"depth":4.1,"seed":336,"trees":310,"water":Color(.13,.25,.19),"sand":Color(.4,.34,.23),"species":[0,1,1,2,3,4]},
	{"name":"Дривяты","region":"Витебская область · Браслав","current":.09,"bank":245.,"depth":4.3,"seed":613,"trees":260,"water":Color(.09,.32,.42),"sand":Color(.52,.46,.31),"species":[0,1,1,2,4]},
	{"name":"Западная Двина","region":"Витебск · набережная","current":.92,"bank":116.,"depth":5.6,"seed":714,"trees":210,"water":Color(.2,.28,.34),"sand":Color(.41,.36,.33),"species":[0,1,2,3,5,5]},
	{"name":"Свитязь","region":"Гродненская область · Новогрудский район","current":.02,"bank":280.,"depth":4.8,"seed":815,"trees":355,"water":Color(.09,.31,.26),"sand":Color(.47,.38,.26),"species":[0,0,1,4]},
	{"name":"Уздянка","region":"Минская область · Узда","current":.20,"bank":11.,"depth":2.1,"seed":923,"trees":0,"water":Color(.135,.245,.21),"sand":Color(.33,.31,.20),"species":[0,0,0,1,1,3,4]}
]
const PEGS=preload("res://scripts/geography.gd").NAMES
const HOURS=[7.3,15.2,18.8,12.3,9.3,6.6,10.4,18.3,8.8,16.3]
const RODS=[
	{"name":"Crostage CRX-S702UL","length":2.13,"low":.4,"test":5.,"flex":.96,"action":"Extra Fast","color":Color(.11,.31,.32)},
	{"name":"Crostage CRX-S762UL","length":2.29,"low":.4,"test":5.,"flex":1.06,"action":"Extra Fast","color":Color(.21,.17,.34)},
	{"name":"Crostage CRX-S792UL","length":2.36,"low":.4,"test":5.,"flex":1.12,"action":"Extra Fast","color":Color(.24,.37,.25)},
	{"name":"Crostage CRX-T732L","length":2.21,"low":.5,"test":7.,"flex":.87,"action":"Fast","color":Color(.45,.16,.09)},
	{"name":"Crostage CRX-T762ML","length":2.29,"low":.8,"test":10.,"flex":.74,"action":"Regular Fast","color":Color(.10,.18,.27)},
	{"brand":"Xesta","name":"Black Star Extra Tuned S58LX-S","length":1.73,"low":.2,"test":5.,"flex":.84,"action":"Solid","color":Color("181921")},
	{"brand":"Mifine","name":"Microbite Ajing 190","length":1.90,"low":1.,"test":8.,"flex":.82,"action":"Fast","color":Color("142d40")},
	{"brand":"Crazy Fish","name":"Nano Zero 582SXULS","length":1.72,"low":.2,"test":1.5,"flex":1.25,"action":"Solid","color":Color("301f29")},
	{"brand":"Crazy Fish","name":"Nano Long Air 652XULS","length":1.96,"low":.5,"test":3.,"flex":1.17,"action":"Solid","color":Color("202329")}]
# Rear grip to reel foot (mm), diameter at butt (mm), flex profile, accent and construction.
const PROFILES=[
	[265,10.6,1.9,"40bdb3","EVA · бирюзовый кант"],
	[292,10.9,1.84,"987adc","EVA · двойная проточка"],
	[310,11.2,1.8,"a6c494","Длинная EVA · олива"],
	[278,11.8,1.63,"e78645","Конус EVA · медь"],
	[315,12.4,1.44,"739abf","Усиленная EVA · сталь"],
	[197,8.9,1.82,"e3c179","Карбон · золотые кольца"],
	[226,10.2,1.65,"5ca9da","EVA · синий алюминий"],
	[164,7.5,1.18,"a83851","Разнесённая EVA · бордо"],
	[155,8.2,1.43,"b7c0c6","Плетёный карбон · графит"]]
# Target, title, instruction, recommended rod, lure.
const QUESTS=[
	[0,"Первая полоса","Поймай окуня на вертушку",0,0],
	[2,"На бровке","Поймай судака на рака",2,1],
	[1,"Зубастая","Поймай щуку на минноу",5,2],
	[0,"На тоненького","Поймай окуня на мормышку",7,11],
	[3,"На струе","Поймай голавля на крэнк",6,6],
	[4,"Тихая заводь","Поймай язя на нимфу",8,8],
	[1,"Островная охота","Поймай щуку на виброхвост",7,10],
	[5,"Речной спринтер","Поймай жереха на пилькер",4,7],
	[0,"На рассвете","Поймай окуня на микрокрэнк",8,12],
	[0,"У кромки камыша","Поймай окуня на колебалку 1,2 г",7,9]]

const REELS=[
	{"name":"Vanford FA C2000S","size":"C2000S","ratio":5.1,"pick":.69,"mass":155,"arm":40},
	{"name":"Vanford FA C2000SHG","size":"C2000SHG","ratio":6.,"pick":.81,"mass":155,"arm":45},
	{"name":"Vanford FA C2500SXG","size":"C2500SXG","ratio":6.3,"pick":.87,"mass":155,"arm":45},
	{"name":"Vanford FA 2500HG","size":"2500HG","ratio":5.8,"pick":.86,"mass":175,"arm":55},
	{"name":"Vanford 2500SHG","size":"2500SHG","ratio":6.,"pick":.89,"mass":175,"arm":55}]
# sink m/s, working range m, preferred speed m/s and species are game tuning.
const LURES=[
	{"name":"Вертушка № 1","mass":3.,"kind":0,"sink":.47,"level":.58,"speed":1.05,"fish":[0,3,5],"tint":"edb451","hint":"Равномерная проводка"},
	{"name":"Микроджиг · рак","mass":2.,"kind":1,"sink":.62,"level":4.,"speed":.76,"fish":[0,2,4],"tint":"d66335","hint":"Два оборота, пауза до дна"},
	{"name":"Минноу 50 SP","mass":4.2,"kind":2,"sink":0.,"level":1.05,"speed":1.25,"fish":[0,1,5],"tint":"94cc8a","hint":"Короткие рывки и остановки"},
	{"name":"Микроколебалка","mass":1.6,"kind":3,"sink":.35,"level":.9,"speed":.64,"fish":[0,3,4],"tint":"d6e5ec","hint":"Медленно, с короткими паузами"},
	{"name":"Поппер 45 F","mass":3.6,"kind":4,"sink":-.5,"level":0.,"speed":1.15,"fish":[0,1,5],"tint":"e5593d","hint":"Рывки по поверхности"},
	{"name":"Шэд · лайм","mass":5.,"kind":1,"sink":.98,"level":4.,"speed":1.15,"fish":[1,2,0],"tint":"b6d84e","hint":"Ступенька вдоль бровки"},
	{"name":"Крэнк 42 F","mass":6.,"kind":2,"sink":-.25,"level":1.8,"speed":1.5,"fish":[3,1,5],"tint":"e99039","hint":"Против течения с паузами"},
	{"name":"Пилькер 8","mass":8.,"kind":3,"sink":1.25,"level":2.2,"speed":2.,"fish":[2,5],"tint":"93b5da","hint":"Быстро на глубине"},
	{"name":"Наноджиг · нимфа","mass":.65,"kind":1,"sink":.28,"level":2.,"speed":.45,"fish":[0,3,4],"tint":"b27856","hint":"Паузы на падении"},
	{"name":"Колебалка 1,2","mass":1.2,"kind":3,"sink":.26,"level":.55,"speed":.55,"fish":[0,3,5],"tint":"be9868","hint":"Медленно у поверхности"},
	{"name":"Виброхвост 35","mass":.9,"kind":1,"sink":.39,"level":2.4,"speed":.63,"fish":[1,0],"tint":"aec951","hint":"Паузы у кромки травы"},
	{"name":"Мормышка","mass":.32,"kind":1,"sink":.17,"level":1.4,"speed":.29,"fish":[0,4],"tint":"dbac62","hint":"Мелкие подбросы на падении"},
	{"name":"Микрокрэнк 28","mass":2.4,"kind":2,"sink":-.13,"level":.64,"speed":.88,"fish":[0,3,5],"tint":"d1853b","hint":"Медленно, с остановками"}]
const FISH=[
	{"name":"Окунь","latin":"Perca fluviatilis","min":.09,"max":1.25,"body":.91,"color":Color(.49,.57,.30),"strength":.58},
	{"name":"Щука","latin":"Esox lucius","min":.4,"max":4.4,"body":.51,"color":Color(.46,.51,.28),"strength":1.1},
	{"name":"Судак","latin":"Sander lucioperca","min":.36,"max":3.2,"body":.67,"color":Color(.56,.59,.42),"strength":.89},
	{"name":"Голавль","latin":"Squalius cephalus","min":.18,"max":1.7,"body":.85,"color":Color(.62,.67,.59),"strength":.92},
	{"name":"Язь","latin":"Leuciscus idus","min":.23,"max":2.2,"body":.89,"color":Color(.68,.62,.44),"strength":.8},
	{"name":"Жерех","latin":"Leuciscus aspius","min":.39,"max":3.3,"body":.68,"color":Color(.62,.70,.74),"strength":1.17}]
