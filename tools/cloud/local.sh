#!/bin/bash
# local.sh start|stop : the same database and API as Supabase (Postgres + PostgREST) on this machine, port 18200
D=/tmp/dzpg; B=/usr/lib/postgresql/16/bin; H=$(dirname "$(readlink -f "$0")")
run() { su postgres -s /bin/bash -c "$1"; }
if [ "$1" = stop ]; then [ -f $D/rest.pid ] && kill "$(cat $D/rest.pid)"; run "$B/pg_ctl -D $D/db -m fast stop" >/dev/null; exit; fi
rm -rf /tmp/dzpg; mkdir -p $D; chown postgres $D
run "$B/initdb -D $D/db -A trust >/dev/null && $B/pg_ctl -w -D $D/db -o '-p 18201 -k $D -c listen_addresses=127.0.0.1 -c fsync=off' -l $D/log start >/dev/null"
Q="psql -q -v ON_ERROR_STOP=1 -h 127.0.0.1 -p 18201 -U postgres"
$Q -c "create role anon nologin; create role authenticated nologin; create role authenticator login noinherit; grant anon to authenticator" && $Q -1 -f "$H/../relay/schema.sql" || exit 1
printf 'db-uri = "postgres://authenticator@127.0.0.1:18201/postgres"\ndb-schemas = "public"\ndb-anon-role = "anon"\nserver-host = "127.0.0.1"\nserver-port = 18200\n' > $D/rest.conf
${PGRST:-/tmp/prest/postgrest} $D/rest.conf > $D/rest.log 2>&1 & echo $! > $D/rest.pid; sleep 1.5; echo ready
