#!/usr/bin/env python3
"""Read/write Open WebUI config keys (webui.db).

Usage:
    .venv/bin/python scripts/openwebui-db.py get CLAVE [CLAVE...]
    .venv/bin/python scripts/openwebui-db.py set CLAVE='<json>' [--yes]

- `get`: read-only, safe to parallelize.
- `set`: takes a consistent DB copy before writing and requires `--yes`.
  Values are serialized as JSON. SQLite serializes writes: do not
  run several `set` calls at once.
"""
import argparse
import json
import pathlib
import shutil
import sqlite3
import subprocess
import sys
import time

DB = pathlib.Path.home() / 'Library/Application Support/open-webui/data/webui.db'
BACKUPS = pathlib.Path.home() / 'Library/Application Support/open-webui/backups'


def backup():
    BACKUPS.mkdir(parents=True, exist_ok=True)
    dst = BACKUPS / f'manual-{time.strftime("%Y%m%d-%H%M%S")}.db'
    sqlite3_bin = shutil.which('sqlite3') or '/usr/bin/sqlite3'
    subprocess.run([sqlite3_bin, str(DB), f'.backup "{dst}"'], check=True)
    print(f'backup: {dst}')


def main():
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest='cmd', required=True)
    g = sub.add_parser('get')
    g.add_argument('keys', nargs='+')
    s = sub.add_parser('set')
    s.add_argument('pairs', nargs='+', help='KEY=<valid json>')
    s.add_argument('--yes', action='store_true')
    mg = sub.add_parser('model-get')
    mg.add_argument('ids', nargs='+')
    ms = sub.add_parser('model-set')
    ms.add_argument('pairs', nargs='+', help='MODEL_ID=<valid json>')
    ms.add_argument('--yes', action='store_true')
    a = ap.parse_args()

    if a.cmd == 'set' and not a.yes:
        sys.exit('set writes to the DB: add --yes')

    if not DB.exists():
        sys.exit(f'No existe {DB}')
    db = sqlite3.connect(DB)
    db.execute('pragma busy_timeout=5000')
    cur = db.cursor()

    if a.cmd == 'get':
        for k in a.keys:
            row = cur.execute('select value from config where key=?', (k,)).fetchone()
            print(f'{k}\t{row[0] if row else "<no existe>"}')
        return

    if a.cmd == 'model-get':
        for mid in a.ids:
            row = cur.execute('select params from model where id=?', (mid,)).fetchone()
            print(f'{mid}\t{row[0] if row else "<no existe>"}')
        return

    if a.cmd == 'model-set':
        if not a.yes:
            sys.exit('model-set writes to the DB: add --yes')
        updates = {}
        for pair in a.pairs:
            if '=' not in pair:
                sys.exit(f'Invalid format (ID=<json>): {pair}')
            mid, v = pair.split('=', 1)
            try:
                json.loads(v)
            except json.JSONDecodeError:
                sys.exit(f'Value is not JSON for {mid}: {v}')
            updates[mid] = v
        backup()
        for mid, v in updates.items():
            cur.execute('update model set params=?, updated_at=? where id=?',
                        (v, int(time.time()), mid))
            if cur.rowcount == 0:
                sys.exit(f'No existe el modelo {mid}')
            print(f'{mid} params = {v}')
        db.commit()
        db.close()
        return

    updates = {}
    for pair in a.pairs:
        if '=' not in pair:
            sys.exit(f'Invalid format (KEY=value): {pair}')
        k, v = pair.split('=', 1)
        try:
            json.loads(v)
        except json.JSONDecodeError:
            sys.exit(f'Value is not JSON for {k}: {v}')
        updates[k] = v

    backup()
    for k, v in updates.items():
        cur.execute('update config set value=? where key=?', (v, k))
        if cur.rowcount == 0:
            sys.exit(f'Key not found: {k}')
        print(f'{k} = {v}')
    db.commit()
    db.close()


if __name__ == '__main__':
    main()
