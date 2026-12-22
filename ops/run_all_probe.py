import json, urllib.request, urllib.error

def env_tok(*keys):
    for line in open(r"C:\abrasax\.env", encoding="utf-8", errors="replace"):
        line = line.strip()
        for k in keys:
            if line.startswith(k + "="):
                return line.split("=", 1)[1].strip().strip('"')
    return ""

def post(url, payload, tok=None, timeout=120):
    headers = {"Content-Type": "application/json"}
    if tok:
        headers["Authorization"] = "Bearer " + tok
    req = urllib.request.Request(url, data=json.dumps(payload).encode(), headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            body = r.read()
            return r.status, body.decode("utf-8", "replace")
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode("utf-8", "replace")[:600]
    except Exception as e:
        return None, str(e)

lm_tok = env_tok("LM_STUDIO_API_KEY", "LM_API_KEY")
gw_tok = env_tok("ABRASAX_GATEWAY_TOKEN")
payload = {
    "model": "gemma-4-e2b-uncensored-hauhaucs-aggressive",
    "messages": [{"role": "user", "content": "Reply with exactly: ALIVE"}],
    "max_tokens": 16,
}

for name, url, tok in [
    ("lmstudio:1234", "http://127.0.0.1:1234/v1/chat/completions", lm_tok),
    ("gateway:9001", "http://127.0.0.1:9001/v1/chat/completions", gw_tok),
]:
    code, body = post(url, payload, tok)
    print(f"[{name}] status={code}")
    print(f"  body[:300]={body[:300]!r}")
    if code == 200:
        try:
            print("  reply:", json.loads(body)["choices"][0]["message"]["content"])
        except Exception:
            pass
    print()
