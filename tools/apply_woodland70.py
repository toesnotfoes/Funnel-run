from pathlib import Path
import base64, hashlib, json, sys, zlib

target = Path(sys.argv[1])
base = target.read_bytes()
assert hashlib.sha256(base).hexdigest() == "bd9225862768d72787d1d08b7d44d0c9f5e4e3dc565868711546685ae33c788a", "Unexpected Build 50 input"
lines = base.decode("utf-8").splitlines(keepends=True)
ops = json.loads(zlib.decompress(base64.b64decode(Path(sys.argv[2]).read_bytes())))
output = "".join("".join(lines[o[0]:o[1]]) if isinstance(o, list) else o for o in ops).encode("utf-8")
assert hashlib.sha256(output).hexdigest() == "0a16bb6e25ed98e706f7083532f51ddab884106471ea3da99eb59dec6cd00db9", "Build 70 checksum mismatch"
target.write_bytes(output)
