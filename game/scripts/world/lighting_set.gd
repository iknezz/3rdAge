extends RefCounted

const SUN_SCALE_MIN := 0.7
const SUN_SCALE_MAX := 1.4
const AMBIENT_MIX := 0.45
const AMBIENT_LEVEL := 0.75
const HAZE_BASE := 0.0008
const HAZE_MAX_SCALE := 3.0
const EXPOSURE_STEPS := 0.6
const EXPOSURE_MIN := 0.8
const EXPOSURE_MAX := 1.3
const GLOW_BASE := 0.15
const GLOW_PER_BLOOM := 0.35
const GLOW_MAX := 0.6
const GLOW_MIN_BLOOM := 0.01

static var _sets: Dictionary = {}
static var _loaded := false
static var _medians: Dictionary = {}


static func sets() -> Dictionary:
	if not _loaded:
		_loaded = true
		var relative: Variant = AssetCache.manifest.get("lightsets")
		var parsed: Variant = AssetCache.read_json(relative) if relative is String else null
		_sets = parsed.get("sets", {}) if parsed is Dictionary else {}
		_medians = {
			"sun": _median(_sets.values().map(func(entry: Dictionary) -> float: return _sun_strength(entry))),
			"exposure": _median(_sets.values().map(func(entry: Dictionary) -> float: return float(entry.get("exposure", 0.0)))),
			"fog": _median(_sets.values().map(func(entry: Dictionary) -> float: return float(entry.get("fogdensity", 0.0)))),
		}
	return _sets


static func look_for(set_name: String) -> Dictionary:
	var entry: Dictionary = sets().get(set_name.to_lower(), {})
	if entry.is_empty():
		return {}
	var sun := _color(entry.get("suncolor"), Color.WHITE)
	var peak := maxf(maxf(sun.r, sun.g), maxf(sun.b, 0.01))
	var ambient := _color(entry.get("ambient"), Color.GRAY).lerp(_color(entry.get("ambient2"), Color.GRAY), 0.5)
	ambient = ambient.lerp(_color(entry.get("hemitopcolor"), ambient), 0.5)
	var ambient_peak := maxf(maxf(ambient.r, ambient.g), maxf(ambient.b, 0.01))
	var fog_median := maxf(float(_medians.get("fog", 1.0)), 0.01)
	var bloom := float(entry.get("bloomintensity", 0.0))
	return {
		"name": str(entry.get("name", set_name)),
		"sun_tint": Color(sun.r / peak, sun.g / peak, sun.b / peak),
		"sun_scale": clampf(_sun_strength(entry) / maxf(float(_medians.get("sun", 1.0)), 0.01), SUN_SCALE_MIN, SUN_SCALE_MAX),
		"ambient_color": Color(ambient.r / ambient_peak, ambient.g / ambient_peak, ambient.b / ambient_peak) * AMBIENT_LEVEL,
		"ambient_mix": AMBIENT_MIX,
		"fog_color": _color(entry.get("fogcolor"), Color.WHITE),
		"haze": HAZE_BASE * clampf(float(entry.get("fogdensity", 0.0)) / fog_median, 0.0, HAZE_MAX_SCALE),
		"exposure": clampf(pow(2.0, (float(entry.get("exposure", 0.0)) - float(_medians.get("exposure", 0.0))) * EXPOSURE_STEPS), EXPOSURE_MIN, EXPOSURE_MAX),
		"glow": clampf(GLOW_BASE + bloom * GLOW_PER_BLOOM, 0.0, GLOW_MAX) if bloom > GLOW_MIN_BLOOM else 0.0,
		"glow_threshold": float(entry.get("bloomthreshold", 1.0)),
	}


static func _sun_strength(entry: Dictionary) -> float:
	var sun := _color(entry.get("suncolor"), Color.WHITE)
	return float(entry.get("sunintensity", 1.0)) * maxf(maxf(sun.r, sun.g), sun.b)


static func _color(value: Variant, fallback: Color) -> Color:
	if value is Array and (value as Array).size() >= 3:
		return Color(float(value[0]) / 255.0, float(value[1]) / 255.0, float(value[2]) / 255.0)
	return fallback


static func _median(values: Array) -> float:
	if values.is_empty():
		return 1.0
	var sorted := values.duplicate()
	sorted.sort()
	return float(sorted[sorted.size() / 2])
