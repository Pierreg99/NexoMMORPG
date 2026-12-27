/**
 * NexoMMORPG Massive Hyperrealism Engine (pure DOM-/Three.js-free math & settings).
 * Physically-motivated Rayleigh/Mie atmosphere optics, human-retina auto-exposure,
 * PBR surface material profiles, filmic color-grading presets, and versioned persistence.
 */

export const HYPERREAL_STORAGE_KEY = 'nexo.hyperrealism.v1';
export const HYPERREAL_SCHEMA_VERSION = 1;
export const HYPERREAL_MAX_SAVE_BYTES = 16384;

export const QUALITY_TIER_ORDER = Object.freeze(['hyperreal', 'cinematic', 'balanced', 'performance']);

export const HYPERREAL_QUALITY_TIERS = Object.freeze({
  hyperreal: Object.freeze({
    id: 'hyperreal',
    label: 'Hyperreal · Ultra',
    toneMapping: 'ACESFilmic',
    exposure: 1.06,
    pixelRatio: 2.0,
    shadowMapSize: 4096,
    shadowRadius: 3.5,
    shadowBias: -0.00025,
    shadowNormalBias: 0.022,
    maxAnisotropy: 16,
    envMapIntensity: 1.35,
    iblResolution: 512,
    waterDetail: 3,
    cloudLayers: 3,
    godRaysIntensity: 0.65,
    bloomStrength: 0.24,
    bloomThreshold: 0.92,
    vignetteStrength: 0.18,
    filmGrain: 0.018,
    contactShadowStrength: 0.82,
    subsurfaceScattering: 0.55,
    foliageWindStrength: 1.0,
    exposureAdaptation: true
  }),
  cinematic: Object.freeze({
    id: 'cinematic',
    label: 'Cinematic',
    toneMapping: 'ACESFilmic',
    exposure: 1.0,
    pixelRatio: 1.75,
    shadowMapSize: 2048,
    shadowRadius: 2.5,
    shadowBias: -0.00035,
    shadowNormalBias: 0.028,
    maxAnisotropy: 8,
    envMapIntensity: 1.1,
    iblResolution: 256,
    waterDetail: 2,
    cloudLayers: 2,
    godRaysIntensity: 0.42,
    bloomStrength: 0.17,
    bloomThreshold: 1.05,
    vignetteStrength: 0.12,
    filmGrain: 0.01,
    contactShadowStrength: 0.65,
    subsurfaceScattering: 0.35,
    foliageWindStrength: 0.85,
    exposureAdaptation: true
  }),
  balanced: Object.freeze({
    id: 'balanced',
    label: 'Ausgewogen',
    toneMapping: 'ACESFilmic',
    exposure: 0.96,
    pixelRatio: 1.25,
    shadowMapSize: 1024,
    shadowRadius: 1.8,
    shadowBias: -0.0005,
    shadowNormalBias: 0.035,
    maxAnisotropy: 4,
    envMapIntensity: 0.92,
    iblResolution: 128,
    waterDetail: 1,
    cloudLayers: 1,
    godRaysIntensity: 0.2,
    bloomStrength: 0.11,
    bloomThreshold: 1.15,
    vignetteStrength: 0.08,
    filmGrain: 0.0,
    contactShadowStrength: 0.45,
    subsurfaceScattering: 0.15,
    foliageWindStrength: 0.6,
    exposureAdaptation: false
  }),
  performance: Object.freeze({
    id: 'performance',
    label: 'Performance · Mobil',
    toneMapping: 'ACESFilmic',
    exposure: 0.95,
    pixelRatio: 1.0,
    shadowMapSize: 512,
    shadowRadius: 1.0,
    shadowBias: -0.0008,
    shadowNormalBias: 0.045,
    maxAnisotropy: 1,
    envMapIntensity: 0.7,
    iblResolution: 0,
    waterDetail: 0,
    cloudLayers: 0,
    godRaysIntensity: 0.0,
    bloomStrength: 0.0,
    bloomThreshold: 1.35,
    vignetteStrength: 0.0,
    filmGrain: 0.0,
    contactShadowStrength: 0.25,
    subsurfaceScattering: 0.0,
    foliageWindStrength: 0.25,
    exposureAdaptation: false
  })
});

export const COLOR_GRADE_PRESETS = Object.freeze({
  auralis_filmic: Object.freeze({
    id: 'auralis_filmic',
    label: 'Auralis Filmic',
    temperature: 0.06,
    tint: 0.01,
    saturation: 1.06,
    contrast: 1.05,
    lift: Object.freeze([-0.01, 0.0, 0.015]),
    gamma: Object.freeze([1.0, 1.0, 1.0]),
    gain: Object.freeze([1.04, 1.01, 0.97]),
    vignette: 0.18,
    filmGrain: 0.016
  }),
  golden_hour: Object.freeze({
    id: 'golden_hour',
    label: 'Golden Hour',
    temperature: 0.22,
    tint: 0.03,
    saturation: 1.12,
    contrast: 1.08,
    lift: Object.freeze([0.01, -0.005, -0.015]),
    gamma: Object.freeze([1.03, 1.0, 0.94]),
    gain: Object.freeze([1.1, 1.02, 0.9]),
    vignette: 0.22,
    filmGrain: 0.02
  }),
  nordic_crisp: Object.freeze({
    id: 'nordic_crisp',
    label: 'Nordic Crisp',
    temperature: -0.14,
    tint: 0.02,
    saturation: 0.96,
    contrast: 1.1,
    lift: Object.freeze([-0.015, 0.0, 0.02]),
    gamma: Object.freeze([0.97, 1.0, 1.04]),
    gain: Object.freeze([0.96, 1.01, 1.07]),
    vignette: 0.15,
    filmGrain: 0.012
  }),
  nocturne: Object.freeze({
    id: 'nocturne',
    label: 'Nocturne',
    temperature: -0.24,
    tint: 0.05,
    saturation: 0.9,
    contrast: 1.14,
    lift: Object.freeze([-0.02, -0.005, 0.03]),
    gamma: Object.freeze([0.93, 0.97, 1.08]),
    gain: Object.freeze([0.92, 0.98, 1.12]),
    vignette: 0.28,
    filmGrain: 0.025
  })
});

export const WEATHER_OPTICS = Object.freeze({
  clear: Object.freeze({ haze: 0.12, cloudCover: 0.28, scatterBoost: 1.0, extinction: 0.008 }),
  overcast: Object.freeze({ haze: 0.42, cloudCover: 0.82, scatterBoost: 0.65, extinction: 0.018 }),
  rain: Object.freeze({ haze: 0.58, cloudCover: 0.94, scatterBoost: 0.5, extinction: 0.026 }),
  storm: Object.freeze({ haze: 0.72, cloudCover: 0.98, scatterBoost: 0.36, extinction: 0.036 }),
  fog: Object.freeze({ haze: 0.85, cloudCover: 0.74, scatterBoost: 0.48, extinction: 0.048 }),
  snow: Object.freeze({ haze: 0.48, cloudCover: 0.86, scatterBoost: 0.72, extinction: 0.024 })
});

export const PBR_MATERIAL_CLASSES = Object.freeze([
  'stone',
  'bark',
  'foliage',
  'water',
  'metal',
  'leather',
  'fabric',
  'dragon_scale',
  'skin',
  'snow',
  'sand',
  'mud'
]);

const BASE_PBR_PROFILES = Object.freeze({
  stone: Object.freeze({
    roughness: 0.82,
    metalness: 0.04,
    clearcoat: 0.08,
    clearcoatRoughness: 0.45,
    sheen: 0.0,
    sheenRoughness: 0.8,
    ior: 1.52,
    envMapIntensity: 0.88,
    normalScale: 1.15,
    subsurfaceScattering: 0.0,
    textures: Object.freeze({
      map: 'assets/textures/auralis/stone-color.jpg',
      normalMap: 'assets/textures/auralis/stone-normal.jpg',
      roughnessMap: 'assets/textures/auralis/stone-roughness.jpg',
      alphaMap: null
    })
  }),
  bark: Object.freeze({
    roughness: 0.9,
    metalness: 0.0,
    clearcoat: 0.0,
    clearcoatRoughness: 0.7,
    sheen: 0.06,
    sheenRoughness: 0.9,
    ior: 1.48,
    envMapIntensity: 0.65,
    normalScale: 1.3,
    subsurfaceScattering: 0.04,
    textures: Object.freeze({
      map: 'assets/textures/auralis/bark-color.jpg',
      normalMap: 'assets/textures/auralis/bark-normal.jpg',
      roughnessMap: 'assets/textures/auralis/bark-roughness.jpg',
      alphaMap: null
    })
  }),
  foliage: Object.freeze({
    roughness: 0.66,
    metalness: 0.0,
    clearcoat: 0.14,
    clearcoatRoughness: 0.35,
    sheen: 0.18,
    sheenRoughness: 0.65,
    ior: 1.42,
    envMapIntensity: 0.85,
    normalScale: 0.75,
    subsurfaceScattering: 0.62,
    textures: Object.freeze({
      map: 'assets/textures/auralis/fir-needles-color.jpg',
      normalMap: null,
      roughnessMap: null,
      alphaMap: 'assets/textures/auralis/fir-needles-alpha.jpg'
    })
  }),
  water: Object.freeze({
    roughness: 0.07,
    metalness: 0.05,
    clearcoat: 1.0,
    clearcoatRoughness: 0.04,
    sheen: 0.0,
    sheenRoughness: 0.2,
    ior: 1.333,
    envMapIntensity: 1.65,
    normalScale: 0.9,
    subsurfaceScattering: 0.48,
    textures: Object.freeze({
      map: null,
      normalMap: null,
      roughnessMap: null,
      alphaMap: null
    })
  }),
  metal: Object.freeze({
    roughness: 0.26,
    metalness: 0.88,
    clearcoat: 0.24,
    clearcoatRoughness: 0.18,
    sheen: 0.0,
    sheenRoughness: 0.4,
    ior: 2.1,
    envMapIntensity: 1.55,
    normalScale: 0.95,
    subsurfaceScattering: 0.0,
    textures: Object.freeze({
      map: 'assets/textures/physical/metal_plate-diff.jpg',
      normalMap: 'assets/textures/physical/metal_plate-nor_gl.jpg',
      roughnessMap: 'assets/textures/physical/metal_plate-rough.jpg',
      alphaMap: null
    })
  }),
  leather: Object.freeze({
    roughness: 0.56,
    metalness: 0.02,
    clearcoat: 0.16,
    clearcoatRoughness: 0.42,
    sheen: 0.24,
    sheenRoughness: 0.68,
    ior: 1.5,
    envMapIntensity: 0.95,
    normalScale: 1.1,
    subsurfaceScattering: 0.08,
    textures: Object.freeze({
      map: 'assets/textures/physical/brown_leather-diff.jpg',
      normalMap: 'assets/textures/physical/brown_leather-nor_gl.jpg',
      roughnessMap: 'assets/textures/physical/brown_leather-rough.jpg',
      alphaMap: null
    })
  }),
  fabric: Object.freeze({
    roughness: 0.9,
    metalness: 0.0,
    clearcoat: 0.0,
    clearcoatRoughness: 0.8,
    sheen: 0.55,
    sheenRoughness: 0.72,
    ior: 1.46,
    envMapIntensity: 0.78,
    normalScale: 0.85,
    subsurfaceScattering: 0.16,
    textures: Object.freeze({
      map: 'assets/textures/physical/denim_fabric-diff.jpg',
      normalMap: 'assets/textures/physical/denim_fabric-nor_gl.jpg',
      roughnessMap: 'assets/textures/physical/denim_fabric-rough.jpg',
      alphaMap: null
    })
  }),
  dragon_scale: Object.freeze({
    roughness: 0.34,
    metalness: 0.32,
    clearcoat: 0.68,
    clearcoatRoughness: 0.22,
    sheen: 0.22,
    sheenRoughness: 0.45,
    ior: 1.62,
    envMapIntensity: 1.42,
    normalScale: 1.35,
    subsurfaceScattering: 0.28,
    textures: Object.freeze({
      map: 'assets/textures/physical/dark_rock_02-diff.jpg',
      normalMap: 'assets/textures/physical/dark_rock_02-nor_gl.jpg',
      roughnessMap: 'assets/textures/physical/dark_rock_02-rough.jpg',
      alphaMap: null
    })
  }),
  skin: Object.freeze({
    roughness: 0.58,
    metalness: 0.0,
    clearcoat: 0.12,
    clearcoatRoughness: 0.36,
    sheen: 0.14,
    sheenRoughness: 0.75,
    ior: 1.4,
    envMapIntensity: 0.92,
    normalScale: 0.55,
    subsurfaceScattering: 0.52,
    textures: Object.freeze({
      map: null,
      normalMap: null,
      roughnessMap: null,
      alphaMap: null
    })
  }),
  snow: Object.freeze({
    roughness: 0.74,
    metalness: 0.0,
    clearcoat: 0.26,
    clearcoatRoughness: 0.28,
    sheen: 0.3,
    sheenRoughness: 0.55,
    ior: 1.31,
    envMapIntensity: 1.15,
    normalScale: 0.85,
    subsurfaceScattering: 0.46,
    textures: Object.freeze({
      map: 'assets/textures/physical/snow_02-diff.jpg',
      normalMap: 'assets/textures/physical/snow_02-nor_gl.jpg',
      roughnessMap: 'assets/textures/physical/snow_02-rough.jpg',
      alphaMap: null
    })
  }),
  sand: Object.freeze({
    roughness: 0.86,
    metalness: 0.02,
    clearcoat: 0.05,
    clearcoatRoughness: 0.55,
    sheen: 0.08,
    sheenRoughness: 0.85,
    ior: 1.54,
    envMapIntensity: 0.85,
    normalScale: 1.05,
    subsurfaceScattering: 0.05,
    textures: Object.freeze({
      map: 'assets/textures/physical/coast_sand_01-diff.jpg',
      normalMap: 'assets/textures/physical/coast_sand_01-nor_gl.jpg',
      roughnessMap: 'assets/textures/physical/coast_sand_01-rough.jpg',
      alphaMap: null
    })
  }),
  mud: Object.freeze({
    roughness: 0.44,
    metalness: 0.02,
    clearcoat: 0.42,
    clearcoatRoughness: 0.24,
    sheen: 0.0,
    sheenRoughness: 0.8,
    ior: 1.44,
    envMapIntensity: 1.08,
    normalScale: 1.2,
    subsurfaceScattering: 0.0,
    textures: Object.freeze({
      map: 'assets/textures/physical/brown_mud_02-diff.jpg',
      normalMap: 'assets/textures/physical/brown_mud_02-nor_gl.jpg',
      roughnessMap: 'assets/textures/physical/brown_mud_02-rough.jpg',
      alphaMap: null
    })
  })
});

function clamp(value, min, max) {
  if (!Number.isFinite(value)) return min;
  return Math.max(min, Math.min(max, value));
}

function lerp(a, b, t) {
  return a + (b - a) * t;
}

function lerpRgb(a, b, t) {
  const k = clamp(t, 0, 1);
  return [
    clamp(lerp(a[0], b[0], k), 0, 1),
    clamp(lerp(a[1], b[1], k), 0, 1),
    clamp(lerp(a[2], b[2], k), 0, 1)
  ];
}

function rgbToHex(rgb) {
  const toByte = v => Math.round(clamp(v, 0, 1) * 255).toString(16).padStart(2, '0');
  return '#' + toByte(rgb[0]) + toByte(rgb[1]) + toByte(rgb[2]);
}

export function resolveHyperrealTier(qualityId) {
  if (typeof qualityId === 'string' && Object.hasOwn(HYPERREAL_QUALITY_TIERS, qualityId)) {
    return HYPERREAL_QUALITY_TIERS[qualityId];
  }
  return HYPERREAL_QUALITY_TIERS.balanced;
}

export function resolveColorGradePreset(presetId) {
  if (typeof presetId === 'string' && Object.hasOwn(COLOR_GRADE_PRESETS, presetId)) {
    return COLOR_GRADE_PRESETS[presetId];
  }
  return COLOR_GRADE_PRESETS.auralis_filmic;
}

/**
 * Physically-motivated Rayleigh & Mie sky model.
 * @param {number} sunElevationRad - Sun elevation angle in radians (-PI/2 .. +PI/2)
 * @param {number} [turbidity=4] - Atmospheric turbidity (1 = crystal alpine, 20 = heavy haze)
 * @param {string} [weather='clear'] - Weather key ('clear'|'overcast'|'rain'|'storm'|'fog'|'snow')
 */
export function computeRayleighMieSky(sunElevationRad, turbidity = 4, weather = 'clear') {
  const elev = clamp(Number(sunElevationRad), -Math.PI * 0.5, Math.PI * 0.5);
  const turb = clamp(Number.isFinite(turbidity) ? turbidity : 4, 1, 20);
  const wKey = typeof weather === 'string' && Object.hasOwn(WEATHER_OPTICS, weather) ? weather : 'clear';
  const w = WEATHER_OPTICS[wKey];

  const sinElev = Math.sin(elev);
  const elevDeg = (elev * 180) / Math.PI;
  // Kasten-Young optical airmass approximation (clamped near/below horizon)
  const clampedDeg = Math.max(0.5, elevDeg);
  const airmass = clamp(1 / (Math.sin((clampedDeg * Math.PI) / 180) + 0.50572 * Math.pow(clampedDeg + 6.07995, -1.6364)), 1, 38);

  // Smooth daylight / golden-hour / twilight / night weights
  const dayFactor = clamp((sinElev + 0.08) / 0.55, 0, 1);
  const twilightFactor = clamp(1 - Math.abs(sinElev - 0.04) / 0.24, 0, 1);
  const nightFactor = clamp((-sinElev - 0.04) / 0.28, 0, 1);

  // Rayleigh scatters short wavelengths (blue); thick airmass shifts horizon toward amber/red
  const rayleighWeight = clamp((0.6 + 1.8 * dayFactor) * w.scatterBoost / (1 + (turb - 1) * 0.04), 0.15, 3.0);
  const mieWeight = clamp((0.004 + 0.0022 * turb + 0.018 * twilightFactor) * (1 + w.haze * 0.8), 0.002, 0.12);
  const mieDirectionalG = clamp(0.76 + 0.14 * (1 - w.haze) - 0.04 * twilightFactor, 0.55, 0.94);

  const dayZenith = [0.11, 0.34, 0.72];
  const twilightZenith = [0.16, 0.22, 0.44];
  const nightZenith = [0.02, 0.04, 0.1];

  const dayHorizon = [0.64, 0.79, 0.91];
  const twilightHorizon = [0.95, 0.48, 0.24];
  const nightHorizon = [0.06, 0.1, 0.18];

  const daySunHalo = [1.0, 0.96, 0.86];
  const twilightSunHalo = [1.0, 0.62, 0.28];
  const nightSunHalo = [0.42, 0.56, 0.82];

  const dayGround = [0.22, 0.24, 0.21];
  const twilightGround = [0.18, 0.14, 0.13];
  const nightGround = [0.03, 0.04, 0.06];

  let zenithRgb = lerpRgb(nightZenith, dayZenith, dayFactor);
  zenithRgb = lerpRgb(zenithRgb, twilightZenith, twilightFactor * 0.65);

  let horizonRgb = lerpRgb(nightHorizon, dayHorizon, dayFactor);
  horizonRgb = lerpRgb(horizonRgb, twilightHorizon, twilightFactor * 0.85);

  let sunHaloRgb = lerpRgb(nightSunHalo, daySunHalo, dayFactor);
  sunHaloRgb = lerpRgb(sunHaloRgb, twilightSunHalo, twilightFactor * 0.9);

  let groundRgb = lerpRgb(nightGround, dayGround, dayFactor);
  groundRgb = lerpRgb(groundRgb, twilightGround, twilightFactor * 0.6);

  // Weather desaturation / overcast veil
  const overcastTint = lerpRgb([0.07, 0.09, 0.13], [0.58, 0.63, 0.67], dayFactor);
  zenithRgb = lerpRgb(zenithRgb, overcastTint, w.haze * 0.75);
  horizonRgb = lerpRgb(horizonRgb, overcastTint, w.haze * 0.68);
  sunHaloRgb = lerpRgb(sunHaloRgb, overcastTint, w.haze * 0.55);

  // Turbidity haze lifts horizon slightly toward warm grey
  const hazeFactor = clamp((turb - 2) / 18, 0, 1);
  horizonRgb = lerpRgb(horizonRgb, [0.74, 0.75, 0.73], hazeFactor * 0.35 * dayFactor);

  const sunDiscIntensity = clamp(dayFactor * (1 - w.haze * 0.82) * (1.25 - hazeFactor * 0.35), 0, 1.5);
  const starVisibility = clamp(nightFactor * (1 - w.cloudCover * 0.85), 0, 1);
  const auroraVisibility = clamp(nightFactor * (1 - w.haze * 0.75) * 0.85, 0, 1);
  const aerialExtinction = clamp(w.extinction * (1 + hazeFactor * 1.15) * (1 + twilightFactor * 0.25), 0.004, 0.12);

  return {
    sunElevationRad: elev,
    turbidity: turb,
    weather: wKey,
    airmass,
    rayleighWeight,
    mieWeight,
    mieDirectionalG,
    zenithRgb,
    horizonRgb,
    sunHaloRgb,
    groundRgb,
    zenithColor: rgbToHex(zenithRgb),
    horizonColor: rgbToHex(horizonRgb),
    sunHaloColor: rgbToHex(sunHaloRgb),
    groundColor: rgbToHex(groundRgb),
    sunDiscIntensity,
    starVisibility,
    auroraVisibility,
    cloudCover: w.cloudCover,
    aerialExtinction
  };
}

/**
 * Deterministic human-retina auto-exposure adaptation (NaN/zero-safe, clamped).
 */
export function computeAutoExposure(
  luminance,
  currentExposure,
  dt,
  { minExposure = 0.65, maxExposure = 1.65, keyValue = 0.42, adaptUpSpeed = 1.8, adaptDownSpeed = 0.9 } = {}
) {
  const minE = clamp(Number.isFinite(minExposure) ? minExposure : 0.65, 0.2, 4.0);
  const maxE = Math.max(minE, clamp(Number.isFinite(maxExposure) ? maxExposure : 1.65, 0.2, 4.0));
  const key = clamp(Number.isFinite(keyValue) ? keyValue : 0.42, 0.05, 1.5);
  const safeCurrent = clamp(Number.isFinite(currentExposure) ? currentExposure : 1.0, minE, maxE);
  const safeLum = Number.isFinite(luminance) && luminance > 0 ? luminance : 0.35;
  const safeDt = Number.isFinite(dt) && dt > 0 ? Math.min(dt, 1.0) : 0;

  // Target exposure inversely proportional to scene luminance
  const targetExposure = clamp(key / Math.max(safeLum, 0.04), minE, maxE);
  if (safeDt === 0) return safeCurrent;

  // Retina adapts faster to sudden brightness (lowering exposure) than to darkness (raising exposure)
  const rate = targetExposure < safeCurrent
    ? clamp(Number.isFinite(adaptUpSpeed) ? adaptUpSpeed : 1.8, 0.1, 12)
    : clamp(Number.isFinite(adaptDownSpeed) ? adaptDownSpeed : 0.9, 0.1, 12);

  const alpha = 1 - Math.exp(-safeDt * rate);
  return clamp(lerp(safeCurrent, targetExposure, alpha), minE, maxE);
}

/**
 * Maps semantic material classes to calibrated PBR parameters & real repo texture bindings.
 */
export function computePbrSurfaceProfile(materialClass, qualityId = 'hyperreal') {
  const cls = typeof materialClass === 'string' && Object.hasOwn(BASE_PBR_PROFILES, materialClass)
    ? materialClass
    : 'stone';
  const tier = resolveHyperrealTier(qualityId);
  const base = BASE_PBR_PROFILES[cls];

  const qualityScale = tier.id === 'hyperreal' ? 1.0
    : tier.id === 'cinematic' ? 0.85
    : tier.id === 'balanced' ? 0.65
    : 0.35;

  return {
    materialClass: cls,
    qualityId: tier.id,
    roughness: clamp(base.roughness, 0.04, 1.0),
    metalness: clamp(base.metalness, 0.0, 1.0),
    clearcoat: clamp(base.clearcoat * qualityScale, 0.0, 1.0),
    clearcoatRoughness: clamp(base.clearcoatRoughness, 0.04, 1.0),
    sheen: clamp(base.sheen * qualityScale, 0.0, 1.0),
    sheenRoughness: clamp(base.sheenRoughness, 0.1, 1.0),
    ior: clamp(base.ior, 1.0, 2.5),
    envMapIntensity: clamp(base.envMapIntensity * tier.envMapIntensity, 0.1, 3.0),
    normalScale: clamp(base.normalScale * (0.45 + 0.55 * qualityScale), 0.1, 2.0),
    anisotropy: tier.maxAnisotropy,
    subsurfaceScattering: clamp(base.subsurfaceScattering * tier.subsurfaceScattering, 0.0, 1.0),
    textures: { ...base.textures }
  };
}

export function createDefaultHyperrealismSettings(qualityId = 'hyperreal') {
  const tier = resolveHyperrealTier(qualityId);
  return {
    schemaVersion: HYPERREAL_SCHEMA_VERSION,
    quality: tier.id,
    exposure: tier.exposure,
    autoExposure: tier.exposureAdaptation,
    bloomStrength: tier.bloomStrength,
    godRaysIntensity: tier.godRaysIntensity,
    cloudsEnabled: tier.cloudLayers > 0,
    waterEnabled: tier.waterDetail > 0,
    colorGrade: 'auralis_filmic',
    iblEnabled: tier.iblResolution > 0
  };
}

export function validateHyperrealismSettings(input, fallbackQuality = 'hyperreal') {
  const defaults = createDefaultHyperrealismSettings(fallbackQuality);
  if (!input || typeof input !== 'object' || Array.isArray(input)) {
    return defaults;
  }

  const quality = typeof input.quality === 'string' && Object.hasOwn(HYPERREAL_QUALITY_TIERS, input.quality)
    ? input.quality
    : defaults.quality;
  const tier = HYPERREAL_QUALITY_TIERS[quality];

  const colorGrade = typeof input.colorGrade === 'string' && Object.hasOwn(COLOR_GRADE_PRESETS, input.colorGrade)
    ? input.colorGrade
    : defaults.colorGrade;

  return {
    schemaVersion: HYPERREAL_SCHEMA_VERSION,
    quality,
    exposure: clamp(Number.isFinite(input.exposure) ? input.exposure : tier.exposure, 0.55, 1.75),
    autoExposure: typeof input.autoExposure === 'boolean' ? input.autoExposure : tier.exposureAdaptation,
    bloomStrength: clamp(Number.isFinite(input.bloomStrength) ? input.bloomStrength : tier.bloomStrength, 0, 0.8),
    godRaysIntensity: clamp(Number.isFinite(input.godRaysIntensity) ? input.godRaysIntensity : tier.godRaysIntensity, 0, 1.2),
    cloudsEnabled: typeof input.cloudsEnabled === 'boolean' ? input.cloudsEnabled : tier.cloudLayers > 0,
    waterEnabled: typeof input.waterEnabled === 'boolean' ? input.waterEnabled : tier.waterDetail > 0,
    colorGrade,
    iblEnabled: typeof input.iblEnabled === 'boolean' ? input.iblEnabled : tier.iblResolution > 0
  };
}

export function serializeHyperrealismSettings(settings) {
  const validated = validateHyperrealismSettings(settings);
  return JSON.stringify(validated);
}

export function deserializeHyperrealismSettings(raw, fallbackQuality = 'hyperreal') {
  if (typeof raw !== 'string' || raw.length === 0 || raw.length > HYPERREAL_MAX_SAVE_BYTES) {
    return { ok: false, settings: createDefaultHyperrealismSettings(fallbackQuality), reason: 'invalid-size' };
  }
  try {
    const parsed = JSON.parse(raw);
    if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) {
      return { ok: false, settings: createDefaultHyperrealismSettings(fallbackQuality), reason: 'invalid-shape' };
    }
    if (parsed.schemaVersion !== undefined && parsed.schemaVersion !== HYPERREAL_SCHEMA_VERSION) {
      return { ok: false, settings: createDefaultHyperrealismSettings(fallbackQuality), reason: 'unsupported-schema' };
    }
    return { ok: true, settings: validateHyperrealismSettings(parsed, fallbackQuality), reason: 'loaded' };
  } catch {
    return { ok: false, settings: createDefaultHyperrealismSettings(fallbackQuality), reason: 'malformed-json' };
  }
}
