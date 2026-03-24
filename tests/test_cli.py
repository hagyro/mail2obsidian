"""Tests for CLI entry point."""

import json
import os
import tempfile
from unittest import mock

from mail2obsidian.cli import main


def test_main_valid_input():
    """CLI processes valid JSON and creates a task."""
    email_data = json.dumps({
        "subject": "Budget approval needed",
        "sender": "boss@company.com",
        "body": "Please approve the Q2 budget by Thursday.",
        "source": "Apple Mail",
        "date": "2026-03-24 14:00",
    })

    with tempfile.TemporaryDirectory() as tmpdir:
        tasks_file = os.path.join(tmpdir, "Email Tasks.md")

        with (
            mock.patch("sys.argv", ["mail2obsidian", email_data]),
            mock.patch("mail2obsidian.cli.notify"),
            mock.patch("mail2obsidian.obsidian.TASKS_FILE", tasks_file),
            mock.patch(
                "mail2obsidian.cli.summarize",
                return_value="Approve Q2 budget by Thursday.",
            ),
        ):
            main()

        with open(tasks_file) as f:
            content = f.read()

        assert "**Budget approval needed**" in content
        assert "boss@company.com" in content


def test_main_missing_fields():
    """CLI exits with error on missing required fields."""
    email_data = json.dumps({"body": "no subject or sender"})

    with (
        mock.patch("sys.argv", ["mail2obsidian", email_data]),
        mock.patch("mail2obsidian.cli.notify") as mock_notify,
    ):
        try:
            main()
        except SystemExit:
            pass

    mock_notify.assert_called()
    call_args = mock_notify.call_args[0][1]
    assert "Missing fields" in call_args
