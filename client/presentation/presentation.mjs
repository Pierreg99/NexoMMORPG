import { getAmbientIntensity } from '../logic/regionEffects.mjs';

const screens = document.querySelectorAll('.screen');
const navBtns = document.querySelectorAll('.nav-btn');

function showScreen(id) {
  screens.forEach(s => s.classList.remove('active'));
  navBtns.forEach(b => b.classList.remove('active'));
  document.getElementById(id)?.classList.add('active');
  document.querySelector(`[data-screen="${id}"]`)?.classList.add('active');
}

navBtns.forEach(btn => {
  btn.addEventListener('click', () => showScreen(btn.dataset.screen));
});

// Trailer data — uses generated concept frames as sequence
const trailerFrames = [
  { src: 'https://via.placeholder.com/1280x720/071421/4be9ef?text=NexoMMORPG', title: 'NexoMMORPG', subtitle: 'Auralis Basin' },
  { src: 'https://via.placeholder.com/1280x720/1a0a0a/ff5500?text=Emberforge', title: 'Emberforge', subtitle: 'Magma Citadels' },
  { src: 'https://via.placeholder.com/1280x720/0a1a2a/00e5ff?text=Tideglass', title: 'Tideglass', subtitle: 'Coral Platforms' },
  { src: 'https://via.placeholder.com/1280x720/0a1420/80f0ff?text=Frostspire', title: 'Frostspire', subtitle: 'Crystal Peaks' },
  { src: 'https://via.placeholder.com/1280x720/0a1a0a/66bb6a?text=Verdant+Canopy', title: 'Verdant Canopy', subtitle: 'Living Heartwood' },
  { src: 'https://via.placeholder.com/1280x720/120a1a/cc66ff?text=Umbral+Mire', title: 'Umbral Mire', subtitle: 'Shadow Rifts' },
  { src: 'https://via.placeholder.com/1280x720/0a1420/4be9ef?text=Celestial+Reaches', title: 'Celestial Reaches', subtitle: 'Quantum Starports' },
  { src: 'https://via.placeholder.com/1280x720/071421/5af0fc?text=Nexus', title: 'The Nexus', subtitle: 'Convergence' }
];

let currentFrame = 0;
let playing = false;
let timer = null;

const img = document.getElementById('trailer-img');
const titleEl = document.getElementById('trailer-title');
const subEl = document.getElementById('trailer-subtitle');
const bar = document.getElementById('progress-bar');
const counter = document.getElementById('frame-counter');

function showFrame(i) {
  currentFrame = (i + trailerFrames.length) % trailerFrames.length;
  const f = trailerFrames[currentFrame];
  img.src = f.src;
  titleEl.textContent = f.title;
  subEl.textContent = f.subtitle;
  bar.style.width = ((currentFrame + 1) / trailerFrames.length * 100) + '%';
  if (counter) counter.textContent = `${currentFrame + 1} / ${trailerFrames.length}`;
}

function nextFrame() { showFrame(currentFrame + 1); }
function prevFrame() { showFrame(currentFrame - 1); }

function togglePlay() {
  playing = !playing;
  document.getElementById('playPause').textContent = playing ? 'Pause' : 'Play';
  if (playing) {
    timer = setInterval(nextFrame, 2800);
  } else {
    clearInterval(timer);
  }
}

document.getElementById('playPause').addEventListener('click', togglePlay);
document.getElementById('next-frame').addEventListener('click', nextFrame);
document.getElementById('prev-frame').addEventListener('click', prevFrame);
showFrame(0);

// Region cards
const regions = [
  { id: 'emberforge', name: 'Emberforge', desc: 'Magma citadels and living forges', color: '#ff5500' },
  { id: 'tideglass', name: 'Tideglass', desc: 'Floating coral platforms and pearl markets', color: '#00e5ff' },
  { id: 'frostspire', name: 'Frostspire', desc: 'Pale blue ice spires and rime beacons', color: '#80f0ff' },
  { id: 'verdant', name: 'Verdant Canopy', desc: 'Living heartwood and vine bridges', color: '#66bb6a' },
  { id: 'umbral', name: 'Umbral Mire', desc: 'Violet rifts and shadow totems', color: '#cc66ff' },
  { id: 'celestial', name: 'Celestial Reaches', desc: 'Quantum starports and cyan lattices', color: '#4be9ef' }
];

const regionGrid = document.getElementById('region-grid');
regions.forEach(r => {
  const card = document.createElement('div');
  card.className = 'card';
  card.innerHTML = `
    <div style="height:120px;background:linear-gradient(135deg,${r.color}33,#000);display:flex;align-items:center;justify-content:center;font-size:28px">✦</div>
    <div class="card-body"><h3>${r.name}</h3><p>${r.desc}</p></div>
  `;
  card.addEventListener('click', () => {
    showScreen('map');
    highlightRegion(r.id);
  });
  regionGrid.appendChild(card);
});

// Character cards
const characters = [
  { name: 'Emberforge Warden', region: 'Emberforge', role: 'Guardian of the forges' },
  { name: 'Tideglass Scout', region: 'Tideglass', role: 'Current reader and guide' },
  { name: 'Frostspire Sentinel', region: 'Frostspire', role: 'Watcher of the spires' },
  { name: 'Verdant Guardian', region: 'Verdant', role: 'Heartwood tender' },
  { name: 'Umbral Shade', region: 'Umbral', role: 'Rift boundary walker' },
  { name: 'Celestial Aether', region: 'Celestial', role: 'Quantum path opener' }
];

const charGrid = document.getElementById('character-grid');
characters.forEach(c => {
  const card = document.createElement('div');
  card.className = 'card';
  card.innerHTML = `
    <div style="height:140px;background:#10243b;display:flex;align-items:center;justify-content:center;color:#4be9ef">Character</div>
    <div class="card-body"><h3>${c.name}</h3><p>${c.region} · ${c.role}</p></div>
  `;
  charGrid.appendChild(card);
});

// Vehicle cards
const vehicles = [
  { name: 'Magma Crawler', region: 'Emberforge' },
  { name: 'Coral Skimmer', region: 'Tideglass' },
  { name: 'Ice Glider', region: 'Frostspire' },
  { name: 'Vine Runner', region: 'Verdant' },
  { name: 'Shade Rover', region: 'Umbral' },
  { name: 'Quantum Flyer', region: 'Celestial' }
];

const vehGrid = document.getElementById('vehicle-grid');
vehicles.forEach(v => {
  const card = document.createElement('div');
  card.className = 'card';
  card.innerHTML = `
    <div style="height:140px;background:#10243b;display:flex;align-items:center;justify-content:center;color:#4be9ef">Vehicle</div>
    <div class="card-body"><h3>${v.name}</h3><p>${v.region}</p></div>
  `;
  vehGrid.appendChild(card);
});

// Skills
const skills = [
  { name: 'Magma Forge', region: 'Emberforge', desc: 'Hammer strike with molten impact' },
  { name: 'Coral Surge', region: 'Tideglass', desc: 'Water and pearl energy release' },
  { name: 'Rime Barrier', region: 'Frostspire', desc: 'Ice crystal shield' },
  { name: 'Rootstrider Call', region: 'Verdant', desc: 'Living vine mount summon' },
  { name: 'Shade Step', region: 'Umbral', desc: 'Short-range rift teleport' },
  { name: 'Star Rift', region: 'Celestial', desc: 'Quantum portal channel' }
];

const skillGrid = document.getElementById('skill-grid');
skills.forEach(s => {
  const card = document.createElement('div');
  card.className = 'card';
  card.innerHTML = `
    <div style="height:100px;background:#10243b;display:flex;align-items:center;justify-content:center;color:#4be9ef">Skill</div>
    <div class="card-body"><h3>${s.name}</h3><p>${s.region}<br>${s.desc}</p></div>
  `;
  skillGrid.appendChild(card);
});

// Interactive Map
const svg = document.getElementById('region-map');
const mapInfo = document.getElementById('map-info');
const mapRegions = [
  { id: 'emberforge', x: 120, y: 180, color: '#ff5500', name: 'Emberforge' },
  { id: 'tideglass', x: 280, y: 120, color: '#00e5ff', name: 'Tideglass' },
  { id: 'frostspire', x: 420, y: 80, color: '#80f0ff', name: 'Frostspire' },
  { id: 'verdant', x: 560, y: 160, color: '#66bb6a', name: 'Verdant Canopy' },
  { id: 'umbral', x: 340, y: 280, color: '#cc66ff', name: 'Umbral Mire' },
  { id: 'celestial', x: 620, y: 300, color: '#4be9ef', name: 'Celestial Reaches' },
  { id: 'nexus', x: 400, y: 240, color: '#5af0fc', name: 'Nexus' }
];

function drawMap() {
  svg.innerHTML = '';
  mapRegions.forEach((r, i) => {
    if (i < mapRegions.length - 1) {
      const next = mapRegions[i + 1];
      const line = document.createElementNS('http://www.w3.org/2000/svg', 'line');
      line.setAttribute('x1', r.x); line.setAttribute('y1', r.y);
      line.setAttribute('x2', next.x); line.setAttribute('y2', next.y);
      line.setAttribute('stroke', '#345068'); line.setAttribute('stroke-width', '2');
      svg.appendChild(line);
    }
  });
  mapRegions.forEach(r => {
    const g = document.createElementNS('http://www.w3.org/2000/svg', 'g');
    g.classList.add('region-node');
    g.dataset.id = r.id;

    const circle = document.createElementNS('http://www.w3.org/2000/svg', 'circle');
    circle.setAttribute('cx', r.x); circle.setAttribute('cy', r.y);
    circle.setAttribute('r', r.id === 'nexus' ? 28 : 22);
    circle.setAttribute('fill', r.color);
    circle.setAttribute('opacity', '0.85');

    const label = document.createElementNS('http://www.w3.org/2000/svg', 'text');
    label.setAttribute('x', r.x); label.setAttribute('y', r.y + 40);
    label.setAttribute('text-anchor', 'middle');
    label.setAttribute('fill', '#f0faff');
    label.setAttribute('font-size', '12');
    label.textContent = r.name;

    g.appendChild(circle);
    g.appendChild(label);
    g.addEventListener('click', () => highlightRegion(r.id));
    svg.appendChild(g);
  });
}

function highlightRegion(id) {
  const r = mapRegions.find(x => x.id === id) || regions.find(x => x.id === id);
  if (!r) return;
  mapInfo.innerHTML = `<strong>${r.name || r.id}</strong><br><span style="color:${r.color || '#4be9ef'}">●</span> Active region<br><small>Ambient intensity: ${getAmbientIntensity(id, performance.now() * 0.001).toFixed(2)}</small>`;
  document.querySelectorAll('.region-node').forEach(n => {
    n.style.filter = n.dataset.id === id ? 'brightness(1.5) drop-shadow(0 0 8px ' + (r.color || '#4be9ef') + ')' : '';
  });
}

drawMap();
highlightRegion('nexus');

setInterval(() => {
  document.querySelectorAll('.region-node circle').forEach(c => {
    const id = c.parentElement.dataset.id;
    const intensity = getAmbientIntensity(id, performance.now() * 0.001);
    c.setAttribute('opacity', 0.5 + intensity * 0.5);
  });
}, 200);
