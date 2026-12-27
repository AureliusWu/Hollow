"""Add a chapter index to a v6 street recording without re-encoding the game.

Requires NumPy and FFmpeg with ffprobe. The game takes a PNG at each checkpoint.
Find that frame in the recording in route order, allowing for the player's turns,
the engine's loading time and the encoder's loss. Do not infer real frame times
from the fixed-step movie.
"""
import argparse
import csv
import hashlib
import json
import re
import shutil
import subprocess
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
CHAPTERS = [
    ("01_arrival", "镇口与走访设置"),
    ("s_02_south", "东巷 · 借用架旁的雨篷"),
    ("s_05_lamp", "修理铺 · 穿堂与借用单"),
    ("s_12_fork", "车架与前轮 · 转动查号"),
    ("s_16_wu", "取件签 · 问话与回访"),
    ("s_20_letter", "候船室 · 许宁的信"),
    ("s_21_window", "侧窗 · 两块地砖上的试验"),
    ("s_27_watch", "候船室 · 寄物与交班"),
    ("s_31_shelf", "怀声祠 · 缺口碗"),
    ("s_37_radio", "两位街坊 · 听见与看见"),
    ("s_38_cloth", "祠前回访与旧街夜色"),
]
# A separate soft track can be turned on for a guided viewing. Keep the
# game text visible without captions by default.
CAPTIONS = [
    ("s_01_quiet", "把提示切到「只留问题」，先绕过告示栏。"),
    ("s_02_south", "沿着校墙边的车辙，走到邮政所背后。"),
    ("s_03_shelter", "拉环可以收放雨篷。听，雨声变轻了。"),
    ("s_04_unit", "周转簿上的「一」，指的是什么？按 F 翻面。"),
    ("s_05_lamp", "从这里能穿过修理铺，回到旧街。"),
    ("s_07_opt_in", "选「开始跟查」后，按 H 显示或收起指路。"),
    ("s_11_pins", "在刚走过的地方留两枚图钉。按 Q 看东巷详图。"),
    ("s_12_fork", "这辆车上有两处号码，车架和前轮要分开查。"),
    ("s_13_paint", "转动前轮。铜片对齐两道白漆时，按 E 辨读。"),
    ("s_16_wu", "把周转簿拿给吴婶看，听她认的是哪一件。"),
    ("s_bike_wrong", "可以点原件复核。这里直接选「换个判断」。"),
    ("s_17_rack", "这次选择分别挂签。也可以请两家一起来认。"),
    ("s_20_letter", "许宁寄来一封信，还有两张当年的速写。"),
    ("s_21_window", "记住白布结的位置，再往右挪一块地砖。"),
    ("s_24_dark", "按 L 遮住室内灯。哪一样东西看不见了？"),
    ("s_25_outside", "把复原用的新白布系到檐下，再试一次。"),
    ("s_27_watch", "确认了座位的位置，人名还得另找记录。"),
    ("s_29_return", "这次把座位图留在西埠。两种处理都能回访。"),
    ("s_31_shelf", "三只碗里，只有一只带着补钉。"),
    ("s_33_staples", "沿着补钉往下翻。看到底圈后按 E 核对。"),
    ("s_35_eaves", "回头看旧街，檐线和路灯恰好连在一起。"),
    ("s_37_radio", "向陈站长和吴婶问同一件事，留意他们的消息来源。"),
    ("s_bowl_wrong", "知道平时的用途，能推出那晚是谁用的吗？"),
    ("s_38_cloth", "洗净倒扣后，晾布和小牌留在了架上。"),
    ("s_39_closed", "走回镇口。三件事办完了，第一案仍可以从头查。"),
]
FPS = 30
PIXELS = 96 * 54


def require(ok, message):
    if not ok:
        raise ValueError(message)


def luma(ff, path):
    raw = subprocess.check_output([
        ff, "-nostdin", "-v", "error", "-xerror", "-threads", "3", "-i", path,
        "-filter_threads", "1", "-vf", "scale=96:54:flags=area", "-an",
        "-pix_fmt", "gray", "-f", "rawvideo", "-",
    ])
    return np.frombuffer(raw, dtype=np.uint8).reshape((-1, PIXELS))


def match(frames, references):
    """Find the least-cost ordered subsequence. The first still is held 65 frames.
    Later stills have 53 frames after the snap and 22 before the next one.
    """
    size = frames.shape[0]
    rhs = references.astype(np.float32)
    energy = (rhs * rhs).sum(axis=1)
    cost = np.empty((len(rhs), size), np.float64)
    for start in range(0, size, 288):
        x = frames[start:start + 288].astype(np.float32)
        error = (x * x).sum(axis=1)[:, None] + energy[None, :] - 2 * (x @ rhs.T)
        cost[:, start:start + len(x)] = np.maximum(0, error.T) / PIXELS
    total = cost.copy()
    back = []
    for i in range(1, len(rhs)):
        gap = 26 if i == 1 else 57
        prev = total[i - 1]
        lowest = np.minimum.accumulate(prev)
        indices = np.maximum.accumulate(np.where(prev == lowest, np.arange(size), 0))
        back.append((gap, indices))
        total[i, :gap] = np.inf
        total[i, gap:] += lowest[:-gap]
    best = [int(total[-1].argmin())]
    require(np.isfinite(total[-1, best[0]]), "recording too short for these checkpoints")
    for gap, indices in reversed(back):
        best.append(int(indices[best[-1] - gap]))
    best.reverse()
    rms = np.sqrt(cost[np.arange(len(best)), best])
    return best, rms


def stamp(frame):
    ms = round(frame * 1000 / FPS)
    return f"{ms // 60000:02d}:{ms // 1000 % 60:02d}.{ms % 1000:03d}"


def srt_time(frame):
    return "00:" + stamp(frame).replace(".", ",")


def write_captions(path, by_name, duration):
    starts = [max(0, by_name[name] - 12) for name, _ in CAPTIONS] + [duration]
    cards = []
    for i, (_, caption) in enumerate(CAPTIONS):
        start = starts[i]
        end = min(starts[i+1] - 3, start + 5 * FPS, duration)
        require(end - start >= 2 * FPS, f"short subtitle {i+1}")
        cards.append(f"{i+1}\n{srt_time(start)} --> {srt_time(end)}\n{caption}\n\n")
    path.write_bytes(("".join(cards).rstrip() + "\n").encode("utf8"))


def write_table(path, header, rows):
    with path.open("x", encoding="utf8", newline="") as f:
        table = csv.writer(f, lineterminator="\n")
        table.writerow(header)
        table.writerows(rows)


def probe(program, path):
    data = json.loads(subprocess.check_output([
        program, "-v", "error", "-show_streams", "-show_chapters",
        "-of", "json", path,
    ]).decode("utf8"))
    videos = [s for s in data["streams"] if s["codec_type"] == "video"]
    audio = [s for s in data["streams"] if s["codec_type"] == "audio"]
    require(len(videos) == len(audio) == 1, "expected a single video and audio pair")
    v, a = videos[0], audio[0]
    require(v["codec_name"] == "h264" and v["avg_frame_rate"] == f"{FPS}/1", "check picture")
    require(a["codec_name"] == "aac" and a["channels"] == 2, "check audio")
    require(abs(float(v["duration"]) - float(a["duration"])) < 0.10, "different durations")
    return v, a, data["chapters"]


def streamhash(ff, path):
    data = subprocess.check_output([
        ff, "-v", "error", "-nostdin", "-i", path, "-map", "0:v:0", "-map", "0:a:0",
        "-c", "copy", "-f", "streamhash", "-hash", "SHA256", "-",
    ]).decode("ascii")
    digests = re.findall(r"SHA256=([0-9a-fA-F]{64})", data)
    require(len(digests) == 2, "missing stream digest")
    return digests


def mark_optional(ffprobe, path):
    """The MOV muxer may enable the first text track even with disposition 0."""
    def subtitle():
        info = json.loads(subprocess.check_output([
            ffprobe, "-v", "error", "-select_streams", "s", "-show_streams", "-of", "json", path
        ]).decode("utf8"))
        tracks = info["streams"]
        require(len(tracks) == 1 and tracks[0]["codec_name"] == "mov_text"
                and tracks[0]["tags"]["language"] == "zho", "expected one Chinese subtitle track")
        return tracks[0]

    track = subtitle()
    if not track["disposition"]["default"]:
        return
    # Clear only the track_enabled bit of this specific timed-text track
    # (ISO BMFF track header). Do not touch the chapter, picture or sound tracks.
    target = int(track["id"], 0)
    with path.open("r+b") as f:
        def boxes(start, stop, label):
            pos = start
            while pos + 8 <= stop:
                f.seek(pos)
                length = int.from_bytes(f.read(4), "big")
                name = f.read(4)
                header = 8
                if length == 1:
                    length = int.from_bytes(f.read(8), "big")
                    header = 16
                elif length == 0:
                    length = stop - pos
                require(header <= length <= stop - pos, "unexpected MP4 box length")
                if name == label:
                    yield pos + header, pos + length
                pos += length

        positions = []
        for top in boxes(0, path.stat().st_size, b"moov"):
            for segment in boxes(*top, b"trak"):
                for pos, end in boxes(*segment, b"tkhd"):
                    f.seek(pos)
                    version = f.read(1)[0]
                    require(version in (0, 1) and end - pos >= 24, "bad track header")
                    f.seek(pos + (20 if version else 12))
                    if int.from_bytes(f.read(4), "big") == target:
                        positions.append(pos + 3)
        require(len(positions) == 1, "missing or duplicate text track")
        f.seek(positions[0])
        flags = f.read(1)[0]
        f.seek(positions[0])
        f.write(bytes([flags & 0xFE]))
    require(not subtitle()["disposition"]["default"], "subtitle should be selectable")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("series", help="a completed review.ps1 -Route movie series")
    parser.add_argument("--ffmpeg", default="ffmpeg")
    parser.add_argument("--output", type=Path, required=True, help="a new directory")
    parser.add_argument("--boost-db", type=float, default=0,
                        help="optional listening gain from the game AVI's original PCM, in dB")
    args = parser.parse_args()
    require(re.fullmatch(r"[A-Za-z0-9_-]+", args.series), "invalid series name")
    ff = shutil.which(args.ffmpeg)
    require(ff, "ffmpeg is required")
    ffprobe = shutil.which(str(Path(ff).with_name("ffprobe" + Path(ff).suffix))) or shutil.which("ffprobe")
    require(ffprobe, "ffprobe is required")
    folder = ROOT / "build" / "qa60" / args.series
    report = json.loads((folder / "walk.json").read_text("utf8"))
    require(report["movie"] and report["version"] == "6.0.0"
            and not report["movement_represses"], "not an uninterrupted v6 movie")
    source = folder / "walk.mp4"
    video, audio, _ = probe(ffprobe, source)
    frames = luma(ff, source)
    require(len(frames) == int(video["nb_frames"]), "frame count mismatch")
    names = [step["stage"] for step in report["stages"]]
    require(len(names) == len(set(names)) and names[-1] == "s_40_town", "incomplete recording")
    images = {}
    for png in (folder / "profile").rglob("*.png"):
        if png.stem in names:
            require(png.stem not in images, f"duplicate image {png.name}")
            images[png.stem] = png
    require(set(names) == set(images), "missing checkpoint images")
    refs = np.concatenate([luma(ff, images[name]) for name in names])
    hits, errors = match(frames, refs)
    require(len(hits) == len(names), "multiple frames in one screenshot")
    output = args.output
    require(0 <= args.boost_db <= 18, "invalid gain")
    output.mkdir(parents=True, exist_ok=False)
    if args.boost_db:
        # Use the original audio, never transcode a lossy track. Leave input
        # timing, channel placement, pauses, video and game settings intact.
        raw = folder / "walk.avi"
        tracks = json.loads(subprocess.check_output([
            ffprobe, "-v", "error", "-show_streams", "-of", "json", raw,
        ]))["streams"]
        picture, pcm = tracks
        require(picture["nb_frames"] == video["nb_frames"] and pcm["codec_name"].startswith("pcm_")
                and pcm["channels"] == 2 and pcm["sample_rate"] == audio["sample_rate"],
                "need the original movie and stereo audio")
        master = output / "listening-copy.mp4"
        subprocess.run([
            ff, "-nostdin", "-v", "error", "-xerror", "-n", "-i", source, "-vn", "-i", raw,
            "-map", "0:v:0", "-map", "1:a:0", "-c:v", "copy", "-c:a", "aac", "-b:a", "192k",
            "-af", f"volume={args.boost_db}dB,alimiter=limit=0.78:level=false:latency=1",
            "-movflags", "+faststart", master,
        ], check=True)
        probe(ffprobe, master)
        require(streamhash(ff, master)[0] == streamhash(ff, source)[0], "video changed in audio mix")
        source = master
    write_table(output / "movie-frames.csv", ["stage", "frame", "time", "rms_96x54_luma"],
                [(name, hit, stamp(hit), f"{err:.3f}") for name, hit, err in zip(names, hits, errors)])
    require(max(errors) < 6, f"check {names[int(errors.argmax())]} or inspect movie-frames.csv")
    by_name = dict(zip(names, hits))
    starts = [0 if i == 0 else by_name[name] - 14 for i, (name, _) in enumerate(CHAPTERS)]
    meta = [";FFMETADATA1", "title=旧梦乡 · 广播里的人 v6.0.0", "album=旧街拾遗"]
    rows = []
    for i, (name, title) in enumerate(CHAPTERS):
        start, end = starts[i], starts[i + 1] if i + 1 < len(starts) else len(frames)
        require(0 <= start < end, "invalid chapter interval")
        meta.extend(["[CHAPTER]", f"TIMEBASE=1/{FPS}", f"START={start}", f"END={end}", f"title={title}"])
        rows.append([i + 1, stamp(start), start, end, name, title])
    write_table(output / "chapters.csv", ["number", "time", "start", "end_exclusive", "stage", "title"], rows)
    metadata = output / "walk.ffmetadata"
    metadata.write_bytes(("\n".join(meta) + "\n").encode("utf8"))
    captions = output / "walk.zh-Hans.srt"
    write_captions(captions, by_name, len(frames))
    dest = output / "Hollow-6.0.0-Street-Walk.mp4"
    subprocess.run([ff, "-nostdin", "-v", "error", "-n", "-i", source,
                    "-f", "ffmetadata", "-i", metadata, "-f", "srt", "-i", captions,
                    "-map", "0:v:0", "-map", "0:a:0", "-map", "2:s:0",
                    "-map_metadata", "1", "-map_chapters", "1", "-c", "copy", "-c:s", "mov_text",
                    "-metadata:s:s:0", "language=zho", "-metadata:s:s:0", "handler_name=走访提示 · 简体中文",
                    "-disposition:s:0", "0",
                    # The automatic movie clock may reach 48 MHz when combining
                    # captions and video. Some chapter deltas then exceed INT_MAX.
                    "-movie_timescale", "48000", "-movflags", "+faststart", dest], check=True)
    mark_optional(ffprobe, dest)
    result, sound, chapters = probe(ffprobe, dest)
    require(result["nb_frames"] == video["nb_frames"], "recording length changed")
    require(len(chapters) == len(rows), "chapter count mismatch")
    for chapter, row in zip(chapters, rows):
        require(chapter["tags"]["title"] == row[-1], "chapter title mismatch")
        for field, frame in [("start_time", row[2]), ("end_time", row[3])]:
            require(abs(float(chapter[field]) - frame / FPS) < 0.002, "chapter time mismatch")
    decoded = subprocess.check_output([ff, "-nostdin", "-v", "error", "-i", dest,
                                       "-map", "0:s:0", "-c:s", "srt", "-f", "srt", "-"]).decode("utf8")
    require(decoded.rstrip("\r\n").splitlines() == captions.read_text("utf8").splitlines(), "check subtitle timing or text")
    digests = streamhash(ff, source)
    require(digests == streamhash(ff, dest), "remux altered stream data")
    logs = subprocess.run([ff, "-nostdin", "-hide_banner", "-nostats", "-xerror",
                           "-i", dest, "-map", "0:v:0", "-map", "0:a:0", "-af", "volumedetect",
                           "-f", "null", "-"], stderr=subprocess.PIPE, check=True).stderr.decode("utf8", "replace")
    levels = {k: float(value) for k, value in re.findall(r"(max|mean)_volume: ([-\d.]+) dB", logs)}
    require(-50 < levels["max"] <= 0, "check sound levels")
    summary = dict(fps=FPS, frames=len(frames), duration=float(result["duration"]),
                   width=result["width"], height=result["height"], channels=sound["channels"],
                   sample_rate=int(sound["sample_rate"]), levels_db=levels, source_stages=len(names),
                   playback_gain_db=args.boost_db, max_match_error=round(float(max(errors)), 3), chapters=len(chapters), captions=len(CAPTIONS),
                   video_stream_sha256=digests[0], audio_stream_sha256=digests[1],
                   sha256=hashlib.sha256(dest.read_bytes()).hexdigest())
    (output / "movie.json").write_bytes((json.dumps(summary, indent=2) + "\n").encode("utf8"))
    print(json.dumps(summary))


if __name__ == "__main__":
    main()
