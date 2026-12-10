"""
Meshy AI API v2 client — shared stdlib-only base for tools/meshy/.

API key lookup order:
    1. MESHY_API_KEY environment variable
    2. tools/meshy/config.json (gitignored) with {"api_key": "msy_..."}

Get an API key at https://www.meshy.ai/developers/keys
API docs: https://docs.meshy.ai/api/v2
"""

from __future__ import annotations

import base64
import json
import os
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path
from typing import Any, Callable

API_BASE = "https://api.meshy.ai"
USER_AGENT = "Claude-Code-Game-Studios/1.3.0"

DEFAULT_AI_MODEL = "latest"
DEFAULT_TEXTURE_MODEL = "meshy-7"

STANDARD_MODELS = (
    "latest",
    "meshy-7.5",
    "meshy-7.1",
    "meshy-6",
    "meshy-6-lite",
    "meshy-standard-latest",
)
SMART_TOPOLOGY_MODELS = (
    "meshy-t2.5",
    "meshy-t2",
    "meshy-smart-topology-latest",
)
ALL_3D_MODELS = STANDARD_MODELS + SMART_TOPOLOGY_MODELS
TEXTURE_MODELS = ("meshy-7", "meshy-n1", "meshy-6-lite")
MULTI_IMAGE_TEXTURE_MODELS = ("meshy-7", "meshy-n1")
TARGET_FORMATS = ("glb", "obj", "fbx", "stl", "usdz", "3mf")

_SCRIPT_DIR = Path(__file__).parent.resolve()
CONFIG_FILE = _SCRIPT_DIR / "config.json"

_IMAGE_MIME_TYPES = {
    ".png": "image/png",
    ".jpg": "image/jpeg",
    ".jpeg": "image/jpeg",
    ".webp": "image/webp",
}


class MeshyAPIError(RuntimeError):
    """Structured error raised when a Meshy API call or task fails."""

    def __init__(
        self,
        message: str,
        *,
        status_code: int | None = None,
        code: str | None = None,
        error_type: str | None = None,
        doc_url: str | None = None,
        retry_after: float | None = None,
    ) -> None:
        super().__init__(message)
        self.status_code = status_code
        self.code = code
        self.error_type = error_type
        self.doc_url = doc_url
        self.retry_after = retry_after


def get_api_key(config_path: Path | None = None) -> str:
    """Resolve Meshy API key from MESHY_API_KEY env var or local config.json."""
    key = os.environ.get("MESHY_API_KEY", "").strip()
    if key:
        return key

    cfg = config_path if config_path is not None else CONFIG_FILE
    if cfg.is_file():
        try:
            data = json.loads(cfg.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError) as exc:
            raise MeshyAPIError(f"Failed to read {cfg}: {exc}") from exc
        key = str(data.get("api_key") or "").strip()
        if key:
            return key

    raise MeshyAPIError(
        "No Meshy API key found. Set MESHY_API_KEY in your environment, or "
        f'create {cfg} with {{"api_key": "msy_..."}}. '
        "Create a key at https://www.meshy.ai/developers/keys"
    )


def build_headers(api_key: str | None = None, *, json_body: bool = False) -> dict[str, str]:
    """Build standard request headers including User-Agent and Bearer auth."""
    key = api_key if api_key is not None else get_api_key()
    hdrs = {
        "Authorization": f"Bearer {key}",
        "Accept": "application/json",
        "User-Agent": USER_AGENT,
    }
    if json_body:
        hdrs["Content-Type"] = "application/json"
    return hdrs


def _parse_retry_after(raw: str | None) -> float | None:
    if not raw:
        return None
    try:
        val = float(raw.strip())
        return val if val >= 0 else None
    except ValueError:
        return None


def _parse_http_error(exc: urllib.error.HTTPError) -> MeshyAPIError:
    status = exc.code
    retry_after = _parse_retry_after(exc.headers.get("Retry-After") if exc.headers else None)
    raw_body = ""
    try:
        raw_body = exc.read().decode("utf-8", errors="replace")
    except Exception:
        raw_body = ""

    code = None
    error_type = None
    doc_url = None
    detail = raw_body.strip() or exc.reason or f"HTTP {status}"

    if raw_body:
        try:
            parsed = json.loads(raw_body)
            if isinstance(parsed, dict):
                code = parsed.get("code")
                error_type = parsed.get("type")
                doc_url = parsed.get("doc_url")
                if parsed.get("message"):
                    detail = str(parsed["message"])
        except json.JSONDecodeError:
            pass

    parts = [f"Meshy API error ({status})"]
    if code:
        parts.append(f"[{code}]")
    parts.append(f": {detail}")
    if doc_url:
        parts.append(f" (docs: {doc_url})")

    return MeshyAPIError(
        "".join(parts),
        status_code=status,
        code=code,
        error_type=error_type,
        doc_url=doc_url,
        retry_after=retry_after,
    )


def request_json(
    method: str,
    endpoint: str,
    *,
    payload: dict[str, Any] | None = None,
    params: dict[str, Any] | None = None,
    timeout: float = 60.0,
    api_key: str | None = None,
) -> tuple[dict[str, Any], dict[str, str]]:
    """Perform a JSON HTTP request against Meshy API and return (body, headers)."""
    url = f"{API_BASE}{endpoint}"
    if params:
        query = urllib.parse.urlencode(
            {k: v for k, v in params.items() if v is not None}
        )
        if query:
            url = f"{url}?{query}"

    data = None
    if payload is not None:
        data = json.dumps(payload).encode("utf-8")

    req = urllib.request.Request(
        url,
        data=data,
        headers=build_headers(api_key, json_body=payload is not None),
        method=method.upper(),
    )

    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            resp_headers = {k.lower(): v for k, v in resp.headers.items()}
            raw = resp.read().decode("utf-8")
            body = json.loads(raw) if raw.strip() else {}
            return body, resp_headers
    except urllib.error.HTTPError as exc:
        raise _parse_http_error(exc) from exc
    except urllib.error.URLError as exc:
        raise MeshyAPIError(f"Network error contacting Meshy API: {exc.reason}") from exc


def get_balance(*, api_key: str | None = None) -> dict[str, Any]:
    """Fetch account credit balance from GET /openapi/v2/balance."""
    body, _ = request_json("GET", "/openapi/v2/balance", api_key=api_key)
    return body


def create_task(
    endpoint: str,
    payload: dict[str, Any],
    *,
    api_key: str | None = None,
) -> tuple[dict[str, Any], dict[str, str]]:
    """Create a task on a v2 endpoint and return (task_object, response_headers)."""
    return request_json("POST", endpoint, payload=payload, api_key=api_key)


def get_task(
    task_id: str,
    *,
    api_key: str | None = None,
) -> tuple[dict[str, Any], dict[str, str]]:
    """Fetch a single task from GET /openapi/v2/tasks/{id}."""
    safe_id = urllib.parse.quote(task_id, safe="")
    return request_json("GET", f"/openapi/v2/tasks/{safe_id}", api_key=api_key)


def poll_task(
    task_id: str,
    *,
    interval: float = 5.0,
    timeout: float = 600.0,
    initial_delay: float | None = None,
    on_progress: Callable[[str, int], None] | None = None,
    api_key: str | None = None,
) -> dict[str, Any]:
    """Poll GET /openapi/v2/tasks/{id} until SUCCEEDED, FAILED, or CANCELED."""
    deadline = time.monotonic() + timeout
    if initial_delay and initial_delay > 0:
        time.sleep(min(initial_delay, max(0.0, deadline - time.monotonic())))

    while True:
        task, resp_headers = get_task(task_id, api_key=api_key)
        status = str(task.get("status") or "UNKNOWN")
        progress = int(task.get("progress") or 0)
        if on_progress is not None:
            on_progress(status, progress)

        if status == "SUCCEEDED":
            return task

        if status in ("FAILED", "CANCELED"):
            err = task.get("task_error") or {}
            msg = err.get("message") or f"Task {task_id} ended with status {status}"
            raise MeshyAPIError(
                f"Task {status}: {msg}",
                code=err.get("code"),
                error_type=err.get("type"),
                doc_url=err.get("doc_url"),
            )

        remaining = deadline - time.monotonic()
        if remaining <= 0:
            raise TimeoutError(f"Timed out after {timeout:.0f}s waiting for task {task_id}")

        retry_after = _parse_retry_after(resp_headers.get("retry-after"))
        sleep_for = retry_after if retry_after is not None and retry_after > 0 else interval
        time.sleep(min(sleep_for, remaining))


def image_to_data_uri(path: str | Path) -> str:
    """Encode a local JPG/PNG/WebP image as a base64 data URI."""
    file_path = Path(path)
    if not file_path.is_file():
        raise FileNotFoundError(f"Image file not found: {file_path}")
    mime = _IMAGE_MIME_TYPES.get(file_path.suffix.lower())
    if not mime:
        raise ValueError(
            f"Unsupported image extension '{file_path.suffix}' for {file_path}. "
            "Supported formats: .jpg, .jpeg, .png, .webp"
        )
    encoded = base64.b64encode(file_path.read_bytes()).decode("ascii")
    return f"data:{mime};base64,{encoded}"


def resolve_image_input(value: str) -> str:
    """Accept an http(s) URL, a data URI, or a local image file path."""
    lower = value.lower()
    if lower.startswith(("http://", "https://", "data:")):
        return value
    return image_to_data_uri(value)


def download_file(url: str, output_path: str | Path, *, timeout: float = 120.0) -> Path:
    """Download a signed output URL to disk."""
    dest = Path(output_path)
    dest.parent.mkdir(parents=True, exist_ok=True)
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp, dest.open("wb") as fh:
            while True:
                chunk = resp.read(65536)
                if not chunk:
                    break
                fh.write(chunk)
    except urllib.error.HTTPError as exc:
        raise _parse_http_error(exc) from exc
    except urllib.error.URLError as exc:
        raise MeshyAPIError(f"Download failed for {url}: {exc.reason}") from exc
    return dest


def download_task_outputs(
    task: dict[str, Any],
    output_dir: str | Path,
    name_prefix: str,
    *,
    formats: list[str] | None = None,
    download_textures: bool = True,
) -> list[Path]:
    """Download generated model files (and optional textures) from a v2 task object."""
    output = task.get("output") or {}
    model_urls: dict[str, str | None] = output.get("model_urls") or {}
    wanted = list(formats) if formats else ["glb"]
    if "obj" in wanted and model_urls.get("mtl") and "mtl" not in wanted:
        wanted.append("mtl")

    out_root = Path(output_dir)
    downloaded: list[Path] = []
    for fmt in wanted:
        url = model_urls.get(fmt)
        if url:
            dest = out_root / f"{name_prefix}.{fmt}"
            downloaded.append(download_file(url, dest))

    if download_textures:
        texture_sets = output.get("texture_urls") or []
        for idx, tex_set in enumerate(texture_sets):
            if not isinstance(tex_set, dict):
                continue
            for map_name, tex_url in tex_set.items():
                if tex_url:
                    dest = out_root / f"{name_prefix}_tex{idx}_{map_name}.png"
                    downloaded.append(download_file(tex_url, dest))

    return downloaded
