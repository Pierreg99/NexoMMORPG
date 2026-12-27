import * as THREE from 'three';
import { Sky } from 'three/addons/objects/Sky.js';
import { AURALIS_TREES } from '../logic/auralisSlice.mjs';
import { GRAPHICS_PROFILES, graphicsProfile, inspectGraphics } from './graphicsProfiles.mjs';
import { ATMOSPHERES, atmospherePreset } from './atmospherePresets.mjs';
import { createLandscapeDetails, lakeDistance } from './landscapeDetails.mjs';

export const AURALIS_GRAPHICS_PROFILES = GRAPHICS_PROFILES;

/** Physically based scenery; the walkable area stays flat to match the solo rules. */
export function createAuralisEnvironment(scene, renderer, { forceFull = false } = {}) {
  let seed = 71329;
  const random = () => { seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0; return seed / 4294967296; };
  const pending = [], failures = [];
  const contactShadows = [];
  let texturesReady = false, quality = 'balanced', atmosphere = 'golden', reducedMotion = false, appliedAtmosphere = false;
  const loader = new THREE.TextureLoader();
  const capabilities = inspectGraphics(renderer), detectedSoftwareRenderer = capabilities.software;
  const softwareRenderer = !capabilities.hdr || (detectedSoftwareRenderer && !forceFull);
  const anisotropy = softwareRenderer ? 1 : Math.min(renderer.capabilities.getMaxAnisotropy(), 8);
  function texture(name, srgb = false, repeat = 1) {
    let finish;
    pending.push(new Promise(resolve => { finish = resolve; }));
    const map = loader.load(new URL('../../assets/textures/auralis/' + name, import.meta.url).href,
      () => finish(), undefined, () => { failures.push(name); finish(); });
    map.colorSpace = srgb ? THREE.SRGBColorSpace : THREE.NoColorSpace;
    map.wrapS = map.wrapT = THREE.RepeatWrapping;
    map.repeat.setScalar(repeat);
    map.anisotropy = anisotropy;
    return map;
  }
  renderer.outputColorSpace = THREE.SRGBColorSpace;
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 0.92;
  renderer.shadowMap.type = softwareRenderer ? THREE.VSMShadowMap : THREE.PCFSoftShadowMap;
  scene.fog = new THREE.FogExp2(0xa7b5ae, 0.018);

  const sky = new Sky();
  sky.scale.setScalar(1000);
  const cloudCover = { value: .35 }, cloudColor = { value: new THREE.Color(0xd8ddd7) };
  sky.material.uniforms.nexoCloudCover = cloudCover; sky.material.uniforms.nexoCloudColor = cloudColor;
  sky.material.fragmentShader = `uniform float nexoCloudCover; uniform vec3 nexoCloudColor;
    float cloudHash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
    float cloudNoise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
      return mix(mix(cloudHash(i),cloudHash(i+vec2(1,0)),f.x),mix(cloudHash(i+vec2(0,1)),cloudHash(i+vec2(1,1)),f.x),f.y);}
    float cloudFBM(vec2 p){return cloudNoise(p)*.5+cloudNoise(p*2.03)*.25+cloudNoise(p*4.07)*.125+cloudNoise(p*8.13)*.0625;}
    ` + sky.material.fragmentShader;
  sky.material.fragmentShader = sky.material.fragmentShader.replace('gl_FragColor = vec4( retColor, 1.0 );', `
    vec3 cloudRay=normalize(vWorldPosition);
    vec2 cloudUV=cloudRay.xz/max(cloudRay.y+.16,.12)*1.9;
    float cloudField=cloudFBM(cloudUV+vec2(13.2,8.1));
    float clouds=smoothstep(.57-nexoCloudCover*.25,.78-nexoCloudCover*.35,cloudField);
    clouds*=smoothstep(.025,.2,cloudRay.y);
    retColor=mix(retColor,nexoCloudColor*(.7+cloudField*.5),clouds*.9);
    gl_FragColor=vec4(retColor,1.0);`);
  sky.material.uniforms.turbidity.value = 7;
  sky.material.uniforms.rayleigh.value = 1.35;
  sky.material.uniforms.mieCoefficient.value = 0.004;
  sky.material.uniforms.mieDirectionalG.value = 0.82;
  const sunDirection = new THREE.Vector3().setFromSphericalCoords(1, THREE.MathUtils.degToRad(72), THREE.MathUtils.degToRad(215));
  sky.material.uniforms.sunPosition.value.copy(sunDirection);
  if (softwareRenderer) scene.background = new THREE.Color(0xa7b5ae);
  else scene.add(sky);
  const environmentScene = new THREE.Scene();
  environmentScene.add(sky.clone());
  let environment = null;
  scene.environmentIntensity = 0.7;

  const hemisphere = new THREE.HemisphereLight(0xd7e5e8, 0x625c45, 1.1); scene.add(hemisphere);
  const sunlight = new THREE.DirectionalLight(0xffdfb2, 2.4);
  sunlight.position.copy(sunDirection).multiplyScalar(70);
  sunlight.castShadow = true;
  sunlight.shadow.camera.left = sunlight.shadow.camera.bottom = -32;
  sunlight.shadow.camera.right = sunlight.shadow.camera.top = 32;
  sunlight.shadow.camera.near = 1;
  sunlight.shadow.camera.far = 140;
  sunlight.shadow.normalBias = 0.045;
  sunlight.shadow.bias = -0.00015;
  sunlight.shadow.radius = 4;
  sunlight.shadow.blurSamples = 8;
  scene.add(sunlight);

  const groundColor = texture('forest-ground-color.jpg', true, 44);
  const groundNormal = texture('forest-ground-normal.jpg', false, 44);
  const groundRoughness = texture('forest-ground-roughness.jpg', false, 44);
  const stoneColor = texture('stone-color.jpg', true);
  const stoneNormal = texture('stone-normal.jpg');
  const stoneRoughness = texture('stone-roughness.jpg');
  const barkColor = texture('bark-color.jpg', true, 2);
  const barkNormal = texture('bark-normal.jpg', false, 2);
  const barkRoughness = texture('bark-roughness.jpg', false, 2);
  const needleColor = texture('fir-needles-color.jpg', true);
  const needleAlpha = texture('fir-needles-alpha.jpg');
  const terrainHeight = (x, z) => -0.045 + Math.max(0, Math.hypot(x, z) - 36) *
    (0.07 + 0.065 * Math.sin(x * 0.07 + z * 0.05)) + 0.012 * Math.sin(x * 2.3) * Math.cos(z * 1.7)
    - (1 - THREE.MathUtils.smoothstep(lakeDistance(x, z), .78, 1.08)) * 1.3;
  const terrainGeometry = new THREE.PlaneGeometry(220, 220, 150, 150);
  terrainGeometry.rotateX(-Math.PI / 2);
  const terrainPositions = terrainGeometry.attributes.position;
  for (let i = 0; i < terrainPositions.count; i++) terrainPositions.setY(i, terrainHeight(terrainPositions.getX(i), terrainPositions.getZ(i)));
  terrainGeometry.computeVertexNormals();
  const terrainMaterial = softwareRenderer ? new THREE.MeshLambertMaterial({ color: 0xa6ad86, map: groundColor }) : new THREE.MeshStandardMaterial({
    color: 0xa6ad86, map: groundColor, normalMap: groundNormal,
    normalScale: new THREE.Vector2(0.8, 0.8), roughnessMap: groundRoughness, roughness: 1
  });
  const terrain = new THREE.Mesh(terrainGeometry, terrainMaterial);
  // Broad variation breaks the repeated ground pattern; detail maps retain close-up relief.
  const wetness = { value: 0 };
  terrainMaterial.onBeforeCompile = shader => {
    shader.uniforms.nexoWetness = wetness;
    shader.vertexShader = 'varying vec3 vTerrain;\n' + shader.vertexShader;
    shader.vertexShader = shader.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvTerrain=position;');
    shader.fragmentShader = 'varying vec3 vTerrain; uniform float nexoWetness;\n' + shader.fragmentShader;
    shader.fragmentShader = shader.fragmentShader.replace('#include <color_fragment>', `#include <color_fragment>
      float macro=.92+.08*sin(vTerrain.x*.39+sin(vTerrain.z*.21))+.06*cos(vTerrain.z*.63-vTerrain.x*.22);
      diffuseColor.rgb*=macro*(1.0-nexoWetness*.25);`);
    if (!softwareRenderer) shader.fragmentShader = shader.fragmentShader.replace('#include <roughnessmap_fragment>', '#include <roughnessmap_fragment>\nroughnessFactor=mix(roughnessFactor,max(.18,roughnessFactor*.35),nexoWetness);');
  };
  terrain.receiveShadow = true;
  scene.add(terrain);

  // An irregular stone trail replaces the flat rectangular blockout.
  const pathPositions = [], pathUV = [], pathIndices = [];
  for (let i = 0; i <= 36; i++) {
    const t = i / 36, z = 9 - t * 25, center = Math.sin(t * Math.PI * 1.5) * 0.55;
    const width = 1.65 + Math.sin(i * 2.31) * 0.14;
    pathPositions.push(center - width, -0.012, z, center + width, -0.012, z);
    pathUV.push(0, t * 7, 1.2, t * 7);
    if (i < 36) { const n = i * 2; pathIndices.push(n, n + 1, n + 2, n + 1, n + 3, n + 2); }
  }
  const pathGeometry = new THREE.BufferGeometry();
  pathGeometry.setAttribute('position', new THREE.Float32BufferAttribute(pathPositions, 3));
  pathGeometry.setAttribute('uv', new THREE.Float32BufferAttribute(pathUV, 2));
  pathGeometry.setIndex(pathIndices); pathGeometry.computeVertexNormals();
  const pathMaterial = softwareRenderer ? new THREE.MeshLambertMaterial({ map: stoneColor, color: 0xa49e88 }) : new THREE.MeshStandardMaterial({ map: stoneColor, normalMap: stoneNormal, normalScale: new THREE.Vector2(.65, .65), roughnessMap: stoneRoughness, color: 0xa49e88, roughness: 0.96 });
  pathMaterial.transparent = true; pathMaterial.depthWrite = false;
  pathMaterial.onBeforeCompile = shader => {
    shader.vertexShader = 'varying vec2 vTrail;\n' + shader.vertexShader;
    shader.vertexShader = shader.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvTrail=uv;');
    shader.fragmentShader = 'varying vec2 vTrail;\n' + shader.fragmentShader;
    shader.fragmentShader = shader.fragmentShader.replace('#include <color_fragment>', `#include <color_fragment>
      float edge=vTrail.x+sin(vTrail.y*42.0)*.022+sin(vTrail.y*117.0)*.012;
      diffuseColor.a*=smoothstep(0.0,.14,edge)*(1.0-smoothstep(1.06,1.2,edge));`);
  };
  const path = new THREE.Mesh(pathGeometry, pathMaterial);
  path.receiveShadow = true; scene.add(path);

  // Photographic needle cards are batched; opaque crown proxies keep shadows affordable.
  const foliageOptions = { map: needleColor, alphaMap: needleAlpha, alphaTest: 0.45, side: THREE.DoubleSide, alphaToCoverage: true };
  const foliageMaterial = softwareRenderer ? new THREE.MeshLambertMaterial(foliageOptions) : new THREE.MeshStandardMaterial({ ...foliageOptions, roughness: 0.92 });
  const treeLayout = AURALIS_TREES.map(tree => ({ ...tree, height: 7 + random() * 4 }));
  for (let i = 0; i < 200; i++) {
    const angle = i * 2.399, radius = 34 + random() * 49;
    const x = Math.cos(angle) * radius, z = Math.sin(angle) * radius;
    if (lakeDistance(x, z) > 1.15) treeLayout.push({ x, z, height: 8 + random() * 10 });
  }
  const trunkGeometry = new THREE.CylinderGeometry(0.07, 0.29, 1, 9, 3); trunkGeometry.translate(0, 0.5, 0);
  const trunks = new THREE.InstancedMesh(trunkGeometry, softwareRenderer ? new THREE.MeshLambertMaterial({ map: barkColor, color: 0xaaa18c }) : new THREE.MeshStandardMaterial({ map: barkColor, normalMap: barkNormal, normalScale: new THREE.Vector2(.65, .65), roughnessMap: barkRoughness, color: 0xaaa18c, roughness: 0.95 }), treeLayout.length);
  const foliageGeometry = new THREE.PlaneGeometry(1, 1);
  // Select one needle cluster from the source atlas, excluding its opaque bark strips.
  const foliageUV = foliageGeometry.attributes.uv;
  for (let i = 0; i < foliageUV.count; i++) foliageUV.setXY(i, 0.27 + foliageUV.getX(i) * 0.39, 0.22 + foliageUV.getY(i) * 0.38);
  const tiers = softwareRenderer ? 7 : 10, branches = softwareRenderer ? 5 : 9, cardsPerTree = tiers * branches;
  const foliage = new THREE.InstancedMesh(foliageGeometry, foliageMaterial, treeLayout.length * cardsPerTree);
  const crownShadows = new THREE.InstancedMesh(new THREE.ConeGeometry(1, 1, 8), new THREE.MeshBasicMaterial({ colorWrite: false, depthWrite: false }), treeLayout.length);
  const transform = new THREE.Object3D(); let leafIndex = 0;
  for (const [index, tree] of treeLayout.entries()) {
    const base = terrainHeight(tree.x, tree.z), height = tree.height;
    transform.position.set(tree.x, base, tree.z); transform.rotation.set(0, random() * 6, 0); transform.scale.set(1, height, 1);
    transform.updateMatrix(); trunks.setMatrixAt(index, transform.matrix);
    transform.position.set(tree.x, base + height * 0.6, tree.z); transform.scale.set(height * 0.25, height * 0.75, height * 0.25);
    transform.updateMatrix(); crownShadows.setMatrixAt(index, transform.matrix);
    for (let tier = 0; tier < tiers; tier++) for (let branch = 0; branch < branches; branch++) {
      const angle = branch / branches * Math.PI * 2 + tier * 0.83;
      const span = height * (0.32 - tier / (tiers - 1) * 0.204);
      transform.position.set(tree.x + Math.cos(angle) * span * 0.34, base + height * (0.28 + tier / (tiers - 1) * 0.63), tree.z + Math.sin(angle) * span * 0.34);
      transform.rotation.set(-0.16 + random() * 0.25, -angle + Math.PI / 2, random() * 0.15 - 0.075);
      transform.scale.set(span * 1.9, span * 0.85, 1); transform.updateMatrix(); foliage.setMatrixAt(leafIndex++, transform.matrix);
    }
  }
  trunks.castShadow = trunks.receiveShadow = true; foliage.receiveShadow = false; crownShadows.castShadow = true;
  scene.add(trunks, foliage, crownShadows);

  const bladeGeometry = new THREE.BufferGeometry();
  bladeGeometry.setAttribute('position', new THREE.Float32BufferAttribute([-0.028, 0, 0, 0.028, 0, 0, -0.014, 0.42, 0.025, 0.014, 0.42, 0.025, 0.028, 0.8, 0.08], 3));
  bladeGeometry.setIndex([0, 1, 2, 1, 3, 2, 2, 3, 4]); bladeGeometry.computeVertexNormals();
  const grassMaterial = softwareRenderer ? new THREE.MeshLambertMaterial({ color: 0x82935a, side: THREE.DoubleSide }) : new THREE.MeshStandardMaterial({ color: 0x82935a, side: THREE.DoubleSide, roughness: 1 });
  const wind = { value: 0 };
  grassMaterial.onBeforeCompile = shader => {
    shader.uniforms.auralisWind = wind;
    shader.vertexShader = 'uniform float auralisWind;\n' + shader.vertexShader;
    shader.vertexShader = shader.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\n#ifdef USE_INSTANCING\ntransformed.x += sin(auralisWind + instanceMatrix[3].x * 0.4 + instanceMatrix[3].z * 0.2) * position.y * position.y * 0.10;\n#endif');
  };
  foliageMaterial.onBeforeCompile = shader => {
    shader.uniforms.auralisWind = wind;
    shader.vertexShader = 'uniform float auralisWind;\n' + shader.vertexShader;
    shader.vertexShader = shader.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\ntransformed.x+=sin(auralisWind*.7+instanceMatrix[3].x*.2+instanceMatrix[3].z*.3)*(position.y+.5)*.045;');
  };
  const maxGrass = Math.max(GRAPHICS_PROFILES.hyperreal?.grass || 0, GRAPHICS_PROFILES.cinematic.grass);
  const grass = new THREE.InstancedMesh(bladeGeometry, grassMaterial, maxGrass);
  const tint = new THREE.Color();
  for (let i = 0; i < maxGrass; i++) {
    let x, z;
    do { x = (random() - 0.5) * 65; z = (random() - 0.5) * 65; } while ((Math.abs(x) < 2.3 && z < 10 && z > -17) || lakeDistance(x, z) < 1.08);
    transform.position.set(x, terrainHeight(x, z), z);
    transform.rotation.set(0, random() * Math.PI * 2, 0);
    const height = 0.25 + random() * 0.55; transform.scale.set(0.65 + random(), height, 1);
    transform.updateMatrix(); grass.setMatrixAt(i, transform.matrix);
    tint.setHSL(0.18 + random() * 0.08, 0.21 + random() * 0.22, 0.37 + random() * 0.2); grass.setColorAt(i, tint);
  }
  scene.add(grass);

  const rockMaterial = softwareRenderer ? new THREE.MeshLambertMaterial({ map: stoneColor, color: 0x858a7d }) : new THREE.MeshStandardMaterial({ map: stoneColor, normalMap: stoneNormal, normalScale: new THREE.Vector2(.9, .9), roughnessMap: stoneRoughness, color: 0x858a7d, roughness: 0.94 });
  const rockGeometry = new THREE.DodecahedronGeometry(1, 2);
  const rockVertices = rockGeometry.attributes.position;
  for (let i = 0; i < rockVertices.count; i++) {
    const x = rockVertices.getX(i), y = rockVertices.getY(i), z = rockVertices.getZ(i);
    const variation = 0.92 + 0.12 * Math.sin(x * 7 + z * 5) * Math.cos(y * 9);
    rockVertices.setXYZ(i, x * variation, y * variation, z * variation);
  }
  rockGeometry.computeVertexNormals();
  for (let i = 0; i < 30; i++) {
    const angle = i * 2.399, radius = 37 + random() * 52, x = Math.cos(angle) * radius, z = Math.sin(angle) * radius;
    const rock = new THREE.Mesh(rockGeometry, rockMaterial);
    rock.position.set(x, terrainHeight(x, z) - 0.3, z); rock.scale.set(1.5 + random() * 4, 1.1 + random() * 4, 1.5 + random() * 4);
    rock.rotation.set(random(), random() * 6, random() * 0.4); rock.castShadow = rock.receiveShadow = true; scene.add(rock);
  }
  const ridgePositions = [], ridgeUV = [], ridgeIndices = [], ridgeSegments = 192;
  for (let band = 0; band <= 9; band++) for (let i = 0; i <= ridgeSegments; i++) {
    const angle = i / ridgeSegments * Math.PI * 2, radius = 65 + band * 11;
    const x = Math.cos(angle) * radius, z = Math.sin(angle) * radius;
    const ridge = 13 + Math.sin(angle * 3) * 6 + Math.sin(angle * 7 + 1) * 4 + Math.sin(angle * 13) * 2;
    const elevation = ridge * Math.pow(Math.sin(band / 9 * Math.PI), 0.9);
    ridgePositions.push(x, terrainHeight(x, z) + elevation, z); ridgeUV.push(i / ridgeSegments * 12, band * 0.6);
    if (band < 9 && i < ridgeSegments) {
      const a = band * (ridgeSegments + 1) + i, c = a + ridgeSegments + 1;
      ridgeIndices.push(a, a + 1, c, a + 1, c + 1, c);
    }
  }
  const ridgeGeometry = new THREE.BufferGeometry();
  ridgeGeometry.setAttribute('position', new THREE.Float32BufferAttribute(ridgePositions, 3));
  ridgeGeometry.setAttribute('uv', new THREE.Float32BufferAttribute(ridgeUV, 2));
  ridgeGeometry.setIndex(ridgeIndices); ridgeGeometry.computeVertexNormals();
  const ridgeMaterial = rockMaterial.clone(); ridgeMaterial.color.set(0x768477);
  scene.add(new THREE.Mesh(ridgeGeometry, ridgeMaterial));
  const details = createLandscapeDetails(scene, { random, terrainHeight, rockMaterial, softwareRenderer });

  const arch = new THREE.Mesh(new THREE.TorusGeometry(1.78, 0.25, 12, 80), rockMaterial);
  arch.position.set(0, 2.1, -13); arch.castShadow = arch.receiveShadow = true; scene.add(arch);
  const portal = new THREE.Mesh(new THREE.TorusGeometry(1.51, 0.025, 8, 96), new THREE.MeshStandardMaterial({ color: 0xceefff, emissive: 0x6bd3e5, emissiveIntensity: 3, metalness: 0.5, roughness: 0.22 }));
  portal.position.copy(arch.position); portal.position.z += 0.1; scene.add(portal);
  const portalMaterial = new THREE.ShaderMaterial({
    uniforms: { time: { value: 0 }, power: { value: 0.6 } }, transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending,
    vertexShader: 'varying vec2 portalUV; void main(){portalUV=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.0);}',
    fragmentShader: 'varying vec2 portalUV; uniform float time; uniform float power; void main(){vec2 p=portalUV*2.0-1.0;float r=length(p);if(r>1.0)discard;float angle=atan(p.y,p.x);float wave=sin(r*34.0-time*1.7+sin(angle*5.0+time)*0.6)*0.5+0.5;float edge=pow(r,4.0);float glow=(edge*0.7+wave*0.14)*(1.0-smoothstep(0.91,1.0,r));gl_FragColor=vec4(vec3(0.25,0.67,0.82)*(glow+0.1)*power,glow*0.6);}'
  });
  const portalVeil = new THREE.Mesh(new THREE.CircleGeometry(1.48, 80), portalMaterial); portalVeil.position.copy(portal.position); scene.add(portalVeil);
  const portalLight = new THREE.PointLight(0x9de4f5, 8, 9, 2); portalLight.position.set(0, 1.6, -11.9); scene.add(portalLight);

  function setQuality(requested) {
    quality = graphicsProfile(requested);
    const profile = AURALIS_GRAPHICS_PROFILES[quality];
    renderer.setPixelRatio(Math.min(devicePixelRatio || 1, softwareRenderer ? 1 : profile.pixelRatio));
    renderer.shadowMap.enabled = profile.shadows && !softwareRenderer;
    const shadowSize = softwareRenderer ? 512 : profile.shadowSize;
    if (sunlight.shadow.mapSize.x !== shadowSize) {
      sunlight.shadow.mapSize.setScalar(shadowSize);
      if (sunlight.shadow.map) { sunlight.shadow.map.dispose(); sunlight.shadow.map = null; }
      if (sunlight.shadow.mapPass) { sunlight.shadow.mapPass.dispose(); sunlight.shadow.mapPass = null; }
    }
    grass.count = softwareRenderer ? Math.min(profile.grass, 700) : profile.grass;
    trunks.count = crownShadows.count = softwareRenderer ? AURALIS_TREES.length : Math.min(treeLayout.length, profile.trees);
    foliage.count = trunks.count * cardsPerTree;
    const ultraOrCinematic = quality === 'cinematic' || quality === 'hyperreal';
    grass.receiveShadow = !softwareRenderer && ultraOrCinematic;
    foliage.castShadow = !softwareRenderer && ultraOrCinematic;
    crownShadows.castShadow = !foliage.castShadow;
    crownShadows.visible = renderer.shadowMap.enabled && crownShadows.castShadow;
    details.setQuality(quality);
    scene.traverse(object => {
      if (object.isMesh) for (const material of Array.isArray(object.material) ? object.material : [object.material]) material.needsUpdate = true;
    });
  }
  function setAtmosphere(requested) {
    const nextAtmosphere = atmospherePreset(requested);
    if (appliedAtmosphere && atmosphere === nextAtmosphere) return;
    atmosphere = nextAtmosphere; appliedAtmosphere = true; const preset = ATMOSPHERES[atmosphere];
    sunDirection.setFromSphericalCoords(1, THREE.MathUtils.degToRad(90 - preset.elevation), THREE.MathUtils.degToRad(preset.azimuth));
    sunlight.position.copy(sunDirection).multiplyScalar(70); sunlight.color.set(preset.sun); sunlight.intensity = preset.intensity;
    hemisphere.intensity = preset.ambient * (softwareRenderer ? 1.8 : 1); hemisphere.color.set(atmosphere === 'bluehour' ? 0x7897c7 : 0xd7e5e8);
    scene.fog.color.set(preset.fog); scene.fog.density = preset.density;
    renderer.toneMappingExposure = preset.exposure; wetness.value = preset.wetness;
    if (!softwareRenderer) pathMaterial.roughness = 0.96 - preset.wetness * .65;
    const skyDirection = new THREE.Vector3().setFromSphericalCoords(1, THREE.MathUtils.degToRad(90 - preset.skyElevation), THREE.MathUtils.degToRad(preset.azimuth));
    sky.material.uniforms.sunPosition.value.copy(skyDirection);
    sky.material.uniforms.turbidity.value = preset.rain ? 16 : 4;
    cloudCover.value = preset.rain ? .95 : .35;
    cloudColor.value.set(atmosphere === 'bluehour' ? 0x526681 : preset.rain ? 0x9faeaf : 0xd8ddd7);
    if (softwareRenderer) scene.background.copy(scene.fog.color);
    else {
      const pmrem = new THREE.PMREMGenerator(renderer);
      const next = pmrem.fromScene(environmentScene, 0.03, .1, 2000);
      scene.environment = next.texture; environment?.dispose(); environment = next; pmrem.dispose();
    }
    details.setAtmosphere(preset);
  }
  setAtmosphere('golden');
  const ready = Promise.all(pending).then(() => { texturesReady = true; });
  return {
    ready, setQuality, setAtmosphere,
    setReducedMotion(value) { reducedMotion = value; details.setReducedMotion(value); },
    diagnostics: () => ({ quality, atmosphere, reducedMotion, texturesReady, textureFailures: [...failures], grassInstances: grass.count, softwareRenderer: detectedSoftwareRenderer, simplifiedRenderer: softwareRenderer, shadowsEnabled: renderer.shadowMap.enabled, shadowMapSize: sunlight.shadow.mapSize.x, ...details.diagnostics() }),
    addContactShadow(position, radius) {
      const canvas = document.createElement('canvas'); canvas.width = canvas.height = 64;
      const context = canvas.getContext('2d'), gradient = context.createRadialGradient(32, 32, 1, 32, 32, 32);
      gradient.addColorStop(0, 'rgba(0,0,0,.65)'); gradient.addColorStop(0.45, 'rgba(0,0,0,.35)'); gradient.addColorStop(1, 'rgba(0,0,0,0)');
      context.fillStyle = gradient; context.fillRect(0, 0, 64, 64);
      const shadow = new THREE.Mesh(new THREE.PlaneGeometry(radius * 2, radius * 2), new THREE.MeshBasicMaterial({ map: new THREE.CanvasTexture(canvas), transparent: true, depthWrite: false, opacity: 0.7 }));
      shadow.rotation.x = -Math.PI / 2; shadow.position.set(position.x, -0.005, position.z);
      scene.add(shadow); contactShadows.push({ shadow, position });
    },
    update(dt, time, questAccepted, position) {
      for (const { shadow, position } of contactShadows) { shadow.position.x = position.x; shadow.position.z = position.z; shadow.visible = !renderer.shadowMap.enabled; }
      wind.value = reducedMotion ? 0 : time * 1.1;
      portalMaterial.uniforms.time.value = reducedMotion ? 0 : time;
      details.update(dt, time, position);
      portalMaterial.uniforms.power.value = questAccepted ? 1.15 : 0.6;
      portal.material.emissiveIntensity = (questAccepted ? 3.4 : 2.2) + (reducedMotion ? 0 : Math.sin(time * 1.4) * 0.18);
    }
  };
}
