class_name Scenario
extends RefCounted
## The three evaluation depths (VP002). One rig, three places: each sets the
## water (volumetric scattering, visibility, ambient), natural light, terrain,
## life, rare events and the sound profile. Values are hand-tuned for look,
## grounded in the real environments (daylight still reaches 100 m on a clear
## shelf; 1,500 m is beyond sunlight, lit only by the rig and bioluminescence;
## the Challenger Deep floor is pale ooze between trench walls, ~1,100 bar).

const SHELF := 0
const DEEP := 1
const ABYSSAL := 2   ## 6,000 m abyssal plain (Operation 001; replaced Challenger Deep)

const DATA := [
	{
		"key": "A", "name": "CONTINENTAL SHELF", "depth": 100.0, "temp": 18.6,
		"area": "Hachijō-jima shelf", "area_jp": "八丈島 陸棚",
		"site": "A1", "pos": "N 33 07.8  E 139 46.2", "sonar": 100,
		"fog_density": 0.04, "fog_albedo": Color(0.42, 0.72, 0.72), "fog_emission": Color(0.012, 0.06, 0.07),
		"depth_fog": 0.02, "fog_color": Color(0.01, 0.07, 0.085),
		"ambient": Color(0.2, 0.42, 0.46), "ambient_energy": 0.7, "exposure": 1.05,
		"sun": 1.0, "sun_color": Color(0.52, 0.84, 0.86), "sky_top": Color(0.22, 0.6, 0.66), "sky_horizon": Color(0.03, 0.17, 0.2),
		"snow": 2600, "snow_color": Color(0.8, 0.88, 0.82),
		"mud": Color(0.66, 0.62, 0.5), "mud_dark": Color(0.48, 0.45, 0.36), "rock": Color(0.36, 0.36, 0.33), "caustics": 1.0,
		"event_gap": Vector2(45.0, 110.0),
	},
	{
		"key": "B", "name": "DEEP OCEAN", "depth": 1512.0, "temp": 2.9,
		"area": "Myōjin Knoll caldera", "area_jp": "明神海丘",
		"site": "B2", "pos": "N 32 06.4  E 139 52.1", "sonar": 100,
		"fog_density": 0.03, "fog_albedo": Color(0.62, 0.8, 0.85), "fog_emission": Color(0.0, 0.004, 0.007),
		"depth_fog": 0.011, "fog_color": Color(0.0, 0.006, 0.01),
		"ambient": Color(0.05, 0.075, 0.09), "ambient_energy": 0.32, "exposure": 1.15,
		"sun": 0.0, "sun_color": Color.BLACK, "sky_top": Color(0.0, 0.003, 0.006), "sky_horizon": Color(0.0, 0.003, 0.006),
		"snow": 4000, "snow_color": Color(0.85, 0.85, 0.8),
		"mud": Color(0.42, 0.39, 0.33), "mud_dark": Color(0.25, 0.24, 0.21), "rock": Color(0.3, 0.29, 0.28), "caustics": 0.0,
		"event_gap": Vector2(50.0, 140.0),
	},
	{
		"key": "C", "name": "ABYSSAL PLAIN", "depth": 5940.0, "temp": 1.4,
		"area": "Izu-Ogasawara Trench, western rim", "area_jp": "伊豆・小笠原海溝",
		"site": "C3", "pos": "N 30 41.5  E 142 08.9", "sonar": 100,
		"fog_density": 0.02, "fog_albedo": Color(0.65, 0.72, 0.78), "fog_emission": Color(0.0, 0.0, 0.0),
		"depth_fog": 0.014, "fog_color": Color(0.0, 0.0, 0.0),
		"ambient": Color(0.04, 0.05, 0.06), "ambient_energy": 0.22, "exposure": 1.2,
		"sun": 0.0, "sun_color": Color.BLACK, "sky_top": Color(0.0, 0.0, 0.0), "sky_horizon": Color(0.0, 0.0, 0.0),
		"snow": 1300, "snow_color": Color(0.9, 0.9, 0.88),
		"mud": Color(0.62, 0.6, 0.54), "mud_dark": Color(0.46, 0.45, 0.41), "rock": Color(0.22, 0.22, 0.23), "caustics": 0.0,
		"event_gap": Vector2(60.0, 170.0),
	},
]


static func get_data(i: int) -> Dictionary:
	return DATA[clampi(i, 0, 2)]
