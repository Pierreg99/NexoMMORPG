import { graphicsProfile } from './graphicsProfiles.mjs';
import { atmospherePreset } from './atmospherePresets.mjs';
export const GRAPHICS_SAVE_KEY = 'nexo-graphics-v1';
export function readGraphicsSettings(raw, defaults = {}) {
  let saved;
  try { saved = JSON.parse(raw); } catch { /* Unavailable or malformed preferences use device defaults. */ }
  return {
    quality: graphicsProfile(saved?.quality ?? defaults.quality),
    atmosphere: atmospherePreset(saved?.atmosphere ?? defaults.atmosphere),
    reducedMotion: typeof saved?.reducedMotion === 'boolean' ? saved.reducedMotion : Boolean(defaults.reducedMotion)
  };
}
