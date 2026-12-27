/**
 * NexoMMORPG Hyperrealism PBR, Procedural PMREM IBL, Contact Shadows & Camera Optics.
 * Uses pure Three.js built-ins + calibrated math from client/logic/hyperrealism.mjs.
 */

import * as THREE from 'three';
import {
  computeAutoExposure,
  computePbrSurfaceProfile,
  resolveHyperrealTier
} from '../logic/hyperrealism.mjs';

/**
 * Creates a procedural physical radiance scene baked through THREE.PMREMGenerator.
 * Supplies realistic reflections and indirect sky/ground/sun bounce lighting to all PBR materials.
 */
export function createHyperrealEnvironmentIbl(renderer, { intensity = 1.25 } = {}) {
  const pmrem = new THREE.PMREMGenerator(renderer);
  pmrem.compileEquirectangularShader();

  const radScene = new THREE.Scene();
  const skyGeo = new THREE.SphereGeometry(28, 24, 16);
  const skyMat = new THREE.ShaderMaterial({
    side: THREE.BackSide,
    uniforms: {
      uZenith: { value: new THREE.Color(0x1f5bb8) },
      uHorizon: { value: new THREE.Color(0xa9c9e8) },
      uGround: { value: new THREE.Color(0x363b33) },
      uSunColor: { value: new THREE.Color(0xfff1d6) },
      uSunDir: { value: new THREE.Vector3(0.4, 0.55, -0.7).normalize() }
    },
    vertexShader: 'varying vec3 vDir; void main(){vDir=normalize(position);gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.0);}',
    fragmentShader: `
      uniform vec3 uZenith; uniform vec3 uHorizon; uniform vec3 uGround;
      uniform vec3 uSunColor; uniform vec3 uSunDir;
      varying vec3 vDir;
      void main() {
        vec3 d = normalize(vDir);
        vec3 col = d.y >= 0.0
          ? mix(uHorizon, uZenith, pow(clamp(d.y, 0.0, 1.0), 0.55))
          : mix(uHorizon * 0.65, uGround, smoothstep(0.0, -0.45, d.y));
        float sunDot = max(dot(d, normalize(uSunDir)), 0.0);
        col += uSunColor * (pow(sunDot, 24.0) * 1.6 + pow(sunDot, 240.0) * 9.0);
        gl_FragColor = vec4(col, 1.0);
      }
    `
  });
  const skyDome = new THREE.Mesh(skyGeo, skyMat);
  radScene.add(skyDome);

  // Soft studio/sky fill bounce cards inside the radiance dome for crisp metallic specular rims
  const keyCardGeo = new THREE.PlaneGeometry(14, 10);
  const keyCardMat = new THREE.MeshBasicMaterial({ color: new THREE.Color(2.4, 2.2, 1.95), side: THREE.DoubleSide });
  const keyCard = new THREE.Mesh(keyCardGeo, keyCardMat);
  keyCard.position.set(-10, 12, -10);
  keyCard.lookAt(0, 0, 0);
  radScene.add(keyCard);

  const rimCardMat = new THREE.MeshBasicMaterial({ color: new THREE.Color(0.85, 1.25, 1.7), side: THREE.DoubleSide });
  const rimCard = new THREE.Mesh(keyCardGeo, rimCardMat);
  rimCard.position.set(12, 8, 10);
  rimCard.lookAt(0, 0, 0);
  radScene.add(rimCard);

  let currentRT = null;
  let envIntensity = intensity;

  function updateRadiance({
    zenithColor = '#1f5bb8',
    horizonColor = '#a9c9e8',
    groundColor = '#363b33',
    sunColor = '#fff1d6',
    sunDirection = null,
    targetScene = null,
    nextIntensity = envIntensity
  } = {}) {
    envIntensity = nextIntensity;
    skyMat.uniforms.uZenith.value.set(zenithColor);
    skyMat.uniforms.uHorizon.value.set(horizonColor);
    skyMat.uniforms.uGround.value.set(groundColor);
    skyMat.uniforms.uSunColor.value.set(sunColor);
    if (sunDirection) skyMat.uniforms.uSunDir.value.copy(sunDirection).normalize();

    const nextRT = pmrem.fromScene(radScene, 0.035);
    if (targetScene) {
      targetScene.environment = nextRT.texture;
      targetScene.environmentIntensity = envIntensity;
    }
    if (currentRT) currentRT.dispose();
    currentRT = nextRT;
    return currentRT.texture;
  }

  function dispose() {
    if (currentRT) { currentRT.dispose(); currentRT = null; }
    skyGeo.dispose(); skyMat.dispose();
    keyCardGeo.dispose(); keyCardMat.dispose(); rimCardMat.dispose();
    pmrem.dispose();
  }

  return {
    updateRadiance,
    getTexture: () => currentRT?.texture || null,
    dispose
  };
}

function inferMaterialClass(materialName = '', category = '') {
  const n = String(materialName || '').toLowerCase();
  if (/dragon|scale|hide|claw|horn/.test(n) || category === 'creature') return 'dragon_scale';
  if (/metal|armor|blade|steel|gold|iron|trim|weapon|shield/.test(n)) return 'metal';
  if (/leather|belt|boot|strap|saddle/.test(n)) return 'leather';
  if (/fabric|cloth|cape|shirt|cloak|robe|tunic/.test(n)) return 'fabric';
  if (/skin|face|hand/.test(n)) return 'skin';
  if (/water|lake|river|pond/.test(n)) return 'water';
  if (/bark|wood|trunk|log/.test(n)) return 'bark';
  if (/leaf|leaves|foliage|needle|grass|fern/.test(n)) return 'foliage';
  if (/snow|ice|frost/.test(n)) return 'snow';
  if (/sand|dune|beach/.test(n)) return 'sand';
  if (/mud|swamp|mire/.test(n)) return 'mud';
  return 'stone';
}

/**
 * Enhances scene or GLB materials with anisotropic filtering, calibrated physical clearcoat/sheen,
 * and PBR environment reflection intensity scaled by the active quality tier.
 */
export function enhanceSceneMaterialsForHyperrealism(root, {
  renderer = null,
  qualityId = 'hyperreal',
  category = '',
  materialClassHint = null
} = {}) {
  if (!root || typeof root.traverse !== 'function') return { upgraded: 0, tuned: 0 };
  const tier = resolveHyperrealTier(qualityId);
  const maxAniso = renderer?.capabilities?.getMaxAnisotropy
    ? Math.min(tier.maxAnisotropy, renderer.capabilities.getMaxAnisotropy())
    : tier.maxAnisotropy;

  let upgraded = 0;
  let tuned = 0;
  const replacements = new Map();

  function applyAnisotropy(mat) {
    for (const key of ['map', 'normalMap', 'roughnessMap', 'metalnessMap', 'aoMap', 'emissiveMap']) {
      const tex = mat[key];
      if (tex && tex.isTexture) {
        tex.anisotropy = Math.max(1, maxAniso);
        tex.needsUpdate = true;
      }
    }
  }

  root.traverse(obj => {
    if (!obj.isMesh) return;
    obj.castShadow = true;
    obj.receiveShadow = true;

    const processMat = mat => {
      if (!mat || !mat.isMeshStandardMaterial) return mat;
      const cls = materialClassHint || inferMaterialClass(mat.name, category);
      const profile = computePbrSurfaceProfile(cls, tier.id);

      let target = mat;
      if (!mat.isMeshPhysicalMaterial && tier.id !== 'performance') {
        if (replacements.has(mat)) return replacements.get(mat);
        target = new THREE.MeshPhysicalMaterial();
        THREE.MeshStandardMaterial.prototype.copy.call(target, mat);
        target.userData = { ...mat.userData, nexoHyperrealPbr: true, materialClass: cls };
        replacements.set(mat, target);
        upgraded++;
      } else {
        target.userData = { ...target.userData, nexoHyperrealPbr: true, materialClass: cls };
        tuned++;
      }

      target.envMapIntensity = profile.envMapIntensity;
      if (target.isMeshPhysicalMaterial) {
        target.clearcoat = Math.max(target.clearcoat || 0, profile.clearcoat);
        target.clearcoatRoughness = Math.min(target.clearcoatRoughness || 1, profile.clearcoatRoughness);
        target.sheen = Math.max(target.sheen || 0, profile.sheen);
        target.sheenRoughness = profile.sheenRoughness;
        target.ior = profile.ior;
      }
      if (target.normalScale && target.normalMap) {
        target.normalScale.setScalar(profile.normalScale);
      }
      applyAnisotropy(target);
      target.needsUpdate = true;
      return target;
    };

    obj.material = Array.isArray(obj.material) ? obj.material.map(processMat) : processMat(obj.material);
  });

  for (const oldMat of replacements.keys()) oldMat.dispose();
  return { upgraded, tuned };
}

/**
 * Tunes a directional sunlight's shadow map resolution, bias, and player-centered frustum.
 */
export function tuneShadowCamera(light, focusPos, qualityId = 'hyperreal') {
  if (!light || !light.shadow) return;
  const tier = resolveHyperrealTier(qualityId);
  const size = tier.shadowMapSize;
  if (light.shadow.mapSize.x !== size) {
    light.shadow.mapSize.setScalar(size);
    if (light.shadow.map) { light.shadow.map.dispose(); light.shadow.map = null; }
  }
  light.shadow.bias = tier.shadowBias;
  light.shadow.normalBias = tier.shadowNormalBias;
  light.shadow.radius = tier.shadowRadius;
  if (focusPos && light.target) {
    light.target.position.set(focusPos.x, focusPos.y || 0, focusPos.z);
    light.target.updateMatrixWorld();
  }
}

/**
 * Creates a soft radial contact-shadow decal mesh for grounded ambient occlusion under actors/mounts.
 */
export function createContactShadowDecal(radius = 1.0, strength = 0.72) {
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = 64;
  const ctx = canvas.getContext('2d');
  const grad = ctx.createRadialGradient(32, 32, 2, 32, 32, 31);
  grad.addColorStop(0, 'rgba(0,0,0,0.78)');
  grad.addColorStop(0.5, 'rgba(0,0,0,0.38)');
  grad.addColorStop(1, 'rgba(0,0,0,0)');
  ctx.fillStyle = grad;
  ctx.fillRect(0, 0, 64, 64);

  const texture = new THREE.CanvasTexture(canvas);
  const geo = new THREE.PlaneGeometry(radius * 2, radius * 2);
  const mat = new THREE.MeshBasicMaterial({
    map: texture,
    transparent: true,
    depthWrite: false,
    opacity: strength
  });
  const mesh = new THREE.Mesh(geo, mat);
  mesh.rotation.x = -Math.PI / 2;
  mesh.renderOrder = 0;
  return {
    mesh,
    setStrength(v) { mat.opacity = Math.max(0, Math.min(1, v)); },
    dispose() { geo.dispose(); mat.dispose(); texture.dispose(); }
  };
}

/**
 * Camera optics & auto-exposure controller integrated cleanly with createRenderPipeline().
 */
export function createHyperrealPostFx(renderer, pipeline, {
  initialExposure = 1.06,
  autoExposure = true
} = {}) {
  let currentExposure = initialExposure;
  let manualExposure = initialExposure;
  let autoEnabled = Boolean(autoExposure);

  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = currentExposure;

  function applySettings(settings = {}) {
    if (typeof settings.autoExposure === 'boolean') autoEnabled = settings.autoExposure;
    if (Number.isFinite(settings.exposure)) {
      manualExposure = settings.exposure;
      if (!autoEnabled) {
        currentExposure = manualExposure;
        renderer.toneMappingExposure = currentExposure;
      }
    }
    pipeline?.applyHyperrealSettings?.(settings);
  }

  function stepExposure(dt, estimatedLuminance = 0.4) {
    if (!autoEnabled) {
      currentExposure = manualExposure;
    } else {
      currentExposure = computeAutoExposure(estimatedLuminance, currentExposure, dt, {
        minExposure: 0.68,
        maxExposure: 1.55,
        keyValue: manualExposure * 0.42
      });
    }
    renderer.toneMappingExposure = currentExposure;
    return currentExposure;
  }

  return {
    applySettings,
    stepExposure,
    getExposure: () => currentExposure,
    isAutoExposure: () => autoEnabled
  };
}
