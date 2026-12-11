#!/usr/bin/env python3
"""Copy new CodeBuddy IDE chat messages into the Open Company chat log.

capture_chat.py reads Kiro transcripts from ~/.kiro/sessions/. CodeBuddy keeps its
transcripts at ~/.codebuddy/projects/<workspace-slug>/<session>.jsonl; this script
reads the same two workspaces and appends to the SAME chat/<date>.jsonl, so the
report's 今日对话 / 历史对话 sections show both IDEs together.

Keeps only:
  - role == "user",      content[type=input_text]   -> who "user"
  - role == "assistant", content[type=output_text]  -> who "assistant"
Drops: system-reminder / command-name / local-command-stdout blocks injected into
user messages, tool_call / tool_result / reasoning content, and attachments.

Progress is kept in chat/codebuddy-offsets.json, separate from capture_chat.py's
offsets.json because the two IDEs have different transcript files.

Output format matches capture_chat.py exactly:
  {"ts","session","title","workspace","who","text"}

Python 3.8+, standard library only. Reads local files only, never sends anything
over the network.
"""
import datetime as dt
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from capture_chat import CHAT_DIR, MAX_CHARS, WORKSPACES, day_path, redact  # noqa: E402

CODEBUDDY_DIR = Path.home() / ".codebuddy" / "projects"
OFFSETS_FILE = CHAT_DIR / "codebuddy-offsets.json"

# Blocks the IDE injects into a user turn that are not the user's own words.
SYSTEM_BLOCK_RE = re.compile(
    r"<(system-reminder|command-name|command-message|command-args|"
    r"local-command-stdout|local-command-stderr|ide_opened_file|ide_selection)\b[^>]*>.*?</\1\s*>",
    re.S,
)


def slug(workspace):
    """CodeBuddy project folder name for a workspace path."""
    return workspace.strip("/").replace("/", "-")


def clean_user(text):
    """Strip IDE-injected blocks; keep only what the user actually typed."""
    text = SYSTEM_BLOCK_RE.sub(" ", text)
    return re.sub(r"\n{3,}", "\n\n", text).strip()


def text_of(content, keep):
    out = []
    for block in content or []:
        if not isinstance(block, dict):
            continue
        if block.get("type") in keep and isinstance(block.get("text"), str):
            out.append(block["text"])
    return "\n".join(out).strip()


def ms_to_dt(value):
    try:
        return dt.datetime.fromtimestamp(int(value) / 1000)
    except (TypeError, ValueError, OSError, OverflowError):
        return dt.datetime.now()


def load_offsets():
    if OFFSETS_FILE.exists():
        try:
            return json.loads(OFFSETS_FILE.read_text(encoding="utf-8"))
        except ValueError:
            return {}
    return {}


def save_offsets(offsets):
    CHAT_DIR.mkdir(parents=True, exist_ok=True)
    tmp = OFFSETS_FILE.with_suffix(".tmp")
    tmp.write_text(json.dumps(offsets), encoding="utf-8")
    tmp.replace(OFFSETS_FILE)


def iter_transcripts():
    if not CODEBUDDY_DIR.exists():
        return
    for ws in sorted(WORKSPACES):
        folder = CODEBUDDY_DIR / slug(ws)
        if folder.exists():
            for f in sorted(folder.glob("*.jsonl")):
                yield ws, f


def capture():
    offsets = load_offsets()
    out_files = {}
    written = 0
    for ws, transcript in iter_transcripts():
        key = str(transcript)
        start = offsets.get(key, 0)
        lines = transcript.read_text(encoding="utf-8", errors="replace").splitlines()
        if start >= len(lines):
            continue
        for line in lines[start:]:
            try:
                rec = json.loads(line)
            except ValueError:
                continue
            if rec.get("type") != "message":
                continue
            role = rec.get("role")
            if role == "user":
                who = "user"
                text = clean_user(text_of(rec.get("content"), {"input_text"}))
            elif role == "assistant":
                who = "assistant"
                text = text_of(rec.get("content"), {"output_text"})
            else:
                continue
            if not text:
                continue
            text = redact(text)
            if len(text) > MAX_CHARS:
                text = text[:MAX_CHARS] + " …[截断]"
            t = ms_to_dt(rec.get("timestamp"))
            sid = "codebuddy-" + str(rec.get("sessionId") or transcript.stem)
            title = "CodeBuddy · " + ws.rstrip("/").split("/")[-1]
            out = out_files.setdefault(t.date(), [])
            out.append({"ts": t.isoformat(timespec="seconds"), "session": sid, "title": title,
                        "workspace": ws, "who": who, "text": text})
            written += 1
        offsets[key] = len(lines)
    for day, recs in out_files.items():
        p = day_path(day)
        with open(p, "a", encoding="utf-8") as f:
            for r in recs:
                f.write(json.dumps(r, ensure_ascii=False) + "\n")
    save_offsets(offsets)
    return written


if __name__ == "__main__":
    n = capture()
    print("captured %d new CodeBuddy chat message(s)" % n)
