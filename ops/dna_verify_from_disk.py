"""Independent verification: read the written DNA strand FROM DISK,
decode it, and compare sha256 against the source GGUF. No shared state."""
import hashlib, json, sys
from pathlib import Path

sys.path.insert(0, r"C:\abrasax\ABRASAX-DNA\dna")
from dna_compute import DnaStrandEncoder  # noqa: E402

strand_path = Path(r"C:\abrasax\artifacts\dna\ABRASAX-NEO-20261109-070104.dna.txt")
src = Path(r"C:\abrasax\MODELS\gguf\ABRASAX-NEO.gguf")

strand = strand_path.read_text(encoding="ascii").strip()
dec = DnaStrandEncoder().decode(strand)
sha_src = hashlib.sha256(src.read_bytes()).hexdigest()
sha_dec = hashlib.sha256(dec).hexdigest()

alphabet = set(strand)
print(json.dumps({
    "strand_bytes_on_disk": strand_path.stat().st_size,
    "bases": len(strand),
    "alphabet": "".join(sorted(alphabet)),
    "decoded_bytes": len(dec),
    "sha256_source": sha_src,
    "sha256_decoded": sha_dec,
    "identity": sha_src == sha_dec,
}, indent=2))
