// سيرفر الإشارة: يوصّل الطرفين ببعض ويتحمل انقطاع النت
const { WebSocketServer } = require('ws');
const wss = new WebSocketServer({ port: process.env.PORT || 8080 });
const rooms = new Map();

const send = (ws, m) => ws.readyState === 1 && ws.send(JSON.stringify(m));

function leave(ws) {
  if (!ws.room) return;
  const rest = (rooms.get(ws.room) || []).filter((p) => p !== ws);
  rest.forEach((p) => send(p, { type: 'peer-lost' }));
  rest.length ? rooms.set(ws.room, rest) : rooms.delete(ws.room);
  ws.room = null;
}

wss.on('connection', (ws) => {
  ws.alive = true;
  ws.on('pong', () => (ws.alive = true));
  ws.on('error', () => {});
  ws.on('message', (data) => {
    ws.alive = true;
    let m;
    try { m = JSON.parse(data); } catch { return; }
    if (!m) return;
    if (m.type === 'join') {
      if (ws.room) return;
      // إذا نفس الشخص رجع، نشيل اتصاله القديم
      for (const p of rooms.get(m.room) || []) if (p.peerId === m.id) { leave(p); p.terminate(); }
      const peers = rooms.get(m.room) || [];
      if (peers.length >= 2) return send(ws, { type: 'full' });
      ws.room = m.room;
      ws.peerId = m.id;
      peers.push(ws);
      rooms.set(m.room, peers);
      if (peers.length === 2) send(ws, { type: 'ready' });
      return;
    }
    for (const p of rooms.get(ws.room) || []) if (p !== ws) send(p, m);
  });
  ws.on('close', () => leave(ws));
});

// نشيل الاتصالات الميتة
setInterval(() => {
  for (const ws of wss.clients) {
    if (!ws.alive) { ws.terminate(); continue; }
    ws.alive = false;
    ws.ping();
  }
}, 15000);
console.log('Signaling server running');
