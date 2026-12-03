class_name Journal
extends RefCounted
## Research journal: a fixed reference catalogue of the organisms at the
## three Izu-Ogasawara sites (O002: regional species; ids unchanged so O001
## journals load as they are) (predefined scientific notes; nothing is
## generated), the operator's documented sightings with their photographs,
## and the samples the ROV brought back. Pure data; saved with the shift.

## id -> name, latin, site (Scenario), notes. Ordered by site.
const SPECIES := {
	"herring": {"name": "Japanese jack mackerel", "latin": "Trachurus japonicus", "site": 0,
		"notes": "Schooling carangid of the Kuroshio shelf (aji). Schools tighten and turn as one when a light or a predator approaches; the bony scutes along the lateral line catch the floodlights. Feeds on zooplankton and moves up and down with the light."},
	"saithe": {"name": "Japanese amberjack", "latin": "Seriola quinqueradiata", "site": 0,
		"notes": "Fast, streamlined jack (buri) hunting in loose groups over the reef patches, a yellow stripe along the flank. Follows the warm water north and south along the arc; preys on jack mackerel and squid around any structure, the rig included."},
	"cod": {"name": "Red tilefish", "latin": "Branchiostegus japonicus", "site": 0,
		"notes": "Pink-red demersal fish (amadai) with a steep forehead, living alone over mud and sand where it digs burrows. Slow and unafraid near the bottom unless disturbed by sudden light; a prized catch around the Izu Islands."},
	"thornback_ray": {"name": "Red stingray", "latin": "Hemitrygon akajei", "site": 0,
		"notes": "Stingray of sandy and muddy bottoms, brown above with orange margins below. Rests partly buried and glides off with slow undulations of the pectoral discs when approached. A venomous spine on the tail: give it room when diving."},
	"lions_mane": {"name": "Nozaki's jellyfish", "latin": "Cyanea nozakii", "site": 0,
		"notes": "Large scyphozoan jellyfish of East Asian waters trailing a dense curtain of stinging tentacles. Drifts with the current; juvenile fish sometimes shelter among the tentacles. Do not approach while diving."},
	"lophelia": {"name": "Japanese red coral", "latin": "Corallium japonicum", "site": 0,
		"notes": "Precious octocoral (aka-sango) of the Izu and Ogasawara Islands, growing a few millimetres a year as red trees on rock among white and orange stony corals. Colonies here are centuries old and protected: record and photograph, take nothing living."},
	"minke": {"name": "Bryde's whale", "latin": "Balaenoptera brydei", "site": 0,
		"notes": "Tropical and warm-temperate rorqual of the Kuroshio with three ridges on the rostrum; adults reach about fourteen metres, the young animal seen here about eight. Passes the rig now and then while following schools of fish; curious about stationary objects. Record the time of every sighting."},
	"grenadier": {"name": "Pacific grenadier", "latin": "Coryphaenoides acrolepis", "site": 1,
		"notes": "Rattail of the North Pacific slope. Hangs head-down over the ooze with a long tapering tail, feeding on small crustaceans and carrion. Slow-growing and long-lived."},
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
	"snailfish": {"name": "Izu-Ogasawara snailfish", "latin": "Pseudoliparis belyaevi", "site": 2,
		"notes": "Pale, tadpole-shaped snailfish with soft gelatinous flesh and no scales, adapted to extreme pressure. This genus holds the depth record for fishes, filmed below 8,000 m in the Izu-Ogasawara Trench. Feeds on amphipods."},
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
	"lophelia": {"name": "Coral rubble fragment", "notes": "Dead coral rubble from below a reef patch (nothing living taken; red coral is never sampled): growth bands and associated fauna."},
	"glass_sponge": {"name": "Glass sponge spicules", "notes": "Loose silica spicules from the sediment around a glass sponge."},
	"bamboo_coral": {"name": "Bamboo coral fragment", "notes": "A broken-off, dead segment found below a colony: growth-ring dating."},
	# O002 geology and seep / vent samples
	"barite": {"name": "Barite crystals", "notes": "Bladed barium-sulphate crystals precipitated where seep fluids meet sea water: a record of past fluid flow."},
	"quartz": {"name": "Quartz-barite crystal cluster", "notes": "Clear quartz and barite grown in a cavity of the vent mound: fluid temperature from inclusions."},
	"sulfide": {"name": "Massive sulfide", "notes": "Heavy chimney sulfide (sphalerite, galena, chalcopyrite with barite): metal content and growth history of the vent."},
	"cobalt_crust": {"name": "Cobalt-rich crust", "notes": "Ferromanganese crust grown over rock at a millimetre per million years: cobalt, nickel and rare-earth content."},
	"carbonate": {"name": "Seep carbonate", "notes": "Authigenic carbonate cemented by methane-oxidising microbes: isotopes date the seep's activity."},
	"microbial_mat": {"name": "Microbial mat sample", "notes": "Scraped mat of sulphur-oxidising bacteria with the sediment beneath: chemosynthetic community analysis."},
	"seep_clams": {"name": "Seep clam shells", "notes": "Empty vesicomyid clam shells from the seep margin (no live animals taken): shell chemistry and age."},
	"gas_seep": {"name": "Seep gas sample", "notes": "Pressure-tight bottle of seep gas: methane origin from carbon and hydrogen isotopes."},
	"gas_vent": {"name": "Vent fluid gas sample", "notes": "Pressure-tight bottle of fluid from the vent orifice: dissolved gases and temperature history."},
	# rare finds (one per site)
	"fossil_slab": {"name": "Fossil seep slab (rare find)", "notes": "Carbonate slab packed with fossil seep clams: an older seep, active long before this one."},
	"chimney_spire": {"name": "Intact chimney spire (rare find)", "notes": "A toppled, unbroken sulfide spire with its inner conduits preserved: the whole growth sequence in one piece."},
	"shark_tooth": {"name": "Shark-tooth nodule (rare find)", "notes": "A manganese nodule grown around a fossil shark tooth, its nucleus visible at a broken edge."},
}
const RARE_SAMPLES := ["fossil_slab", "chimney_spire", "shark_tooth"]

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
