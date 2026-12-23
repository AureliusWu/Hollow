"""Assemble selected original evidence for the owner; never copies save data or profiles."""
from pathlib import Path
import argparse, html, json, zipfile, hashlib, os
from urllib.parse import quote
ap=argparse.ArgumentParser()
ap.add_argument("last_run",help="directory in build/loops with completed R3 input route")
a=ap.parse_args()
r=Path(__file__).resolve().parents[2]; runs=r/"build/loops"; last=runs/a.last_run
d=json.loads((last/"route.json").read_text(encoding="utf-8-sig"))
if not d["real_events"] or d["guidance"] or abs(d["metres"]-39.69)>.1 or not {"ledger","log","poster"}.issubset(d["stages"][-1]["clues"]):
    raise RuntimeError("Incomplete real input route")
dst=r/"build/iteration-lead/怀声镇-R3-试玩证据.zip"
rows=[]
def add(p,name,desc):
    if not p.is_file(): raise FileNotFoundError(p)
    rows.append((p,name,desc))
for slug,label in [("r1-route","R1"),("r2-perf-b","R2"),(a.last_run,"R3")]:
    for fn,desc in [("07_next.png","读完账簿：当前问题与出口"),("10_radio_desk.png","走到广播站：桌面记录的层次")]:
        add(runs/slug/fn,f"截图/{label}-{fn}",label+"｜"+desc)
for slug,label in [("r1-fixed","R1"),("r2-fixed","R2")]:
    add(runs/slug/"11_radio_notice.png",f"截图/{label}-停播通知.png",label+"｜相同固定机位，不是步行录像")
for n,desc in [("r1-r2-r3-paper.jpg","三轮原帧同区裁切｜值班日志"),("r1-r2-notice.jpg","停播通知｜前后同机位"),("r1-r2-map.jpg","出口方位｜地图前后对比")]:
    if (runs/n).is_file(): add(runs/n,"对照/"+n,desc)
add(last/"route.json","记录/R3-输入路线.json","R3 终版：实际按键、三份证据与帧时")
r2movie=next((runs/"r2-movie").glob("*.mp4"),None)
if r2movie:
    add(r2movie,"录像/R2-告示到值班日志.mp4","R2 声画录像；不冒充 R3，也不作为跑分")
r3movies=sorted((p for p in runs.glob("r3*/*.mp4") if p.is_file() and p.stat().st_size>10000),key=lambda p:p.stat().st_mtime)
if r3movies:
    add(r3movies[-1],"录像/R3-候选实走.mp4","R3 最终候选：标题到广播站的连续游戏声画；非跑分")
for n in ["REVIEW-R2-R3.md"]:
    if (r/"docs/iterations"/n).is_file():add(r/"docs/iterations"/n,"说明/"+n,"制作与验收边界")
for name in ["paper-measurements.json"]:
    if (r/"build/iteration-lead"/name).is_file():add(r/"build/iteration-lead"/name,"记录/"+name,"同机位纸面量测")
if dst.exists(): raise FileExistsError(dst)
body=["<!doctype html><meta charset=utf-8><meta name=viewport content='width=device-width,initial-scale=1'><title>怀声镇试玩证据</title><style>body{font:17px/1.65 system-ui;max-width:920px;margin:32px auto;padding:0 16px;background:#fbf5e6;color:#233a34}img,video{width:100%;height:auto}a{color:#145648}figure{margin:24px 0}</style><h1>《旧梦乡》｜怀声镇迭代试玩</h1><p>R1、R2、R3 都是本机独立候选。输入由测试程序模拟；截图来自游戏，非概念图或真人盲测。点击画面可打开原图。</p>"]
with zipfile.ZipFile(dst,"x",compression=zipfile.ZIP_DEFLATED,compresslevel=1) as z:
    for p,n,desc in rows:
        z.write(p,n);url=quote(n,safe="/");cap=html.escape(desc)
        if n.endswith((".png",".jpg")):body.append(f"<figure><figcaption>{cap}</figcaption><a href='{url}'><img loading='lazy' src='{url}'></a></figure>")
        elif n.endswith(".mp4"):body.append(f"<h2>{cap}</h2><video controls preload='metadata' src='{url}'></video>")
        else:body.append(f"<p><a href='{url}'>{cap}</a></p>")
    z.writestr("从这里看.html",chr(10).join(body))
print(dst, dst.stat().st_size,hashlib.file_digest(dst.open("rb"),"sha256").hexdigest())
