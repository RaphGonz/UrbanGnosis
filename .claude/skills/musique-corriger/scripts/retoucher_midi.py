#!/usr/bin/env python3
"""retoucher_midi.py - retouches a la main, avant ou apres nettoyer_midi.py (Python 3.8+, sans dependance).

Commandes :
  info     IN.mid                         resume : pistes, notes, registre, mesures, tonalite
  to-json  IN.mid OUT.json                MIDI -> JSON editable
  from-json IN.json OUT.mid               JSON -> MIDI
  split    IN.mid OUTDIR                  1 fichier .mid par piste
  arrange  IN.mid OUT.mid --sections A=1-8,B=9-16 --order A,A,B,A
                                          recompose le morceau par blocs de mesures

Format JSON :
{"ppq":480,"bpm":120.0,"timesig":[4,4],
 "tracks":[{"name":"Lead","channel":0,"program":80,
            "notes":[[start_tick,dur_tick,pitch,velocity], ...]}]}
Canal 9 = batterie (General MIDI).
"""
import argparse, json, os, struct, sys

# ---------------------------------------------------------------- lecture

def _vlq(data, i):
    v = 0
    while True:
        b = data[i]; i += 1
        v = (v << 7) | (b & 0x7F)
        if b < 0x80:
            return v, i

def read_midi(path, default_bpm=120.0):
    data = open(path, "rb").read()
    if data[:4] != b"MThd":
        sys.exit("Fichier non MIDI : " + path)
    hlen = struct.unpack(">I", data[4:8])[0]
    fmt, ntrk, div = struct.unpack(">HHH", data[8:14])
    if div & 0x8000:
        sys.exit("Division SMPTE non geree.")
    ppq = div
    i = 8 + hlen
    bpm, timesig, tracks = None, [4, 4], []
    for _ in range(ntrk):
        if data[i:i+4] != b"MTrk":
            break
        tlen = struct.unpack(">I", data[i+4:i+8])[0]
        j, end = i + 8, i + 8 + tlen
        i = end
        tick, status = 0, 0
        name, program = None, None
        open_notes = {}  # (ch,pitch) -> list of (start, vel)
        notes_by_ch = {}
        while j < end:
            d, j = _vlq(data, j); tick += d
            b = data[j]
            if b == 0xFF:
                typ = data[j+1]; ln, j = _vlq(data, j+2)
                payload = data[j:j+ln]; j += ln
                if typ == 0x51 and bpm is None:
                    bpm = 60000000.0 / int.from_bytes(payload, "big")
                elif typ == 0x58:
                    timesig = [payload[0], 2 ** payload[1]]
                elif typ == 0x03 and name is None:
                    name = payload.decode("latin-1", "replace")
                elif typ == 0x2F:
                    break
                continue
            if b in (0xF0, 0xF7):
                ln, j = _vlq(data, j+1); j += ln; continue
            if b >= 0x80:
                status = b; j += 1
            kind, ch = status & 0xF0, status & 0x0F
            if kind in (0xC0, 0xD0):
                p1 = data[j]; j += 1
                if kind == 0xC0 and program is None:
                    program = p1
                continue
            p1, p2 = data[j], data[j+1]; j += 2
            if kind == 0x90 and p2 > 0:
                open_notes.setdefault((ch, p1), []).append((tick, p2))
            elif kind == 0x80 or (kind == 0x90 and p2 == 0):
                lst = open_notes.get((ch, p1))
                if lst:
                    s, v = lst.pop(0)
                    notes_by_ch.setdefault(ch, []).append([s, max(1, tick - s), p1, v])
        for (ch, p), lst in open_notes.items():
            for s, v in lst:
                notes_by_ch.setdefault(ch, []).append([s, ppq, p, v])
        base = name or os.path.splitext(os.path.basename(path))[0]
        for ch, notes in sorted(notes_by_ch.items()):
            notes.sort()
            nm = base if len(notes_by_ch) == 1 else "%s ch%d" % (base, ch + 1)
            tracks.append({"name": nm, "channel": ch,
                           "program": program if program is not None else 0,
                           "notes": notes})
    return {"ppq": ppq, "bpm": round(bpm or default_bpm, 3),
            "timesig": timesig, "tracks": tracks}

# ---------------------------------------------------------------- ecriture

def _wvlq(v):
    v = max(0, int(v))
    out = [v & 0x7F]; v >>= 7
    while v:
        out.append((v & 0x7F) | 0x80); v >>= 7
    return bytes(reversed(out))

def _chunk(events):
    body, last = b"", 0
    for t, ev in events:
        body += _wvlq(t - last) + ev; last = t
    body += _wvlq(0) + b"\xFF\x2F\x00"
    return b"MTrk" + struct.pack(">I", len(body)) + body

def write_midi(song, path):
    ppq = song["ppq"]
    num, den = song.get("timesig", [4, 4])
    tempo = int(round(60000000.0 / song["bpm"]))
    dpow = {1: 0, 2: 1, 4: 2, 8: 3, 16: 4, 32: 5}.get(den, 2)
    conductor = [(0, b"\xFF\x51\x03" + tempo.to_bytes(3, "big")),
                 (0, bytes([0xFF, 0x58, 4, num, dpow, 24, 8]))]
    chunks = [_chunk(conductor)]
    for tr in song["tracks"]:
        ch = tr.get("channel", 0) & 0x0F
        nm = tr.get("name", "Track").encode("latin-1", "replace")
        evs = [(0, b"\xFF\x03" + _wvlq(len(nm)) + nm)]
        if ch != 9:
            evs.append((0, bytes([0xC0 | ch, tr.get("program", 0) & 0x7F])))
        timed = []
        for s, d, p, v in tr["notes"]:
            s, d = max(0, int(s)), max(1, int(d))
            timed.append((s + d, 0, bytes([0x80 | ch, p & 0x7F, 0])))
            timed.append((s, 1, bytes([0x90 | ch, p & 0x7F, max(1, min(127, v))])))
        timed.sort(key=lambda x: (x[0], x[1]))
        evs += [(t, e) for t, _, e in timed]
        chunks.append(_chunk(evs))
    hdr = b"MThd" + struct.pack(">IHHH", 6, 1, len(chunks), ppq)
    open(path, "wb").write(hdr + b"".join(chunks))

# ---------------------------------------------------------------- analyse

NOTE_NAMES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
MODES = {"ionian": [0,2,4,5,7,9,11], "major": [0,2,4,5,7,9,11],
         "dorian": [0,2,3,5,7,9,10], "phrygian": [0,1,3,5,7,8,10],
         "lydian": [0,2,4,6,7,9,11], "mixolydian": [0,2,4,5,7,9,10],
         "aeolian": [0,2,3,5,7,8,10], "minor": [0,2,3,5,7,8,10],
         "harmonic_minor": [0,2,3,5,7,8,11], "locrian": [0,1,3,5,6,8,10]}
KS_MAJ = [6.35,2.23,3.48,2.33,4.38,4.09,2.52,5.19,2.39,3.66,2.29,2.88]
KS_MIN = [6.33,2.68,3.52,5.38,2.60,3.53,2.54,4.75,3.98,2.69,3.34,3.17]

def bar_ticks(song):
    num, den = song["timesig"]
    return int(song["ppq"] * 4 * num / den)

def _corr(a, b):
    ma, mb = sum(a)/12.0, sum(b)/12.0
    num = sum((x-ma)*(y-mb) for x, y in zip(a, b))
    da = sum((x-ma)**2 for x in a) ** .5; db = sum((y-mb)**2 for y in b) ** .5
    return num / (da*db) if da and db else 0

def detect_key(song):
    hist = [0.0]*12
    for tr in song["tracks"]:
        if tr.get("channel") == 9:
            continue
        for s, d, p, v in tr["notes"]:
            hist[p % 12] += d
    res = []
    for r in range(12):
        rot = hist[r:] + hist[:r]
        res.append((_corr(rot, KS_MAJ), NOTE_NAMES[r], "major"))
        res.append((_corr(rot, KS_MIN), NOTE_NAMES[r], "minor"))
    res.sort(reverse=True)
    return res[:3], hist

def cmd_info(a):
    song = read_midi(a.input, a.bpm)
    bt = bar_ticks(song)
    last = max([s+d for t in song["tracks"] for s, d, _, _ in t["notes"]] or [0])
    bars = last / bt if bt else 0
    secs = last / song["ppq"] * 60.0 / song["bpm"]
    print("PPQ %d | BPM %.2f | Mesure %d/%d | %.2f mesures | %.1f s" %
          (song["ppq"], song["bpm"], song["timesig"][0], song["timesig"][1], bars, secs))
    for k, t in enumerate(song["tracks"]):
        ns = t["notes"]
        if not ns:
            print("[%d] %s : vide" % (k, t["name"])); continue
        lo, hi = min(n[2] for n in ns), max(n[2] for n in ns)
        short = sum(1 for n in ns if n[1] < song["ppq"]/8)
        weak = sum(1 for n in ns if n[3] < 25)
        poly = _max_poly(ns)
        print("[%d] %s | canal %d | prog %d | %d notes | registre %s%d-%s%d | "
              "polyphonie max %d | courtes %d | faibles %d" %
              (k, t["name"], t["channel"]+1, t["program"], len(ns),
               NOTE_NAMES[lo%12], lo//12-1, NOTE_NAMES[hi%12], hi//12-1, poly, short, weak))
    top, _ = detect_key(song)
    print("Tonalite probable : " + ", ".join("%s %s (%.2f)" % (n, m, c) for c, n, m in top))

def _max_poly(ns):
    ev = sorted([(s, 1) for s, d, _, _ in ns] + [(s+d, -1) for s, d, _, _ in ns])
    cur = best = 0
    for _, x in ev:
        cur += x; best = max(best, cur)
    return best

# ---------------------------------------------------------------- traitements



def _cut(song, start, end):
    out = []
    for tr in song["tracks"]:
        ns = [[s - start, min(d, end - s), p, v] for s, d, p, v in tr["notes"] if start <= s < end]
        out.append(ns)
    return out

def cmd_arrange(a):
    song = read_midi(a.input, a.bpm)
    bt = bar_ticks(song)
    secs = {}
    for item in a.sections.split(","):
        nm, span = item.split("="); b1, b2 = span.split("-")
        secs[nm.strip()] = (int(b1), int(b2))
    new = [[] for _ in song["tracks"]]
    pos = 0
    for nm in a.order.split(","):
        b1, b2 = secs[nm.strip()]
        st, en = (b1 - 1) * bt, b2 * bt
        for k, ns in enumerate(_cut(song, st, en)):
            new[k] += [[s + pos, d, p, v] for s, d, p, v in ns]
        pos += en - st
    for k, tr in enumerate(song["tracks"]):
        tr["notes"] = new[k]
    write_midi(song, a.output)
    print("Arrangement : %d mesures, %.1f s" % (pos // bt, pos / song["ppq"] * 60 / song["bpm"]))



def cmd_split(a):
    song = read_midi(a.input, a.bpm)
    os.makedirs(a.outdir, exist_ok=True)
    for k, tr in enumerate(song["tracks"]):
        safe = "".join(c if c.isalnum() or c in " _-" else "_" for c in tr["name"]).strip()
        p = os.path.join(a.outdir, "%02d %s.mid" % (k, safe or "piste"))
        write_midi(dict(song, tracks=[tr]), p); print(p)

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--bpm", type=float, default=120.0, help="BPM si le fichier n'en a pas")
    sp = ap.add_subparsers(dest="cmd", required=True)
    p = sp.add_parser("info"); p.add_argument("input"); p.set_defaults(f=cmd_info)
    p = sp.add_parser("to-json"); p.add_argument("input"); p.add_argument("output")
    p.set_defaults(f=lambda a: json.dump(read_midi(a.input, a.bpm), open(a.output, "w"), indent=1))
    p = sp.add_parser("from-json"); p.add_argument("input"); p.add_argument("output")
    p.set_defaults(f=lambda a: write_midi(json.load(open(a.input)), a.output))
    p = sp.add_parser("split"); p.add_argument("input"); p.add_argument("outdir"); p.set_defaults(f=cmd_split)
    p = sp.add_parser("arrange"); p.add_argument("input"); p.add_argument("output")
    p.add_argument("--sections", required=True); p.add_argument("--order", required=True)
    p.set_defaults(f=cmd_arrange)
    a = ap.parse_args(); a.f(a)

if __name__ == "__main__":
    main()
