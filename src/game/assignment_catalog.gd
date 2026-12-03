class_name AssignmentCatalog
extends RefCounted
## O002 stage B: the curated research assignments, about six per site, from
## the survey operation's science teams (fictional; Japanese personnel).
## Rewards are in credits (config [economy] scales none of these; they are
## data). Objectives:
##   species  - photograph `count` different catalogued species of the site
##              (or one of `ids`)
##   feature  - photograph the geological features `ids`
##   station  - log a reading at the monitoring stations `ids` (hold the ROV or
##              the diver within 3 m for a few seconds)
##   recover  - bring `count` samples of `kinds` aboard (ROV basket, gas
##              sampler, or a diver at the 100 m site)
## physical: the reward is paid once the recovered items are shipped topside
## (digital results are paid on completion). repeatable: a routine survey,
## offered again after completion at the reduced routine rate. bonus: rare
## wildlife only - never required.

const TEMPLATES := {
	"photo_survey": "Biological photo survey",
	"bio_sample": "Biological sample recovery",
	"geo_survey": "Geological survey",
	"mineral": "Mineral recovery",
	"gas": "Gas sampling",
	"monitoring": "Environmental monitoring",
	"investigation": "Special investigation",
	"routine": "Routine survey",
}

const OFFERS := {
	Scenario.SHELF: [
		{"id": "A-PH1", "template": "photo_survey", "title": "Shelf fish census", "jp": "魚類調査",
			"contact": "Dr. Haruka Ishida, benthic ecology",
			"brief": "Photograph three of the catalogued species around the rig - dome, ROV camera or diving. We are comparing this shelf with the Izu mainland transects.",
			"reward": 8000, "physical": false, "repeatable": true,
			"objectives": [{"type": "species", "count": 3, "text": "Photograph 3 different catalogued species"}],
			"bonus": {"ids": ["minke"], "reward": 3000, "text": "Bryde's whale photographed"}},
		{"id": "A-EM1", "template": "monitoring", "title": "Benthic station readings", "jp": "環境モニタリング",
			"contact": "Ren Sato, monitoring",
			"brief": "Log readings at monitoring stations M1 and M2 (yellow tripods). Hold the ROV or yourself within three metres until the logger answers.",
			"reward": 7000, "physical": false, "repeatable": true,
			"objectives": [{"type": "station", "ids": ["M1", "M2"], "text": "Readings at M1 and M2"}]},
		{"id": "A-GS1", "template": "geo_survey", "title": "Cold seep reconnaissance", "jp": "湧水域の偵察",
			"contact": "Dr. Aiko Tanabe, marine geology",
			"brief": "Photograph the seep south-west of the rig: the bacterial mat, the carbonate crust and the bubble stream.",
			"reward": 14000, "physical": false,
			"objectives": [{"type": "feature", "ids": ["seep_mat", "seep_carbonate", "seep_vent"], "text": "Photograph mat, carbonate crust and bubble stream"}]},
		{"id": "A-BS1", "template": "bio_sample", "title": "Seep microbial mat", "jp": "微生物マット採取",
			"contact": "Dr. Haruka Ishida, benthic ecology",
			"brief": "One scrape of the bacterial mat at stake S2. A diver can take it by hand; the ROV claw works too.",
			"reward": 12000, "physical": true,
			"objectives": [{"type": "recover", "kinds": ["microbial_mat"], "count": 1, "text": "Recover a microbial mat sample (S2)"}]},
		{"id": "A-MN1", "template": "mineral", "title": "Seep barite and carbonate", "jp": "重晶石と炭酸塩",
			"contact": "Dr. Aiko Tanabe, marine geology",
			"brief": "Barite crystals from stake S1 and a piece of seep carbonate from S3, for fluid-history dating.",
			"reward": 14000, "physical": true,
			"objectives": [{"type": "recover", "kinds": ["barite"], "count": 1, "text": "Recover barite crystals (S1)"}, {"type": "recover", "kinds": ["carbonate"], "count": 1, "text": "Recover seep carbonate (S3)"}]},
		{"id": "A-GA1", "template": "gas", "title": "Seep gas", "jp": "湧出ガス採取",
			"contact": "Kenji Morimoto, geochemistry",
			"brief": "Fill a bottle at the bubble stream with the ROV's gas sampler [V] - nozzle within two metres of the seep.",
			"reward": 18000, "physical": true,
			"objectives": [{"type": "recover", "kinds": ["gas_seep"], "count": 1, "text": "Recover a seep gas sample"}]},
		{"id": "A-IN1", "template": "investigation", "title": "Is the seep waking up?", "jp": "湧水活動の調査",
			"contact": "Kenji Morimoto, geochemistry",
			"brief": "Fishermen report bubbles at the surface. Photograph the bubble stream, read both stations and bring back seep clam shells from S4.",
			"reward": 26000, "physical": true,
			"objectives": [{"type": "feature", "ids": ["seep_vent"], "text": "Photograph the bubble stream"}, {"type": "station", "ids": ["M1", "M2"], "text": "Readings at M1 and M2"}, {"type": "recover", "kinds": ["seep_clams"], "count": 1, "text": "Recover seep clam shells (S4)"}]},
	],
	Scenario.DEEP: [
		{"id": "B-PH1", "template": "photo_survey", "title": "Bathyal fauna census", "jp": "深海生物調査",
			"contact": "Dr. Haruka Ishida, benthic ecology",
			"brief": "Photograph three catalogued species at 1,500 m. Lights help; the sponges and corals do not swim away.",
			"reward": 9000, "physical": false, "repeatable": true,
			"objectives": [{"type": "species", "count": 3, "text": "Photograph 3 different catalogued species"}],
			"bonus": {"ids": ["sixgill"], "reward": 3000, "text": "Sixgill shark photographed"}},
		{"id": "B-EM1", "template": "monitoring", "title": "Vent temperature loggers", "jp": "熱水温度記録",
			"contact": "Ren Sato, monitoring",
			"brief": "Download the loggers at M1 (by the vent field) and M2 (reference station).",
			"reward": 7000, "physical": false, "repeatable": true,
			"objectives": [{"type": "station", "ids": ["M1", "M2"], "text": "Readings at M1 and M2"}]},
		{"id": "B-GS1", "template": "geo_survey", "title": "Vent field mapping", "jp": "熱水域マッピング",
			"contact": "Dr. Aiko Tanabe, marine geology",
			"brief": "Photograph the chimney cluster, the barite mound and the shimmering orifice at the top of the tallest spire.",
			"reward": 16000, "physical": false,
			"objectives": [{"type": "feature", "ids": ["chimneys", "barite_mound", "shimmer"], "text": "Photograph chimneys, barite mound and orifice"}]},
		{"id": "B-MN1", "template": "mineral", "title": "Massive sulfide samples", "jp": "塊状硫化物",
			"contact": "Dr. Aiko Tanabe, marine geology",
			"brief": "Two pieces of chimney sulfide from the talus at stakes V1 and V2.",
			"reward": 15000, "physical": true,
			"objectives": [{"type": "recover", "kinds": ["sulfide"], "count": 2, "text": "Recover 2 massive sulfide samples (V1, V2)"}]},
		{"id": "B-GA1", "template": "gas", "title": "Vent fluid gas", "jp": "熱水ガス採取",
			"contact": "Kenji Morimoto, geochemistry",
			"brief": "Climb the ROV to the orifice of the tallest chimney and fill a bottle with the gas sampler [V].",
			"reward": 22000, "physical": true,
			"objectives": [{"type": "recover", "kinds": ["gas_vent"], "count": 1, "text": "Recover a vent fluid gas sample"}]},
		{"id": "B-BS1", "template": "bio_sample", "title": "Sponge and coral archive", "jp": "海綿とサンゴ",
			"contact": "Dr. Haruka Ishida, benthic ecology",
			"brief": "Loose glass sponge spicules and a dead bamboo coral segment from below the colonies - nothing living.",
			"reward": 14000, "physical": true,
			"objectives": [{"type": "recover", "kinds": ["glass_sponge"], "count": 1, "text": "Recover glass sponge spicules"}, {"type": "recover", "kinds": ["bamboo_coral"], "count": 1, "text": "Recover a bamboo coral fragment"}]},
		{"id": "B-IN1", "template": "investigation", "title": "Seamount crust and vent cavity", "jp": "コバルトリッチクラスト",
			"contact": "Dr. Aiko Tanabe, marine geology",
			"brief": "Photograph the crust outcrop on the mound to port, then recover crust from V4 and the quartz cluster from V3.",
			"reward": 30000, "physical": true,
			"objectives": [{"type": "feature", "ids": ["crust_outcrop"], "text": "Photograph the crust outcrop"}, {"type": "recover", "kinds": ["cobalt_crust"], "count": 1, "text": "Recover cobalt-rich crust (V4)"}, {"type": "recover", "kinds": ["quartz"], "count": 1, "text": "Recover the quartz-barite cluster (V3)"}]},
	],
	Scenario.ABYSSAL: [
		{"id": "C-PH1", "template": "photo_survey", "title": "Abyssal plain fauna", "jp": "深海平原の生物",
			"contact": "Dr. Haruka Ishida, benthic ecology",
			"brief": "Photograph three catalogued species on the plain. Patience: life is sparse at 6,000 m.",
			"reward": 10000, "physical": false, "repeatable": true,
			"objectives": [{"type": "species", "count": 3, "text": "Photograph 3 different catalogued species"}]},
		{"id": "C-EM1", "template": "monitoring", "title": "Trench-edge stations", "jp": "海溝縁の観測",
			"contact": "Ren Sato, monitoring",
			"brief": "Readings at M1 on the plain and M2 at the trench edge.",
			"reward": 8000, "physical": false, "repeatable": true,
			"objectives": [{"type": "station", "ids": ["M1", "M2"], "text": "Readings at M1 and M2"}]},
		{"id": "C-MN1", "template": "mineral", "title": "Nodule collection", "jp": "マンガン団塊",
			"contact": "Dr. Aiko Tanabe, marine geology",
			"brief": "Four manganese nodules from the plain - survey plot N1 has the best ones. Several trips are fine.",
			"reward": 12000, "physical": true,
			"objectives": [{"type": "recover", "kinds": ["nodule"], "count": 4, "text": "Recover 4 manganese nodules"}]},
		{"id": "C-GS1", "template": "geo_survey", "title": "Trench edge survey", "jp": "海溝縁の調査",
			"contact": "Dr. Aiko Tanabe, marine geology",
			"brief": "Photograph the seep near the trench edge, the terrace outcrop below the edge and nodule plot N1.",
			"reward": 18000, "physical": false,
			"objectives": [{"type": "feature", "ids": ["trench_seep", "terrace", "nodule_plot"], "text": "Photograph seep, terrace and nodule plot"}]},
		{"id": "C-GA1", "template": "gas", "title": "Trench-edge seep gas", "jp": "海溝縁のガス",
			"contact": "Kenji Morimoto, geochemistry",
			"brief": "A weak seep near the trench edge. Fill a bottle with the gas sampler [V].",
			"reward": 25000, "physical": true,
			"objectives": [{"type": "recover", "kinds": ["gas_seep"], "count": 1, "text": "Recover a seep gas sample"}]},
		{"id": "C-BS1", "template": "bio_sample", "title": "Mat at 6,000 metres", "jp": "超深海の微生物",
			"contact": "Dr. Haruka Ishida, benthic ecology",
			"brief": "A scrape of the microbial mat at stake T1, beside the trench-edge seep.",
			"reward": 16000, "physical": true,
			"objectives": [{"type": "recover", "kinds": ["microbial_mat"], "count": 1, "text": "Recover a microbial mat sample (T1)"}]},
		{"id": "C-IN1", "template": "investigation", "title": "Terrace crust investigation", "jp": "段丘クラストの調査",
			"contact": "Dr. Aiko Tanabe, marine geology",
			"brief": "Photograph the terrace below the trench edge, recover crust from T2 and read station M2.",
			"reward": 35000, "physical": true,
			"objectives": [{"type": "feature", "ids": ["terrace"], "text": "Photograph the terrace outcrop"}, {"type": "recover", "kinds": ["cobalt_crust"], "count": 1, "text": "Recover cobalt-rich crust (T2)"}, {"type": "station", "ids": ["M2"], "text": "Reading at M2"}]},
	],
}


static func offers(site: int) -> Array:
	return OFFERS.get(site, [])


static func find(id: String) -> Dictionary:
	for site in OFFERS:
		for o in OFFERS[site]:
			if o.id == id:
				return o
	return {}
