class_name Command
extends RefCounted

enum Kind { MOVE_TO, ATTACK, GATHER, BUILD, FOLLOW, HOLD, CHARGE, HEAL, FIGHT }

var kind: Kind = Kind.HOLD
var position := Vector3.ZERO
var target: Node3D = null
var run := false
var engage := false
var automatic := false
var offset := Vector3.ZERO
var use_offset := false
var facing := Vector3.ZERO
var resource_kind := ""
var resource_family := ""
var skipped: Dictionary = {}
var retries := 0
var retry_at := 0


static func move_to(point: Vector3, running := false, engaging := false) -> Command:
	var command := Command.new()
	command.kind = Kind.MOVE_TO
	command.position = point
	command.run = running
	command.engage = engaging
	return command


static func hold(face := Vector3.ZERO) -> Command:
	var command := Command.new()
	command.kind = Kind.HOLD
	command.facing = Vector3(face.x, 0.0, face.z).normalized() if face.length() > 0.001 else Vector3.ZERO
	return command


static func follow(leader: Node3D, slot := Vector3.ZERO, in_formation := false) -> Command:
	var command := Command.new()
	command.kind = Kind.FOLLOW
	command.target = leader
	command.offset = slot
	command.use_offset = in_formation
	return command


static func gather(site: Node3D) -> Command:
	var command := Command.new()
	command.kind = Kind.GATHER
	command.target = site
	command.position = site.global_position
	command.resource_kind = str(site.get("kind"))
	command.resource_family = str(site.call("family")) if site.has_method("family") else ""
	return command


static func build(building: Node3D) -> Command:
	var command := Command.new()
	command.kind = Kind.BUILD
	command.target = building
	command.position = building.global_position
	return command


static func charge(victim: Node3D) -> Command:
	var command := Command.new()
	command.kind = Kind.CHARGE
	command.target = victim
	command.run = true
	return command


static func attack(victim: Node3D, chosen_automatically := false) -> Command:
	var command := Command.new()
	command.kind = Kind.ATTACK
	command.target = victim
	command.automatic = chosen_automatically
	return command


static func fight(foe: Node3D) -> Command:
	var command := Command.new()
	command.kind = Kind.FIGHT
	command.target = foe
	return command


static func heal(patient: Node3D, chosen_automatically := false) -> Command:
	var command := Command.new()
	command.kind = Kind.HEAL
	command.target = patient
	command.automatic = chosen_automatically
	return command
