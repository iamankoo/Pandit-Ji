"""Builds messages.json from the .txt sources and copies it into both clients.

    python packages/i18n/build.py          # write the copies
    python packages/i18n/build.py --check  # fail if any copy is stale

Each row of a .txt source is: key | English | Hindi | Hinglish. The order is fixed (en, hi, hg).
"""

import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
TARGETS = [
    HERE / "messages.json",
    HERE.parents[1] / "apps" / "web" / "lib" / "i18n" / "messages.json",
    HERE.parents[1] / "apps" / "mobile" / "assets" / "i18n" / "messages.json",
]
PLACEHOLDER = re.compile(r"\{[a-z]+\}")


def build() -> str:
    messages: dict[str, list[str]] = {}
    for source in sorted(HERE.glob("*.txt")):
        for number, line in enumerate(source.read_text(encoding="utf-8").splitlines(), 1):
            if not line.strip() or line.startswith("#"):
                continue
            cells = [c.strip() for c in line.split("|")]
            where = f"{source.name}:{number}"
            if len(cells) != 4 or not all(cells):
                raise SystemExit(f"{where}: expected key, en, hi, hg")
            key, *texts = cells
            if key in messages:
                raise SystemExit(f"{where}: duplicate key {key}")
            if len({tuple(sorted(PLACEHOLDER.findall(t))) for t in texts}) != 1:
                raise SystemExit(f"{where}: placeholders differ between languages")
            messages[key] = texts
    body = ",\n".join(
        f" {json.dumps(k)}: {json.dumps(v, ensure_ascii=False)}" for k, v in sorted(messages.items())
    )
    return "{\n" + body + "\n}\n"


def main() -> None:
    content = build()
    stale = []
    for target in TARGETS:
        current = target.read_text(encoding="utf-8") if target.exists() else None
        if current != content:
            stale.append(str(target))
            if "--check" not in sys.argv:
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_text(content, encoding="utf-8", newline="\n")
    if "--check" in sys.argv and stale:
        raise SystemExit("stale translation copies: " + ", ".join(stale))
    print(f"{content.count(chr(10)) - 2} keys")


if __name__ == "__main__":
    main()
