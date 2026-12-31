// node test.js [api base] [publishable key]: checks the account server from outside, the way the game talks to it
const base = process.argv[2] || 'http://127.0.0.1:18200', key = process.argv[3], live = !!key; let bad = 0, ipn = 1;
const f = async (fn, a, ip = '10.0.0.1') => { const r = await fetch(`${base}/rpc/${fn}`, { method: 'POST', headers: { 'content-type': 'application/json', ...(live ? { apikey: key } : { 'x-forwarded-for': ip, 'cf-connecting-ip': ip }) }, body: JSON.stringify(a) }); return { s: r.status, ...(await r.json().catch(() => ({}))) }; };
const ok = (c, t, x) => { console.log(c ? 'PASS' : 'FAIL', t, c ? '' : JSON.stringify(x)); if (!c) bad++; };
const u = 'zz' + Math.random().toString(36).slice(2, 8), A = u + 'a', B = u + 'b', C = u + 'c', pw = 'pass-' + Math.random();
let r = await f('dz_signup', { name: 'a b', pass: pw }); ok(r.err === 'name', 'bad name refused', r);
r = await f('dz_signup', { name: A, pass: 'short' }); ok(r.err === 'pass', 'short password refused', r);
const a = await f('dz_signup', { name: A, pass: pw }); ok(a.token?.length === 64 && a.code?.length === 12, 'account made', a);
r = await f('dz_signup', { name: A.toUpperCase(), pass: pw }); ok(r.err === 'taken', 'same name in capitals is taken', r);
const b = await f('dz_signup', { name: B, pass: pw }), c = await f('dz_signup', { name: C, pass: pw }); ok(b.token && c.token, 'two more accounts', [b, c]);
r = await f('dz_login', { name: A, pass: pw + 'x' }); ok(r.err === 'bad', 'wrong password', r);
r = await f('dz_login', { name: u + 'nobody', pass: pw }); ok(r.err === 'bad', 'unknown name gives the same answer', r);
r = await f('dz_login', { name: A, pass: pw }); ok(r.token && r.token !== a.token, 'login on a second phone', r); const a2 = r.token;
r = await f('dz_beat', { token: 'x'.repeat(64), region: 0, room: null }); ok(r.err === 'token', 'false token refused', r);
r = await f('dz_ask', { token: a.token, name: B }); ok(r.ok === 'sent', 'friend request', r);
r = await f('dz_ask', { token: a.token, name: A }); ok(r.err === 'self', 'not to myself', r);
r = await f('dz_ask', { token: a.token, name: u + 'nobody' }); ok(r.err === 'nobody', 'unknown player', r);
let v = await f('dz_beat', { token: b.token, region: 1, room: 'ABC234' }); ok(v.asks?.length === 1 && v.asks[0].name === A && v.friends.length === 0, 'request arrives, not a friend yet', v); const ida = v.asks[0].id;
v = await f('dz_beat', { token: a.token, region: 0, room: null }); ok(v.friends.length === 0 && v.sent[0].name === B, 'room is hidden before the answer', v); const idb = v.sent[0].id;
r = await f('dz_answer', { token: a.token, id: idb, yes: true }); ok(r.ok === false, 'cannot accept my own request', r);
r = await f('dz_answer', { token: c.token, id: ida, yes: true }); ok(r.ok === false, 'a third player cannot accept it', r);
r = await f('dz_answer', { token: b.token, id: ida, yes: true }); ok(r.ok === true, 'accepted', r);
v = await f('dz_beat', { token: a.token, region: 0, room: null }); ok(v.friends[0]?.name === B && v.friends[0].on && v.friends[0].room === 'ABC234' && v.friends[0].region === 1 && !v.friends[0].inv, 'friend online with the room code', v);
await f('dz_invite', { token: b.token, id: ida }); v = await f('dz_beat', { token: a.token, region: 0, room: null }); ok(v.friends[0].inv, 'invitation arrives', v);
r = await f('dz_invite', { token: c.token, id: ida }); ok(r.ok === false, 'no invitation from a stranger', r);
await f('dz_ask', { token: c.token, name: A }); await f('dz_answer', { token: a.token, id: (await f('dz_beat', { token: a.token, region: 0, room: null })).asks[0].id, yes: false }); await f('dz_ask', { token: c.token, name: A });
v = await f('dz_beat', { token: a.token, region: 0, room: null }); ok(v.asks.length === 0, 'a refused player cannot ask again and again', v);
r = await f('dz_ask', { token: a.token, name: C }); ok(r.ok === 'friends', 'but I can still change my mind', r);
r = await f('dz_drop', { token: a.token, id: idb }); v = await f('dz_beat', { token: b.token, region: 0, room: null }); ok(r.ok && v.friends.length === 0, 'friend removed on both sides', v);
const sv = (n) => ({ coins: n, xp: 5, own: { nour: {} }, km: 3.5, name: 'لاعب' });
r = await f('dz_put', { token: a.token, data: sv(8000), rev: 0 }); ok(r.rev === 1 && r.coins === 8000, 'first save', r);
r = await f('dz_put', { token: a.token, data: sv(9000), rev: 1 }); ok(r.rev === 2, 'next save', r);
r = await f('dz_put', { token: a2, data: sv(100), rev: 1 }); ok(r.err === 'old' && r.coins === 9000, 'an older phone does not overwrite', r);
r = await f('dz_put', { token: a.token, data: sv(99999999), rev: 2 }); ok(r.coins < 62000, 'forged coins are cut', r);
r = await f('dz_put', { token: a.token, data: { coins: 'x' }, rev: 3 }); ok(r.err === 'data', 'broken save refused', r);
r = await f('dz_get', { token: a2 }); ok(r.rev === 3 && r.data.name === 'لاعب', 'second phone reads it', r);
r = await f('dz_get', { token: b.token }); ok(r.rev === 0 && r.data === null, 'others do not', r);
r = await f('dz_reset', { name: A, code: 'AAAAAAAAAAAA', pass: pw + '2' }); ok(r.err === 'code', 'wrong recovery code', r);
r = await f('dz_reset', { name: A, code: a.code.toLowerCase(), pass: pw + '2' }); ok(r.token && r.code !== a.code, 'new password with the recovery code', r); const a3 = r.token;
r = await f('dz_get', { token: a2 }); ok(r.err === 'token', 'old phones are signed out', r);
for (const t of ['players', 'sessions', 'saves', 'friends']) { const q = await fetch(`${base}/${t}`, { headers: { ...(live ? { apikey: key } : {}), 'accept-profile': 'dz' } }); ok(q.status >= 400, `table ${t} is closed`, q.status); }
r = await f('who', { t: a3 }); ok(r.s >= 400, 'inner functions are closed', r);
if (!live) { let n = 0; for (let i = 0; i < 12; i++) if ((await f('dz_login', { name: B, pass: 'guess' + i }, '10.9.9.9')).err === 'slow') n++; ok(n === 4, 'password guessing is stopped', n); r = await f('dz_login', { name: B, pass: pw }); ok(r.token, 'the owner still gets in', r); }
r = await f('dz_out', { token: c.token }); r = await f('dz_get', { token: c.token }); ok(r.err === 'token', 'signed out', r);
const c2 = await f('dz_login', { name: C, pass: pw }); r = await f('dz_delete', { token: c2.token, pass: 'no' }); ok(r.err === 'bad', 'deleting needs the password', r);
for (const [t, p] of [[a3, pw + '2'], [b.token, pw], [c2.token, pw]]) { r = await f('dz_delete', { token: t, pass: p }); ok(r.ok === true, 'account deleted', r); }
r = await f('dz_login', { name: C, pass: pw }); ok(r.err === 'bad', 'nothing left of it', r);
console.log(bad ? bad + ' FAILED' : 'all good'); process.exit(bad ? 1 : 0);
