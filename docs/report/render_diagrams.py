"""Render all PlantUML diagrams in docs/diagrams to PNG using Kroki (no Java)."""
import pathlib
import sys

import requests

ROOT = pathlib.Path(__file__).resolve().parents[2]
SRC = ROOT / "docs" / "diagrams"
OUT = ROOT / "docs" / "report" / "images" / "diagrams"
OUT.mkdir(parents=True, exist_ok=True)

KROKI = "https://kroki.io"


def render(name: str, source: str) -> bool:
    try:
        resp = requests.post(
            KROKI,
            json={
                "diagram_source": source,
                "diagram_type": "plantuml",
                "output_format": "png",
            },
            timeout=120,
        )
        if resp.status_code != 200:
            print(f"FAIL {name}: HTTP {resp.status_code} {resp.text[:200]}")
            return False
        (OUT / f"{name}.png").write_bytes(resp.content)
        print(f"OK   {name}.png ({len(resp.content)} bytes)")
        return True
    except Exception as exc:  # noqa: BLE001
        print(f"FAIL {name}: {exc}")
        return False


def main() -> int:
    failed = 0
    for puml in sorted(SRC.glob("*.puml")):
        if not render(puml.stem, puml.read_text(encoding="utf-8")):
            failed += 1
    print(f"done, failed={failed}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
