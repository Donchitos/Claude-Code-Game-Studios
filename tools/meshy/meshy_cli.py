#!/usr/bin/env python3
"""
Meshy AI CLI wrapper (API v2) for Claude Code Game Studios.

Zero third-party dependencies (Python 3.9+ stdlib only). Works on Windows,
macOS, and Linux.

Examples:
    python tools/meshy/meshy_cli.py balance
    python tools/meshy/meshy_cli.py text-to-3d "low-poly fantasy sword" -o ./assets -n sword
    python tools/meshy/meshy_cli.py image-to-3d ./concept.png -o ./assets -n hero
    python tools/meshy/meshy_cli.py multi-image-to-3d front.png side.png back.png -o ./assets -n hero
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Any

# Allow running directly as `python tools/meshy/meshy_cli.py` from any cwd.
_THIS_DIR = str(Path(__file__).parent.resolve())
if _THIS_DIR not in sys.path:
    sys.path.insert(0, _THIS_DIR)

from meshy_client import (  # noqa: E402
    ALL_3D_MODELS,
    DEFAULT_AI_MODEL,
    DEFAULT_TEXTURE_MODEL,
    MULTI_IMAGE_TEXTURE_MODELS,
    STANDARD_MODELS,
    TARGET_FORMATS,
    TEXTURE_MODELS,
    MeshyAPIError,
    create_task,
    download_task_outputs,
    get_balance,
    poll_task,
    resolve_image_input,
)


def _add_common_output_args(parser: argparse.ArgumentParser) -> None:
    parser.add_argument(
        "--formats",
        nargs="+",
        choices=TARGET_FORMATS,
        help="Output 3D formats (default: glb)",
    )
    parser.add_argument("--output", "-o", default=".", help="Output directory (default: .)")
    parser.add_argument("--name", "-n", default="model", help="Output filename prefix (default: model)")
    parser.add_argument("--no-wait", action="store_true", help="Exit after creating task without polling")
    parser.add_argument("--no-download", action="store_true", help="Poll to completion without downloading files")
    parser.add_argument("--no-textures", action="store_true", help="Skip downloading separate texture PNGs")
    parser.add_argument(
        "--poll-interval",
        type=float,
        default=5.0,
        help="Fallback poll interval in seconds when Retry-After is absent (default: 5)",
    )
    parser.add_argument("--timeout", type=float, default=600.0, help="Max wait seconds (default: 600)")
    parser.add_argument("--json", action="store_true", help="Print raw JSON task/balance response")


def _add_texture_args(
    parser: argparse.ArgumentParser,
    *,
    texture_models: tuple[str, ...],
) -> None:
    parser.add_argument(
        "--no-texture",
        action="store_true",
        help="Generate untextured mesh only (should_texture=false)",
    )
    parser.add_argument(
        "--texture-model",
        default=DEFAULT_TEXTURE_MODEL,
        choices=texture_models,
        help=f"Texture model when texturing is enabled (default: {DEFAULT_TEXTURE_MODEL})",
    )
    parser.add_argument("--enable-pbr", action="store_true", help="Generate metallic/roughness/normal PBR maps")
    parser.add_argument(
        "--texture-resolution",
        choices=("2k", "4k", "8k"),
        help="Base color texture resolution (4k/8k require meshy-7)",
    )
    parser.add_argument("--texture-prompt", help="Text guidance for textures (max 800 chars)")
    parser.add_argument("--texture-image", help="Reference image URL or local path for textures")


def _apply_common_payload(payload: dict[str, Any], args: argparse.Namespace) -> None:
    payload["ai_model"] = args.ai_model
    if args.geometry_resolution:
        payload["geometry_resolution"] = args.geometry_resolution
    if getattr(args, "pose", None):
        payload["pose_mode"] = args.pose
    if getattr(args, "should_remesh", False):
        payload["should_remesh"] = True
    if getattr(args, "topology", None):
        payload["topology"] = args.topology
    if getattr(args, "polycount", None) is not None:
        payload["target_polycount"] = args.polycount
    if args.formats:
        payload["target_formats"] = args.formats

    if args.no_texture:
        payload["should_texture"] = False
    else:
        if args.texture_prompt and args.texture_image:
            raise ValueError("Pass either --texture-prompt or --texture-image, not both.")
        payload["should_texture"] = True
        payload["texture_model"] = args.texture_model
        if args.enable_pbr:
            payload["enable_pbr"] = True
        if args.texture_resolution:
            payload["texture_resolution"] = args.texture_resolution
        if args.texture_prompt:
            payload["texture_prompt"] = args.texture_prompt
        if args.texture_image:
            payload["texture_image_url"] = resolve_image_input(args.texture_image)


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="meshy_cli.py",
        description="Meshy AI API v2 CLI wrapper for 3D game asset generation.",
    )
    sub = parser.add_subparsers(dest="command", required=True)

    # balance
    p_bal = sub.add_parser("balance", help="Check Meshy API credit balance")
    p_bal.add_argument("--json", action="store_true", help="Print raw JSON response")

    # text-to-3d
    p_t3d = sub.add_parser("text-to-3d", help="Generate a 3D model from a text prompt (one-call v2)")
    p_t3d.add_argument("prompt", help="Text description of the 3D asset (max 800 chars)")
    p_t3d.add_argument(
        "--ai-model",
        default=DEFAULT_AI_MODEL,
        choices=ALL_3D_MODELS,
        help=f"3D geometry model (default: {DEFAULT_AI_MODEL})",
    )
    p_t3d.add_argument("--geometry-resolution", choices=("standard", "2k", "4k"))
    p_t3d.add_argument("--pose", choices=("a-pose", "t-pose"), help="Character pose mode")
    p_t3d.add_argument("--should-remesh", action="store_true", help="Remesh after generation")
    p_t3d.add_argument("--topology", choices=("triangle", "quad"), help="Remeshed face topology")
    p_t3d.add_argument("--polycount", type=int, help="Target face count")
    _add_texture_args(p_t3d, texture_models=TEXTURE_MODELS)
    _add_common_output_args(p_t3d)

    # image-to-3d
    p_i3d = sub.add_parser("image-to-3d", help="Generate a 3D model from one image (URL or local file)")
    p_i3d.add_argument("image", help="Image URL, data URI, or local .png/.jpg/.webp path")
    p_i3d.add_argument(
        "--ai-model",
        default=DEFAULT_AI_MODEL,
        choices=ALL_3D_MODELS,
        help=f"3D geometry model (default: {DEFAULT_AI_MODEL})",
    )
    p_i3d.add_argument("--geometry-resolution", choices=("standard", "2k", "4k"))
    p_i3d.add_argument("--should-remesh", action="store_true", help="Remesh after generation")
    p_i3d.add_argument("--topology", choices=("triangle", "quad"), help="Remeshed face topology")
    p_i3d.add_argument("--polycount", type=int, help="Target face count")
    _add_texture_args(p_i3d, texture_models=TEXTURE_MODELS)
    _add_common_output_args(p_i3d)

    # multi-image-to-3d
    p_m3d = sub.add_parser(
        "multi-image-to-3d",
        help="Generate a 3D model from 1-4 multi-view images (front view first)",
    )
    p_m3d.add_argument("images", nargs="+", help="1 to 4 image URLs or local paths (front view first)")
    p_m3d.add_argument(
        "--ai-model",
        default=DEFAULT_AI_MODEL,
        choices=STANDARD_MODELS,
        help=f"3D geometry model (default: {DEFAULT_AI_MODEL})",
    )
    p_m3d.add_argument("--geometry-resolution", choices=("standard", "2k", "4k"))
    _add_texture_args(p_m3d, texture_models=MULTI_IMAGE_TEXTURE_MODELS)
    _add_common_output_args(p_m3d)

    return parser


def _run_generation(endpoint: str, payload: dict[str, Any], args: argparse.Namespace) -> int:
    task, headers = create_task(endpoint, payload)
    task_id = task.get("id") or task.get("result")
    if not task_id:
        raise MeshyAPIError(f"Unexpected create response without task id: {task}")

    if args.no_wait:
        if args.json:
            print(json.dumps(task, indent=2))
        else:
            print(f"Task queued: {task_id} (status: {task.get('status', 'PENDING')})")
        return 0

    if not args.json:
        print(f"Task created: {task_id}")

    initial_delay = None
    if headers.get("retry-after"):
        try:
            initial_delay = float(headers["retry-after"])
        except ValueError:
            initial_delay = None

    def _log_progress(status: str, progress: int) -> None:
        if not args.json:
            print(f"  [{status}] {progress}%", flush=True)

    final_task = poll_task(
        task_id,
        interval=args.poll_interval,
        timeout=args.timeout,
        initial_delay=initial_delay,
        on_progress=_log_progress,
    )

    downloaded: list[Path] = []
    if not args.no_download:
        downloaded = download_task_outputs(
            final_task,
            args.output,
            args.name,
            formats=args.formats,
            download_textures=not args.no_textures,
        )

    if args.json:
        print(json.dumps(final_task, indent=2))
    else:
        for path in downloaded:
            size_mb = path.stat().st_size / (1024 * 1024)
            print(f"  Saved: {path} ({size_mb:.2f} MB)")
    return 0


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)

    try:
        if args.command == "balance":
            data = get_balance()
            if args.json:
                print(json.dumps(data, indent=2))
            else:
                print(
                    f"Balance: {data.get('balance', 0)} credits "
                    f"(monthly: {data.get('monthly_credits', 0)}, "
                    f"permanent: {data.get('permanent_credits', 0)})"
                )
            return 0

        if args.command == "text-to-3d":
            payload: dict[str, Any] = {"prompt": args.prompt}
            _apply_common_payload(payload, args)
            return _run_generation("/openapi/v2/text-to-3d", payload, args)

        if args.command == "image-to-3d":
            payload = {"image_url": resolve_image_input(args.image)}
            _apply_common_payload(payload, args)
            return _run_generation("/openapi/v2/image-to-3d", payload, args)

        if args.command == "multi-image-to-3d":
            if len(args.images) > 4:
                parser.error("multi-image-to-3d accepts at most 4 images.")
            payload = {"image_urls": [resolve_image_input(img) for img in args.images]}
            _apply_common_payload(payload, args)
            return _run_generation("/openapi/v2/multi-image-to-3d", payload, args)

        parser.error(f"Unknown command: {args.command}")
        return 2
    except (MeshyAPIError, FileNotFoundError, ValueError, TimeoutError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
