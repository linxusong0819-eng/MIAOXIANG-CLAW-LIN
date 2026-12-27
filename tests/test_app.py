"""Run from the repository root with python -m unittest discover -s tests."""
import io
import json
import os
import urllib.error
import sys
import unittest
from unittest.mock import MagicMock, patch

import app


class AppTests(unittest.TestCase):
    def setUp(self):
        self.ui = MagicMock()
        self.ui.text_input.side_effect = lambda label, value="", **kw: value
        self.ui.radio.return_value = "资讯总结（股票消息）"
        self.ui.checkbox.side_effect = lambda label, value=False, **kw: value
        self.picks = {}
        self.ui.selectbox.side_effect = (
            lambda label, options, index=0, **kw: options[self.picks.get(label, index)]
        )
        for mock in (
            patch.object(app, "st", self.ui),
            patch.dict(os.environ, {"EM_API_KEY": "offline-environment"}),
            patch("socket.create_connection", side_effect=AssertionError("network disabled")),
        ):
            mock.start()
            self.addCleanup(mock.stop)

    def payload(self, name, **picks):
        self.picks.update(picks)
        preset = app.DEMO_CASES[name].copy()
        endpoint = preset["endpoint"]
        return app.build_payload(endpoint, app.build_form_values(endpoint, preset))

    def test_diagnosis(self):
        self.assertEqual(self.payload("股票诊断（基本面）", type=1)["type"], 2)

    def test_industry(self):
        self.assertEqual(self.payload("股票诊断（基本面）", industry=1)["industry"], 1)

    def test_news_scenario(self):
        self.assertEqual(self.payload("资讯总结（股票消息）", scenario=1)["scenario"], 2)

    def test_hot_news_type(self):
        self.assertEqual(self.payload("资讯总结（热点发现）", type=0)["type"], 1)

    def test_preset_initial_values(self):
        self.assertEqual(self.payload("资讯总结（股票消息）")["scenario"], 3)
        self.assertEqual(self.payload("资讯总结（热点发现）")["type"], 4)

    def cli_key(self, *extra):
        with patch.object(sys, "argv", ["app.py", "--cli", *extra]), \
                patch.object(app, "stream_request", return_value={}) as request, \
                patch("builtins.print"):
            app.cli_main()
        request.assert_called_once()
        return request.call_args.args[0]

    def test_environment_key(self):
        self.assertEqual(self.cli_key(), "offline-environment")

    def test_explicit_key_wins(self):
        self.assertEqual(self.cli_key("--api-key", "offline-explicit"), "offline-explicit")

    def render_sidebar(self):
        def button(label, **kwargs):
            if label == "开始请求":
                raise StopIteration
            return False
        self.ui.button.side_effect = button
        with self.assertRaises(StopIteration):
            app.render_app()

    def test_web_key_empty(self):
        self.ui.secrets = {"EM_API_KEY": "offline-secret"}
        with patch.object(app, "get_default_api_key", return_value="offline-server", create=True) as key:
            self.render_sidebar()
        fields = [c for c in self.ui.text_input.call_args_list if c.kwargs.get("type") == "password"]
        self.assertEqual(len(fields), 1)
        field = fields[0]
        self.assertEqual(field.args[1] if len(field.args) > 1 else field.kwargs.get("value", ""), "")
        key.assert_not_called()

    def test_raw_response_off(self):
        self.render_sidebar()
        raw = [c for c in self.ui.checkbox.call_args_list if "原始" in c.args[0]]
        self.assertEqual(len(raw), 1)
        self.assertFalse(raw[0].args[1] if len(raw[0].args) > 1 else raw[0].kwargs.get("value", False))


    def test_no_request_on_empty_input(self):
        self.ui.button.side_effect = lambda label, **kw: label == "开始请求"
        with patch.object(app, "open_api_request") as send:
            app.render_app()
            send.assert_not_called()
        self.ui.error.assert_called_once()

    def test_clear_key_and_history(self):
        app.clear_session()
        self.assertEqual(self.ui.session_state.history, [])
        self.assertEqual(self.ui.session_state.visitor_api_key, "")
        self.assertEqual(self.ui.session_state.last_channel_id, "")
        self.assertIsNone(self.ui.session_state.last_result)

    def test_no_redirect(self):
        self.assertIsNone(app._NoRedirect().redirect_request(
            None, None, 302, "redirect", {}, "https://example.org/"))

    def test_error_omits_body(self):
        for handler, endpoint in [(app.stream_request, "stream_ask"), (app.json_request, "ask")]:
            error = urllib.error.HTTPError("https://example.org/", 403, "blocked",
                                           {}, io.BytesIO(b"private-message"))
            with patch.object(app, "open_api_request", side_effect=error):
                result = handler("offline-key", endpoint, {})
            self.assertEqual(result["http_status"], 403)
            self.assertNotIn("private-message", json.dumps(result))

    def test_response_redaction(self):
        for handler, endpoint, raw in (
            (app.stream_request, "stream_ask",
             b'data: {"messageType":"TEXT","text":"offline-key"}'),
            (app.json_request, "ask", b'{"data":{"displayData":"offline-key"}}'),
        ):
            response = io.BytesIO(raw)
            response.status = 200
            response.headers = {"Set-Cookie": "private-cookie"}
            with patch.object(app, "open_api_request", return_value=response):
                result = handler("offline-key", endpoint, {})
            output = json.dumps(result)
            self.assertNotIn("offline-key", output)
            self.assertNotIn("private-cookie", output)
            self.assertIn("[redacted]", output)


if __name__ == "__main__":
    unittest.main()
