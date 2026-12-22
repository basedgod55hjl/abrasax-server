"""Diagnose the GGUFF proposal livelock: what the model is actually shown."""
from __future__ import annotations

import json
import re
from pathlib import Path

G = Path(r"C:\abrasax\GGUFF")
state = json.loads((G / "state.json").read_text(encoding="utf-8"))
hist = state.get("history", [])
print(f"round={state.get('round')} score={state.get('score')} history={len(hist)}")
if hist:
    print("history[0] keys:", sorted(hist[0].keys()))
    print("history[-1]:", json.dumps(hist[-1], ensure_ascii=False)[:300])
changes = [str(h.get("change", "")).strip() for h in hist]
uniq = []
for c in reversed(changes):
    if c and c.lower() not in [u.lower() for u in uniq]:
        uniq.append(c)
print(f"unique changes in history: {len(uniq)}  (of {len(changes)} rounds)")
print("newest 12 unique:", json.dumps(uniq[:12], ensure_ascii=False))

# how many distinct LAUNCH targets does the model keep naming?
launch = [c for c in changes if c.lower().startswith("start ") or ".cmd" in c.lower()]
print(f"rounds that name a launcher/.cmd: {len(launch)} ({100*len(launch)/max(1,len(changes)):.0f}%)")

mjs = (G / "gguff.mjs").read_text(encoding="utf-8")
m = re.search(r"function inventory\(\)\s*\{(.*?)\n\}", mjs, re.S)
print("\ninventory() source:\n" + (m.group(0)[:800] if m else "NOT FOUND"))
n = re.search(r"const histAll = s\.history\.slice\(-(\d+)\)", mjs)
print("histAll window:", n.group(0) if n else "?")
n = re.search(r"const invAll = (.*)", mjs)
print("invAll:", n.group(1) if n else "?")
n = re.search(r"if \(s\.history\.some\(h =>", mjs)
print("duplicate guard line:", mjs[mjs.find("if (s.history.some"):][:220].split("\n")[0] if n else "?")
