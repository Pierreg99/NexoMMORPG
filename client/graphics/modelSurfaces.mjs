import * as THREE from 'three';
import { GRAPHICS_PROFILES, graphicsProfile } from './graphicsProfiles.mjs';

// Object-space microstructure also works on the legacy GLBs without UVs.
// No geometry, bones, animation tracks or catalog files are altered.
export function createModelSurfaces({simplified=false}={}) {
  const detail = { value: 1 };
  function enhance(root, category = '') {
    const replacements = new Map();
    root.traverse(object => {
      if (!object.isMesh) return;
      object.castShadow = object.receiveShadow = true;
      const convert = original => {
        if(simplified&&original?.isMeshStandardMaterial){
          if(replacements.has(original))return replacements.get(original);
          const material=new THREE.MeshLambertMaterial({color:original.color,map:original.map,emissive:original.emissive,emissiveMap:original.emissiveMap,emissiveIntensity:original.emissiveIntensity,transparent:original.transparent,opacity:original.opacity,alphaTest:original.alphaTest,side:original.side});
          material.userData={...original.userData,nexoSurface:true};replacements.set(original,material);return material;
        }
        if (original?.userData.nexoAuthoredPBR) { original.userData.nexoSurface = true; return original; }
        if (!original?.isMeshStandardMaterial || original.userData.nexoSurface) return original;
        if (replacements.has(original)) return replacements.get(original);
        const name = original.name.toLowerCase();
        const kind = /eye/.test(name) ? 7 : /hair/.test(name) ? 6 : /hide|scale/.test(name) ? 1 : /fabric|shirt|cape|secondary/.test(name) ? 2 : /skin|face/.test(name) ? 3 : /armor|metal|trim|gold|horn|boot/.test(name) ? 4 : /membrane|wing/.test(name) ? 5 : category === 'creature' ? 1 : 2;
        const relief = [0, .004, .001, .0001, .0006, .0008, .0004, 0][kind];
        const material = original.isMeshPhysicalMaterial ? original.clone() : new THREE.MeshPhysicalMaterial();
        if (!original.isMeshPhysicalMaterial) THREE.MeshStandardMaterial.prototype.copy.call(material, original);
        material.userData = { ...material.userData, nexoSurface: true };
        material.color.lerp(new THREE.Color().setScalar(material.color.getHSL({}).l), 0.08);
        if (kind === 1) { material.roughness = 0.52; material.clearcoat = 0.22; material.clearcoatRoughness = 0.38; }
        if (kind === 2) { material.roughness = 0.92; material.metalness = 0; material.sheen = 0.28; material.sheenColor.copy(material.color); material.sheenRoughness = 0.8; }
        if (kind === 3) { material.roughness = 0.68; material.metalness = 0; material.clearcoat = 0.08; }
        if (kind === 4) { material.metalness = /gold|metal|armor|trim/.test(name) ? 0.72 : 0.12; material.roughness = 0.36; material.clearcoat = 0.18; }
        if (kind === 5) { material.roughness = 0.61; material.sheen = 0.35; material.sheenColor.copy(material.color); }
        if (kind === 6) { material.roughness = 0.72; material.metalness = 0; }
        if (kind === 7) { material.roughness = 0.14; material.clearcoat = 1; }
        material.onBeforeCompile = shader => {
          shader.uniforms.nexoDetail = detail;
          shader.vertexShader = 'varying vec3 vNexoSurface;\n' + shader.vertexShader;
          shader.vertexShader = shader.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvNexoSurface = position;');
          shader.fragmentShader = `uniform float nexoDetail; varying vec3 vNexoSurface;
            float nexoSurface(vec3 p){
              ${kind === 1 ? `vec2 q=p.xy*30.0; q.x+=mod(floor(q.y),2.0)*.5; vec2 f=fract(q)-.5;
                float edge=length(f*vec2(1.0,.72)); float aa=max(length(fwidth(q)),.025);
                return mix(.5,1.0-smoothstep(.25,.49,edge),1.0-smoothstep(.2,1.2,aa));` : kind === 2 ? `vec3 q=p*220.0; vec3 a=abs(sin(q*3.14159)); float aa=smoothstep(.12,.6,max(length(dFdx(q)),length(dFdy(q))));
                return mix((a.x+a.y+a.z)/3.0,.5,aa);` : kind === 7 ? 'return .5;' : `vec3 q=p*${kind === 3 ? '1200.0' : kind === 6 ? '900.0' : '650.0'};
                float aa=1.0-smoothstep(.2,1.2,max(length(dFdx(q)),length(dFdy(q))));
                return .5+sin(q.x)*sin(q.y*.91)*sin(q.z*1.13)*.2*aa;`}
            }\n` + shader.fragmentShader;
          shader.fragmentShader = shader.fragmentShader.replace('#include <color_fragment>', `#include <color_fragment>
            float nexoHeight = .5;
            if(nexoDetail > 0.0) { nexoHeight=nexoSurface(vNexoSurface);
              diffuseColor.rgb *= mix(1.0, .86 + nexoHeight * .2, nexoDetail); }`);
          shader.fragmentShader = shader.fragmentShader.replace('#include <roughnessmap_fragment>', '#include <roughnessmap_fragment>\nroughnessFactor=clamp(roughnessFactor+(nexoHeight-.5)*.18*nexoDetail,.12,1.0);');
          shader.fragmentShader = shader.fragmentShader.replace('#include <normal_fragment_maps>', `#include <normal_fragment_maps>
            vec3 nx=dFdx(-vViewPosition), ny=dFdy(-vViewPosition);
            vec3 rx=cross(ny,normal), ry=cross(normal,nx); float det=dot(nx,rx);
            if(abs(det)>1e-8) normal=normalize(abs(det)*normal-sign(det)*(dFdx(nexoHeight)*rx+dFdy(nexoHeight)*ry)*${relief.toFixed(4)}*nexoDetail);`);
        };
        material.customProgramCacheKey = () => 'nexo-surface-v1-' + kind;
        replacements.set(original, material);
        return material;
      };
      object.material = Array.isArray(object.material) ? object.material.map(convert) : convert(object.material);
    });
    for (const original of replacements.keys()) original.dispose();
    return replacements.size;
  }
  return { enhance, setQuality: value => { const p = GRAPHICS_PROFILES[graphicsProfile(value)]; detail.value = Math.min(1.5, p.detail); } };
}
