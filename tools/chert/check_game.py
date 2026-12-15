#!/usr/bin/env python3
"""Run Godot checks on a clean, private copy without touching a player's save slot."""
import argparse, json, os, pathlib, re, shutil, subprocess, sys, tempfile, time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
parser = argparse.ArgumentParser()
parser.add_argument('--engine',default=os.environ.get('GODOT','godot'))
parser.add_argument('--logs',type=Path)
parser.add_argument('--only',default='.*',help='Regex matching test names')
parser.add_argument('--timeout',type=int, default=180)
parser.add_argument('--release',type=Path,help='Export after successful tests')
opt=parser.parse_args()
if opt.logs:
    opt.logs.mkdir(exist_ok=True,parents=True)
checks=[]
def run(name, *args):
    before=time.monotonic()
    try:
        out=subprocess.run([opt.engine,"--headless","--path",str(game),*(['--fixed-fps','60'] if '--script' in args and '--check-only' not in args else []),*map(str,args)],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=opt.timeout)
        log=out.stdout.decode("utf-8","replace")
        if out.returncode:
            log+="\nGodot exit code %d"%out.returncode
        errors=re.findall(r'(?m)^.*?(?:SCRIPT ERROR:|ERROR:|Assertion failed|FATAL:).*',log)
        ok=out.returncode==0 and not errors
    except subprocess.TimeoutExpired as exc:
        log=(exc.stdout or b'').decode('utf-8','replace')+'\nTimeout'
        ok=False
    elapsed=round(time.monotonic()-before,2)
    checks.append(dict(test=name,seconds=elapsed,result="PASS" if ok else "FAIL",warnings=log.count('WARNING:')))
    print(f"{checks[-1]['result']:4}   {elapsed:6.2f}s  {name}",flush=True)
    if not ok:
        print(log[-1800:],flush=True)
    if opt.logs:
        (opt.logs/(name+".log")).write_text(log,encoding="utf-8")
        (opt.logs/"tests.json").write_text(json.dumps(checks,indent=2,ensure_ascii=False),encoding="utf-8")
    return ok

with tempfile.TemporaryDirectory(prefix="chert-ci-") as tmp:
    game=Path(tmp)/"game"
    shutil.copytree(ROOT/"game",game,ignore=shutil.ignore_patterns(".godot","*.tmp",".DS_Store","*.blend1"))
    player=game/"project.godot"
    original=player.read_text(encoding='utf-8')
    private=original.replace('config/name="ЧЁРТ"',f'config/name="Chert-QA-{Path(tmp).name}"')
    if private==original:
        sys.exit("Cannot isolate game save directory")
    player.write_text(private,encoding="utf-8")
    # Localize the profile into our temp directory, including on unattended builds.
    home=Path(tmp)/"qa"
    home.mkdir()
    if sys.platform!='darwin':
        os.environ.update({'XDG_DATA_HOME':str(home/'data'),'XDG_CACHE_HOME':str(home/'cache')})
    try:
        if not run('import','--editor','--import'):
            sys.exit(1)
        run('main','--check-only','--script','res://core/main.gd')
        tests=sorted(p for p in (game/'tests').glob('*_test.gd') if re.search(opt.only,p.stem))
        if not tests:
            sys.exit("No matching tests")
        for script in tests:
            run(script.stem,'--script','res://tests/'+script.name)
        fails=[c['test'] for c in checks if c['result']=='FAIL']
        print('%d scripts, %d failed'%(len(tests),len(fails)),*fails)
        if fails:
            sys.exit(1)
        if opt.release:
            player.write_text(original,encoding="utf-8")
            opt.release.parent.mkdir(parents=True,exist_ok=True)
            if not run("export","--export-release","Pages",opt.release.resolve()):
                sys.exit(1)
    finally:
        if sys.platform=='darwin':
            profile=Path.home()/'Library/Application Support/Godot/app_userdata'/('Chert-QA-'+Path(tmp).name)
            if profile.is_dir() and not profile.is_symlink():
                shutil.rmtree(profile)

