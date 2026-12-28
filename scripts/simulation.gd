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
var sample_gap:=0.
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
const Geo=preload("res://scripts/geography.gd")
var payout:=0.
var slipped:=0.
var peak:=0.
var spool_empty:=false
var burst:=0.
var shake:=0.
var swim_yaw:=0.
var brace:=0.
var brace_timer:=0.
var braced:=false
var counters:=0
var runs:=0
var last_dash:=false
var surge:=1.
var record:=false
var from_pier:=false
var trophies:={}
var next_run:=0.
var running:=0.
var direction:=1.
var opposing:Callable
var last_peg:=1
var last_lake:=0
var medals:=[]
var earned:=false
var max_bend:=0.
var pump:=0.
var recovery:=0.

func fits(idx:int) -> bool:
	var grams:float=C.LURES[idx].mass
	return grams>=C.RODS[rod].low and grams<=C.RODS[rod].test

func nano() -> float:
	return clampf((5.-float(C.RODS[rod].test))/3.5,0.,1.)

func kit(id:int) -> void:
	rod=C.QUESTS[id][3]
	lure=C.QUESTS[id][4]

func award() -> void:
	var quest:Array=C.QUESTS[location]
	earned=not medals.has(location) and fish_id==quest[0] and lure==quest[4]
	if earned:medals.append(location)


func lean(side:float) -> void:
	if state!=State.FIGHT or is_zero_approx(side):return
	brace=signf(side)
	brace_timer=1.25

func record_catch() -> void:
	var key:=str(fish_id)
	record=not trophies.has(key) or float(trophies[key].kg)<fish_weight
	if record:trophies[key]=journal[0].duplicate()

func rod_bend() -> float:
	var flex:float=C.RODS[rod].flex
	# Angles are in radians. A fast retrieve alone cannot load the whole blank.
	if state==State.RETRIEVE:
		return .014+flex*(.006*minf(speed,5.)+.047*jerk)
	if state==State.BITE:return .06+flex*(.08+.055*sin(elapsed*16.))
	if state!=State.FIGHT:return .014
	var bulk:=smoothstep(.15,1.8,fish_weight)
	var load:=clampf(tension,0.,1.)
	var curve:=load*(.37+.53*bulk+.2*nano())+.12*sqrt(load)
	curve+=nano()*.108*sqrt(load)+burst*fatigue*(.033+.042*bulk)+shake*.022
	return clampf(.018+flex*curve,.018,.89+.34*nano())

func current_at(p:Vector3) -> float:
	return Geo.flow(location,p.x,coast(p.x)-p.z)

func payout_turns() -> float:
	return slipped*float(C.REELS[reel].ratio)/float(C.REELS[reel].pick)


func reset_session() -> void:
	reset()
	memory.clear()
	casts=0
	bites=0
	missed=0
	play_time=0.

func sample_bite() -> float:
	# One opportunity per cast. Feeding conditions shift its position along the retrieve.
	return rng.randf_range(.19,.83)

func pressure_at(p:Vector3) -> float:
	var crowd:=0.
	for e in memory:
		crowd+=exp(-p.distance_squared_to(e[0])/38.-(play_time-float(e[1]))/90.)
	return .29+.71/(1.+crowd*.41)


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
	if opposing.is_valid():d=minf(d,maxf(0.,p.z-opposing.call(p.x)))
	return Geo.depth(location,p.x,d)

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
	if state==State.BITE or not active() or radians<=0.:return
	var n:=radians/TAU*gain
	turns+=n
	pending+=n*float(C.REELS[reel].pick)


func twitch() -> void:
	if state==State.RETRIEVE:
		jerk=1.
		depth=maxf(0.,depth-.32)
	elif state==State.FIGHT and recovery<=0.:
		# A lift only gains line when the handle is moving. Mistiming it loads the leader.
		recovery=1.65
		pump=.67
		jerk=.92

func miss() -> void:
	missed+=1
	state=State.RETRIEVE
	elapsed=0.
	interest=0.
	trigger=INF
	pressure*=.28
	notice.emit("Рыба выплюнула приманку. Продолжай проводку.")

func hook() -> void:
	if state!=State.BITE or elapsed>strike_time:return
	state=State.FIGHT
	sample_gap=0.
	speed=0.
	elapsed=0.
	payout=0.
	slipped=0.
	peak=0.
	max_bend=0.
	recovery=0.
	pump=0.
	earned=false
	shake=0.
	brace=0.
	brace_timer=0.
	braced=false
	counters=0
	runs=0
	last_dash=false
	surge=1.
	swim_yaw=0.
	burst=0.
	next_run=rng.randf_range(.33,.9)
	running=0.
	direction=1. if rng.randf()>.5 else -1.
	tension=.32
	fatigue=1.
	slack=0.
	overload=0.
	phase=rng.randf_range(0.,TAU)
	jerk=1.
	notice.emit("Справа веди удилище, слева крути катушку.")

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
	# Same lure-dependent species and strike window. Large fish hold in cover.
	var covered:=location==Geo.UZ and (absf(position.x-Geo.BRIDGE_X)<15. or position.z-Geo.opposite(location,position.x)<2.6)
	if location==Geo.UZ and rng.randf() < (.86 if covered else .71):
		var lower:float=[1.,1.28,1.15,1.,1.05,1.2][fish_id]
		fish_weight=lerpf(lower,f.max,pow(rng.randf(),1.72 if fish_id==1 else 1.16))
	else:
		fish_weight=lerpf(f.min,f.max,pow(rng.randf(),2.1))
	state=State.BITE
	pending=0.
	bites+=1
	strike_time=rng.randf_range(.85,1.42)*(.91 if fish_id in [2,5] else 1.08)
	elapsed=0.
	bite.emit()
	notice.emit("Удар! Смахни вверх или нажми «Подсечь».")

func reset() -> void:
	next_run=0.
	sample_gap=0.
	last_dash=false
	pump=0.
	recovery=0.
	overload=0.
	slack=0.
	payout=0.
	spool_empty=false
	burst=0.
	running=0.
	slipped=0.
	state=State.READY
	brace=0.
	braced=false
	shake=0.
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
	if remain<=0.:return
	# Consume the sampled angle in this tick. Never replay a fast flick after release.
	var rate:=pending/remain
	pending=0.
	while remain>.000001:
		var piece:=minf(remain,1./60.)
		step(piece,rate*piece)
		remain-=piece

func step(dt:float,pull:float) -> void:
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
	if state==State.BITE:pull=0.
	if state==State.RETRIEVE and trigger<=1.:
		pull=minf(pull,maxf(0.,distance-1.55))
	last_pull=pull
	speed=lerpf(speed,minf(11.,pull/dt),1.-exp(-dt*24.))
	jerk*=exp(-dt*5.)
	var current:=current_at(position)
	var l:Dictionary=C.LURES[lure]
	bottom=depth_at(position)
	if state==State.FIGHT:
		# Runs have species-specific duration. The clutch lets the spool turn even with a stationary handle.
		var mass:=sqrt(fish_weight)
		var strength:float=C.FISH[fish_id].strength*mass
		# Separate head shakes from sustained pulling power. Only a sizeable
		# fish on a fine blank has enough leverage for a prolonged run.
		var big:=smoothstep(.52,1.,fish_weight)
		var power:=nano()
		var challenge:=power*big*clampf(mass,0.,1.35)
		strength*=lerpf(.29+.085*power,.69+.31*power,big)
		next_run-=dt
		running=maxf(0.,running-dt)
		# A last escape at the bank. Fish with some weight keep a short
		# reserve for a single attempt even when their first runs are over.
		if not last_dash and distance<3.65 and fish_weight>=.92:
			last_dash=true
			running=.8+mass*.39
			next_run=running+1.5
			direction*=-1.
			surge=1.19
			runs+=1
		elif next_run<=0. and fatigue>.16:
			runs+=1
			surge=rng.randf_range(.85,1.14)
			direction*=-1.
			running=lerpf(.43,1.,big)*rng.randf_range(.54,1.24)*float([.63,1.34,.88,.92,.78,1.4][fish_id])
			next_run=running+rng.randf_range(1.05,2.38)+(1.-fatigue)*1.6
		burst=lerpf(burst,1. if running>0. else 0.,1.-exp(-dt*(9. if running>0. else 4.)))
		brace_timer=maxf(0.,brace_timer-dt)
		if brace_timer==0.:brace=0.
		var counter:=brace*direction<0. and running>0.
		if counter and not braced:counters+=1
		braced=counter
		var cycle:float=[15.8,8.6,11.3,12.7,10.6,9.3][fish_id]
		shake=(sin(phase+elapsed*cycle)+.35*sin(phase*.8+elapsed*cycle*1.76))*(.21+burst*.69)*fatigue
		var headshake:=shake*.085+sin(elapsed*3.1+phase)*.041
		var reserve_energy:=maxf(.49 if last_dash and running>0. else .11,fatigue)
		var force:=strength*reserve_energy*(.31+burst*.64*surge+headshake)+current*.073
		force*=1.24
		if braced:force*=.79
		elif brace!=0. and running>0.:force*=1.09
		var clutch:=.075+drag*.96
		var pull_load:=minf(speed,6.)*(.018+mass*.024)*(.63+.37*big)
		var strain:=minf(.045+force+pull_load+jerk*.16,clutch+.035+jerk*.075)
		tension=lerpf(tension,strain,1.-exp(-dt*9.5))
		max_bend=maxf(max_bend,rod_bend())
		peak=maxf(tension,peak)
		var slipping:=maxf(0.,force-clutch)
		var stall:=smoothstep(.76*clutch,1.12*clutch,force)
		var intake:=pull*(1.-stall)*clampf(1.-force*.54,.34,1.)
		# Slipping drag limits effective line recovery even at high handle speed.
		recovery=maxf(0.,recovery-dt)
		pump=maxf(0.,pump-dt)
		var reserve:=(challenge+(.055+.21*big)*(1.-power)*mass+.09*power*(1.-big)*mass)*fatigue*float(C.FISH[fish_id].strength)
		# Android may deliver one drag for several physics frames. Count that
		# short sampling interval only on input, never as future winding.
		sample_gap=minf(.08334,sample_gap+dt)
		intake=minf(intake,sample_gap*3.2/(1.+18.*reserve*reserve))
		if pull>0. or slipping>0.:sample_gap=0.
		if braced:intake=minf(pull,intake+.16*pull)
		if pump>0.:
			if burst<.3 and tension<.78:
				intake=minf(pull,intake+.42*pull*(pump/.67))
			elif burst>.6:
				tension=minf(1.16,tension+.28*dt)
		# Counter-steering cannot recover line faster than the reel turns or
		# magically wind through a slipping clutch.
		if slipping>0.:intake=0.
		var outflow:=minf(dt*(1.45+power),slipping*dt*lerpf(1.6,3.4,big)/(1.+power*1.65))
		var capacity:=minf(78.,range_start+39.)
		var old:=distance
		distance=minf(capacity,distance+outflow-intake)
		payout=maxf(0.,distance-old)/dt
		slipped+=payout*dt
		spool_empty=distance>=capacity-.001 and slipping>.1
		if spool_empty:tension=maxf(tension,1.06)
		var exertion:=(.015+minf(2.4,speed)*.011+burst*.035+tension*.022)/(.83+mass*.38)
		exertion/=1.+(challenge*3.19+mass*.48*big*(1.-power))*float(C.FISH[fish_id].strength)
		exertion*=lerpf(2.,1.,big)
		if braced:exertion*=1.51
		if speed<.08 and payout<.04:exertion*=.28
		if speed<.08 and tension<.18 and running<=0.:exertion=-.015
		fatigue=clampf(fatigue-dt*exertion,.065,1.)
		overload=maxf(0.,overload+dt*(1. if tension>.94+(1.-float(C.RODS[rod].flex))*.15 else -1.65))
		slack=maxf(0.,slack+dt*(1. if speed<.08 and tension<.26 and payout<.04 else -2.))
		if overload>.72 or slack>5.:
			var reason:="Обрыв на рывке. Ослабь фрикцион." if overload>.72 else "Рыба сошла на слабине."
			if spool_empty:reason="Кончился запас шнура. Раньше затягивай фрикцион."
			reset()
			notice.emit(reason)
			return
		var dive:float=[.4,.51,.86,.27,.39,.19][fish_id]
		depth=lerpf(depth,minf(bottom*.92,distance*.15)*(dive+.12*burst),dt*2.5)
		var reach:float=[.81,1.1,.64,.91,.77,1.32][fish_id]
		var turn:=direction*(.27+burst*.87)*minf(distance*.46,2.7+mass*1.84)*reserve_energy*reach
		turn*=lerpf(.32,1.,big)
		if braced:turn*=.4
		var cross_stream:=current*minf(1.,distance*.13)
		lateral=move_toward(lateral,turn+cross_stream+sin(elapsed*1.83+phase)*.29*fatigue,dt*(.69+burst*2.6)*reach)
		if distance<1.35 and tension<.89:
			state=State.LANDED
			total+=1
			best=maxf(best,fish_weight)
			award()
			journal.push_front({"pier":from_pier,"runs":runs,"counters":counters,"rod":rod,"bend":max_bend,"fish":fish_id,"kg":fish_weight,"lake":location,"lure":lure,"cast":last_cast,"spot":last_peg,"paid_out":slipped,"time":elapsed,"peak":peak})
			record_catch()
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
			var activity:=quality*cover*pressure*feeding*fit*(1.+weather*.04)
			interest+=(pull+travel*minf(1.3,activity)*.56)/maxf(.42,range_start-1.55)
			if travel>0. and (interest>=trigger or (trigger<=1. and distance<=1.551)):choose_fish()
	var axis:=(mark-anchor).normalized()
	var prior:=position
	position=anchor+axis*distance+Vector3(-axis.z,0,axis.x)*lateral
	position.z=minf(position.z,coast(position.x)-.15)
	if opposing.is_valid():position.z=maxf(position.z,opposing.call(position.x)+.25)
	position.y=.032-depth
	var delta:=position-prior
	if state==State.FIGHT and delta.length_squared()>.000001:
		swim_yaw=lerp_angle(swim_yaw,atan2(-delta.z,delta.x),1.-exp(-dt*5.))
	paid=position.distance_to(anchor)

func save() -> void:
	if not persistence:return
	var f:=FileAccess.open("user://spin.json",FileAccess.WRITE)
	if f:f.store_string(JSON.stringify({"trophies":trophies,"medals":medals,"last_lake":last_lake,"last_peg":last_peg,"total":total,"best":best,"journal":journal,"rod":rod,"reel":reel,"lure":lure,"gain":gain,"drag":drag}))

func restore() -> void:
	if not persistence:return
	if not FileAccess.file_exists("user://spin.json"):return
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string("user://spin.json"))
	if not d is Dictionary:return
	last_peg=clampi(int(d.get("last_peg",1)),0,Geo.PEG_X.size()-1)
	last_lake=clampi(int(d.get("last_lake",0)),0,C.LOCATIONS.size()-1)
	rod=clampi(int(d.get("rod",0)),0,C.RODS.size()-1)
	reel=clampi(int(d.get("reel",0)),0,C.REELS.size()-1)
	lure=clampi(int(d.get("lure",0)),0,C.LURES.size()-1)
	gain=clampf(float(d.get("gain",2.5)),1.,4.)
	drag=clampf(float(d.get("drag",.48)),.1,.95)
	total=int(d.get("total",0))
	best=float(d.get("best",0))
	medals.clear()
	if d.get("medals") is Array:
		for id in d.medals:
			if id is float or id is int:
				if int(id)>=0 and int(id)<C.QUESTS.size() and not medals.has(int(id)):medals.append(int(id))
	if d.get("journal") is Array:journal=d.journal
	trophies.clear()
	var known:Array=journal.duplicate()
	if d.get("trophies") is Dictionary:known.append_array(d.trophies.values())
	for entry in known:
		if not entry is Dictionary or not entry.has_all(["fish","kg","lake","lure"]):continue
		var key:=str(int(entry.fish))
		if not trophies.has(key) or float(trophies[key].kg)<float(entry.kg):trophies[key]=entry
