import * as THREE from 'three';
import { Sky } from 'three/addons/objects/Sky.js';
import { GRAPHICS_PROFILES, graphicsProfile, inspectGraphics } from './graphicsProfiles.mjs';
import { ATMOSPHERES, atmospherePreset } from './atmospherePresets.mjs';
import { REGION_DEFINITIONS, regionId, terrainHeight, regionObstacles } from '../logic/regionTerrain.mjs';

/** Distinct, walkable heightfields: snow, basalt, dunes, coast, forest, marsh and highlands. */
export function createBiomeEnvironment(scene,renderer,requested,{forceFull=false}={}){
  const id=regionId(requested),def=REGION_DEFINITIONS[id],cap=inspectGraphics(renderer);
  const simplified=!cap.hdr||(cap.software&&!forceFull);
  let seed=8171+Object.keys(REGION_DEFINITIONS).indexOf(id)*137;
  const random=()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296;};
  const pending=[],failures=[],textures=new Map(),loader=new THREE.TextureLoader();
  let quality='balanced',atmosphere=null,environmentTarget=null,texturesReady=false,reducedMotion=false;
  const time={value:0},motion={value:1},contacts=[];
  function texture(asset,channel){
    const key=asset+'-'+channel;if(textures.has(key))return textures.get(key);
    const relative=asset==='fir-needles'||asset==='bark'?'../../assets/textures/auralis/'+key+'.jpg':'../../assets/textures/physical/'+key+'.jpg';
    let finish;pending.push(new Promise(resolve=>{finish=resolve;}));
    const map=loader.load(new URL(relative,import.meta.url).href,finish,undefined,()=>{failures.push(key);finish();});
    map.colorSpace=channel==='diff'||channel==='color'?THREE.SRGBColorSpace:THREE.NoColorSpace;
    map.wrapS=map.wrapT=THREE.RepeatWrapping;map.anisotropy=Math.min(renderer.capabilities.getMaxAnisotropy(),simplified?1:8);
    textures.set(key,map);return map;
  }
  renderer.outputColorSpace=THREE.SRGBColorSpace;renderer.toneMapping=THREE.ACESFilmicToneMapping;renderer.shadowMap.type=THREE.PCFSoftShadowMap;
  scene.fog=new THREE.FogExp2(def.fog,def.type==='marsh'?.019:.008);
  const sky=new Sky();sky.scale.setScalar(2000);sky.material.uniforms.turbidity.value=3;
  if(!simplified)scene.add(sky);else scene.background=new THREE.Color(def.fog);
  const skyScene=new THREE.Scene();skyScene.add(sky.clone());
  const sun=new THREE.DirectionalLight(0xffe3ba,3),ambient=new THREE.HemisphereLight(0xd9e7ed,0x5a5546,1.3);
  sun.castShadow=true;sun.shadow.camera.left=sun.shadow.camera.bottom=-32;sun.shadow.camera.right=sun.shadow.camera.top=32;
  sun.shadow.camera.near=1;sun.shadow.camera.far=180;sun.shadow.normalBias=.045;sun.shadow.bias=-.0001;scene.add(sun,ambient);
  const sample=(x,z)=>terrainHeight(id,x,z);
  const ground=texture(def.ground,'diff'),normal=texture(def.ground,'nor_gl'),rough=texture(def.ground,'rough');
  const cliff=texture('dark_rock_02','diff');
  const soil=simplified?new THREE.MeshLambertMaterial({map:ground}):new THREE.MeshStandardMaterial({map:ground,normalMap:normal,normalScale:new THREE.Vector2(.75,.75),roughnessMap:rough,roughness:.95});
  soil.onBeforeCompile=shader=>{
    shader.uniforms.nexoCliff={value:cliff};
    shader.vertexShader='varying float vSlope; varying vec2 vGroundUV;\n'+shader.vertexShader;
    shader.vertexShader=shader.vertexShader.replace('#include <begin_vertex>','#include <begin_vertex>\nvSlope=1.0-abs(normal.y);vGroundUV=uv;');
    shader.fragmentShader='uniform sampler2D nexoCliff; varying float vSlope; varying vec2 vGroundUV;\n'+shader.fragmentShader;
    shader.fragmentShader=shader.fragmentShader.replace('#include <map_fragment>',`#include <map_fragment>
      float cliffWeight=smoothstep(.12,.46,vSlope);
      diffuseColor.rgb=mix(diffuseColor.rgb,texture2D(nexoCliff,vGroundUV*.65).rgb,cliffWeight);
      ${def.type==='snow'?'diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.88,.93,.96),.14*(1.0-cliffWeight));':''}`);
  };
  const terrainGeometry=new THREE.PlaneGeometry(220,220,160,160);terrainGeometry.rotateX(-Math.PI/2);
  const vertices=terrainGeometry.attributes.position,uv=terrainGeometry.attributes.uv;
  for(let i=0;i<vertices.count;i++){const x=vertices.getX(i),z=vertices.getZ(i);vertices.setY(i,sample(x,z));uv.setXY(i,x/7,z/7);}
  terrainGeometry.computeVertexNormals();const terrain=new THREE.Mesh(terrainGeometry,soil);terrain.receiveShadow=true;terrain.name=id+' heightfield';scene.add(terrain);
  const rockMaterial=simplified?new THREE.MeshLambertMaterial({map:cliff,color:def.type==='desert'?0xcdb18a:0xa0a4a3}):new THREE.MeshStandardMaterial({map:cliff,normalMap:texture('dark_rock_02','nor_gl'),roughnessMap:texture('dark_rock_02','rough'),color:def.type==='desert'?0xcdb18a:0xa0a4a3});
  const rockGeometry=new THREE.IcosahedronGeometry(1,2),rp=rockGeometry.attributes.position;
  for(let i=0;i<rp.count;i++){const x=rp.getX(i),y=rp.getY(i),z=rp.getZ(i),f=1+.1*Math.sin(x*9+z*5)*Math.cos(y*8);rp.setXYZ(i,x*f,y*f,z*f);}
  rockGeometry.computeVertexNormals();
  const obstacles=regionObstacles(id),rockLayout=obstacles.filter(o=>o.kind==='rock');
  for(let i=0;i<64;i++){const angle=i*2.39996,r=34+random()*58;rockLayout.push({x:Math.cos(angle)*r,z:Math.sin(angle)*r,radius:1.5+random()*5,background:true});}
  const rocks=new THREE.InstancedMesh(rockGeometry,rockMaterial,rockLayout.length),transform=new THREE.Object3D();
  for(const [i,o] of rockLayout.entries()){
    transform.position.set(o.x,sample(o.x,o.z)+o.radius*.25,o.z);transform.rotation.set(0,random()*6,.1*random());
    transform.scale.set(o.radius*.86,o.radius*(.6+random()*.6),o.radius*.86);transform.updateMatrix();rocks.setMatrixAt(i,transform.matrix);
  }
  rocks.castShadow=rocks.receiveShadow=true;scene.add(rocks);
  const treeLayout=obstacles.filter(o=>o.kind==='tree');
  for(let i=0;i<(def.trees||0);i++){const a=i*2.39996,r=33+random()*55;treeLayout.push({x:Math.cos(a)*r,z:Math.sin(a)*r,radius:.3});}
  const bark=texture('bark','color');
  const trunks=new THREE.InstancedMesh(new THREE.CylinderGeometry(.08,.33,1,10,2),simplified?new THREE.MeshLambertMaterial({map:bark,color:0x685a46}):new THREE.MeshStandardMaterial({map:bark,color:0x685a46,roughness:.95}),treeLayout.length);
  const foliageOptions={map:texture('fir-needles','color'),alphaMap:texture('fir-needles','alpha'),alphaTest:.45,side:THREE.DoubleSide,color:def.type==='snow'?0xc8d3cf:0x60733e};
  const foliageMaterial=simplified?new THREE.MeshLambertMaterial(foliageOptions):new THREE.MeshStandardMaterial({...foliageOptions,roughness:.95});
  foliageMaterial.onBeforeCompile=shader=>{
    shader.uniforms.nexoTime=time;shader.uniforms.nexoMotion=motion;
    shader.vertexShader='uniform float nexoTime; uniform float nexoMotion;\n'+shader.vertexShader;
    shader.vertexShader=shader.vertexShader.replace('#include <begin_vertex>','#include <begin_vertex>\ntransformed.x+=sin(nexoTime+instanceMatrix[3].x*.2)*(position.y+.5)*.035*nexoMotion;');
  };
  const leafGeometry=new THREE.PlaneGeometry(1,1);const leafUV=leafGeometry.attributes.uv;
  for(let i=0;i<leafUV.count;i++)leafUV.setXY(i,.27+leafUV.getX(i)*.39,.22+leafUV.getY(i)*.38);
  const cards=48,leaves=new THREE.InstancedMesh(leafGeometry,foliageMaterial,treeLayout.length*cards);let leafIndex=0;
  for(const [i,o] of treeLayout.entries()){
    const h=(def.type==='forest'?12:8)+random()*7,y=sample(o.x,o.z);
    transform.position.set(o.x,y+h/2,o.z);transform.rotation.set(0,random()*6,0);transform.scale.set(1,h,1);transform.updateMatrix();trunks.setMatrixAt(i,transform.matrix);
    for(let tier=0;tier<8;tier++)for(let branch=0;branch<6;branch++){
      const a=branch*Math.PI/3+tier*.83,span=h*(.29-tier*.027);
      transform.position.set(o.x+Math.cos(a)*span*.3,y+h*(.24+tier*.09),o.z+Math.sin(a)*span*.3);
      transform.rotation.set(-.12,-a+Math.PI/2,.03*Math.sin(tier));transform.scale.set(span*1.9,span*.9,1);transform.updateMatrix();leaves.setMatrixAt(leafIndex++,transform.matrix);
    }
  }
  trunks.castShadow=trunks.receiveShadow=true;leaves.castShadow=false;scene.add(trunks,leaves);
  if(def.type==='marsh')leaves.visible=false;
  let water=null;
  if(def.water!==undefined||def.type==='volcanic'){
    const lava=def.type==='volcanic';
    const material=new THREE.MeshPhysicalMaterial({color:lava?0x67220a:def.type==='coast'?0x427f88:0x3c4c3f,roughness:lava?.63:.16,metalness:.08,clearcoat:lava?0:1,transparent:!lava,opacity:.92,depthWrite:lava,emissive:lava?0xff3600:0,emissiveIntensity:lava?1.8:0});
    material.onBeforeCompile=shader=>{
      shader.uniforms.nexoTime=time;shader.uniforms.nexoMotion=motion;
      shader.vertexShader='varying vec2 vWaterPosition;\n'+shader.vertexShader;
      shader.vertexShader=shader.vertexShader.replace('#include <begin_vertex>','#include <begin_vertex>\nvWaterPosition=position.xz;');
      shader.fragmentShader='uniform float nexoTime;uniform float nexoMotion;varying vec2 vWaterPosition;\n'+shader.fragmentShader;
      shader.fragmentShader=shader.fragmentShader.replace('#include <normal_fragment_maps>',`#include <normal_fragment_maps>
        float t=nexoTime*nexoMotion;vec2 p=vWaterPosition;vec2 wave=vec2(cos(p.x*1.7+p.y*.6+t*.65),sin(p.y*2.1+t*.8))*.055;
        normal=normalize(mat3(viewMatrix)*vec3(wave.x,1.0,wave.y));nonPerturbedNormal=normal;`);
    };
    const geo=new THREE.PlaneGeometry(lava?30:220,220,1,1);geo.rotateX(-Math.PI/2);
    water=new THREE.Mesh(geo,material);water.position.set(lava?43:0,lava?.15:def.water,0);scene.add(water);
  }
  if(def.type==='astral'||def.type==='snow'){
    const crystals=new THREE.InstancedMesh(new THREE.ConeGeometry(1,1,6),new THREE.MeshPhysicalMaterial({color:def.type==='snow'?0x9fcbd3:0xb0a1cd,roughness:.24,metalness:.15,clearcoat:.7}),32);
    for(let i=0;i<32;i++){
      const a=i*2.39996,r=30+random()*32,x=Math.cos(a)*r,z=Math.sin(a)*r,h=1+random()*6;
      transform.position.set(x,sample(x,z)+h/2,z);transform.rotation.set(.2,random()*6,.15);transform.scale.set(h*.22,h,h*.22);transform.updateMatrix();crystals.setMatrixAt(i,transform.matrix);
    }
    crystals.castShadow=true;scene.add(crystals);
  }
  function setQuality(value){
    quality=graphicsProfile(value);const p=GRAPHICS_PROFILES[quality];
    renderer.setPixelRatio(Math.min(globalThis.devicePixelRatio||1,simplified?1:p.pixelRatio));renderer.shadowMap.enabled=p.shadows&&!simplified;
    if(sun.shadow.mapSize.x!==p.shadowSize){sun.shadow.map?.dispose();sun.shadow.map=null;sun.shadow.mapSize.setScalar(p.shadowSize);}
    const count=Math.min(treeLayout.length,simplified?24:p.trees);trunks.count=count;leaves.count=count*cards;
  }
  function setAtmosphere(value){
    value=atmospherePreset(value);if(atmosphere===value)return;atmosphere=value;const p=ATMOSPHERES[value];
    const direction=new THREE.Vector3().setFromSphericalCoords(1,THREE.MathUtils.degToRad(90-p.elevation),THREE.MathUtils.degToRad(p.azimuth));
    sun.position.copy(direction).multiplyScalar(85);sun.color.set(p.sun);sun.intensity=p.intensity;ambient.intensity=p.ambient*(simplified?1.6:1);renderer.toneMappingExposure=p.exposure;
    scene.fog.color.set(def.fog).lerp(new THREE.Color(p.fog),.3);scene.fog.density=def.type==='marsh'?.019:p.density*.65;
    sky.material.uniforms.sunPosition.value.setFromSphericalCoords(1,THREE.MathUtils.degToRad(90-p.skyElevation),THREE.MathUtils.degToRad(p.azimuth));
    if(simplified)scene.background.copy(scene.fog.color);else{
      const generator=new THREE.PMREMGenerator(renderer),next=generator.fromScene(skyScene,.03,.1,2500);scene.environment=next.texture;scene.environmentIntensity=.6;
      environmentTarget?.dispose();environmentTarget=next;generator.dispose();
    }
  }
  setAtmosphere(def.type==='astral'?'bluehour':'golden');
  const ready=Promise.all(pending).then(()=>{texturesReady=true;});
  return {ready,setQuality,setAtmosphere,sampleHeight:sample,
    setReducedMotion(value){reducedMotion=value;motion.value=value?0:1;},
    diagnostics:()=>({region:id,quality,atmosphere,texturesReady,textureFailures:[...failures],softwareRenderer:cap.software,simplifiedRenderer:simplified,shadowsEnabled:renderer.shadowMap.enabled,reducedMotion,terrainVertices:vertices.count,treeInstances:trunks.count,rockInstances:rocks.count,water:Boolean(water)}),
    addContactShadow(position,radius){
      const canvas=document.createElement('canvas');canvas.width=canvas.height=32;const ctx=canvas.getContext('2d'),g=ctx.createRadialGradient(16,16,0,16,16,16);
      g.addColorStop(0,'rgba(0,0,0,.5)');g.addColorStop(1,'rgba(0,0,0,0)');ctx.fillStyle=g;ctx.fillRect(0,0,32,32);
      const mesh=new THREE.Mesh(new THREE.PlaneGeometry(radius*2,radius*2),new THREE.MeshBasicMaterial({map:new THREE.CanvasTexture(canvas),transparent:true,depthWrite:false}));mesh.rotation.x=-Math.PI/2;scene.add(mesh);contacts.push({mesh,position});
    },
    update(dt,elapsed){time.value=elapsed;for(const {mesh,position} of contacts){mesh.visible=!renderer.shadowMap.enabled;mesh.position.set(position.x,sample(position.x,position.z)+.025,position.z);}}
  };
}
