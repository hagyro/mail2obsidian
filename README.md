# mail2obsidian

Capture emails as actionable tasks in your Obsidian vault with a single keystroke.

**Problem:** You read an email, don't have time to act on it, and forget about it.
**Solution:** Press `Cmd+Shift+E` while viewing any email. The email is instantly captured as a task in Obsidian — with an AI-generated summary, sender info, and a link back to the original email.

---

## What It Does

When you press `Cmd+Shift+E`:

1. Detects which email app is in front (Apple Mail, Safari/Gmail, or Chrome/Gmail)
2. Extracts the email's subject, sender, date, and body
3. Sends the body to a **local AI** (Ollama) which generates a 1-2 sentence summary focused on what action is needed
4. Appends a formatted task to your Obsidian vault
5. Shows a macOS notification confirming the capture

New tasks are always added at the **top** of the file (newest first).

### Example Output in Obsidian

```markdown
- [ ] **Re: Q2 Budget Approval**
  - *Summary:* The finance team requests approval of the Q2 budget by Friday before the board meeting next week.
  - *From:* Maria Papadopoulou <maria@company.com>
  - *Date:* 2026-03-24 14:00
  - *Source:* Apple Mail
  - [Open email](message://%3cabc123%3e)
```

The "Open email" link takes you directly back to the original email.

---

## Supported Email Clients

| Client | Support | How It Works |
|--------|---------|--------------|
| **Apple Mail** | Full | Native AppleScript — reads selected message directly |
| **Gmail in Safari** | Full | JavaScript injection — extracts from Gmail's DOM |
| **Gmail in Chrome** | Full | JavaScript injection — extracts from Gmail's DOM |

---

## Requirements

- **macOS** (tested on macOS 26 Tahoe; should work on Ventura+)
- **Python 3.11+**
- **[uv](https://docs.astral.sh/uv/)** — Python package manager
- **[Ollama](https://ollama.com/)** — local AI runtime, with the `llama3.2` model

---

## Installation

### Step 1: Install Prerequisites

If you don't already have them:

```bash
# Install uv (Python package manager)
curl -LsSf https://astral.sh/uv/install.sh | sh

# Install Ollama
# Download from https://ollama.com/ or:
brew install ollama

# Pull the llama3.2 model (2GB)
ollama pull llama3.2
```

### Step 2: Clone and Set Up the Project

```bash
cd ~/Documents/Software_Tools
git clone <repository-url> mail2obsidian
cd mail2obsidian

# Install Python dependencies and build the package
uv sync
```

### Step 3: Configure Your Vault Path

Edit `src/mail2obsidian/obsidian.py` and update these two lines to match your Obsidian vault:

```python
VAULT_PATH = os.path.expanduser(
    "~/Documents/Harris_Research"       # <-- your vault path
)
TASKS_FILE = os.path.join(VAULT_PATH, "00-Inbox", "Email Tasks.md")  # <-- your target file
```

### Step 4: Compile and Install the Global Hotkey

```bash
# Compile the hotkey listener (a lightweight background app)
swiftc -o scripts/mail2obsidian-hotkey scripts/hotkey.swift -framework Cocoa -framework Carbon

# Install the LaunchAgent (starts automatically on login)
cp scripts/com.mail2obsidian.hotkey.plist ~/Library/LaunchAgents/

# Start it now
launchctl load ~/Library/LaunchAgents/com.mail2obsidian.hotkey.plist
```

> **Note:** The LaunchAgent plist references the compiled binary at its absolute path.
> If you move the project directory, update the path in `~/Library/LaunchAgents/com.mail2obsidian.hotkey.plist`.

### Step 5: Grant macOS Permissions

macOS will prompt you for permissions the first time. If it doesn't, grant them manually:

1. **System Settings > Privacy & Security > Accessibility**
   - Add `mail2obsidian-hotkey` (or your terminal app)
   - This allows the hotkey listener to detect keypresses

2. **System Settings > Privacy & Security > Automation**
   - Allow control of **Mail**, **Safari**, and **Google Chrome**
   - This allows the AppleScript to read email data

### Step 6: Verify It Works

```bash
# Make sure Ollama is running
ollama serve &

# Test the Python pipeline directly with sample data
uv run python -m mail2obsidian.cli '{
  "subject": "Test Email",
  "sender": "test@example.com",
  "body": "Please review the attached document and provide feedback by Friday.",
  "date": "2026-03-24 10:00",
  "source": "Test",
  "email_url": "https://example.com"
}'
```

Check your Obsidian vault — you should see the task in `Email Tasks.md`.

Then open an email in Apple Mail and press **Cmd+Shift+E**.

---

## How It Works (Architecture)

```
    Cmd+Shift+E
         |
         v
  +--------------+
  | hotkey.swift |  Global hotkey listener (background LaunchAgent)
  +--------------+
         |
         v
  +------------------------------+
  | mail2obsidian.applescript    |  Detects frontmost app
  +------------------------------+
         |
    +---------+---------+
    |         |         |
    v         v         v
  Mail    Safari    Chrome
  (native   (JS       (JS
  AS API)  bridge)   bridge)
    |         |         |
    +---------+---------+
         |
         v  (JSON payload via stdin)
  +------------------------------+
  | Python CLI                   |
  |  cli.py      -> orchestrate  |
  |  summarizer.py -> Ollama AI  |
  |  obsidian.py -> write vault  |
  +------------------------------+
         |
         v
  +------------------------------+
  | Obsidian Vault               |
  | 00-Inbox/Email Tasks.md     |
  +------------------------------+
         +
         |
  macOS notification
  "Captured: <subject>"
```

---

## Project Structure

```
mail2obsidian/
├── README.md
├── pyproject.toml                      # Python project config (uv + hatchling)
├── src/
│   └── mail2obsidian/
│       ├── __init__.py
│       ├── cli.py                      # Entry point — receives JSON, orchestrates pipeline
│       ├── summarizer.py               # Ollama HTTP client with graceful fallback
│       └── obsidian.py                 # Task formatting and file append logic
├── scripts/
│   ├── mail2obsidian.applescript       # AppleScript router + email extraction
│   ├── mail2obsidian.scpt             # Compiled AppleScript
│   ├── hotkey.swift                    # Global hotkey listener source
│   ├── mail2obsidian-hotkey           # Compiled hotkey binary
│   └── install.sh                     # Installer script
├── tests/
│   ├── test_cli.py                    # CLI integration tests
│   ├── test_summarizer.py            # Ollama summarizer tests
│   └── test_obsidian.py              # Vault write/format tests
└── todo.md                            # Technical plan and decisions
```

---

## Running Tests

```bash
uv run pytest -v
```

All tests run without requiring Ollama to be active — the summarizer falls back gracefully.

---

## Troubleshooting

### "No email selected in Mail"
Make sure you have an email **selected** (highlighted) in Apple Mail, not just the mailbox open.

### "Not a Gmail page"
Navigate to an **open email** in Gmail, not the inbox list view. The URL should contain `mail.google.com`.

### No notification appears when pressing Cmd+Shift+E
1. Check the hotkey agent is running:
   ```bash
   ps aux | grep mail2obsidian-hotkey
   ```
2. If not running, reload it:
   ```bash
   launchctl load ~/Library/LaunchAgents/com.mail2obsidian.hotkey.plist
   ```
3. Check Accessibility permissions (see Step 5 above).

### Task appears but summary is just a body excerpt (not AI-generated)
Ollama isn't running. Start it:
```bash
ollama serve
```
The tool still works without Ollama — it falls back to the first 150 characters of the email body.

### "command not found: uv"
The AppleScript needs the full path to `uv`. Edit line 9 of `scripts/mail2obsidian.applescript` and replace `uv` with the full path (find it with `which uv`).

---

## Uninstall

```bash
# Stop and remove the hotkey agent
launchctl unload ~/Library/LaunchAgents/com.mail2obsidian.hotkey.plist
rm ~/Library/LaunchAgents/com.mail2obsidian.hotkey.plist

# Remove the project
rm -rf ~/Documents/Software_Tools/mail2obsidian
```

Your captured tasks in Obsidian are not affected.

---

## Future Improvements (v2)

- **Gmail label:** Automatically label captured emails as "Sent to Obsidian" (requires Gmail OAuth)
- **Duplicate detection:** Skip emails that have already been captured
- **Configurable vault path:** Read from a config file instead of hardcoded path
- **Multiple vault targets:** Route different email types to different files/folders

---

## License

MIT
