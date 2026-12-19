"""Render the ten in-game performances as a separate 24-bit FLAC album.

python -B tools/sound/album.py build/album
The input is the 1804 notation used by render.py. No Ogg is transcoded.
"""
from hashlib import sha256
from pathlib import Path
from shutil import copyfile
from sys import argv

import numpy as np
import soundfile as sf

from render import CUES, JASMINE, AIR_I, HZ, OUT, master, perform

ROOT = OUT.parents[1]
ALBUM = "旧梦乡 · 广播里的人"
TITLES = [
    ("letter", "信箱里的夏天"),
    ("signal", "屋檐上的铜喉"),
    ("classroom", "空课桌"),
    ("darkroom", "红灯下的两张相纸"),
    ("ferryman", "三号船"),
    ("tins", "柜边的灯"),
    ("brass", "檐下的回铃"),
    ("coil", "空着的一栏"),
    ("after_rain", "雨停以前"),
    ("carbon", "复写纸"),
]


def album(folder):
    folder.mkdir(parents=True, exist_ok=False)
    playlist = ["#EXTM3U"]
    notes = [
        ALBUM + "    /    十段演奏",
        "",
        "中国传统曲调。谱本出自 John Barrow，Travels in China，伦敦，1804 年，第六章。",
        "第 316 页  Moo-Lee-Wha   /   茉莉花",
        "https://www.gutenberg.org/files/28729/28729-h/images/i_mooleewha.png",
        "第 318 页  Chinese Popular Airs, No. I   /   中国流行曲，第一首",
        "https://www.gutenberg.org/files/28729/28729-h/images/ipopair1.png",
        "第 318 页  Chinese Popular Airs, No. II   /   中国流行曲，第二首",
        "https://www.gutenberg.org/files/28729/28729-h/images/ipopair2.png",
        "",
        "按三份公版谱图录入并重新配器、合成演奏。曲名取自游戏场景。",
        "44.1 kHz，24 位 FLAC。第 2 段模拟街头喇叭，保留单声道，其余九段为立体声。",
        "曲序与游戏内的配乐试听一致。不含雨声、对白或剧情音效。封面使用 OpenAI 内置图像生成工具制作。",
        "",
    ]
    total = 0.0
    for i, (key, title) in enumerate(TITLES, 1):
        spec = CUES[key]
        tune, begin, end = spec[:3]
        source = "茉莉花" if tune is JASMINE else ("中国流行曲 · 第一首" if tune is AIR_I else "中国流行曲 · 第二首")
        bars = f"{source}  {begin+1}–{end} 小节"
        mix = master(perform(key, spec))
        duration = len(mix) / HZ
        total += duration
        name = f"{i:02} {title}.flac"
        path = folder / name
        channels = 1 if mix.ndim == 1 else 2
        with sf.SoundFile(path, "w", HZ, channels, format="FLAC", subtype="PCM_24") as writer:
            writer.title = title
            writer.album = ALBUM
            writer.artist = "中国传统曲调 · Hollow 游戏配乐"
            writer.tracknumber = str(i)
            writer.comment = "Adapted from John Barrow, Travels in China, London 1804. " + bars
            writer.write(mix)
        with sf.SoundFile(path) as reader:
            assert reader.title == title and reader.samplerate == HZ and reader.subtype == "PCM_24"
            decoded = reader.read()
        assert decoded.shape == mix.shape
        assert np.max(np.abs(mix-decoded)) <= 1.0 / (2**22)
        # Match the exact duration and waveform of the corresponding game cue.
        compressed, rate = sf.read(OUT / (key + ".ogg"))
        assert compressed.shape == mix.shape and rate == HZ
        corr = np.corrcoef(mix.ravel(), compressed.ravel())[0, 1]
        assert corr > 0.985
        playlist.extend([f"#EXTINF:{duration:.3f},{title}", name])
        notes.append(f"{i:02}    {title}    {duration:6.3f} 秒    {bars}")
        print(f"{key:12} {duration:6.3f} s   peak={np.max(np.abs(mix)):.3f}   match={corr:.6f}",flush=True)
    copyfile(ROOT / "assets" / "paintings" / "monsoon.png", folder / "cover.png")
    (folder / "怀声镇.m3u8").write_text("\n".join(playlist)+"\n",encoding="utf8")
    notes.append(f"\n合计    {total:.3f} 秒")
    (folder / "曲目与谱本.txt").write_text("\n".join(notes)+"\n",encoding="utf-8-sig")
    hashes = [sha256(p.read_bytes()).hexdigest()+"  "+p.name for p in sorted(folder.iterdir()) if p.is_file()]
    (folder / "SHA256SUMS.txt").write_text("\n".join(hashes)+"\n",encoding="utf8")
    print(f"ALBUM_OK: {len(TITLES)} FLAC performances, {total:.3f} seconds",flush=True)


if __name__ == "__main__":
    album(Path(argv[1]))
