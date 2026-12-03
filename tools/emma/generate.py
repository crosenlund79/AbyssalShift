#!/usr/bin/env python3
"""Operation 002: produce EMMA's prerecorded voice fragments (development tool).

Reads the fragment table (JSON id -> text, exported from Emma.FRAGMENTS) and
asks ElevenLabs text-to-speech for each fragment that has no source take yet
(one take each; existing takes are never regenerated, so a rerun costs
nothing). Raw takes go to assets/audio/emma_source/ (ignored by Godot);
process.py turns them into the packaged template_EMMA_*.ogg files.

The API key is never stored here: the development environment's proxy adds
it. Voice "Abyssal - EMMA - AI Assistant", model eleven_multilingual_v2.

usage: generate.py FRAGMENTS.json [id ...]
"""
import json, os, sys, time, urllib.request

VOICE = "UjqjRAN1EAFliLpcoNOB"
MODEL = "eleven_multilingual_v2"
SETTINGS = {"stability": 0.6, "similarity_boost": 0.75, "style": 0.0, "use_speaker_boost": True, "speed": 1.0}
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio", "emma_source")


def tts(text):
    body = json.dumps({"text": text, "model_id": MODEL, "voice_settings": SETTINGS}).encode()
    req = urllib.request.Request(
        "https://api.elevenlabs.io/v1/text-to-speech/%s?output_format=mp3_44100_128" % VOICE,
        data=body, headers={"Content-Type": "application/json", "xi-api-key": "proxy", "Accept": "audio/mpeg"})
    with urllib.request.urlopen(req, timeout=120) as r:
        return r.read()


def main():
    frags = json.load(open(sys.argv[1]))
    ids = sys.argv[2:] or sorted(frags)
    os.makedirs(OUT, exist_ok=True)
    chars = 0
    for fid in ids:
        path = os.path.join(OUT, fid + ".mp3")
        if os.path.exists(path):
            continue
        for attempt in range(4):
            try:
                data = tts(frags[fid])
                break
            except Exception as e:  # network hiccup: back off and retry
                print("retry", fid, e, file=sys.stderr)
                time.sleep(2 ** attempt * 2)
        else:
            sys.exit("failed: " + fid)
        open(path, "wb").write(data)
        chars += len(frags[fid])
        print("%-36s %4d chars  %6d bytes" % (fid, len(frags[fid]), len(data)))
    print("requested characters:", chars)


if __name__ == "__main__":
    main()
