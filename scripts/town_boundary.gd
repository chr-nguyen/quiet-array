extends RefCounted
## A character decision, not a physical barricade. Shared by walking and driving.
const MESSAGE := "I don't want to go into town"
const BRIDGE_MIN := Vector2(146, -123.5)
const BRIDGE_MAX := Vector2(184, -116.5)
const APPROACH_DISTANCE := 24.0

static func truck_extent(yaw: float) -> Vector2:
	return Vector2(absf(cos(yaw))*0.71+absf(sin(yaw))*1.59, absf(sin(yaw))*0.71+absf(cos(yaw))*1.59)

static func overlaps(at: Vector3, extent: Vector2) -> bool:
	var point := Vector2(at.x,at.z)
	var low := BRIDGE_MIN-extent
	var high := BRIDGE_MAX+extent
	return point.x>low.x and point.x<high.x and point.y>low.y and point.y<high.y

static func distance_ahead(at: Vector3, heading: Vector3, extent: Vector2) -> float:
	var origin := Vector2(at.x,at.z)
	var direction := Vector2(heading.x,heading.z).normalized()
	if direction.length_squared()<0.5:
		return INF
	var low := BRIDGE_MIN-extent
	var high := BRIDGE_MAX+extent
	var entry := -INF
	var leave := INF
	for axis in range(2):
		if absf(direction[axis])<0.00001:
			if origin[axis]<low[axis] or origin[axis]>high[axis]:
				return INF
		else:
			var a := (low[axis]-origin[axis])/direction[axis]
			var b := (high[axis]-origin[axis])/direction[axis]
			entry = maxf(entry,minf(a,b))
			leave = minf(leave,maxf(a,b))
	if leave<0 or entry>leave:
		return INF
	return maxf(0,entry)
