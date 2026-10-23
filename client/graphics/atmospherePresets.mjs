export const ATMOSPHERES = Object.freeze({
  golden: Object.freeze({ label: 'Goldene Stunde', elevation: 18, azimuth: 215, skyElevation: 18, sun: 0xffdfb2, intensity: 3.0, ambient: 1.1, fog: 0xaab9b0, density: 0.010, exposure: 0.91, wetness: 0, rain: false }),
  daylight: Object.freeze({ label: 'Klares Tageslicht', elevation: 48, azimuth: 165, skyElevation: 48, sun: 0xfff5e5, intensity: 3.4, ambient: 1.25, fog: 0xb9cbd1, density: 0.007, exposure: 0.85, wetness: 0, rain: false }),
  bluehour: Object.freeze({ label: 'Blaue Stunde', elevation: 12, azimuth: 285, skyElevation: -5, sun: 0x9ebcfa, intensity: 0.8, ambient: 0.55, fog: 0x324962, density: 0.015, exposure: 1.0, wetness: 0.12, rain: false }),
  rain: Object.freeze({ label: 'Regen', elevation: 32, azimuth: 215, skyElevation: 8, sun: 0xcbd5d9, intensity: 0.75, ambient: 1.5, fog: 0x899b9f, density: 0.022, exposure: 0.87, wetness: 0.8, rain: true })
});

export function atmospherePreset(value) { return Object.hasOwn(ATMOSPHERES, value) ? value : 'golden'; }
