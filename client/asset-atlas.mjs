// Data-backed visual navigation only; this page does not certify GPU/game-ready assets.
const $=id=>document.getElementById(id);
const state={regions:[],assets:[],selected:'auralis'};
const labels={avatar:'Avatar',creature:'Kreatur',mount:'Mount',prop:'Prop',fauna:'Fauna',item:'Item'};
const safePath=path=>typeof path==='string'&&/^assets\/(?:world|models|characters)\/[a-zA-Z0-9_\-./]+\.(?:png|svg|glb)$/.test(path)&&!path.includes('..');
function el(tag,cls,text){const node=document.createElement(tag);if(cls)node.className=cls;if(text!==undefined)node.textContent=text;return node;}
function link(label,path){const a=el('a','',label);a.href='../'+path;a.target='_blank';a.rel='noopener';return a;}
function renderRegions(){
 const list=$('region-list'),map=$('world-map');
 for(const region of state.regions){
  const option=el('button','region'),name=el('span');
  option.type='button';option.dataset.region=region.id;option.style.setProperty('--dot',region.color);
  name.append(el('span','name',region.name),el('span','element',region.element+' · '+region.stage));
  option.append(name,el('span','pin'));
  option.addEventListener('click',()=>choose(region.id));
  list.append(option);
  const marker=el('button','map-point');marker.type='button';marker.dataset.region=region.id;
  marker.style.setProperty('--px',(region.pin.x/12)+'%');
  marker.style.setProperty('--py',(region.pin.y/7.2)+'%');
  marker.style.setProperty('--dot',region.color);
  marker.setAttribute('aria-label',region.name+' anzeigen');
  marker.title=region.name+' · '+region.element;
  marker.addEventListener('click',()=>choose(region.id));
  map.append(marker);
 }
 choose(state.selected);
}
function choose(id){
 const region=state.regions.find(x=>x.id===id);if(!region)return;
 state.selected=id;
 for(const btn of document.querySelectorAll('[data-region]')){
  if(btn.classList.contains('map-point'))btn.setAttribute('aria-pressed',String(btn.dataset.region===id));
  else btn.setAttribute('aria-current',String(btn.dataset.region===id));
 }
 const detail=$('region-detail');detail.replaceChildren();
 const heading=el('div','detail-heading'),icon=el('span','region-icon',region.element.slice(0,1));
 icon.style.color=region.color;heading.append(icon,el('h3','',region.name));detail.append(heading);
 const stage=el('span','pill'+(region.id==='auralis'?' early':''),region.stage);
 const element=el('span','pill',region.element);
 detail.append(stage,element);
 const dl=el('dl');
 for(const [key,value] of [['Geplante Orte',region.pois.join(' · ')],['Kreaturen',region.creatures.join(' · ')],['Status',region.id==='auralis'?'3D-Startgebiet mit lokaler Quest':'Begehbare 3D-Landschaft; Quests und geplante Orte noch offen']]){
  dl.append(el('dt','',key),el('dd','',value));
 }
 detail.append(dl,link('Weltplan lesen','docs/WORLD_MAP.md'));
 const explore=el('a','','Region in 3D erkunden');explore.href='play-glb.html?region='+encodeURIComponent(region.id);detail.append(explore);
 $('map-selected').textContent=region.name+' · '+region.element+' · '+region.stage;
 if(safePath(region.conceptSheet)){
  $('region-sheet').src='../'+region.conceptSheet;
  $('region-sheet').alt=region.name+' – tatsächlicher Konzept-Kontaktbogen (2D, kein Level-Render)';
  $('region-sheet-link').href='../'+region.conceptSheet;
 }
}
function normalizeModels(data,pilots){
 const models=(data.assets||[]).filter(x=>labels[x.category]&&safePath(x.file)&&(!x.preview||safePath(x.preview))).map(x=>({...x,pilot:false}));
 const extra=(pilots.assets||[]).filter(x=>x.category==='avatar'&&safePath(x.file)).map(x=>({...x,pilot:true}));
 return [...models,...extra];
}
function renderAssets(){
 const root=$('asset-gallery');root.replaceChildren();
 const category=$('filter-category').value,query=$('filter-search').value.trim().toLowerCase();
 const selected=state.assets.filter(x=>(category==='all'||x.category===category)&&(x.id+' '+(x.label||'')).toLowerCase().includes(query));
 $('asset-count').textContent=selected.length+' von '+state.assets.length+' erfassten Modellen · Full/Mini-Piloten separat gekennzeichnet';
 if(!selected.length){root.append(el('div','empty','Keine passenden Assets. Filter ändern.'));return;}
 const fragment=document.createDocumentFragment();
 for(const a of selected){
  const card=el('article','asset'),figure=el('figure');
  if(a.preview&&safePath(a.preview)){
   const img=el('img');img.src='../'+a.preview;img.alt='Vorhandene PNG-Modellvorschau: '+a.id;img.loading='lazy';img.decoding='async';figure.append(img);
  }else{
   // A linked 2D concept is labeled explicitly and never disguised as a verified 3D render.
   const conceptual='assets/characters/skins/concepts/chr-nexus-scout-001.svg';
   if(a.pilot){
    const img=el('img');img.src='../'+conceptual;img.alt='2D-Skin-Konzept, nicht der GLB-Render von '+a.id;img.loading='lazy';figure.append(img);
   }else figure.append(el('div','no-preview','Keine Bildvorschau vorhanden'));
  }
  figure.append(el('figcaption','',a.pilot?'GLB-Studiobild · 3D-Pilot':labels[a.category]+' · GLB'));
  const info=el('div','asset-info');
  info.append(el('h3','',a.label||a.id));
  const description=a.pilot?'GLB-Pilot vorhanden, GPU-/Android-Freigabe offen.':(a.tris?Number(a.tris).toLocaleString('de-DE')+' Dreiecke · ':'')+((a.clips||[]).length?('Clips: '+a.clips.join(', ')):'Keine Animationsclips');
  info.append(el('p','',description));
  const actions=el('div','actions');
  actions.append(link('GLB-Datei',a.file));
  {
   const viewer=el('a','', 'Im Viewer');
   viewer.href='./models-viewer.html?model='+encodeURIComponent(a.id);
   actions.append(viewer);
  }
  if(a.pilot){
   const player=el('a','','Testlevel');
   player.href='./play-glb.html?avatar='+encodeURIComponent(a.id)+'&dragon=neralyth';
   actions.append(player);
  }
  info.append(actions);card.append(figure,info);fragment.append(card);
 }
 root.append(fragment);
}
async function init(){
 try{
  const paths=['../data/world-regions.json','../assets/models/catalog.json','../data/character-pilot-models.json'];
  const responses=await Promise.all(paths.map(p=>fetch(p)));
  for(const r of responses)if(!r.ok)throw Error('HTTP '+r.status+' '+r.url);
  const [world,catalog,pilots]=await Promise.all(responses.map(r=>r.json()));
  state.regions=(world.regions||[]).filter(x=>/^[a-z-]+$/.test(x.id)&&safePath(x.conceptSheet)&&Number.isFinite(x.pin?.x)&&Number.isFinite(x.pin?.y));
  state.assets=normalizeModels(catalog,pilots);
  $('stat-regions').textContent=state.regions.length;
  $('stat-models').textContent=(catalog.assets||[]).length;
  $('stat-pilots').textContent=(pilots.assets||[]).length;
  renderRegions();renderAssets();
  $('filter-category').addEventListener('change',renderAssets);
  $('filter-search').addEventListener('input',renderAssets);
 }catch(e){
  $('region-detail').textContent='Regionsdaten konnten nicht geladen werden. Bitte das Repository per HTTP-Server öffnen.';
  $('asset-gallery').replaceChildren(el('div','empty','Asset-Daten nicht geladen: '+String(e)));
  console.error(e);
 }
}
init();
