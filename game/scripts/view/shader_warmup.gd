class_name ShaderWarmup
extends Node3D

const DISTANCE := 4.0
const SHRINK := 0.03
const FRAMES := 4
const SPREAD := 0.04

signal finished(drawn: int)

var drawn := 0


static func run(world: Node, camera: Camera3D) -> ShaderWarmup:
	var warmup := ShaderWarmup.new()
	warmup.name = "ShaderWarmup"
	camera.add_child(warmup)
	warmup.position = Vector3(0, 0, -DISTANCE)
	warmup.scale = Vector3.ONE * SHRINK
	warmup._fill(world)
	return warmup


func _fill(world: Node) -> void:
	var seen := {}
	var index := 0
	for player in MatchSetup.players():
		var names: Array[String] = []
		names.append_array(Economy.trainable_for(player))
		names.append(Economy.villager_for(player))
		for member in Factions.members(Techs.civ_of(player)):
			var civ := {"Civ": member}
			for name: String in names:
				var key := "%s|%s" % [name, civ["Civ"]]
				if seen.has(key) or AssetCache.unit(name).is_empty() or AssetCache.unit(name).has("stub"):
					continue
				seen[key] = true
				var visual := UnitVisual.new()
				add_child(visual)
				visual.position = _slot(index)
				index += 1
				if not visual.build(name, civ, player):
					visual.queue_free()
			for name: String in Economy.buildings_for(player):
				var key := "%s|%s" % [name, civ["Civ"]]
				if seen.has(key) or AssetCache.unit(name).is_empty():
					continue
				seen[key] = true
				var building := ObjectVisual.new()
				add_child(building)
				building.position = _slot(index)
				index += 1
				if not building.build(name, player, 100.0, civ):
					building.queue_free()
	for set_name: String in AoeParticles.data().get("sets", {}):
		var holder := Node3D.new()
		add_child(holder)
		holder.position = _slot(index)
		index += 1
		AoeParticles.attach_loop(holder, set_name)
	drawn = index


func _slot(index: int) -> Vector3:
	var column := index % 16
	var row := floori(index / 16.0)
	return Vector3((column - 8) * SPREAD / SHRINK, (row - 4) * SPREAD / SHRINK, 0.0)


func _ready() -> void:
	for frame in FRAMES:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	finished.emit(drawn)
	queue_free()
