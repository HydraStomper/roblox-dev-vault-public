#!/usr/bin/env python3
"""Regenerate _meta/NOTE_INDEX.md: one line per own note (path | type | status | summary). Run after adding notes."""
import os, re
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
os.chdir(ROOT)
tops = ["00 Home.md", "CLAUDE.md", "AGENTS.md", "00 Inbox", "01 Projects", "02 Areas", "03 Resources", "04 Archive", "05 Templates"]
rows = []
def add(p):
    t = open(p, encoding="utf-8", errors="ignore").read(); fm = {}
    if t.startswith("---"):
        e = t.find("\n---", 3)
        if e > 0:
            for ln in t[3:e].splitlines():
                if ":" in ln: k, v = ln.split(":", 1); fm[k.strip()] = v.strip()
            t = t[e + 4:]
    # first prose line that is not a heading, quote marker, table or list bullet
    summ = ""
    for ln in t.splitlines():
        s = ln.strip()
        if not s or s.startswith(("#", "|", "---", "```", "- [ ]")): continue
        summ = re.sub(r"\[\[([^\]|]+)(\|[^\]]+)?\]\]", r"\1", s.lstrip("> -*0123456789.").strip()); break
    rows.append((p, fm.get("type", ""), fm.get("status", ""), summ[:150]))
for top in tops:
    if os.path.isfile(top): add(top)
    else:
        for dp, dn, fn in os.walk(top):
            dn.sort()
            for f in sorted(fn):
                if f.endswith(".md"): add(os.path.join(dp, f))
os.makedirs("_meta", exist_ok=True)
with open("_meta/NOTE_INDEX.md", "w") as o:
    o.write("---\ntype: moc\ntags: [index, generated]\n---\n\n# Note index (generated)\n\nOne line per own note. Regenerate: `python3 _tools/make_note_index.py`. For external packs use `python3 _tools/vsearch.py`.\n\n| Path | Type | Status | Summary |\n|---|---|---|---|\n")
    for p, ty, st, sm in rows: o.write(f"| {p} | {ty} | {st} | {sm.replace('|','/')} |\n")
print(len(rows), "notes indexed")
