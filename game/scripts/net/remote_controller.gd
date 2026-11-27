class_name RemoteController
extends AIController

var host_kind := -1


func command(order: Command, append := false) -> void:
	super(order, append)
	if unit:
		Net.mark_dirty(unit)


func current() -> Command:
	if host_kind < 0:
		return null
	if not queue.is_empty() and int(queue[0].kind) == host_kind:
		return queue[0]
	var order := Command.new()
	order.kind = host_kind as Command.Kind
	return order


func intent(_delta: float) -> UnitIntent:
	return UnitIntent.new()


func host_state(kind: int) -> void:
	host_kind = kind
	if kind < 0 and not queue.is_empty():
		queue.clear()
