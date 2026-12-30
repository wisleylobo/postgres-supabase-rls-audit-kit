# postgres-supabase-rls-audit-kit

Reproducible SQL and CI harness verifying **PostgreSQL / Supabase Row Level Security (RLS)** across two isolated JWT sessions (`User A` vs. `User B`).

```text
User A JWT (sub = user-a) ──► SELECT / INSERT / UPDATE / DELETE on notes
                                  │
                                  ├── own rows (owner_id = user-a) ──► ALLOWED
                                  └── User B rows (owner_id = user-b) ─► 0 rows / WITH CHECK error
```

## Run locally

```bash
DATABASE_URL=postgres://app:app@localhost:5432/audit ./scripts/run_audit.sh
```
