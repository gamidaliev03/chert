#!/usr/bin/env python3
"""Single-file HTML distribution for Godot 4.5.1's single-threaded Web export.
No server or network dependencies. Audio worklets use data URLs, including on file origins without Blob URL access.
"""
from pathlib import Path
import argparse
import base64
import gzip
import json
import re

def package(folder:Path,output:Path) -> None:
    raw=(folder/'index.html').read_text(encoding='utf-8')
    script=(folder/'index.js').read_text(encoding='utf-8')
    if '</script' in script.lower() or raw.count('<script src="index.js"></script>') != 1:
        raise ValueError('Unexpected Godot shell. Check the single-threaded export preset.')
    if 'DecompressionStream' not in raw:
        raise ValueError('Use the supplied shell so the user sees the local loading screen.')
    # Godot asks for a PWA update even on file: URLs. This export uses no PWA.
    script=script.replace('if("serviceWorker"in navigator)','if(location.protocol!=="file:"&&"serviceWorker"in navigator)')
    loader=["<script>",'window.chertOffline = true;', 'window.chertWorklets = Object.create(null);']
    for path in sorted(folder.glob('index.audio.*.js')):
        suffix=path.name[len("index"):]
        probe='return `$'+'{loadPath}'+suffix+'`;'
        if script.count(probe)!=1:
            raise ValueError(f'Unexpected worklet resolution for {path.name}')
        script=script.replace(probe,"return window.chertWorklets["+json.dumps(suffix)+"];")
        inline='data:text/javascript;base64,'+base64.b64encode(path.read_bytes()).decode('ascii')
        loader.append('window.chertWorklets['+json.dumps(suffix)+']='+json.dumps(inline)+';')
    loader.append('</script>')
    for ext in ('wasm','pck'):
        data=(folder/('index.'+ext)).read_bytes()
        packed=gzip.compress(data,compresslevel=7,mtime=0)
        encoded=base64.b64encode(packed).decode('ascii')
        loader.append(f'<script type="application/octet-stream" id="package-{ext}" data-length="{len(data)}">'+encoded+'</script>')
        print(f'{ext}   {len(data):,} B   gzip {len(packed):,} B')
    loader.append("""<script>
(() => {
  const fetchOther = window.fetch.bind(window);
  const load = async (ext) => {
    const source = document.getElementById("package-"+ext);
    if (!source) throw new Error("Missing built-in archive");
    const length = source.dataset.length;
    let data = source.textContent;
    source.textContent="";
    source.remove();
    const pieces = [];
    const block = 512*1024;
    for(let i=0;i<data.length;i+=block) {
      const part=atob(data.slice(i,i+block));
      const bytes=new Uint8Array(part.length);
      for(let j=0;j<part.length;j++)bytes[j]=part.charCodeAt(j);
      pieces.push(bytes);
      if((i/block)%12===11)await new Promise(resolve=>setTimeout(resolve,0));
    }
    data=null;
    const blob=new Blob(pieces);
    pieces.length=0;
    const stream=blob.stream().pipeThrough(new DecompressionStream("gzip"));
    return new Response(stream,{status:200,headers:{"Content-Type":ext==="wasm"?"application/wasm":"application/octet-stream","Content-Length":length}});
  };
  window.fetch=(input,options)=>{
    const url=new URL(input instanceof Request?input.url:input,document.baseURI);
    const target=url.pathname.split('/').pop();
    if (target==='index.pck') return load('pck');
    if (target==='index.wasm') return load('wasm');
    return fetchOther(input,options);
  };
})();
</script>""")
    loader.append('<script>\n'+script+'\n</script>')
    page=raw.replace('<script src="index.js"></script>','\n'.join(loader))
    page=page.replace('Загружаем игру…','Открываем игру с диска…')
    page=page.replace('else if (Engine.getMissingFeatures', 'else if (typeof DecompressionStream==="undefined") failed("Обнови браузер. Для распаковки игры нужен современный Chrome, Safari, Firefox или Edge.");\nelse if (Engine.getMissingFeatures')
    output.parent.mkdir(parents=True,exist_ok=True)
    output.write_text(page,encoding="utf8")
    print(f'{output}   {output.stat().st_size:,} B')

if __name__=='__main__':
    arg=argparse.ArgumentParser(description=__doc__)
    arg.add_argument('folder',type=Path,help='Directory containing the standard index.html and index.pck export')
    arg.add_argument('output',type=Path)
    opt=arg.parse_args()
    package(opt.folder,opt.output)

