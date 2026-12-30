class_name Timetable extends RefCounted
# Departures of the bus stations. Times are those of the real clock, so everybody in a room reads the same board.
const HEAD := {"urb":3,"shift":5,"int":6,"tour":10,"vip":10} # minutes between two departures; doubled from 23:00 to 05:00
static func now() -> float: return Time.get_unix_time_from_system()
static func hm(u: float) -> String: var d := Time.get_datetime_dict_from_unix_time(int(u)+int(Time.get_time_zone_from_system().bias)*60); return "%02d:%02d"%[d.hour,d.minute]
static func number(k: String, a: String, b: String) -> String: var h: int = absi(hash(a+">"+b+k))%89+10; return ({"urb":"","shift":"N","int":"W","tour":"T","vip":"V"}.get(k,"") as String)+str(h)
static func next(c: Dictionary, n: int, from := 0.0) -> Array: # the next n departures
	var u := (from if from > 0.0 else now()); var H: int = int(HEAD.get(c.k,6))*60; var o := absi(hash(str(c.from.id)+str(c.no)))%(H/60)*60; var out := []; var t := (floorf((u-o)/H)+1.0)*H+o; var g := 0
	while out.size() < n and g < 60:
		var h: int = Time.get_datetime_dict_from_unix_time(int(t)+int(Time.get_time_zone_from_system().bias)*60).hour; if (h >= 23 or h < 5) and int((t-o)/H)%2 == 1: t += H; g += 1; continue
		out.append(t); t += H; g += 1
	return out
static func total(c: Dictionary) -> float: # planned running time in seconds
	var far := Claims.far(c.from,c.to); var n: int = c.stops.size(); if not far: return float(c.km)*1000.0/9.0+40.0*(n+1)
	return float(c.km)*1000.0/160.0+40.0*(n+1)+(660.0 if c.from.w != "dz" else 0.0)+(660.0 if c.to.w != "dz" else 0.0)
static func at(c: Dictionary, i: int) -> float: # seconds after the departure at which stop i is due
	var T := total(c); if i >= c.stops.size(): return T
	var q: Dictionary = c.stops[i]; return T*float(q.f) if q.has("f") else T*float(i+1)/(c.stops.size()+1)
static func delay(j: Dictionary) -> float: # seconds late (+) or early (-) against the plan of the next stop, now
	return float(j.get("off",0.0))+float(j.el)-at(j,int(j.i))
static func board(L: Array, n: int) -> Array: # [[time, line, platform]] sorted by time
	var out := []; for i in L.size(): for t in next(L[i],3): out.append([t,L[i],i%6+1])
	out.sort_custom(func(a,b): return a[0] < b[0]); return out.slice(0,n)
