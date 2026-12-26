extends RefCounted
const C = preload("res://scripts/catalog.gd")
signal notice(message: String)
signal splash(position: Vector3)
signal caught(species: int, weight: float, reward: int)
signal bite_started
enum State {READY, CHARGING, FLYING, SINKING, WAITING, BITE, FIGHT, LANDED, RETRIEVING}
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
var flight_duration:=0.0
var flight_velocity:=Vector3.ZERO
var sink_speed:=1.0
var underwater_position:=Vector3.ZERO
var line_paid:=0.0
var fish_offset:=0.0
var fish_offset_velocity:=0.0
var fish_depth:=0.0
var reel_rate:=0.0
var retrieve_distance:=0.0
var retrieve_depth:=0.0
var bite_impulse:=0.0
var peak_tension:=0.0
var fish_run_phase:=0.0
var time_acc:=0.0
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
# Deposits share world coordinates, so a misplaced cast cannot feed the whole swim.
var feed_spots:Array[Dictionary]=[]
var feeding:=true
var feed_mass:=0.
var unload_time:=0.
var unloaded:=0.
var deposit_index:=-1
var bucket:=1500.
var mark:=Vector3.ZERO
var mark_yaw:=0.
var mark_pitch:=36.
var pitch_deg:=36.
var bottom:="—"
var mix_affinity:=[0.,0.,0.,0.,0.,0.]
const ACTIVE_GRAMS=22.0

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
	feeding=true
	bucket=1500.
	mark=Vector3.ZERO
	mark_yaw=0.
	cast_distance=0.
	unloaded=0.
	feed_mass=0.
	deposit_index=-1
	bottom="—"
	casts=0
	feed = 0.0
	clip_distance = 0
	distance = 0
	elapsed = 0
	line_paid=0
	depth=0
	tension=0
	reeling=false
	reel_rate=0

func portion() -> float:
	return roundf(16.*float(C.FEEDERS[feeder].capacity)*float(C.MIX_DENSITY[mix]))

func actual_mass() -> float:
	return float(C.FEEDERS[feeder].mass)+portion()

func switch_mode() -> void:
	if state!=State.READY:return
	feeding=not feeding
	notice.emit("Закорм без поводка. После разгрузки кормушка вернётся." if feeding else "Ловля с насадкой. Забрось на кормовое пятно.")

func start_cast() -> bool:
	if state != State.READY: return false
	if bucket<portion():
		notice.emit("Корм закончился. Замешай новую порцию в разделе «Прикормка».")
		return false
	var load: float = actual_mass()
	if load>float(C.RODS[rod].test):
		notice.emit("Перегруз: кормушка с кормом тяжелее теста удилища.")
		return false
	power = 0.08
	state = State.CHARGING
	elapsed = 0
	return true

func release_cast(yaw:float,origin:Vector3) -> void:
	if state!=State.CHARGING:return
	aim=yaw
	feed_mass=portion()
	bucket-=feed_mass
	unloaded=0.
	deposit_index=-1
	var total_mass:float=actual_mass()
	var suitability:=clampf(1.0-absf(total_mass-float(C.RODS[rod].test)*0.63)/float(C.RODS[rod].test)*0.65,0.61,1.0)
	var direction:=Vector3(-sin(aim),0,-cos(aim))
	# Full trajectory uses a ballistic arc (gravity 9.81 m/s²) with
	# a calibrated casting energy and wind-dependent lateral displacement.
	cast_distance=(9.0+pow(power,0.91)*65.0)*float(C.RODS[rod].power)*suitability
	var shape:float=[1.,.96,1.13,.91,.86,.81,.94,.98][feeder]
	var theta:=deg_to_rad(pitch_deg)
	cast_distance*=shape*sin(2.*theta)/(1.+weather*.025)
	cast_distance=minf(cast_distance,float(C.LOCATIONS[location].bank)-10.0)
	if clip_distance>0:cast_distance=minf(cast_distance,clip_distance)
	cast_distance=maxf(cast_distance,5.0)
	distance=cast_distance
	var spread:=rng.randf_range(-1.0,1.0)*(0.13+float(weather)*0.28)*(0.35+cast_distance/65.0)
	var crosswind:float=(float(weather)+.3)*sin(float(C.LOCATIONS[location].seed))*.86
	target=direction*distance+Vector3(spread+crosswind*distance/50.,0.035,0.8)
	if feeding and mark==Vector3.ZERO:
		mark=target
		mark_yaw=aim
		mark_pitch=pitch_deg
		clip_distance=cast_distance
	cast_start=origin
	trajectory=origin
	flight_duration=sqrt(2.*(maxf(0.,origin.y-target.y)+Vector2(target.x-origin.x,target.z-origin.z).length()*tan(theta))/9.81)
	flight_velocity=(target-cast_start)/flight_duration+Vector3.UP*4.905*flight_duration
	line_paid=0
	underwater_position=target
	var loc:Dictionary=C.LOCATIONS[location]
	depth=maxf(0.7,float(loc.depth)*(0.58+minf(distance/70.0,0.65))+sin(distance*0.21)*0.55)
	var ridge:=sin(target.x*.23+target.z*.12+float(loc.seed))
	depth=maxf(.65,depth+.46*ridge+.56*smoothstep(22.,26.,distance))
	bottom="Ил" if ridge<-.3 else ("Ракушка" if ridge>.52 else "Песок")
	sink_speed=(.52+sqrt(total_mass/40.)*.62)*float([1.,1.,1.25,1.04,1.05,.78,.85,1.1][feeder])
	drift=0
	tension=0.03
	state=State.FLYING
	elapsed=0.0
	casts+=1
	notice.emit("Заброс %.1f м · кормушка %d г" % [cast_distance,int(total_mass)])

func concentration(p:Vector3) -> float:
	var grams:=0.
	mix_affinity.fill(0.)
	for spot in feed_spots:
		var r:Vector3=p-spot.pos
		var amount:float=spot.grams*exp(-(r.x*r.x+r.z*r.z)/(2.*spot.radius*spot.radius))
		grams+=amount
		mix_affinity[spot.mix]+=amount
	return grams

func age_feed(dt:float,current:float) -> void:
	for i in range(feed_spots.size()-1,-1,-1):
		var spot:=feed_spots[i]
		var wash:float=current*(.26 if spot.mix==2 else 1.)
		spot.grams*=exp(-dt*(.0019+wash*.004))
		spot.pos.x+=wash*dt*.017
		spot.radius=minf(2.6,spot.radius+.001*dt)
		if spot.grams<.08 and i!=deposit_index:
			feed_spots.remove_at(i)
			if i<deposit_index:deposit_index-=1

func settle() -> void:
	var current:float=C.LOCATIONS[location].current
	var anchor:float=[1.,1.,.86,1.52,1.56,.91,1.15,.85][feeder]
	drift_rate=maxf(0.,current*1.1-float(C.FEEDERS[feeder].mass)*anchor/110.)*(.75 if bottom=="Ил" else 1.)
	underwater_position=target+Vector3(drift,-depth,0)
	unload_time=float(C.MIX_TIME[mix])*float([3.,3.5,4.,4.,4.,1.8,7.,8.][feeder])/(1.+current*.35)
	if feed_spots.size()>=64:feed_spots.pop_front()
	deposit_index=feed_spots.size()
	feed_spots.append({"pos":underwater_position,"grams":0.,"mix":mix,"radius":1.48 if mix==3 else 1.17})
	feed=concentration(underwater_position)
	bite_wait=rng.randf_range(7.,17.)*(1.+weather*.1)*(1.+.045*leader)
	state=State.WAITING
	elapsed=0.
	notice.emit("Кормушка на дне. Идёт разгрузка." if feeding else "На дне · "+bottom+" · следи за вершинкой.")

func unload(dt:float) -> void:
	if deposit_index>=0 and unloaded<feed_mass:
		var amount:=minf(feed_mass-unloaded,dt*feed_mass/unload_time)
		var spot:=feed_spots[deposit_index]
		var weight:float=spot.grams+amount
		spot.pos=spot.pos.lerp(underwater_position,amount/maxf(.001,weight))
		spot.grams=weight
		unloaded+=amount
	feed=concentration(underwater_position)

func pick_fish() -> void:
	var pool: Array = C.LOCATIONS[location].species
	var weights: Array[float] = []
	var sum := 0.0
	for id in pool:
		var w := 2.4 if bait in C.FISH[id].bait else 0.65
		var favourite:int=[1,3,5,4,4,2,3][id]
		w*=1.+minf(1.6,mix_affinity[favourite]/32.)
		if id in [0,4]:w*=clampf(feed/50.,.48,1.65)
		if feeder==6 and id in [3,4]:w*=1.5
		if bottom=="Ракушка" and id in [0,5]:w*=1.25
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
		fish_offset=0.0
		fish_offset_velocity=0.0
		fish_depth=depth*0.75
		fish_run_phase=rng.randf_range(0,TAU)
		line_paid=distance+0.35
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
		state=State.RETRIEVING
		elapsed=0.0
		reel_rate=1.0
		retrieve_distance=distance
		retrieve_depth=maxf(0.0,-underwater_position.y)
		notice.emit("Выматывание кормушки…")
	elif state==State.CHARGING:
		fail("Заброс отменён.")

func fail(reason: String) -> void:
	state=State.READY
	distance=0.0
	tension=0.0
	reeling=false
	reel_rate=0
	line_paid=0
	elapsed=0
	notice.emit(reason)

func land() -> bool:
	if state != State.FIGHT or distance>3.1 or tension>0.88:
		notice.emit("Подведи рыбу ближе и ослабь натяжение.")
		return false
	state=State.LANDED
	reeling=false
	reel_rate=0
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

func tick(dt:float) -> void:
	# Bounded fixed integration keeps spring, drag and fatigue stable even at 30 FPS.
	var remaining:=clampf(dt,0,2.0)
	while remaining>0.00001:
		var step:=minf(remaining,1.0/60.0)
		advance(step)
		remaining-=step

func advance(dt:float) -> void:
	elapsed+=dt
	var loc:Dictionary=C.LOCATIONS[location]
	var current:float=loc.current
	age_feed(dt,current)
	if state==State.READY:feed=concentration(mark) if mark!=Vector3.ZERO else 0.
	match state:
		State.CHARGING:
			power=clampf(power+dt*0.59,0,1)
		State.FLYING:
			var t:=minf(elapsed,flight_duration)
			trajectory=cast_start+flight_velocity*t+Vector3.DOWN*4.905*t*t
			line_paid=cast_start.distance_to(trajectory)
			if elapsed>=flight_duration:
				trajectory=target
				splash.emit(target)
				state=State.SINKING
				elapsed=0.0
				notice.emit("Погружение кормушки…")
		State.SINKING:
			var sunk:=minf(depth,elapsed*sink_speed)
			drift=current*elapsed*0.42
			underwater_position=target+Vector3(drift,-sunk,0)
			line_paid=sqrt(distance*distance+sunk*sunk)+0.4
			tension=lerpf(tension,0.13+current*0.07,dt*3)
			if sunk>=depth:settle()
		State.WAITING:
			drift+=drift_rate*dt*0.5
			underwater_position=target+Vector3(drift,-depth,0)
			unload(dt)
			tension=0.10+sin(elapsed*3.1)*0.019+current*0.10+drift_rate*0.13
			if feeding:
				if unloaded>=feed_mass-.001:
					if mark==Vector3.ZERO or casts==1:mark=feed_spots[deposit_index].pos
					feed=concentration(mark)
					retrieve()
				return
			if feed<ACTIVE_GRAMS:
				if elapsed>unload_time and elapsed<unload_time+dt*1.1:
					notice.emit("Мало корма под насадкой. Вымотай и повтори закорм в точку.")
				return
			bite_wait-=dt*(.7+minf(feed,100.)*.012)/(1.+drift_rate*.8)
			if bite_wait<=0.:
				pick_fish()
				state=State.BITE
				elapsed=0.0
				bite_deadline=rng.randf_range(3.2,5.0)+(0.3 if rig==1 else 0)
				bite_started.emit()
				notice.emit("ПОКЛЁВКА! Дождись уверенного загиба вершинки.")
		State.BITE:
			# Short taps, pause, then a firm pull instead of a uniform sine wave.
			var tap:=pow(maxf(sin(elapsed*9.5+0.3),0.0),5.0)*0.22
			bite_impulse=tap+smoothstep(0.45,0.95,elapsed)*0.16
			tension=0.17+current*0.06+bite_impulse*float([1.,.92,1.15][rig])
			if elapsed>bite_deadline:
				state=State.WAITING
				elapsed=0
				bite_wait=rng.randf_range(5.0,12.0)
				notice.emit("Поклёвка пропущена.")
		State.RETRIEVING:
			reel_rate=lerpf(reel_rate,1.0,dt*5)
			var gain:=(5.6 if feeding else 3.9)*float(C.REELS[reel].speed)/(1.+current*.25+float(C.FEEDERS[feeder].mass)*.001)
			distance=maxf(0.0,distance-gain*dt)
			var t:=1.0-clampf(distance/maxf(retrieve_distance,0.01),0,1)
			var target_depth:=retrieve_depth*maxf(0,1-t*2.7)
			underwater_position=Vector3(-sin(aim)*distance+drift*(1-t),-target_depth,-cos(aim)*distance+0.8+3.5*t)
			line_paid=distance
			tension=0.12+float(C.FEEDERS[feeder].mass)/650.0
			if distance<0.7:
				if feeding:
					feed=concentration(mark)
					fail("Точка готова. Выбери «Ловля»." if feed>=ACTIVE_GRAMS else "Повтори закорм по клипсе. Нужно 22 г в точке.")
				else:fail("Кормушка вымотана.")
		State.FIGHT:
			fish_fight_time+=dt
			var strength:float=C.FISH[fish_id].strength*sqrt(fish_weight)*stamina
			var surge:=pow(maxf(sin(fish_fight_time*1.65+fish_run_phase)+0.12,0),2)
			var tug:float=0.12+strength*(0.17+surge*0.24)+current*0.06
			var drag_limit:=0.20+drag*0.95*float(C.REELS[reel].drag)
			reel_rate=lerpf(reel_rate,1.0 if reeling else 0.0,1.0-exp(-dt*7))
			var stretch:=maxf(0.,sqrt(distance*distance+fish_depth*fish_depth+fish_offset*fish_offset)-line_paid+.2)
			var wanted:=minf(tug,drag_limit+.13)+reel_rate*.30+(drag-.50)*.44+stretch*.09
			var a:float=1.0-float(C.RODS[rod].flex)*0.12
			tension=lerpf(tension,clampf(wanted*a,0.035,1.40),1.0-exp(-dt*5.2))
			peak_tension=maxf(tension,peak_tension-dt*0.23)
			var line_limit:float=0.88+(C.LEADERS[leader]-0.12)*2.1
			if tension>line_limit:overload_time+=dt*(1.0+(tension-line_limit)*2.5)
			else:overload_time=maxf(0,overload_time-dt*2)
			if tension<0.105:slack_time+=dt
			else:slack_time=maxf(0,slack_time-dt*1.8)
			if overload_time>1.0:fail("Обрыв поводка: превышена допустимая нагрузка.");return
			if slack_time>3.0:fail("Сход: леска ослабла.");return
			var slip:=maxf(0.0,tug-drag_limit)*2.1
			var gain:=float(C.REELS[reel].speed)*(1.65+1.6*(1-stamina))*(0.60+drag*0.7)
			var move:=gain*reel_rate-strength*surge*0.40-slip
			distance=clampf(distance-move*dt,1.4,cast_distance+18.0)
			line_paid=maxf(distance,line_paid+(slip-gain*reel_rate)*dt)
			stamina=maxf(0.07,stamina-dt*(0.012+reel_rate*(0.025+0.022*clampf(tension,0,1))))
			fish_offset_velocity=lerpf(fish_offset_velocity,sin(fish_fight_time*1.05+fish_run_phase)*strength*0.92,dt*1.8)
			fish_offset=clampf(fish_offset+fish_offset_velocity*dt,-4.5,4.5)
			fish_depth=lerpf(fish_depth,minf(depth*0.73,distance*0.13)*(0.65+surge*0.35),dt*2)
			underwater_position=Vector3(-sin(aim)*distance+fish_offset,-fish_depth,-cos(aim)*distance+0.8)
			if distance<3.1 and tension<0.88 and fmod(fish_fight_time,2.)<dt:notice.emit("Рыба у берега. Используй подсак!")

func state_label() -> String:
	if feeding and state==State.WAITING:return "РАЗГРУЗКА"
	return ["ГОТОВ К ЗАБРОСУ","ЗАБРОС","ПОЛЁТ","ПОГРУЖЕНИЕ","ОЖИДАНИЕ","ПОКЛЁВКА","ВЫВАЖИВАНИЕ","УЛОВ","ВЫМАТЫВАНИЕ"][state]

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
