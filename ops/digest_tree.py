"""Structural digest: docstring line + top-level defs/classes + line count for every .py in a dir."""
import ast, pathlib, sys, json

root = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else r"C:\abrasax")
targets = [root / "abrasax"]

rows = []
for m in sorted(targets[0].glob("*.py")):
    src = m.read_text(encoding="utf-8", errors="replace")
    try:
        tree = ast.parse(src)
    except SyntaxError as e:
        rows.append({"file": m.name, "error": str(e)})
        continue
    doc = (ast.get_docstring(tree) or "").strip().split("\n")[0][:160]
    funcs = [n.name for n in tree.body if isinstance(n, (ast.FunctionDef, ast.AsyncFunctionDef))]
    classes = [n.name for n in tree.body if isinstance(n, ast.ClassDef)]
    imports = []
    for n in tree.body:
        if isinstance(n, ast.ImportFrom) and n.module:
            imports.append(n.module)
        elif isinstance(n, ast.Import):
            imports.extend(a.name for a in n.names)
    rows.append({"file": m.name, "lines": src.count("\n") + 1, "doc": doc,
                 "funcs": funcs, "classes": classes,
                 "imports": sorted(set(i for i in imports if i.startswith("abrasax") or i in
                                       {"agents", "numpy", "requests", "cryptography", "msgpack", "flask"}))})

for r in rows:
    if "error" in r:
        print(f"!! {r['file']}: {r['error']}")
        continue
    print(f"{r['file']} [{r['lines']}L] {r['doc']}")
    print(f"   cls: {', '.join(r['classes'][:10])}")
    print(f"   fn : {', '.join(r['funcs'][:16])}{' ...' if len(r['funcs'])>16 else ''}")
    if r["imports"]:
        print(f"   dep: {', '.join(r['imports'])}")
print(f"\nTOTAL {len(rows)} modules, {sum(r.get('lines',0) for r in rows)} lines")
