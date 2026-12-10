"""Unit tests for tools/meshy/ (mocked HTTP, stdlib unittest only)."""

from __future__ import annotations

import io
import json
import os
import sys
import tempfile
import unittest
import urllib.error
from pathlib import Path
from unittest import mock

_THIS_DIR = str(Path(__file__).parent.resolve())
if _THIS_DIR not in sys.path:
    sys.path.insert(0, _THIS_DIR)

import meshy_cli  # noqa: E402
import meshy_client  # noqa: E402


class _FakeHTTPResponse:
    def __init__(self, body: bytes, headers: dict[str, str] | None = None, status: int = 200):
        self._stream = io.BytesIO(body)
        self.headers = headers or {}
        self.status = status

    def read(self, n: int = -1) -> bytes:
        return self._stream.read(n)

    def __enter__(self) -> "_FakeHTTPResponse":
        return self

    def __exit__(self, *args) -> None:
        self._stream.close()


class TestMeshyClient(unittest.TestCase):
    def test_get_api_key_prefers_env_over_config(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            cfg = Path(tmp) / "config.json"
            cfg.write_text(json.dumps({"api_key": "msy_from_file"}), encoding="utf-8")
            with mock.patch.dict(os.environ, {"MESHY_API_KEY": "msy_from_env"}):
                self.assertEqual(meshy_client.get_api_key(cfg), "msy_from_env")

    def test_get_api_key_falls_back_to_config(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            cfg = Path(tmp) / "config.json"
            cfg.write_text(json.dumps({"api_key": "msy_from_file"}), encoding="utf-8")
            with mock.patch.dict(os.environ, {}, clear=True):
                self.assertEqual(meshy_client.get_api_key(cfg), "msy_from_file")

    def test_get_api_key_missing_raises_readable_error(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            missing = Path(tmp) / "config.json"
            with mock.patch.dict(os.environ, {}, clear=True):
                with self.assertRaises(meshy_client.MeshyAPIError) as ctx:
                    meshy_client.get_api_key(missing)
            self.assertIn("MESHY_API_KEY", str(ctx.exception))

    def test_request_sends_user_agent_and_bearer_auth(self) -> None:
        captured: dict[str, object] = {}

        def fake_urlopen(req, timeout=60.0):
            captured["url"] = req.full_url
            captured["method"] = req.get_method()
            captured["headers"] = {k.lower(): v for k, v in req.header_items()}
            return _FakeHTTPResponse(json.dumps({"balance": 42}).encode("utf-8"))

        with mock.patch.dict(os.environ, {"MESHY_API_KEY": "msy_test_key"}):
            with mock.patch("urllib.request.urlopen", side_effect=fake_urlopen):
                bal = meshy_client.get_balance()

        self.assertEqual(bal["balance"], 42)
        self.assertEqual(captured["url"], "https://api.meshy.ai/openapi/v2/balance")
        self.assertEqual(captured["method"], "GET")
        headers = captured["headers"]
        assert isinstance(headers, dict)
        self.assertEqual(headers["authorization"], "Bearer msy_test_key")
        self.assertEqual(headers["user-agent"], meshy_client.USER_AGENT)
        self.assertTrue(headers["user-agent"].startswith("Claude-Code-Game-Studios/"))

    def test_http_error_parses_v2_error_json(self) -> None:
        err_body = json.dumps(
            {
                "type": "invalid_request",
                "code": "parameter_unknown",
                "message": "Unknown parameter: hd_texture",
                "doc_url": "https://docs.meshy.ai/api/v2/errors",
            }
        ).encode("utf-8")
        http_err = urllib.error.HTTPError(
            url="https://api.meshy.ai/openapi/v2/text-to-3d",
            code=400,
            msg="Bad Request",
            hdrs={},
            fp=io.BytesIO(err_body),
        )
        with mock.patch.dict(os.environ, {"MESHY_API_KEY": "msy_test_key"}):
            with mock.patch("urllib.request.urlopen", side_effect=http_err):
                with self.assertRaises(meshy_client.MeshyAPIError) as ctx:
                    meshy_client.create_task("/openapi/v2/text-to-3d", {"prompt": "test"})

        self.assertEqual(ctx.exception.status_code, 400)
        self.assertEqual(ctx.exception.code, "parameter_unknown")
        self.assertIn("parameter_unknown", str(ctx.exception))
        self.assertIn("hd_texture", str(ctx.exception))

    def test_poll_task_uses_v2_tasks_route_and_retry_after(self) -> None:
        responses = [
            (
                {"id": "task-1", "status": "PENDING", "progress": 0},
                {"retry-after": "2"},
            ),
            (
                {"id": "task-1", "status": "IN_PROGRESS", "progress": 50},
                {"retry-after": "3"},
            ),
            (
                {
                    "id": "task-1",
                    "status": "SUCCEEDED",
                    "progress": 100,
                    "output": {"model_urls": {"glb": "https://cdn.example/a.glb"}},
                },
                {},
            ),
        ]
        seen_progress: list[tuple[str, int]] = []
        sleeps: list[float] = []

        with mock.patch.object(meshy_client, "get_task", side_effect=responses):
            with mock.patch("time.sleep", side_effect=lambda s: sleeps.append(s)):
                result = meshy_client.poll_task(
                    "task-1",
                    interval=5.0,
                    on_progress=lambda s, p: seen_progress.append((s, p)),
                )

        self.assertEqual(result["status"], "SUCCEEDED")
        self.assertEqual(seen_progress, [("PENDING", 0), ("IN_PROGRESS", 50), ("SUCCEEDED", 100)])
        self.assertEqual(sleeps, [2.0, 3.0])

    def test_poll_task_raises_on_failed_status(self) -> None:
        failed = (
            {
                "id": "task-2",
                "status": "FAILED",
                "progress": 20,
                "task_error": {"type": "invalid_input", "code": "bad_prompt", "message": "Invalid input"},
            },
            {},
        )
        with mock.patch.object(meshy_client, "get_task", return_value=failed):
            with self.assertRaises(meshy_client.MeshyAPIError) as ctx:
                meshy_client.poll_task("task-2")
        self.assertIn("Invalid input", str(ctx.exception))
        self.assertEqual(ctx.exception.error_type, "invalid_input")

    def test_resolve_image_input_local_file_and_url(self) -> None:
        self.assertEqual(
            meshy_client.resolve_image_input("https://example.com/hero.png"),
            "https://example.com/hero.png",
        )
        with tempfile.TemporaryDirectory() as tmp:
            img = Path(tmp) / "hero.png"
            img.write_bytes(b"\x89PNG\r\n\x1a\n")
            uri = meshy_client.resolve_image_input(str(img))
            self.assertTrue(uri.startswith("data:image/png;base64,"))

    def test_download_task_outputs_skips_null_textures(self) -> None:
        task = {
            "status": "SUCCEEDED",
            "output": {
                "model_urls": {"glb": "https://cdn.example/model.glb"},
                "texture_urls": [
                    {"base_color": "https://cdn.example/base.png", "metallic": None}
                ],
            },
        }
        with tempfile.TemporaryDirectory() as tmp:
            with mock.patch(
                "urllib.request.urlopen",
                side_effect=[
                    _FakeHTTPResponse(b"GLB_BYTES"),
                    _FakeHTTPResponse(b"PNG_BYTES"),
                ],
            ):
                files = meshy_client.download_task_outputs(task, tmp, "hero")

            names = sorted(p.name for p in files)
            self.assertEqual(names, ["hero.glb", "hero_tex0_base_color.png"])
            self.assertEqual((Path(tmp) / "hero.glb").read_bytes(), b"GLB_BYTES")


class TestMeshyCLI(unittest.TestCase):
    def test_text_to_3d_defaults_to_latest_and_meshy_7_texture(self) -> None:
        captured: dict[str, object] = {}

        def fake_create(endpoint, payload):
            captured["endpoint"] = endpoint
            captured["payload"] = payload
            return ({"id": "t-123", "status": "PENDING"}, {})

        with mock.patch.object(meshy_cli, "create_task", side_effect=fake_create):
            rc = meshy_cli.main(["text-to-3d", "iron lantern", "--no-wait"])

        self.assertEqual(rc, 0)
        self.assertEqual(captured["endpoint"], "/openapi/v2/text-to-3d")
        self.assertEqual(
            captured["payload"],
            {
                "prompt": "iron lantern",
                "ai_model": "latest",
                "should_texture": True,
                "texture_model": "meshy-7",
            },
        )

    def test_text_to_3d_no_texture_omits_texture_model(self) -> None:
        captured: dict[str, object] = {}

        def fake_create(endpoint, payload):
            captured["payload"] = payload
            return ({"id": "t-124", "status": "PENDING"}, {})

        with mock.patch.object(meshy_cli, "create_task", side_effect=fake_create):
            rc = meshy_cli.main(["text-to-3d", "wooden crate", "--no-texture", "--no-wait"])

        self.assertEqual(rc, 0)
        payload = captured["payload"]
        assert isinstance(payload, dict)
        self.assertIs(payload["should_texture"], False)
        self.assertNotIn("texture_model", payload)

    def test_rejects_both_texture_prompt_and_texture_image(self) -> None:
        rc = meshy_cli.main(
            [
                "text-to-3d",
                "wooden crate",
                "--texture-prompt",
                "painted red",
                "--texture-image",
                "https://example.com/tex.png",
                "--no-wait",
            ]
        )
        self.assertEqual(rc, 1)

    def test_image_to_3d_uses_v2_endpoint(self) -> None:
        captured: dict[str, object] = {}

        def fake_create(endpoint, payload):
            captured["endpoint"] = endpoint
            captured["payload"] = payload
            return ({"id": "i-1", "status": "PENDING"}, {})

        with mock.patch.object(meshy_cli, "create_task", side_effect=fake_create):
            rc = meshy_cli.main(
                ["image-to-3d", "https://example.com/hero.png", "--no-wait"]
            )

        self.assertEqual(rc, 0)
        self.assertEqual(captured["endpoint"], "/openapi/v2/image-to-3d")
        self.assertEqual(
            captured["payload"],
            {
                "image_url": "https://example.com/hero.png",
                "ai_model": "latest",
                "should_texture": True,
                "texture_model": "meshy-7",
            },
        )

    def test_multi_image_to_3d_rejects_more_than_four_images(self) -> None:
        with self.assertRaises(SystemExit) as ctx:
            meshy_cli.main(
                [
                    "multi-image-to-3d",
                    "https://example.com/1.png",
                    "https://example.com/2.png",
                    "https://example.com/3.png",
                    "https://example.com/4.png",
                    "https://example.com/5.png",
                    "--no-wait",
                ]
            )
        self.assertEqual(ctx.exception.code, 2)


if __name__ == "__main__":
    unittest.main()
