"""Multi-dir structural digest (ASCII-safe). Usage: digest.py <root> <dir> [dir...]"""
import ast, pathlib, sys

sys.stdout.reconfigure(encoding="utf-8", errors="replace")
root = pathlib.Path(sys.argv[1])
dirs = sys.argv[2:]
grand = 0
for d in dirs:
    base = root / d
    files = sorted(p for p in base.rglob("*.py") if "__pycache__" not in p.parts)
    print(f"\n######## {d}  ({len(files)} modules)")
    total = 0
    for m in files:
        try:
            src = m.read_text(encoding="utf-8", errors="replace")
        except OSError as e:
            print(f'  !! {m.relative_to(root)}: {type(e).__name__}'); continue
        try:
            tree = ast.parse(src)
        except SyntaxError as e:
            print(f"  !! {m.relative_to(root)}: {e}")
            continue
        doc = (ast.get_docstring(tree) or "").strip().split("\n")[0][:120]
        funcs = [n.name for n in tree.body if isinstance(n, (ast.FunctionDef, ast.AsyncFunctionDef))]
        cls = [n.name for n in tree.body if isinstance(n, ast.ClassDef)]
        lines = src.count("\n") + 1
        total += lines
        rel = str(m.relative_to(base)).replace("\\", "/")
        print(f"  {rel} [{lines}L] {doc}")
        if cls:
            print(f"      cls: {', '.join(cls[:12])}")
        if funcs:
            print(f"      fn : {', '.join(funcs[:14])}{' ...' if len(funcs)>14 else ''}")
    print(f"  -- {d}: {total} lines")
    grand += total
print(f"\nGRAND TOTAL {grand} lines")

