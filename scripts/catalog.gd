extends RefCounted

const LOCATIONS = [
	{"name":"Минское море", "region":"Заславское водохранилище · Минский район", "description":"Широкая водная гладь, пологие берега, умеренный ветер. Хорошая стартовая точка.", "current":0.08, "bank":125.0, "depth":3.4, "seed":43, "trees":220, "water":Color(0.17,0.35,0.36), "sand":Color(0.45,0.40,0.29), "species":[0,1,2,3,4]},
	{"name":"Вилейское водохранилище", "region":"Минская область · Вилейский район", "description":"Дальние забросы, обширные плёсы, песчаные участки и перепады глубины.", "current":0.14, "bank":170.0, "depth":5.2, "seed":105, "trees":270, "water":Color(0.12,0.29,0.34), "sand":Color(0.56,0.47,0.32), "species":[0,0,1,2,4]},
	{"name":"Припять", "region":"Полесье · район Турова", "description":"Речной пейзаж с поймой, камышом и заметным течением. Тяжёлые кормушки устойчивее.", "current":0.85, "bank":54.0, "depth":4.3, "seed":83, "trees":340, "water":Color(0.21,0.31,0.24), "sand":Color(0.37,0.31,0.22), "species":[0,1,2,5,6]},
	{"name":"Нарочь", "region":"Минская область · Мядельский район", "description":"Открытое озеро, светлая вода, песчаный берег и сосновый лес вдали.", "current":0.04, "bank":195.0, "depth":6.2, "seed":222, "trees":310, "water":Color(0.12,0.40,0.44), "sand":Color(0.62,0.54,0.37), "species":[0,1,3,4]},
]
# Названия и характеристики серий; геометрия оригинальная, игровые статы условные.
const RODS = [
	{"name":"Daiwa N’Zon Distance Special", "length":3.66, "test":90, "power":0.83, "flex":0.93, "cost":0, "color":Color(0.16,0.23,0.24)},
	{"name":"Daiwa N’Zon Distance Special 120", "length":3.66, "test":120, "power":1.02, "flex":0.82, "cost":180, "color":Color(0.22,0.26,0.18)},
	{"name":"Flagman Squadron Pro SPF360", "length":3.60, "test":200, "power":1.24, "flex":0.74, "cost":320, "color":Color(0.28,0.13,0.12)},
	{"name":"Flagman Squadron Pro SPF390", "length":3.90, "test":250, "power":1.40, "flex":0.69, "cost":550, "color":Color(0.12,0.13,0.16)}
]
const REELS = [
	{"name":"Катушка 4000 · базовая", "speed":1.0, "cost":0, "drag":0.82},
	{"name":"Катушка 5000 · дальний заброс", "speed":1.18, "cost":140, "drag":1.0},
	{"name":"Катушка 6000 · силовая", "speed":1.35, "cost":270, "drag":1.19}
]
const FEEDERS = [
	{"name":"Клетка 30 г", "mass":30, "capacity":0.85},
	{"name":"Клетка 60 г", "mass":60, "capacity":1.0},
	{"name":"Пуля 80 г", "mass":80, "capacity":0.9},
	{"name":"Речная 100 г", "mass":100, "capacity":1.16},
	{"name":"Речная 140 г", "mass":140, "capacity":1.28},
	{"name":"Закормочная XL 35 г","mass":35,"capacity":2.4},
	{"name":"Флэт 45 г","mass":45,"capacity":1.05},
	{"name":"Закрытая 50 г","mass":50,"capacity":0.93}
]
const BAITS = ["Опарыш", "Мотыль", "Червь", "Кукуруза", "Горох", "Перловка", "Пеллетс", "Мотыль + опарыш", "Мини-бойл"]
const MIXES = ["Универсальная", "Лещ · сладкая", "Река · тяжёлая", "Плотва · мелкая","Карп · зерно","Инертная · тёмная"]
const RIGS = ["Патерностер", "Инлайн", "Несимметричная петля"]
const LEADERS = [0.10, 0.12, 0.14, 0.18]
const CHAIRS = ["Компактное кресло", "Фидерное кресло D36", "Платформа D36"]
const CHAIR_COSTS = [0, 100, 240]
const FISH = [
	{"name":"Лещ", "latin":"Abramis brama", "min":0.35, "max":3.8, "body":1.28, "color":Color(0.66,0.58,0.35), "bait":[1,2,4,5,7], "value":55, "strength":0.85},
	{"name":"Плотва", "latin":"Rutilus rutilus", "min":0.08, "max":0.8, "body":0.85, "color":Color(0.72,0.77,0.69), "bait":[0,1,5,7], "value":46, "strength":0.64},
	{"name":"Густера", "latin":"Blicca bjoerkna", "min":0.10, "max":0.9, "body":1.21, "color":Color(0.67,0.73,0.66), "bait":[0,1,2,7], "value":48, "strength":0.64},
	{"name":"Карась", "latin":"Carassius carassius", "min":0.18, "max":2.1, "body":1.22, "color":Color(0.68,0.56,0.27), "bait":[2,3,5,6], "value":62, "strength":0.91},
	{"name":"Карп", "latin":"Cyprinus carpio", "min":0.7, "max":5.8, "body":1.12, "color":Color(0.61,0.48,0.27), "bait":[3,4,6,8], "value":76, "strength":1.08},
	{"name":"Язь", "latin":"Leuciscus idus", "min":0.3, "max":2.4, "body":0.91, "color":Color(0.70,0.65,0.48), "bait":[2,4,5,6], "value":70, "strength":0.95},
	{"name":"Чехонь", "latin":"Pelecus cultratus", "min":0.12, "max":0.65, "body":0.55, "color":Color(0.74,0.81,0.82), "bait":[0,2], "value":52, "strength":0.72}
]

const FEEDER_HINTS=["Быстро отдаёт корм на мелководье","Для средней дистанции и глубины","Компактная форма для дальнего заброса","Грунтозацепы удерживают на течении","Тяжёлая рама для сильной струи","Большой объём для стартового закорма","Корм на открытой площадке, медленный распад","Медленная отдача через отверстия"]
const MIX_DENSITY=[1.0,1.08,1.25,.84,1.17,1.06]
const MIX_TIME=[1.,1.16,1.54,.72,1.32,1.25]
