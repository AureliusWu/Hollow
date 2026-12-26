from pathlib import Path
import os,sys,time,re,json,uuid,subprocess
r=Path(__file__).resolve().parents[2]
# A single resolver is shared with the game launcher and the input runner.
engine=Path(subprocess.check_output(["powershell.exe","-NonInteractive","-File",str(r/"tools/find_godot.ps1")],encoding="utf-8-sig").strip())
print("Godot",engine,subprocess.check_output([str(engine),"--version"],encoding="utf8").strip(),flush=True)
names=sys.argv[1:] or '''smoke case01 exploration player_ux free_roam school room_beds line_grip_regression persistence inquiry release title capture_studio darkroom exhibits fieldcraft sound lines_logic callback post_office continuity places second_bell_record second_bell_scene second_bell_deck_contract v5_controls v5_minimap v5_silhouette v5_art_surfaces v5art_prop_assets experience_seats experience_frontage_map experience_wayfinding experience_brief experience_brief_scene v51_field_ui v51_opening_notes v51_shop_art v51_route_audio loop_story narrative_route playloop_map playloop_primitives playloop_radio_register playloop_station_notice playloop_stock second_bell_copy shrine_facade v60_print v60_migration v60_records v60_passage v60_cases v60_cycles'''.split()
out=r/'build/v51-lead'/('suite-'+time.strftime('%H%M%S'))
out.mkdir(parents=True,exist_ok=False)
data=[]
for n in names:
 if not re.fullmatch(r'[a-z0-9_]+',n) or not (r/'tests'/(n+'.gd')).is_file():raise ValueError(n)
 profile=out/'profiles'/n;profile.mkdir(parents=True)
 env=dict(os.environ,APPDATA=str(profile))
 cmd=[str(engine),'--headless','--audio-driver','Dummy','--rendering-method','gl_compatibility','--path',str(r),'--fixed-fps','60','--script','res://tests/'+n+'.gd']
 try:
  t=time.monotonic();q=subprocess.run(cmd,env=env,cwd=r,stderr=subprocess.STDOUT,stdout=subprocess.PIPE,timeout=150,creationflags=getattr(subprocess,'CREATE_NO_WINDOW',0))
  log=q.stdout.decode('utf-8','replace');rc=q.returncode
 except subprocess.TimeoutExpired as e:
  log=(e.stdout or b'').decode('utf-8','replace')+'\nTEST TIMEOUT';rc=124
 (out/(n+'.log')).write_text(log,encoding='utf-8')
 errors=[s for s in log.splitlines() if re.search(r'SCRIPT ERROR:|(^|\s)ERROR:|Parse Error:',s)]
 valid=not (rc or errors)
 msg='\n'.join(x for x in log.splitlines() if re.search('OK|checks|tests|failed=|PASS',x,re.I))[-600:]
 data.append(dict(test=n,exit=rc,ok=valid,sec=round(time.monotonic()-t,3),errors=errors[:6],summary=msg))
 (out/'results.json').write_text(json.dumps(data,ensure_ascii=False,indent=2),encoding='utf-8')
 print(n,rc,valid,round(time.monotonic()-t,1),msg[-100:],flush=True)
sys.exit(int(any(not x['ok'] for x in data)))