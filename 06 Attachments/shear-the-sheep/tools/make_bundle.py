#!/usr/bin/env python3
"""Packs project files into export/bundle.rbxmx, so Studio can load them from disk with InsertService:LoadLocalAsset.
Studio's assistant may no longer read the local server, so this replaces the HTTP install route.

Every file becomes a ModuleScript named by its path, its text as the Source. Names use __ for /.
A file's text is stored as a Luau long string, so reading it back is just require().

Run:  python make_bundle.py game studio ui_spec.json assets/Farmer.json
Each argument is a path under export/ or a folder: `game` means all of game/, `studio` all of studio/.
"""
import os, sys, json
from xml.sax.saxutils import escape

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXPORT = os.path.join(ROOT, 'export')


def long_string(text):
    n = 1
    while (']' + '=' * n + ']') in text:
        n += 1
    return '[' + '=' * n + '[\n' + text + ']' + '=' * n + ']'


def item(name, text):
    src = 'return ' + long_string(text) + '\n'
    return ('<Item class="ModuleScript"><Properties><string name="Name">%s</string>'
            '<ProtectedString name="Source"><![CDATA[%s]]></ProtectedString></Properties></Item>'
            % (escape(name), src.replace(']]>', ']]]]><![CDATA[>')))


def walk(folder, ext):
    for base, _, files in os.walk(folder):
        for f in files:
            if f.endswith(ext):
                yield os.path.join(base, f)


def main(args):
    items = []
    manifest = []
    for a in args:
        if a == 'game':
            src = os.path.join(ROOT, 'game')
            for p in walk(src, '.luau'):
                rel = os.path.relpath(p, src).replace(os.sep, '/')
                name = 'game__' + rel.replace('/', '__')
                items.append(item(name, open(p, encoding='utf-8').read()))
                manifest.append({'path': rel, 'file': name})
        elif a == 'studio':
            src = os.path.join(ROOT, 'studio')
            for p in walk(src, '.luau'):
                items.append(item('studio__' + os.path.basename(p)[:-5], open(p, encoding='utf-8').read()))
        else:
            p = os.path.join(EXPORT, a.replace('/', os.sep))
            if a.endswith('.rgba'):
                # pixels are binary, so they travel as hex text
                text = open(p, 'rb').read().hex()
            else:
                text = open(p, encoding='utf-8-sig').read()
            items.append(item('file__' + a.replace('/', '__'), text))
    items.append(item('manifest', json.dumps(manifest)))
    xml = ('<roblox version="4"><Item class="Folder"><Properties><string name="Name">StsBundle</string></Properties>'
           + ''.join(items) + '</Item></roblox>')
    out = os.path.join(EXPORT, 'bundle.rbxmx')
    with open(out, 'w', encoding='utf-8') as f:
        f.write(xml)
    print('bundle', len(items), 'files', len(xml) // 1024, 'KB', out)


if __name__ == '__main__':
    main(sys.argv[1:] or ['game', 'studio', 'ui_spec.json'])
