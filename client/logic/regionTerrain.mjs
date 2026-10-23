// The renderer and walking rules sample exactly the same deterministic heightfield.
export const REGION_DEFINITIONS = Object.freeze({
  auralis:{name:'Auralis Basin',type:'forest',description:'Der Nexus zwischen Felswänden, Nadelwald und altem Stein.',dragon:'neralyth'},
  frostspire:{name:'Frostspire Peaks',type:'snow',description:'Schneefelder, schroffe Granitrücken und blaue Eisspitzen.',ground:'snow_02',dragon:'cryovar',fog:0xb7cbd2,trees:45},
  emberforge:{name:'Emberforge Range',type:'volcanic',description:'Dunkler Basalt, erkaltete Lavaplatten und glühende Spalten.',ground:'dark_rock_02',dragon:'pyrax',fog:0x77665f,trees:0},
  tideglass:{name:'Tideglass Isles',type:'coast',description:'Helle Sandbänke, Felsinseln und ein flaches türkisfarbenes Meer.',ground:'coast_sand_01',dragon:'neralyth',fog:0xa8ccd0,trees:0,water:-.65},
  verdant:{name:'Verdant Canopy',type:'forest',description:'Ein dichter, von hohen Bäumen geschützter Wald mit moosigen Felsen.',ground:'brown_mud_02',dragon:'sylvara',fog:0x84988b,trees:180},
  umbral:{name:'Umbral Mire',type:'marsh',description:'Dunkle Moorflächen, seichtes Wasser und abgestorbene Baumstämme.',ground:'brown_mud_02',dragon:'nocthyr',fog:0x6c7c7d,trees:60,water:-.25},
  sunscar:{name:'Sunscar Expanse',type:'desert',description:'Vom Wind geformte Dünen und verwitterte Sandsteinrücken.',ground:'coast_sand_01',dragon:'voltaryn',fog:0xcfb58d,trees:0},
  celestial:{name:'Celestial Reaches',type:'astral',description:'Hoch gelegene Steininseln, Quarzkristalle und ein weiter Horizont.',ground:'dark_rock_02',dragon:'astraeon',fog:0x8b8eaf,trees:0}
});
export function regionId(value){return Object.hasOwn(REGION_DEFINITIONS,value)?value:'auralis';}
function hash(x,z){const n=Math.sin(x*127.1+z*311.7)*43758.5453;return n-Math.floor(n);}
function lerp(a,b,t){return a+(b-a)*t;}
export function terrainNoise(x,z){
  const ix=Math.floor(x),iz=Math.floor(z),fx=x-ix,fz=z-iz;
  const u=fx*fx*(3-2*fx),v=fz*fz*(3-2*fz);
  return lerp(lerp(hash(ix,iz),hash(ix+1,iz),u),lerp(hash(ix,iz+1),hash(ix+1,iz+1),u),v);
}
export function terrainHeight(id,x,z){
  const region=REGION_DEFINITIONS[regionId(id)],r=Math.hypot(x,z);
  const n=terrainNoise(x*.055+17,z*.055+9),fine=terrainNoise(x*.22,z*.22)*.17;
  switch(region.type){
    case 'snow':return .6+n*3.0+Math.max(0,r-29)*(.35+terrainNoise(x*.04,z*.04)*.8)+fine;
    case 'volcanic':return .1+n*1.4+Math.max(0,r-28)*.35-Math.exp(-Math.pow((x-38)/8,2))*4+fine;
    case 'coast':return 1.6+n*.65-Math.max(0,r-18)*.15+Math.sin(x*.11+z*.08)*.35+fine;
    case 'desert':return 1.5+Math.sin(x*.065+Math.sin(z*.038))*1.5+Math.sin(x*.16+z*.025)*.42+n*1.6+fine;
    case 'marsh':return -.27+n*.78+Math.max(0,r-38)*.08+fine*.3;
    case 'astral':return 1.5+n*1.4-Math.max(0,r-29)*1.7+Math.max(0,r-60)*1.7+fine;
    default:return .3+n*2+Math.max(0,r-32)*.15+fine;
  }
}
export function regionObstacles(id){
  const type=REGION_DEFINITIONS[regionId(id)].type;
  return Array.from({length:24},(_,i)=>{
    const a=i*2.399963,r=9+Math.sqrt(i)*3.05;
    return {x:Math.cos(a)*r,z:Math.sin(a)*r,radius:type==='forest'||type==='marsh'?.36:.7+(i%3)*.16,kind:type==='forest'||type==='marsh'?'tree':'rock'};
  });
}
export function moveRegionPlayer(id,position,input,dt){
  const dx=Number.isFinite(input.x)?input.x:0,dz=Number.isFinite(input.z)?input.z:0,length=Math.hypot(dx,dz);
  if(!length)return {...position};
  const distance=Math.max(0,Math.min(Number.isFinite(dt)?dt:0,.05))*(input.sprint?6:3.3);
  const def=REGION_DEFINITIONS[regionId(id)],obstacles=regionObstacles(id);
  const blocked=(x,z)=>Math.abs(x)>24||Math.abs(z)>24||obstacles.some(o=>Math.hypot(x-o.x,z-o.z)<o.radius+.42)||(def.type==='coast'&&terrainHeight(id,x,z)<def.water+.12);
  let {x,z}=position;
  const nx=Math.max(-24,Math.min(24,x+dx/length*distance));if(!blocked(nx,z))x=nx;
  const nz=Math.max(-24,Math.min(24,z+dz/length*distance));if(!blocked(x,nz))z=nz;
  return {x,z};
}
