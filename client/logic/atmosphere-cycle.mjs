/**
 * NexoMMORPG Slice N1 — Dynamic 24h Day/Night & Weather Cycle (DOM-/Three.js-free).
 * Pure deterministic atmosphere state and smooth lighting interpolation.
 */

export const WEATHER_PRESETS = Object.freeze({
  clear: Object.freeze({
    id: 'clear',
    label: 'Klar',
    fogDensityMultiplier: 1.0,
    fogTintHex: null,
    sunIntensityMultiplier: 1.0,
    ambientTintHex: null,
    ambientIntensityMultiplier: 1.0,
    exposureOffset: 0.0,
    particleHint: 'none',
    wetness: 0.0
  }),
  mist: Object.freeze({
    id: 'mist',
    label: 'Nebel',
    fogDensityMultiplier: 2.1,
    fogTintHex: '#9ab0b8',
    sunIntensityMultiplier: 0.65,
    ambientTintHex: '#a7bcc4',
    ambientIntensityMultiplier: 1.12,
    exposureOffset: -0.03,
    particleHint: 'mist',
    wetness: 0.25
  }),
  rain: Object.freeze({
    id: 'rain',
    label: 'Regen',
    fogDensityMultiplier: 2.4,
    fogTintHex: '#6c808a',
    sunIntensityMultiplier: 0.35,
    ambientTintHex: '#7d929e',
    ambientIntensityMultiplier: 1.05,
    exposureOffset: -0.06,
    particleHint: 'rain',
    wetness: 0.8
  }),
  storm: Object.freeze({
    id: 'storm',
    label: 'Sturm',
    fogDensityMultiplier: 3.0,
    fogTintHex: '#3f4f5c',
    sunIntensityMultiplier: 0.22,
    ambientTintHex: '#516375',
    ambientIntensityMultiplier: 0.82,
    exposureOffset: -0.1,
    particleHint: 'storm',
    wetness: 0.95
  }),
  aurora: Object.freeze({
    id: 'aurora',
    label: 'Aurora',
    fogDensityMultiplier: 1.15,
    fogTintHex: '#3a5d72',
    sunIntensityMultiplier: 0.85,
    ambientTintHex: '#57e3c8',
    ambientIntensityMultiplier: 1.28,
    exposureOffset: 0.06,
    particleHint: 'aurora',
    wetness: 0.08
  })
});

export const WEATHER_IDS = Object.freeze(Object.keys(WEATHER_PRESETS));

// Keyframe stops over a 24-hour cycle (hours 0..24, wrapping smoothly at 24 -> 0).
const LIGHT_STOPS = Object.freeze([
  { hour: 0.0,  sunElevation: -28, sunAzimuth: 20,  sunColor: '#6d8fd4', sunIntensity: 0.32, ambientColor: '#2a3d66', ambientIntensity: 0.42, fogColor: '#0e1a2e', fogDensity: 0.015, skyTop: '#060c1a', skyBottom: '#132440', starOpacity: 0.95, exposure: 0.96 },
  { hour: 5.0,  sunElevation: -4,  sunAzimuth: 72,  sunColor: '#d98a6c', sunIntensity: 0.55, ambientColor: '#565a7a', ambientIntensity: 0.55, fogColor: '#2b334c', fogDensity: 0.014, skyTop: '#162040', skyBottom: '#6a4c5e', starOpacity: 0.55, exposure: 0.94 },
  { hour: 6.5,  sunElevation: 12,  sunAzimuth: 88,  sunColor: '#ffbe82', sunIntensity: 1.85, ambientColor: '#b7978f', ambientIntensity: 0.88, fogColor: '#a68c84', fogDensity: 0.011, skyTop: '#3e6394', skyBottom: '#efb080', starOpacity: 0.08, exposure: 0.92 },
  { hour: 9.0,  sunElevation: 34,  sunAzimuth: 125, sunColor: '#fff0d4', sunIntensity: 3.05, ambientColor: '#c4d8e4', ambientIntensity: 1.15, fogColor: '#b4c9cf', fogDensity: 0.008, skyTop: '#3978b8', skyBottom: '#b8d7e6', starOpacity: 0.0,  exposure: 0.88 },
  { hour: 12.5, sunElevation: 56,  sunAzimuth: 175, sunColor: '#fff7e8', sunIntensity: 3.45, ambientColor: '#d4e5f0', ambientIntensity: 1.28, fogColor: '#bcd0d8', fogDensity: 0.007, skyTop: '#2e6fb8', skyBottom: '#c5dfeb', starOpacity: 0.0,  exposure: 0.86 },
  { hour: 16.5, sunElevation: 24,  sunAzimuth: 225, sunColor: '#ffdba8', sunIntensity: 2.85, ambientColor: '#c6b8a8', ambientIntensity: 1.08, fogColor: '#b4b8ae', fogDensity: 0.009, skyTop: '#3d6ea3', skyBottom: '#e3c39b', starOpacity: 0.0,  exposure: 0.90 },
  { hour: 18.5, sunElevation: 7,   sunAzimuth: 262, sunColor: '#ff9666', sunIntensity: 1.55, ambientColor: '#8d6c7d', ambientIntensity: 0.82, fogColor: '#7a5968', fogDensity: 0.012, skyTop: '#263868', skyBottom: '#d97b62', starOpacity: 0.22, exposure: 0.94 },
  { hour: 20.5, sunElevation: -10, sunAzimuth: 295, sunColor: '#7a9be0', sunIntensity: 0.45, ambientColor: '#364b75', ambientIntensity: 0.48, fogColor: '#172840', fogDensity: 0.015, skyTop: '#0b1429', skyBottom: '#223659', starOpacity: 0.82, exposure: 0.97 },
  { hour: 24.0, sunElevation: -28, sunAzimuth: 380, sunColor: '#6d8fd4', sunIntensity: 0.32, ambientColor: '#2a3d66', ambientIntensity: 0.42, fogColor: '#0e1a2e', fogDensity: 0.015, skyTop: '#060c1a', skyBottom: '#132440', starOpacity: 0.95, exposure: 0.96 }
]);

function clamp(value, min, max) {
  return Math.max(min, Math.min(max, value));
}

function lerp(a, b, t) {
  return a + (b - a) * t;
}

function smoothstep(t) {
  const c = clamp(t, 0, 1);
  return c * c * (3 - 2 * c);
}

function parseHex(hex) {
  const clean = hex.startsWith('#') ? hex.slice(1) : hex;
  const num = Number.parseInt(clean, 16);
  return {
    r: (num >> 16) & 255,
    g: (num >> 8) & 255,
    b: num & 255
  };
}

function toHex({ r, g, b }) {
  const channel = (v) => clamp(Math.round(v), 0, 255).toString(16).padStart(2, '0');
  return '#' + channel(r) + channel(g) + channel(b);
}

function blendHex(hexA, hexB, t) {
  const a = parseHex(hexA);
  const b = parseHex(hexB);
  const k = clamp(t, 0, 1);
  return toHex({
    r: lerp(a.r, b.r, k),
    g: lerp(a.g, b.g, k),
    b: lerp(a.b, b.b, k)
  });
}

export function isValidWeather(weather) {
  return typeof weather === 'string' && Object.hasOwn(WEATHER_PRESETS, weather);
}

export function normalizeHours(hours) {
  if (typeof hours !== 'number' || !Number.isFinite(hours)) {
    throw new RangeError('timeOfDayHours must be a finite number');
  }
  const wrapped = ((hours % 24) + 24) % 24;
  return wrapped === 24 ? 0 : wrapped;
}

export function getDayPhase(timeOfDayHours) {
  const h = normalizeHours(timeOfDayHours);
  if (h >= 5.0 && h < 8.0) return 'dawn';
  if (h >= 8.0 && h < 17.5) return 'day';
  if (h >= 17.5 && h < 20.5) return 'dusk';
  return 'night';
}

export function formatTimeOfDay(timeOfDayHours) {
  const h = normalizeHours(timeOfDayHours);
  const totalMinutes = Math.floor(h * 60 + 1e-6) % (24 * 60);
  const hh = Math.floor(totalMinutes / 60);
  const mm = totalMinutes % 60;
  return String(hh).padStart(2, '0') + ':' + String(mm).padStart(2, '0');
}

export function computeAtmosphereLighting(timeOfDayHours, weather = 'clear') {
  if (!isValidWeather(weather)) {
    throw new RangeError('Unknown weather preset: ' + String(weather));
  }
  const h = normalizeHours(timeOfDayHours);
  const preset = WEATHER_PRESETS[weather];

  let prev = LIGHT_STOPS[0];
  let next = LIGHT_STOPS[LIGHT_STOPS.length - 1];
  for (let i = 0; i < LIGHT_STOPS.length - 1; i++) {
    if (h >= LIGHT_STOPS[i].hour && h <= LIGHT_STOPS[i + 1].hour) {
      prev = LIGHT_STOPS[i];
      next = LIGHT_STOPS[i + 1];
      break;
    }
  }
  const span = Math.max(1e-6, next.hour - prev.hour);
  const t = smoothstep((h - prev.hour) / span);

  const baseSunColor = blendHex(prev.sunColor, next.sunColor, t);
  const baseAmbientColor = blendHex(prev.ambientColor, next.ambientColor, t);
  const baseFogColor = blendHex(prev.fogColor, next.fogColor, t);
  const baseSkyTop = blendHex(prev.skyTop, next.skyTop, t);
  const baseSkyBottom = blendHex(prev.skyBottom, next.skyBottom, t);

  const fogColorHex = preset.fogTintHex ? blendHex(baseFogColor, preset.fogTintHex, 0.55) : baseFogColor;
  const ambientColorHex = preset.ambientTintHex ? blendHex(baseAmbientColor, preset.ambientTintHex, weather === 'aurora' ? 0.45 : 0.4) : baseAmbientColor;
  const skyTopHex = weather === 'aurora'
    ? blendHex(baseSkyTop, '#1b6d6b', 0.35)
    : (preset.fogTintHex ? blendHex(baseSkyTop, preset.fogTintHex, weather === 'storm' ? 0.5 : 0.25) : baseSkyTop);
  const skyBottomHex = preset.fogTintHex ? blendHex(baseSkyBottom, preset.fogTintHex, 0.45) : baseSkyBottom;

  const baseStarOpacity = lerp(prev.starOpacity, next.starOpacity, t);
  const starOpacity = weather === 'rain' || weather === 'storm'
    ? Number((baseStarOpacity * 0.15).toFixed(3))
    : weather === 'aurora'
      ? Number(clamp(baseStarOpacity + 0.2, 0, 1).toFixed(3))
      : Number(baseStarOpacity.toFixed(3));

  const round3 = (v) => Number(v.toFixed(3));

  return {
    phase: getDayPhase(h),
    timeOfDayHours: round3(h),
    formattedTime: formatTimeOfDay(h),
    weather: preset.id,
    weatherLabel: preset.label,
    particleHint: preset.particleHint,
    wetness: preset.wetness,
    sunElevation: round3(lerp(prev.sunElevation, next.sunElevation, t)),
    sunAzimuth: round3(lerp(prev.sunAzimuth, next.sunAzimuth, t) % 360),
    sunColorHex: baseSunColor,
    sunIntensity: round3(Math.max(0.08, lerp(prev.sunIntensity, next.sunIntensity, t) * preset.sunIntensityMultiplier)),
    ambientColorHex,
    ambientIntensity: round3(Math.max(0.2, lerp(prev.ambientIntensity, next.ambientIntensity, t) * preset.ambientIntensityMultiplier)),
    fogColorHex,
    fogDensity: Number((lerp(prev.fogDensity, next.fogDensity, t) * preset.fogDensityMultiplier).toFixed(5)),
    skyTopHex,
    skyBottomHex,
    starOpacity,
    exposure: round3(clamp(lerp(prev.exposure, next.exposure, t) + preset.exposureOffset, 0.65, 1.25))
  };
}

export function createAtmosphereState(options = {}) {
  const {
    timeOfDayHours = 10.0,
    timeScale = 1.0,
    paused = false
  } = options;
  const weather = Object.hasOwn(options, 'weather') ? options.weather : 'clear';
  if (!isValidWeather(weather)) {
    throw new RangeError('Unknown weather preset: ' + String(weather));
  }
  if (typeof timeScale !== 'number' || !Number.isFinite(timeScale) || timeScale < 0) {
    throw new RangeError('timeScale must be a finite non-negative number');
  }
  const normalized = normalizeHours(timeOfDayHours);
  const lighting = computeAtmosphereLighting(normalized, weather);
  return {
    timeOfDayHours: normalized,
    weather,
    timeScale,
    paused: Boolean(paused),
    phase: lighting.phase,
    formattedTime: lighting.formattedTime,
    lighting
  };
}

export function stepAtmosphere(state, dtSeconds) {
  if (!state || typeof state !== 'object') {
    throw new TypeError('Atmosphere state is required');
  }
  const dt = typeof dtSeconds === 'number' && Number.isFinite(dtSeconds) && dtSeconds > 0 ? dtSeconds : 0;
  if (state.paused || dt === 0 || state.timeScale === 0) {
    return state;
  }
  // At timeScale = 1.0, 1 real second equals 1 in-game minute (24 real min per full day).
  const nextHours = normalizeHours(state.timeOfDayHours + (dt * state.timeScale) / 60);
  const lighting = computeAtmosphereLighting(nextHours, state.weather);
  return {
    ...state,
    timeOfDayHours: nextHours,
    phase: lighting.phase,
    formattedTime: lighting.formattedTime,
    lighting
  };
}

export function setTimeOfDay(state, hours) {
  if (!state || typeof state !== 'object') {
    throw new TypeError('Atmosphere state is required');
  }
  const nextHours = normalizeHours(hours);
  const lighting = computeAtmosphereLighting(nextHours, state.weather);
  return {
    ...state,
    timeOfDayHours: nextHours,
    phase: lighting.phase,
    formattedTime: lighting.formattedTime,
    lighting
  };
}

export function setWeather(state, weather) {
  if (!state || typeof state !== 'object') {
    throw new TypeError('Atmosphere state is required');
  }
  if (!isValidWeather(weather)) {
    throw new RangeError('Unknown weather preset: ' + String(weather));
  }
  const lighting = computeAtmosphereLighting(state.timeOfDayHours, weather);
  return {
    ...state,
    weather,
    phase: lighting.phase,
    formattedTime: lighting.formattedTime,
    lighting
  };
}

export function setAtmospherePaused(state, paused) {
  if (!state || typeof state !== 'object') {
    throw new TypeError('Atmosphere state is required');
  }
  return { ...state, paused: Boolean(paused) };
}
