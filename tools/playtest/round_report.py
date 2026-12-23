"""Local evidence index. Each frame links to its untouched file. Never fills in failed runs."""
import json, pathlib, sys
from html import escape as h
from urllib.parse import quote
import os
root = pathlib.Path(__file__).resolve().parents[2]
out = root / "build/iteration-lead/R2-R3-试玩验收.html"
loops = root / "build/loops"
r3 = sys.argv[1] if len(sys.argv)>1 else "r3-route"
def url(p): return quote(os.path.relpath(p, out.parent).replace(chr(92), "/"),safe="/")
def link(path, caption):
    return '<a href="'+url(path)+'">'+h(caption)+'</a>' if path.is_file() else ''
def card(p, title):
    if not p.is_file():return ''
    return f'<figure><a href="{url(p)}"><img alt="{h(title)}" loading="lazy" src="{url(p)}"></a><figcaption>{h(title)}</figcaption></figure>'
def datum(path): return json.loads(path.read_text(encoding="utf-8-sig"))
buf=["""<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>旧梦乡｜试玩迭代实录</title><style>
body{margin:2em auto;padding:0 1em;max-width:1500px;font:16px/1.65 system-ui;color:#222f32;background:#fcf8ed}
h1{margin-bottom:0}h2{border-top:2px solid #a79f90;padding-top:1em}p{max-width:76em}
a{color:#16604f}.gallery{display:flex;flex-wrap:wrap;gap:.55em}.gallery figure{flex:1 1 300px;margin:0}img{width:100%;display:block}figcaption{font-size:14px}
code,td{font-variant-numeric:tabular-nums}table{border-collapse:collapse}th,td{border-bottom:1px solid #b9ae95;padding:.35em .7em;text-align:left}video{max-width:100%;max-height:68vh}
</style><h1>旧梦乡｜怀声镇试玩迭代</h1><p>Windows 本机候选。图为游戏输出，点图可看原帧。固定机位、模拟键鼠走访、无头检查单独列出。请勿将其当作真人盲测或正式发布。</p>"""]
for heading, fname, stages in [
    ("账簿读完之后，下一站要做什么？","07_next.png",[("r1-route","R1｜游戏输入"),("r2-perf-b","R2｜游戏输入"),(r3,"R3｜游戏输入")]),
    ("值班日志：从实走路线接近桌前","10_radio_desk.png",[("r1-route","R1"),("r2-perf-b","R2"),(r3,"R3")]),
    ("墙上的停播通知：同机位比较","11_radio_notice.png",[("r1-fixed","R1｜固定机位"),("r2-fixed","R2｜固定机位")])]:
    cards="".join(card(loops / d / fname, caption) for d,caption in stages)
    if cards: buf.append("<h2>"+heading+"</h2><div class=gallery>"+cards+"</div>")
buf+=["<h2>走访、成品与原始证据</h2>"]
for p in sorted((root/"dist").glob("r*-*/Hollow-*-Godot472/Play.cmd")):
    buf.append("<p>"+h(p.parent.parent.name)+"　打开包目录后双击　"+link(p,"Play.cmd")+"</p>")
for p in sorted(loops.glob("*/*.mp4")):
    buf.append("<p>"+link(p,p.parent.name+"｜"+p.name)+"</p>")
for p in sorted(loops.glob("r[23]*/end.log")):
    if "FULL_JOURNEY_OK" in p.read_text(encoding="utf-8-sig",errors="replace"):
        buf.append("<p>"+link(p,p.parent.name+"｜完整结局走访")+"</p>")
for p in sorted((root/"build/iteration-pack").glob("r[23]-*/r2.log")):
    buf.append("<p>"+link(p,p.parent.name+"｜与主工程隔离的出包检查")+"</p>")
buf+=["<h2>短线实测（原始采样，不作提速宣传）</h2><p>未计入录制视频的帧率。每行是一次完成的路线，受窗口焦点及同时活动影响；失败运行没有混入。进门包含输入与加载，不能归因于单一模型。</p><table><tr><th>记录</th><th>路线</th><th>旧街平均 / P95</th><th>街→店</th><th>原始数据</th>"]
for p in sorted(loops.glob("*/route.json")):
    d=datum(p); w=d.get("walk_frames",{}).get("street"); first=next((a for a in d.get("transitions",[]) if a["from"]=="street" and a["to"]=="shop"),None)
    if not w or not first or d.get("window")!="(1920, 1080)" or d.get("movie") or d.get("reverse") or "movie" in p.parent.name or d.get("guidance") or abs(d.get("metres",0)-39.69)>.08: continue
    buf.append(f"<tr><td>{h(p.parent.name)}</td><td>{d['metres']:.2f} m</td><td>{w['avg_fps']:.1f} fps / {w['p95_ms']:.2f} ms</td><td>{first['elapsed_ms']:.1f} ms</td><td>{link(p,'JSON')}</td></tr>")
buf.append("</table></html>")
out.parent.mkdir(parents=True,exist_ok=True);out.write_text(chr(10).join(buf),encoding="utf-8")
