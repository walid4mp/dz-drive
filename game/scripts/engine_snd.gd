class_name EngineSnd extends Node
# Engine voice: three loops (low, mid, high rpm) crossfaded by engine speed, with gears, limiter, shifts, pops and turbo valve
const T := {"ev":[350,15500,1,3000,7000,13500],"truck":[560,2050,12,560,1150,1900],"bus":[600,2350,8,600,1300,2200],"van":[800,4300,6,800,1900,3600],"i4":[850,6300,5,900,2400,5000],"turbo":[900,6600,6,950,2600,5400],"diesel":[780,4300,6,800,1900,3600],"v6":[780,6600,7,800,2500,5400],"v8":[800,6900,7,800,2400,5600],"v10":[1050,8800,7,1100,3800,8000],"m4":[1400,13500,6,1500,5000,11000],"m2":[1200,8300,6,1200,3400,7000],"m1":[1500,9000,5,1500,4000,8000],"sc":[1700,8200,1,1700,4200,7500],"i3":[900,6200,6,900,2400,5000],"i6":[800,7200,8,850,2700,5800],"f6":[850,7500,8,950,3200,6800],"bx":[1050,8500,6,1100,3300,6600]}
var ps := []; var ty := "i4"; var vm := 50.0; var rpm := 900.0; var gear := 1; var cut := 0.0; var pop := 0.0; var lt := 0.0; var ep := 1.0; var man := false # ep: pitch of this model, man: the rider changes gear
static func loop(n: String) -> AudioStreamWAV:
	var s: AudioStreamWAV = load("res://snd/%s.wav"%n).duplicate(); s.loop_mode = AudioStreamWAV.LOOP_FORWARD; s.loop_begin = 0; s.loop_end = s.data.size()/2; return s
func _ready() -> void:
	for k in 3: var p := AudioStreamPlayer.new(); p.volume_db = -80; add_child(p); ps.append(p)
func setup(t: String, kmh: float, pitch := 1.0) -> void:
	ep = pitch; vm = kmh/3.6; if t == ty and ps[0].stream: return
	ty = t; gear = 1; rpm = T[t][0]
	for k in 3: ps[k].stream = loop("e_%s_%d"%[t,k]); ps[k].play()
func mute() -> void: for p in ps: p.volume_db = -80
func top(g: int) -> float: return vm*1.02*pow(float(g)/T[ty][2],0.78)
func update(dt: float, vf: float, thr: float, grounded: bool) -> void:
	var c: Array = T[ty]; var idle: float = c[0]; var red: float = c[1]; var v := absf(vf); cut = maxf(0,cut-dt); pop -= dt; var tg: float
	if ty == "sc": tg = lerpf(idle,red*0.93,clampf(maxf(thr*0.55*minf(1,v/3+0.4),v/vm),0,1))
	else:
		if vf < -0.3: gear = 1
		var r := red*v/top(gear)
		if cut <= 0 and grounded and not man:
			if gear < c[2] and r > red*lerpf(0.52,0.94,clampf(thr*1.3-0.2,0,1)):
				gear += 1; cut = 0.17; G.snd("shift",0.25,1.0); if thr > 0.8 and v > 14: _burst()
			elif gear > 1 and red*v/top(gear-1) < red*lerpf(0.40,0.70,thr): gear -= 1; cut = 0.10
		r = red*v/top(gear); tg = maxf(r,idle+thr*(red*0.30 if v < 6 else 0.0)); if not grounded: tg += thr*red*0.2
		if tg > red: tg = red*(0.955+0.045*float(int(Time.get_ticks_msec()/45)%2))
	if lt > 0.6 and thr < 0.2 and rpm > red*0.62: _burst()
	lt = thr if thr > lt else move_toward(lt,thr,dt*8); rpm = lerpf(rpm,tg*(0.88 if cut > 0 else 1.0),1-exp(-(16.0 if tg > rpm else 9.0)*dt))
	var x := 0.0; if rpm > c[3]: x = log(rpm/c[3])/log(float(c[4])/c[3]) if rpm < c[4] else 1.0+log(rpm/c[4])/log(float(c[5])/c[4])
	x = clampf(x,0,2); var load := thr*(0.35 if cut > 0 else 1.0); var vol: float = G.s.sfx*(0.20+0.34*load)*(0.62+0.38*rpm/red)
	for k in 3: var w := cos(clampf(absf(x-k),0,1)*PI*0.5); ps[k].pitch_scale = clampf(rpm/c[3+k]*ep,0.3,3.0); ps[k].volume_db = linear_to_db(maxf(0.0001,vol*w))
func _burst() -> void:
	if pop > 0: return
	pop = 0.5; if ty == "turbo": G.snd("bov",0.35,randf_range(0.95,1.1))
	if ty in ["turbo","v8","v10","m4","m1","i6","f6"]: G.snd("pop",0.42,randf_range(0.85,1.15))

func shift(d: int) -> bool: # manual box: refuses a gear that would over-rev the engine
	var n := clampi(gear+d,1,int(T[ty][2])); if n == gear or ty in ["sc","ev"]: return false
	return true
func set_gear(d: int, v: float) -> bool:
	if not shift(d) or d < 0 and absf(v) > top(gear+d)*1.05: return false
	gear += d; cut = 0.12; G.snd("shift",0.3,1.0); return true
func pull(v: float) -> float: # share of full power in this gear: weak below the torque band, nothing past the limiter
	if not man or ty in ["sc","ev"]: return 1.0
	var r := absf(v)/top(gear); return 0.0 if r >= 1.0 else clampf(0.35+r*1.7,0.35,1.05)*lerpf(1.0,0.75,float(gear-1)/maxf(1,T[ty][2]-1)) if r < 0.45 or gear > 1 else 1.05
