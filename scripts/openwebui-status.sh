#!/bin/bash
# Open WebUI + local engines status (read-only).
# Usage: openwebui-status.sh
set -uo pipefail

BASE="$HOME/Library/Application Support/open-webui"
DB="$BASE/data/webui.db"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PY="$ROOT/.venv/bin/python"
[ -x "$PY" ] || PY="python3"

code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 3 http://127.0.0.1:8088 || true)
echo "Open WebUI :8088 -> ${code:-no response}"

echo
echo "Ollama (:11434)"
curl -s --max-time 3 http://127.0.0.1:11434/api/version | sed 's/^/  /' || echo "  down"
echo
ollama ps 2>/dev/null | sed 's/^/  /'

echo
echo "LM Studio (:1234)"
LMS_JSON="$(lms ps --json 2>/dev/null || true)"
if [ -n "$LMS_JSON" ]; then
  echo "$LMS_JSON" | "$PY" -c "import json,sys
try:
    data = json.load(sys.stdin)
except Exception:
    sys.exit(1)
for m in data:
    print('  ', m.get('identifier'), m.get('status'), 'ctx=', m.get('contextLength'))" || echo "  unparseable output"
else
  echo "  down or lms unavailable"
fi

echo
echo "RAG"
if [ -f "$DB" ]; then
  sqlite3 "$DB" "select key, value from config where key in
    ('rag.embedding_model','rag.top_k','rag.relevance_threshold',
     'rag.enable_hybrid_search','rag.full_context');" | sed 's/^/  /'
  echo "  colecciones: $(sqlite3 "$DB" 'select count(*) from knowledge;'), archivos: $(sqlite3 "$DB" 'select count(*) from knowledge_file;')"
else
  echo "  no webui.db"
fi
