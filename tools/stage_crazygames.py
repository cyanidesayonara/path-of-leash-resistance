"""Stage a GitHub release's CrazyGames build for drag-and-drop upload.

CrazyGames does not offer a public Developer Portal upload API, so the final
upload is a drag-and-drop of unpacked files into the portal (Game ID 227168).
This script automates everything up to that drop:

    python tools/stage_crazygames.py v1.83
    python tools/stage_crazygames.py v1.83 --no-open

Downloads `leash-resistance-crazygames.zip` from the GitHub release, unpacks it
into `build/crazygames-release/files/` (stripping any stray `*.import` files),
checks initial-load size (< 50 MB) and SDK v3 hooks in `index.html`, and opens
the folder ready for Ctrl+A drag-and-drop.
"""

import argparse
import os
import shutil
import subprocess
import sys
import zipfile

GAME_ID = "227168"
PORTAL_URL = f"https://developer.crazygames.com/developer/games/{GAME_ID}"
ZIP_NAME = "leash-resistance-crazygames.zip"
MAX_INITIAL_MB = 50.0


def main() -> int:
    ap = argparse.ArgumentParser(description="Stage a CrazyGames release build")
    ap.add_argument("tag", help="GitHub release tag (e.g. v1.83)")
    ap.add_argument("--no-open", action="store_true", help="Do not open the folder in Explorer")
    args = ap.parse_args()

    root = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
    stage = os.path.join(root, "build", "crazygames-release")
    files_dir = os.path.join(stage, "files")
    os.makedirs(stage, exist_ok=True)

    print(f"Downloading {ZIP_NAME} from {args.tag}...")
    r = subprocess.run(
        ["gh", "release", "download", args.tag, "--pattern", ZIP_NAME, "--dir", stage, "--clobber"],
        cwd=root,
    )
    if r.returncode != 0:
        return r.returncode

    zip_path = os.path.join(stage, ZIP_NAME)
    if os.path.exists(files_dir):
        shutil.rmtree(files_dir)
    os.makedirs(files_dir, exist_ok=True)

    with zipfile.ZipFile(zip_path, "r") as zf:
        for info in zf.infolist():
            if info.filename.endswith(".import"):
                continue
            zf.extract(info, files_dir)

    index_path = os.path.join(files_dir, "index.html")
    if not os.path.isfile(index_path):
        print("FAIL: index.html missing at root of unpacked build", file=sys.stderr)
        return 1

    html = open(index_path, encoding="utf-8").read()
    checks = {
        "SDK v3 script": "crazygames-sdk-v3.js" in html,
        "bodyReady + init": "bodyReady" in html and "sdk().init()" in html,
        "Data module": "data.getItem" in html and "data.setItem" in html,
        "muteAudio listener": "addSettingsChangeListener" in html,
    }
    ok = True
    for name, passed in checks.items():
        print(f"  [{'OK' if passed else 'FAIL'}] {name}")
        ok = ok and passed

    initial_bytes = 0
    total_bytes = 0
    file_count = 0
    for dirpath, _, filenames in os.walk(files_dir):
        for fn in filenames:
            fp = os.path.join(dirpath, fn)
            sz = os.path.getsize(fp)
            total_bytes += sz
            file_count += 1
            if fn != "music.pck":
                initial_bytes += sz

    initial_mb = initial_bytes / (1024.0 * 1024.0)
    total_mb = total_bytes / (1024.0 * 1024.0)
    print(f"Staged {file_count} files in {files_dir}")
    print(f"  Initial load (excl. music.pck): {initial_mb:.2f} MB uncompressed (limit {MAX_INITIAL_MB:.0f} MB)")
    print(f"  Total build:                    {total_mb:.2f} MB uncompressed")
    if initial_mb > MAX_INITIAL_MB:
        print("FAIL: initial load exceeds 50 MB", file=sys.stderr)
        ok = False

    if not ok:
        return 1

    print(f"\nReady for drag-and-drop -> {PORTAL_URL}")
    if not args.no_open and sys.platform == "win32":
        os.startfile(files_dir)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
