import * as THREE from 'three';
import { GRAPHICS_PROFILES, graphicsProfile } from './graphicsProfiles.mjs';

export const LAKE = Object.freeze({ x: -35, z: -12, radiusX: 10, radiusZ: 16, level: -0.2 });
export function lakeDistance(x, z) { return Math.hypot((x - LAKE.x) / LAKE.radiusX, (z - LAKE.z) / LAKE.radiusZ); }

/** Batched ground cover and a shallow lake outside the playable collision bounds. */
export function createLandscapeDetails(scene, { random, terrainHeight, rockMaterial, softwareRenderer }) {
  const root = new THREE.Group(); root.name = 'Auralis landscape detail'; scene.add(root);
  const transform = new THREE.Object3D(), tint = new THREE.Color();
  const motion = { value: 1 }, time = { value: 0 };
  let quality = 'balanced', rainy = false;
  const pebbles = new THREE.InstancedMesh(new THREE.IcosahedronGeometry(1, 1), rockMaterial, 520);
  for (let i = 0; i < 520; i++) {
    const x = (random() - .5) * 62, z = (random() - .5) * 62;
    transform.position.set(x, terrainHeight(x, z) + .025, z);
    transform.rotation.set(random() * 3, random() * 6, random() * 2);
    const size = .035 + Math.pow(random(), 3) * .18;
    transform.scale.set(size * 1.4, size * .6, size); transform.updateMatrix(); pebbles.setMatrixAt(i, transform.matrix);
    tint.setScalar(.72 + random() * .35); pebbles.setColorAt(i, tint);
  }
  pebbles.receiveShadow = true; root.add(pebbles);

  // Several paired tapered leaflets form each fern frond; one draw call for the understory.
  const positions = [], indices = [];
  function triangle(a, b, c) { const first = positions.length / 3; positions.push(...a, ...b, ...c); indices.push(first, first + 1, first + 2); }
  for (let frond = 0; frond < 7; frond++) {
    const angle = frond / 7 * Math.PI * 2;
    const point = (r, y, offset = 0) => [Math.cos(angle) * r - Math.sin(angle) * offset, y, Math.sin(angle) * r + Math.cos(angle) * offset];
    for (let leaf = 1; leaf <= 9; leaf++) {
      const t = leaf / 10, r = t * .68, y = Math.sin(t * Math.PI * .8) * .52;
      const span = Math.sin(t * Math.PI) * .15;
      for (const sign of [-1, 1]) triangle(point(r - .035, y), point(r + .07, y + .015, span * sign), point(r + .07, y + .025));
    }
  }
  const fernGeometry = new THREE.BufferGeometry();
  fernGeometry.setAttribute('position', new THREE.Float32BufferAttribute(positions, 3)); fernGeometry.setIndex(indices); fernGeometry.computeVertexNormals();
  const fernMaterial = new THREE.MeshStandardMaterial({ color: 0x6e8c41, roughness: .91, side: THREE.DoubleSide });
  fernMaterial.onBeforeCompile = shader => {
    shader.uniforms.nexoTime = time; shader.uniforms.nexoMotion = motion;
    shader.vertexShader = 'uniform float nexoTime; uniform float nexoMotion;\n' + shader.vertexShader;
    shader.vertexShader = shader.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\ntransformed.x+=sin(nexoTime*1.1+instanceMatrix[3].x)*position.y*position.y*.07*nexoMotion;');
  };
  const ferns = new THREE.InstancedMesh(fernGeometry, fernMaterial, 380);
  for (let i = 0; i < 380; i++) {
    let x, z;
    do { x = (random() - .5) * 68; z = (random() - .5) * 68; } while ((Math.abs(x) < 3 && z > -17 && z < 11) || lakeDistance(x, z) < 1.1);
    transform.position.set(x, terrainHeight(x, z), z); transform.rotation.set(0, random() * 6, 0);
    transform.scale.setScalar(.65 + random() * .7); transform.updateMatrix(); ferns.setMatrixAt(i, transform.matrix);
    tint.setHSL(.22 + random() * .06, .28, .27 + random() * .12); ferns.setColorAt(i, tint);
  }
  ferns.receiveShadow = true; root.add(ferns);

  const waterMaterial = new THREE.MeshPhysicalMaterial({ color: 0x315a54, metalness: .12, roughness: .16, clearcoat: 1, clearcoatRoughness: .12, transparent: true, opacity: .91, side: THREE.DoubleSide, depthWrite: false });
  waterMaterial.onBeforeCompile = shader => {
    shader.uniforms.nexoTime = time; shader.uniforms.nexoMotion = motion;
    shader.vertexShader = 'varying vec2 vLake;\n' + shader.vertexShader;
    shader.vertexShader = shader.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvLake=position.xz;');
    shader.fragmentShader = 'uniform float nexoTime; uniform float nexoMotion; varying vec2 vLake;\n' + shader.fragmentShader;
    shader.fragmentShader = shader.fragmentShader.replace('#include <normal_fragment_maps>', `#include <normal_fragment_maps>
      float t=nexoTime*nexoMotion; vec2 p=vLake;
      vec2 wave=vec2(cos(p.x*2.7+p.y*1.3+t*.8),sin(p.y*3.3-p.x*.8+t*.65))*.065;
      wave+=vec2(sin(p.x*7.0+t*1.3),cos(p.y*8.0+t))*.017;
      normal=normalize(mat3(viewMatrix)*vec3(wave.x,1.0,wave.y));`);
  };
  const waterGeometry = new THREE.CircleGeometry(1, 96); waterGeometry.rotateX(-Math.PI / 2);
  const lake = new THREE.Mesh(waterGeometry, waterMaterial);
  lake.position.set(LAKE.x, LAKE.level, LAKE.z); lake.scale.set(LAKE.radiusX, 1, LAKE.radiusZ); root.add(lake);
  const shores = new THREE.InstancedMesh(new THREE.IcosahedronGeometry(1, 2), rockMaterial, 44);
  for (let i = 0; i < 44; i++) {
    const a = i / 44 * Math.PI * 2, r = .98 + random() * .1;
    const x = LAKE.x + Math.cos(a) * LAKE.radiusX * r, z = LAKE.z + Math.sin(a) * LAKE.radiusZ * r;
    transform.position.set(x, terrainHeight(x, z), z); transform.rotation.set(random(), random() * 6, random());
    const s = .3 + random() * .45; transform.scale.set(s * 1.6, s * .7, s); transform.updateMatrix(); shores.setMatrixAt(i, transform.matrix);
  }
  shores.castShadow = shores.receiveShadow = true; root.add(shores);

  // Camera-relative rain is animated in the vertex shader, without per-frame buffer uploads.
  const rainPositions = [], rainSeeds = [];
  for (let i = 0; i < 1000; i++) {
    const x = (random() - .5) * 45, z = (random() - .5) * 45;
    const phase = random();
    rainPositions.push(x, 0, z, x + .035, -.45, z); rainSeeds.push(phase, phase);
  }
  const rainGeometry = new THREE.BufferGeometry(); rainGeometry.setAttribute('position', new THREE.Float32BufferAttribute(rainPositions, 3));
  // Wrap a shared origin so a streak never stretches across the entire rain volume.
  rainGeometry.setAttribute('seed', new THREE.Float32BufferAttribute(rainSeeds, 1));
  const rainMaterial = new THREE.ShaderMaterial({ transparent: true, depthWrite: false,
    uniforms: { nexoTime: time, nexoMotion: motion },
    vertexShader: `uniform float nexoTime; uniform float nexoMotion; attribute float seed;
      void main(){vec3 p=position; p.y+=mod(seed*22.0-nexoTime*nexoMotion*(13.0+seed*4.0),22.0);
        gl_Position=projectionMatrix*modelViewMatrix*vec4(p,1.0);}`,
    fragmentShader: 'void main(){gl_FragColor=vec4(.68,.79,.83,.28);}' });
  const rain = new THREE.LineSegments(rainGeometry, rainMaterial); rain.frustumCulled = false; rain.visible = false; root.add(rain);

  const motePositions = new Float32Array(700 * 3);
  for (let i = 0; i < 700; i++) motePositions.set([(random() - .5) * 55, .3 + random() * 5, (random() - .5) * 55], i * 3);
  const moteGeometry = new THREE.BufferGeometry(); moteGeometry.setAttribute('position', new THREE.BufferAttribute(motePositions, 3));
  const moteMaterial = new THREE.ShaderMaterial({ transparent: true, depthWrite: false, blending: THREE.AdditiveBlending,
    uniforms: { nexoTime: time, nexoMotion: motion, pointScale: { value: 1 } },
    vertexShader: `uniform float nexoTime; uniform float nexoMotion; uniform float pointScale;
      void main(){vec3 p=position; p.x+=sin(nexoTime*.17+position.z)*.3*nexoMotion; p.y+=sin(nexoTime*.3+position.x)*.2*nexoMotion;
      vec4 view=modelViewMatrix*vec4(p,1.0);gl_PointSize=clamp(22.0/-view.z,1.0,3.0)*pointScale;gl_Position=projectionMatrix*view;}`,
    fragmentShader: `void main(){float a=1.0-smoothstep(.08,.5,length(gl_PointCoord-.5));gl_FragColor=vec4(.8,.73,.48,a*.2);}` });
  const motes = new THREE.Points(moteGeometry, moteMaterial); root.add(motes);
  function refresh() {
    const profile = GRAPHICS_PROFILES[quality];
    ferns.count = softwareRenderer ? 35 : (quality === 'hyperreal' || quality === 'cinematic') ? 380 : quality === 'balanced' ? 180 : 45;
    pebbles.count = softwareRenderer ? 80 : quality === 'performance' ? 160 : 520;
    rain.visible = rainy && quality !== 'performance' && !softwareRenderer && motion.value > 0;
    rainGeometry.setDrawRange(0, ((quality === 'hyperreal' || quality === 'cinematic') ? 1000 : 400) * 2);
    motes.visible = !rainy && !softwareRenderer && quality !== 'performance'; moteGeometry.setDrawRange(0, Math.min(profile.particles, moteGeometry.attributes.position.count));
    moteMaterial.uniforms.pointScale.value = Math.min(globalThis.devicePixelRatio || 1, profile.pixelRatio);
  }
  return {
    setQuality(value) { quality = graphicsProfile(value); refresh(); },
    setAtmosphere(preset) { rainy = preset.rain; waterMaterial.color.set(preset.rain ? 0x3e5554 : 0x315a54); refresh(); },
    setReducedMotion(value) { motion.value = value ? 0 : 1; refresh(); },
    update(dt, elapsed, position) { time.value = elapsed; if (position) rain.position.set(position.x, 0, position.z); },
    diagnostics: () => ({ lake: true, ferns: ferns.count, rain: rain.visible, particles: motes.visible ? moteGeometry.drawRange.count : 0 })
  };
}
