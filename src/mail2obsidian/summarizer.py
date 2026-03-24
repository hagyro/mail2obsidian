"""Email summarization via local Ollama instance."""

import json
import urllib.request
import urllib.error

OLLAMA_URL = "http://localhost:11434/api/generate"
MODEL = "llama3.2"
TIMEOUT_SECONDS = 15


def summarize(body: str, subject: str = "") -> str:
    """Summarize an email body using Ollama.

    Returns a 1-2 sentence summary focused on the required action.
    Falls back to a truncated body excerpt if Ollama is unavailable.
    """
    if not body or not body.strip():
        return "No email body available."

    prompt = (
        "Summarize the following email in 1-2 concise sentences. "
        "Focus on what action or response is required from the recipient. "
        "Do not include greetings or signatures in your summary.\n\n"
        f"Subject: {subject}\n\n"
        f"Body:\n{body[:2000]}"
    )

    try:
        payload = json.dumps({
            "model": MODEL,
            "prompt": prompt,
            "stream": False,
            "options": {"temperature": 0.3, "num_predict": 100},
        }).encode("utf-8")

        req = urllib.request.Request(
            OLLAMA_URL,
            data=payload,
            headers={"Content-Type": "application/json"},
            method="POST",
        )

        with urllib.request.urlopen(req, timeout=TIMEOUT_SECONDS) as resp:
            result = json.loads(resp.read().decode("utf-8"))
            summary = result.get("response", "").strip()
            if summary:
                return summary

    except (urllib.error.URLError, TimeoutError, json.JSONDecodeError, KeyError):
        pass

    # Fallback: first 150 chars of body
    excerpt = body.strip()[:150].replace("\n", " ")
    if len(body.strip()) > 150:
        excerpt += "..."
    return excerpt
