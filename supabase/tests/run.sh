#!/usr/bin/env bash
# Runs migrations + access tests against an empty Postgres. Usage: DATABASE_URL=postgres://... supabase/tests/run.sh
set -euo pipefail
cd "$(dirname "$0")/../.."
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -q -f supabase/tests/00_stub.sql
for f in supabase/migrations/*.sql; do psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -q -f "$f"; done
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -q -f supabase/tests/10_access.test.sql | grep -q "ALL ACCESS TESTS PASSED"
echo "DB access tests passed"
