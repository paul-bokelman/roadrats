class_name RoadShape
## The road cut across: how far out each point of the ribbon lies, how high, and what the material there takes it for.
## Tarmac is flat. Dirt has two sunken ruts, a raised strip of paler sand between them and a soft berm along each side.

const EASE := 14.0                        ## metres in which the ruts begin and end, where the tarmac or the ravine is

const PAVED_OUT: Array[float] = [-7.6, -5.3, -3.5, 0.0, 3.5, 5.3, 7.6]        ## metres from the centre line
const PAVED_UP: Array[float] = [-1.6, -0.10, -0.01, 0.03, -0.01, -0.10, -1.6]  ## (its edges run under the ground)

# Half of the dirt road, from the middle out. `KNOWN_AS`: the UV.x it gets, which the material reads as metres from the centre
# line: 0 is the most driven (darkest), 2.6 the crumbling edge, more the ground beside it. So a rut is a 0, and the strip is ground.
const DIRT_OUT: Array[float] = [0.0, 0.34, 0.62, 0.86, 1.12, 1.5, 2.1, 2.75, 3.3, 4.1, 5.3, 7.6]
const DIRT_UP: Array[float] = [0.045, 0.03, -0.03, -0.065, -0.065, -0.02, 0.01, 0.10, 0.075, -0.05, -0.10, -1.6]
const DIRT_KNOWN_AS: Array[float] = [3.2, 2.8, 1.7, 0.1, 0.1, 1.5, 2.25, 2.75, 3.3, 4.1, 5.3, 7.6]

var out := PackedFloat32Array()
var up := PackedFloat32Array()            ## at its fullest
var known_as := PackedFloat32Array()
var slope := PackedFloat32Array()         ## how it rises to the right there

static var paved := RoadShape.new(PAVED_OUT, PAVED_UP, PAVED_OUT, false)
static var dirt := RoadShape.new(DIRT_OUT, DIRT_UP, DIRT_KNOWN_AS, true)


func _init(from_out: Array[float], from_up: Array[float], from_known: Array[float], mirrored: bool) -> void:
	if mirrored:
		for k in range(from_out.size() - 1, 0, -1):
			out.append(-from_out[k])
			up.append(from_up[k])
			known_as.append(-from_known[k] if from_out[k] > 1.0 else from_known[k])      # (no jump at the strip)
	out.append_array(PackedFloat32Array(from_out))
	up.append_array(PackedFloat32Array(from_up))
	known_as.append_array(PackedFloat32Array(from_known))
	slope.resize(out.size())
	for k in out.size():
		if mirrored and absf(out[k]) < 5.0:    # (its outer edge has the ground's own normal)
			slope[k] = (up[k + 1] - up[k - 1]) / (out[k + 1] - out[k - 1])


## How high it is where the ruts are `much` (0 to 1) of what they can be.
func height(k: int, much: float) -> float:
	return up[k] if much >= 1.0 or absf(out[k]) >= 5.0 else lerpf(_plain(absf(out[k])), up[k], much)


## Flat as tarmac.
static func _plain(away: float) -> float:
	return lerpf(0.03, -0.01, minf(away / 3.5, 1.0)) - 0.09 * clampf((away - 3.5) / 1.8, 0.0, 1.0)


## How much of its ruts the dirt road has at a sample: none where it meets something else.
static func rutted(road: Road, i: int) -> float:
	var gap := road.slot(&"ravine")
	var far := ceili(EASE / Road.STEP)
	var least := far
	for k in range(-far, far + 1):
		var at := i + k
		var metres := at * Road.STEP
		if at < 0 or at >= road.points.size():
			continue
		if road.paved[at] != road.paved[i] or metres >= gap.from - Road.STEP and metres <= gap.to + Road.STEP:
			least = mini(least, maxi(absi(k) - 1, 0))
	return smoothstep(0.0, 1.0, float(least) / far)
