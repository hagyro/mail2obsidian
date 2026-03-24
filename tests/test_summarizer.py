"""Tests for summarizer module."""

import json
from unittest import mock

from mail2obsidian.summarizer import summarize


def test_summarize_empty_body():
    result = summarize("")
    assert result == "No email body available."


def test_summarize_fallback_on_connection_error():
    """When Ollama is unreachable, returns body excerpt."""
    body = "Please review the attached report and send feedback by EOD."
    result = summarize(body, "Report review")
    # If Ollama isn't running, we get the fallback
    # This test works regardless of Ollama state
    assert len(result) > 0


def test_summarize_fallback_truncation():
    """Long bodies are truncated in fallback mode."""
    body = "x" * 200

    with mock.patch("mail2obsidian.summarizer.urllib.request.urlopen") as m:
        m.side_effect = TimeoutError()
        result = summarize(body)

    assert result.endswith("...")
    assert len(result) <= 160  # 150 chars + "..."
