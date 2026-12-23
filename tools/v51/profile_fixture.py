"""Regression uses synthetic folders inside build; never reads a real user profile."""
from pathlib import Path
import os,subprocess,uuid
r=Path(__file__).resolve().parents[2]
scratch=r/'build/v51-lead'/('migration-'+uuid.uuid4().hex[:10])
def folder(version):return scratch/'AureliusWu'/version/'profile/Godot/app_userdata/旧梦乡：广播里的人'
old=folder('Hollow-5.0-Experience-RC');new=folder('Hollow-5.1-RC');old.mkdir(parents=True)
fixture={'case01-v3.json':b'old-main','case01-v3.json.previous':b'old-backup','second-bell-v1.cfg':b'old-side','player-options.cfg':b'old-prefs','unlisted.txt':b'private'}
for k,v in fixture.items():(old/k).write_bytes(v)
def go():subprocess.run(['powershell.exe','-NoProfile','-NonInteractive','-File',str(r/'tools/Import-ExperienceRC-saves.ps1')],env=dict(os.environ,LOCALAPPDATA=str(scratch)),check=True)
go();assert {p.name for p in new.iterdir()}==set(fixture)-{'unlisted.txt'}
for k in fixture:
 if k!='unlisted.txt':assert (new/k).read_bytes()==fixture[k]
(new/'case01-v3.json').write_bytes(b'changed-main');(new/'second-bell-v1.cfg').write_bytes(b'changed-side')
go();assert (new/'case01-v3.json').read_bytes()==b'changed-main' and (new/'second-bell-v1.cfg').read_bytes()==b'changed-side'
assert all((old/k).read_bytes()==v for k,v in fixture.items())
print('MIGRATION_51_OK synthetic first import, existing progress untouched, sources intact, unlisted file excluded')
