extends Marker3D
## A seat anchored to its furniture, including after the furniture is moved.
static func attach(body: Node3D, at: Vector3, yaw: float) -> Marker3D:
	var seat := Marker3D.new()
	seat.name = "SeatSpot"
	body.add_child(seat)
	seat.global_position = at
	seat.global_rotation.y = yaw
	seat.add_to_group("seats")
	return seat
