-- Teste da nuvem do Sarça: cada pessoa só vê e mexe nos próprios registros.
-- Roda numa transação desfeita no fim (nada fica gravado). Cada conferência
-- que falha interrompe com "FALHOU: ...".
begin;

insert into auth.users (id, instance_id, aud, role, email, created_at, updated_at)
values
  ('00000000-0000-4000-8000-00000000000a', '00000000-0000-0000-0000-000000000000',
   'authenticated', 'authenticated', 'teste-a@sarca.invalid', now(), now()),
  ('00000000-0000-4000-8000-00000000000b', '00000000-0000-0000-0000-000000000000',
   'authenticated', 'authenticated', 'teste-b@sarca.invalid', now(), now());

-- Pessoa A grava um destaque.
set local role authenticated;
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-4000-8000-00000000000a","role":"authenticated"}', true);

do $$
declare n int;
begin
  n := public.push_records('[{"app":"biblia","kind":"highlight","key":"43:3:16",
    "data":{"color":"yellow"},"updated_at":1000,"deleted_at":null}]'::jsonb);
  if n <> 1 then raise exception 'FALHOU: push de A gravou %', n; end if;

  -- updated_at menor não troca
  n := public.push_records('[{"app":"biblia","kind":"highlight","key":"43:3:16",
    "data":{"color":"green"},"updated_at":500,"deleted_at":null}]'::jsonb);
  if n <> 0 then raise exception 'FALHOU: updated_at menor gravou'; end if;
  if (select data->>'color' from public.user_records where key = '43:3:16') <> 'yellow' then
    raise exception 'FALHOU: updated_at menor trocou a cor';
  end if;

  -- updated_at maior troca
  n := public.push_records('[{"app":"biblia","kind":"highlight","key":"43:3:16",
    "data":{"color":"blue"},"updated_at":2000,"deleted_at":null}]'::jsonb);
  if n <> 1 then raise exception 'FALHOU: updated_at maior não gravou'; end if;
  if (select data->>'color' from public.user_records where key = '43:3:16') <> 'blue' then
    raise exception 'FALHOU: updated_at maior não trocou a cor';
  end if;
end $$;

-- Empate não mexe no server_at (o carimbo é guardado e comparado depois).
create temp table carimbo on commit drop as
  select server_at from public.user_records where key = '43:3:16';
do $$
declare n int;
begin
  n := public.push_records('[{"app":"biblia","kind":"highlight","key":"43:3:16",
    "data":{"color":"red"},"updated_at":2000,"deleted_at":null}]'::jsonb);
  if n <> 0 then raise exception 'FALHOU: empate gravou'; end if;
  if (select server_at from public.user_records where key = '43:3:16')
     <> (select server_at from carimbo) then
    raise exception 'FALHOU: empate mudou o server_at';
  end if;
  if (select count(*) from public.pull_records('biblia', '-infinity')) <> 1 then
    raise exception 'FALHOU: A não puxa o próprio registro';
  end if;
end $$;

-- Busca por cursor: registros com o mesmo carimbo não se perdem na virada.
do $$
declare stamp timestamptz := '2100-01-01 00:00:00+00'; -- depois de tudo o mais
begin
  perform public.push_records('[
    {"app":"biblia","kind":"favorite","key":"1:1:1","data":{},"updated_at":1,"deleted_at":null},
    {"app":"biblia","kind":"favorite","key":"1:1:2","data":{},"updated_at":1,"deleted_at":null},
    {"app":"biblia","kind":"favorite","key":"1:1:3","data":{},"updated_at":1,"deleted_at":null}]'::jsonb);
  update public.user_records set server_at = stamp where kind = 'favorite';
  if (select count(*) from public.pull_records('biblia', stamp, 'favorite', '1:1:1')) <> 2 then
    raise exception 'FALHOU: cursor no mesmo carimbo não trouxe os 2 seguintes';
  end if;
  if (select count(*) from public.pull_records('biblia', stamp - interval '1 microsecond')) <> 3 then
    raise exception 'FALHOU: cursor antes do carimbo não trouxe os 3';
  end if;
  delete from public.user_records where kind = 'favorite';
end $$;

-- O diário de oração nunca entra.
do $$
begin
  begin
    perform public.push_records('[{"app":"biblia","kind":"prayer","key":"x",
      "data":{},"updated_at":1,"deleted_at":null}]'::jsonb);
    raise exception 'FALHOU: kind prayer foi aceito';
  exception when check_violation then null;
  end;
end $$;

-- Pessoa B não vê nem mexe no de A.
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-4000-8000-00000000000b","role":"authenticated"}', true);
do $$
declare n int;
begin
  if (select count(*) from public.user_records) <> 0 then
    raise exception 'FALHOU: B vê registros de A';
  end if;
  if (select count(*) from public.pull_records('biblia', '-infinity')) <> 0 then
    raise exception 'FALHOU: B puxa registros de A';
  end if;
  update public.user_records set data = '{}'::jsonb where key = '43:3:16';
  get diagnostics n = row_count;
  if n <> 0 then raise exception 'FALHOU: B alterou registro de A'; end if;
  delete from public.user_records where key = '43:3:16';
  get diagnostics n = row_count;
  if n <> 0 then raise exception 'FALHOU: B apagou registro de A'; end if;
  -- O mesmo versículo para B é outro registro (não briga com o de A).
  n := public.push_records('[{"app":"biblia","kind":"highlight","key":"43:3:16",
    "data":{"color":"green"},"updated_at":1,"deleted_at":null}]'::jsonb);
  if n <> 1 then raise exception 'FALHOU: B não gravou o próprio destaque'; end if;
end $$;

-- Sem login (anon) não lê nada.
reset role;
set local role anon;
select set_config('request.jwt.claims', '{"role":"anon"}', true);
do $$
begin
  begin
    if (select count(*) from public.user_records) <> 0 then
      raise exception 'FALHOU: anon lê registros';
    end if;
  exception when insufficient_privilege then null;
  end;
  begin
    perform public.push_records('[{"app":"biblia","kind":"highlight","key":"1:1:1",
      "data":{},"updated_at":1,"deleted_at":null}]'::jsonb);
    raise exception 'FALHOU: anon gravou';
  exception when insufficient_privilege or not_null_violation or raise_exception then
    if sqlerrm like 'FALHOU%' then raise; end if;
  end;
  begin
    perform public.pull_records('biblia', '-infinity');
    raise exception 'FALHOU: anon puxou';
  exception when insufficient_privilege or raise_exception then
    if sqlerrm like 'FALHOU%' then raise; end if;
  end;
end $$;

-- Apagar a conta apaga os registros (cascata).
reset role;
delete from auth.users where id = '00000000-0000-4000-8000-00000000000a';
do $$
begin
  if exists (select 1 from public.user_records
             where user_id = '00000000-0000-4000-8000-00000000000a') then
    raise exception 'FALHOU: registros ficaram depois de apagar a conta';
  end if;
end $$;

select 'TODAS AS CONFERÊNCIAS PASSARAM' as resultado;
rollback;
