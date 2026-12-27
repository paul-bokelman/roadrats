class_name FigureLimb
extends RefCounted
## An arm or a leg bent so that its end gets somewhere: how its two bones are turned, in the figure's space.

var upper := Quaternion.IDENTITY
var lower := Quaternion.IDENTITY
var stretch := 1.0


## first, second: the two bones at rest. turned: how what it hangs on is turned. bends: which way the joint in the middle goes.
## most: how much longer than at rest it may get. slack: 1.2 keeps it a fifth longer than the way there, so that it stays bent.
static func solve(from: Vector3, to: Vector3, first: Vector3, second: Vector3, turned: Quaternion, bends: Vector3, most: float, slack := 1.0) -> FigureLimb:
	var out := FigureLimb.new()
	var way := to - from
	var far := maxf(way.length(), 0.01)
	way /= far
	var a := first.length()
	var b := second.length()
	out.stretch = clampf(far * slack / (a + b), 1.0, most)
	a *= out.stretch
	b *= out.stretch
	far = clampf(far, absf(a - b) + 0.001, a + b)
	var along := (a * a - b * b + far * far) / (2.0 * far)
	var off := bends - way * bends.dot(way)
	off = off.normalized() if off.length_squared() > 0.0001 else Vector3.UP
	var joint := way * along + off * sqrt(maxf(a * a - along * along, 0.0))
	var start := turned * first.normalized()
	out.upper = Quaternion(start, joint.normalized()) * turned
	var follows := out.upper * second.normalized()
	out.lower = Quaternion(follows, (way * far - joint).normalized()) * out.upper
	return out
