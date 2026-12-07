# Meshy AI — 3D Generation CLI (`tools/meshy/`)

Minimal, zero-dependency Python CLI wrapper around [Meshy AI](https://www.meshy.ai/)'s
API v2 for generating 3D game assets from `/asset-spec` prompts and `/art-bible`
concept art.

- **Stdlib-only (Python 3.9+)**: no `pip install` needed; works identically on
  Windows (Git Bash), macOS, and Linux.
- **API v2**: defaults to `ai_model: "latest"` (currently Meshy 7.5) with
  `texture_model: "meshy-7"` when texturing is enabled, and polls via
  `GET /openapi/v2/tasks/{id}`.

## Setup

1. Create an API key at <https://www.meshy.ai/developers/keys> (keys start with `msy_`).
2. Configure it via environment variable or a gitignored local config file:

```bash
# Option A — environment variable
export MESHY_API_KEY="msy_your_key_here"

# Option B — gitignored local file
echo '{"api_key": "msy_your_key_here"}' > tools/meshy/config.json
```

`tools/*/config.json` is listed in `.gitignore` so keys are never committed.

## Commands

| Command | Endpoint | Purpose |
|---|---|---|
| `balance` | `GET /openapi/v2/balance` | Check available credit balance |
| `text-to-3d` | `POST /openapi/v2/text-to-3d` | Generate a 3D model from a text prompt (one-call) |
| `image-to-3d` | `POST /openapi/v2/image-to-3d` | Generate a 3D model from a concept art URL or local file |
| `multi-image-to-3d` | `POST /openapi/v2/multi-image-to-3d` | Generate a 3D model from 1–4 multi-view images (front view first) |

## Examples

```bash
# Check credit balance (free)
python3 tools/meshy/meshy_cli.py balance

# Text to 3D (textured GLB using ai_model=latest, texture_model=meshy-7)
python3 tools/meshy/meshy_cli.py text-to-3d \
  "stylized medieval iron lantern, game prop" \
  --enable-pbr -o ./assets/props -n lantern

# Low-poly game character with Smart Topology
python3 tools/meshy/meshy_cli.py text-to-3d \
  "stylized knight character, full body" \
  --pose t-pose --ai-model meshy-t2.5 --polycount 12000 \
  --texture-model meshy-n1 -o ./assets/characters -n knight

# Image to 3D from local concept art (auto base64-encoded)
python3 tools/meshy/meshy_cli.py image-to-3d \
  ./design/assets/concept/hero.png \
  --formats glb fbx -o ./assets/characters -n hero

# Multi-image to 3D (front view first, up to 4 views)
python3 tools/meshy/meshy_cli.py multi-image-to-3d \
  ./front.png ./side.png ./back.png \
  -o ./assets/characters -n hero

# Untextured geometry draft (skips texturing)
python3 tools/meshy/meshy_cli.py text-to-3d \
  "simple wooden crate" --no-texture -o ./assets/props -n crate
```

## Choosing models

- **Default (`latest` + `meshy-7`)**: highest-detail standard geometry (currently
  Meshy 7.5) with PBR textures up to 8K.
- **Game assets with face-count budgets (`meshy-t2.5` + `meshy-n1`)**: Smart
  Topology triangle mesh at `--polycount` (100–30000).
- **Fast low-cost drafts (`meshy-6-lite` + `meshy-6-lite`)**: lowest credit cost
  for quick layout tests.

See <https://docs.meshy.ai/api/v2/models> for full model details.

## Running unit tests

```bash
python3 -m unittest discover -s tools/meshy -v
```
