-- Busca por cursor (server_at, kind, key): registros com o mesmo carimbo
-- na virada da página não se perdem mais.
drop function public.pull_records(text, timestamptz);

create function public.pull_records(
  p_app text,
  p_since timestamptz,
  p_kind text default '',
  p_key text default ''
)
returns setof public.user_records
language sql
stable
security invoker
set search_path = ''
as $$
  select * from public.user_records
  where user_id = (select auth.uid())
    and app = p_app
    and (server_at, kind collate "C", key collate "C")
        > (p_since, p_kind collate "C", p_key collate "C")
  order by server_at, kind collate "C", key collate "C"
  limit 1000;
$$;

revoke execute on function public.pull_records(text, timestamptz, text, text) from anon, public;
grant execute on function public.pull_records(text, timestamptz, text, text) to authenticated;
