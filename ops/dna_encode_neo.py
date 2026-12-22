"""Real DNA encode: take the live ABRASAX-NEO GGUF, encode to a DNA strand,
write the strand, decode it back, and prove byte-identity by SHA-256."""
import hashlib, json, sys, time
from pathlib import Path

sys.path.insert(0, r"C:\abrasax\ABRASAX-DNA\dna")
from dna_compute import DnaStrandEncoder  # noqa: E402

SRC = Path(r"C:\abrasax\MODELS\gguf\ABRASAX-NEO.gguf")
OUT = Path(r"C:\abrasax\artifacts\dna")
OUT.mkdir(parents=True, exist_ok=True)
ts = time.strftime("%Y%m%d-%H%M%S")

data = SRC.read_bytes()
sha_in = hashlib.sha256(data).hexdigest()

t0 = time.time()
enc = DnaStrandEncoder()
strand = enc.encode(data)
t_enc = time.time() - t0

t0 = time.time()
dec = enc.decode(strand)
t_dec = time.time() - t0
sha_out = hashlib.sha256(dec).hexdigest()

bases = len(strand)
gc = (strand.count("G") + strand.count("C")) / bases * 100
phi_markers = strand.count("\u03c6") if "\u03c6" in strand else strand.count("X")

strand_path = OUT / f"ABRASAX-NEO-{ts}.dna.txt"
strand_path.write_text(strand, encoding="ascii", errors="replace")

receipt = {
    "ts": ts,
    "source": str(SRC),
    "bytes": len(data),
    "bases": bases,
    "bases_per_byte_ratio": round(bases / len(data), 3),
    "gc_percent": round(gc, 2),
    "encode_s": round(t_enc, 3),
    "decode_s": round(t_dec, 3),
    "sha256_in": sha_in,
    "sha256_out": sha_out,
    "roundtrip": sha_in == sha_out,
    "strand_file": str(strand_path),
    "strand_mb": round(strand_path.stat().st_size / 1e6, 2),
}
receipt_path = OUT / f"ABRASAX-NEO-{ts}.receipt.json"
receipt_path.write_text(json.dumps(receipt, indent=2), encoding="utf-8")
print(json.dumps(receipt, indent=2))
