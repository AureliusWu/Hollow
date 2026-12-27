"""Check v6 Windows walkthroughs and export aggregate CSVs without player data."""
from pathlib import Path
import argparse
import collections
import csv
import hashlib
import json
import re

ROOT = Path(__file__).resolve().parents[2] / "build" / "qa60"
ROUTES = ("street", "reverse", "main", "before", "after", "movie")


def require(ok, message):
    if not ok:
        raise ValueError(message)


def write(path, records):
    with path.open("x", encoding="utf-8", newline="") as stream:
        out = csv.DictWriter(stream, fieldnames=records[0], lineterminator="\n")
        out.writeheader()
        out.writerows(records)


def inspect_frames(name, launches):
    """Inspect the checkpoints themselves without copying any player data."""
    from PIL import Image, ImageStat

    base = ROOT / name
    ids = set()
    for launch in launches:
        report = json.loads((base / (launch["phase"] + ".json")).read_text("utf8"))
        steps = [s["stage"] for s in report["stages"]]
        require(len(set(steps)) == len(steps), f"repeated checkpoint in {name}")
        # The resume launch shares the same directory, replacing 01_arrival.
        require(not ids or ids.intersection(steps) == {"01_arrival"}, "unexpected overwrite")
        ids.update(steps)
    dimensions = {launch["resolution"] for launch in launches}
    require(len(dimensions) == 1, f"resolution changed in {name}")
    size = dimensions.pop()
    expected = tuple(map(int, size.split("x")))
    files = [p for p in (base / "profile").rglob("*.png") if p.stem in ids]
    require(len(files) == len(ids) and {p.stem for p in files} == ids,
            f"missing or duplicate checkpoint image in {name}")
    hashes, contrast, means = set(), [], []
    for png in files:
        with Image.open(png) as image:
            require(image.format == "PNG" and image.size == expected
                    and image.mode in ("RGB", "RGBA"), f"check size and format of {png.name}")
            image.verify()
        with Image.open(png) as image:
            image.load()
            stats = ImageStat.Stat(image)
            contrast.append(sum(stats.stddev[:3]) / 3)
            require(contrast[-1] > 3, f"possibly blank frame {png.name} in {name}")
            means.append(sum(x * w for x, w in zip(stats.mean, (0.2126, 0.7152, 0.0722))))
        hashes.add(hashlib.sha256(png.read_bytes()).digest())
    return dict(series=name, launches=len(launches), size=size, unique_stage_ids=len(ids),
                unique_png=len(hashes), min_channel_stddev=round(min(contrast), 2),
                min_mean_luma=round(min(means), 2), max_mean_luma=round(max(means), 2))


def process(route, name, rows, doors, require_timings=False):
    require(route in ROUTES and re.fullmatch(r"[a-zA-Z0-9_-]+", name), "expected route=series")
    base = ROOT / name
    movie = route == "movie"
    side = route != "main"
    ending = {"main": "end_air", "before": "end_air", "after": "end_paper"}.get(route, "")
    alt = int(route in ("reverse", "after"))
    cache = base / "cache-source.txt"
    seed = cache.read_text("ascii").split()[0] if cache.exists() else "fresh"
    original = None
    for phase in (["walk", "resume"] if route in ("street", "reverse") else ["walk"]):
        report = json.loads((base / (phase + ".json")).read_text("utf-8"))
        output = (base / (phase + ".out")).read_text("utf-8", errors="replace")
        log = output + "".join((base / (phase + ext)).read_text("utf-8", errors="replace")
                                for ext in (".err", ".log"))
        require(not re.search(r"ERROR:|WARNING:|PLAYER_INTERRUPTED|Parse Error:", log), name)
        require(report["display"] == "Windows" and report["renderer"] == "gl_compatibility"
                and report["version"] == "6.0.0" and report["exported"] is not movie
                and report["movie"] is movie and not report["movement_represses"], name)
        steps = report["stages"]
        require(steps and steps[0]["stage"] == "01_arrival" and not steps[0]["clues"], name)
        expected = 47 if ending else 0
        require(report["ending"] == ending and report["main_count"] == expected, name)
        file = report["street_file"]
        facts = file.get("facts", [])
        choices = file.get("decisions", {})
        if phase == "resume":
            require(file == original and steps[-1]["stage"] == "s_resume", name)
        else:
            require(report["metres_walked"] > 100 and report["walking_ticks"] > 0, name)
            original = file
        if side:
            require(len(facts) == len(set(facts)) >= 21 and len(file["pins"]) == 2
                    and choices == {"bike": alt, "seat": 1 - alt, "bowl": alt}, name)
            if phase == "walk":
                sub = [s for s in steps if s["stage"].startswith("s_")]
                require(sub[0]["stage"] == "s_01_quiet" and sub[-1]["stage"] == "s_40_town"
                        and len(sub[0]["clues"]) == (47 if route == "after" else 0)
                        and all(s["clues"] == sub[0]["clues"] for s in sub), name)
        else:
            require(not facts and not choices, name)
        if ending:
            require(len(steps[-1]["clues"]) == 47 and ending in steps[-1]["clues"], name)
        ports = report["transitions"]
        draws = [json.loads(line.split(" ", 1)[1]) for line in output.splitlines()
                 if line.startswith("DOOR_PROFILE ")]
        visits = collections.Counter()
        if require_timings and not movie:
            require(draws, f"set HOLLOW_PROFILE_DOORS=1 before recording {name}")
        if draws:
            require(draws[0]["zone"] == "street", "opening render missing " + name)
            require(len(draws) == len(ports) + 1, "incomplete door log " + name)
        rows.append(dict(series=name, route=route, phase=phase, exe=report["exported"],
                         resolution="x".join(re.findall(r"\d+", report["resolution"])),
                         cache_from=seed if phase == "walk" else name,
                         stages=len(steps), switches=len(ports), main=expected, side=len(facts),
                         ending=ending, bike=choices.get("bike"), seat=choices.get("seat"),
                         bowl=choices.get("bowl"), metres=round(report["metres_walked"], 1),
                         represses=len(report["movement_represses"])))
        for idx, port in enumerate(ports):
            dest = port["to"]
            visits[dest] += 1
            draw = draws[idx + 1] if draws else {}
            require(draw.get("zone", dest) == dest and port["elapsed_ms"] >= 0, name)
            # Movie Maker's time base is synthetic. Never mix it with real-time costs.
            if not movie:
                if draws:
                    require(0 <= draw["first_draw"] and 0 <= draw["save"]
                            and draw["first_draw"] + draw["save"] <= port["elapsed_ms"] + 1.0,
                            f"timings outside transition {idx + 1} in {name}")
                doors.append(dict(series=name, step=idx + 1, origin=port["from"], dest=dest,
                                  visit=visits[dest], elapsed_ms=round(port["elapsed_ms"], 2),
                                  first_draw_ms=draw.get("first_draw"), save_ms=draw.get("save")))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("walks", nargs="+", help="route=series, e.g. street=east01")
    parser.add_argument("--output", type=Path, required=True, help="New results directory")
    parser.add_argument("--check-frames", action="store_true", help="validate each PNG using Pillow")
    parser.add_argument("--require-timings", action="store_true", help="reject missing real-time door logs")
    args = parser.parse_args()
    rows, doors, images = [], [], []
    for job in args.walks:
        route, name = job.split("=", 1)
        offset = len(rows)
        require(not any(row["series"] == name for row in rows), f"duplicate series {name}")
        process(route, name, rows, doors, args.require_timings)
        if args.check_frames:
            images.append(inspect_frames(name, rows[offset:]))
    args.output.mkdir(parents=True, exist_ok=False)
    write(args.output / "windows-walks.csv", rows)
    if doors:
        write(args.output / "doors.csv", doors)
    if images:
        write(args.output / "frame-inspection.csv", images)
        print(f"{sum(r['unique_stage_ids'] for r in images)} checkpoint images decoded")
    print(f"{len(rows)} processes checked, {len(doors)} real-time transitions")


if __name__ == "__main__":
    main()
