"""Audit this release chapter against the last accepted playtest decision, without opening any save files."""
import ast,hashlib,json,re,subprocess,os
from pathlib import Path
root = Path(__file__).resolve().parents[2]
def now(name):
    return (root/name).read_text(encoding="utf-8-sig")
def section(data,label):
    return data.split('const '+label+' := {',1)[1].split('\n}',1)[0]
def physical(data):
    return {k:ast.literal_eval(v)[:5] for k,v in re.findall(r'^\s*"([^"]+)":\s*(\[.*\])[,]?$',section(data,"ITEMS"),flags=re.M)}
def ids(data):
    return re.findall(r'^    "([^"]+)":',section(data,"ENTRIES"),flags=re.M)
def check(ok,n):
    if not ok: raise SystemExit("FAILED: "+n)
    print("OK", n)
gold = json.loads((Path(__file__).with_name("narrative_baseline.json")).read_text(encoding="utf-8"))
def compare(name,value):
    digest=hashlib.sha256(json.dumps(value,ensure_ascii=False,sort_keys=True,separators=(",",":")).encode()).hexdigest()
    check(digest==gold[name],name)
compare("physical",physical(now("scripts/case/exhibits.gd")))
compare("ids",ids(now("scripts/case/evidence.gd")))
for marker in ("MATCH","TRACK_OFFSET","ENDINGS","REQUIREMENTS"):
    compare(marker,now("scripts/case/return_file.gd").split("const "+marker+" :=",1)[1].split("\nconst",1)[0])
for name in ("scripts/save_store.gd","scripts/second_bell/record.gd","scripts/darkroom/roll.gd","scripts/lines/circuit.gd"):
    compare(name,now(name).splitlines())
# Compare staged blob identities, and reject tracked asset edits outside the index.
# This also works on a fresh/shallow release checkout, without the private playtest history.
tree=subprocess.check_output(["git","write-tree","--prefix=assets/"],cwd=root,text=True).strip()
check(tree==gold["assets_git_tree"], "accepted asset tree")
check(subprocess.run(["git","diff","--quiet","--","assets"],cwd=root).returncode==0,"tracked assets unmodified")
