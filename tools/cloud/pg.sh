#!/bin/bash
# pg.sh start|stop : an empty Postgres on this machine for the server's own database access, port 18201
D=/tmp/dzpg2; B=/usr/lib/postgresql/16/bin; run() { su postgres -s /bin/bash -c "$1"; }
if [ "$1" = stop ]; then run "$B/pg_ctl -D $D/db -m fast stop" >/dev/null; exit; fi
rm -rf /tmp/dzpg2; mkdir -p $D; chown postgres $D
run "$B/initdb -D $D/db -A trust >/dev/null && $B/pg_ctl -w -D $D/db -o '-p 18201 -k $D -c listen_addresses=127.0.0.1 -c fsync=off' -l $D/log start >/dev/null"; echo ready
