class_name Dialect
# Spoken Algerian lines per city. Written drafts: every line must be checked by native speakers (see docs/DIALECTS.md)
static var D := {}; static var last := {}
static func pick(city: String, key: String) -> String:
	if D.is_empty(): D = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialects.json"))
	var a: Array = []; for c in [city,city,"dz"]: a.append_array(D.get(c,{}).get(key,[]))
	if a.is_empty(): return ""
	var t: String = a[randi()%a.size()]; if t == last.get(key,""): t = a[randi()%a.size()]
	last[key] = t; return t
