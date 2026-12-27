extends Node
# Original procedural SFX, no recordings or music.
var ambient: AudioStreamPlayer
var effects: AudioStreamPlayer
var reel: AudioStreamPlayer
var sound_enabled := true
var rng := RandomNumberGenerator.new()
var samples := {}

func _ready() -> void:
	rng.seed=2026
	ambient=AudioStreamPlayer.new()
	ambient.volume_db=-20
	add_child(ambient)
	effects=AudioStreamPlayer.new()
	effects.volume_db=-10
	add_child(effects)
	reel=AudioStreamPlayer.new()
	reel.volume_db=-20
	add_child(reel)
	samples["amb"]=generate(6.0,0,true)
	samples["splash"]=generate(0.72,1,false)
	samples["bite"]=generate(0.19,2,false)
	samples["reel"]=generate(1.0,3,true)
	samples["drag"]=generate(1.0,5,true)
	samples["cast"]=generate(0.45,4,false)
	ambient.stream=samples.amb
	ambient.play()
	reel.stream=samples.reel

func generate(duration:float,kind:int,loop:bool) -> AudioStreamWAV:
	var rate := 22050
	var frames := int(duration*rate)
	var bytes := PackedByteArray()
	bytes.resize(frames*2)
	var low := 0.0
	var fast := 0.0
	for i in range(frames):
		var t:=float(i)/rate
		var n:=rng.randf_range(-1,1)
		low=lerpf(low,n,0.025)
		fast=lerpf(fast,n,0.23)
		var s:=0.0
		match kind:
			0: s=low*(1.4+sin(t*TAU/3.0)*0.45)+fast*(0.20+0.14*sin(t*TAU*1.5))
			1: s=(fast*1.1+low*1.5)*exp(-t*6.8)+sin(t*TAU*73)*exp(-t*13)*0.11
			2: s=(sin(t*TAU*950)*0.26+fast*0.32)*exp(-t*30)
			3: s=(fast*0.55+sin(t*TAU*32)*0.09)*pow(maxf(sin(t*TAU*12),0),3)
			4: s=fast*sin(t/duration*PI)*0.62
			5:
				var age:=fmod(t,.04)
				s=(sin(age*TAU*2900.)*.83+fast*.4)*exp(-age*355.)
		if loop:
			var fade:=minf(1.0,minf(float(i),float(frames-1-i))/200.0)
			s*=fade
		bytes.encode_s16(i*2,int(clampf(s,-1,1)*28000))
	var wav:=AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=rate
	wav.data=bytes
	if loop:
		wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
		wav.loop_end=frames
	return wav

func play_fx(key:String) -> void:
	if sound_enabled and samples.has(key):
		effects.stream=samples[key]
		effects.play()
func set_reeling(active:bool,payout:=0.) -> void:
	var slipping:=payout>.04
	var next:AudioStream=samples.drag if slipping else samples.reel
	if reel.stream!=next:reel.stream=next
	reel.pitch_scale=clampf(.62+payout*.76,.65,2.45) if slipping else 1.
	reel.volume_db=-12. if slipping else -20.
	active=active or slipping
	if active and sound_enabled and not reel.playing: reel.play()
	elif not active or not sound_enabled: reel.stop()
func toggle() -> void:
	sound_enabled=not sound_enabled
	if sound_enabled: ambient.play()
	else:
		ambient.stop()
		effects.stop()
		reel.stop()

func _exit_tree() -> void:
	for player in [ambient,effects,reel]:
		if is_instance_valid(player):
			player.stop()
			player.stream=null
	samples.clear()
