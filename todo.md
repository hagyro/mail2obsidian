# mail2obsidian — Technical Plan

## Problem Statement

Emails that are read but not immediately actionable get forgotten. The user needs a **single-keystroke capture** (`Cmd+Shift+E`) that extracts the currently viewed email and appends it as a task to an Obsidian vault — with AI-generated summary, sender metadata, and a link back to the original email.

---

## System Architecture

```
┌─────────────────────────────────────────────────────────┐
│                   Cmd+Shift+E                           │
│              (macOS Shortcut / Automator)                │
└──────────────────────┬──────────────────────────────────┘
                       │
                       ▼
          ┌────────────────────────┐
          │   AppleScript Router   │
          │  Detects frontmost app │
          └─────┬────────────┬─────┘
                │            │
       ┌────────▼──┐    ┌───▼──────────┐
       │ Apple Mail │    │ Safari/Gmail │
       │ AppleScript│    │  AppleScript │
       │ (native)   │    │  (JS bridge) │
       └────────┬───┘    └───┬──────────┘
                │            │
                ▼            ▼
          ┌────────────────────────┐
          │   Python CLI script    │
          │   mail2obsidian.py     │
          │                        │
          │  1. Parse email data   │
          │  2. Call Ollama API    │
          │     (llama3.2)         │
          │  3. Format task entry  │
          │  4. Append to vault    │
          │  5. macOS notification │
          └────────────────────────┘
                       │
                       ▼
          ┌────────────────────────┐
          │  Harris_Research/      │
          │  00-Inbox/             │
          │  Email Tasks.md        │
          └────────────────────────┘
```

---

## Component Breakdown

### Component 1: AppleScript — Email Extraction

**Apple Mail (native AppleScript support):**
- Extract from the currently viewed/selected message:
  - Subject, Sender (name + email), Date, Body (plain text), Message-ID
- Apple Mail has first-class AppleScript dictionary — straightforward extraction.

**Safari + Gmail (JavaScript bridge):**
- Use AppleScript to execute JavaScript in the active Safari tab
- Extract email data from Gmail's DOM (subject, sender, body, URL)
- Gmail URL contains the message ID → direct deep link back to the email
- Fallback: if DOM extraction fails, capture the URL + page title as minimum viable capture

**Router logic:**
- Detect frontmost application name
- If `Mail` → Apple Mail path
- If `Safari` and URL contains `mail.google.com` → Gmail path
- Otherwise → show error notification

### Component 2: Python Script — Processing & Storage

**Input:** JSON payload from AppleScript (subject, sender, date, body, source, message_url)

**Processing pipeline:**
1. **Validate input** — ensure required fields present
2. **Summarize via Ollama** — call `llama3.2` via local HTTP API (`localhost:11434`)
   - Prompt: "Summarize this email in 1-2 sentences. Focus on what action is required."
   - Timeout: 10 seconds; fallback to first 100 chars of body if Ollama is unavailable
3. **Generate Gmail link** — construct `https://mail.google.com/mail/u/0/#inbox/<message_id>` for Gmail; for Apple Mail, use `message://` URI scheme
4. **Format task entry** (see format below)
5. **Append to file** — `00-Inbox/Email Tasks.md`
6. **Trigger macOS notification** — confirm capture succeeded

**Task entry format in Obsidian:**
```markdown
- [ ] **Subject line here**
  - *Summary:* AI-generated 1-2 sentence summary of required action
  - *From:* Sender Name <sender@email.com>
  - *Date:* 2026-03-24 19:30
  - *Source:* Apple Mail | Gmail
  - [Open email](link)
```

**File creation:** If `Email Tasks.md` doesn't exist, create it with a YAML frontmatter header:
```markdown
---
title: Email Tasks
tags: [email, inbox, tasks]
---

# Email Tasks

Tasks captured from email via mail2obsidian.

---
```

### Component 3: macOS Shortcut — Global Hotkey

**Implementation via macOS Shortcuts app:**
- Create a Shortcut named "mail2obsidian"
- Assign keyboard shortcut: `Cmd+Shift+E`
- Action: "Run AppleScript" → executes the router script
- Works globally regardless of which app is focused (as long as it's Mail or Safari)

**Alternative (if Shortcuts keyboard binding is unreliable):**
- Use Automator Quick Action (Service) → assign shortcut via System Settings > Keyboard > Shortcuts

### Component 4: Notifications & Error Handling

- **Success:** macOS notification — "Task captured: {subject}"
- **Ollama down:** Capture proceeds with raw body excerpt instead of summary; notification warns "Captured without AI summary"
- **Wrong app focused:** Notification — "mail2obsidian: Open an email in Mail or Gmail first"
- **File write error:** Notification with error detail

---

## File Structure

```
mail2obsidian/
├── CLAUDE.md                  # Project instructions
├── todo.md                    # This plan
├── pyproject.toml             # Python project config (uv)
├── src/
│   └── mail2obsidian/
│       ├── __init__.py
│       ├── cli.py             # Entry point — receives JSON, orchestrates pipeline
│       ├── summarizer.py      # Ollama integration
│       └── obsidian.py        # Task formatting and file append
├── scripts/
│   ├── mail2obsidian.applescript   # Router + extraction AppleScript
│   └── install.sh                  # Creates macOS Shortcut / Automator action
└── tests/
    ├── test_cli.py
    ├── test_summarizer.py
    └── test_obsidian.py
```

---

## Implementation Order

- [x] **Phase 1: Core Python script** — CLI that accepts JSON input, calls Ollama, appends to vault
  - [x] 1.1 Project scaffolding (pyproject.toml, package structure)
  - [x] 1.2 Obsidian module — task formatting + file append logic
  - [x] 1.3 Summarizer module — Ollama HTTP client with fallback
  - [x] 1.4 CLI entry point — ties it together, handles args
  - [x] 1.5 Unit tests (9/9 passing)

- [x] **Phase 2: AppleScript extraction** — get email data from Mail, Safari, and Chrome/Gmail
  - [x] 2.1 Apple Mail AppleScript — extract message fields
  - [x] 2.2 Safari/Gmail AppleScript — JS bridge for DOM extraction
  - [x] 2.3 Chrome/Gmail AppleScript — JS bridge for DOM extraction
  - [x] 2.4 Router script — detect app, dispatch, call Python CLI

- [x] **Phase 3: macOS integration** — global hotkey
  - [x] 3.1 Create Automator Quick Action wrapping the AppleScript
  - [x] 3.2 Install script to automate setup
  - [ ] 3.3 Assign `Cmd+Shift+E` via System Settings (manual step — user)

- [ ] **Phase 4: Polish & edge cases** (deferred to v2)
  - [ ] 4.1 Gmail label via API (requires OAuth)
  - [ ] 4.2 Duplicate detection
  - [ ] 4.3 End-to-end testing on both email clients

---

## Technical Decisions & Trade-offs

| Decision | Rationale |
|----------|-----------|
| **AppleScript over browser extension** | Works for both Mail and Safari; no extension maintenance; single codebase |
| **Python over pure AppleScript** | AppleScript is painful for string processing and HTTP calls; Python is maintainable |
| **Ollama llama3.2** | Already installed; 2GB model is fast enough for 1-2 sentence summaries |
| **Single file over folder-per-email** | User preference; lower friction; works with Obsidian Tasks plugin |
| **Automator Quick Action over Shortcuts** | More reliable keyboard shortcut binding on macOS; Shortcuts hotkeys can be flaky |
| **`00-Inbox/Email Tasks.md`** | Aligns with existing vault structure; keeps email tasks in the inbox zone |

---

## Dependencies

- **Python 3.11+** (via uv)
- **Ollama** running locally with `llama3.2`
- **macOS 26.3** (Automator / Shortcuts)
- No external Python packages required (uses `urllib` for Ollama HTTP, `json` stdlib)

---

## Decisions (Confirmed)

1. New tasks appended at the **top** (newest first)
2. Gmail label feature **deferred** to v2 (skip OAuth for now)
3. Browser support: **Safari + Chrome** for Gmail; primary client is **Apple Mail**

---

## Review

*To be completed after implementation.*
