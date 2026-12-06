#!/usr/bin/env python3
# Вшивает vendor/three.min.js в src/00_head.html -> готовый <head> (игра работает без интернета).
#   python3 tools/inline_head.py [выходной файл]
import pathlib
import sys

root = pathlib.Path(__file__).resolve().parent.parent
head = (root / 'src' / '00_head.html').read_text(encoding='utf-8')
tag = '<script src="https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js"></script>'
if tag not in head:
    sys.exit('не найден тег Three.js в src/00_head.html')
three = (root / 'vendor' / 'three.min.js').read_text(encoding='utf-8')
if '</script' in three:
    sys.exit('в three.min.js есть </script — встроить нельзя')
out = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else '/tmp/chert_head.html')
out.write_text(head.replace(tag, '<script>\n' + three + '\n</script>'), encoding='utf-8')
print('head: ' + str(out))
