#!/usr/bin/env python3
"""CodeBuddy Stop / SessionEnd hook: 采集 CodeBuddy 对话并重建进度报告。

与 Kiro 的 Stop hook（log_activity.py）完全独立：只读 CodeBuddy 会话记录，
只追加写 chat/<日期>.jsonl，并重建 report/index.html；不改动 .kiro/、cron、
capture_chat.py、log_activity.py、build_report.py、build_digests.py。

由用户级 ~/.codebuddy/settings.json 的 Stop / SessionEnd 事件调用。
stdin 读 hook 的 JSON payload，stdout 只输出 {"continue": true}，诊断写独立日志。

Python 3.8+，仅标准库，纯本地文件，不联网。
"""
import datetime as dt
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import build_report  # noqa: E402
import capture_codebuddy_chat as cb  # noqa: E402

LOG = cb.CHAT_DIR.parent / "logs" / "codebuddy-hook.log"


def log(msg):
    try:
        LOG.parent.mkdir(parents=True, exist_ok=True)
        with open(LOG, "a", encoding="utf-8") as f:
            f.write("%s %s\n" % (dt.datetime.now().isoformat(timespec="seconds"), msg))
    except OSError:
        pass


def capture_one(transcript, offsets):
    """采集 hook payload 指定的当前会话 transcript（可能不在 WORKSPACES 扫描范围内）。"""
    try:
        path = Path(transcript)
    except TypeError:
        return 0
    if not path.is_file():
        return 0
    key = str(path)
    start = offsets.get(key, 0)
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    if start >= len(lines):
        return 0
    out_files = {}
    written = 0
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
            text = cb.clean_user(cb.text_of(rec.get("content"), {"input_text"}))
        elif role == "assistant":
            who = "assistant"
            text = cb.text_of(rec.get("content"), {"output_text"})
        else:
            continue
        if not text:
            continue
        text = cb.redact(text)
        if len(text) > cb.MAX_CHARS:
            text = text[:cb.MAX_CHARS] + " …[截断]"
        t = cb.ms_to_dt(rec.get("timestamp"))
        ws = rec.get("cwd") or "/home/whole/data/src/open-company"
        sid = "codebuddy-" + str(rec.get("sessionId") or path.stem)
        title = "CodeBuddy · " + ws.rstrip("/").split("/")[-1]
        out_files.setdefault(t.date(), []).append({
            "ts": t.isoformat(timespec="seconds"), "session": sid,
            "title": title, "workspace": ws, "who": who, "text": text,
        })
        written += 1
    offsets[key] = len(lines)
    for day, recs in out_files.items():
        with open(cb.day_path(day), "a", encoding="utf-8") as f:
            for r in recs:
                f.write(json.dumps(r, ensure_ascii=False) + "\n")
    return written


def main():
    payload = {}
    try:
        raw = sys.stdin.read()
        if raw.strip():
            payload = json.loads(raw)
    except (ValueError, OSError):
        pass
    written = 0
    try:
        offsets = cb.load_offsets()
        written += capture_one(payload.get("transcript_path"), offsets)
        cb.save_offsets(offsets)
        written += cb.capture()
        log("event=%s captured=%d" % (payload.get("hook_event_name", "?"), written))
    except Exception as exc:
        log("capture error: %r" % exc)
    try:
        out, _, _ = build_report.build(7, build_report.STATE / "report/index.html")
        log("rebuilt %s" % out)
    except Exception as exc:
        log("report error: %r" % exc)
    sys.stdout.write(json.dumps({"continue": True}))


if __name__ == "__main__":
    main()
