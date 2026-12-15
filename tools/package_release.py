#!/usr/bin/env python3
"""
Package a clean release zip for GearSimForever (strictly excluding tools/ and caches).
Reads ## Version: from GearSimForever.toc and creates GearSimForever-v<version>.zip
with a top-level GearSimForever/ folder ready to extract into Interface/AddOns/.
"""
import re
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOC_PATH = ROOT / "GearSimForever.toc"
INCLUDE_DOCS = ("README.md", "CHANGELOG.md", "LICENSE")


def get_version() -> str:
    txt = TOC_PATH.read_text(encoding="utf-8")
    m = re.search(r"^##\s*Version:\s*(.+)$", txt, re.M)
    if not m:
        raise RuntimeError("Could not find ## Version: in GearSimForever.toc")
    return m.group(1).strip()


def get_toc_files() -> list[str]:
    files = []
    for raw in TOC_PATH.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        files.append(line)
    return files


def main():
    version = get_version()
    toc_files = get_toc_files()
    out_zip = ROOT.parent / f"GearSimForever-v{version}.zip"

    bundle = ["GearSimForever.toc", *toc_files]
    for doc in INCLUDE_DOCS:
        if (ROOT / doc).exists():
            bundle.append(doc)

    missing = [f for f in bundle if not (ROOT / f).exists()]
    if missing:
        raise FileNotFoundError(f"Missing required files: {missing}")

    with zipfile.ZipFile(out_zip, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
        for rel in bundle:
            src = ROOT / rel
            arcname = f"GearSimForever/{rel}"
            zf.write(src, arcname)

    size_kb = out_zip.stat().st_size / 1024.0
    print(f"Created {out_zip} ({len(bundle)} files, {size_kb:.1f} KB)")


if __name__ == "__main__":
    main()
