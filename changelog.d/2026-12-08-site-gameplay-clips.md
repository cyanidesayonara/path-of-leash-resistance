## 2026-12-08 - Gameplay clips on the website

- The landing page's three "What you do" cards (English, Catalan and Spanish) each open on a short clip of the walk itself: she marks a tree while your human waits, whirls him off a tree and flings him, and wins a tug-of-war off the leash. The third card adds that a tug-of-war waits past the gate.
- `tools/site_clips.gd` plays those scenes through the real input actions with the interface off; `tools/site_media.sh` films them on every release deploy, and `tools/frames_to_gif.py` writes them as animated WebP (`--width`, `--quality`).
