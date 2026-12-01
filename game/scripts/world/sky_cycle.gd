class_name SkyCycle
extends Node

enum Weather { CLEAR, CLOUDY, PRECIPITATION, FOG }

const SKY_SHADER := preload("res://shaders/sky.gdshader")
const LightingSet := preload("res://scripts/world/lighting_set.gd")
const START_HOUR := 9.0
const SUNRISE := 6.0
const SUNSET := 19.0
const SUN_AZIMUTH := -35.0
const DAY_SKY := [Color(0.24, 0.45, 0.82), Color(0.66, 0.77, 0.88)]
const DUSK_SKY := [Color(0.27, 0.3, 0.52), Color(0.98, 0.6, 0.38)]
const NIGHT_SKY := [Color(0.02, 0.03, 0.08), Color(0.06, 0.08, 0.15)]
const DAY_LIGHT := Color(1.0, 0.96, 0.88)
const DUSK_LIGHT := Color(1.0, 0.62, 0.38)
const MOON_LIGHT := Color(0.55, 0.65, 0.95)
const WEATHER_MIN_SECONDS := 150.0
const WEATHER_MAX_SECONDS := 330.0
const BLEND_RATE := 0.05
const RAIN_AMOUNT := 6000
const SNOW_AMOUNT := 4500
const PRECIPITATION_BOX := Vector3(46.0, 1.0, 46.0)
const PRECIPITATION_HEIGHT := 14.0
const SKY_FOG := 0.2
const FOGGY_NIGHT_CHANCE := 0.45
const NIGHT_MARGIN := 0.5
const WEATHER_FOG := [0.0, 0.0, 0.008, 0.016]
const SNOW_FOG := 0.012
const FOG_VISIBLE := 0.0001

var environment: Environment = null
var sun: DirectionalLight3D = null
var moon: DirectionalLight3D = null
var sky_material: ShaderMaterial = null
var hour := START_HOUR
var weather := Weather.CLEAR
var snowy := false
var follow: Node3D = null
var _elapsed := 0.0
var _weather_timer := 0.0
var _random := RandomNumberGenerator.new()
var _cloud := 0.25
var _fog := 0.0
var _wet := 0.0
var _particles: GPUParticles3D = null
var rts_view := false
var _was_night := false
var look: Dictionary = {}
var _post_name := "-"


func setup(world_environment: Environment, sun_light: DirectionalLight3D, seed_value: int, snowy_map: bool, lighting_name := "") -> void:
	environment = world_environment
	sun = sun_light
	snowy = snowy_map
	look = LightingSet.look_for(lighting_name) if lighting_name != "" else {}
	_random.seed = seed_value
	environment.fog_density = 0.0
	environment.fog_sky_affect = SKY_FOG
	sky_material = ShaderMaterial.new()
	sky_material.shader = SKY_SHADER
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment.sky = sky
	moon = DirectionalLight3D.new()
	moon.name = "Moon"
	moon.light_color = MOON_LIGHT
	moon.shadow_enabled = false
	add_child(moon)
	_particles = _make_particles()
	add_child(_particles)
	_weather_timer = _random.randf_range(WEATHER_MIN_SECONDS * 0.5, WEATHER_MAX_SECONDS)
	if bool(Settings.get_value("weather")):
		weather = _next_weather()
	_was_night = is_night()
	_apply(0.0)


func set_hour(value: float) -> void:
	hour = fposmod(value, 24.0)
	_apply(0.0)


func jump(value_hour: float, value_weather: Weather) -> void:
	set_weather(value_weather)
	hour = fposmod(value_hour, 24.0)
	_was_night = is_night()
	_apply(0.0)


func set_weather(value: Weather) -> void:
	weather = value
	_weather_timer = _random.randf_range(WEATHER_MIN_SECONDS, WEATHER_MAX_SECONDS)


func _process(delta: float) -> void:
	if environment == null:
		return
	_elapsed += delta
	if bool(Settings.get_value("day_night")):
		hour = fposmod(hour + delta * 24.0 / (maxf(float(Settings.get_value("day_minutes")), 1.0) * 60.0), 24.0)
	if bool(Settings.get_value("weather")):
		_weather_timer -= delta
		if _weather_timer <= 0.0:
			set_weather(_next_weather())
		_night_fog()
	elif weather != Weather.CLEAR:
		weather = Weather.CLEAR
	_apply(delta)


func is_night() -> bool:
	return hour >= SUNSET + NIGHT_MARGIN or hour < SUNRISE - NIGHT_MARGIN


func _night_fog() -> void:
	var night := is_night()
	if night == _was_night:
		return
	_was_night = night
	if night and weather != Weather.PRECIPITATION and _random.randf() < FOGGY_NIGHT_CHANCE:
		weather = Weather.FOG
	elif not night and weather == Weather.FOG:
		set_weather(Weather.CLEAR)


func _next_weather() -> Weather:
	var roll := _random.randf()
	if roll < 0.4:
		return Weather.CLEAR
	if roll < 0.65:
		return Weather.CLOUDY
	if roll < 0.88:
		return Weather.PRECIPITATION
	return Weather.FOG if is_night() else Weather.CLOUDY


func active_look() -> Dictionary:
	return look if bool(Settings.get_value("map_lighting")) else {}


func _apply_post(current: Dictionary) -> void:
	var post_name := str(current.get("name", ""))
	if post_name == _post_name:
		return
	_post_name = post_name
	environment.tonemap_exposure = float(current.get("exposure", 1.0))
	var glow := float(current.get("glow", 0.0))
	environment.glow_enabled = glow > 0.0
	environment.glow_intensity = glow
	environment.glow_hdr_threshold = float(current.get("glow_threshold", 1.0))
	environment.glow_bloom = 0.0


func _apply(delta: float) -> void:
	var current := active_look()
	_apply_post(current)
	var day_light: Color = current.get("sun_tint", DAY_LIGHT)
	var target_cloud: float = [0.22, 0.6, 0.85, 0.5][weather]
	var target_fog: float = SNOW_FOG if weather == Weather.PRECIPITATION and snowy else float(WEATHER_FOG[weather])
	var target_wet: float = 1.0 if weather == Weather.PRECIPITATION else 0.0
	var blend := 1.0 if delta <= 0.0 else 1.0 - exp(-BLEND_RATE * 10.0 * delta)
	_cloud = lerpf(_cloud, target_cloud, blend)
	_fog = lerpf(_fog, target_fog, blend)
	_wet = lerpf(_wet, target_wet, blend)
	var sun_angle := (hour - SUNRISE) / (SUNSET - SUNRISE) * PI
	var elevation := sin(sun_angle)
	var sun_toward := Vector3(cos(sun_angle) * cos(deg_to_rad(SUN_AZIMUTH)), elevation, cos(sun_angle) * sin(deg_to_rad(SUN_AZIMUTH))).normalized()
	var moon_toward := -sun_toward
	var day := clampf(elevation * 4.0 + 0.2, 0.0, 1.0)
	var dusk := clampf(1.0 - absf(elevation) * 5.0, 0.0, 1.0)
	var overcast := clampf((_cloud - 0.25) / 0.6, 0.0, 1.0)
	var top: Color = NIGHT_SKY[0].lerp(DAY_SKY[0], day).lerp(DUSK_SKY[0], dusk * 0.6 * day)
	var horizon: Color = NIGHT_SKY[1].lerp(DAY_SKY[1], day).lerp(DUSK_SKY[1], dusk * 0.8 * day)
	var grey := Color(0.5, 0.52, 0.55) * maxf(day, 0.12)
	top = top.lerp(grey, overcast * 0.7)
	horizon = horizon.lerp(grey * 1.1, overcast * 0.7)
	sky_material.set_shader_parameter("top_color", top)
	sky_material.set_shader_parameter("horizon_color", horizon)
	sky_material.set_shader_parameter("ground_color", horizon.darkened(0.55))
	sky_material.set_shader_parameter("sun_direction", sun_toward)
	sky_material.set_shader_parameter("moon_direction", moon_toward)
	sky_material.set_shader_parameter("sun_color", day_light.lerp(DUSK_LIGHT, dusk))
	sky_material.set_shader_parameter("cloud_coverage", _cloud)
	sky_material.set_shader_parameter("cloud_color", Color(1, 1, 1).lerp(DUSK_LIGHT, dusk * 0.4) * maxf(day, 0.08))
	sky_material.set_shader_parameter("cloud_darkness", overcast)
	sky_material.set_shader_parameter("star_strength", clampf(1.0 - day * 1.6, 0.0, 1.0) * (1.0 - _cloud * 0.8))
	var sun_energy := clampf(elevation * 3.0, 0.0, 1.0) * 1.25 * (1.0 - overcast * 0.55) * float(current.get("sun_scale", 1.0))
	sun.visible = sun_energy > 0.01
	sun.light_energy = sun_energy
	sun.light_color = day_light.lerp(DUSK_LIGHT, dusk)
	sun.look_at_from_position(Vector3.ZERO, -sun_toward, Vector3.UP if absf(sun_toward.y) < 0.99 else Vector3.FORWARD)
	var moon_energy := clampf(moon_toward.y * 3.0, 0.0, 1.0) * 0.32 * (1.0 - overcast * 0.6)
	moon.visible = moon_energy > 0.01
	moon.light_energy = moon_energy
	if moon.visible:
		moon.look_at_from_position(Vector3.ZERO, -moon_toward, Vector3.UP if absf(moon_toward.y) < 0.99 else Vector3.FORWARD)
	environment.ambient_light_energy = lerpf(0.28, 0.85, day) * (1.0 - overcast * 0.25)
	var tinted := 1.0 - float(current.get("ambient_mix", 0.0)) * day
	environment.ambient_light_sky_contribution = tinted
	environment.ambient_light_color = current.get("ambient_color", Color.WHITE)
	environment.fog_light_color = horizon.lerp(current.get("fog_color", horizon), 0.6 * day)
	var fog_now := _fog + float(current.get("haze", 0.0)) * day
	environment.fog_density = fog_now
	environment.fog_enabled = not rts_view and fog_now > FOG_VISIBLE
	_update_particles()


func _make_particles() -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.name = "Precipitation"
	particles.local_coords = false
	particles.emitting = false
	particles.lifetime = 1.1 if not snowy else 7.0
	particles.amount = SNOW_AMOUNT if snowy else RAIN_AMOUNT
	particles.visibility_aabb = AABB(Vector3(-30, -30, -30), Vector3(60, 60, 60))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = PRECIPITATION_BOX * 0.5
	process.direction = Vector3(0.1, -1.0, 0.05)
	process.spread = 4.0 if not snowy else 25.0
	process.initial_velocity_min = 16.0 if not snowy else 1.2
	process.initial_velocity_max = 20.0 if not snowy else 2.2
	process.gravity = Vector3(0, -9.8, 0) if not snowy else Vector3(0.3, -0.6, 0.15)
	process.turbulence_enabled = snowy
	process.turbulence_noise_strength = 0.6
	particles.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2(0.012, 0.42) if not snowy else Vector2(0.07, 0.07)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.62, 0.66, 0.72, 0.22) if not snowy else Color(1, 1, 1, 0.9)
	material.proximity_fade_enabled = true
	material.proximity_fade_distance = 1.5
	material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if not snowy else BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	quad.material = material
	particles.draw_pass_1 = quad
	return particles


func _update_particles() -> void:
	if _particles == null:
		return
	var raining := _wet > 0.35
	if raining != _particles.emitting:
		_particles.emitting = raining
	_particles.amount_ratio = clampf(_wet, 0.0, 1.0)
	if follow and is_instance_valid(follow):
		_particles.global_position = follow.global_position + Vector3.UP * PRECIPITATION_HEIGHT


func weather_name() -> String:
	match weather:
		Weather.CLOUDY:
			return "Cloudy"
		Weather.PRECIPITATION:
			return "Snow" if snowy else "Rain"
		Weather.FOG:
			return "Fog"
	return "Clear"


func clock_text() -> String:
	return "%02d:%02d" % [int(hour), int(fmod(hour, 1.0) * 60.0)]
