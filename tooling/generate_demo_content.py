"""Rebuild the synchronous Dart fixture from the canonical demonstration JSON."""

import json
import shutil
import subprocess
from pathlib import Path

root = Path(__file__).resolve().parent.parent
target = root / "lib/core/data/demo_content.dart"
dart = shutil.which("dart")
if dart is None:
    raise SystemExit("Dart SDK is required to format the generated fixture.")

fixture = json.loads((root / "backend/campus_demo.json").read_text(encoding="utf-8"))
literal = json.dumps(fixture, ensure_ascii=False, indent=2).replace("$", r"\$")
target.write_text(
    "// Generated from backend/campus_demo.json by tooling/generate_demo_content.py.\n"
    "// Fictional demonstration data, not university records.\n"
    f"const Map<String, Object?> demoContent = {literal};\n",
    encoding="utf-8",
)
subprocess.run([dart, "format", str(target)], cwd=root, check=True)
