class_name GraphicsSettings
extends RefCounted
## O002 stage A2: graphics presets (Low / Medium / High), stored apart from
## the shift save in user://settings.cfg, applied at start and whenever the
## player changes them (main menu or pause menu). High is the O001 look.
## Presets never reduce research organisms, samples or objectives: only the
## decorative instances of the seabed and the size of fish schools, and they
## leave the ROV's own camera alone (only the console's copy of the feed).

const PATH := "user://settings.cfg"
const PRESETS := ["low", "medium", "high"]
const NAMES := {"low": "Low", "medium": "Medium", "high": "High"}

## render_scale, fog (volume size = depth), ssr, ssao (-1 off, else quality),
## shadow scale (1 = O001 atlases), soft shadow quality, MSAA, display and
## console-feed refresh (s), decorative density, fish per school (fraction)
const TABLE := {
	"low": {"render_scale": 0.67, "fog": 48, "ssr": false, "ssao": -1, "shadow": 0.5, "soft": 0, "msaa": 0, "display_rate": 0.4, "feed_interval": 0.5, "decor": 0.5, "school": 0.6},
	"medium": {"render_scale": 0.85, "fog": 64, "ssr": false, "ssao": 0, "shadow": 0.75, "soft": 1, "msaa": 1, "display_rate": 0.15, "feed_interval": 0.2, "decor": 1.0, "school": 1.0},
	"high": {"render_scale": 1.0, "fog": 80, "ssr": true, "ssao": 1, "shadow": 1.0, "soft": 2, "msaa": 1, "display_rate": 0.15, "feed_interval": 0.2, "decor": 1.0, "school": 1.0},
}
const POSITIONAL_ATLAS := 4096
const DIRECTIONAL_ATLAS := 2048

static var preset := "high"
static var _loaded := false


static func load_settings() -> String:
	if _loaded:
		return preset
	_loaded = true
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		var p := String(cf.get_value("graphics", "preset", "high"))
		if p in PRESETS:
			preset = p
	return preset


static func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.load(PATH)   # keep any other sections
	cf.set_value("graphics", "preset", preset)
	cf.save(PATH)


static func value(key: String) -> Variant:
	return TABLE[preset][key]


## The rendering side (viewport, environment, shadow atlases). `env` may be
## null before the world exists.
static func apply(viewport: Viewport, env: Environment) -> void:
	var t: Dictionary = TABLE[preset]
	var rs := float(t.render_scale) * UserSettings.render_factor()
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if rs < 0.99 else Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = rs
	viewport.msaa_3d = Viewport.MSAA_2X if int(t.msaa) == 1 else Viewport.MSAA_DISABLED
	viewport.positional_shadow_atlas_size = int(POSITIONAL_ATLAS * float(t.shadow))
	RenderingServer.directional_shadow_atlas_set_size(int(DIRECTIONAL_ATLAS * float(t.shadow)), true)
	# high keeps the O001 default (soft low)
	var soft: RenderingServer.ShadowQuality = [RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW][int(t.soft)]
	RenderingServer.positional_soft_shadow_filter_set_quality(soft)
	RenderingServer.directional_soft_shadow_filter_set_quality(soft)
	RenderingServer.environment_set_volumetric_fog_volume_size(int(t.fog), int(t.fog))
	if env:
		env.ssr_enabled = bool(t.ssr)
		env.ssao_enabled = int(t.ssao) >= 0
	if int(t.ssao) >= 0:
		RenderingServer.environment_set_ssao_quality(int(t.ssao) as RenderingServer.EnvironmentSSAOQuality, true, 0.5, 2, 50.0, 300.0)


static func cycle(step := 1) -> String:
	load_settings()
	preset = PRESETS[wrapi(PRESETS.find(preset) + step, 0, PRESETS.size())]
	save_settings()
	return preset
