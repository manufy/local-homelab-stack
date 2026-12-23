#!/usr/bin/env python3
"""Move content from one Open WebUI account to another.

Usage:
    openwebui-move-user.py --from EMAIL --to EMAIL [--apply]

Without --apply it only counts rows (dry-run). With --apply it backs up the DB
(webui.db.bak-<ts>) and reassigns user_id in the content tables.

Limits:
- It does not move physical files and skips rows that would collide with
  existing unique names in the destination account (tags/models): those rows
  are skipped and reported.
- Restart Open WebUI afterwards so it does not serve cached data.
"""

import argparse
import shutil
import sqlite3
import subprocess
import sys
from datetime import datetime
from pathlib import Path

DB = Path.home() / "Library/Application Support/open-webui/data/webui.db"

TABLES = [
    "chat",
    "chat_message",
    "chat_view_state",
    "note",
    "knowledge",
    "knowledge_directory",
    "knowledge_file",
    "file",
    "model",
    "tag",
    "resource_tag",
    "prompt",
    "tool",
    "function",
]


def user_id(conn, email: str) -> str:
    row = conn.execute("select id from user where email=?", (email,)).fetchone()
    if not row:
        sys.exit(f"account not found: {email}")
    return row[0]


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--from", dest="src", required=True)
    ap.add_argument("--to", dest="dst", required=True)
    ap.add_argument("--apply", action="store_true")
    args = ap.parse_args()

    conn = sqlite3.connect(DB)
    src = user_id(conn, args.src)
    dst = user_id(conn, args.dst)
    if src == dst:
        sys.exit("source and destination are the same account")

    existing = {r[0] for r in conn.execute("select name from sqlite_master where type='table'")}
    total = 0
    plan = []
    for table in TABLES:
        if table not in existing:
            continue
        cols = {d[1] for d in conn.execute(f'pragma table_info("{table}")')}
        if "user_id" not in cols:
            continue
        n = conn.execute(f'select count(*) from "{table}" where user_id=?', (src,)).fetchone()[0]
        if n:
            plan.append((table, n))
            total += n

    print(f"source: {args.src} ({src})")
    print(f"destination: {args.dst} ({dst})")
    for table, n in plan:
        print(f"  {table:<20} {n}")
    print(f"rows to move: {total}")

    if not args.apply:
        print("dry-run: no changes (use --apply)")
        return 0

    backup = DB.with_suffix(f".db.bak-{datetime.now():%Y%m%d-%H%M%S}")
    conn.close()
    sqlite3_bin = shutil.which("sqlite3") or "/usr/bin/sqlite3"
    subprocess.run([sqlite3_bin, str(DB), f".backup '{backup}'"], check=True)
    print(f"backup: {backup}")

    conn = sqlite3.connect(DB)
    moved = 0
    for table, _ in plan:
        try:
            cur = conn.execute(f'update "{table}" set user_id=? where user_id=?', (dst, src))
            moved += cur.rowcount
            print(f"  {table:<20} moved {cur.rowcount}")
        except sqlite3.IntegrityError as exc:
            print(f"  {table:<20} skipped: {exc}")
    conn.commit()
    conn.close()
    print(f"moved total: {moved}")
    print("restart Open WebUI so the change is visible")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
