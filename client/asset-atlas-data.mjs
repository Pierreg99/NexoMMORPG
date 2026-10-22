// Concept-world coordinates from assets/world/nexo-world-map.svg (1200 x 720).
// An inhabitant assignment is worldbuilding, NOT proof of an implemented spawn.
export const regions=[
  {
    "id": "auralis",
    "name": "Auralis Basin",
    "element": "Nexus",
    "status": "MVP-Blockout",
    "x": 43.33,
    "y": 46.11,
    "creatures": [
      "terragon"
    ],
    "poi": "Portal Plaza · Whisperwood Trail"
  },
  {
    "id": "frostspire",
    "name": "Frostspire Peaks",
    "element": "Eis",
    "status": "Konzept",
    "x": 18.42,
    "y": 37.5,
    "creatures": [
      "cryovar"
    ],
    "poi": "Glacial Observatory"
  },
  {
    "id": "emberforge",
    "name": "Emberforge Range",
    "element": "Feuer",
    "status": "Konzept",
    "x": 61.42,
    "y": 33.19,
    "creatures": [
      "pyrax",
      "nyxflame"
    ],
    "poi": "Ash Cathedral · Flame Gate"
  },
  {
    "id": "sunscar",
    "name": "Sunscar Expanse",
    "element": "Sturm",
    "status": "Konzept",
    "x": 63.75,
    "y": 60.28,
    "creatures": [
      "voltaryn"
    ],
    "poi": "Thunder Spire"
  },
  {
    "id": "tideglass",
    "name": "Tideglass Isles",
    "element": "Wasser",
    "status": "Konzept",
    "x": 80.92,
    "y": 62.22,
    "creatures": [
      "neralyth"
    ],
    "poi": "Coral Shrine · Moon Pool"
  },
  {
    "id": "umbral",
    "name": "Umbral Mire",
    "element": "Schatten",
    "status": "Konzept",
    "x": 18.17,
    "y": 65.14,
    "creatures": [
      "nocthyr"
    ],
    "poi": "Mirror Marsh"
  },
  {
    "id": "verdant",
    "name": "Verdant Canopy",
    "element": "Natur",
    "status": "Konzept",
    "x": 37.83,
    "y": 75.56,
    "creatures": [
      "sylvara"
    ],
    "poi": "Heartroot Grove"
  },
  {
    "id": "celestial",
    "name": "Celestial Reaches",
    "element": "Astral",
    "status": "Konzept",
    "x": 49.42,
    "y": 20.56,
    "creatures": [
      "astraeon"
    ],
    "poi": "Starfall Observatory"
  }
];
const allowed=/^assets\/(?:models|characters)\/[a-zA-Z0-9_./-]+\.(?:glb|png|svg)$/;
export function safePath(path){return typeof path==='string'&&allowed.test(path)&&!path.split('/').includes('..')?'../'+path:null;}
export function regionOf(model){return regions.find(r=>r.creatures.includes(model.id))?.id||'';}
export function modelsIn(models,{region='',category='',search=''}={}){const q=search.trim().toLowerCase();return models.filter(m=>(!region||regionOf(m)===region)&&(!category||m.category===category)&&(!q||[m.id,m.label,m.category].filter(Boolean).some(v=>v.toLowerCase().includes(q))));}
export function skinsIn(skins,{region='',search=''}={}){const q=search.trim().toLowerCase();return skins.filter(s=>(!region||s.region===region)&&(!q||[s.id,s.name,s.collection,s.regionName].filter(Boolean).some(v=>v.toLowerCase().includes(q))));}
