"""Cut the short preview from a packed camera render and a real input journey.

Examples and exact production settings live in docs/v60/QA.md. Titles use the
same local faces as the game. No outside footage or recorded desktop audio.
"""
from pathlib import Path
import argparse
import csv
import hashlib
import json
import re
import shutil
import subprocess

import numpy as np
from movie_chapters import FPS, ROOT, require, stamp, probe, luma

RATE = 48000
# For camera takes, advance by "skip" frames. For a recorded action, the
# marker is the first matching frame of the checkpoint, before the reading pause.
# The three interactive takes keep the original HUD and an unmodified view.
CUTS = [
    ("12_tape", 7, 112, "磁带存档   /   2003.07.17", "怀声镇寻人广播"),
    ("01_gate", 6, 133, "怀声镇   /   二十三年后", "这回，沿着车辙往里走。"),
    ("02_lane", 12, 82, "", ""),
    ("03_cover", 7, 87, "", ""),
    ("04_workbench", 3, 94, "", ""),
    ("05_wheel", 7, 83, "", ""),
    ("06_bike", 5, 129, "01    旧街修理铺", "两张取件签，认的是同一辆车吗？"),
    ("s_14_hub", -48, 74, "", ""),
    ("09_dock", 5, 92, "", ""),
    ("10_letter", 6, 113, "02    西埠候船室", "父亲坐在窗里，还是窗外？"),
    ("11_glass", 6, 86, "", ""),
    ("s_23_right", -50, 100, "", ""),
    ("07_bowls", 7, 122, "03    怀声祠", "第三只碗，是给谁留的？"),
    ("s_33_readable", -39, 73, "", ""),
    ("08_sky", 4, 169, "", ""),
]


def fade(t0, t1, length=0.34):
    return f"'min(1,max(0,min((t-{t0})/{length},({t1}-t)/{length})))'"


def title(text, size, x, y, alpha, gold=False, bold=True):
    face = "HuaishengSerif" if bold else "HuaishengSans"
    ink = "FFD08B" if gold else "FFF4D8"
    return (f"drawtext=fontfile=assets/fonts/{face}.ttf:text='{text}':fontsize={size}:"
            f"fontcolor=0x{ink}:x={x}:y={y}:alpha={alpha}:shadowx=1:shadowy=3:"
            "shadowcolor=0x080F0E@0.84:expansion=none")


def slate(small, large):
    # Make a separate transparent title band in the lower left. The type and
    # ink wash enter and leave together, without obscuring any player controls.
    return [
        "drawbox=x=84:y=796:w=976:h=178:color=0x081B1B@0.83:t=fill",
        "drawbox=x=84:y=796:w=6:h=178:color=0xDCA352:t=fill",
        "drawbox=x=124:y=836:w=11:h=11:color=0xC06141:t=fill",
        title(small, 29, 154, 826, "1", True, False),
        title(large, 48, 121, 883, "1"),
    ]


def end_card(duration):
    a = fade(0.28, duration - .48, .70)
    return [
        "drawbox=x=0:y=0:w=iw:h=ih:color=0x041312@0.52:t=fill",
        title("旧 梦 乡", 155, "(w-text_w)/2", 297, a),
        title("广 播 里 的 人", 47, "(w-text_w)/2", 516, a, True),
        title("旧 街 拾 遗     /     v6.0.0", 37, "(w-text_w)/2", 680, a, False, False),
        title("Windows x64    ·    简体中文", 26, "(w-text_w)/2", 932, a, True, False),
    ]


def action_starts(ff, video, markers):
    """Avoid landing inside a long static hold after a recorded action.

    Isolate the change in the central puzzle panel. The gutters contain moving
    rain. Only use this to choose in/out frames, never to change the picture.
    """
    frames = luma(ff, video).reshape(-1, 54, 96)[:, 15:39, 25:71]
    starts = {}
    keys = list(markers)
    for name, _, _, _, _ in CUTS:
        if not name.startswith("s_"):
            continue
        left = markers[keys[keys.index(name) - 1]]
        right = markers[name]
        before = frames[left:right + 1].astype(np.float32)
        difference = np.mean((before - before[-1]) ** 2, axis=(1, 2))
        signal = float(np.percentile(difference, 95))
        require(signal > 5, f"check panel motion in {name}")
        changed = np.flatnonzero(difference > max(1, signal * .06))
        require(len(changed) > 0, name)
        starts[name] = left + int(changed[-1]) + 1
    return starts


def soundtrack(args, graph, rows, camera, walk, walk_gain, total, offset):
    """Bridge picture cuts with overlapping rain; keep effects tied to the action."""
    source = ROOT / "assets/sound/street"
    xf = 8  # half the overlap on either side of a picture cut, in frames
    units = RATE // FPS
    for channel, path in enumerate((camera, walk)):
        args.extend(["-vn", "-i", path])
        indices = [i for i, row in enumerate(rows) if (row[1] == "input") == bool(channel)]
        labels = "".join(f"[src{i}]" for i in indices)
        graph.append(f"[{offset + channel}:a]aresample={RATE},aformat=channel_layouts=stereo,"
                     f"asplit={len(indices)}{labels}")
    ambient = {
        "12_tape": 11, "03_cover": 8, "04_workbench": 8, "05_wheel": 8,
        "07_bowls": 8, "08_sky": 7, "s_14_hub": 11, "s_23_right": 3,
    }
    starts = {}
    pos = 0
    track = "[a0]"
    for i, (label, kind, first, length, _, _) in enumerate(rows):
        volume = ambient.get(label, 10) - (walk_gain if kind == "input" else 0)
        begin = (first - (xf if i else 0)) * units
        end = (first + length + (xf if i + 1 < len(rows) else 0)) * units
        require(begin >= 0, f"need extra audio before {label}")
        graph.append(f"[src{i}]atrim=start_sample={begin}:end_sample={end},"
                     f"asetpts=N/SR/TB,volume={volume}dB[a{i}]")
        if i:
            graph.append(f"{track}[a{i}]acrossfade=ns={2 * xf * units}:c1=qsin:c2=qsin[join{i}]")
            track = f"[join{i}]"
        starts[label] = pos
        pos += length
    graph.append(f"{track}highpass=f=48,highshelf=f=3400:g=-3.5,afade=in:d=0.35[nat]")

    # Keep the sleeve and ratchet audible under the rain. Use the wall wheel's
    # actual deceleration curve from scripts/sound/street_foley.gd.
    for effect in ("linen", "click", "chime", "empty_bench"):
        args.extend(["-i", source / (effect + ".wav")])
    overlay = ["[nat]"]
    linen, click, bowl, theme = range(offset + 2, offset + 6)
    def add(label, destination, when, gain):
        delay = round(when * RATE)
        graph.append(f"{label}aresample={RATE},aformat=channel_layouts=stereo,"
                     f"volume={gain}dB,adelay={delay}S:all=1[{destination}]")
        overlay.append("[" + destination + "]")

    add(f"[{linen}:a]", "canopy", (starts["03_cover"] + 13) / FPS - .18, -4)
    graph.append(f"[{click}:a]asplit=12" + "".join(f"[tooth{n}]" for n in range(12)))
    elapsed = (starts["05_wheel"] + 13) / FPS
    for n in range(12):
        add(f"[tooth{n}]", f"ratchet{n}", elapsed, -3.0 - .58 * n)
        elapsed += .054 + .355 * ((n + 1) / 12) ** 2
    # The metal strike is 0.81 s into the original foley. The last note of
    # Empty Bench falls about 3.8 s in, shortly after the title comes up.
    add(f"[{bowl}:a]", "porcelain", (starts["s_33_readable"] + 39) / FPS - .81, 0)
    add(f"[{theme}:a]", "music", starts["08_sky"] / FPS + .82 - 3.8, -1.25)
    graph.append("".join(overlay) + f"amix=inputs={len(overlay)}:duration=first:normalize=0,"
                 f"alimiter=limit=0.88:level=false:latency=1,afade=out:st={total / FPS - 1.65:.6f}:d=1.65[mix]")


def prepare(ff, folder, walk, marks, output):
    data = json.loads((folder / "takes.json").read_text("utf8"))
    camera = folder / "camera.avi"
    names = {r["label"]: r for r in data}
    with marks.open(encoding="utf8") as f:
        checkpoints = {r["stage"]: int(r["frame"]) for r in csv.DictReader(f)}
    require(camera.is_file() and walk.is_file(), "missing camera or walk video")
    actions = action_starts(ff, walk, checkpoints)
    walk_gain = json.loads((walk.parent / "movie.json").read_text("utf8"))["playback_gain_db"]
    args = [ff, "-nostdin", "-n", "-v", "error", "-filter_complex_threads", "3"]
    graph, rows = [], []
    for i, (name, skip, length, small, large) in enumerate(CUTS):
        is_ui = name.startswith("s_")
        if is_ui:
            first, src = actions[name] + skip, walk
        else:
            spec = names[name]
            require(skip >= 0 and skip + length <= spec["frames"], f"short take {name}")
            first, src = spec["first"] + skip, camera
        require(first >= 0, "early cut")
        duration = length / FPS
        rows.append([name, "input" if is_ui else "camera", first, length, small, large])
        args.extend(["-threads", "1", "-ss", f"{first / FPS:.9f}", "-t", f"{duration + 0.16:.9f}", "-i", src])
        picture = [f"trim=end_frame={length}", "setpts=PTS-STARTPTS",
                   "scale=1920:1080:flags=lanczos:out_range=tv", "format=yuv420p", "setsar=1", "settb=1/30"]
        if small or name == "08_sky":
            ornaments = slate(small, large) if small else end_card(duration)
            picture.append(f"split=2[bg{i}][bare{i}]")
            graph.append(f"[{i}:v]" + ",".join(picture))
            graph.append(f"[bare{i}]" + ",".join(ornaments) + f"[card{i}]")
            ramp = fade(.16, duration-.08, .40) if small else "'clip(T/1.1,0,1)'"
            picture = [f"[bg{i}][card{i}]blend=all_expr='A+(B-A)*" + ramp.strip("'").replace("t-", "T-").replace("-t", "-T") + "'"]
        else:
            picture[0] = f"[{i}:v]" + picture[0]
        if i == 0:
            picture.append("fade=in:s=0:n=18")
        if name == "08_sky":
            picture.append(f"fade=out:s={length-23}:n=22")
        graph.append(",".join(picture) + f"[v{i}]")
    total = sum(c[2] for c in CUTS)
    index = len(CUTS)
    graph.append("".join(f"[v{i}]" for i in range(index)) + f"concat=n={index}:v=1:a=0[video]")
    soundtrack(args, graph, rows, camera, walk, walk_gain, total, index)
    filters = output / "preview.ffscript"
    filters.write_bytes((";\n".join(graph) + "\n").encode("utf8"))
    dest = output / "Hollow-6.0.0-Preview.mp4"
    args.extend(["-/filter_complex", filters, "-map", "[video]", "-map", "[mix]",
                 "-r", str(FPS), "-fps_mode", "cfr", "-threads", "4", "-c:v", "libx264",
                 "-preset", "medium", "-crf", "17", "-pix_fmt", "yuv420p", "-c:a", "aac",
                 "-b:a", "192k", "-metadata", "title=旧梦乡 · 广播里的人　/　旧街拾遗",
                 "-movflags", "+faststart", dest])
    with (output / "preview.csv").open("x", encoding="utf8", newline="") as f:
        writer = csv.writer(f, lineterminator="\n")
        writer.writerow(["time", "source", "kind", "source_frame", "duration_frames", "caption", "line"])
        start = 0
        for row in rows:
            writer.writerow([stamp(start)] + row)
            start += row[3]
    return args, dest, total


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("series", help="camera render from preview.ps1")
    parser.add_argument("--walk", type=Path, required=True, help="folder from movie_chapters.py")
    parser.add_argument("--output", type=Path, required=True, help="new working folder")
    parser.add_argument("--ffmpeg", default="ffmpeg", help="path to FFmpeg 9 with libfreetype and libx264")
    args = parser.parse_args()
    require(re.fullmatch(r"[A-Za-z0-9_-]+", args.series), "invalid series")
    folder = ROOT / "build/qa60" / args.series
    ff = shutil.which(args.ffmpeg)
    require(ff is not None, "ffmpeg not found")
    fp = shutil.which(str(Path(ff).with_name("ffprobe" + Path(ff).suffix))) or shutil.which("ffprobe")
    require(fp is not None, "ffprobe not found")
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=False)
    walkthrough = args.walk.resolve() / "Hollow-6.0.0-Street-Walk.mp4"
    camera = folder / "camera.avi"
    for source in (camera, walkthrough):
        info = json.loads(subprocess.check_output([
            fp, "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=width,height",
            "-of", "json", source,
        ]))["streams"]
        require(info == [{"width": 1920, "height": 1080}], f"expect a 1080p source for {source.name}")
    settings, dest, total = prepare(ff, folder, walkthrough, args.walk / "movie-frames.csv", output)
    subprocess.run(settings, check=True, cwd=ROOT)
    video, audio, _ = probe(fp, dest)
    require((video["width"], video["height"]) == (1920, 1080), "check dimensions")
    require(int(video["nb_frames"]) == total and int(audio["sample_rate"]) == RATE, "check timeline")
    p = subprocess.run([ff, "-nostdin", "-hide_banner", "-nostats", "-xerror",
                        "-i", dest, "-vf", "blackdetect=d=0.4:pix_th=0.05", "-af", "volumedetect",
                        "-f", "null", "-"], stderr=subprocess.PIPE, check=True)
    lines = p.stderr.decode("utf8", "replace")
    levels = {k: float(value) for k, value in re.findall(r"(max|mean)_volume: ([-\d.]+) dB", lines)}
    require("black_start" not in lines and -36 < levels["max"] < 0, "check preview for black or clipped output")
    stats = dict(fps=FPS, frames=total, duration=float(video["duration"]),
                 width=video["width"], height=video["height"], channels=audio["channels"],
                 sample_rate=RATE, levels_db=levels, cuts=len(CUTS),
                 input_clips=sum(c[0].startswith("s_") for c in CUTS),
                 sha256=hashlib.sha256(dest.read_bytes()).hexdigest())
    (output / "preview.json").write_bytes((json.dumps(stats, indent=2) + "\n").encode("utf8"))
    print(f"PREVIEW_OK {total} frames / {stamp(total)}, dBFS {levels}")


if __name__ == "__main__":
    main()
