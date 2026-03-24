"""CLI entry point for mail2obsidian.

Receives email data as JSON via stdin or command-line argument,
summarizes it, and appends a task to the Obsidian vault.
"""

import json
import subprocess
import sys
from datetime import datetime

from mail2obsidian.obsidian import append_task, format_task
from mail2obsidian.summarizer import summarize

REQUIRED_FIELDS = ["subject", "sender"]


def notify(title: str, message: str) -> None:
    """Send a macOS notification."""
    script = (
        f'display notification "{message}" '
        f'with title "{title}" sound name "Glass"'
    )
    try:
        subprocess.run(
            ["osascript", "-e", script],
            capture_output=True,
            timeout=5,
        )
    except Exception:
        pass


def main() -> None:
    """Main entry point. Reads JSON from stdin or first argument."""
    try:
        if len(sys.argv) > 1:
            data = json.loads(sys.argv[1])
        else:
            data = json.loads(sys.stdin.read())
    except (json.JSONDecodeError, IndexError) as e:
        notify("mail2obsidian", f"Invalid input: {e}")
        sys.exit(1)

    # Validate required fields
    missing = [f for f in REQUIRED_FIELDS if not data.get(f)]
    if missing:
        notify("mail2obsidian", f"Missing fields: {', '.join(missing)}")
        sys.exit(1)

    subject = data["subject"]
    sender = data["sender"]
    body = data.get("body", "")
    source = data.get("source", "Unknown")
    email_url = data.get("email_url")
    date = data.get("date", datetime.now().strftime("%Y-%m-%d %H:%M"))

    # Summarize via Ollama
    summary = summarize(body, subject)

    # Format and append
    task_entry = format_task(
        subject=subject,
        sender=sender,
        summary=summary,
        date=date,
        source=source,
        email_url=email_url,
    )

    try:
        filepath = append_task(task_entry)
        notify("mail2obsidian", f"Captured: {subject[:50]}")
        print(f"Task appended to {filepath}")
    except OSError as e:
        notify("mail2obsidian", f"Write error: {e}")
        sys.exit(1)


if __name__ == "__main__":
    main()
