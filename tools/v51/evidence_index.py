"""Create a local, network-free viewer of actual v5.1 test evidence."""
from pathlib import Path
from html import escape
from urllib.parse import quote
import os

project=Path(__file__).resolve().parents[2]
out=project/'build'/'v51-lead'/'验收索引.html'
q=project/'build'/'qa51'
fold=project/'build'/'town-atlas'
def url(file):
    if not file.is_file():
        raise FileNotFoundError(file)
    return quote(os.path.relpath(file,out.parent).replace(os.sep,'/'),safe='/.-_')
def photo(file,caption):
    return '<figure><a href="'+url(file)+'"><img loading="lazy" alt="'+escape(caption,quote=True)+'" src="'+url(file)+'"></a><figcaption>'+escape(caption)+'</figcaption></figure>'
style='*{box-sizing:border-box}body{background:#132625;color:#f2ede0;font-family:"Microsoft YaHei UI",system-ui;margin:0}main{max-width:1440px;margin:auto;padding:32px 4vw}header{border-top:3px solid #cc9e58}h1{font-size:clamp(2rem,4.5vw,4rem);margin:.15em 0}h2{margin:2.3rem 0 .45rem}h3{margin:1.6rem 0 .3rem}p{max-width:64em;line-height:1.65;color:#d2d6cc}small,figcaption{color:#d7d0b2}.pair{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:1rem}.single{max-width:900px}figure{margin:0}figure img,video{display:block;width:100%;background:#091514;border:1px solid #4b5e53;border-radius:.3rem}figcaption{padding:.35rem 0;font-size:.9rem}a{color:#ead19f}video{max-width:960px}@media(max-width:650px){.pair{grid-template-columns:1fr}}'
chunks=['<!doctype html><html lang="zh-Hans"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>怀声镇首访｜实机验收</title><style>'+style+'</style><main><header><p>旧梦乡　·　第一章　/　Windows 本地开发候选</p><h1>怀声镇首访</h1><p>不打开工程也能检查这次改了什么。所有图片和录像均取自实际游戏；无网可看，点图查看 1920×1080 原图。游戏启动请双击候选根目录「开始试玩.cmd」。</p></header>']
movie=q/'liveSound681'/'怀声镇-镇口到赊账簿-连续游戏录屏.mp4'
chunks+=['<h2>从标题走到柜台</h2><p>最终运行提交 6817c6e；模拟玩家输入，H 提示关闭，无传送和证据注入。录像取游戏画面及游戏 Master 声道，不含系统录音。不是 P95 基准、CG 或真人盲测。</p><video controls preload="metadata" src="'+url(movie)+'"></video>']
chunks+=['<h2>同机位比较</h2><p>左边是 5.0 基线 998fa15，右边为 5.1 候选 6817c6e。开发摄影机固定世界状态、镜头、分辨率；有些场景没有翻新，保留对照是为了不把旧作计作新成果。</p>']
for key,title in [('01_street','镇口旧街'),('08_shopfront','街边认出吉祥小卖部'),('02_shop','门口看向店内'),('10_shop_counter','账页与柜台'),('04_radio','代表性既有室内：旧广播站'),('07_haunted_street','主街夜间异象状态（非动态昼夜）')]:
    chunks+=['<section><h3>'+title+'</h3><div class="pair">'+photo(q/'baseline'/(key+'.png'),'v5.0 / 同机位')+photo(q/'final681-camera'/(key+'.png'),'v5.1 / 同机位')+'</div></section>']
chunks+=['<h2>怀声镇空间索引</h2><p>正交图来自真实旧街场景；七张室内在各自独立空间中逐个渲染，不表示内部可连续穿行。地图不等于完整怀声镇。检视照明不冒充实际夜景。</p><div class="pair">'+photo(fold/'怀声镇-01-真实旧街立体总览.png','旧街与七处入口／可进入、道路、背景分列')+photo(fold/'怀声镇-02-七处室内实景索引.png','最终候选 · 七处室内独立加载；账页近景见柜台对比。')+'</div>']
chunks+=['<h2>复核和边界</h2><p><a href="'+url(project/'docs'/'v51'/'README.md')+'">紧凑版交接说明</a> · <a href="'+url(project/'docs'/'v51'/'VERIFICATION.md')+'">复核报告</a> · <a href="'+url(project/'docs'/'v51'/'ASSET-FILES.csv')+'">资产清单（CSV）</a> · <a href="'+url(q/'opening-performance.csv')+'">开场帧率与帧时（CSV）</a>。固件、驱动和其他设备均未改动或验收。</p></main></html>']
out.parent.mkdir(parents=True,exist_ok=True)
out.write_text(''.join(chunks),encoding='utf-8')
print(out)
