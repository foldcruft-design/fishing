extends RefCounted
const C=preload("res://scripts/catalog.gd")
enum State {READY, SWING, FLIGHT, RETRIEVE, BITE, FIGHT, LANDED}
signal notice(text:String)
signal splash(p:Vector3)
signal bite
signal landed
var state:=State.READY
var rng:=RandomNumberGenerator.new()
var location:=0
var rod:=0
var reel:=0
var lure:=0
var gain:=2.5
var drag:=.48
var weather:=0
var start:=Vector3.ZERO
var mark:=Vector3.ZERO
var anchor:=Vector3.ZERO
var position:=Vector3.ZERO
var velocity:=Vector3.ZERO
var flight:=0.
var elapsed:=0.
var distance:=0.
var range_start:=0.
var paid:=0.
var depth:=0.
var bottom:=0.
var speed:=0.
var turns:=0.
var pending:=0.
var tension:=0.
var fatigue:=1.
var fish_id:=0
var fish_weight:=0.
var lateral:=0.
var interest:=0.
var trigger:=0.
var jerk:=0.
var slack:=0.
var overload:=0.
var phase:=0.
var pause:=0.
var cadence:=0.
var persistence:=true
var journal:Array=[]
var total:=0
var best:=0.
var shoreline:Callable
var last_cast:=0.
var last_pull:=0.
var play_time:=0.
var hour:=-1.
var strike_time:=1.
var pressure:=0.
var memory:=[]
var casts:=0
var bites:=0
var missed:=0

func reset_session() -> void:
	reset()
	memory.clear()
	casts=0
	bites=0
	missed=0
	play_time=0.

func sample_bite() -> float:
	# Survival probability exp(-integrated hazard), including empty retrieves.
	return -log(maxf(.000001,1.-rng.randf()))

func pressure_at(p:Vector3) -> float:
	var crowd:=0.
	for e in memory:
		crowd+=exp(-p.distance_squared_to(e[0])/38.-(play_time-float(e[1]))/90.)
	return 1./(1.+crowd*.56)


func _init() -> void:
	rng.randomize()

func limit() -> float:
	var r:Dictionary=C.RODS[rod]
	var l:Dictionary=C.LURES[lure]
	return clampf((10.+sqrt(l.mass)*10.)*r.length/2.13*(1.-weather*.045)*(.91 if l.kind==4 else 1.),12.,47.)

func coast(x:float) -> float:
	return shoreline.call(x) if shoreline.is_valid() else 0.

func depth_at(p:Vector3) -> float:
	var d:=maxf(0.,coast(p.x)-p.z)
	var mound:=sin(p.x*.31+p.z*.08+location)*.31+sin(p.z*.55)*.17
	return maxf(.18,minf(1.,d*.12)*(.6+float(C.LOCATIONS[location].depth)*smoothstep(3.,35.,d)+mound))

func cast(tip:Vector3,aim:Vector3,edge:Vector3) -> bool:
	if state!=State.READY:return false
	var load:float=C.LURES[lure].mass
	if load>C.RODS[rod].test or load<C.RODS[rod].low:
		notice.emit("Вес приманки вне теста. Замени её в снастях.")
		return false
	if aim.z>coast(aim.x)-.24 or aim.distance_to(edge)<2. or aim.distance_to(edge)>limit()+.01:
		notice.emit("Выбери другую точку на воде.")
		return false
	anchor=edge
	mark=aim
	start=tip
	position=tip
	range_start=aim.distance_to(edge)
	distance=range_start
	last_cast=range_start
	elapsed=0.
	paid=0.
	depth=0.
	bottom=depth_at(mark)
	pending=0.
	lateral=0.
	trigger=sample_bite()
	pressure=pressure_at(mark)
	memory.push_back([mark,play_time])
	if memory.size()>12:memory.pop_front()
	casts+=1
	interest=0.
	speed=0.
	jerk=0.
	tension=0.
	cadence=0.
	pause=0.
	state=State.SWING
	return true

func launch(tip:Vector3) -> void:
	start=tip
	flight=clampf(sqrt(range_start*.115),.56,2.4)
	velocity=(mark-start)/flight+Vector3.UP*4.905*flight
	elapsed=0.
	state=State.FLIGHT

func active() -> bool:
	return state in [State.RETRIEVE,State.BITE,State.FIGHT]

# Only measured, unwrapped angular travel supplies line. No held-button path.
func wind(radians:float) -> void:
	if not active() or radians<=0.:return
	var n:=radians/TAU*gain
	turns+=n
	pending+=n*float(C.REELS[reel].pick)


func twitch() -> void:
	if state==State.RETRIEVE:
		jerk=1.
		depth=maxf(0.,depth-.32)
	elif state==State.FIGHT:jerk=.7

func miss() -> void:
	missed+=1
	state=State.RETRIEVE
	elapsed=0.
	interest=0.
	trigger=sample_bite()+.06
	pressure*=.28
	notice.emit("Рыба выплюнула приманку. Продолжай проводку.")

func hook() -> void:
	if state!=State.BITE or elapsed>strike_time:return
	state=State.FIGHT
	elapsed=0.
	tension=.32
	fatigue=1.
	slack=0.
	overload=0.
	phase=rng.randf_range(0.,TAU)
	jerk=1.
	notice.emit("На крючке! На рывках сбавляй темп.")

func choose_fish() -> void:
	var pool:Array=C.LOCATIONS[location].species
	var scores:=[]
	var sum:=0.
	for id in pool:
		var w:=3. if id in C.LURES[lure].fish else .34
		if id==2:w*=1.8 if bottom-depth<.6 else .24
		if id in [3,5]:w*=1.6 if depth<.8 else .5
		if id==1:w*=1.6 if distance<10. else .9
		sum+=w
		scores.append(w)
	var x:=rng.randf()*sum
	for i in range(pool.size()):
		x-=scores[i]
		if x<=0.:
			fish_id=pool[i]
			break
	var f:Dictionary=C.FISH[fish_id]
	fish_weight=lerpf(f.min,f.max,pow(rng.randf(),2.1))
	state=State.BITE
	bites+=1
	strike_time=rng.randf_range(.85,1.42)*(.91 if fish_id in [2,5] else 1.08)
	elapsed=0.
	bite.emit()
	notice.emit("Удар! Смахни вверх или нажми «Подсечь».")

func reset() -> void:
	state=State.READY
	distance=0.
	elapsed=0.
	pending=0.
	speed=0.
	tension=0.
	jerk=0.
	depth=0.
	paid=0.

func tick(dt:float) -> void:
	var remain:=minf(dt,.25)
	while remain>.000001:
		var piece:=minf(remain,1./60.)
		step(piece)
		remain-=piece

func step(dt:float) -> void:
	elapsed+=dt
	play_time+=dt
	if state==State.FLIGHT:
		var t:=minf(elapsed,flight)
		position=start+velocity*t+Vector3.DOWN*4.905*t*t
		position.x+=sin(PI*t/flight)*weather*.21
		paid=start.distance_to(position)
		if elapsed>=flight:
			position=mark
			paid=range_start
			state=State.RETRIEVE
			elapsed=0.
			splash.emit(mark)
			notice.emit("Веди пальцем по кругу. Остановись для паузы.")
		return
	if not active():return
	var pull:=minf(pending,dt*7.)
	pending-=pull
	last_pull=pull
	speed=lerpf(speed,pull/dt,1.-exp(-dt*12.))
	jerk*=exp(-dt*5.)
	var current:float=C.LOCATIONS[location].current
	var l:Dictionary=C.LURES[lure]
	bottom=depth_at(position)
	if state==State.FIGHT:
		var force:float=C.FISH[fish_id].strength*sqrt(fish_weight)*fatigue
		var rush:=pow(maxf(0.,sin(elapsed*2.35+phase)),3.)
		var resistance:=force*(.17+.59*rush)+current*.07
		var clutch:=.16+drag*.86
		var slip:=maxf(0.,resistance-clutch)
		var strain:=minf(.11+resistance+speed*(.064+.073*drag)+jerk*.16,clutch+.08+jerk*.08)
		tension=lerpf(tension,strain,1.-exp(-dt*7.))
		fatigue=maxf(.075,fatigue-dt*(.014+.021*speed+.017*rush))
		overload=maxf(0.,overload+dt*(1. if tension>.94+(1.-float(C.RODS[rod].flex))*.15 else -1.65))
		slack=maxf(0.,slack+dt*(1. if speed<.08 and tension<.26 else -2.))
		if overload>.72 or slack>5.:
			var reason:="Обрыв на рывке. Ослабь фрикцион." if overload>.72 else "Рыба сошла на слабине."
			reset()
			notice.emit(reason)
			return
		distance=minf(range_start+10.,distance+dt*(slip*2.1+force*rush*.28)-pull*clampf(.62+drag*.7-resistance*.28-slip*1.4,0.,1.))
		depth=lerpf(depth,minf(bottom*.8,distance*.15)*(.53+.45*rush),dt*2.5)
		lateral=lerpf(lateral,sin(elapsed*1.6+phase)*minf(distance*.31,2.6)*fatigue,dt*2.)
		if distance<1.35 and tension<.89:
			state=State.LANDED
			total+=1
			best=maxf(best,fish_weight)
			journal.push_front({"fish":fish_id,"kg":fish_weight,"lake":location,"lure":lure,"cast":last_cast})
			if journal.size()>100:journal.pop_back()
			landed.emit()
			return
		distance=maxf(distance,1.15)
	else:
		distance=maxf(0.,distance-pull)
		if distance<.62:
			reset()
			notice.emit("Приманка у берега. Выбери точку следующего заброса.")
			return
		lateral=clampf(lateral+dt*(current*.19-lateral*speed*.24),-distance*.22,distance*.22)
		if speed<.14:
			pause+=dt
			depth+=float(l.sink)*dt
		else:
			if pause>.28:cadence=1.
			pause=0.
			var level:float=minf(bottom,l.level)
			if l.kind==1:depth+=dt*(l.sink-speed*.81)
			else:depth=lerpf(depth,level*clampf(1.35-speed*.32,.24,1.1),dt*1.6)
		depth=clampf(depth,0.,bottom)
		cadence*=exp(-dt*1.2)
		if state==State.BITE:
			tension=.53+.18*sin(elapsed*16.)
			if elapsed>=strike_time:miss()
		else:
			tension=clampf(.04+speed*.092+current*.07+jerk*.15,0.,.86)
			var rhythm:=exp(-absf(speed-float(l.speed))*.63)
			var technique:float=[rhythm,cadence+float(bottom-depth<.52)*.5,jerk+cadence*.65,rhythm,jerk*1.6,cadence][l.kind]
			var ledge:=absf(bottom-depth_at(position+Vector3.FORWARD*2.))
			var cover:=.82+minf(.52,ledge)+(.22 if bottom-depth<.36 else 0.)
			var daylight:float=C.HOURS[location] if hour<0. else hour
			var feeding:=1.19 if daylight<9. or daylight>17. else .83
			var fit:=0.
			for id in C.LOCATIONS[location].species:
				if id in l.fish:fit+=1.
			fit=.55+.88*fit/C.LOCATIONS[location].species.size()
			var quality:=.12+rhythm*.36+clampf(technique,0.,1.3)*.52
			var travel:=pull+dt*jerk*.55
			interest+=travel*.023*quality*cover*pressure*feeding*fit*(1.+weather*.04)
			if travel>0. and interest>=trigger and distance>1.8:choose_fish()
	var axis:=(mark-anchor).normalized()
	position=anchor+axis*distance+Vector3(-axis.z,0,axis.x)*lateral
	position.z=minf(position.z,coast(position.x)-.15)
	position.y=.032-depth
	paid=sqrt(distance*distance+depth*depth+lateral*lateral)

func save() -> void:
	if not persistence:return
	var f:=FileAccess.open("user://spin.json",FileAccess.WRITE)
	if f:f.store_string(JSON.stringify({"total":total,"best":best,"journal":journal,"rod":rod,"reel":reel,"lure":lure,"gain":gain,"drag":drag}))

func restore() -> void:
	if not persistence:return
	if not FileAccess.file_exists("user://spin.json"):return
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string("user://spin.json"))
	if not d is Dictionary:return
	rod=clampi(int(d.get("rod",0)),0,C.RODS.size()-1)
	reel=clampi(int(d.get("reel",0)),0,C.REELS.size()-1)
	lure=clampi(int(d.get("lure",0)),0,C.LURES.size()-1)
	gain=clampf(float(d.get("gain",2.5)),1.,4.)
	drag=clampf(float(d.get("drag",.48)),.1,.95)
	total=int(d.get("total",0))
	best=float(d.get("best",0))
	if d.get("journal") is Array:journal=d.journal
