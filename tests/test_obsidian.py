"""Tests for obsidian module."""

import os
import tempfile
from unittest import mock

from mail2obsidian.obsidian import FILE_HEADER, append_task, format_task


def test_format_task_with_url():
    result = format_task(
        subject="Meeting follow-up",
        sender="john@example.com",
        summary="John requests a revised budget by Friday.",
        date="2026-03-24 10:00",
        source="Apple Mail",
        email_url="message://abc123",
    )
    assert "- [ ] **Meeting follow-up**" in result
    assert "*From:* john@example.com" in result
    assert "*Summary:* John requests" in result
    assert "[Open email](message://abc123)" in result
    assert "*Source:* Apple Mail" in result


def test_format_task_without_url():
    result = format_task(
        subject="Test",
        sender="a@b.com",
        summary="Summary",
        date="2026-03-24",
        source="Gmail",
    )
    assert "[Open email]" not in result


def test_append_task_creates_file():
    with tempfile.TemporaryDirectory() as tmpdir:
        tasks_file = os.path.join(tmpdir, "Email Tasks.md")
        task = "- [ ] **Test task**\n  - *Summary:* Do something"

        with mock.patch("mail2obsidian.obsidian.TASKS_FILE", tasks_file):
            append_task(task)

        with open(tasks_file) as f:
            content = f.read()

        assert "# Email Tasks" in content
        assert "- [ ] **Test task**" in content


def test_append_task_prepends_to_existing():
    with tempfile.TemporaryDirectory() as tmpdir:
        tasks_file = os.path.join(tmpdir, "Email Tasks.md")

        # Create file with header and existing task
        with open(tasks_file, "w") as f:
            f.write(FILE_HEADER)
            f.write("\n- [ ] **Old task**\n")

        new_task = "- [ ] **New task**"
        with mock.patch("mail2obsidian.obsidian.TASKS_FILE", tasks_file):
            append_task(new_task)

        with open(tasks_file) as f:
            content = f.read()

        # New task should appear before old task
        new_pos = content.find("**New task**")
        old_pos = content.find("**Old task**")
        assert new_pos < old_pos
