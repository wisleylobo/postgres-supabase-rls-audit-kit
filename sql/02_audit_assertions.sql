\set ON_ERROR_STOP on

TRUNCATE TABLE public.notes;

INSERT INTO public.notes (id, owner_id, body) VALUES
  ('10000000-0000-0000-0000-000000000001', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', 'user-a-private-note'),
  ('20000000-0000-0000-0000-000000000002', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'user-b-private-note');

BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claim.sub', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa', true);

DO $$
DECLARE
  visible_count int;
  leaked_b int;
  updated_b int;
  deleted_b int;
  insert_blocked boolean := false;
  reassign_blocked boolean := false;
BEGIN
  SELECT count(*) INTO visible_count FROM public.notes;
  IF visible_count <> 1 THEN
    RAISE EXCEPTION 'Expected 1 visible row for User A, got %', visible_count;
  END IF;

  SELECT count(*) INTO leaked_b
  FROM public.notes
  WHERE id = '20000000-0000-0000-0000-000000000002';
  IF leaked_b <> 0 THEN
    RAISE EXCEPTION 'Cross-tenant SELECT leak detected';
  END IF;

  UPDATE public.notes
  SET body = 'tampered'
  WHERE id = '20000000-0000-0000-0000-000000000002';
  GET DIAGNOSTICS updated_b = ROW_COUNT;
  IF updated_b <> 0 THEN
    RAISE EXCEPTION 'Cross-tenant UPDATE affected % rows', updated_b;
  END IF;

  DELETE FROM public.notes
  WHERE id = '20000000-0000-0000-0000-000000000002';
  GET DIAGNOSTICS deleted_b = ROW_COUNT;
  IF deleted_b <> 0 THEN
    RAISE EXCEPTION 'Cross-tenant DELETE affected % rows', deleted_b;
  END IF;

  BEGIN
    INSERT INTO public.notes (id, owner_id, body)
    VALUES ('30000000-0000-0000-0000-000000000003', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb', 'spoofed');
  EXCEPTION WHEN insufficient_privilege THEN
    insert_blocked := true;
  END;
  IF NOT insert_blocked THEN
    RAISE EXCEPTION 'WITH CHECK failed to block spoofed INSERT';
  END IF;

  BEGIN
    UPDATE public.notes
    SET owner_id = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb'
    WHERE id = '10000000-0000-0000-0000-000000000001';
  EXCEPTION WHEN insufficient_privilege THEN
    reassign_blocked := true;
  END;
  IF NOT reassign_blocked THEN
    RAISE EXCEPTION 'WITH CHECK failed to block owner reassignment';
  END IF;
END $$;

COMMIT;
