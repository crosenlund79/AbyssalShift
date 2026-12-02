#!/usr/bin/env python3
"""Generate Abyssal Shift's sound set with ElevenLabs (sound effects + topside radio TTS).

Raw MP3s go to RAW_DIR (outside the project); runtime OGG copies go to
assets/audio/<dir>/template_<name>_<n>.ogg (Claude's packaged fallbacks; see
assets/README.md for user overrides in custom/audio/). Already-generated files are skipped, so the
script can be re-run safely. Credit usage is measured from the account's
character_count before and after and appended to tools/elevenlabs_usage.log.
The API key is injected by the environment's proxy (dummy header value here).
"""
import json, os, subprocess, sys, time, urllib.request

API = "https://api.elevenlabs.io/v1"
HDR = {"xi-api-key": "dummy", "Content-Type": "application/json"}
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "audio")
RAW_DIR = sys.argv[1] if len(sys.argv) > 1 and not sys.argv[1].startswith("--") else "/tmp/abyssal_raw"

# logical name, prompt, seconds, loop, variants, loudness target (LUFS)
SFX = [
    ("interior/vent_loop", "Industrial ventilation fan hum inside a small steel underwater habitat, steady low airflow drone, no music", 10, True, 1, -26),
    ("interior/hum_loop", "Low steady electrical transformer hum inside a small metal room, 60 hertz mains hum, constant, no music", 10, True, 1, -28),
    ("interior/pump_loop", "Hydraulic water pump cycling rhythmically in a submarine machinery space, muffled mechanical thumps and flow, steady", 10, True, 1, -24),
    ("interior/machinery_loop", "Electric generator and air compressor running steadily in a cramped industrial engineering room, motors and belts, constant", 12, True, 1, -24),
    ("interior/instruments_loop", "Quiet control room ambience: soft electronic beeps, relay clicks, cooling fans of old computers and sonar equipment, calm", 10, True, 1, -28),
    ("exterior/ocean_loop", "Deep ocean underwater ambience at great depth, heavy low rumble, distant pressure, muffled, vast dark water, no music", 15, True, 1, -24),
    ("exterior/dome_loop", "Underwater ambience heard from inside through very thick glass, deep low current drone, faint distant bubbles, muffled", 12, True, 1, -27),
    ("exterior/rov_loop", "Small electric underwater thrusters idling, soft whirring propellers under water, muffled", 6, True, 1, -24),
    ("exterior/floodlight_loop", "Faint electrical buzz of powerful metal halide floodlights, steady high frequency buzzing", 6, True, 1, -30),
    ("structure/creak", "Distant deep metallic hull creak of a submarine under immense water pressure, long low groan, reverberant steel", 5, False, 4, -22),
    ("structure/groan", "Massive steel structure slowly groaning under pressure deep underwater, very low frequency, distant and long", 7, False, 2, -22),
    ("structure/ping", "Single small metallic tick and ping of a steel hull contracting under pressure, reverberant", 2, False, 3, -24),
    ("exterior/distant_call", "Very distant faint mysterious low call echoing through the deep ocean, whale-like but unidentifiable, subtle, long reverb tail", 7, False, 3, -26),
    ("exterior/movement", "Something very large moving slowly through deep water far away, low muffled whoosh of displaced water, subtle", 6, False, 3, -26),
    ("exterior/bubbles", "Stream of bubbles rising from a vent deep underwater, muffled gurgling", 4, False, 2, -26),
    ("foley/step", "Single footstep of a rubber work boot on a steel grating floor, close, dry, one step only", 0.6, False, 6, -24),
    ("foley/hatch_open", "Heavy steel watertight hatch: locking wheel turning, latch releasing, door swinging open with a deep clunk", 3, False, 2, -20),
    ("foley/hatch_close", "Heavy steel watertight door swinging shut with a deep metallic clang and latch, in a submarine", 2.5, False, 2, -20),
    ("foley/switch", "Single heavy industrial toggle switch flicked, sharp mechanical click", 0.6, False, 3, -22),
    ("foley/button", "Soft click of a button on an old electronic console followed by a short quiet beep", 0.6, False, 3, -26),
    ("foley/breaker", "Large electrical circuit breaker thrown by hand, heavy clunk with a small electrical pop", 1.5, False, 2, -20),
    ("foley/lights_off", "Powerful floodlights shutting down: relay clunk then electrical power-down whine fading out", 3, False, 1, -20),
    ("foley/lights_on", "Large industrial floodlights powering up: relay clunks, ignition ticks and rising electrical hum", 3, False, 1, -20),
    ("foley/chair", "Sitting down in a padded metal swivel chair, soft creak of leather and springs", 1.5, False, 2, -24),
    ("foley/airlock_cycle", "Airlock cycling in an underwater habitat: valves hissing, water pumping and draining, heavy mechanical clunks", 8, False, 1, -20),
    ("foley/alarm_loop", "Soft repeating two-tone emergency warning beep from a control console, not loud, electronic", 4, True, 1, -26),
    ("foley/winch", "Electric tether winch motor whirring, steel cable spooling on a drum", 4, False, 1, -22),
    ("radio/static", "Short burst of VHF radio static and squelch tail", 1.2, False, 3, -24),
]

# VP002 additions: depth-specific ambience, hull settling, lab / ROV / galley foley.
SFX_VP002 = [
    ("shallow/reef_loop", "Underwater reef ambience at 100 metres depth: crackle of snapping shrimp, faint fish sounds, gentle water movement, calm and alive", 10, True, 1, -26),
    ("shallow/ship_loop", "Very distant ship propeller and engine heard underwater from far below, faint low rhythmic throb, steady", 12, True, 1, -30),
    ("shallow/whale", "Very distant whale song heard underwater, faint, slow, long reverberant tail", 8, False, 1, -28),
    ("shallow/fish_school", "Large school of fish darting past close underwater, quick muffled whoosh and flutter", 3, False, 2, -26),
    ("hadal/resonance_loop", "Very low steady infrasonic hum and resonance of a thick steel pressure hull at extreme ocean depth, subtle, constant", 12, True, 1, -28),
    ("hadal/settle", "Single tiny distant metallic tick of a thick steel pressure hull settling under extreme pressure, soft, reverberant", 2, False, 3, -26),
    ("hadal/knock", "Distant muffled knocking of uncertain origin far away in deep water, three irregular knocks, subtle and unsettling", 6, False, 2, -28),
    ("exterior/sediment", "Fine sediment and particles brushing along the outside of a submarine hull, soft hissing scrape, muffled", 4, False, 2, -26),
    ("lab/centrifuge_loop", "Small laboratory centrifuge running steadily, smooth high whirr with a faint hum", 8, True, 1, -28),
    ("foley/espresso", "Espresso machine: pump buzzing, then coffee pouring into a ceramic cup, close", 6, False, 1, -22),
    ("rov/servo", "Hydraulic manipulator arm servo whine with a small mechanical clunk", 3, False, 2, -24),
    ("rov/thrusters", "Small electric underwater thrusters spinning up briefly then winding down, whirring, muffled by water", 4, False, 1, -24),
]

VOICES = {"eric": "cjVigY5qzO86Huf0OWal", "matilda": "XrExE9yKIg1WjnnlVkGX"}
RADIO = [
    ("eric", "Haldane Station, this is Meridian topside. Comms check, how do you read? Over."),
    ("matilda", "Haldane, Meridian. Surface conditions holding at sea state four. Next supply drop in thirty six hours. Over."),
    ("eric", "Haldane, topside. We're showing a small pressure fluctuation on your number two ballast line. Have a look when you get a minute. Over."),
    ("matilda", "Haldane Station, Meridian. Sonar had a large return pass east of your position about ten minutes ago. Probably biologic. Just keep us posted. Over."),
    ("eric", "Haldane, topside. Weather's turning up here. We may lose the relay for a few hours tonight. Sit tight. Meridian out."),
    ("matilda", "Haldane, Meridian. Your ROV telemetry is coming through clean. Nice work today. Over."),
    ("eric", "Morning, Haldane. Daily check-in. Scrubber readings look nominal from up here. Over."),
    ("matilda", "Haldane Station, routine call. Dive control would like a status report at nineteen hundred. Meridian standing by."),
]


def usage():
    req = urllib.request.Request(API + "/user/subscription", headers=HDR)
    return json.load(urllib.request.urlopen(req, timeout=60))["character_count"]


def post(path, body, dest):
    req = urllib.request.Request(API + path, data=json.dumps(body).encode(), headers=HDR, method="POST")
    for attempt in range(4):
        try:
            data = urllib.request.urlopen(req, timeout=180).read()
            open(dest, "wb").write(data)
            return True
        except Exception as e:  # network or rate limit: back off and retry
            print("  retry", attempt + 1, e, flush=True)
            time.sleep(4 * (attempt + 1))
    return False


def to_ogg(src, dst, lufs, radio=False):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    af = "loudnorm=I=%d:TP=-2:LRA=11" % lufs
    if radio:  # topside radio: telephone band, light grit, compression
        af = "highpass=f=320,lowpass=f=3200,acrusher=bits=10:mix=0.25,acompressor=threshold=0.1:ratio=6," + af
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", src, "-af", af, "-ar", "44100",
                    "-c:a", "libvorbis", "-q:a", "5", dst], check=True)


def main():
    os.makedirs(RAW_DIR, exist_ok=True)
    before = usage()
    print("credits used before:", before, flush=True)
    sfx = SFX_VP002 if "--vp002" in sys.argv else SFX
    for logical, prompt, secs, loop, variants, lufs in sfx:
        for n in range(1, variants + 1):
            raw = os.path.join(RAW_DIR, "%s_%d.mp3" % (logical.replace("/", "__"), n))
            dst = os.path.join(OUT, os.path.dirname(logical), "template_%s_%d.ogg" % (os.path.basename(logical), n))
            if not os.path.exists(raw):
                body = {"text": prompt, "duration_seconds": secs, "prompt_influence": 0.55}
                if loop:
                    body["loop"] = True
                print("sfx", logical, n, flush=True)
                if not post("/sound-generation?output_format=mp3_44100_128", body, raw):
                    print("FAILED", logical, n, flush=True)
                    continue
            if not os.path.exists(dst):
                to_ogg(raw, dst, lufs)
    for i, (voice, text) in enumerate([] if "--vp002" in sys.argv else RADIO, 1):
        raw = os.path.join(RAW_DIR, "radio__topside_%d.mp3" % i)
        dst = os.path.join(OUT, "radio/template_topside_%d.ogg" % i)
        if not os.path.exists(raw):
            print("tts", i, flush=True)
            body = {"text": text, "model_id": "eleven_multilingual_v2",
                    "voice_settings": {"stability": 0.6, "similarity_boost": 0.75, "style": 0.0}}
            if not post("/text-to-speech/%s?output_format=mp3_44100_128" % VOICES[voice], body, raw):
                print("FAILED tts", i, flush=True)
                continue
        if not os.path.exists(dst):
            to_ogg(raw, dst, -20, radio=True)
    time.sleep(15)
    after = usage()
    line = "%s before=%d after=%d used=%d\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), before, after, after - before)
    print(line, flush=True)
    open(os.path.join(ROOT, "tools", "elevenlabs_usage.log"), "a").write(line)


if __name__ == "__main__":
    main()
