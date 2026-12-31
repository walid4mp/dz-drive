// Player accounts: passes the game's calls to the database functions of schema.sql. All rules are there; here only the list of calls and size limits.
import fs from 'node:fs'; import pg from 'pg';
const T = 'text', FN = { dz_signup: { name: T, pass: T }, dz_login: { name: T, pass: T }, dz_reset: { name: T, code: T, pass: T }, dz_out: { token: T }, dz_delete: { token: T, pass: T }, dz_beat: { token: T, region: 'int', room: T }, dz_ask: { token: T, name: T }, dz_answer: { token: T, id: 'uuid', yes: 'boolean' }, dz_drop: { token: T, id: 'uuid' }, dz_invite: { token: T, id: 'uuid' }, dz_get: { token: T }, dz_put: { token: T, data: 'jsonb', rev: 'int' } };
const MAX = 250_000, PER_MIN = 240;
export function accounts(ipOf) {
  const url = process.env.DATABASE_URL; let state = url ? 'starting' : 'off', pool, busy = null; const hits = new Map(); setInterval(() => hits.clear(), 60000).unref();
  const ready = async () => { // the first start creates the tables; later starts find them
    if (state === 'on') return; if (busy) return busy;
    busy = (async () => {
      pool ??= new pg.Pool({ connectionString: url, max: 5, idleTimeoutMillis: 30000, connectionTimeoutMillis: 15000, statement_timeout: 10000 }).on('error', e => console.error('db', e.message));
      const c = await pool.connect(); try {
        await c.query('begin'); await c.query('select pg_advisory_xact_lock(815001)');
        if (!(await c.query("select 1 from pg_namespace where nspname = 'dz'")).rowCount) { await c.query(fs.readFileSync(new URL('./schema.sql', import.meta.url), 'utf8')); console.log('tables created'); }
        await c.query('commit'); state = 'on';
      } catch (e) { await c.query('rollback').catch(() => {}); throw e; } finally { c.release(); }
    })().finally(() => { busy = null; }); return busy; };
  if (url) ready().catch(e => { state = 'error'; console.error('db', e.message); });
  const out = (s, n, o) => { s.writeHead(n, { 'content-type': 'application/json' }); s.end(JSON.stringify(o)); };
  const serve = (q, s) => {
    const fn = q.url.slice(5), sig = Object.hasOwn(FN, fn) ? FN[fn] : null, ip = ipOf(q); if (!url || !sig || q.method !== 'POST') { q.resume(); return out(s, 404, {}); }
    const n = (hits.get(ip) || 0) + 1; hits.set(ip, n); if (n > PER_MIN) { q.resume(); return out(s, 200, { err: 'slow' }); }
    const b = []; let len = 0; q.on('error', () => {}); q.on('data', d => { len += d.length; if (len <= MAX) b.push(d); });
    q.on('end', async () => {
      if (len > MAX) return out(s, 413, { err: 'data' });
      let a; try { a = JSON.parse(Buffer.concat(b)); } catch { a = null; } if (!a || typeof a !== 'object' || Array.isArray(a)) return out(s, 400, {});
      const k = Object.keys(sig), val = k.map(x => a[x] === undefined || a[x] === null ? null : sig[x] === 'jsonb' ? JSON.stringify(a[x]) : String(a[x]));
      let c; try {
        await ready(); c = await pool.connect(); await c.query('begin'); await c.query("select set_config('request.headers', $1, true)", [JSON.stringify({ 'cf-connecting-ip': ip })]);
        const r = await c.query(`select public.${fn}(${k.map((x, i) => `${x} => $${i + 1}::${sig[x]}`).join(', ')}) r`, val); await c.query('commit'); out(s, 200, r.rows[0].r);
      } catch (e) { if (c) await c.query('rollback').catch(() => {}); const mine = /^22|^23/.test(e.code || ''); if (!mine) console.error(fn, e.code || '', e.message); out(s, mine ? 400 : 503, {}); } finally { c?.release(); }
    });
  };
  const sql = async (q, v) => { await ready(); return pool.query(q, v); }; // for phone.js: numbers, waiting messages, groups
  return { serve, sql, state: () => state };
}
