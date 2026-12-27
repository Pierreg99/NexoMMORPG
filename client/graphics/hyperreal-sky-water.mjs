/**
 * NexoMMORPG Hyperrealism Sky, Volumetric Clouds, God-Rays & Gerstner Water.
 * Zero external dependencies — pure Three.js ShaderMaterials calibrated by computeRayleighMieSky().
 */

import * as THREE from 'three';
import { computeRayleighMieSky, resolveHyperrealTier } from '../logic/hyperrealism.mjs';

const SKY_VERTEX_SHADER = `
  varying vec3 vWorldDir;
  void main() {
    vec4 worldPos = modelMatrix * vec4(position, 1.0);
    vWorldDir = normalize(position);
    gl_Position = projectionMatrix * viewMatrix * worldPos;
  }
`;

const SKY_FRAGMENT_SHADER = `
  uniform vec3 uSunDir;
  uniform vec3 uZenithColor;
  uniform vec3 uHorizonColor;
  uniform vec3 uSunHaloColor;
  uniform vec3 uGroundColor;
  uniform float uRayleighWeight;
  uniform float uMieWeight;
  uniform float uMieG;
  uniform float uSunDiscIntensity;
  uniform float uStarVisibility;
  uniform float uAuroraVisibility;
  uniform float uTime;
  varying vec3 vWorldDir;

  float hash31(vec3 p) {
    p = fract(p * vec3(443.897, 441.423, 437.195));
    p += dot(p, p.yzx + 19.19);
    return fract((p.x + p.y) * p.z);
  }

  float noise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash31(vec3(i, 0.0));
    float b = hash31(vec3(i + vec2(1.0, 0.0), 0.0));
    float c = hash31(vec3(i + vec2(0.0, 1.0), 0.0));
    float d = hash31(vec3(i + vec2(1.0, 1.0), 0.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
  }

  void main() {
    vec3 dir = normalize(vWorldDir);
    float y = dir.y;

    // Smooth Rayleigh zenith-to-horizon scattering curve
    float horizonCurve = pow(1.0 - clamp(y, 0.0, 1.0), mix(2.2, 4.2, clamp(uRayleighWeight * 0.45, 0.0, 1.0)));
    vec3 sky = mix(uZenithColor, uHorizonColor, horizonCurve);

    // Below horizon blends gently to physical ground bounce
    if (y < 0.0) {
      sky = mix(uHorizonColor * 0.72, uGroundColor, smoothstep(0.0, -0.35, y));
    }

    // Henyey-Greenstein Mie forward scatter + solar aureole + crisp solar disc
    vec3 sunDir = normalize(uSunDir);
    float cosTheta = dot(dir, sunDir);
    float g = clamp(uMieG, 0.5, 0.96);
    float g2 = g * g;
    float hg = (1.0 - g2) / (4.0 * 3.14159265 * pow(max(1.0 + g2 - 2.0 * g * cosTheta, 0.001), 1.5));
    float mieAureole = clamp(hg * uMieWeight * 22.0, 0.0, 2.2) * smoothstep(-0.08, 0.14, y);
    float sunDisc = smoothstep(0.9992, 0.99985, cosTheta) * uSunDiscIntensity * 3.6;
    float sunGlow = pow(max(cosTheta, 0.0), 18.0) * 0.42 * uSunDiscIntensity;
    sky += uSunHaloColor * (mieAureole + sunGlow + sunDisc);

    // Night starfield + gentle aurora borealis ribbon
    if (y > 0.02 && uStarVisibility > 0.01) {
      vec3 cell = floor(dir * 260.0);
      float rnd = hash31(cell);
      float twinkle = 0.65 + 0.35 * sin(uTime * 2.3 + rnd * 60.0);
      float star = step(0.9965, rnd) * smoothstep(0.04, 0.32, y) * uStarVisibility * twinkle;
      sky += vec3(0.82, 0.9, 1.0) * star * 1.4;
    }

    if (y > 0.08 && uAuroraVisibility > 0.01) {
      vec2 aUv = dir.xz / (y + 0.25);
      float wave = sin(aUv.x * 2.4 + uTime * 0.22 + noise2(aUv * 1.8 + uTime * 0.05) * 3.0);
      float band = exp(-pow(aUv.y * 1.3 + wave * 0.45, 2.0) * 2.8);
      float curtain = noise2(vec2(aUv.x * 4.5, y * 5.0 - uTime * 0.18));
      vec3 auroraCol = mix(vec3(0.12, 0.88, 0.68), vec3(0.45, 0.38, 0.96), smoothstep(0.15, 0.65, y));
      sky += auroraCol * band * curtain * smoothstep(0.08, 0.28, y) * (1.0 - smoothstep(0.6, 0.92, y)) * uAuroraVisibility * 0.55;
    }

    gl_FragColor = vec4(max(sky, vec3(0.0)), 1.0);
  }
`;

const CLOUD_VERTEX_SHADER = `
  varying vec3 vLocalDir;
  void main() {
    vLocalDir = normalize(position);
    gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
  }
`;

const CLOUD_FRAGMENT_SHADER = `
  uniform float uTime;
  uniform float uCloudCover;
  uniform float uLayers;
  uniform vec3 uSunDir;
  uniform vec3 uSunColor;
  uniform vec3 uAmbientColor;
  varying vec3 vLocalDir;

  float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
  }

  float vnoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
  }

  float fbm(vec2 p) {
    float v = 0.0;
    float amp = 0.52;
    mat2 rot = mat2(0.8, 0.6, -0.6, 0.8);
    for (int i = 0; i < 5; i++) {
      v += amp * vnoise(p);
      p = rot * p * 2.03 + vec2(17.1, 31.7);
      amp *= 0.5;
    }
    return v;
  }

  void main() {
    vec3 dir = normalize(vLocalDir);
    if (dir.y < 0.02) discard;

    vec2 proj = dir.xz / (dir.y + 0.22);
    vec2 wind = vec2(uTime * 0.018, uTime * 0.008);
    float base = fbm(proj * 0.95 + wind);
    float detail = uLayers > 1.5 ? fbm(proj * 2.4 - wind * 1.45) * 0.35 : 0.0;
    float wisps = uLayers > 2.5 ? fbm(proj * 5.2 + wind * 2.1) * 0.15 : 0.0;

    float density = base + detail + wisps;
    float threshold = mix(0.76, 0.34, clamp(uCloudCover, 0.0, 1.0));
    float alpha = smoothstep(threshold, threshold + 0.32, density);
    alpha *= smoothstep(0.02, 0.26, dir.y);
    if (alpha < 0.01) discard;

    // Silver-lining forward scatter toward sun + warm-lit top vs cool underside
    float sunDot = max(dot(dir, normalize(uSunDir)), 0.0);
    float silverLining = pow(sunDot, 7.0) * (1.0 - alpha * 0.45) * 0.85;
    float topLit = smoothstep(threshold, threshold + 0.45, density);
    vec3 cloudCol = mix(uAmbientColor * 0.82, uSunColor * 1.08, 0.35 + 0.65 * topLit);
    cloudCol += uSunColor * silverLining;

    gl_FragColor = vec4(cloudCol, alpha * 0.82);
  }
`;

const WATER_VERTEX_SHADER = `
  uniform float uTime;
  uniform float uWaveScale;
  varying vec3 vWorldPos;
  varying vec3 vNormal;
  varying float vCrest;

  vec3 gerstnerWave(vec2 pos, vec2 dir, float steepness, float wavelength, float speed, inout vec3 tangent, inout vec3 binormal) {
    float k = 6.2831853 / wavelength;
    float c = sqrt(9.8 / k) * speed;
    vec2 d = normalize(dir);
    float f = k * (dot(d, pos) - c * uTime);
    float a = steepness / k;
    tangent += vec3(
      -d.x * d.x * (steepness * sin(f)),
      d.x * (steepness * cos(f)),
      -d.x * d.y * (steepness * sin(f))
    );
    binormal += vec3(
      -d.x * d.y * (steepness * sin(f)),
      d.y * (steepness * cos(f)),
      -d.y * d.y * (steepness * sin(f))
    );
    return vec3(d.x * (a * cos(f)), a * sin(f), d.y * (a * cos(f)));
  }

  void main() {
    vec4 wp = modelMatrix * vec4(position, 1.0);
    vec3 tangent = vec3(1.0, 0.0, 0.0);
    vec3 binormal = vec3(0.0, 0.0, 1.0);
    vec3 disp = vec3(0.0);
    float s = uWaveScale;
    disp += gerstnerWave(wp.xz, vec2(0.85, 0.52), 0.14 * s, 9.5, 0.55, tangent, binormal);
    disp += gerstnerWave(wp.xz, vec2(-0.42, 0.91), 0.11 * s, 5.8, 0.65, tangent, binormal);
    disp += gerstnerWave(wp.xz, vec2(0.28, -0.96), 0.08 * s, 3.2, 0.78, tangent, binormal);
    wp.xyz += disp;
    vWorldPos = wp.xyz;
    vNormal = normalize(cross(binormal, tangent));
    vCrest = clamp(disp.y * 4.0, 0.0, 1.0);
    gl_Position = projectionMatrix * viewMatrix * wp;
  }
`;

const WATER_FRAGMENT_SHADER = `
  uniform float uTime;
  uniform float uDetail;
  uniform float uRadius;
  uniform vec3 uSunDir;
  uniform vec3 uSunColor;
  uniform vec3 uSkyHorizon;
  uniform vec3 uSkyZenith;
  uniform vec3 uShallowColor;
  uniform vec3 uDeepColor;
  varying vec3 vWorldPos;
  varying vec3 vNormal;
  varying float vCrest;

  float hash21(vec2 p) {
    p = fract(p * vec2(234.34, 435.345));
    p += dot(p, p + 34.23);
    return fract(p.x * p.y);
  }

  float ripple(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(
      mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
      mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
      f.y
    );
  }

  void main() {
    vec3 V = normalize(cameraPosition - vWorldPos);
    vec3 N = normalize(vNormal);

    // Dual scrolling micro-normal ripples
    if (uDetail > 0.5) {
      vec2 uv1 = vWorldPos.xz * 0.65 + vec2(uTime * 0.24, uTime * 0.14);
      vec2 uv2 = vWorldPos.xz * 1.35 - vec2(uTime * 0.19, -uTime * 0.21);
      float r1 = ripple(uv1) - 0.5;
      float r2 = ripple(uv2) - 0.5;
      float e = 0.08 * clamp(uDetail * 0.4, 0.2, 1.0);
      N = normalize(N + vec3((r1 + r2) * e, 0.0, (r1 - r2) * e));
    }

    // Schlick Fresnel (F0 = 0.02 for water, IOR 1.333)
    float ndotv = max(dot(N, V), 0.001);
    float fresnel = 0.02 + 0.98 * pow(1.0 - ndotv, 5.0);

    // Depth-tinted Beer-Lambert absorption from center toward shoreline
    float radial = length(vWorldPos.xz) / max(uRadius, 1.0);
    float depthFactor = clamp(1.0 - smoothstep(0.58, 1.0, radial), 0.0, 1.0);
    vec3 waterBody = mix(uShallowColor, uDeepColor, depthFactor);

    // Sky reflection + GGX sun specular highlight
    vec3 R = reflect(-V, N);
    vec3 skyRefl = mix(uSkyHorizon, uSkyZenith, clamp(R.y * 1.4, 0.0, 1.0));
    vec3 L = normalize(uSunDir);
    vec3 H = normalize(L + V);
    float spec = pow(max(dot(N, H), 0.0), mix(90.0, 280.0, clamp(uDetail / 3.0, 0.0, 1.0))) * 2.2;

    // Animated shoreline & wave-crest foam
    float foamNoise = ripple(vWorldPos.xz * 2.2 + vec2(uTime * 0.35, -uTime * 0.2));
    float shoreFoam = smoothstep(0.84, 0.99, radial + (foamNoise - 0.5) * 0.14) * 0.72;
    float crestFoam = smoothstep(0.52, 0.95, vCrest + (foamNoise - 0.5) * 0.25) * 0.38;
    float foam = clamp(shoreFoam + crestFoam, 0.0, 1.0);

    vec3 color = mix(waterBody, skyRefl, clamp(fresnel * 0.92, 0.05, 0.95));
    color += uSunColor * spec;
    color = mix(color, vec3(0.92, 0.96, 0.98), foam * 0.78);

    float edgeAlpha = 1.0 - smoothstep(0.93, 1.0, radial);
    gl_FragColor = vec4(color, clamp(0.76 + fresnel * 0.22 + foam * 0.18, 0.0, 0.96) * edgeAlpha);
  }
`;

const GODRAY_VERTEX_SHADER = `
  varying vec2 vUv;
  void main() {
    vUv = uv;
    gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
  }
`;

const GODRAY_FRAGMENT_SHADER = `
  uniform vec3 uColor;
  uniform float uIntensity;
  uniform float uTime;
  varying vec2 vUv;
  void main() {
    float beam = sin(vUv.x * 18.0 + uTime * 0.25) * 0.35 + 0.65;
    float radialX = 1.0 - abs(vUv.x * 2.0 - 1.0);
    float fadeY = smoothstep(0.0, 0.28, vUv.y) * (1.0 - smoothstep(0.65, 1.0, vUv.y));
    float alpha = pow(max(radialX, 0.0), 2.2) * fadeY * beam * uIntensity * 0.18;
    if (alpha < 0.002) discard;
    gl_FragColor = vec4(uColor, alpha);
  }
`;

export function createHyperrealSkyWater(scene, {
  quality = 'hyperreal',
  waterLevel = -0.32,
  waterRadius = 11.8,
  waterCenter = { x: 14.5, z: -13.5 },
  reducedMotion = false
} = {}) {
  const group = new THREE.Group();
  group.name = 'hyperreal-sky-water';

  let activeTier = resolveHyperrealTier(quality);
  let cloudsEnabled = activeTier.cloudLayers > 0;
  let waterEnabled = activeTier.waterDetail > 0;
  let godRaysOverride = activeTier.godRaysIntensity;
  let reduced = Boolean(reducedMotion);
  let latestSkyData = computeRayleighMieSky(0.45, 4, 'clear');
  const sunDirection = new THREE.Vector3(0.4, 0.55, -0.72).normalize();

  // 1. Rayleigh/Mie Sky Dome
  const skyGeo = new THREE.SphereGeometry(210, 32, 20);
  const skyMat = new THREE.ShaderMaterial({
    side: THREE.BackSide,
    depthWrite: false,
    uniforms: {
      uSunDir: { value: sunDirection.clone() },
      uZenithColor: { value: new THREE.Color(latestSkyData.zenithColor) },
      uHorizonColor: { value: new THREE.Color(latestSkyData.horizonColor) },
      uSunHaloColor: { value: new THREE.Color(latestSkyData.sunHaloColor) },
      uGroundColor: { value: new THREE.Color(latestSkyData.groundColor) },
      uRayleighWeight: { value: latestSkyData.rayleighWeight },
      uMieWeight: { value: latestSkyData.mieWeight },
      uMieG: { value: latestSkyData.mieDirectionalG },
      uSunDiscIntensity: { value: latestSkyData.sunDiscIntensity },
      uStarVisibility: { value: latestSkyData.starVisibility },
      uAuroraVisibility: { value: latestSkyData.auroraVisibility },
      uTime: { value: 0 }
    },
    vertexShader: SKY_VERTEX_SHADER,
    fragmentShader: SKY_FRAGMENT_SHADER
  });
  const skyMesh = new THREE.Mesh(skyGeo, skyMat);
  skyMesh.frustumCulled = false;
  skyMesh.renderOrder = -10;
  group.add(skyMesh);

  // 2. Volumetric Cloud Deck
  const cloudGeo = new THREE.SphereGeometry(188, 28, 16, 0, Math.PI * 2, 0, Math.PI * 0.52);
  const cloudMat = new THREE.ShaderMaterial({
    side: THREE.BackSide,
    transparent: true,
    depthWrite: false,
    uniforms: {
      uTime: { value: 0 },
      uCloudCover: { value: latestSkyData.cloudCover },
      uLayers: { value: activeTier.cloudLayers },
      uSunDir: { value: sunDirection.clone() },
      uSunColor: { value: new THREE.Color(latestSkyData.sunHaloColor) },
      uAmbientColor: { value: new THREE.Color(latestSkyData.horizonColor) }
    },
    vertexShader: CLOUD_VERTEX_SHADER,
    fragmentShader: CLOUD_FRAGMENT_SHADER
  });
  const cloudMesh = new THREE.Mesh(cloudGeo, cloudMat);
  cloudMesh.frustumCulled = false;
  cloudMesh.renderOrder = -8;
  cloudMesh.visible = cloudsEnabled && activeTier.cloudLayers > 0;
  group.add(cloudMesh);

  // 3. Volumetric Sun Shafts / God-Rays (lightweight additive planes)
  const godRayGroup = new THREE.Group();
  const godRayGeo = new THREE.PlaneGeometry(14, 46);
  const godRayMat = new THREE.ShaderMaterial({
    transparent: true,
    depthWrite: false,
    side: THREE.DoubleSide,
    blending: THREE.AdditiveBlending,
    uniforms: {
      uColor: { value: new THREE.Color(latestSkyData.sunHaloColor) },
      uIntensity: { value: activeTier.godRaysIntensity },
      uTime: { value: 0 }
    },
    vertexShader: GODRAY_VERTEX_SHADER,
    fragmentShader: GODRAY_FRAGMENT_SHADER
  });
  const shafts = [];
  for (let i = 0; i < 4; i++) {
    const mesh = new THREE.Mesh(godRayGeo, godRayMat);
    mesh.position.set((i - 1.5) * 9, 18, -14 + (i % 2) * 8);
    mesh.rotation.y = (i * Math.PI) / 4;
    mesh.rotation.z = -0.22;
    mesh.renderOrder = 2;
    godRayGroup.add(mesh);
    shafts.push(mesh);
  }
  godRayGroup.visible = activeTier.godRaysIntensity > 0.01;
  group.add(godRayGroup);

  // 4. Hyperreal Gerstner Water Surface
  const waterGeo = new THREE.CircleGeometry(waterRadius, 48);
  waterGeo.rotateX(-Math.PI / 2);
  const waterMat = new THREE.ShaderMaterial({
    transparent: true,
    depthWrite: false,
    uniforms: {
      uTime: { value: 0 },
      uWaveScale: { value: activeTier.waterDetail >= 2 ? 1.0 : 0.45 },
      uDetail: { value: activeTier.waterDetail },
      uRadius: { value: waterRadius },
      uSunDir: { value: sunDirection.clone() },
      uSunColor: { value: new THREE.Color(latestSkyData.sunHaloColor) },
      uSkyHorizon: { value: new THREE.Color(latestSkyData.horizonColor) },
      uSkyZenith: { value: new THREE.Color(latestSkyData.zenithColor) },
      uShallowColor: { value: new THREE.Color(0x2d7e7c) },
      uDeepColor: { value: new THREE.Color(0x0c2c38) }
    },
    vertexShader: WATER_VERTEX_SHADER,
    fragmentShader: WATER_FRAGMENT_SHADER
  });
  const waterMesh = new THREE.Mesh(waterGeo, waterMat);
  waterMesh.position.set(waterCenter.x, waterLevel, waterCenter.z);
  waterMesh.visible = waterEnabled && activeTier.waterDetail > 0;
  waterMesh.renderOrder = 1;
  group.add(waterMesh);

  scene.add(group);

  function syncAtmosphere({
    sunElevationRad = 0.42,
    sunAzimuthRad = 2.4,
    weather = 'clear',
    turbidity = 4
  } = {}) {
    latestSkyData = computeRayleighMieSky(sunElevationRad, turbidity, weather);
    const phi = Math.PI * 0.5 - latestSkyData.sunElevationRad;
    sunDirection.setFromSphericalCoords(1, phi, sunAzimuthRad).normalize();

    skyMat.uniforms.uSunDir.value.copy(sunDirection);
    skyMat.uniforms.uZenithColor.value.set(latestSkyData.zenithColor);
    skyMat.uniforms.uHorizonColor.value.set(latestSkyData.horizonColor);
    skyMat.uniforms.uSunHaloColor.value.set(latestSkyData.sunHaloColor);
    skyMat.uniforms.uGroundColor.value.set(latestSkyData.groundColor);
    skyMat.uniforms.uRayleighWeight.value = latestSkyData.rayleighWeight;
    skyMat.uniforms.uMieWeight.value = latestSkyData.mieWeight;
    skyMat.uniforms.uMieG.value = latestSkyData.mieDirectionalG;
    skyMat.uniforms.uSunDiscIntensity.value = latestSkyData.sunDiscIntensity;
    skyMat.uniforms.uStarVisibility.value = latestSkyData.starVisibility;
    skyMat.uniforms.uAuroraVisibility.value = latestSkyData.auroraVisibility;

    cloudMat.uniforms.uSunDir.value.copy(sunDirection);
    cloudMat.uniforms.uCloudCover.value = latestSkyData.cloudCover;
    cloudMat.uniforms.uSunColor.value.set(latestSkyData.sunHaloColor);
    cloudMat.uniforms.uAmbientColor.value.set(latestSkyData.horizonColor);

    waterMat.uniforms.uSunDir.value.copy(sunDirection);
    waterMat.uniforms.uSunColor.value.set(latestSkyData.sunHaloColor);
    waterMat.uniforms.uSkyHorizon.value.set(latestSkyData.horizonColor);
    waterMat.uniforms.uSkyZenith.value.set(latestSkyData.zenithColor);

    const elevFade = Math.max(0, Math.min(1, (sunDirection.y + 0.02) * 2.4));
    godRayMat.uniforms.uColor.value.set(latestSkyData.sunHaloColor);
    godRayMat.uniforms.uIntensity.value = godRaysOverride * elevFade * Math.max(0.2, latestSkyData.sunDiscIntensity);
    godRayGroup.visible = godRayMat.uniforms.uIntensity.value > 0.01 && activeTier.id !== 'performance';

    return latestSkyData;
  }

  function setQuality(qualityId) {
    activeTier = resolveHyperrealTier(qualityId);
    cloudMat.uniforms.uLayers.value = activeTier.cloudLayers;
    cloudMesh.visible = cloudsEnabled && activeTier.cloudLayers > 0;
    waterMat.uniforms.uDetail.value = activeTier.waterDetail;
    waterMat.uniforms.uWaveScale.value = activeTier.waterDetail >= 2 ? 1.0 : 0.45;
    waterMesh.visible = waterEnabled && activeTier.waterDetail > 0;
    godRayGroup.visible = godRaysOverride > 0.01 && activeTier.id !== 'performance';
    skyMesh.visible = activeTier.id !== 'performance';
  }

  function setSettings(settings = {}) {
    if (typeof settings.quality === 'string') setQuality(settings.quality);
    if (typeof settings.cloudsEnabled === 'boolean') {
      cloudsEnabled = settings.cloudsEnabled;
      cloudMesh.visible = cloudsEnabled && activeTier.cloudLayers > 0;
    }
    if (typeof settings.waterEnabled === 'boolean') {
      waterEnabled = settings.waterEnabled;
      waterMesh.visible = waterEnabled && activeTier.waterDetail > 0;
    }
    if (Number.isFinite(settings.godRaysIntensity)) {
      godRaysOverride = settings.godRaysIntensity;
      const elevFade = Math.max(0, Math.min(1, (sunDirection.y + 0.02) * 2.4));
      godRayMat.uniforms.uIntensity.value = godRaysOverride * elevFade * Math.max(0.2, latestSkyData.sunDiscIntensity);
      godRayGroup.visible = godRayMat.uniforms.uIntensity.value > 0.01 && activeTier.id !== 'performance';
    }
  }

  function setReducedMotion(value) {
    reduced = Boolean(value);
  }

  function update(dt, elapsedTime, cameraPos) {
    const t = reduced ? 0 : elapsedTime;
    skyMat.uniforms.uTime.value = t;
    cloudMat.uniforms.uTime.value = t;
    waterMat.uniforms.uTime.value = t;
    godRayMat.uniforms.uTime.value = t;
    if (cameraPos) {
      skyMesh.position.copy(cameraPos);
      cloudMesh.position.copy(cameraPos);
    }
  }

  function dispose() {
    scene.remove(group);
    skyGeo.dispose(); skyMat.dispose();
    cloudGeo.dispose(); cloudMat.dispose();
    godRayGeo.dispose(); godRayMat.dispose();
    waterGeo.dispose(); waterMat.dispose();
  }

  return {
    group,
    syncAtmosphere,
    setQuality,
    setSettings,
    setReducedMotion,
    update,
    getSkyData: () => latestSkyData,
    diagnostics: () => ({
      skyActive: skyMesh.visible,
      cloudsActive: cloudMesh.visible,
      cloudLayers: activeTier.cloudLayers,
      waterActive: waterMesh.visible,
      waterDetail: activeTier.waterDetail,
      godRaysActive: godRayGroup.visible
    }),
    dispose
  };
}
