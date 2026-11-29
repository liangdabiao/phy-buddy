#!/usr/bin/env python3
"""Build the font subset for phy-buddy (ported from school-buddy).

- ui.ttf: DengXian subset covering every character in scripts/**/*.gd
  (all UI strings live in code, including the knowledge cards).
- code.ttf: DejaVu Sans Mono, copied in full from school-buddy.

Then audit: every character needed must exist in the produced cmap.
This is mandatory — a hollow .notdef box passes pixel checks but not cmaps.
"""

from __future__ import annotations

import sys
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont

ROOT = Path(__file__).resolve().parent.parent
WORKSPACE = ROOT.parent
SCRIPTS = ROOT / "scripts"
UI_SOURCE = Path("C:/Windows/Fonts/Deng.ttf")
CODE_SOURCE = WORKSPACE / "school-buddy" / "assets" / "fonts" / "code.ttf"
OUT_UI = ROOT / "assets" / "fonts" / "ui.ttf"
OUT_CODE = ROOT / "assets" / "fonts" / "code.ttf"

# 物理符号 + 全角标点：θ π Δ ω √ ² ³ ≈ ≥ ± × ÷ → ← · 全角括号引号等
EXTRA_CHARS = (
    "āáǎàēéěèīíǐìōóǒòūúǔùǖǘǚǜüÀÉÎǑŪ"
    "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
    "()[]{}<>+-*/=.,:;!?'\"|&@#$%^~_ "
    "①②③④⑤⑥⑦⑧⑨⑩●○·×÷≤≥≠≈±→←√θπΔΩω²³‰"
    "…—“”‘’、。，；：？！（）《》"
)


def collect_text() -> str:
    parts: list[str] = []
    for script in sorted(SCRIPTS.rglob("*.gd")):
        parts.append(script.read_text(encoding="utf-8"))
    return "".join(parts) + EXTRA_CHARS


def charset_to_unicodes(charset: set[str]) -> list[str]:
    out = []
    for ch in charset:
        cp = ord(ch)
        if cp in (0x0A, 0x0D, 0x09):
            continue
        out.append(f"{cp:04X}")
    return out


def subset_ui(charset: set[str]) -> None:
    args = [
        str(UI_SOURCE),
        f"--output-file={OUT_UI}",
        "--layout-features=",
        "--no-hinting",
        "--desubroutinize",
    ]
    argv = args + [f"--unicodes={cp}" for cp in sorted(charset_to_unicodes(charset))]
    subset.main(argv)


def audit(charset: set[str]) -> list[str]:
    font = TTFont(str(OUT_UI))
    cmap = font.getBestCmap()
    missing = sorted(
        ch for ch in charset if ord(ch) > 0x20 and ord(ch) not in cmap
    )
    return missing


def main() -> int:
    text = collect_text()
    charset = set(text)
    charset.add(" ")
    OUT_UI.parent.mkdir(parents=True, exist_ok=True)
    print(f"charset size: {len(charset)}")
    subset_ui(charset)
    if CODE_SOURCE.exists():
        OUT_CODE.write_bytes(CODE_SOURCE.read_bytes())
    else:
        print(f"WARNING: code font source missing: {CODE_SOURCE}", file=sys.stderr)
    missing = audit(charset)
    ui_size = OUT_UI.stat().st_size / 1024
    code_size = OUT_CODE.stat().st_size / 1024 if OUT_CODE.exists() else 0
    print(f"ui.ttf {ui_size:.0f} KiB, code.ttf {code_size:.0f} KiB")
    if missing:
        print(f"MISSING GLYPHS ({len(missing)}):", file=sys.stderr)
        for ch in missing[:80]:
            print(f"  U+{ord(ch):04X} {ch!r}", file=sys.stderr)
        return 1
    print("cmap audit passed: no missing glyphs")
    return 0


if __name__ == "__main__":
    sys.exit(main())
