#!/usr/bin/env python3
"""Create a distributable Grok prompt bundle ZIP for NexoMMORPG."""

from pathlib import Path
import zipfile

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "grok-build"
OUTPUT = ROOT / "NexoMMORPG_Grok_Prompt_Bundle.zip"

INCLUDED = [
    SOURCE / "PROMPT_MASTER.md",
    SOURCE / "README_GROK_BUILD.md",
    SOURCE / "prompts",
    SOURCE / "data",
    SOURCE / "tools",
]


def main() -> None:
    if not SOURCE.exists():
        raise SystemExit(f"Missing bundle directory: {SOURCE}")

    with zipfile.ZipFile(OUTPUT, "w", zipfile.ZIP_DEFLATED) as bundle:
        for item in INCLUDED:
            if item.is_file():
                bundle.write(item, item.relative_to(ROOT))
            elif item.is_dir():
                for path in sorted(item.rglob("*")):
                    if path.is_file():
                        bundle.write(path, path.relative_to(ROOT))

    print(f"Created {OUTPUT}")


if __name__ == "__main__":
    main()
