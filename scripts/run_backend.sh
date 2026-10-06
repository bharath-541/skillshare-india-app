#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../backend"
if [[ ! -x .venv/bin/python ]]; then
  python3 -m venv .venv
  .venv/bin/python -m pip install -r requirements.txt
fi
if [[ ! -f .env ]]; then cp .env.example .env; fi
exec .venv/bin/python -m uvicorn server:app --host 0.0.0.0 --port 8000 --reload
