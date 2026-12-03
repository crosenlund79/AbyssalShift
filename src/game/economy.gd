class_name Economy
extends RefCounted
## O002 stage C: the operation's research funds. A persistent balance in
## credits, a short ledger of income and expenses, the price list (all
## values in config/operation.cfg [economy]) and the two safety valves:
##  - the CO2 scrubber can always be replaced: when the funds do not cover
##    it, the cost becomes an advance repaid from future earnings;
##  - a lost ROV that cannot be replaced from the funds is covered by a
##    loaner ROV: free, but 30 % of payouts are deducted while it is leased.
## The balance never goes negative. No banking, debt or market simulation.

const DEFAULTS := {
	"start_funds": 40000.0,
	"lease_deduction": 0.3,
	"new_rov": 60000.0,
	"part_heat_exchanger": 15000.0,
	"part_solar_platform": 12000.0,
	"part_power_tether": 8000.0,
	"part_rov": 9000.0,
	"part_rov_tether": 6000.0,
	"part_scrubber": 4000.0,
	"routine_factor": 0.5,
	"new_species": 1000.0,      ## first documentation of a catalogued species (data contribution)
	"rare_wildlife": 15000.0,   ## first documentation of a rare visitor (whale, sixgill)
}
## Value of a recovered item, paid when it is shipped topside: [min, max]
## (config keys item_<kind>_min / item_<kind>_max).
const ITEM_VALUES := {
	"nodule": [400, 400], "sulfide": [1500, 3000], "cobalt_crust": [1500, 3000],
	"barite": [4000, 8000], "quartz": [4000, 8000],
	"fossil_slab": [15000, 15000], "chimney_spire": [15000, 15000], "shark_tooth": [15000, 15000],
	"carbonate": [300, 300], "sediment": [150, 150], "rock": [300, 300],
	"lophelia": [800, 800], "glass_sponge": [800, 800], "bamboo_coral": [800, 800], "microbial_mat": [800, 800], "seep_clams": [800, 800],
	"gas_seep": [1000, 1000], "gas_vent": [1000, 1000],
}
const LEDGER_MAX := 60

var balance := 0
var owed := 0             ## scrubber advance still to be repaid from earnings
var lease := false        ## a loaner ROV is in service
var earned := 0
var spent := 0
var ledger: Array = []    ## {t (game min), text, amount (+ income / - expense)}


static func num(key: String) -> float:
	return GameConfig.num("economy", key, DEFAULTS.get(key, 0.0))


func setup() -> void:
	balance = int(num("start_funds"))
	owed = 0
	lease = false
	earned = 0
	spent = 0
	ledger = [{"t": 0.0, "text": "Operating funds for the survey season", "amount": balance}]


## A recovered item's value: deterministic for a given seed (the sample's
## time), within the configured range.
static func item_value(kind: String, seed_v: int) -> int:
	var r: Array = ITEM_VALUES.get(kind, [0, 0])
	var lo := int(GameConfig.num("economy", "item_%s_min" % kind, r[0]))
	var hi := int(GameConfig.num("economy", "item_%s_max" % kind, r[1]))
	if hi <= lo:
		return lo
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	return int(round(rng.randi_range(lo, hi) / 100.0)) * 100


## Replacement part price for an equipment id ("rov" = overhaul kit).
static func part_price(id: String) -> int:
	return int(num("part_" + id))


func can_afford(amount: int) -> bool:
	return amount <= balance


## Pay from the funds; false (nothing paid) when they do not cover it.
func spend(amount: int, text: String, now_min: float) -> bool:
	if amount > balance:
		return false
	balance -= amount
	spent += amount
	_log(now_min, text, -amount)
	return true


## The scrubber: paid if possible, otherwise advanced against future
## earnings. Always succeeds.
func spend_or_advance(amount: int, text: String, now_min: float) -> String:
	if spend(amount, text, now_min):
		return "paid"
	owed += amount
	_log(now_min, text + " (advance, repaid from earnings)", 0)
	return "advance"


## Income: the lease deduction first, then any advance is repaid; the rest
## goes to the balance. Returns the net amount credited.
func earn(amount: int, text: String, now_min: float) -> int:
	var gross := amount
	var deduction := int(round(gross * num("lease_deduction"))) if lease else 0
	var net := gross - deduction
	var repay := mini(owed, net)
	owed -= repay
	net -= repay
	balance += net
	earned += gross
	var note := ""
	if deduction > 0:
		note += "  (loaner ROV lease -%s)" % credits(deduction)
	if repay > 0:
		note += "  (advance repaid %s)" % credits(repay)
	_log(now_min, text + note, net)
	return net


func _log(now_min: float, text: String, amount: int) -> void:
	ledger.append({"t": now_min, "text": text, "amount": amount})
	while ledger.size() > LEDGER_MAX:
		ledger.pop_front()


static func credits(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out + " cr"


func to_dict() -> Dictionary:
	return {"balance": balance, "owed": owed, "lease": lease, "earned": earned, "spent": spent, "ledger": ledger}


func from_dict(d: Dictionary) -> void:
	if d.is_empty():
		setup()
		return
	balance = maxi(0, int(d.get("balance", num("start_funds"))))
	owed = maxi(0, int(d.get("owed", 0)))
	lease = bool(d.get("lease", false))
	earned = int(d.get("earned", 0))
	spent = int(d.get("spent", 0))
	ledger = (d.get("ledger", []) as Array).duplicate(true)
