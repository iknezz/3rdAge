class_name UnitIntent
extends RefCounted

enum AttackKind { NONE, RANGED, MELEE, SIEGE }

var move := Vector3.ZERO
var steer := Vector3.ZERO
var run := false
var face := Vector3.ZERO
var turn_fast := false
var attack: AttackKind = AttackKind.NONE
var aim_point := Vector3.ZERO
var target: Unit = null
var target_building: Building = null
var spread := 0.0
var slow := 1.0
var work_target: Node3D = null
var work_anim := ""
