class_name PersonalProps
extends RefCounted
## VP004 "lived in": the operator's own belongings and the traces of routine
## - a well-loved plush rabbit, slippers, a knitted throw, a hoodie from the
## support ship, storage crates, a clip fan, a hanging pothos, a wall clock,
## a portable cassette deck with a stack of tapes, window charms, mugs, notes
## and tools left out. Modelled like RigProps kinds (MeshKit, local frame
## front +Z, floor y = 0) and spawned through RigProps.spawn. Moving parts
## (fan head and blades, clock hands, cassette hubs, charms) are separate
## kinds so AmbientMotion can turn them.

const INK := Color(0.08, 0.12, 0.38)          ## ballpoint
const PENCIL := Color(0.22, 0.22, 0.24)
const NOTE := Color(0.98, 0.88, 0.36)          ## sticky note
const WOOL := Color(0.68, 0.5, 0.2)            ## mustard knit
const CREAM := Color(0.9, 0.86, 0.76)


## Handwriting (Ink Free / Segoe Print on Windows; a plain fallback elsewhere).
static func hand(d: Array, t: Transform3D, s: String, px: int = 26, ink := INK, width_m := 0.0) -> void:
	d.append(["label", s, t, px, ink, width_m / 0.00045 if width_m > 0.0 else 0.0, "hand"])


## A sticky note with a line or two of handwriting; `t` = note centre, +Z out.
static func sticky(k: MeshKit, d: Array, t: Transform3D, s: String, color := NOTE, px: int = 20) -> void:
	k.push(t)
	k.box(Vector3(0, 0, 0.0006), Vector3(0.062, 0.062, 0.0012), "paper", color, 0.0)
	k.box(Vector3(0, 0.026, 0.0011), Vector3(0.062, 0.01, 0.0004), "paper", color * Color(0.94, 0.93, 0.9), 0.0)
	k.pop()
	hand(d, t * Transform3D(Basis.IDENTITY, Vector3(0, -0.004, 0.0016)), s, px, INK, 0.056)


# --- quarters --------------------------------------------------------------------

## A plush rabbit sitting up, legs forward: worn off-white fur, one ear
## flopped, button eyes, a faded ribbon. Base at y = 0, faces +Z.
static func _bunny(k: MeshKit, d: Array) -> void:
	var fur := Color(0.8, 0.76, 0.7)
	var pale := Color(0.9, 0.87, 0.82)
	var pink := Color(0.84, 0.64, 0.6)
	k.ellipsoid(Vector3(0, 0.085, 0), Vector3(0.072, 0.088, 0.066), "fabric", fur, Basis.IDENTITY, 22)
	k.ellipsoid(Vector3(0, 0.08, 0.034), Vector3(0.05, 0.062, 0.036), "fabric", pale, Basis.IDENTITY, 18)
	for s in [-1.0, 1.0]:
		k.ellipsoid(Vector3(s * 0.048, 0.036, 0.008), Vector3(0.036, 0.033, 0.052), "fabric", fur)
		k.ellipsoid(Vector3(s * 0.046, 0.019, 0.076), Vector3(0.027, 0.019, 0.046), "fabric", fur, Basis(Vector3.UP, s * 0.18))
		k.ellipsoid(Vector3(s * 0.052, 0.021, 0.119), Vector3(0.017, 0.012, 0.006), "fabric", pink.lerp(pale, 0.5), Basis(Vector3.UP, s * 0.18), 12)
		k.ellipsoid(Vector3(s * 0.062, 0.108, 0.046), Vector3(0.02, 0.046, 0.022), "fabric", fur, Basis(Vector3.RIGHT, -0.55) * Basis(Vector3.BACK, s * 0.3))
	# head with cheeks, nose, stitched mouth and button eyes
	k.ellipsoid(Vector3(0, 0.215, 0.012), Vector3(0.066, 0.058, 0.06), "fabric", fur, Basis.IDENTITY, 22)
	for s in [-1.0, 1.0]:
		k.ellipsoid(Vector3(s * 0.02, 0.196, 0.058), Vector3(0.026, 0.02, 0.018), "fabric", pale, Basis.IDENTITY, 14)
		k.sphere(Vector3(s * 0.03, 0.226, 0.062), 0.0085, "plastic", Color(0.05, 0.035, 0.03), 12)
		k.sphere(Vector3(s * 0.03 + 0.003, 0.229, 0.069), 0.002, "plastic", Color(0.8, 0.8, 0.8), 6)
	k.ellipsoid(Vector3(0, 0.207, 0.074), Vector3(0.009, 0.006, 0.005), "fabric", Color(0.58, 0.36, 0.36), Basis.IDENTITY, 10)
	k.tube(PackedVector3Array([Vector3(0, 0.201, 0.0752), Vector3(0, 0.19, 0.0738)]), 0.0011, "fabric", Color(0.3, 0.2, 0.2), 4)
	# ears: the left stands, the right has flopped over long ago
	var bl := Basis(Vector3.BACK, 0.22) * Basis(Vector3.RIGHT, -0.18)
	var el := Vector3(-0.028, 0.258, 0.0) + bl * Vector3(0, 0.072, 0)
	k.ellipsoid(el, Vector3(0.024, 0.08, 0.011), "fabric", fur, bl)
	k.ellipsoid(el + bl * Vector3(0, 0.004, 0.0065), Vector3(0.014, 0.06, 0.006), "fabric", pink, bl)
	var br := Basis(Vector3.BACK, -1.72) * Basis(Vector3.RIGHT, 0.25)
	var er := Vector3(0.03, 0.258, 0.0) + br * Vector3(0, 0.07, 0)
	k.ellipsoid(er, Vector3(0.024, 0.078, 0.011), "fabric", fur, br)
	k.ellipsoid(er + br * Vector3(0, 0.004, 0.0065), Vector3(0.014, 0.058, 0.006), "fabric", pink, br)
	k.ellipsoid(Vector3(0, 0.05, -0.066), Vector3(0.026, 0.025, 0.02), "fabric", pale, Basis.IDENTITY, 12)
	# faded ribbon and bow
	k.torus(Vector3(0, 0.166, 0.008), Vector3.UP, 0.05, 0.0055, "fabric", Color(0.6, 0.24, 0.22), 24, 6)
	for s in [-1.0, 1.0]:
		k.ellipsoid(Vector3(s * 0.014, 0.168, 0.06), Vector3(0.014, 0.009, 0.005), "fabric", Color(0.6, 0.24, 0.22), Basis(Vector3.BACK, s * 0.4), 10)
	k.sphere(Vector3(0, 0.168, 0.062), 0.0055, "fabric", Color(0.55, 0.2, 0.18), 8)
	# a darned patch on one haunch
	k.ellipsoid(Vector3(0.068, 0.05, 0.03), Vector3(0.004, 0.018, 0.02), "fabric", Color(0.5, 0.56, 0.62), Basis(Vector3.UP, -0.5), 10)


## Felt slippers, kicked off askew.
static func _slippers(k: MeshKit, d: Array) -> void:
	_slipper(k, Vector3(-0.075, 0, 0.0), 0.12)
	_slipper(k, Vector3(0.085, 0, 0.05), -0.34)


static func _slipper(k: MeshKit, base: Vector3, yaw: float) -> void:
	var felt := Color(0.3, 0.34, 0.42)
	var fleece := Color(0.8, 0.76, 0.68)
	k.push(Transform3D(Basis(Vector3.UP, yaw), base))
	k.box(Vector3(0, 0.011, 0), Vector3(0.095, 0.022, 0.265), "rubber", Color(0.22, 0.19, 0.16), 0.01)
	k.box(Vector3(0, 0.026, -0.01), Vector3(0.086, 0.012, 0.24), "fabric", fleece, 0.006)
	k.ellipsoid(Vector3(0, 0.03, 0.05), Vector3(0.05, 0.046, 0.086), "fabric", felt, Basis.IDENTITY, 18)
	k.ellipsoid(Vector3(0, 0.061, -0.024), Vector3(0.05, 0.015, 0.022), "fabric", fleece, Basis.IDENTITY, 14)
	k.ellipsoid(Vector3(0, 0.032, -0.108), Vector3(0.045, 0.024, 0.026), "fabric", felt, Basis.IDENTITY, 12)
	k.pop()


## Paperback left face down, open at the spine (a tent), with a pencil.
static func _open_book(k: MeshKit, d: Array) -> void:
	var cover := Color(0.18, 0.32, 0.3)
	for s in [-1.0, 1.0]:
		var b := Basis(Vector3.BACK, s * 0.22)
		var c := Vector3(s * 0.056, 0.014, 0)
		k.box(c, Vector3(0.11, 0.003, 0.178), "paper", cover, 0.001, b)
		k.box(c + b * Vector3(0, -0.006, 0), Vector3(0.106, 0.009, 0.172), "paper", Color(0.93, 0.9, 0.82), 0.001, b)
	k.box(Vector3(0, 0.026, 0), Vector3(0.012, 0.004, 0.178), "paper", cover * Color(0.8, 0.8, 0.8), 0.001)
	var cbs := Basis(Vector3.BACK, 0.22)
	RigProps.text(d, Transform3D(cbs * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.056, 0.014, 0) + cbs * Vector3(0, 0.0018, 0)), "THE SILENT\nWORLD", 22, Color(0.9, 0.85, 0.6))
	k.cyl(Vector3(-0.16, 0.004, -0.06), Vector3(-0.08, 0.004, 0.06), 0.0035, "paint", Color(0.85, 0.65, 0.15), 6)


## Stacked storage crates with lids and handwritten labels; a folded jumper
## and a few books on top.
static func _crates(k: MeshKit, d: Array) -> void:
	var blue := Color(0.36, 0.44, 0.52)
	for i in 2:
		var y := 0.0 + i * 0.29
		k.box(Vector3(0, y + 0.13, 0), Vector3(0.4, 0.26, 0.3), "plastic", blue, 0.012)
		k.box(Vector3(0, y + 0.268, 0), Vector3(0.415, 0.022, 0.315), "plastic", blue * Color(0.85, 0.85, 0.85), 0.008)
		for s in [-1.0, 1.0]:
			k.box(Vector3(s * 0.2, y + 0.2, 0), Vector3(0.006, 0.03, 0.12), "plastic", Color(0.1, 0.1, 0.12), 0.004)
		k.box(Vector3(0, y + 0.14, 0.151), Vector3(0.16, 0.06, 0.002), "paper", Color(0.92, 0.9, 0.82), 0.0)
		k.box(Vector3(0, y + 0.172, 0.1515), Vector3(0.17, 0.012, 0.001), "paper", Color(0.85, 0.82, 0.7), 0.0)
		hand(d, Transform3D(Basis(Vector3.BACK, 0.03 - i * 0.05), Vector3(0, y + 0.138, 0.1532)), ["BOOKS + OLD LOGS", "LETTERS / PHOTOS\ndon't squash"][i], 22, Color(0.08, 0.08, 0.1), 0.15)
	# folded jumper: cable-knit, slightly slumped
	var top := 0.58
	k.box(Vector3(-0.04, top + 0.035, 0.0), Vector3(0.28, 0.07, 0.24), "fabric", Color(0.55, 0.2, 0.17), 0.03, Basis(Vector3.UP, 0.12))
	for i in 3:
		k.box(Vector3(-0.1 + i * 0.06, top + 0.071, 0.0), Vector3(0.02, 0.006, 0.22), "fabric", Color(0.5, 0.18, 0.15), 0.003, Basis(Vector3.UP, 0.12))
	k.ellipsoid(Vector3(-0.17, top + 0.04, 0.03), Vector3(0.03, 0.035, 0.1), "fabric", Color(0.55, 0.2, 0.17), Basis(Vector3.UP, 0.12))
	var y0 := top
	for i in 3:
		var bh := 0.028 + 0.006 * i
		k.box(Vector3(0.12, y0 + bh * 0.5, 0.0), Vector3(0.13, bh, 0.19), "paper", [Color(0.7, 0.62, 0.45), Color(0.2, 0.25, 0.38), Color(0.55, 0.15, 0.12)][i], 0.003, Basis(Vector3.UP, -0.1 + i * 0.13))
		y0 += bh


## R/V Meridian dive-team hoodie hung by its collar loop from a hook, the
## hood folded down behind (origin at the hook, front +Z). Light heather so
## it never reads as a figure in a dark corner.
static func _hoodie(k: MeshKit, d: Array) -> void:
	var heather := Color(0.6, 0.59, 0.55)
	var rib := heather * Color(0.88, 0.88, 0.88)
	k.cyl(Vector3(0, 0, -0.05), Vector3(0, 0.0, 0.02), 0.006, "chrome", RigProps.STEEL, 8)
	k.tube(MeshKit.bend([Vector3(-0.02, -0.05, 0.0), Vector3(0, 0.0, 0.012), Vector3(0.02, -0.05, 0.0)], 0.01), 0.003, "fabric", rib, 4)
	# hood folded flat behind the shoulders
	k.ellipsoid(Vector3(0, -0.14, -0.038), Vector3(0.12, 0.1, 0.02), "fabric", rib, Basis.IDENTITY, 16)
	k.ellipsoid(Vector3(0, -0.075, 0.0), Vector3(0.07, 0.02, 0.03), "fabric", heather, Basis.IDENTITY, 12)
	k.box(Vector3(0, -0.36, 0.0), Vector3(0.36, 0.5, 0.06), "fabric", heather, 0.028)
	k.box(Vector3(0, -0.62, 0.0), Vector3(0.34, 0.06, 0.058), "fabric", rib, 0.02)
	for s in [-1.0, 1.0]:
		k.ellipsoid(Vector3(s * 0.15, -0.13, 0.0), Vector3(0.07, 0.035, 0.034), "fabric", heather, Basis(Vector3.BACK, s * -0.35))
		k.ellipsoid(Vector3(s * 0.2, -0.38, 0.0), Vector3(0.044, 0.23, 0.036), "fabric", heather, Basis(Vector3.BACK, s * -0.05))
		k.ellipsoid(Vector3(s * 0.21, -0.62, 0.0), Vector3(0.035, 0.028, 0.032), "fabric", rib, Basis.IDENTITY, 12)
		k.tube(MeshKit.bend([Vector3(s * 0.03, -0.1, 0.03), Vector3(s * 0.032, -0.18, 0.034), Vector3(s * 0.04, -0.25, 0.032)], 0.02), 0.0028, "fabric", Color(0.9, 0.9, 0.88), 4)
		k.cyl(Vector3(s * 0.04, -0.25, 0.032), Vector3(s * 0.041, -0.27, 0.032), 0.0038, "metal", RigProps.STEEL, 6)
	k.box(Vector3(0, -0.48, 0.032), Vector3(0.22, 0.12, 0.006), "fabric", heather * Color(1.04, 1.04, 1.04), 0.004)
	RigProps.text(d, Transform3D(Basis.IDENTITY, Vector3(0, -0.24, 0.0305)), "R/V MERIDIAN\nDIVE TEAM", 30, Color(0.15, 0.2, 0.32))


## A string of warm bulbs between hooks (the cable and bulbs are built by
## Station along the hull; this is one bulb with its socket for reuse).
static func _bulb(k: MeshKit, d: Array) -> void:
	k.cyl(Vector3(0, 0, 0), Vector3(0, -0.012, 0), 0.0045, "plastic", Color(0.1, 0.1, 0.1), 8)
	k.sphere(Vector3(0, -0.02, 0), 0.0085, "glow", Color(1.0, 0.68, 0.32), 10)


## Insulated water bottle.
static func _bottle(k: MeshKit, d: Array) -> void:
	k.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.036, 0.01), Vector2(0.036, 0.2), Vector2(0.026, 0.23), Vector2(0.024, 0.24)]), "metal", Color(0.3, 0.45, 0.42), 18)
	k.cyl(Vector3(0, 0.24, 0), Vector3(0, 0.275, 0), 0.025, "plastic", Color(0.12, 0.12, 0.12), 16, 0.004)
	k.torus(Vector3(0, 0.285, 0), Vector3.BACK, 0.014, 0.004, "plastic", Color(0.12, 0.12, 0.12), 12, 5)


# --- living area ------------------------------------------------------------------

## Clip fan screwed to the bulkhead: the wall bracket and the swivel yoke
## (the head and blades are separate kinds; the head pivots at (0, 0, 0.11)).
static func _fan_bracket(k: MeshKit, d: Array) -> void:
	var cream := Color(0.86, 0.84, 0.76)
	k.box(Vector3(0, 0, 0.006), Vector3(0.07, 0.11, 0.012), "paint", cream, 0.004)
	k.screws([Vector3(0, 0.04, 0.013), Vector3(0, -0.04, 0.013)], Vector3.BACK, 0.005)
	k.cyl(Vector3(0, -0.02, 0.012), Vector3(0, -0.02, 0.09), 0.012, "chrome", RigProps.STEEL, 12)
	k.cyl(Vector3(0, -0.02, 0.09), Vector3(0, 0.0, 0.11), 0.012, "chrome", RigProps.STEEL, 12)
	k.cyl(Vector3(0, -0.012, 0.11), Vector3(0, 0.0, 0.11), 0.018, "paint", cream, 14)
	k.cable(Vector3(-0.02, -0.05, 0.01), Vector3(-0.06, -0.5, 0.02), 0.04, 0.0035, "rubber", Color(0.85, 0.84, 0.8))


static func _fan_head(k: MeshKit, d: Array) -> void:
	var cream := Color(0.86, 0.84, 0.76)
	var wire := Color(0.75, 0.76, 0.77)
	# yoke from the swivel up and around to the motor
	k.cyl(Vector3(0, 0, 0), Vector3(0, 0.03, 0), 0.016, "paint", cream, 14)
	k.tube(MeshKit.bend([Vector3(-0.07, 0.07, -0.03), Vector3(-0.07, 0.03, -0.03), Vector3(0.07, 0.03, -0.03), Vector3(0.07, 0.07, -0.03)], 0.02), 0.006, "paint", cream, 6)
	for s in [-1.0, 1.0]:
		k.cyl(Vector3(s * 0.07, 0.07, -0.03), Vector3(s * 0.05, 0.07, -0.03), 0.012, "plastic", Color(0.15, 0.15, 0.15), 12)
	# motor housing
	k.lathe(MeshKit._frame(Vector3(0, 0.07, -0.1), Vector3(0, 0.07, 0.0)), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.004), Vector2(0.045, 0.03), Vector2(0.048, 0.075), Vector2(0.03, 0.1)]), "paint", cream, 20)
	k.box(Vector3(0, 0.12, -0.06), Vector3(0.03, 0.012, 0.04), "plastic", Color(0.15, 0.15, 0.15), 0.004)
	# wire guard: rear and front rings, spokes, concentric hoops, badge
	var c := Vector3(0, 0.07, 0.04)
	k.torus(c + Vector3(0, 0, -0.03), Vector3.BACK, 0.115, 0.003, "chrome", wire, 36, 5)
	k.torus(c + Vector3(0, 0, 0.035), Vector3.BACK, 0.105, 0.0025, "chrome", wire, 36, 5)
	k.torus(c + Vector3(0, 0, 0.0), Vector3.BACK, 0.118, 0.004, "chrome", wire, 36, 5)
	for r in [0.04, 0.075]:
		k.torus(c + Vector3(0, 0, 0.045 - r * 0.12), Vector3.BACK, r, 0.0018, "chrome", wire, 24, 4)
	for i in 16:
		var a := TAU * i / 16.0
		var dir := Vector3(cos(a), sin(a), 0)
		k.tube(PackedVector3Array([c + dir * 0.02 + Vector3(0, 0, 0.05), c + dir * 0.07 + Vector3(0, 0, 0.045), c + dir * 0.105 + Vector3(0, 0, 0.035), c + dir * 0.118]), 0.0015, "chrome", wire, 4)
		k.tube(PackedVector3Array([c + dir * 0.118, c + dir * 0.115 + Vector3(0, 0, -0.03), c + dir * 0.05 + Vector3(0, 0, -0.04)]), 0.0015, "chrome", wire, 4)
	k.cyl(c + Vector3(0, 0, 0.047), c + Vector3(0, 0, 0.052), 0.022, "paint", cream, 16)
	RigProps.text(d, Transform3D(Basis.IDENTITY, c + Vector3(0, 0, 0.0525)), "AIRE", 18, Color(0.55, 0.15, 0.1))


## Three pitched blades on a hub; spins about local Z.
static func _fan_blades(k: MeshKit, d: Array) -> void:
	k.cyl(Vector3(0, 0, -0.012), Vector3(0, 0, 0.01), 0.02, "plastic", Color(0.8, 0.79, 0.72), 14, 0.004)
	for i in 3:
		var a := TAU * i / 3.0
		k.ellipsoid(Basis(Vector3.BACK, a) * Vector3(0.058, 0, 0), Vector3(0.048, 0.03, 0.0018), "plastic", Color(0.62, 0.72, 0.74), Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, 0.42), 12)


## Macramé hanger with an enamel pot (static part of the hanging plant).
static func _plant_hanger(k: MeshKit, d: Array) -> void:
	k.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.06, 0.01), Vector2(0.08, 0.12), Vector2(0.085, 0.13), Vector2(0.078, 0.13), Vector2(0.074, 0.115), Vector2(0.0, 0.115)]), "plastic", Color(0.88, 0.86, 0.8), 22)
	k.torus(Vector3(0, 0.128, 0), Vector3.UP, 0.082, 0.004, "plastic", Color(0.15, 0.3, 0.45), 22, 5)
	k.cyl(Vector3(0, 0.1, 0), Vector3(0, 0.112, 0), 0.072, "rubber", Color(0.2, 0.14, 0.1), 18, 0.0)
	var top := Vector3(0, 0.42, 0)
	for i in 3:
		var a := TAU * i / 3.0 + 0.3
		var rim := Vector3(cos(a) * 0.086, 0.06, sin(a) * 0.086)
		var under := Vector3(cos(a) * 0.04, -0.03, sin(a) * 0.04)
		k.tube(PackedVector3Array([under, rim, rim + Vector3(0, 0.07, 0), (rim + Vector3(0, 0.07, 0)).lerp(top, 0.5) + Vector3(cos(a), 0, sin(a)) * 0.01, top]), 0.0028, "fabric", Color(0.86, 0.8, 0.66), 4)
		k.sphere(rim + Vector3(0, 0.08, 0), 0.007, "fabric", Color(0.86, 0.8, 0.66), 8)
	k.torus(top + Vector3(0, 0.012, 0), Vector3.BACK, 0.014, 0.003, "metal", RigProps.BRASS, 12, 5)
	k.cyl(top + Vector3(0, 0.026, 0), top + Vector3(0, 0.08, 0), 0.004, "metal", RigProps.STEEL, 6)
	k.sphere(Vector3(0, -0.04, 0), 0.012, "fabric", Color(0.86, 0.8, 0.66), 8)
	for i in 5:
		var a := i * 1.3
		k.tube(PackedVector3Array([Vector3(0, -0.045, 0), Vector3(cos(a) * 0.012, -0.12 - 0.01 * i, sin(a) * 0.012)]), 0.0018, "fabric", Color(0.86, 0.8, 0.66), 3)


## Golden pothos: vines spilling over the pot rim and trailing down, heart
## leaves with yellow variegation. Origin at the pot (it sways from here).
static func _pothos(k: MeshKit, d: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var greens := [Color(0.2, 0.42, 0.16), Color(0.28, 0.5, 0.18), Color(0.34, 0.52, 0.2), Color(0.24, 0.46, 0.15)]
	var vine := Color(0.36, 0.5, 0.24)
	# a crown of leaves standing out of the soil
	for i in 9:
		var a := i * 2.4
		var r := 0.02 + 0.03 * (i % 3)
		var base := Vector3(cos(a) * r * 0.5, 0.11, sin(a) * r * 0.5)
		var tip := Vector3(cos(a) * (r + 0.05), 0.17 + 0.03 * fmod(i * 0.37, 1.0), sin(a) * (r + 0.05))
		k.tube(PackedVector3Array([base, (base + tip) * 0.5 + Vector3(0, 0.02, 0), tip]), 0.0025, "plastic", vine, 4)
		_leaf(k, tip, Vector3(cos(a), 0.6, sin(a)).normalized(), Vector3(0, 1, 0), 0.045 + 0.01 * (i % 2), greens[i % 4])
	# trailing vines
	for v in 7:
		var a := v * TAU / 7.0 + rng.randf_range(-0.2, 0.2)
		var out := Vector3(cos(a), 0, sin(a))
		var length := rng.randf_range(0.28, 0.62)
		var pts := PackedVector3Array()
		pts.append(out * 0.06 + Vector3(0, 0.11, 0))
		pts.append(out * 0.1 + Vector3(0, 0.13, 0))
		pts.append(out * 0.13 + Vector3(0, 0.06, 0))
		var n := int(length / 0.05)
		var p := out * 0.135 + Vector3(0, 0.0, 0)
		for i in n:
			p += Vector3(rng.randf_range(-0.012, 0.012), -0.05, rng.randf_range(-0.012, 0.012)) + out * 0.006
			pts.append(p)
		k.tube(pts, 0.0022, "plastic", vine, 4)
		for i in range(2, pts.size()):
			if i % 1 == 0:
				var side := out.cross(Vector3.UP).normalized() * (1.0 if i % 2 == 0 else -1.0)
				var nrm := (out * 0.8 + side * 0.4 + Vector3(0, 0.3, 0)).normalized()
				var sz := lerpf(0.05, 0.028, float(i) / pts.size()) * rng.randf_range(0.85, 1.15)
				_leaf(k, pts[i] + side * 0.012, nrm, Vector3(0, -1, 0) + side * 0.5, sz, greens[(i + v) % 4])


## Heart-shaped leaf: two lobes and a tip, a pale streak, at `p` facing `n`.
static func _leaf(k: MeshKit, p: Vector3, n: Vector3, along: Vector3, s: float, c: Color) -> void:
	var z := (along - n * along.dot(n)).normalized()
	var x := n.cross(z).normalized()
	var b := Basis(x, n, z)
	k.ellipsoid(p + b * Vector3(0, 0, s * 0.55), Vector3(s * 0.42, 0.0016, s * 0.55), "plastic", c, b, 10)
	for sd in [-1.0, 1.0]:
		k.ellipsoid(p + b * Vector3(sd * s * 0.2, 0, s * 0.28), Vector3(s * 0.28, 0.0016, s * 0.3), "plastic", c, b, 8)
	k.ellipsoid(p + b * Vector3(s * 0.08, 0.0012, s * 0.5), Vector3(s * 0.08, 0.0008, s * 0.3), "plastic", Color(0.78, 0.74, 0.32), b * Basis(Vector3.UP, 0.25), 6)


## Wall clock (JST, rig and topside time) - case and dial; hands are separate kinds.
static func _clock(k: MeshKit, d: Array) -> void:
	k.lathe(MeshKit._frame(Vector3(0, 0, 0), Vector3(0, 0, 0.045)), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.135, 0.01), Vector2(0.135, 0.04), Vector2(0.125, 0.045), Vector2(0.118, 0.042)]), "paint", Color(0.12, 0.12, 0.13), 40)
	k.cyl(Vector3(0, 0, 0.02), Vector3(0, 0, 0.032), 0.118, "paper", Color(0.94, 0.93, 0.88), 40, 0.0)
	for i in 60:
		var a := TAU * i / 60.0
		var big := i % 5 == 0
		var r := 0.1 if big else 0.105
		k.box(Vector3(sin(a) * r, cos(a) * r, 0.0325), Vector3(0.004 if big else 0.0015, 0.016 if big else 0.006, 0.001), "paint", Color(0.08, 0.08, 0.08), 0.0, Basis(Vector3.BACK, -a))
	RigProps.text(d, Transform3D(Basis.IDENTITY, Vector3(0, 0.045, 0.0335)), "JST", 22, Color(0.15, 0.15, 0.15))
	RigProps.text(d, Transform3D(Basis.IDENTITY, Vector3(0, -0.05, 0.0335)), "SHIP'S TIME", 14, Color(0.4, 0.15, 0.1))
	k.cyl(Vector3(0, 0, 0.032), Vector3(0, 0, 0.042), 0.006, "metal", RigProps.DARK, 10)


static func _clock_hour(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0.025, 0), Vector3(0.008, 0.065, 0.0015), "paint", Color(0.06, 0.06, 0.06), 0.001)


static func _clock_minute(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0.04, 0), Vector3(0.006, 0.098, 0.0015), "paint", Color(0.06, 0.06, 0.06), 0.001)


static func _clock_second(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0.035, 0), Vector3(0.0018, 0.115, 0.001), "paint", Color(0.75, 0.1, 0.06), 0.0)
	k.cyl(Vector3(0, 0, -0.001), Vector3(0, 0, 0.002), 0.005, "paint", Color(0.75, 0.1, 0.06), 10)


## Portable stereo cassette deck (fictional make): speakers, tuner strip,
## piano keys, cassette bay with a mix tape behind the door glass, handle and
## antenna. The two hubs are separate kinds (they turn while it plays).
static func _boombox(k: MeshKit, d: Array) -> void:
	var body := Color(0.15, 0.15, 0.16)
	var silver := Color(0.64, 0.65, 0.66)
	k.box(Vector3(0, 0.105, 0), Vector3(0.46, 0.2, 0.11), "plastic", body, 0.014)
	k.box(Vector3(0, 0.1, 0.0555), Vector3(0.44, 0.176, 0.004), "metal", silver, 0.002)
	for s in [-1.0, 1.0]:
		var sc := Vector3(s * 0.145, 0.095, 0.058)
		k.torus(sc, Vector3.BACK, 0.068, 0.005, "chrome", RigProps.STEEL, 32, 6)
		k.cyl(sc + Vector3(0, 0, -0.001), sc + Vector3(0, 0, 0.002), 0.066, "fabric", Color(0.05, 0.05, 0.055), 32, 0.0)
		for i in 6:
			k.torus(sc + Vector3(0, 0, 0.0025), Vector3.BACK, 0.01 + i * 0.0105, 0.0009, "metal", Color(0.2, 0.2, 0.21), 24, 3)
		k.sphere(sc + Vector3(0, 0, 0.004), 0.012, "plastic", Color(0.1, 0.1, 0.1), 10)
		k.box(Vector3(s * 0.205, 0.012, 0.03), Vector3(0.04, 0.012, 0.04), "rubber", RigProps.BLACK, 0.004)
		k.box(Vector3(s * 0.205, 0.012, -0.03), Vector3(0.04, 0.012, 0.04), "rubber", RigProps.BLACK, 0.004)
	# cassette bay with the tape visible through the door
	var cb := Vector3(0, 0.103, 0.058)
	k.box(cb, Vector3(0.13, 0.086, 0.003), "plastic", Color(0.03, 0.03, 0.03), 0.002)
	k.box(cb + Vector3(0, 0, 0.0015), Vector3(0.104, 0.065, 0.002), "plastic", Color(0.3, 0.27, 0.24), 0.003)
	k.box(cb + Vector3(0, 0.017, 0.0028), Vector3(0.09, 0.026, 0.0008), "paper", Color(0.92, 0.88, 0.78), 0.0)
	k.box(cb + Vector3(0, 0.006, 0.0032), Vector3(0.09, 0.004, 0.0006), "paper", Color(0.9, 0.45, 0.15), 0.0)
	k.box(cb + Vector3(0, -0.012, 0.0028), Vector3(0.062, 0.02, 0.0008), "plastic", Color(0.08, 0.06, 0.05), 0.0)
	k.cyl(cb + Vector3(-0.024, -0.012, 0.0028), cb + Vector3(-0.024, -0.012, 0.0034), 0.0145, "plastic", Color(0.18, 0.11, 0.07), 20, 0.0)
	k.cyl(cb + Vector3(0.024, -0.012, 0.0028), cb + Vector3(0.024, -0.012, 0.0034), 0.0105, "plastic", Color(0.18, 0.11, 0.07), 20, 0.0)
	hand(d, Transform3D(Basis.IDENTITY, cb + Vector3(0, 0.019, 0.0034)), "side A - slow ones", 15, INK, 0.085)
	k.box(cb + Vector3(0, 0, 0.0075), Vector3(0.124, 0.08, 0.002), "glass", Color.WHITE, 0.001)
	for s in [-1.0, 1.0]:
		k.box(cb + Vector3(s * 0.064, 0, 0.007), Vector3(0.006, 0.084, 0.004), "metal", silver, 0.001)
	# tuner strip and level meter
	k.box(Vector3(0, 0.178, 0.0585), Vector3(0.3, 0.02, 0.002), "plastic", Color(0.06, 0.06, 0.06), 0.0)
	RigProps.text(d, Transform3D(Basis.IDENTITY, Vector3(0, 0.178, 0.0598)), "FM 88  92  96  100  104  108 MHz", 14, Color(0.85, 0.8, 0.6))
	k.box(Vector3(0.03, 0.178, 0.0598), Vector3(0.0015, 0.016, 0.0006), "plastic", Color(0.9, 0.2, 0.1), 0.0)
	k.indicator(Vector3(0.12, 0.178, 0.0595), Vector3.BACK, 0.0025, RigProps.LED_R)
	RigProps.text(d, Transform3D(Basis.IDENTITY, Vector3(0, 0.022, 0.0585)), "STEREO RADIO CASSETTE  ·  MK II", 14, Color(0.15, 0.15, 0.15))
	# piano keys
	for i in 6:
		var kc := Vector3(-0.075 + i * 0.03, 0.208, 0.032)
		k.box(kc, Vector3(0.024, 0.012, 0.036), "metal" if i != 0 else "plastic", silver if i != 0 else RigProps.RED, 0.003)
	# handle and antenna
	k.tube(MeshKit.bend([Vector3(-0.17, 0.205, 0), Vector3(-0.15, 0.27, 0), Vector3(0.15, 0.27, 0), Vector3(0.17, 0.205, 0)], 0.03), 0.009, "chrome", RigProps.STEEL, 8)
	k.cyl(Vector3(0.2, 0.205, -0.04), Vector3(0.07, 0.48, -0.06), 0.0028, "chrome", RigProps.STEEL, 6)
	k.sphere(Vector3(0.07, 0.48, -0.06), 0.005, "chrome", RigProps.STEEL, 8)


static func _tape_hub(k: MeshKit, d: Array) -> void:
	k.torus(Vector3.ZERO, Vector3.BACK, 0.0065, 0.0016, "plastic", Color(0.95, 0.95, 0.93), 14, 4)
	for i in 6:
		var a := TAU * i / 6.0
		k.box(Vector3(cos(a), sin(a), 0) * 0.0042, Vector3(0.0035, 0.0018, 0.002), "plastic", Color(0.95, 0.95, 0.93), 0.0, Basis(Vector3.BACK, a))


## A small stack of cassette cases with handwritten spines.
static func _cassettes(k: MeshKit, d: Array) -> void:
	var labels := ["dad's tapes", "MIX 6 (night)", "whale song 1979", "slow ones - B"]
	var inserts := [Color(0.75, 0.3, 0.2), Color(0.2, 0.3, 0.5), Color(0.3, 0.5, 0.45), Color(0.9, 0.8, 0.5)]
	for i in 4:
		var y := 0.0085 + i * 0.0172
		var b := Basis(Vector3.UP, [0.05, -0.12, 0.2, -0.03][i])
		k.box(Vector3(0, y, 0), Vector3(0.11, 0.017, 0.07), "glass", Color.WHITE, 0.001, b)
		k.box(Vector3(0, y, 0), Vector3(0.106, 0.014, 0.066), "paper", inserts[i], 0.0, b)
		k.box(Vector3(0, y, 0) + b * Vector3(0, 0, 0.0335), Vector3(0.1, 0.012, 0.001), "paper", Color(0.94, 0.92, 0.85), 0.0, b)
		hand(d, Transform3D(b, Vector3(0, y, 0) + b * Vector3(0, 0, 0.035)), labels[i], 14, INK, 0.095)


# --- observation dome -------------------------------------------------------------

## What lives on the couch: a knitted throw over the left arm and pooled on
## the seat, a cushion, a paperback left face down. Couch frame.
static func _couch_things(k: MeshKit, d: Array) -> void:
	var stripe := CREAM
	k.box(Vector3(-0.3, 0.676, 0.0), Vector3(0.13, 0.03, 0.36), "fabric", WOOL, 0.013)
	k.ellipsoid(Vector3(-0.365, 0.655, 0.0), Vector3(0.026, 0.028, 0.18), "fabric", WOOL, Basis.IDENTITY, 14)
	var hb := Basis(Vector3.BACK, -0.07)
	k.box(Vector3(-0.38, 0.5, 0.0), Vector3(0.028, 0.3, 0.36), "fabric", WOOL, 0.012, hb)
	for y in [0.42, 0.47]:
		k.box(Vector3(-0.395, y, 0.0) + hb * Vector3(0, 0, 0), Vector3(0.004, 0.022, 0.362), "fabric", stripe, 0.002, hb)
	for i in 11:
		var z := -0.16 + i * 0.032
		k.tube(PackedVector3Array([Vector3(-0.392, 0.352, z), Vector3(-0.394, 0.318, z + 0.003)]), 0.0028, "fabric", WOOL, 4)
	k.box(Vector3(-0.235, 0.585, 0.0), Vector3(0.026, 0.17, 0.34), "fabric", WOOL, 0.012, Basis(Vector3.BACK, 0.55))
	k.ellipsoid(Vector3(-0.14, 0.468, 0.04), Vector3(0.11, 0.024, 0.2), "fabric", WOOL, Basis(Vector3.UP, 0.1), 16)
	k.ellipsoid(Vector3(-0.1, 0.48, -0.06), Vector3(0.07, 0.03, 0.08), "fabric", WOOL, Basis(Vector3.UP, 0.4), 12)
	k.box(Vector3(-0.15, 0.488, 0.12), Vector3(0.16, 0.004, 0.018), "fabric", stripe, 0.002, Basis(Vector3.UP, 0.1) * Basis(Vector3.BACK, 0.05))
	# cushion against the back
	var cb := Basis(Vector3.RIGHT, -0.45) * Basis(Vector3.BACK, 0.14)
	k.box(Vector3(0.12, 0.6, -0.02), Vector3(0.3, 0.28, 0.1), "fabric", Color(0.3, 0.42, 0.45), 0.045, cb)
	for s in [-1.0, 1.0]:
		k.sphere(Vector3(0.12, 0.6, -0.02) + cb * Vector3(0, 0, s * 0.048), 0.006, "fabric", Color(0.25, 0.35, 0.38), 6)
	# a paperback face down on the footrest end of the seat
	k.push(Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.1, 0.455, 0.2)))
	_open_book(k, d)
	k.pop()


## Clamp-on cup holder for the knee rail, with the operator's mug in it.
static func _rail_cup(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0, -0.03), Vector3(0.04, 0.05, 0.03), "metal", RigProps.DARK, 0.006)
	k.torus(Vector3(0, -0.05, 0.03), Vector3.UP, 0.046, 0.005, "metal", RigProps.DARK, 24, 6)
	k.box(Vector3(0, -0.03, -0.005), Vector3(0.012, 0.05, 0.05), "metal", RigProps.DARK, 0.003)
	k.box(Vector3(0, -0.11, 0.03), Vector3(0.06, 0.006, 0.06), "metal", RigProps.DARK, 0.003)
	k.tube(PackedVector3Array([Vector3(0, -0.055, 0.0), Vector3(0, -0.108, 0.01)]), 0.004, "metal", RigProps.DARK, 5)
	RigProps._mug(k, Vector3(0, -0.105, 0.03), Color(0.85, 0.5, 0.2))
	RigProps.text(d, Transform3D(Basis.IDENTITY, Vector3(0, -0.055, 0.0715)), "WORLD'S OKAYEST\nOCEANOGRAPHER", 11, Color(0.95, 0.92, 0.85))


## Thermos flask with its cup on top.
static func _thermos(k: MeshKit, d: Array) -> void:
	k.lathe(Transform3D.IDENTITY, PackedVector2Array([Vector2(0, 0), Vector2(0.042, 0), Vector2(0.045, 0.01), Vector2(0.045, 0.26), Vector2(0.03, 0.29), Vector2(0.028, 0.3)]), "paint", Color(0.2, 0.36, 0.3), 20)
	k.cyl(Vector3(0, 0.3, 0), Vector3(0, 0.36, 0), 0.04, "plastic", Color(0.12, 0.12, 0.12), 18, 0.006)
	k.box(Vector3(0.045, 0.16, 0), Vector3(0.012, 0.14, 0.02), "rubber", Color(0.1, 0.1, 0.1), 0.004)


## Sighting log on a clipboard hung from the knee rail by a cord, a pencil on
## a string. Origin at the rail, board facing +Z.
static func _sightings(k: MeshKit, d: Array) -> void:
	var b := Basis(Vector3.RIGHT, -0.12)
	var c := Vector3(0, -0.17, 0.02)
	k.box(c, Vector3(0.22, 0.3, 0.006), "wood", Color(0.55, 0.42, 0.28), 0.004, b)
	k.box(c + b * Vector3(0, -0.01, 0.0045), Vector3(0.2, 0.26, 0.002), "paper", Color(0.95, 0.94, 0.9), 0.0, b)
	k.box(c + b * Vector3(0, 0.135, 0.008), Vector3(0.1, 0.025, 0.012), "metal", RigProps.STEEL, 0.004, b)
	k.tube(PackedVector3Array([Vector3(-0.03, 0.0, 0.0), c + b * Vector3(-0.03, 0.15, 0.01)]), 0.0015, "fabric", Color(0.2, 0.2, 0.2), 3)
	k.tube(PackedVector3Array([Vector3(0.03, 0.0, 0.0), c + b * Vector3(0.03, 0.15, 0.01)]), 0.0015, "fabric", Color(0.2, 0.2, 0.2), 3)
	k.cyl(c + b * Vector3(0.1, -0.05, 0.01), c + b * Vector3(0.11, -0.2, 0.012), 0.0035, "paint", Color(0.85, 0.65, 0.15), 6)
	RigProps.text(d, Transform3D(b, c + b * Vector3(0, 0.1, 0.0058)), "SIGHTINGS", 22, Color(0.1, 0.1, 0.1))
	hand(d, Transform3D(b, c + b * Vector3(0, -0.02, 0.0058)), "0340  rattail x2, slow, near leg 3\n0512  big shape past B flood? not on sonar\n0905  jelly, red, ~30 cm\n1130  nothing. nice and quiet\n2210  same shape again?? 40 m+\n2215  lights off for a bit. just looking", 15, INK, 0.19)


## Window charms on a cord across the top of the viewport (cord and clamps
## built by Station); each charm hangs from its own string, origin at the knot.
static func _charm_whale(k: MeshKit, d: Array) -> void:
	_string(k, 0.13)
	var c := Vector3(0, -0.15, 0)
	k.ellipsoid(c, Vector3(0.05, 0.018, 0.02), "wood", Color(0.55, 0.4, 0.26), Basis.IDENTITY, 14)
	k.ellipsoid(c + Vector3(0.035, -0.006, 0), Vector3(0.022, 0.012, 0.016), "wood", Color(0.58, 0.43, 0.28), Basis.IDENTITY, 10)
	for s in [-1.0, 1.0]:
		k.ellipsoid(c + Vector3(-0.058, 0.004, s * 0.012), Vector3(0.012, 0.003, 0.014), "wood", Color(0.52, 0.38, 0.25), Basis(Vector3.UP, s * 0.5), 8)
		k.ellipsoid(c + Vector3(0.012, -0.012, s * 0.017), Vector3(0.012, 0.003, 0.006), "wood", Color(0.52, 0.38, 0.25), Basis(Vector3.UP, s * -0.3), 8)
	k.sphere(c + Vector3(0.042, 0.002, 0.0125), 0.0018, "plastic", Color(0.05, 0.05, 0.05), 6)


static func _charm_shell(k: MeshKit, d: Array) -> void:
	_string(k, 0.1)
	var c := Vector3(0, -0.125, 0)
	var b := Basis(Vector3.RIGHT, PI * 0.5)
	k.ellipsoid(c, Vector3(0.028, 0.005, 0.026), "plastic", Color(0.92, 0.82, 0.72), b, 14)
	for i in 7:
		var a := lerpf(-0.9, 0.9, i / 6.0)
		k.ellipsoid(c + Vector3(sin(a) * 0.012, cos(a) * -0.012 + 0.0, 0.004), Vector3(0.003, 0.014, 0.002), "plastic", Color(0.85, 0.62, 0.5), Basis(Vector3.BACK, -a), 6)
	k.box(c + Vector3(0, 0.025, 0), Vector3(0.018, 0.008, 0.004), "plastic", Color(0.88, 0.75, 0.62), 0.002)


static func _charm_key(k: MeshKit, d: Array) -> void:
	_string(k, 0.16)
	var c := Vector3(0, -0.175, 0)
	k.torus(c, Vector3.BACK, 0.012, 0.0028, "metal", RigProps.BRASS, 14, 5)
	k.cyl(c + Vector3(0, -0.013, 0), c + Vector3(0, -0.06, 0), 0.0025, "metal", RigProps.BRASS, 8)
	k.box(c + Vector3(0.006, -0.052, 0), Vector3(0.01, 0.006, 0.002), "metal", RigProps.BRASS, 0.001)
	k.box(c + Vector3(0.005, -0.044, 0), Vector3(0.007, 0.004, 0.002), "metal", RigProps.BRASS, 0.001)


static func _charm_float(k: MeshKit, d: Array) -> void:
	_string(k, 0.2)
	var c := Vector3(0, -0.23, 0)
	k.sphere(c, 0.026, "glass", Color.WHITE, 16)
	k.sphere(c, 0.022, "plastic", Color(0.25, 0.55, 0.42), 14)
	for i in 4:
		var a := TAU * i / 4.0
		k.tube(PackedVector3Array([c + Vector3(0, 0.028, 0), c + Vector3(cos(a) * 0.022, 0.012, sin(a) * 0.022), c + Vector3(cos(a) * 0.027, -0.006, sin(a) * 0.027), c + Vector3(cos(a) * 0.016, -0.022, sin(a) * 0.016)]), 0.0013, "fabric", Color(0.75, 0.68, 0.5), 3)


static func _charm_bell(k: MeshKit, d: Array) -> void:
	_string(k, 0.08)
	var c := Vector3(0, -0.1, 0)
	k.lathe(Transform3D(Basis.IDENTITY, c + Vector3(0, -0.03, 0)), PackedVector2Array([Vector2(0.0, 0.032), Vector2(0.008, 0.032), Vector2(0.012, 0.022), Vector2(0.015, 0.006), Vector2(0.02, 0.0), Vector2(0.018, 0.0)]), "metal", RigProps.BRASS, 16)
	k.sphere(c + Vector3(0, -0.034, 0), 0.005, "metal", RigProps.BRASS, 8)


static func _string(k: MeshKit, len_m: float) -> void:
	k.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -len_m, 0)]), 0.0011, "fabric", Color(0.7, 0.6, 0.45), 3)
	k.sphere(Vector3.ZERO, 0.003, "fabric", Color(0.7, 0.6, 0.45), 6)


# --- control and workshop -----------------------------------------------------------

## Desk clutter on the compact consoles (console frame; `w` console width).
static func _desk_rov(k: MeshKit, d: Array) -> void:
	var lb := Basis(Vector3.RIGHT, -RigProps.HULL_LEAN)
	var rc := Vector3(0, 1.18, 0.12)
	RigProps._mug(k, Vector3(0.66, 0.72, 0.32), Color(0.9, 0.88, 0.82))
	k.box(Vector3(0.66, 0.72, 0.42), Vector3(0.05, 0.002, 0.05), "paper", Color(0.55, 0.4, 0.25), 0.0)
	# screwdriver and a sticky pad
	k.cyl(Vector3(-0.28, 0.734, 0.3), Vector3(-0.2, 0.734, 0.36), 0.011, "plastic", RigProps.RED, 10, 0.003)
	k.cyl(Vector3(-0.2, 0.734, 0.36), Vector3(-0.12, 0.734, 0.42), 0.003, "chrome", RigProps.STEEL, 6)
	k.box(Vector3(-0.66, 0.726, 0.3), Vector3(0.075, 0.012, 0.075), "paper", NOTE, 0.001, Basis(Vector3.UP, 0.2))
	sticky(k, d, Transform3D(lb, rc + lb * Vector3(-0.38, 0.39, 0.028)), "THR-3 runs hot\nafter 40 min")
	sticky(k, d, Transform3D(lb * Basis(Vector3.BACK, 0.08), rc + lb * Vector3(0.38, 0.38, 0.028)), "B-0417\nlook again 0400", Color(0.6, 0.85, 0.95))
	sticky(k, d, Transform3D(lb * Basis(Vector3.BACK, -0.05), rc + lb * Vector3(0.2, 0.3, 0.056)), "don't touch\ngain!!", Color(0.98, 0.6, 0.7))


static func _desk_sys(k: MeshKit, d: Array) -> void:
	var lb := Basis(Vector3.RIGHT, -RigProps.HULL_LEAN)
	var rc := Vector3(0, 1.18, 0.12)
	RigProps._mug(k, Vector3(-0.3, 0.72, 0.4), Color(0.2, 0.35, 0.55))
	# clipboard with the pressure log and a pen
	k.box(Vector3(0.3, 0.725, 0.3), Vector3(0.23, 0.006, 0.31), "wood", Color(0.55, 0.42, 0.28), 0.003, Basis(Vector3.UP, -0.12))
	k.box(Vector3(0.3, 0.729, 0.3), Vector3(0.21, 0.002, 0.28), "paper", Color(0.95, 0.94, 0.9), 0.0, Basis(Vector3.UP, -0.12))
	k.box(Vector3(0.3, 0.733, 0.17), Vector3(0.1, 0.012, 0.025), "metal", RigProps.STEEL, 0.004, Basis(Vector3.UP, -0.12))
	hand(d, Transform3D(Basis(Vector3.UP, -0.12) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.3, 0.7305, 0.32)), "PRESSURE LOG - day 211\n0000  ok   0400  ok\n0800  ok   1200  ok\n1600  ok   2000", 16, INK, 0.19)
	k.cyl(Vector3(0.42, 0.734, 0.36), Vector3(0.36, 0.734, 0.45), 0.004, "plastic", RigProps.BLACK, 8)
	sticky(k, d, Transform3D(lb * Basis(Vector3.BACK, 0.06), rc + lb * Vector3(-0.42, 0.39, 0.028)), "call topside\n19:00")
	sticky(k, d, Transform3D(lb * Basis(Vector3.BACK, -0.04), rc + lb * Vector3(0.5, 0.39, 0.028)), "filters - THU\nscrubber 2 too", Color(0.7, 0.9, 0.6))


## Workbench clutter in the workbench's frame: mug, gloves, multimeter on
## leads, an oily rag over the motor, a note on the tool board.
static func _bench_clutter(k: MeshKit, d: Array) -> void:
	var top := 0.8825
	RigProps._mug(k, Vector3(-0.27, top, 0.5), Color(0.75, 0.2, 0.12))
	for s in [-1.0, 1.0]:
		var gp := Vector3(0.22 + s * 0.035, top + 0.01, 0.48 + s * 0.02)
		var gb := Basis(Vector3.UP, 0.4 + s * 0.3)
		k.box(gp, Vector3(0.09, 0.018, 0.12), "fabric", Color(0.72, 0.6, 0.25), 0.008, gb)
		k.box(gp + gb * Vector3(0, 0, -0.08), Vector3(0.1, 0.02, 0.05), "fabric", Color(0.3, 0.3, 0.32), 0.008, gb)
	var mm := Vector3(-0.32, top, 0.24)
	k.box(mm + Vector3(0, 0.02, 0), Vector3(0.085, 0.04, 0.15), "rubber", RigProps.YELLOW, 0.012)
	k.box(mm + Vector3(0, 0.041, 0.035), Vector3(0.06, 0.002, 0.04), "screen", Color.BLACK, 0.0)
	k.knob(mm + Vector3(0, 0.042, -0.02), Vector3.UP, 0.016)
	k.cable(mm + Vector3(-0.02, 0.04, -0.07), Vector3(0.0, 0.97, 0.3), 0.08, 0.002, "rubber", RigProps.RED, 10)
	k.cable(mm + Vector3(0.02, 0.04, -0.07), Vector3(0.0, 0.95, 0.34), 0.1, 0.002, "rubber", RigProps.BLACK, 10)
	var rag := Color(0.48, 0.44, 0.38)
	k.ellipsoid(Vector3(0.12, 0.96, 0.32), Vector3(0.05, 0.016, 0.075), "fabric", rag, Basis(Vector3.UP, 0.3), 12)
	k.box(Vector3(0.12, 0.91, 0.39), Vector3(0.08, 0.1, 0.008), "fabric", rag, 0.004, Basis(Vector3.RIGHT, 0.25))
	k.box(Vector3(0.2, top + 0.003, 0.15), Vector3(0.09, 0.006, 0.06), "metal", RigProps.DARK, 0.002)
	for i in 6:
		k.cyl(Vector3(0.17 + i * 0.011, top + 0.007, 0.15), Vector3(0.17 + i * 0.011, top + 0.009, 0.16), 0.003, "chrome", RigProps.STEEL, 6)
	var lb := Basis(Vector3.RIGHT, -RigProps.HULL_LEAN)
	var nb := lb * Basis(Vector3.BACK, -0.06)
	var np := Vector3(0, 1.3, 0.1) + lb * Vector3(0.52, 0.18, 0.004)
	k.box(np, Vector3(0.15, 0.1, 0.0012), "paper", Color(0.95, 0.94, 0.88), 0.0, nb)
	k.box(np + nb * Vector3(0, 0.05, 0.001), Vector3(0.05, 0.016, 0.0008), "paper", Color(0.85, 0.82, 0.6), 0.0, nb)
	hand(d, Transform3D(nb, np + nb * Vector3(0, -0.005, 0.0012)), "PUMP 2 - bearing noise\nlistens worse at night\ncheck again THU", 16, INK, 0.14)


## A cantilever toolbox left open on the deck.
static func _toolbox(k: MeshKit, d: Array) -> void:
	k.box(Vector3(0, 0.1, 0), Vector3(0.46, 0.2, 0.22), "paint", RigProps.RED, 0.01)
	for s in [-1.0, 1.0]:
		var tb := Basis(Vector3.RIGHT, s * 0.0)
		var tc := Vector3(0, 0.215 + 0.0, s * 0.17)
		k.box(tc, Vector3(0.44, 0.05, 0.12), "paint", RigProps.RED, 0.006, tb)
		k.box(tc + Vector3(0, 0.02, 0), Vector3(0.42, 0.012, 0.1), "plastic", Color(0.1, 0.1, 0.1), 0.004)
		k.tube(PackedVector3Array([Vector3(-0.2, 0.2, s * 0.1), Vector3(-0.2, 0.23, s * 0.15)]), 0.005, "metal", RigProps.STEEL, 5)
		k.tube(PackedVector3Array([Vector3(0.2, 0.2, s * 0.1), Vector3(0.2, 0.23, s * 0.15)]), 0.005, "metal", RigProps.STEEL, 5)
	for i in 4:
		k.cyl(Vector3(-0.17 + i * 0.1, 0.245, 0.16), Vector3(-0.1 + i * 0.1, 0.25, 0.19), 0.006, "chrome", RigProps.STEEL, 6)
	k.box(Vector3(-0.08, 0.245, -0.17), Vector3(0.16, 0.012, 0.04), "chrome", RigProps.STEEL, 0.003)
	k.cyl(Vector3(0.1, 0.25, -0.18), Vector3(0.2, 0.25, -0.16), 0.01, "plastic", RigProps.YELLOW, 8)
	k.box(Vector3(0, 0.205, 0), Vector3(0.3, 0.01, 0.2), "plastic", Color(0.12, 0.12, 0.12), 0.003)
	k.box(Vector3(-0.08, 0.215, 0.0), Vector3(0.18, 0.015, 0.03), "chrome", RigProps.STEEL, 0.004)
	k.box(Vector3(0.1, 0.22, 0.03), Vector3(0.06, 0.03, 0.08), "plastic", RigProps.BLUE, 0.006)


## Dish towel tucked over the galley counter edge (galley frame).
static func _galley_towel(k: MeshKit, d: Array) -> void:
	var c := Color(0.92, 0.9, 0.84)
	k.box(Vector3(-0.02, 0.861, 0.505), Vector3(0.17, 0.006, 0.09), "fabric", c, 0.003)
	k.ellipsoid(Vector3(-0.02, 0.853, 0.556), Vector3(0.085, 0.01, 0.01), "fabric", c, Basis.IDENTITY, 10)
	k.box(Vector3(-0.02, 0.71, 0.562), Vector3(0.17, 0.29, 0.008), "fabric", c, 0.003, Basis(Vector3.RIGHT, 0.02))
	for y in [0.62, 0.64]:
		k.box(Vector3(-0.02, y, 0.567), Vector3(0.171, 0.008, 0.002), "fabric", Color(0.7, 0.2, 0.15), 0.0)
