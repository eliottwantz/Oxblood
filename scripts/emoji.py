#!/usr/bin/env python3
"""Writes src/emoji.blood from GitHub's own list of emoji names.

    gh api emojis | python3 -I scripts/emoji.py
"""
import json
import re
import sys
from pathlib import Path

root = Path(__file__).resolve().parent.parent
rows = []
for name, url in sorted(json.load(sys.stdin).items()):
    # The ones without a character of their own, like :octocat:, are only pictures.
    found = re.search(r"/unicode/([0-9a-f-]+)\.png", url)
    if not found:
        continue
    points = [int(p, 16) for p in found[1].split("-")]
    text = "".join(map(chr, points))
    # Signs that are plain text by themselves ask to be drawn as emoji.
    if len(points) == 1 and points[0] < 0x1F000:
        text += "\ufe0f"
    rows.append(f"{name} {text}")
assert len(rows) > 1500 and not any(c in "".join(rows) for c in '"\\$')
body = "\\n".join(rows)
(root / "src/emoji.blood").write_text(f'''/// Emoji by GitHub's names for them. scripts/emoji.py writes this file, so change that instead.
namespace oxblood

/// Each on a line of its own: its name, a space and the emoji.
pub const EMOJI: str = "\\n{body}\\n"
''')
print(len(rows), "emoji")
