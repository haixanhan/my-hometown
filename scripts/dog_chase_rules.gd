extends RefCounted

const LIMIT := {"hero":1,"crowd":3,"traffic":2}


static func bucket(kind: String) -> String:
	if kind=="R01":
		return "hero"
	return "traffic" if kind in ["H20","D06"] else "crowd"


static func valid(data: Variant, day: int) -> bool:
	if not data is Dictionary or data.size()!=5:
		return false
	for key in ["day","cool","hero","crowd","traffic"]:
		var v: Variant = data.get(key)
		var cap: int = LIMIT.get(key,day if key=="day" else 150)
		if not (v is int or v is float) or not is_finite(v) or v<0 or v>cap or (key!="cool" and int(v)!=v):
			return false
	return data.day>=1 and (data.day>1 or (data.hero==0 and data.traffic==0))


static func can_start(data: Dictionary, day: int, kind: String) -> bool:
	var key := bucket(kind)
	if day==1 and key!="crowd":
		return false
	return data.get("cool",0)<=0 and (data.get("day",0)!=day or data[key]<LIMIT[key])


static func mark(data: Dictionary, day: int, kind: String, delay: int) -> void:
	if data.get("day",0)!=day:
		data.clear()
		data.merge({"day":day,"hero":0,"crowd":0,"traffic":0})
	data[bucket(kind)] += 1
	data.cool = delay
