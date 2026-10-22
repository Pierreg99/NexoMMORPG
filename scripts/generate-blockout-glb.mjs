// Deterministic, dependency-free procedural SKINNED GLB blockouts. NOT finished character assets.
import {writeFileSync,mkdirSync} from 'node:fs';
const generateGLB=function generateGLB(mini){
const out=[];function align(){while(out.length%4)out.push(0);}function append(bytes){align();const offset=out.length;for(const v of bytes)out.push(v);return {byteOffset:offset,byteLength:bytes.length};}
function floats(a){const b=new Uint8Array(a.length*4),d=new DataView(b.buffer);a.forEach((x,i)=>d.setFloat32(i*4,x,true));return Array.from(b);}
function uint16(a){const b=new Uint8Array(a.length*2),d=new DataView(b.buffer);a.forEach((x,i)=>d.setUint16(i*2,x,true));return Array.from(b);}
const factor=mini?.55:1,headScale=mini?1.5:1;
const boneDefs=[
{name:"Hips",parent:-1,pos:[0,1,0]},
{name:"Spine",parent:0,pos:[0,.47,0]},
{name:"Head",parent:1,pos:[0,.69,0]},
{name:"Arm_L",parent:1,pos:[-.56,.32,0]},
{name:"Leg_L",parent:0,pos:[-.24,-.42,0]},
{name:"Leg_R",parent:0,pos:[.24,-.42,0]},
{name:"Arm_R",parent:1,pos:[.56,.32,0]}
];
const world=boneDefs.map((b,i)=>{const p=b.parent<0?[0,0,0]:null;function calc(j){if(j<0)return [0,0,0];const x=boneDefs[j];const a=calc(x.parent);return a.map((q,k)=>q+x.pos[k]*factor);}return calc(i);});
const verts=[[],[],[],[]], normals=[[],[],[],[]], joints=[[],[],[],[]],weights=[[],[],[],[]],inds=[[],[],[],[]];
function box(mat,joint,x,y,z,dx,dy,dz){
let faces=[
{n:[0,0,1],p:[[0,0,1],[1,0,1],[1,1,1],[0,1,1]]},
{n:[0,0,-1],p:[[1,0,0],[0,0,0],[0,1,0],[1,1,0]]},
{n:[1,0,0],p:[[1,0,1],[1,0,0],[1,1,0],[1,1,1]]},
{n:[-1,0,0],p:[[0,0,0],[0,0,1],[0,1,1],[0,1,0]]},
{n:[0,1,0],p:[[0,1,1],[1,1,1],[1,1,0],[0,1,0]]},
{n:[0,-1,0],p:[[0,0,0],[1,0,0],[1,0,1],[0,0,1]]}
];
for(const f of faces){const at=verts[mat].length/3;for(const p of f.p){verts[mat].push((x+(p[0]-.5)*dx)*factor,(y+(p[1]-.5)*dy)*factor,(z+(p[2]-.5)*dz)*factor);normals[mat].push(...f.n);joints[mat].push(joint,0,0,0);weights[mat].push(1,0,0,0);}inds[mat].push(at,at+1,at+2,at,at+2,at+3);}
}
box(0,1,0,1.64,0,.78,.89,.43);
box(0,3,-.60,1.68,0,.30,.68,.38);
box(0,6,.60,1.68,0,.30,.68,.38);
box(1,4,-.25,.62,0,.32,.8,.38);
box(1,5,.25,.62,0,.32,.8,.38);
box(1,4,-.25,.18,-.07,.36,.20,.51);
box(1,5,.25,.18,-.07,.36,.20,.51);
box(2,2,0,2.24,0,.50*headScale,.53*headScale,.49*headScale);
box(1,2,0,2.53+(mini?.075:0),.025,.53*headScale,.13,.51*headScale);
box(3,1,0,1.62,-.25,.23,.26,.07);
const bv=[],av=[],prims=[];const bufferViews=[],accessors=[];
function accessor(type,data,componentType,components,meta={}){
const bytes=componentType===5126?floats(data):componentType===5123?uint16(data):data;
const b=append(bytes),indexBV=bufferViews.length;bufferViews.push({...b,target:meta.target});
const a={bufferView:indexBV,componentType,count:data.length/components,type, ...meta};delete a.target;
if(meta.min) a.min=meta.min;if(meta.max) a.max=meta.max;
const idx=accessors.length;accessors.push(a);return idx;
}
for(let mat=0;mat<4;mat++){
const count=verts[mat].length/3;
const xs=verts[mat].filter((_,i)=>i%3===0),ys=verts[mat].filter((_,i)=>i%3===1),zs=verts[mat].filter((_,i)=>i%3===2);
const pos=accessor("VEC3",verts[mat],5126,3,{target:34962,min:[Math.min(...xs),Math.min(...ys),Math.min(...zs)],max:[Math.max(...xs),Math.max(...ys),Math.max(...zs)]});
const norm=accessor("VEC3",normals[mat],5126,3,{target:34962});
const joint=accessor("VEC4",joints[mat],5121,4,{target:34962});
const weight=accessor("VEC4",weights[mat],5126,4,{target:34962});
const indices=accessor("SCALAR",inds[mat],5123,1,{target:34963});
prims.push({attributes:{POSITION:pos,NORMAL:norm,JOINTS_0:joint,WEIGHTS_0:weight},indices,material:mat});
}
const ibm=[];
for(const pos of world){ibm.push(1,0,0,0,0,1,0,0,0,0,1,0,-pos[0],-pos[1],-pos[2],1);}
const ibmIdx=accessor("MAT4",ibm,5126,16);
const nodes=[
{name:"ROOT",children:[1,8]},
...boneDefs.map((b,i)=>({name:b.name,translation:b.pos.map(x=>x*factor),children:boneDefs.flatMap((v,j)=>v.parent===i?[j+1]:[])})),
{name:"AVATAR_MESH",mesh:0,skin:0}
];
function quat(x){return [Math.sin(x/2),0,0,Math.cos(x/2)];}
function animation(name,duration,amp){
const tt=[0,duration*.25,duration*.5,duration*.75,duration],timeAcc=accessor("SCALAR",tt,5126,1,{min:[0],max:[duration]}),samplers=[],channels=[];
for(const obj of [{node:4,phase:0},{node:7,phase:Math.PI},{node:5,phase:Math.PI},{node:6,phase:0}]){
const qq=[];tt.forEach((_,i)=>qq.push(...quat(Math.sin(i/4*Math.PI*2+obj.phase)*amp)));
const output=accessor("VEC4",qq,5126,4),idx=samplers.length;samplers.push({input:timeAcc,output,interpolation:"LINEAR"});channels.push({sampler:idx,target:{node:obj.node,path:"rotation"}});
}return {name,samplers,channels};
}
const clips=[animation("Idle",2,.035),animation("Walk",1,.38),animation("Run",.62,.67)];
const gltf={asset:{version:"2.0",generator:"NexoMMORPG skin factory blockout v0.1",copyright:"NexoMMORPG original procedural geometry"},scene:0,scenes:[{nodes:[0]}],nodes,meshes:[{name:mini?"NexoMiniBlockout":"NexoHumanoidBlockout",primitives:prims}],skins:[{name:mini?"nexo-mini-v1":"nexo-humanoid-v1",joints:boneDefs.map((_,i)=>i+1),inverseBindMatrices:ibmIdx,skeleton:1}],materials:[{name:"Armor",pbrMetallicRoughness:{baseColorFactor:[.20,.79,.87,1],metallicFactor:.26,roughnessFactor:.54}},{name:"Fabric",pbrMetallicRoughness:{baseColorFactor:[.17,.28,.48,1],metallicFactor:.08,roughnessFactor:.85}},{name:"Face",pbrMetallicRoughness:{baseColorFactor:[.83,.67,.61,1],metallicFactor:0,roughnessFactor:.94}},{name:"Emblem",pbrMetallicRoughness:{baseColorFactor:[.38,.95,.98,1],metallicFactor:.16,roughnessFactor:.4}}],buffers:[{byteLength:out.length}],bufferViews,accessors,animations:clips,extras:{status:"PROCEDURAL BLOCKOUT ONLY - not production-ready",animations:"Idle Walk Run",source:"Generated by scripts/generate-blockout-glb.mjs",isMini:mini}};
let json=JSON.stringify(gltf),jb=[];for(let i=0;i<json.length;i++)jb.push(json.charCodeAt(i));while(jb.length%4)jb.push(32);align();const bb=out.slice();while(bb.length%4)bb.push(0);
const total=12+8+jb.length+8+bb.length,glb=new Uint8Array(total),dv=new DataView(glb.buffer);
dv.setUint32(0,0x46546c67,true);dv.setUint32(4,2,true);dv.setUint32(8,total,true);
dv.setUint32(12,jb.length,true);dv.setUint32(16,0x4e4f534a,true);glb.set(jb,20);
dv.setUint32(20+jb.length,bb.length,true);dv.setUint32(24+jb.length,0x004e4942,true);glb.set(bb,28+jb.length);
return glb;
};
const outputs=[['assets/characters/base/nexo-humanoid-v1-blockout.glb',false],['assets/characters/base/nexo-mini-v1-blockout.glb',true]];
for(const [path,mini] of outputs){mkdirSync('assets/characters/base',{recursive:true});const data=generateGLB(mini);writeFileSync(path,data);console.log(path,data.length,'bytes');}
