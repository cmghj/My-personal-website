-- For databases that already store revisions as JSON snapshots.
begin;
set local lock_timeout = '3s';

do $$
begin
  perform snapshot from public.entry_revisions limit 0;
  if not exists (
    select 1 from pg_trigger
    where tgrelid = 'public.entries'::regclass
      and tgname = 'entries_capture_revision'
      and tgfoid = 'public.capture_entry_revision()'::regprocedure
      and tgenabled in ('O', 'A')
  ) then
    raise exception 'The snapshot trigger must be active before removing the legacy writer';
  end if;
end $$;

drop trigger if exists entries_save_revision on public.entries;
drop function if exists public.save_entry_revision() restrict;
commit;
