"""Obsidian vault integration — task formatting and file operations."""

import os
from datetime import datetime

VAULT_PATH = os.path.expanduser(
    "~/Documents/Harris_Research"
)
TASKS_FILE = os.path.join(VAULT_PATH, "00-Inbox", "Email Tasks.md")

FILE_HEADER = """---
title: Email Tasks
tags: [email, inbox, tasks]
---

# Email Tasks

Tasks captured from email via mail2obsidian.

---
"""


def format_task(
    subject: str,
    sender: str,
    summary: str,
    date: str,
    source: str,
    email_url: str | None = None,
) -> str:
    """Format an email as an Obsidian task entry."""
    lines = [
        f"- [ ] **{subject}**",
        f"  - *Summary:* {summary}",
        f"  - *From:* {sender}",
        f"  - *Date:* {date}",
        f"  - *Source:* {source}",
    ]
    if email_url:
        lines.append(f"  - [Open email]({email_url})")
    return "\n".join(lines)


def append_task(task_entry: str) -> str:
    """Prepend a task entry to the top of Email Tasks.md (below the header).

    Creates the file with a header if it doesn't exist.
    Returns the path to the file.
    """
    if not os.path.exists(TASKS_FILE):
        os.makedirs(os.path.dirname(TASKS_FILE), exist_ok=True)
        with open(TASKS_FILE, "w") as f:
            f.write(FILE_HEADER)
            f.write(task_entry + "\n")
        return TASKS_FILE

    with open(TASKS_FILE, "r") as f:
        content = f.read()

    # Find insertion point: after the header separator "---" that follows
    # the "# Email Tasks" heading (not the YAML frontmatter delimiters)
    marker = "---\n\n"
    # Search from after the heading
    heading_pos = content.find("# Email Tasks")
    if heading_pos != -1:
        sep_index = content.find(marker, heading_pos)
        if sep_index != -1:
            insert_pos = sep_index + len(marker)
            new_content = (
                content[:insert_pos] + task_entry + "\n\n" + content[insert_pos:]
            )
        else:
            # Heading exists but no separator after it
            insert_pos = content.find("\n", heading_pos) + 1
            new_content = (
                content[:insert_pos] + "\n" + task_entry + "\n\n" + content[insert_pos:]
            )
    else:
        # No header found — prepend to file
        new_content = task_entry + "\n\n" + content

    with open(TASKS_FILE, "w") as f:
        f.write(new_content)

    return TASKS_FILE
