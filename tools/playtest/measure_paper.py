"""Measure the same 1080p desk crop after the input route, not a paused inspection card.

Usage: python tools/playtest/measure_paper.py build/loops/r1-route/10_radio_desk.png ...
The rectangular area includes a printed row and the blank ruled paper below it; it
excludes the meter behind the page. Verify camera registration before comparison.
The result is a localized diagnostic, not a brightness score for every room.
"""
import argparse
from pathlib import Path
import json
from PIL import Image, ImageChops, ImageStat

PAGE = (864, 503, 1052, 528)
CONTROL = (380, 620, 580, 720)  # desk drawer outside the changed paper
def sample(path, first):
    with Image.open(path) as source:
        im = source.convert("RGB")
    if im.size != (1920, 1080):
        raise ValueError(f"{path}: expected actual 1920x1080, got {im.size}")
    crop = im.crop(PAGE)
    count = crop.width * crop.height
    pixels = tuple(zip(*[iter(crop.tobytes())]*3))
    clip = sum(r == 255 and g == 255 for r, g, _ in pixels)
    y = sorted(round(.2126*r + .7152*g + .0722*b) for r, g, b in pixels)
    control = im.crop(CONTROL)
    ref = ImageStat.Stat(ImageChops.difference(control, first or control)).mean
    return control, dict(file=str(path), sample_px=count, rg_clip_px=clip,
        rg_clip_pct=round(100*clip/count, 2),
        rgb_mean=[round(n,1) for n in ImageStat.Stat(crop).mean],
        luma_p5=y[round((count-1)*.05)], luma_p95=y[round((count-1)*.95)],
        unchanged_desk_rgb_mae=[round(n,3) for n in ref])
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("frames", type=Path, nargs="+")
    first=None
    for path in p.parse_args().frames:
        control,row=sample(path,first)
        if first is None:
            first=control
        print(json.dumps(row,ensure_ascii=False))
if __name__=="__main__":
    main()
