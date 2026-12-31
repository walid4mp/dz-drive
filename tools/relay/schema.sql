-- DZ DRIVE accounts: players, friends, cloud save. Everything lives in the schema "dz", which the API does not expose;
-- the game may only call the public functions dz_* below. No e-mail or phone number is asked or stored.
create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;
create schema dz;
revoke all on schema dz from public;

create table dz.players(
  id uuid primary key default gen_random_uuid(), nick text not null, key text not null unique,
  ph text not null, rc text not null, made timestamptz not null default now(), seen timestamptz not null default now(),
  room text, region int not null default 0);
create table dz.sessions(th bytea primary key, pid uuid not null references dz.players on delete cascade, used timestamptz not null default now());
create index on dz.sessions(pid);
create table dz.friends( -- a asked b; state 0 waiting, 1 friends, 2 refused (a still sees "waiting")
  a uuid not null references dz.players on delete cascade, b uuid not null references dz.players on delete cascade,
  state int not null default 0, made timestamptz not null default now(), inv_a timestamptz, inv_b timestamptz,
  primary key(a,b), check(a <> b));
create index on dz.friends(b);
create table dz.saves(pid uuid primary key references dz.players on delete cascade, data jsonb not null, rev int not null default 1, at timestamptz not null default now());
create table dz.tries(k text not null, at timestamptz not null default now());
create index on dz.tries(k, at);
-- phones: only the game server reads these (phone.js). num is an invented number of the game, never a real one
create table dz.phones(num int primary key, pid uuid not null unique references dz.players on delete cascade, made timestamptz not null default now());
create table dz.mail(id bigint generated always as identity primary key, num int not null, data jsonb not null, at timestamptz not null default now()); create index on dz.mail(num, id);
create table dz.groups(id text primary key, data jsonb not null);
create table dz.reports(id bigint generated always as identity primary key, who int not null, num int not null, why text, note text, at timestamptz not null default now());
alter table dz.phones enable row level security; alter table dz.mail enable row level security; alter table dz.groups enable row level security; alter table dz.reports enable row level security;
alter table dz.players enable row level security; alter table dz.sessions enable row level security; alter table dz.friends enable row level security;
alter table dz.saves enable row level security; alter table dz.tries enable row level security;

-- helpers ---------------------------------------------------------------------------------------------------------
create function dz.ip() returns text language sql stable set search_path = '' as $$
  select coalesce(h->>'cf-connecting-ip', split_part(h->>'x-forwarded-for', ',', 1), '-') from (select nullif(current_setting('request.headers', true), '')::json h) q $$;
create function dz.slow(what text, most int, span interval) returns boolean language plpgsql set search_path = '' as $$ -- true: too many
declare n int; begin
  perform pg_advisory_xact_lock(hashtext(what));
  select count(*) into n from dz.tries where k = what and at > now() - span;
  if n >= most then return true; end if;
  insert into dz.tries(k) values (what);
  if random() < 0.02 then delete from dz.tries where at < now() - interval '1 day'; end if;
  return false; end $$;
create function dz.clean(n text) returns text language sql immutable set search_path = '' as $$ select lower(normalize(btrim(n), NFKC)) $$;
create function dz.badpass(p text) returns boolean language sql immutable set search_path = '' as $$ select p is null or length(p) < 8 or octet_length(p) > 72 $$;
create function dz.newcode() returns text language sql volatile set search_path = '' as $$ -- 12 signs without 0 O 1 I
  select string_agg(substr('ABCDEFGHJKLMNPQRSTUVWXYZ23456789', get_byte(b, i) % 32 + 1, 1), '' order by i) from (select extensions.gen_random_bytes(12) b) q, generate_series(0, 11) i $$;
create function dz.open(p uuid) returns text language plpgsql set search_path = '' as $$ -- a new session; only its hash is kept
declare t text := encode(extensions.gen_random_bytes(32), 'hex'); begin
  insert into dz.sessions(th, pid) values (extensions.digest(t, 'sha256'), p);
  delete from dz.sessions where pid = p and th not in (select th from dz.sessions where pid = p order by used desc, th limit 5);
  return t; end $$;
create function dz.who(t text) returns uuid language plpgsql set search_path = '' as $$
declare p uuid; begin
  select pid into p from dz.sessions where th = extensions.digest(coalesce(t, ''), 'sha256') and used > now() - interval '180 days';
  if p is not null then update dz.sessions set used = now() where th = extensions.digest(t, 'sha256') and used < now() - interval '1 day'; end if;
  return p; end $$;

-- account ---------------------------------------------------------------------------------------------------------
create function public.dz_signup(name text, pass text) returns json language plpgsql security definer set search_path = '' as $$
declare n text := normalize(btrim(name), NFKC); c text; p uuid; begin
  if n is null or n !~ '^[A-Za-z0-9_\u0621-\u064A]{3,16}$' then return json_build_object('err', 'name'); end if;
  if dz.badpass(pass) then return json_build_object('err', 'pass'); end if;
  if dz.slow('up:' || dz.ip(), 10, interval '1 day') then return json_build_object('err', 'slow'); end if;
  c := dz.newcode();
  insert into dz.players(nick, key, ph, rc) values (n, dz.clean(n), extensions.crypt(pass, extensions.gen_salt('bf', 10)), encode(extensions.digest(c, 'sha256'), 'hex')) on conflict (key) do nothing returning id into p;
  if p is null then return json_build_object('err', 'taken'); end if;
  return json_build_object('token', dz.open(p), 'name', n, 'code', c); end $$;

create function public.dz_login(name text, pass text) returns json language plpgsql security definer set search_path = '' as $$
declare r dz.players; begin
  if dz.slow('in:' || dz.ip(), 40, interval '10 minutes') or dz.slow('in:' || dz.clean(left(name, 40)) || ':' || dz.ip(), 8, interval '10 minutes') or dz.slow('in:' || dz.clean(left(name, 40)), 100, interval '1 hour')
    then return json_build_object('err', 'slow'); end if;
  select * into r from dz.players where key = dz.clean(name);
  if extensions.crypt(coalesce(left(pass, 200), ''), coalesce(r.ph, '$2a$10$abcdefghijklmnopqrstuuJ0Q0Q0Q0Q0Q0Q0Q0Q0Q0Q0Q0Q0Q0Q0')) is distinct from r.ph then return json_build_object('err', 'bad'); end if;
  return json_build_object('token', dz.open(r.id), 'name', r.nick); end $$;

create function public.dz_reset(name text, code text, pass text) returns json language plpgsql security definer set search_path = '' as $$
declare r dz.players; c text := dz.newcode(); begin
  if dz.badpass(pass) then return json_build_object('err', 'pass'); end if;
  if dz.slow('re:' || dz.ip(), 10, interval '1 hour') then return json_build_object('err', 'slow'); end if;
  select * into r from dz.players where key = dz.clean(name) for update;
  if r.id is null or r.rc <> encode(extensions.digest(upper(regexp_replace(coalesce(dz_reset.code, ''), '[^A-Za-z0-9]', '', 'g')), 'sha256'), 'hex') then return json_build_object('err', 'code'); end if;
  update dz.players q set ph = extensions.crypt(dz_reset.pass, extensions.gen_salt('bf', 10)), rc = encode(extensions.digest(c, 'sha256'), 'hex') where q.id = r.id;
  delete from dz.sessions where pid = r.id;
  return json_build_object('token', dz.open(r.id), 'name', r.nick, 'code', c); end $$;

create function public.dz_out(token text) returns json language plpgsql security definer set search_path = '' as $$
begin update dz.players set room = null, seen = now() - interval '1 hour' where id = dz.who(token); delete from dz.sessions where th = extensions.digest(token, 'sha256'); return json_build_object('ok', true); end $$;

create function public.dz_delete(token text, pass text) returns json language plpgsql security definer set search_path = '' as $$
declare p uuid := dz.who(token); begin
  if p is null then return json_build_object('err', 'token'); end if;
  if dz.slow('del:' || p, 8, interval '10 minutes') then return json_build_object('err', 'slow'); end if;
  delete from dz.players q where q.id = p and q.ph = extensions.crypt(left(dz_delete.pass, 200), q.ph);
  return case when found then json_build_object('ok', true) else json_build_object('err', 'bad') end; end $$;

-- friends ---------------------------------------------------------------------------------------------------------
-- called every half minute: tells where I am, returns my friends, who asked me, and fresh invitations
create function public.dz_beat(token text, region int, room text) returns json language plpgsql security definer set search_path = '' as $$
declare p uuid := dz.who(token); me dz.players; begin
  if p is null then return json_build_object('err', 'token'); end if;
  update dz.players q set seen = now(), region = least(greatest(coalesce(dz_beat.region, 0), 0), 99), room = case when dz_beat.room ~ '^[A-Z0-9]{6}$' then dz_beat.room end where q.id = p returning * into me;
  return json_build_object('name', me.nick,
    'friends', coalesce((select json_agg(json_build_object('id', o.id, 'name', o.nick, 'on', o.seen > now() - interval '80 seconds', 'region', o.region, 'ago', extract(epoch from now() - o.seen)::int,
        'room', case when o.seen > now() - interval '80 seconds' then o.room end, 'inv', coalesce(case when f.a = o.id then f.inv_a else f.inv_b end > now() - interval '5 minutes', false)) order by o.seen desc)
      from dz.friends f join dz.players o on o.id = case when f.a = p then f.b else f.a end where p in (f.a, f.b) and f.state = 1), '[]'),
    'asks', coalesce((select json_agg(json_build_object('id', o.id, 'name', o.nick) order by f.made) from dz.friends f join dz.players o on o.id = f.a where f.b = p and f.state = 0), '[]'),
    'sent', coalesce((select json_agg(json_build_object('id', o.id, 'name', o.nick) order by f.made) from dz.friends f join dz.players o on o.id = f.b where f.a = p and f.state in (0, 2)), '[]')); end $$;

create function public.dz_ask(token text, name text) returns json language plpgsql security definer set search_path = '' as $$
declare p uuid := dz.who(token); o uuid; n int; begin
  if p is null then return json_build_object('err', 'token'); end if;
  if dz.slow('ask:' || p, 30, interval '1 hour') then return json_build_object('err', 'slow'); end if;
  select id into o from dz.players where key = dz.clean(dz_ask.name);
  if o is null then return json_build_object('err', 'nobody'); end if;
  if o = p then return json_build_object('err', 'self'); end if;
  perform pg_advisory_xact_lock(hashtext(least(p, o)::text || greatest(p, o)::text));
  if exists (select 1 from dz.friends where state = 1 and ((a = p and b = o) or (a = o and b = p))) then return json_build_object('err', 'already'); end if;
  select count(*) into n from dz.friends where p in (a, b) and state <> 2; if n >= 100 then return json_build_object('err', 'many'); end if;
  update dz.friends set state = 1 where a = o and b = p; -- they had asked me: that is a yes
  if found then delete from dz.friends where a = p and b = o; return json_build_object('ok', 'friends'); end if;
  insert into dz.friends(a, b) values (p, o) on conflict do nothing;
  return json_build_object('ok', 'sent'); end $$;

create function public.dz_answer(token text, id uuid, yes boolean) returns json language plpgsql security definer set search_path = '' as $$
declare p uuid := dz.who(token); begin
  if p is null then return json_build_object('err', 'token'); end if;
  update dz.friends set state = case when yes then 1 else 2 end where a = dz_answer.id and b = p and state = 0;
  return json_build_object('ok', found); end $$;

create function public.dz_drop(token text, id uuid) returns json language plpgsql security definer set search_path = '' as $$ -- ends a friendship or takes back my request
declare p uuid := dz.who(token); begin
  if p is null then return json_build_object('err', 'token'); end if;
  delete from dz.friends where (state = 1 and ((a = p and b = dz_drop.id) or (b = p and a = dz_drop.id))) or (state = 0 and a = p and b = dz_drop.id);
  return json_build_object('ok', found); end $$;

create function public.dz_invite(token text, id uuid) returns json language plpgsql security definer set search_path = '' as $$
declare p uuid := dz.who(token); begin
  if p is null then return json_build_object('err', 'token'); end if;
  if dz.slow('inv:' || p, 60, interval '1 hour') then return json_build_object('err', 'slow'); end if;
  update dz.friends set inv_a = case when a = p then now() else inv_a end, inv_b = case when b = p then now() else inv_b end where state = 1 and ((a = p and b = dz_invite.id) or (b = p and a = dz_invite.id));
  return json_build_object('ok', found); end $$;

-- cloud save ------------------------------------------------------------------------------------------------------
create function public.dz_get(token text) returns json language plpgsql security definer set search_path = '' as $$
declare p uuid := dz.who(token); s dz.saves; begin
  if p is null then return json_build_object('err', 'token'); end if;
  select * into s from dz.saves where pid = p;
  return json_build_object('rev', coalesce(s.rev, 0), 'at', extract(epoch from s.at)::bigint, 'data', s.data); end $$;

-- rev is the number this phone last saw; another one means that a different phone saved since, and nothing is overwritten.
-- Coins may only grow as fast as play allows; more than that is cut in the stored copy.
create function public.dz_put(token text, data jsonb, rev int) returns json language plpgsql security definer set search_path = '' as $$
declare p uuid := dz.who(token); s dz.saves; c numeric; m numeric; begin
  if p is null then return json_build_object('err', 'token'); end if;
  if jsonb_typeof(data) is distinct from 'object' or jsonb_typeof(data->'coins') is distinct from 'number' or jsonb_typeof(data->'xp') is distinct from 'number' or jsonb_typeof(data->'own') is distinct from 'object' or pg_column_size(data) > 200000 then return json_build_object('err', 'data'); end if;
  if dz.slow('put:' || p, 90, interval '1 hour') then return json_build_object('err', 'slow'); end if;
  perform pg_advisory_xact_lock(hashtext('save' || p));
  select * into s from dz.saves where pid = p;
  if coalesce(s.rev, 0) <> coalesce(dz_put.rev, 0) then return json_build_object('err', 'old', 'rev', s.rev, 'at', extract(epoch from s.at)::bigint, 'coins', s.data->'coins', 'km', s.data->'km'); end if;
  m := case when s.pid is null then 1000000 else (s.data->>'coins')::numeric + 50000 + 3000 * extract(epoch from now() - s.at) / 60 end;
  c := floor(least(greatest((data->>'coins')::numeric, 0), m));
  insert into dz.saves(pid, data) values (p, jsonb_set(data, '{coins}', to_jsonb(c))) on conflict (pid) do update set data = excluded.data, rev = dz.saves.rev + 1, at = now();
  return json_build_object('rev', coalesce(s.rev, 0) + 1, 'coins', c); end $$;

-- only these functions, only for the game's public key ------------------------------------------------------------
revoke all on all functions in schema dz from public;
do $$ declare f regprocedure; begin
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'dz\_%' loop
    execute format('revoke all on function %s from public', f);
    if exists (select 1 from pg_roles where rolname = 'authenticated') then execute format('revoke all on function %s from authenticated', f); end if;
    if exists (select 1 from pg_roles where rolname = 'anon') then execute format('grant execute on function %s to anon', f); end if; -- Supabase; elsewhere only the game server connects
  end loop; end $$;
