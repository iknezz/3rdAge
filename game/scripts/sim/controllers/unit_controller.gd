class_name UnitController
extends RefCounted

var unit: Unit = null


func attach(owner_unit: Unit) -> void:
	unit = owner_unit


func detach() -> void:
	unit = null


func intent(_delta: float) -> UnitIntent:
	return UnitIntent.new()
