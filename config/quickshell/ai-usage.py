#!/usr/bin/env python3
"""Colector de consumo de tokens para AiUsage.qml. Imprime un JSON por stdout.

Claude Code: suma el campo `usage` de cada mensaje del asistente en
~/.claude/projects/**/*.jsonl (deduplicado por id de mensaje).
Antigravity (agy): suma los contadores por turno (`PLANNER_RESPONSE`) en
~/.gemini/antigravity-cli/brain/*/.system_generated/logs/transcript.jsonl.
Codex: diferencias entre contadores acumulados en ~/.codex/sessions/**/*.jsonl
y ~/.codex/archived_sessions/**/*.jsonl; se muestra el último límite registrado.
"""
import glob, json, os, sys
from collections import defaultdict
from datetime import datetime, timedelta

HOME = os.path.expanduser("~")
DAYS = 14
now = datetime.now()
since = (now - timedelta(days=DAYS - 1)).replace(hour=0, minute=0, second=0, microsecond=0)


def day_key(dt):
    return dt.strftime("%Y-%m-%d")


def parse_ts(ts):
    return datetime.fromisoformat(ts.replace("Z", "+00:00")).astimezone().replace(tzinfo=None)


def empty():
    return {"in": 0, "out": 0, "cr": 0, "cw": 0, "msgs": 0}


def add(acc, u):
    acc["in"] += u.get("input_tokens", 0) or 0
    acc["out"] += u.get("output_tokens", 0) or 0
    acc["cr"] += u.get("cache_read_input_tokens", 0) or 0
    acc["cw"] += u.get("cache_creation_input_tokens", 0) or 0
    acc["msgs"] += 1


def build_series(days):
    return [dict(day=day_key(since + timedelta(days=i)), **days.get(day_key(since + timedelta(days=i)), empty())) for i in range(DAYS)]


def claude():
    days = defaultdict(empty)
    window = empty()                # actividad durante las últimas 5 h
    seen = set()
    t5 = now - timedelta(hours=5)
    for f in glob.glob(HOME + "/.claude/projects/*/**/*.jsonl", recursive=True):
        try:
            if datetime.fromtimestamp(os.path.getmtime(f)) < since:
                continue
            with open(f, errors="replace") as fh:
                for line in fh:
                    if '"usage"' not in line:
                        continue
                    try:
                        o = json.loads(line)
                    except ValueError:
                        continue
                    m = o.get("message") or {}
                    u = m.get("usage")
                    ts = o.get("timestamp")
                    if not u or not ts or o.get("type") != "assistant":
                        continue
                    key = (m.get("id"), o.get("requestId"))
                    if key in seen:
                        continue
                    seen.add(key)
                    dt = parse_ts(ts)
                    if dt < since:
                        continue
                    add(days[day_key(dt)], u)
                    if dt >= t5:
                        add(window, u)
        except OSError:
            continue
    return {
        "days": build_series(days),
        "window5h": window,
    }


def codex():
    days = defaultdict(empty)
    limits, limits_ts = None, None
    files = glob.glob(HOME + "/.codex/sessions/**/*.jsonl", recursive=True)
    files += glob.glob(HOME + "/.codex/archived_sessions/**/*.jsonl", recursive=True)
    for f in files:
        previous = {"input_tokens": 0, "cached_input_tokens": 0, "output_tokens": 0}
        try:
            if datetime.fromtimestamp(os.path.getmtime(f)) < since:
                continue
            with open(f, errors="replace") as fh:
                for line in fh:
                    if '"token_count"' not in line:
                        continue
                    try:
                        o = json.loads(line)
                        p = o.get("payload") or {}
                        if p.get("type") != "token_count":
                            continue
                        dt = parse_ts(o["timestamp"])
                        rate = p.get("rate_limits")
                        if rate and (limits_ts is None or dt > limits_ts):
                            limits, limits_ts = rate, dt
                        usage = (p.get("info") or {}).get("total_token_usage")
                        if not usage:
                            continue
                        current = {k: max(0, int(usage.get(k, 0) or 0)) for k in previous}
                        # Un contador reiniciado inicia una nueva secuencia.
                        if any(current[k] < previous[k] for k in current):
                            previous = {k: 0 for k in previous}
                        delta = {k: current[k] - previous[k] for k in current}
                        previous = current
                        if dt < since or not any(delta.values()):
                            continue
                        u = {"input_tokens": max(0, delta["input_tokens"] - delta["cached_input_tokens"]),
                             "cache_read_input_tokens": delta["cached_input_tokens"],
                             "output_tokens": delta["output_tokens"]}
                        add(days[day_key(dt)], u)
                    except (ValueError, TypeError, KeyError, OverflowError):
                        continue
        except OSError:
            continue
    return {
        "days": build_series(days),
        "limits": limits,
        "limitsUpdated": limits_ts.isoformat(timespec="seconds") if limits_ts else None,
    }


def agy():
    days = defaultdict(empty)
    window = empty()
    t5 = now - timedelta(hours=5)
    for f in glob.glob(HOME + "/.gemini/antigravity-cli/brain/*/.system_generated/logs/transcript.jsonl"):
        seen_steps = set()
        try:
            if datetime.fromtimestamp(os.path.getmtime(f)) < since:
                continue
            with open(f, errors="replace") as fh:
                for line in fh:
                    if '"PLANNER_RESPONSE"' not in line:
                        continue
                    try:
                        o = json.loads(line)
                    except ValueError:
                        continue
                    ts = o.get("created_at")
                    if o.get("type") != "PLANNER_RESPONSE" or not ts:
                        continue
                    si = o.get("step_index")
                    if si is not None:
                        if si in seen_steps:
                            continue
                        seen_steps.add(si)
                    try:
                        dt = parse_ts(ts)
                    except (ValueError, TypeError):
                        continue
                    if dt < since:
                        continue
                    u = {
                        "input_tokens": o.get("input_tokens", 0) or 0,
                        "output_tokens": o.get("output_tokens", 0) or 0,
                        "cache_read_input_tokens": o.get("cache_read_tokens", 0) or 0,
                    }
                    add(days[day_key(dt)], u)
                    if dt >= t5:
                        add(window, u)
        except OSError:
            continue
    # Sesión: el último log manda. "not logged in" al arrancar es transitorio;
    # cuenta "authenticated successfully" posterior (auth vía keyring).
    logged = False
    try:
        txt = open(sorted(glob.glob(HOME + "/.gemini/antigravity-cli/log/cli-*.log"))[-1], errors="replace").read()
        logged = txt.rfind("authenticated successfully") > txt.rfind("not logged in")
    except (IndexError, OSError):
        pass
    return {"days": build_series(days), "window5h": window, "loggedIn": logged}


json.dump({"updated": now.isoformat(timespec="seconds"), "claude": claude(), "agy": agy(), "codex": codex()}, sys.stdout)
