const $ = id => document.getElementById(id);
const get = async url => (await fetch(url)).json();

// three boxes, one for each zone
const zones = {};
for (const z of ['a', 'b', 'c']) {
  const box = document.createElement('div');
  box.className = 'zone';
  box.innerHTML = 'zone ' + z + '<br>';
  $('zones').append(box);
  zones[z] = box;
}

async function showFruits() {
  for (const f of await get('/api/fruits')) {
    const box = document.createElement('div');
    box.className = 'fruit';
    box.innerHTML = `<i>${f.picture}</i>${f.name}<br><b>$${(f.price / 100).toFixed(2)}</b>`;
    box.onclick = async () => {
      const r = await fetch('/api/buy/' + f.id, { method: 'POST' });
      if (!r.ok) { $('message').textContent = 'Sorry, please try again.'; return; }
      const o = await r.json();
      $('message').textContent = `Thank you! ${o.fruit} for $${(o.price / 100).toFixed(2)}. Your bill: ${o.bill}`;
      showOrders();
    };
    $('fruits').append(box);
  }
}

async function showOrders() {
  $('orders').textContent = await get('/api/orders/count');
}

// ask again and again: which server answers now?
const seen = {};
async function ask() {
  try {
    const i = await get('/api/info');
    $('top').className = i.stage;
    $('stage').textContent = i.stage;
    $('server').textContent = i.server;
    $('zone').textContent = i.zone;
    $('version').textContent = i.version;
    if (!seen[i.server] && zones[i.zone]) {
      const box = document.createElement('div');
      zones[i.zone].append(box);
      seen[i.server] = { box };
    }
    if (seen[i.server]) {
      seen[i.server].time = Date.now();
      seen[i.server].box.innerHTML = i.server + '<small>version ' + i.version + '</small>';
    }
    for (const name in seen) {
      const s = seen[name];
      s.box.className = 'server' + (name === i.server ? ' now' : '');
      if (Date.now() - s.time > 6000) { s.box.remove(); delete seen[name]; }   // gone
    }
  } catch (e) { /* the next question comes soon */ }
}

showFruits();
showOrders();
setInterval(ask, 250);
setInterval(showOrders, 2000);
