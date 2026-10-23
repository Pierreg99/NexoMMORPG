// Nexo: procedural original 3D pilot characters, not production-QA-approved. Node 22+.
import {mkdirSync,writeFileSync} from 'node:fs';
const buildScout=function buildScout(mini=false){
 const bones = mini
 ?[
 ["Hips",-1,[0,.52,0]],["Spine",0,[0,.24,0]],["Chest",1,[0,.23,0]],
 ["Neck",2,[0,.16,0]],["Head",3,[0,.17,0]],
 ["Shoulder_L",2,[-.31,.11,0]],["Arm_L",5,[-.13,-.18,0]],["Hand_L",6,[0,-.23,0]],
 ["Shoulder_R",2,[.31,.11,0]],["Arm_R",8,[.13,-.18,0]],["Hand_R",9,[0,-.23,0]],
 ["Leg_L",0,[-.135,-.16,0]],["Shin_L",11,[0,-.20,0]],
 ["Leg_R",0,[.135,-.16,0]],["Shin_R",13,[0,-.20,0]],["Cape",2,[0,-.02,.1]]
 ]
 :[
 ["Hips",-1,[0,1.03,0]],["Spine",0,[0,.39,0]],["Chest",1,[0,.38,0]],
 ["Neck",2,[0,.24,0]],["Head",3,[0,.20,0]],
 ["Shoulder_L",2,[-.43,.13,0]],["Arm_L",5,[-.17,-.23,0]],["Hand_L",6,[0,-.35,0]],
 ["Shoulder_R",2,[.43,.13,0]],["Arm_R",8,[.17,-.23,0]],["Hand_R",9,[0,-.35,0]],
 ["Leg_L",0,[-.20,-.25,0]],["Shin_L",11,[0,-.41,0]],
 ["Leg_R",0,[.20,-.25,0]],["Shin_R",13,[0,-.41,0]],["Cape",2,[0,-.14,.13]]
 ];
 const world=[];
 const calc=i=>{if(world[i])return world[i];const b=bones[i],p=b[1]<0?[0,0,0]:calc(b[1]);return world[i]=b[2].map((v,j)=>v+p[j]);};
 for(let i=0;i<bones.length;i++)calc(i);
 const colors=[
 ["Jade teal armor",[.064,.64,.70,1],.23,.46],
 ["Navy fabric",[.045,.108,.18,1],.04,.84],
 ["Gold embroidery",[.91,.69,.28,1],.64,.34],
 ["Warm skin",[.85,.65,.52,1],0,.9],
 ["Dark hair",[.06,.09,.16,1],.08,.87],
 ["Cyan neon",[.14,.95,1,1],.15,.28],
 ["Graphite boots",[.07,.11,.15,1],.26,.67],
 ["Emerald eyes",[.05,.58,.29,1],.02,.30],
 ["Cloud-white shirt",[.82,.91,.90,1],0,.74],
 ["Holographic violet",[.46,.36,.95,1],.10,.39]
 ];
 const groups=colors.map(()=>({v:[],n:[],uv:[],j:[],w:[],ix:[]}));
 const addVertex=(mat,pos,norm,uv,joint)=>{const g=groups[mat],i=g.v.length/3;g.v.push(...pos);g.n.push(...norm);g.uv.push(...uv);g.j.push(joint,0,0,0);g.w.push(1,0,0,0);return i;};
 const quad=(m,p,n,j)=>{const ix=p.map((v,i)=>addVertex(m,v,n,[i===0||i===3?0:1,i<2?0:1],j));groups[m].ix.push(ix[0],ix[1],ix[2],ix[0],ix[2],ix[3]);};
 const box=(m,b,x,y,z,sx,sy,sz)=>{
   const X=[x-sx/2,x+sx/2],Y=[y-sy/2,y+sy/2],Z=[z-sz/2,z+sz/2];
   quad(m,[[X[0],Y[0],Z[1]],[X[1],Y[0],Z[1]],[X[1],Y[1],Z[1]],[X[0],Y[1],Z[1]]],[0,0,1],b);
   quad(m,[[X[1],Y[0],Z[0]],[X[0],Y[0],Z[0]],[X[0],Y[1],Z[0]],[X[1],Y[1],Z[0]]],[0,0,-1],b);
   quad(m,[[X[1],Y[0],Z[1]],[X[1],Y[0],Z[0]],[X[1],Y[1],Z[0]],[X[1],Y[1],Z[1]]],[1,0,0],b);
   quad(m,[[X[0],Y[0],Z[0]],[X[0],Y[0],Z[1]],[X[0],Y[1],Z[1]],[X[0],Y[1],Z[0]]],[-1,0,0],b);
   quad(m,[[X[0],Y[1],Z[1]],[X[1],Y[1],Z[1]],[X[1],Y[1],Z[0]],[X[0],Y[1],Z[0]]],[0,1,0],b);
   quad(m,[[X[0],Y[0],Z[0]],[X[1],Y[0],Z[0]],[X[1],Y[0],Z[1]],[X[0],Y[0],Z[1]]],[0,-1,0],b);
 };
 const sphere=(m,b,x,y,z,rx,ry,rz,sides=10,rings=7)=>{
   const g=groups[m],first=g.v.length/3;
   for(let v=0;v<=rings;v++){
     const a=Math.PI*v/rings,yy=Math.cos(a),sr=Math.sin(a);
     for(let u=0;u<=sides;u++){
       const t=u*Math.PI*2/sides,nx=sr*Math.cos(t),nz=sr*Math.sin(t);
       const q=[nx/rx,yy/ry,nz/rz],length=Math.hypot(...q)||1;
       addVertex(m,[x+rx*nx,y+ry*yy,z+rz*nz],q.map(k=>k/length),[u/sides,v/rings],b);
     }
   }
   for(let v=0;v<rings;v++)for(let u=0;u<sides;u++){
    const a=first+v*(sides+1)+u,k=a+sides+1;
    g.ix.push(a,k,a+1,a+1,k,k+1);
   }
 };
 const cone=(m,b,x,y,z,bot,top,h,n=10)=>{
   const g=groups[m],first=g.v.length/3;
   const slope=(bot-top)/h,normalLength=Math.hypot(1,slope);
   for(let row=0;row<=1;row++)for(let i=0;i<=n;i++){
     const rad=row?top:bot,theta=2*Math.PI*i/n,c=Math.cos(theta),s=Math.sin(theta);
     addVertex(m,[x+rad*c,y+(row?1:-1)*h/2,z+rad*s],[c/normalLength,slope/normalLength,s/normalLength],[i/n,row],b);
   }
   for(let i=0;i<n;i++){const a=first+i,p=first+n+1+i;g.ix.push(a,p,a+1,p,p+1,a+1);}
 };
 const hip=world[0][1],chest=world[2][1],head=world[4][1];
 // Legs, split shin plates, raised sneaker LEDs.
 const legX=mini?.135:.20,legY=mini?.36:.67,legH=mini?.33:.64;
 for(const [l,u,lo] of [[-1,11,12],[1,13,14]]){
   const x=l*legX;
   cone(1,u,x,legY+legH*.20,0,mini?.14:.18,mini?.17:.20,legH,10);
   cone(1,lo,x,mini?.22:.27,0,mini?.135:.18,mini?.105:.14,mini?.25:.44,10);
   box(6,lo,x,mini?.095:.105,-.075,mini?.29:.30,mini?.18:.20,mini?.39:.41);
   box(5,lo,x,mini?.05:.046,-.075,mini?.30:.31,.035,mini?.39:.41);
   box(2,u,x,mini?.55:1.00,-.15,mini?.155:.20,.065,.045);
 }
 // Robe/torso with elevated gold-trimmed Hanfu-inspired collar and waist embroidery.
 const torsoY=mini?.88:1.56;
 cone(0,2,0,torsoY,0,mini?.33:.43,mini?.27:.38,mini?.50:.88,12);
 box(8,2,0,torsoY+.025,-.21,mini?.41:.58,mini?.40:.64,.035);
 box(2,2,0,torsoY+.23,-.245,mini?.27:.34,.035,.042);
 box(1,0,0,mini?.61:1.13,0,mini?.50:.72,mini?.14:.19,mini?.41:.54);
 box(2,0,0,mini?.65:1.18,-.285,mini?.46:.62,.07,.055);
 cone(1,3,0,mini?1.13:1.98,0,mini?.16:.19,mini?.195:.21,mini?.17:.24,10);
 // Diagonal shirt gold embroidery, stylized non-franchise floating talisman.
 for(const dir of [-1,1]){
   const armX=mini?.39:.56,armY=mini?.81:1.53;
   cone(0,dir<0?6:9,dir*armX,armY,0,mini?.125:.16,mini?.15:.20,mini?.31:.52,10);
   cone(1,dir<0?7:10,dir*(armX+.04),mini?.54:1.13,0,mini?.11:.14,mini?.13:.17,mini?.25:.38,10);
   sphere(3,dir<0?7:10,dir*(armX+.035),mini?.36:.89,-.02,mini?.11:.115,mini?.11:.13,mini?.11:.13);
   box(2,dir<0?5:8,dir*(mini?.335:.49),mini?1.05:1.86,-.03,mini?.27:.33,mini?.14:.19,mini?.29:.33);
   box(5,dir<0?7:10,dir*(armX+.035),mini?.51:1.03,-.138,mini?.12:.16,.055,.065);
 }
 // Head shape: extra-large rounded mini head, short black hair, green eyes.
 sphere(3,4,0,head,0,mini?.32:.265,mini?.35:.292,mini?.30:.25,14,10);
 sphere(4,4,0,head+(mini?.22:.20),mini?.023:.018,mini?.33:.27,mini?.17:.11,mini?.32:.27,14,6);
 // Hair bangs, lobes and eyebrow details
 for(const shift of [-.18,-.075,.075,.18]){
   const sc=mini?.9:.7;
   sphere(4,4,shift*sc,head+(mini?.17:.11),-(mini?.235:.205),mini?.105:.08,mini?.13:.095,mini?.065:.055,8,5);
 }
 for(const sign of [-1,1]){
   const x=sign*(mini?.128:.11),y=head+(mini?.018:.016),front=-(mini?.292:.249);
   sphere(8,4,x,y,front,mini?.070:.047,mini?.084:.052,mini?.021:.016,9,6);
   sphere(7,4,x,y,front-.017,mini?.047:.03,mini?.062:.036,.012,9,5);
   sphere(4,4,x+.018,y+.019,front-.030,.012,.014,.012,8,5);
   box(4,4,x,y+(mini?.105:.077),front+.008,mini?.084:.065,mini?.027:.022,.040);
 }
 sphere(3,4,0,head-(mini?.11:.10),-(mini?.292:.25),mini?.059:.041,.024,.022,8,5);
 // Collar and pendant (front -Z)
 cone(2,3,0,mini?1.17:2.0,-.11,mini?.21:.23,mini?.23:.25,mini?.10:.14,12);
 sphere(2,2,0,mini?.94:1.66,-(mini?.265:.29),mini?.085:.095,mini?.104:.11,.027,8,6);
 sphere(5,2,0,mini?.94:1.66,-(mini?.291:.321),mini?.048:.06,mini?.073:.078,.016,8,6);
 // Dragon-tech cape straps, actual layered panels + physical hover companion.
 for(const sign of [-1,1]){
   const xp=sign*(mini?.225:.31);
   box(9,15,xp,mini?.71:1.37,mini?.24:.28,mini?.24:.30,mini?.38:.65,.045);
   box(2,15,xp,mini?.53:1.05,mini?.265:.33,mini?.24:.28,.05,.046);
   // shoulder floating fins; distinguish full from chibi.
   cone(5,sign<0?5:8,sign*(mini?.39:.51),mini?1.15:1.96,.08,mini?.060:.09,.015,mini?.18:.28,8);
 }
 const droneY=mini?1.59:2.54;
 sphere(6,2,mini?.49:.71,droneY,.21,mini?.10:.13,mini?.085:.11,mini?.10:.12,12,8);
 sphere(5,2,mini?.49:.71,droneY,-.01,mini?.07:.09,mini?.07:.08,.04,10,6);
 for(const sign of [-1,1])box(9,2,(mini?.49:.71)+sign*(mini?.15:.18),droneY,.21,mini?.15:.19,.024,.07);
 // Add ring crest on rear collar, 3D mesh rather than a texture-only variation
 for(let i=0;i<8;i++){
  const t=i*Math.PI/4,rad=mini?.17:.26;
  sphere(5,15,Math.cos(t)*rad,mini?1.10+Math.sin(t)*rad:1.78+Math.sin(t)*rad,mini?.31:.40,.025,.027,.025,6,4);
 }
 const raw=[],views=[],accessors=[];
 const append=(a,target)=>{
  while(raw.length%4)raw.push(0);
  const off=raw.length;for(const b of a)raw.push(b);
  const idx=views.length;views.push({buffer:0,byteOffset:off,byteLength:a.length,...(target?{target}:{})});return idx;
 };
 const floats=a=>{const out=new Uint8Array(a.length*4),dv=new DataView(out.buffer);a.forEach((x,i)=>dv.setFloat32(4*i,x,true));return out;};
 const ushort=a=>{const out=new Uint8Array(a.length*2),dv=new DataView(out.buffer);a.forEach((x,i)=>dv.setUint16(2*i,x,true));return out;};
 const acc=(a,type,ct,n,target,more={})=>{
  const buffer=ct===5126?floats(a):ushort(a);
  const idx=accessors.length;accessors.push({bufferView:append(buffer,target),componentType:ct,count:a.length/n,type,...more});return idx;
 };
 const primitives=[];
 for(let i=0;i<groups.length;i++){
  const g=groups[i];if(!g.v.length)continue;
  const pos={min:[0,1,2].map(k=>Math.min(...g.v.filter((_,j)=>j%3===k))),max:[0,1,2].map(k=>Math.max(...g.v.filter((_,j)=>j%3===k)))};
  primitives.push({attributes:{
   POSITION:acc(g.v,'VEC3',5126,3,34962,pos),
   NORMAL:acc(g.n,'VEC3',5126,3,34962),
   TEXCOORD_0:acc(g.uv,'VEC2',5126,2,34962),
   JOINTS_0:acc(g.j,'VEC4',5123,4,34962),
   WEIGHTS_0:acc(g.w,'VEC4',5126,4,34962)
  },indices:acc(g.ix,'SCALAR',5123,1,34963),material:i,mode:4});
 }
 const inv=[];for(const p of world)inv.push(1,0,0,0,0,1,0,0,0,0,1,0,-p[0],-p[1],-p[2],1);
 const ibm=acc(inv,'MAT4',5126,16);
 // A skinned mesh must be a scene root; the skeleton remains in its own root group.
 const nodes=[{name:'SCENE_ROOT',children:[1]}];
 for(let i=0;i<bones.length;i++)nodes.push({name:bones[i][0],translation:bones[i][2],...(bones.some(b=>b[1]===i)?{children:bones.flatMap((b,j)=>b[1]===i?[j+1]:[])}:{})});
 nodes.push({name:mini?'NEXO_SCOUT_MINI_MESH':'NEXO_SCOUT_HERO_MESH',mesh:0,skin:0});
 function quat(axis,angle){const h=angle/2,s=Math.sin(h);return axis==='x'?[s,0,0,Math.cos(h)]:axis==='y'?[0,s,0,Math.cos(h)]:[0,0,s,Math.cos(h)];}
 function animate(name,duration,amp){
  const ts=[0,.125,.25,.375,.5,.625,.75,.875,1].map(x=>x*duration);
  const times=acc(ts,'SCALAR',5126,1,undefined,{min:[0],max:[duration]});
  const samplers=[],channels=[];
  const targets=[[6,'x',1],[9,'x',-1],[11,'x',-1],[13,'x',1],[7,'x',.45],[10,'x',-.45],[4,'y',.16]];
  for(const [idx,axis,scale] of targets){
   const k=acc(ts.flatMap((_,i)=>quat(axis,Math.sin(i/8*Math.PI*2)*amp*scale)),'VEC4',5126,4);
   const n=samplers.length;samplers.push({input:times,output:k,interpolation:'LINEAR'});channels.push({sampler:n,target:{node:idx+1,path:'rotation'}});
  }
  return {name,samplers,channels};
 }
 const animations=[animate('Idle',2.4,.055),animate('Walk',1.0,.52),animate('Run',.60,.80)];
 const gltf={
  asset:{version:'2.0',generator:'Nexo procedural original lowpoly tailored avatar pilot v1'},
  scene:0,scenes:[{nodes:[0,bones.length+1]}],nodes,
  meshes:[{name:mini?'NexusScoutMiniChibiV1':'NexusScoutHeroV1',primitives}],
  skins:[{name:mini?'nexo-mini-pilot-rig':'nexo-humanoid-pilot-rig',inverseBindMatrices:ibm,joints:bones.map((_,i)=>i+1),skeleton:1}],
  materials:colors.map(([name,color,metallic,roughness],i)=>({name,pbrMetallicRoughness:{baseColorFactor:color,metallicFactor:metallic,roughnessFactor:roughness},...([5,9].includes(i)?{emissiveFactor:i===5?[.08,.72,.8]:[.25,.12,.45]}:{})})),
  animations,buffers:[{byteLength:raw.length}],bufferViews:views,accessors,
  extras:{original:true,modelStatus:'pilot-3d-not-production-QA',character:'Nexus Scout',mini,geometry:'Individually assembled tapered, spheroid, box and accessory meshes',conceptId:'chr-nexus-scout-001',licenseReview:'pending'}
 };
 const txt=JSON.stringify(gltf),json=Array.from(txt).map(c=>c.charCodeAt(0));while(json.length%4)json.push(32);
 while(raw.length%4)raw.push(0);
 const bytes=new Uint8Array(28+json.length+raw.length),dv=new DataView(bytes.buffer);
 dv.setUint32(0,0x46546c67,true);dv.setUint32(4,2,true);dv.setUint32(8,bytes.length,true);
 dv.setUint32(12,json.length,true);dv.setUint32(16,0x4e4f534a,true);bytes.set(json,20);
 dv.setUint32(20+json.length,raw.length,true);dv.setUint32(24+json.length,0x004e4942,true);bytes.set(raw,28+json.length);
 return bytes;
};
for(const mini of [false,true]){const path='assets/characters/pilot/nexus-scout-'+(mini?'mini':'full')+'-v1.glb';mkdirSync('assets/characters/pilot',{recursive:true});const data=buildScout(mini);writeFileSync(path,data);console.log(path,data.length+' bytes');}
