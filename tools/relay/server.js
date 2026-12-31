// DZ DRIVE room relay: players who know the room code exchange game packets through this server.
// It keeps nothing on disk and never looks inside a packet; accounts (accounts.js) are offered only when DATABASE_URL is set. The sender's number is written here, so it cannot be forged.
import http from 'node:http'; import crypto from 'node:crypto'; import { WebSocketServer } from 'ws'; import { accounts } from './accounts.js'; import { phones } from './phone.js';
const PORT = +process.env.PORT || 10000, VER = +process.env.GAME_VER || 11, OLD = +process.env.GAME_MIN || 10, MAXP = 8, MAXR = +process.env.MAX_ROOMS || 40;
const PER_IP = +process.env.PER_IP || 24, MSGS = 400, BYTES = 160_000; // per player and second
const ABC = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789'; const rooms = new Map(), ips = new Map(), bad = new Map();
const ipOf = r => r.headers['cf-connecting-ip'] || r.socket.remoteAddress || '?';
const code = () => { let c; do c = Array.from(crypto.randomBytes(6), b => ABC[b % ABC.length]).join(''); while (rooms.has(c)); return c; };
const acc = accounts(ipOf), tel = phones({ ipOf, acc, secret: process.env.PHONE_SECRET });
const srv = http.createServer((q, s) => { if (q.url.startsWith('/rpc/')) return acc.serve(q, s); if (q.url === '/phone/ticket') return tel.http(q, s); const ok = q.url === '/' || q.url === '/health'; s.writeHead(ok ? 200 : 404, { 'content-type': 'application/json' }); s.end(ok ? JSON.stringify({ ok: true, game: 'DZ DRIVE', ver: VER, rooms: rooms.size, accounts: acc.state(), phone: tel.state(), phones: tel.count(), calls: tel.calls() }) : '{}'); });
const wss = new WebSocketServer({ noServer: true, maxPayload: 65536, perMessageDeflate: false });
srv.on('upgrade', (q, k, h) => { k.on('error', () => {}); const p = q.url.split('?')[0]; if (p === '/phone') tel.upgrade(q, k, h); else if (p === '/room') wss.handleUpgrade(q, k, h, w => wss.emit('connection', w, q)); else k.end('HTTP/1.1 404 Not Found\r\nConnection: close\r\nContent-Length: 0\r\n\r\n'); });
const say = (w, o) => w.readyState === 1 && w.send(JSON.stringify(o));
const no = (w, m) => { say(w, { t: 'err', m }); w.close(4000, m); };
wss.on('connection', (w, q) => {
  w.on('error', () => {}); const ip = ipOf(q), n = (ips.get(ip) || 0) + 1; ips.set(ip, n);
  w.on('close', () => { const k = ips.get(ip) - 1; k > 0 ? ips.set(ip, k) : ips.delete(ip); });
  if (n > PER_IP) return no(w, 'busy');
  const u = new URL(q.url, 'http://x').searchParams; const v = +u.get('v'); if (!(v >= OLD && v <= VER)) return no(w, 'version');
  let r; const c = (u.get('code') || '').toUpperCase();
  if (c) {
    if ((bad.get(ip) || 0) > 12) return no(w, 'slow'); // guessing codes
    r = rooms.get(c); if (!r) { bad.set(ip, (bad.get(ip) || 0) + 1); return no(w, 'none'); }
    if (r.v !== v) return no(w, 'version'); // the maps differ between versions: each room stays with its own
    if (r.p.size >= MAXP) return no(w, 'full');
    do w.id = crypto.randomInt(2, 2 ** 31 - 1); while (r.p.has(w.id));
  } else { if (rooms.size >= MAXR) return no(w, 'busy'); r = { code: code(), v, p: new Map() }; rooms.set(r.code, r); w.id = 1; }
  w.live = true; w.m = 0; w.b = 0; w.sec = 0; say(w, { t: 'ok', id: w.id, code: r.code, ids: [...r.p.keys()] });
  for (const o of r.p.values()) say(o, { t: 'in', id: w.id });
  r.p.set(w.id, w); w.on('pong', () => { w.live = true; });
  w.on('message', (d, bin) => {
    const s = Math.floor(Date.now() / 1000); if (s !== w.sec) { w.sec = s; w.m = 0; w.b = 0; }
    w.m++; w.b += d.length; if (w.m > MSGS * 3 || w.b > BYTES * 4) return no(w, 'flood');
    if (!bin || d.length < 7) return; const to = d.readInt32LE(0), loose = d[5] !== 2; if (loose && (w.m > MSGS || w.b > BYTES)) return;
    d.writeInt32LE(w.id, 0);
    const go = o => { if (o !== w && o.readyState === 1 && !(loose && o.bufferedAmount > 48000)) { if (o.bufferedAmount > 4e6) o.terminate(); else o.send(d, { binary: true }); } }; // late positions are dropped, not queued
    if (to > 0) { const o = r.p.get(to); if (o) go(o); } else for (const [k, o] of r.p) if (k !== -to) go(o);
  });
  w.on('close', () => { if (r.p.get(w.id) !== w) return; r.p.delete(w.id);
    if (w.id === 1) { rooms.delete(r.code); for (const o of r.p.values()) { say(o, { t: 'end' }); o.close(4001, 'end'); } } else for (const o of r.p.values()) say(o, { t: 'out', id: w.id }); });
});
setInterval(() => { for (const w of wss.clients) { if (w.live === false) { w.terminate(); continue; } w.live = false; w.ping(); } }, 25000);
setInterval(() => bad.clear(), 60000);
srv.listen(PORT, '0.0.0.0', () => console.log('relay on', PORT));
process.on('SIGTERM', () => { for (const w of wss.clients) w.close(1012, 'restart'); tel.close(); srv.close(() => process.exit(0)); setTimeout(() => process.exit(0), 3000).unref(); });
