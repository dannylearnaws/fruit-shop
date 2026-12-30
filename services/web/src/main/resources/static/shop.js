const $ = id => document.getElementById(id);
const me = localStorage.me ??= 'c' + Math.random().toString(36).slice(2, 10);
const get = async url => (await fetch(url)).json();

// nine boxes, one for each cluster
const seen = {};
for (let i = 1; i <= 9; i++) {
  const box = document.createElement('div');
  box.className = 'box';
  box.innerHTML = 'shop-' + i + '<small>-</small>';
  $('clusters').append(box);
  seen['shop-' + i] = { box, time: 0 };
}

async function showFruit() {
  for (const p of await get('/api/products')) {
    const f = document.createElement('div');
    f.className = 'fruit';
    f.innerHTML = `<i>${p.picture}</i>${p.name}<br><b>$${(p.price / 100).toFixed(2)}</b>`;
    f.onclick = async () => {
      const r = await fetch(`/api/cart/${me}/${p.id}`, { method: 'POST' });
      $('message').textContent = r.ok ? p.name + ' are in your basket.' : 'Sorry, please try again.';
      showBasket();
    };
    $('fruit').append(f);
  }
}

async function showBasket() {
  $('n').textContent = (await get('/api/cart/' + me)).length;
}

$('buy').onclick = async () => {
  const r = await fetch('/api/buy/' + me, { method: 'POST' });
  if (!r.ok) { $('message').textContent = 'Sorry, please try again.'; return; }
  const order = await r.json();
  $('message').textContent = `Thank you! Order ${order.id}, $${(order.amount / 100).toFixed(2)}, receipt ${order.receipt}`;
  showBasket();
};

// ask again and again: who answers now?
async function ask() {
  try {
    const i = await get('/api/info');
    $('cluster').textContent = i.cluster;
    $('pod').textContent = i.pod;
    $('version').textContent = i.version;
    if (seen[i.cluster]) {
      seen[i.cluster].time = Date.now();
      seen[i.cluster].box.lastChild.textContent = 'version ' + i.version;
    }
    for (const name in seen) {
      const s = seen[name];
      s.box.className = 'box' + (name === i.cluster ? ' now' : Date.now() - s.time < 15000 ? ' on' : '');
    }
  } catch (e) { /* the next question comes soon */ }
}

showFruit();
showBasket();
setInterval(ask, 300);
setInterval(async () => { $('orders').textContent = await get('/api/orders/count'); }, 3000);
