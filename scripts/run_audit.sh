#!/usr/bin/env bash
set -euo pipefail

: "${DATABASE_URL:?Set DATABASE_URL before running the audit}"

psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f sql/01_schema_and_rls.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f sql/02_audit_assertions.sql
echo "RLS audit passed: SELECT, INSERT, UPDATE, DELETE and WITH CHECK verified."
