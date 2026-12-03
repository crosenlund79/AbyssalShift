class_name Journal
extends RefCounted
## Operation 001 research journal: a fixed reference catalogue of the
## organisms at the three sites (predefined scientific notes; nothing is
## generated), the operator's documented sightings with their photographs,
## and the samples the ROV brought back. Pure data; saved with the shift.

## id -> name, latin, site (Scenario), notes. Ordered by site.
const SPECIES := {
	"herring": {"name": "Atlantic herring", "latin": "Clupea harengus", "site": 0,
		"notes": "Schooling planktivore of the shelf. Schools tighten and turn as one when a light or a predator approaches; the silver flanks reflect the floodlights. Feeds on copepods in the water column and moves vertically with the light."},
	"saithe": {"name": "Saithe", "latin": "Pollachius virens", "site": 0,
		"notes": "Fast, dark-backed gadoid hunting in loose groups over the reef patches. Opportunistic predator of herring and krill; commonly found around structures such as wrecks, rigs and coral mounds."},
	"cod": {"name": "Atlantic cod", "latin": "Gadus morhua", "site": 0,
		"notes": "Large demersal gadoid with a pale lateral line and a chin barbel used to sense prey in the sediment. Solitary near the bottom here; slow and unafraid unless disturbed by sudden light."},
	"thornback_ray": {"name": "Thornback ray", "latin": "Raja clavata", "site": 0,
		"notes": "Skate of sandy and muddy bottoms. Rests partly buried and glides off with slow undulations of the pectoral fins when approached. Thorn-like denticles along the back and tail."},
	"lions_mane": {"name": "Lion's mane jellyfish", "latin": "Cyanea capillata", "site": 0,
		"notes": "Large scyphozoan jellyfish trailing a dense curtain of stinging tentacles. Drifts with the current; small fish sometimes shelter among the tentacles. Do not approach while diving."},
	"lophelia": {"name": "Lophelia reef coral", "latin": "Desmophyllum pertusum", "site": 0,
		"notes": "Reef-building cold-water stony coral without symbiotic algae: it feeds on particles and zooplankton carried by the current. Grows a few millimetres a year; these patches are centuries old. Living tips are white to orange over dead framework."},
	"minke": {"name": "Minke whale", "latin": "Balaenoptera acutorostrata", "site": 0,
		"notes": "The smallest North Atlantic rorqual, still about eight metres long. Passes the rig now and then on its way between feeding grounds; curious about stationary objects. Rare at the bottom; record the time of every sighting."},
	"grenadier": {"name": "Roundnose grenadier", "latin": "Coryphaenoides rupestris", "site": 1,
		"notes": "Rattail of the continental slope. Hangs head-down over the ooze with a long tapering tail, feeding on small crustaceans. Slow-growing and long-lived: individuals can exceed sixty years."},
	"atolla": {"name": "Atolla jellyfish", "latin": "Atolla wyvillei", "site": 1,
		"notes": "Deep red coronate jellyfish of the midwater. When attacked it produces a ring of blue bioluminescent flashes, the 'burglar alarm', thought to attract larger predators to its attacker. Also drifts down to the abyss."},
	"sixgill": {"name": "Bluntnose sixgill shark", "latin": "Hexanchus griseus", "site": 1,
		"notes": "Large, primitive shark with six gill slits and a single dorsal fin. Rises from the deep at night; slow and deliberate near the bottom. Scavenges carcasses and hunts fish. A rare visitor at this site."},
	"glass_sponge": {"name": "Glass sponge", "latin": "Hexactinellida", "site": 1,
		"notes": "Sponge with a skeleton of fused silica spicules, forming a pale latticed vase. Filters bacteria from the near-bottom water. Some deep glass sponges are thousands of years old."},
	"bamboo_coral": {"name": "Bamboo coral", "latin": "Isididae", "site": 1,
		"notes": "Octocoral fan with white calcite segments joined by dark proteinaceous nodes, like bamboo. Its growth rings record the chemistry of the deep water over centuries."},
	"amphipod": {"name": "Giant scavenging amphipod", "latin": "Eurythenes gryllus", "site": 2,
		"notes": "Abyssal crustacean that finds carrion by smell within minutes and swarms over it. Several centimetres long; one of the first arrivals at any food fall on the plain."},
	"snailfish": {"name": "Abyssal snailfish", "latin": "Liparidae", "site": 2,
		"notes": "Pale, tadpole-shaped fish with soft gelatinous flesh and no scales, adapted to extreme pressure. Feeds on amphipods. Snailfish are the deepest-living fishes known, found down into the trenches."},
	"sea_pig": {"name": "Sea pig", "latin": "Scotoplanes globosa", "site": 2,
		"notes": "Deep-sea cucumber walking on enlarged tube feet across the sediment, eating the organic film on the surface. Often in groups facing the current to smell fresh food falls."},
	"xenophyophore": {"name": "Xenophyophore", "latin": "Xenophyophorea", "site": 2,
		"notes": "A single-celled organism up to ten centimetres across: a giant foraminiferan building a fragile test of cemented sediment. Common on abyssal plains; their tests shelter small animals."},
}

## Sample kinds the ROV can take, with a short note.
const SAMPLES := {
	"sediment": {"name": "Sediment core", "notes": "Push core of the surface sediment: grain size, organic content, meiofauna."},
	"rock": {"name": "Rock sample", "notes": "Loose rock from an outcrop: lithology and encrusting fauna."},
	"nodule": {"name": "Manganese nodule", "notes": "Polymetallic nodule from the plain: concentric layers grown over millions of years."},
	"lophelia": {"name": "Lophelia coral fragment", "notes": "Dead coral framework (no living polyps taken): growth bands and associated fauna."},
	"glass_sponge": {"name": "Glass sponge spicules", "notes": "Loose silica spicules from the sediment around a glass sponge."},
	"bamboo_coral": {"name": "Bamboo coral fragment", "notes": "A broken-off, dead segment found below a colony: growth-ring dating."},
}

var entries := {}        ## id -> {time, method, depth, photo, count}
var order: Array = []    ## ids in the order they were first documented
var samples: Array = []  ## {kind, time, depth, site}


static func species_at(site: int) -> Array:
	var r := []
	for id in SPECIES:
		if int(SPECIES[id].site) == site or (id == "atolla" and site == 2):
			r.append(id)
	return r


## Record a sighting; true when this is the first time the species is
## documented. A later photograph replaces the earlier one.
func document(id: String, method: String, depth: float, time_text: String, photo: String) -> bool:
	if not SPECIES.has(id):
		return false
	var first := not entries.has(id)
	if first:
		entries[id] = {"time": time_text, "method": method, "depth": depth, "photo": photo, "count": 1}
		order.append(id)
	else:
		var e: Dictionary = entries[id]
		e.count = int(e.count) + 1
		if photo != "":
			e.photo = photo
			e.last = "%s, %s" % [time_text, method]
	return first


func add_sample(kind: String, depth: float, time_text: String, site: int) -> void:
	samples.append({"kind": kind, "depth": depth, "time": time_text, "site": site})


func count() -> int:
	return order.size()


## Journal pages: one per documented species, then the sample log.
func page_count() -> int:
	return order.size() + 1


func page_title(i: int) -> String:
	if i >= order.size():
		return "SAMPLE LOG"
	return String(SPECIES[order[i]].name).to_upper()


func page_photo(i: int) -> String:
	if i >= order.size():
		return ""
	return String(entries[order[i]].photo)


func page_text(i: int) -> String:
	if i >= order.size():
		var t := "%d samples returned\n\n" % samples.size()
		for s in samples:
			var k: Dictionary = SAMPLES.get(s.kind, {"name": s.kind, "notes": ""})
			t += "[b]%s[/b]  ·  %s m  ·  site %s  ·  %s\n%s\n\n" % [k.name, DisplayPanel._thousands(float(s.depth)).split(".")[0], Scenario.get_data(int(s.site)).key, s.time, k.notes]
		return t
	var id: String = order[i]
	var sp: Dictionary = SPECIES[id]
	var e: Dictionary = entries[id]
	var t := "[i]%s[/i]\n" % sp.latin
	t += "First documented %s  ·  %s  ·  %s m\n" % [e.time, e.method, DisplayPanel._thousands(float(e.depth)).split(".")[0]]
	if int(e.count) > 1:
		t += "Sightings: %d  ·  latest photograph %s\n" % [int(e.count), e.get("last", "")]
	t += "\n" + String(sp.notes)
	return t


func to_dict() -> Dictionary:
	return {"entries": entries, "order": order, "samples": samples}


func from_dict(d: Dictionary) -> void:
	entries = d.get("entries", {})
	order = d.get("order", [])
	samples = d.get("samples", [])
