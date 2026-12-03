class_name AssetResolver
extends RefCounted
## Single entry point for replaceable audio (and graphics), per the contract
## in assets/README.md. Reused from VoxelRacing (src/assets/asset_resolver.gd):
## override root selection, runtime loading of user files, numbered
## variations with a no-repeat random pick. Trimmed to what this prototype
## uses (no car art catalogue / artwork modes).
##
## A logical name such as "foley/step" resolves to the first level with files:
##   1. user overrides  <override_root>/audio/foley/step.<ogg|wav|mp3> and/or
##      step_<n>.<ext> (runtime-loaded, no rebuild; effective after a restart)
##   2. Claude's packaged fallbacks  res://assets/audio/foley/template_step.ogg
##      and/or template_step_<n>.ogg (ElevenLabs recordings made for this build);
##      EMMA's voice fragments are packaged under their own names, e.g.
##      res://assets/audio/emma/EMMA_System_Offline.wav
## Pictures (Operation 002: the menu backdrop) resolve the same way under
## graphics/ (PNG or JPG). Invalid overrides are skipped with a warning.
## Results are cached.

const AUDIO_DIR := "audio"
const GRAPHICS_DIR := "graphics"
const AUDIO_FALLBACK_ROOT := "res://assets/audio"
const GRAPHICS_FALLBACK_ROOT := "res://assets/graphics"
const AUDIO_EXTENSIONS: Array[String] = ["ogg", "wav", "mp3"]
const MAX_VARIANTS := 12

var override_root: String
static var _variants := {}
static var _last_pick := {}
static var _rng := RandomNumberGenerator.new()
static var _rng_ready := false
static var _shared: AssetResolver


func _init(p_override_root: String = "") -> void:
	if p_override_root.is_empty():
		override_root = compute_override_root(OS.has_feature("editor"), OS.get_executable_path(), ProjectSettings.globalize_path("res://custom"))
	else:
		override_root = p_override_root


## Editor/development: the project's custom/ folder. Exported game: custom/ next to the executable.
static func compute_override_root(is_editor: bool, executable_path: String, project_custom_dir: String) -> String:
	if is_editor:
		return project_custom_dir
	return executable_path.get_base_dir().path_join("custom")


static func shared() -> AssetResolver:
	if _shared == null:
		_shared = AssetResolver.new()
	return _shared


## Every recording for a sound, in lookup order (only the first level that has any).
func get_audio_variants(logical_name: String) -> Array:
	var key := override_root + "|" + logical_name
	if _variants.has(key):
		return _variants[key]
	var out: Array = []
	var names := [logical_name]
	for n in range(1, MAX_VARIANTS + 1):
		names.append("%s_%d" % [logical_name, n])
	for nm in names:
		for ext in AUDIO_EXTENSIONS:
			var path := override_root.path_join(AUDIO_DIR).path_join(nm + "." + ext)
			if not FileAccess.file_exists(path):
				continue
			var s := _stream_from_file(path, ext)
			if s == null:
				push_warning("AssetResolver: invalid audio override '%s'; ignored." % path)
				continue
			out.append(s)
			break
	if out.is_empty():
		for nm in names:
			for path in [fallback_path(nm), AUDIO_FALLBACK_ROOT.path_join(nm + ".wav")]:
				if ResourceLoader.exists(path):
					var s := load(path) as AudioStream
					if s != null:
						out.append(s)
						break
	_variants[key] = out
	return out


static func fallback_path(logical_name: String) -> String:
	var dir := logical_name.get_base_dir()
	return AUDIO_FALLBACK_ROOT.path_join(dir).path_join("template_" + logical_name.get_file() + ".ogg")


func get_audio(logical_name: String) -> AudioStream:
	var v := get_audio_variants(logical_name)
	if v.is_empty():
		return null
	return v[pick_variant(logical_name, v.size())]


func get_audio_variant(logical_name: String, index: int) -> AudioStream:
	var v := get_audio_variants(logical_name)
	if v.is_empty():
		return null
	return v[posmod(index, v.size())]


static func pick_variant(logical_name: String, count: int) -> int:
	if count <= 1:
		return 0
	if not _rng_ready:
		_rng_ready = true
		_rng.randomize()
	var last := int(_last_pick.get(logical_name, -1))
	var k := _rng.randi_range(0, count - 2)
	if k >= last and last >= 0:
		k += 1
	_last_pick[logical_name] = k
	return k


## A replaceable picture: <override_root>/graphics/<name>.png (or .jpg),
## else the packaged res://assets/graphics/<dir>/template_<name>.png|jpg.
## Null when neither exists. Cached like the sounds.
const GRAPHIC_EXTENSIONS: Array[String] = ["png", "jpg"]
static var _textures := {}


func get_texture(logical_name: String) -> Texture2D:
	var key := override_root + "|" + logical_name
	if _textures.has(key):
		return _textures[key]
	var tex: Texture2D = null
	for ext in GRAPHIC_EXTENSIONS:
		var path := override_root.path_join(GRAPHICS_DIR).path_join(logical_name + "." + ext)
		if not FileAccess.file_exists(path):
			continue
		var img := Image.load_from_file(path)
		if img == null or img.is_empty():
			push_warning("AssetResolver: invalid graphics override '%s'; ignored." % path)
			continue
		tex = ImageTexture.create_from_image(img)
		break
	if tex == null:
		var dir := logical_name.get_base_dir()
		for ext in GRAPHIC_EXTENSIONS:
			var fb := GRAPHICS_FALLBACK_ROOT.path_join(dir).path_join("template_" + logical_name.get_file() + "." + ext)
			if ResourceLoader.exists(fb):
				tex = load(fb) as Texture2D
				if tex:
					break
	_textures[key] = tex
	return tex


static func set_looping(s: AudioStream) -> void:
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	elif s is AudioStreamWAV:
		var w := s as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(w.get_length() * w.mix_rate)
	elif s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = true


static func _stream_from_file(path: String, ext: String) -> AudioStream:
	match ext:
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		"wav":
			return AudioStreamWAV.load_from_file(path)
		"mp3":
			return AudioStreamMP3.load_from_file(path)
	return null
