"""Patch fix_lmstudio_keys.py: enumerate with os.walk (long-path safe).

ROOT.glob('**/*.py') aborts the whole run on this host:
    FileNotFoundError: [WinError 3] ... _ARCHIVE\\g-archive\\...\\GitHub.copilot-chat\\debug-logs\\...
LongPathsEnabled=0, so any path over 260 chars raises. `abx` documents this
exactly. The fix is to walk manually and skip what cannot be stat'd.
"""
from pathlib import Path

p = Path(r"C:\abrasax\_ops\fix_lmstudio_keys.py")
src = p.read_text(encoding="utf-8")

OLD = 'targets = sorted(list(ROOT.glob("**/*.py")) + list(ROOT.glob("**/*.mjs")))'
NEW = '''targets: list[Path] = []
for dirpath, dirnames, filenames in os.walk(ROOT, onerror=lambda e: None):
    dirnames[:] = [d for d in dirnames if not d.startswith((".", "_pycache_")) and
                   d.lower() not in {"python", "vendors", "node_modules", "site-packages",
                                     "target", "pycache", "__pycache__"}]
    for fn in filenames:
        if fn.endswith((".py", ".mjs")):
            cand = Path(dirpath) / fn
            if len(str(cand)) < 255:
                targets.append(cand)
targets.sort()'''

if NEW in src:
    print("already patched")
    raise SystemExit(0)
if OLD not in src:
    print("pattern not found")
    raise SystemExit(1)

src = src.replace(OLD, NEW, 1)
if "\nimport os\n" not in src:
    src = src.replace("import re\n", "import os\nimport re\n", 1)
p.write_text(src, encoding="utf-8")
print("patched: os.walk enumeration, long-path safe")
