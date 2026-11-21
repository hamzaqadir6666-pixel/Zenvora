extends RefCounted
## Hand-authored mission descriptors. Each route is a distinct channel footprint.
const LEVELS := [
	{
		"name": "A crack in the glass",
		"world": 0,
		"objective": "Follow the blue spill to the broken tank outlet.",
		"story":
		"The night delivery hit the shelf. Four bowls fell. Four friends vanished into the rain.",
		"route": [[0, 0], [0, -12], [8, -20]],
		"puzzle": "none",
		"fish": 0
	},
	{
		"name": "Closing time",
		"world": 0,
		"objective": "Roll the bowl down the aisle. E releases you beside water.",
		"story": "Goldie heard Puff laugh somewhere beyond the shutter. That was reason enough.",
		"route": [[0, 0], [0, -15], [-10, -24]],
		"puzzle": "bowl",
		"fish": 0
	},
	{
		"name": "The delivery chute",
		"world": 0,
		"objective": "Climb the overflow and leap through the delivery hatch.",
		"story": "Someone had left the tap running. For once, a small disaster was a kindness.",
		"route": [[0, 0], [10, -10], [10, -25]],
		"puzzle": "current",
		"fish": 0
	},
	{
		"name": "Rain on Copper Lane",
		"world": 1,
		"objective": "Find Puff at the rain barrel. Use the striped buoy as your guide.",
		"story":
		"Puff had always said the world was bigger than the window. She had not expected traffic.",
		"route": [[0, 0], [-10, -9], [-10, -24], [0, -30]],
		"puzzle": "none",
		"fish": 1
	},
	{
		"name": "The weight of water",
		"world": 1,
		"objective": "Inflate Puff with E; push the wooden float onto the brass plate.",
		"story": "A stuck drain. A wooden float. A friend who knew how to take up space.",
		"route": [[0, 0], [0, -16], [12, -24]],
		"puzzle": "push",
		"fish": 1
	},
	{
		"name": "Gutter ballet",
		"world": 1,
		"objective": "Ride the gutter current around the parked cars.",
		"story":
		"Every puddle held a little piece of sky. Puff collected none; she was busy rolling.",
		"route": [[0, 0], [10, -8], [-2, -19], [8, -32]],
		"puzzle": "current",
		"fish": 1
	},
	{
		"name": "Last tram home",
		"world": 1,
		"objective": "Carry your bowl across the dry paving to the fountain.",
		"story":
		"The last tram rang its bell. Beneath the street, another small traveller answered.",
		"route": [[0, 0], [0, -18], [-12, -30]],
		"puzzle": "bowl",
		"fish": 0
	},
	{
		"name": "A voice in the reeds",
		"world": 2,
		"objective": "Find Razor beyond the lily pond.",
		"story": "Razor was not angry. The garden hose had simply been particularly chewy.",
		"route": [[0, 0], [-12, -10], [-5, -26]],
		"puzzle": "none",
		"fish": 2
	},
	{
		"name": "The gardener’s knot",
		"world": 2,
		"objective": "Switch to Razor and bite the rope gate three times with E.",
		"story": "The others saw a locked gate. Razor saw a very practical snack.",
		"route": [[0, 0], [0, -13], [13, -24]],
		"puzzle": "bite",
		"fish": 2
	},
	{
		"name": "Stone and petal",
		"world": 2,
		"objective": "Push the float to restart the old garden sluice.",
		"story": "An old fountain remembered the river, if only someone could wake it.",
		"route": [[0, 0], [12, -9], [12, -23], [-2, -30]],
		"puzzle": "push",
		"fish": 1
	},
	{
		"name": "Under the roots",
		"world": 2,
		"objective": "Take the root tunnel to the river outfall.",
		"story":
		"Beyond the roots came a sound none of them had ever heard: water going somewhere.",
		"route": [[0, 0], [-8, -12], [3, -23], [3, -36]],
		"puzzle": "bite",
		"fish": 2
	},
	{
		"name": "A ridiculous landing",
		"world": 3,
		"objective": "Meet Skip at the river bend.",
		"story": "Skip arrived from above, entirely on purpose. Mostly.",
		"route": [[0, 0], [12, -12], [0, -27]],
		"puzzle": "none",
		"fish": 3
	},
	{
		"name": "Between two banks",
		"world": 3,
		"objective": "Use Skip: rise with Space, boost with Shift, hold E in the air.",
		"story":
		"For one bright second there was no glass, no ceiling, and nothing between Skip and the sky.",
		"route": [[0, 0], [0, -13], [0, -30]],
		"puzzle": "glide",
		"fish": 3
	},
	{
		"name": "Driftwood choir",
		"world": 3,
		"objective": "Bite through the driftwood dam at the amber marker.",
		"story":
		"The river hummed around its obstacles. Razor preferred a more direct arrangement.",
		"route": [[0, 0], [-12, -11], [-12, -25], [0, -34]],
		"puzzle": "bite",
		"fish": 2
	},
	{
		"name": "Whitewater waltz",
		"world": 3,
		"objective": "Steer against the rapids and reach the river mouth.",
		"story": "They learned to stop fighting every current. Some currents were going their way.",
		"route": [[0, 0], [9, -12], [-7, -25], [4, -40]],
		"puzzle": "current",
		"fish": 0
	},
	{
		"name": "The taste of salt",
		"world": 4,
		"objective": "Explore the tide pools and find the sea arch.",
		"story": "Salt tasted like a place they had never been, and somehow remembered.",
		"route": [[0, 0], [13, -9], [5, -24]],
		"puzzle": "none",
		"fish": 0
	},
	{
		"name": "The high tide club",
		"world": 4,
		"objective": "Inflate Puff and move the float to open the tide gate.",
		"story":
		"Puff declared this the first official meeting of the High Tide Club. Attendance: everyone.",
		"route": [[0, 0], [-10, -13], [1, -28]],
		"puzzle": "push",
		"fish": 1
	},
	{
		"name": "A leap of faith",
		"world": 4,
		"objective": "Glide across the exposed sand bar into deeper water.",
		"story":
		"Goldie looked down. Skip looked forward. This seemed like a useful division of labour.",
		"route": [[0, 0], [0, -15], [0, -34]],
		"puzzle": "glide",
		"fish": 3
	},
	{
		"name": "The blue cathedral",
		"world": 5,
		"objective": "Follow the coral passage; collect the hidden pearls if you wish.",
		"story": "They had mistaken their tank for the world. The world forgave them.",
		"route": [[0, 0], [-11, -12], [2, -24], [-7, -36]],
		"puzzle": "bite",
		"fish": 2
	},
	{
		"name": "No walls at all",
		"world": 5,
		"objective": "Swim together to the sunlit ocean marker.",
		"story": "Nobody said home. Nobody needed to.",
		"route": [[0, 0], [10, -14], [0, -30], [0, -45]],
		"puzzle": "final",
		"fish": 0
	}
]
const WORLDS := [
	"THE PET STORE",
	"COPPER LANE",
	"THE WALLED GARDEN",
	"THE WAYWARD RIVER",
	"SALTGLASS COAST",
	"THE OPEN OCEAN"
]
const FISH := ["GOLDIE", "PUFF", "RAZOR", "SKIP"]
const ABILITIES := ["E · leap / leave bowl", "E · inflate / deflate", "E · bite", "Hold E · glide"]


static func route(index: int) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for point in LEVELS[index].route:
		result.append(Vector3(point[0], 0, point[1]))
	return result
