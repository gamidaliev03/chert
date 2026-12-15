#!/usr/bin/env python3
"""Map game dependencies and check syntax of original scripts, tools and the classic JS build.
Works on a Git checkout and on a source archive. Does not run archived programs.
"""
from pathlib import Path
from collections import Counter
import argparse, ast, hashlib, json, os, re, subprocess, sys

ROOT=Path(__file__).resolve().parents[2]
GAME=ROOT/'game'
TYPES=set('.gd .tscn .tres .gdshader .gdshaderinc .js .mjs .py .sh .html .cfg .godot'.split())
SKIP={'.git','.godot','node_modules','__pycache__','vendor','dist','builds','.venv','work','out','web-build'}
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--report',type=Path)
arg=parser.parse_args()
entries={}
errors=[]
counts=Counter()
lines=Counter()
uses=Counter()
bindings=set()
absent=[]
created=[]
def command(file,args,body=None):
    result=subprocess.run(args,cwd=ROOT,text=True,capture_output=True,input=body)
    if result.returncode:
        errors.append(file+': '+result.stderr[:460])
def is_source(p):
    name=p.relative_to(ROOT)
    return p.is_file() and p.suffix in TYPES and not any(a in SKIP for a in name.parts) and name.as_posix() not in ['assets.js','index.html','chert.html']
for path in sorted(p for p in ROOT.rglob('*') if is_source(p)):
    name=path.relative_to(ROOT).as_posix()
    raw=path.read_bytes()
    content=raw.decode('utf-8-sig')
    item={'lines':len(content.splitlines()),'sha256':hashlib.sha256(raw).hexdigest()}
    entries[name]=item
    kind=path.suffix
    counts[kind]+=1
    lines[kind]+=item['lines']
    if kind=='.py':
        try:
            tree=ast.parse(content,filename=name)
            item['symbols']=[n.name for n in ast.walk(tree) if isinstance(n,(ast.ClassDef,ast.FunctionDef,ast.AsyncFunctionDef))]
        except SyntaxError as exc:
            errors.append(name+': '+str(exc))
    if kind in ['.js','.mjs'] and not name.startswith('src/'):
        command(name,['node','--check',name])
    if kind=='.sh':
        command(name,['bash','-n',name])
    if not name.startswith('game/'):
        continue
    if kind=='.gd':
        item['symbols']=re.findall(r'(?m)^\s*(?:static )?(?:class|func) (\w+)',content)
        if name.startswith('game/tests/'):
            continue
        uses.update(re.findall(r'Input\.is_action_(?:just_)?(?:pressed|released)\("([^"]+)"',content))
        for axis in re.findall(r'Input\.get_(?:vector|axis)\(([^)]+)\)',content):
            uses.update(re.findall(r'"([^"]+)"',axis))
        if name=='game/core/main.gd':
            bindings.update(re.findall(r'"(\w+)":\s*\[(?:KEY_\w+|\])',content.split('func _add_inputs()')[1].split('for action:')[0]))
    if kind in ['.gd','.tscn','.tres','.gdshader','.gdshaderinc','.godot']:
        deps=[]
        for ref in sorted(set(re.findall(r'\bres://([^"\'\n\s%{}]*\.(?:gd|gdshaderinc|gdshader|tres|tscn|png|glb|ttf|webp|ogg|res|jpg|json))["\']',content))):
            target='game/'+ref
            if not (GAME/ref).is_file():
                if ref.endswith(".png") and ('globalize_path("res://'+ref+'")') in content and '.save_png(' in content:
                    created.append((name,target))
                else:
                    absent.append((name,target))
            elif target.endswith(('.gd','.tres','.tscn','.gdshader','.gdshaderinc')):
                deps.append(target)
        item['links']=deps

unmapped=sorted(set(uses)-bindings-{'ui_accept','ui_select','ui_cancel','ui_left','ui_right','ui_down','ui_up'})
for name in unmapped:
    errors.append('Unbound action '+name)
for src,dst in absent:
    errors.append(src+' -> absent '+dst)
seen=set()
pending=['game/project.godot']
while pending:
    name=pending.pop()
    if name not in seen:
        seen.add(name)
        pending.extend(entries.get(name,{}).get('links',[]))
detached=[n for n in entries if n.startswith('game/') and '/tests/' not in n and n.endswith('.gd') and n not in seen]
classic=ROOT/'build.sh'
classic_order=[]
if classic.exists() and (ROOT/'src/10_core.js').exists():
    top=classic.read_text(encoding='utf8')
    requested=['src/05_assets.js']
    for key in ['BASE','GAME']:
        requested+=re.search('(?m)^'+key+'="([^"]+)"',top).group(1).split()
    classic_order=[n for n in requested if (ROOT/n).is_file()]
    command('Classic browser bundle',['node','--check','-'],'\n'.join((ROOT/n).read_text(encoding='utf8') for n in classic_order))
    extra=[n for n in entries if n.startswith('src/') and n.endswith('.js') and n not in classic_order]
    for name in extra:
        command(name,['node','--check',name])
totals={'counts':dict(counts),'lines':dict(lines),'reachable':len(seen),'checked_actions':dict(sorted(uses.items())),'review_dynamic':detached,'generated_previews':created,'errors':errors}
print(json.dumps(totals,ensure_ascii=False,indent=2))
if arg.report:
    arg.report.parent.mkdir(parents=True,exist_ok=True)
    arg.report.write_text(json.dumps({'summary':totals,'classic_order':classic_order,'files':entries},ensure_ascii=False,indent=2)+'\n',encoding='utf8')
sys.exit(1 if errors else 0)

