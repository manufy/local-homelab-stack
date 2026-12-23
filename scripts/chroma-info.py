#!/usr/bin/env python3
"""Open WebUI vector store summary (Chroma, read-only).

Usage:
    chroma-info.py [ruta/vector_db]

Shows collections, dimension, embedding count and total vectors.
Useful to check that an embedding-model change left no leftovers.
"""
import sqlite3
import sys
import pathlib

DEFAULT = pathlib.Path.home() / 'Library/Application Support/open-webui/data/vector_db'
CHROMA = DEFAULT / 'chroma.sqlite3'


def main():
    path = pathlib.Path(sys.argv[1]).expanduser() if len(sys.argv) > 1 else CHROMA
    if not path.exists():
        sys.exit(f'not found: {path}')
    db = sqlite3.connect(f'file:{path}?mode=ro', uri=True)
    cur = db.cursor()

    rows = cur.execute(
        'select c.name, c.dimension, count(e.id) '
        'from collections c '
        'left join segments s on s.collection = c.id '
        'left join embeddings e on e.segment_id = s.id '
        'group by c.id order by c.name').fetchall()
    total = 0
    print(f'{"collection":<44} {"dim":>5} {"vectors":>9}')
    for name, dim, n in rows:
        total += n
        print(f'{name:<44} {str(dim):>5} {n:>9}')
    print(f'\ncollections: {len(rows)} · vectors: {total}')
    dims = {d for _, d, _ in rows}
    print(f'dimensions: {sorted(dims)}')


if __name__ == '__main__':
    main()
