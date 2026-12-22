#!/usr/bin/env python3
"""vsearch: one search over the WHOLE vault (own notes + every external pack + asset catalogues).

  python3 _tools/vsearch.py "datastore retry budget"          # top 8 across everything
  python3 _tools/vsearch.py "remote exploit" -n 12 --pack lihfolk
  python3 _tools/vsearch.py "wooden barrel" --pack assets      # shippable asset rows (KAMEL Asset Pack catalogues)
  python3 _tools/vsearch.py --read "02 Areas/Scripting/Module Pattern.md"
  python3 _tools/vsearch.py --read "<path>" "heading words"    # just that section
  python3 _tools/vsearch.py --reindex                          # rebuild (auto when files changed)

Packs, in AUTHORITY ORDER (own wins every conflict): own > lihfolk > kamel > roman > refs.
  own      02 Areas, 03 Resources, 01 Projects, ... (our rules)
  lihfolk  KAMELVAUL/Kamel Vault V2          (Luau/Studio notes with TL;DR blocks, SYMPTOMS, skills)
  kamel    KAMELVAUL/Kamel Does Roblox Vault (guides, engine reference, systems, prompts)
  roman    KAMELVAUL/Roman and Brain Starter Repos (roblox-kb, case studies, kit; reference only)
  refs     reference-screenshot index text (vault-refs-01)
  assets   KAMEL Asset Pack catalogue rows (models, materials, skies, animations, VFX)
Never indexed: Dataset/ (study only), vault-learnings/inbox (untrusted), node_modules, .git.
Stdlib only (sqlite FTS5). Index lives in _tools/.cache/ (gitignored).
"""
import os, re, sys, csv, sqlite3, hashlib, argparse, time

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
CACHE = os.path.join(ROOT, "_tools", ".cache"); DB = os.path.join(CACHE, "search.db")
OWN = ["CLAUDE.md", "AGENTS.md", "00 Home.md", "00 Inbox", "01 Projects", "02 Areas", "03 Resources", "04 Archive", "05 Templates"]
KV = "KAMELVAUL"
PACKS = [  # (pack, path prefix, authority bias; more negative = better with bm25)
    ("lihfolk", f"{KV}/Kamel Vault V2", 1.0),
    ("kamel", f"{KV}/Kamel Does Roblox Vault", 0.9),
    ("roman", f"{KV}/Roman and Brain Starter Repos", 0.8),
]
BIAS = {"own": 1.6, "lihfolk": 1.0, "kamel": 0.9, "roman": 0.8, "refs": 0.7, "assets": 1.0}
SKIP_DIRS = {".git", "node_modules", "Dataset", ".obsidian", "_tools", "_meta", "graphify-out", "06 Attachments", ".claude", "backup", "_to_delete"}
SKIP_PATH = ("vault-learnings/inbox", "vault-learnings/processed", "/img/")
MAXBODY = 60000

def pack_of(rel):
    if not rel.startswith(KV + "/"): return "own"
    for name, pre, _ in PACKS:
        if rel.startswith(pre + "/"): return name
    return "kamel"

def walk_md():
    for top in OWN:
        p = os.path.join(ROOT, top)
        if os.path.isfile(p): yield top; continue
        for dp, dn, fn in os.walk(p):
            dn[:] = [d for d in dn if d not in SKIP_DIRS]
            for f in fn:
                if f.endswith(".md"): yield os.path.relpath(os.path.join(dp, f), ROOT)
    for _, pre, _ in PACKS:
        for dp, dn, fn in os.walk(os.path.join(ROOT, pre)):
            dn[:] = [d for d in dn if d not in SKIP_DIRS]
            rel_dp = os.path.relpath(dp, ROOT)
            if any(s in rel_dp + "/" for s in SKIP_PATH): continue
            for f in fn:
                if f.endswith(".md"): yield os.path.join(rel_dp, f)

def parse(text, rel):
    fm = ""; body = text
    if text.startswith("---"):
        end = text.find("\n---", 3)
        if end > 0: fm = text[3:end]; body = text[end + 4:]
    title = os.path.splitext(os.path.basename(rel))[0]
    heads = " ".join(re.findall(r"^#{1,4}\s+(.+)$", body, re.M)[:60])
    m = re.search(r"tldr:start(.*?)tldr:end", body, re.S | re.I)
    src = m.group(1) if m else body
    blurb = re.sub(r"\s+", " ", re.sub(r"[#>*`|_\[\]]", " ", src)).strip()[:230]
    tags = " ".join(re.findall(r"tags:\s*\[?([^\]\n]+)", fm))
    return title, (heads + " " + tags).strip(), body[:MAXBODY], blurb

def build():
    os.makedirs(CACHE, exist_ok=True)
    try:
        if os.path.exists(DB): os.remove(DB)
    except OSError: pass
    c = sqlite3.connect(DB)
    c.execute("pragma journal_mode=off"); c.execute("pragma synchronous=off")   # no -journal file: works where deleting is blocked
    c.execute("create virtual table d using fts5(title, heads, body, path unindexed, pack unindexed, blurb unindexed, tokenize='porter unicode61')")
    seen = set(); n = 0; t0 = time.time()
    order = {"own": 0, "lihfolk": 1, "kamel": 2, "roman": 3}
    files = sorted(set(walk_md()), key=lambda r: (order[pack_of(r)], r))
    for rel in files:
        try: text = open(os.path.join(ROOT, rel), encoding="utf-8", errors="ignore").read()
        except OSError: continue
        h = hashlib.md5(text.encode("utf-8", "ignore")).hexdigest()
        if h in seen: continue          # mirrors (vault-kit-01 vs vault-notes-01 ...) indexed once
        seen.add(h)
        title, heads, body, blurb = parse(text, rel)
        pk = pack_of(rel)
        if "vault-refs-01" in rel: pk = "refs"
        c.execute("insert into d values (?,?,?,?,?,?)", (title, heads, body, rel, pk, blurb)); n += 1
    ak = os.path.join(ROOT, KV, "KAMEL Asset Pack")
    for sub in ["Models/Kits", "Materials", "Skies", "Animations", "VFX"]:
        f = os.path.join(ak, sub, "CATALOG.csv")
        if not os.path.exists(f): continue
        for row in csv.DictReader(open(f, encoding="utf-8", errors="ignore")):
            name = row.get("asset") or row.get("id") or row.get("name") or row.get("preset") or "?"
            path = row.get("path") or row.get("rbxmx") or row.get("preview") or ""
            full = f"{KV}/KAMEL Asset Pack/{path}"
            kv = " ".join(f"{k}={v}" for k, v in row.items() if v and k not in ("path", "preview", "turntable", "strip"))
            c.execute("insert into d values (?,?,?,?,?,?)", (name, row.get("tags", ""), kv, full, "assets", kv[:230])); n += 1
    c.commit(); c.close()
    print(f"indexed {n} documents in {time.time()-t0:.0f}s -> {os.path.relpath(DB, ROOT)}")

def stale():
    if not os.path.exists(DB): return True
    t = os.path.getmtime(DB)
    for top in OWN:
        p = os.path.join(ROOT, top)
        if os.path.isfile(p):
            if os.path.getmtime(p) > t: return True
        elif os.path.isdir(p):
            for dp, dn, fn in os.walk(p):
                dn[:] = [d for d in dn if d not in SKIP_DIRS]
                if os.path.getmtime(dp) > t: return True
                for f in fn:
                    if f.endswith(".md") and os.path.getmtime(os.path.join(dp, f)) > t: return True
    return False

def tokens(q):
    return [w for w in re.findall(r"[A-Za-z0-9_]+", q.lower()) if len(w) > 1]

def search(q, n, pack):
    toks = tokens(q)
    if not toks: sys.exit("empty query")
    c = sqlite3.connect(DB)
    def run(expr):
        sql = "select title, path, pack, blurb, bm25(d, 10.0, 4.0, 1.0) from d where d match ? " + ("and pack = ? " if pack != "all" else "") + "limit 400"
        args = [expr] + ([pack] if pack != "all" else [])
        return c.execute(sql, args).fetchall()
    rows = run(" AND ".join(t + "*" for t in toks))
    if len(rows) < 3: rows = run(" OR ".join(t + "*" for t in toks))
    rows = sorted(rows, key=lambda r: r[4] * BIAS.get(r[2], 1.0))[:n]
    if not rows: print("no results"); return
    for title, path, pk, blurb, _ in rows:
        print(f"[{pk.upper():7}] {path}\n          {title}: {blurb[:200]}")

def read(path, section):
    p = path if os.path.isabs(path) else os.path.join(ROOT, path)
    text = open(p, encoding="utf-8", errors="ignore").read()
    if not section: print(text); return
    words = section.lower().split(); lines = text.split("\n"); out = []; on = False; lvl = 0
    for ln in lines:
        m = re.match(r"^(#{1,6})\s+(.*)", ln)
        if m:
            if on and len(m.group(1)) <= lvl: break
            if not on and all(w in m.group(2).lower() for w in words): on = True; lvl = len(m.group(1))
        if on: out.append(ln)
    print("\n".join(out) if out else f"section '{section}' not found")

if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("query", nargs="*"); ap.add_argument("-n", type=int, default=8)
    ap.add_argument("--pack", default="all", choices=["all", "own", "lihfolk", "kamel", "roman", "refs", "assets"])
    ap.add_argument("--reindex", action="store_true"); ap.add_argument("--read")
    a = ap.parse_args()
    if a.read: read(a.read, " ".join(a.query)); sys.exit()
    if a.reindex or stale(): build()
    if a.query: search(" ".join(a.query), a.n, a.pack)
