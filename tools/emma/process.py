#!/usr/bin/env python3
"""Operation 002: turn EMMA's raw takes into the packaged fragments.

For each assets/audio/emma_source/<id>.mp3:
  * rejects takes that do not look like speech (too short / too long for the
    text, or too little voiced energy) and lists them;
  * trims leading and trailing silence (keeps a 40 ms pad);
  * adds EMMA's slight machine colour: a gentle high-pass and one very short,
    quiet reflection (a faint comb, "slightly mechanical"), nothing more;
  * matches loudness to -18 LUFS with a -2 dBTP ceiling (linear gain, so the
    short fragments keep their dynamics and join seamlessly);
  * writes assets/audio/emma/template_<id>.ogg (mono, 44.1 kHz, Vorbis).

usage: process.py FRAGMENTS.json
"""
import json, os, re, subprocess, sys

ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio")
SRC = os.path.join(ROOT, "emma_source")
DST = os.path.join(ROOT, "emma")
TARGET = -18.0
COLOUR = "highpass=f=90,aecho=1.0:1.0:5:0.16"


def ff(args):
    return subprocess.run(["ffmpeg", "-hide_banner", "-nostdin", "-y"] + args, capture_output=True, text=True)


def loudness(path, chain="anull"):
    out = ff(["-i", path, "-af", chain + ",ebur128=peak=true", "-f", "null", "-"]).stderr
    i = float(re.findall(r"I:\s+(-?[\d.]+) LUFS", out)[-1])
    return i


def duration(path):
    r = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path], capture_output=True, text=True)
    return float(r.stdout.strip())


def main():
    frags = json.load(open(sys.argv[1]))
    os.makedirs(DST, exist_ok=True)
    rejected = []
    trim = ("silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.04,"
            "areverse,silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.04,areverse")
    for fid in sorted(frags):
        src = os.path.join(SRC, fid + ".mp3")
        if not os.path.exists(src):
            continue
        text = frags[fid]
        d = duration(src)
        rate = len(text) / max(d, 0.01)
        if d < 0.3 or rate < 5.0 or rate > 30.0:
            rejected.append((fid, "duration %.2f s for %d chars" % (d, len(text))))
            continue
        chain = trim + "," + COLOUR
        i = loudness(src, chain)
        if i < -40.0:
            rejected.append((fid, "too quiet (%.1f LUFS): not speech" % i))
            continue
        gain = TARGET - i
        dst = os.path.join(DST, "template_" + fid + ".ogg")
        r = ff(["-i", src, "-af", chain + ",volume=%.2fdB,alimiter=limit=0.79:level=false" % gain,
                "-ac", "1", "-ar", "44100", "-c:a", "libvorbis", "-q:a", "5", dst])
        if r.returncode != 0:
            rejected.append((fid, "ffmpeg failed"))
            continue
        print("%-36s %.2f s  %5.1f -> %5.1f LUFS" % (fid, duration(dst), i, loudness(dst)))
    for fid, why in rejected:
        print("REJECTED", fid, why)


if __name__ == "__main__":
    main()
