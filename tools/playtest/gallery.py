"""Build a relocatable local playtest gallery; only reference observed files from the named runs."""
from pathlib import Path
from html import escape
from urllib.parse import quote
import json,sys,os
ROOT=Path(__file__).resolve().parents[2]
loops=ROOT/'build/loops'
out=ROOT/'build/iteration-lead/试玩验收.html'
slug='r2' if len(sys.argv)<2 else sys.argv[1]
def url(p):return quote(os.path.relpath(p,out.parent).replace('\\','/'),safe='/')
def image(p,cap):
    if not p.exists():return ''
    u=url(p);return f'<figure><a href="{u}"><img loading="lazy" alt="{escape(cap)}" src="{u}"></a><figcaption>{escape(cap)}</figcaption></figure>'
def link(p,label):return f'<a href="{url(p)}">{escape(label)}</a>' if p.exists() else ''
def info(p):return json.loads(p.read_text(encoding='utf-8-sig'))
ss=['<!doctype html><meta charset=utf-8><meta name=viewport content="width=device-width, initial-scale=1"><title>旧梦乡 · 连续试玩</title><style>body{background:#111b16;color:#e9ebdb;font:16px/1.65 system-ui;margin:24px auto;max-width:1420px;padding:0 16px}h1{font-size:35px}h2{margin-top:36px}a{color:#f1c780}b{color:#fff2cf}.set{display:flex;gap:10px;flex-wrap:wrap}figure{margin:0;flex:1 1 300px;min-width:0;background:#203128;padding:5px}img{width:100%;height:auto;display:block}figcaption{font-size:14px;padding:4px}td,th{border:1px solid #536054;padding:5px 12px;text-align:left}table{border-collapse:collapse}video{max-width:100%;max-height:70vh}</style><h1>旧梦乡 · 连续试玩</h1><p>本页展示测试时产生的原始游戏帧；点击可打开全尺寸原图。固定机位单列，不能冒充从标题走到现场。连续路线为本机模拟键鼠输入，不是真人盲测。</p>']
for mode,n,label in [('route','04_destination.png','读完镇口告示后的地图：附近学校不再误报入口'),('route','07_next.png','在小卖部读完赊账簿后如何离开'),('route','10_radio_desk.png','走近控制台的值班日志'),('fixed','11_radio_notice.png','墙上停播通知：相同固定构图'),('fixed','04_radio.png','广播控制台：相同固定构图')]:
    ss.append('<h2>'+label+'</h2><div class=set>')
    for stage,lbl in [('baseline','原候选'),('r1','第一轮'),(slug,'第二轮')]:
        ss.append(image(loops/f'{stage}-{mode}'/n,lbl+' ／ '+('正常输入' if mode=='route' else '固定机位')))
    ss.append('</div>')
ss.append('<h2>同一路线 · 实测记录</h2><p>只比较未录像的 1920×1080 线路。帧时只覆盖步行片段，进门耗时另列；短样本不证明全游戏稳定 60 FPS。</p><table><tr><th>轮次</th><th>进小卖部</th><th>旧街平均</th><th>旧街 P95</th><th>采样帧</th><th>证据</th></tr>')
for stage,lbl in [('baseline','原候选'),('r1','第一轮'),(slug,'第二轮')]:
    p=loops/f'{stage}-route'/'route.json'
    if not p.is_file():continue
    d=info(p);a=d['walk_frames']['street'];t=next(e['elapsed_ms'] for e in d['transitions'] if e['from']=='street' and e['to']=='shop')
    ss.append(f"<tr><td>{lbl}</td><td>{t:.1f} ms</td><td>{a['avg_fps']} fps</td><td>{a['p95_ms']:.2f} ms</td><td>{a['frames']}</td><td>{link(p,'原始 JSON')}</td></tr>")
ss.append('</table><h2>完整流程及录像</h2>')
for p in sorted(loops.glob('*/**/journey.json')):
    d=info(p);z=d['stages'][-1];ss.append('<p>'+link(p,f"{p.relative_to(loops).parts[0]} · {len(d['stages'])} 个阶段 · {len(z['clues'])} 条记录")+'</p>')
for p in sorted(loops.glob('*/*.mp4')):
    ss.append('<p>'+link(p,p.name)+'</p><video controls preload="none" src="'+url(p)+'"></video>')
out.parent.mkdir(parents=True,exist_ok=True);out.write_text('\n'.join(ss),encoding='utf-8');print(out)
