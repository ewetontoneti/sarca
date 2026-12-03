-- Nuvem do Sarça: um registro por linha do aparelho, identificado pela chave
-- natural (ex.: "43:3:16" para um destaque). Quem grava por último (maior
-- updated_at, relógio do aparelho) vence. server_at é o carimbo do servidor,
-- usado para cada aparelho buscar o que mudou.
create table public.user_records (
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  app text not null,
  kind text not null,
  key text not null,
  data jsonb not null,
  updated_at bigint not null,
  deleted_at bigint,
  server_at timestamptz not null default clock_timestamp(),
  primary key (user_id, app, kind, key),
  -- Lista fechada: o diário de oração nunca entra.
  constraint user_records_kind_check check (kind in (
    'highlight', 'note', 'favorite', 'chapter_read', 'activity_day',
    'achievement', 'devotional_read', 'plan_enrollment', 'plan_day', 'consent'
  ))
);

create index user_records_pull on public.user_records (user_id, app, server_at);

alter table public.user_records enable row level security;

create policy user_records_select on public.user_records
  for select to authenticated using (user_id = (select auth.uid()));
create policy user_records_insert on public.user_records
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy user_records_update on public.user_records
  for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy user_records_delete on public.user_records
  for delete to authenticated using (user_id = (select auth.uid()));

revoke all on public.user_records from anon, public;
grant select, insert, update, delete on public.user_records to authenticated;

-- Envia vários registros de uma vez. Só troca o que está na nuvem se o
-- updated_at recebido for maior; no empate, nada muda (nem o server_at).
create function public.push_records(records jsonb)
returns integer
language plpgsql
security invoker
set search_path = ''
as $$
declare
  n integer;
begin
  insert into public.user_records as r
    (user_id, app, kind, key, data, updated_at, deleted_at, server_at)
  select (select auth.uid()), x.app, x.kind, x.key, x.data, x.updated_at,
         x.deleted_at, clock_timestamp()
  from jsonb_to_recordset(records)
    as x(app text, kind text, key text, data jsonb, updated_at bigint, deleted_at bigint)
  on conflict (user_id, app, kind, key) do update
    set data = excluded.data,
        updated_at = excluded.updated_at,
        deleted_at = excluded.deleted_at,
        server_at = clock_timestamp()
    where excluded.updated_at > r.updated_at;
  get diagnostics n = row_count;
  return n;
end;
$$;

-- O que mudou na nuvem depois de p_since (até 1000 por vez).
create function public.pull_records(p_app text, p_since timestamptz)
returns setof public.user_records
language sql
stable
security invoker
set search_path = ''
as $$
  select * from public.user_records
  where user_id = (select auth.uid()) and app = p_app and server_at > p_since
  order by server_at
  limit 1000;
$$;

revoke execute on function public.push_records(jsonb) from anon, public;
revoke execute on function public.pull_records(text, timestamptz) from anon, public;
grant execute on function public.push_records(jsonb) to authenticated;
grant execute on function public.pull_records(text, timestamptz) to authenticated;
