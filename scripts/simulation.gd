extends RefCounted
const C = preload("res://scripts/catalog.gd")
signal notice(message: String)
signal splash(position: Vector3)
signal caught(species: int, weight: float, reward: int)
signal bite_started
enum State {READY, CHARGING, FLYING, SINKING, WAITING, BITE, FIGHT, LANDED}
var state := State.READY
var rng := RandomNumberGenerator.new()
var location := 0
var rod := 0
var reel := 0
var feeder := 0
var bait := 0
var mix := 0
var rig := 0
var leader := 2
var chair := 0
var weather := 0
var power := 0.0
var distance := 0.0
var cast_distance := 0.0
var clip_distance := 0.0
var aim := 0.0
var target := Vector3.ZERO
var trajectory := Vector3.ZERO
var cast_start := Vector3.ZERO
var elapsed := 0.0
var depth := 0.0
var drift := 0.0
var drift_rate := 0.0
var tension := 0.0
var drag := 0.52
var fish_id := 0
var fish_weight := 0.0
var stamina := 1.0
var fish_fight_time := 0.0
var bite_deadline := 0.0
var bite_wait := 0.0
var overload_time := 0.0
var slack_time := 0.0
var reeling := false
var feed_spots: Dictionary = {}
var feed := 0.0
var casts := 0
var credits := 160
var xp := 0
var record := 0.0
var total_caught := 0
var session_caught := 0
var total_weight := 0.0
var journal: Array = []
var unlocked_rods := [0]
var unlocked_reels := [0]
var unlocked_chairs := [0]

func _init() -> void:
	rng.randomize()

func select_location(id: int) -> void:
	location = clampi(id,0,C.LOCATIONS.size()-1)
	state = State.READY
	session_caught = 0
	feed_spots.clear()
	feed = 0.0
	clip_distance = 0
	distance = 0
	elapsed = 0

func start_cast() -> bool:
	if state != State.READY: return false
	var load: float = C.FEEDERS[feeder].mass+16.0
	if load>float(C.RODS[rod].test):
		notice.emit("Перегруз: кормушка с кормом тяжелее теста удилища.")
		return false
	power = 0.08
	state = State.CHARGING
	elapsed = 0
	return true

func release_cast(yaw: float,origin: Vector3) -> void:
	if state!=State.CHARGING: return
	aim = yaw
	var suitability := clampf(1.0-absf(float(C.FEEDERS[feeder].mass)-float(C.RODS[rod].test)*0.58)/float(C.RODS[rod].test),0.60,1.0)
	cast_distance = (9.0+pow(power,0.82)*59.0)*float(C.RODS[rod].power)*suitability
	cast_distance = minf(cast_distance,float(C.LOCATIONS[location].bank)-6.0)
	if clip_distance>0: cast_distance = minf(cast_distance,clip_distance)
	cast_distance = maxf(cast_distance,5.0)
	distance = cast_distance
	var heading := Vector3(-sin(aim),0,-cos(aim))
	target = heading*distance+Vector3(0,0.055,0.8)
	cast_start = origin
	trajectory = origin
	state = State.FLYING
	elapsed = 0.0
	casts += 1
	notice.emit("Кормушка летит… %.1f м" % cast_distance)

func feed_key() -> String:
	return "%d:%d" % [roundi(aim*4.0),roundi((cast_distance+drift)/7.0)]

func settle() -> void:
	var loc: Dictionary = C.LOCATIONS[location]
	var current: float = loc.current
	depth = maxf(0.7,float(loc.depth)*(0.58+minf(distance/70.0,0.65))+sin(distance*0.21)*0.55)
	drift_rate = maxf(0.0,current*1.1-float(C.FEEDERS[feeder].mass)/110.0)
	drift = 0.0
	var key := feed_key()
	var boost: float = float(C.FEEDERS[feeder].capacity)
	if mix==2 and current>0.5: boost*=1.22
	feed = minf(6.0,float(feed_spots.get(key,0.0))+boost)
	feed_spots[key] = feed
	var weather_factor := 1.0+weather*0.10
	bite_wait = rng.randf_range(9.0,23.0)*weather_factor/(1.0+feed*0.18)
	if drift_rate>0: bite_wait*=1.32
	if mix==1 or mix==3: bite_wait*=0.91
	state = State.WAITING
	elapsed = 0.0
	notice.emit("Кормушка на дне · %.1f м. Следи за квивертипом." % depth)

func pick_fish() -> void:
	var pool: Array = C.LOCATIONS[location].species
	var weights: Array[float] = []
	var sum := 0.0
	for id in pool:
		var w := 2.4 if bait in C.FISH[id].bait else 0.65
		if mix==1 and id==0: w*=1.4
		if mix==3 and id==1: w*=1.4
		sum+=w
		weights.append(w)
	var choice := rng.randf()*sum
	fish_id = pool[pool.size()-1]
	for i in range(pool.size()):
		choice -= weights[i]
		if choice<=0:
			fish_id = pool[i]
			break
	var f: Dictionary = C.FISH[fish_id]
	fish_weight = lerpf(f.min,f.max,pow(rng.randf(),2.3))
	if leader==0: fish_weight*=0.86

func strike() -> bool:
	if state==State.BITE:
		if elapsed<0.22:
			fail("Слишком ранняя подсечка. Рыба не успела взять насадку.")
			return false
		state=State.FIGHT
		elapsed=0.0
		fish_fight_time=0
		stamina=1.0
		tension=0.31
		overload_time=0
		slack_time=0
		notice.emit("Рыба на крючке! Подматывай короткими сериями, контролируй натяжение.")
		return true
	elif state==State.WAITING:
		notice.emit("Пока рано подсекать. Дождись явной поклёвки.")
	return false

func retrieve() -> void:
	if state in [State.WAITING,State.BITE,State.SINKING]:
		fail("Оснастка вымотана. Можно перезабросить.")
	elif state==State.CHARGING:
		fail("Заброс отменён.")

func fail(reason: String) -> void:
	state=State.READY
	distance=0.0
	tension=0.0
	reeling=false
	elapsed=0
	notice.emit(reason)

func land() -> bool:
	if state != State.FIGHT or distance>3.1 or tension>0.88:
		notice.emit("Подведи рыбу ближе и ослабь натяжение.")
		return false
	state=State.LANDED
	reeling=false
	var reward := int(20.0+fish_weight*C.FISH[fish_id].value)
	credits+=reward
	xp+=int(12+fish_weight*24)
	record=maxf(record,fish_weight)
	total_caught+=1
	session_caught+=1
	total_weight+=fish_weight
	journal.push_front({"species":fish_id,"weight":snappedf(fish_weight,0.01),"location":location,"reward":reward})
	if journal.size()>80: journal.pop_back()
	caught.emit(fish_id,fish_weight,reward)
	return true

func finish_catch() -> void:
	if state==State.LANDED:
		state=State.READY
		tension=0
		distance=0
		notice.emit("Снасть готова к следующему забросу.")

func tick(dt: float) -> void:
	elapsed+=dt
	match state:
		State.CHARGING:
			power=clampf(power+dt*0.59,0,1)
		State.FLYING:
			var duration := 1.20+cast_distance/42.0
			var t := minf(elapsed/duration,1.0)
			trajectory=cast_start.lerp(target,t)+Vector3.UP*sin(t*PI)*(2.2+cast_distance*0.20)
			if t>=1:
				splash.emit(target)
				state=State.SINKING
				elapsed=0.0
				notice.emit("Погружение кормушки…")
		State.SINKING:
			if elapsed>1.8: settle()
		State.WAITING:
			drift+=drift_rate*dt*0.5
			feed=maxf(0.0,feed-dt*0.008)
			tension=0.15+sin(elapsed*3.1)*0.025+float(C.LOCATIONS[location].current)*0.10
			if elapsed>=bite_wait:
				pick_fish()
				state=State.BITE
				elapsed=0.0
				bite_deadline=rng.randf_range(3.2,5.0)+(0.3 if rig==1 else 0)
				bite_started.emit()
				notice.emit("ПОКЛЁВКА! Подсекай после заметного загиба вершинки.")
		State.BITE:
			tension=0.27+absf(sin(elapsed*8.0))*0.30
			if elapsed>bite_deadline:
				state=State.WAITING
				elapsed=0
				bite_wait=rng.randf_range(5.0,12.0)
				notice.emit("Поклёвка пропущена. Рыба ещё может вернуться.")
		State.FIGHT:
			fish_fight_time+=dt
			var strength: float = C.FISH[fish_id].strength*sqrt(fish_weight)*stamina
			var surge := pow(maxf(sin(fish_fight_time*1.9)+0.15,0),2)
			var pull := (0.18+strength*0.16+surge*strength*0.20)
			var wanted := pull + (0.33 if reeling else -0.02) + (drag-0.50)*0.58
			wanted *= (1.04-float(C.RODS[rod].flex)*0.12)
			tension=lerpf(tension,clampf(wanted,0.03,1.4),minf(dt*3.2,1.0))
			var line_limit: float = 0.88+(C.LEADERS[leader]-0.12)*2.1
			if tension>line_limit: overload_time+=dt
			else: overload_time=maxf(0,overload_time-dt*2)
			if tension<0.10: slack_time+=dt
			else: slack_time=maxf(0,slack_time-dt*1.8)
			if overload_time>1.0:
				fail("Обрыв поводка: натяжение слишком долго было высоким.")
				return
			if slack_time>3.0:
				fail("Сход: леска слишком долго была ослаблена.")
				return
			if reeling:
				var gain := float(C.REELS[reel].speed)*(1.8+1.6*(1-stamina))*(0.6+drag*0.7)
				distance=maxf(1.4,distance-dt*maxf(0.25,gain-strength*0.32))
				stamina=maxf(0.08,stamina-dt*(0.026+0.026*clampf(tension,0,1)))
			else:
				distance=minf(cast_distance+15,distance+dt*surge*strength*0.38)
				stamina=maxf(0.08,stamina-dt*0.014)
			if distance<3.1 and tension<0.88:
				notice.emit("Рыба у берега. Используй подсак!")

func state_label() -> String:
	return ["ГОТОВ К ЗАБРОСУ","ЗАБРОС","ПОЛЁТ","ПОГРУЖЕНИЕ","ОЖИДАНИЕ","ПОКЛЁВКА","ВЫВАЖИВАНИЕ","УЛОВ"][state]

func buy(kind:String,id:int) -> bool:
	var owned: Array
	var cost: int
	match kind:
		"rod":
			owned=unlocked_rods
			cost=C.RODS[id].cost
		"reel":
			owned=unlocked_reels
			cost=C.REELS[id].cost
		"chair":
			owned=unlocked_chairs
			cost=C.CHAIR_COSTS[id]
		_: return false
	if id in owned: return true
	if credits<cost: return false
	credits-=cost
	owned.append(id)
	return true

func save() -> void:
	var out := {"version":1,"credits":credits,"xp":xp,"record":record,"total_caught":total_caught,"total_weight":total_weight,"journal":journal,"rods":unlocked_rods,"reels":unlocked_reels,"chairs":unlocked_chairs,"rod":rod,"reel":reel,"chair":chair,"feeder":feeder,"bait":bait,"mix":mix,"rig":rig,"leader":leader}
	var file := FileAccess.open("user://career.tmp",FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(out))
		file.close()
		var dir:=DirAccess.open("user://")
		if dir: dir.rename("career.tmp","career.json")

func load_save() -> void:
	if not FileAccess.file_exists("user://career.json"): return
	var val: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://career.json"))
	if not val is Dictionary: return
	var d: Dictionary=val
	if int(d.get("version",0))!=1: return
	credits=maxi(0,int(d.get("credits",160)))
	xp=maxi(0,int(d.get("xp",0)))
	record=maxf(0,float(d.get("record",0)))
	total_caught=maxi(0,int(d.get("total_caught",0)))
	total_weight=maxf(0,float(d.get("total_weight",0)))
	journal=d.get("journal",[]) if d.get("journal",[]) is Array else []
	unlocked_rods=_owned(d.get("rods",[0]),C.RODS.size())
	unlocked_reels=_owned(d.get("reels",[0]),C.REELS.size())
	unlocked_chairs=_owned(d.get("chairs",[0]),C.CHAIRS.size())
	rod=int(d.get("rod",0)) if int(d.get("rod",0)) in unlocked_rods else 0
	reel=int(d.get("reel",0)) if int(d.get("reel",0)) in unlocked_reels else 0
	chair=int(d.get("chair",0)) if int(d.get("chair",0)) in unlocked_chairs else 0
	feeder=clampi(int(d.get("feeder",0)),0,C.FEEDERS.size()-1)
	bait=clampi(int(d.get("bait",0)),0,C.BAITS.size()-1)
	mix=clampi(int(d.get("mix",0)),0,C.MIXES.size()-1)
	rig=clampi(int(d.get("rig",0)),0,C.RIGS.size()-1)
	leader=clampi(int(d.get("leader",2)),0,C.LEADERS.size()-1)

func _owned(raw: Variant, n: int) -> Array:
	var result := [0]
	if raw is Array:
		for v in raw:
			var i := int(v)
			if i>0 and i<n and not i in result: result.append(i)
	return result
