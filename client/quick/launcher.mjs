import {REGION_DEFINITIONS} from '../logic/regionTerrain.mjs';

const form=document.querySelector('#expedition');
const region=document.querySelector('#region');
const avatar=document.querySelector('#avatar');
const quality=document.querySelector('#quality');
const note=document.querySelector('#destination-note');
const heading=document.querySelector('#departure-title');
const preferencesKey='nexo-expedition-launcher-v1';
for(const [id,definition] of Object.entries(REGION_DEFINITIONS)){
  if(id==='auralis')continue;
  region.add(new Option(definition.name,id));
}
let preferences={};
try{preferences=JSON.parse(localStorage.getItem(preferencesKey)||'{}')||{};}catch{}
for(const field of [region,avatar,quality]){
  if([...field.options].some(option=>option.value===preferences[field.name]))field.value=preferences[field.name];
}
if(!preferences.quality&&matchMedia('(pointer:coarse)').matches)quality.value='performance';
function describe(){
  const definition=REGION_DEFINITIONS[region.value];
  heading.textContent='Bereit für '+definition.name+'?';
  note.textContent=region.value==='auralis'
    ?'Auralis bietet deine erste Quest. Dein Fortschritt bleibt lokal auf diesem Gerät.'
    :'Erkunde '+definition.name+'. Deine Auralis-Quest bleibt gespeichert; die übrigen Regionen sind Erkundungsgebiete.';
}
region.addEventListener('change',describe);
form.addEventListener('submit',()=>{
  try{localStorage.setItem(preferencesKey,JSON.stringify({region:region.value,avatar:avatar.value,quality:quality.value}));}catch{}
});
describe();
