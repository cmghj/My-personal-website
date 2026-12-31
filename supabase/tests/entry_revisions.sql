-- Run as the database owner. Only test rows are touched, then rolled back.
begin;
do $$
declare
  test_id uuid := gen_random_uuid();
  tag_name text := test_id::text;
  previous jsonb;
begin
  if to_regprocedure('public.save_entry_revision()') is not null or exists (
    select 1 from pg_trigger
    where tgrelid = 'public.entries'::regclass and tgname = 'entries_save_revision'
  ) then
    raise exception 'Legacy revision writer still installed';
  end if;

  insert into public.entries (id, slug, title, content_markdown)
    values (test_id, test_id::text, 'Original', 'First draft');
  with tag as (
    insert into public.tags (name) values (tag_name) returning id
  )
  insert into public.entry_tags (entry_id, tag_id) select test_id, id from tag;

  update public.entries set content_markdown = 'Second draft' where id = test_id;
  update public.entries set content_markdown = 'Second draft' where id = test_id;
  update public.entries set deleted_at = now() where id = test_id;
  update public.entries set deleted_at = null where id = test_id;

  select snapshot into strict previous
    from public.entry_revisions where entry_id = test_id;
  if not (previous @> jsonb_build_object(
    'title', 'Original', 'content_markdown', 'First draft', 'tags', jsonb_build_array(tag_name)
  )) then
    raise exception 'The original content or tags were not captured';
  end if;

  update public.entries set content_markdown = previous->>'content_markdown' where id = test_id;
  if (select count(*) from public.entry_revisions where entry_id = test_id) <> 2
     or not exists (select 1 from public.entry_revisions
                    where entry_id = test_id and snapshot->>'content_markdown' = 'Second draft')
     or not exists (select 1 from public.entries
                    where id = test_id and deleted_at is null and content_markdown = 'First draft') then
    raise exception 'Restoring a revision did not preserve the intervening edit';
  end if;
end $$;
rollback;
