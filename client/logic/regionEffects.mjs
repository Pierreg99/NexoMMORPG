/**
 * Region-wide ambient and environmental animation logic.
 * Crystal pulses, lava flow, wind ribbons, etc.
 */

import { energyPulse, idleBob } from './animationCore.mjs';

export const REGION_AMBIENT = {
  emberforge: {
    pulseSpeed: 1.2,
    particleColor: 0xff5500,
    flowDirection: [0.2, 0, -0.1]
  },
  tideglass: {
    pulseSpeed: 0.8,
    particleColor: 0x00e5ff,
    flowDirection: [0, 0.1, 0.3]
  },
  frostspire: {
    pulseSpeed: 0.6,
    particleColor: 0x80f0ff,
    flowDirection: [0, -0.05, 0]
  },
  verdant: {
    pulseSpeed: 0.9,
    particleColor: 0x66bb6a,
    flowDirection: [0.1, 0.05, 0.1]
  },
  umbral: {
    pulseSpeed: 1.4,
    particleColor: 0xcc66ff,
    flowDirection: [0, 0, -0.2]
  },
  celestial: {
    pulseSpeed: 1.0,
    particleColor: 0x4be9ef,
    flowDirection: [0, 0.2, 0]
  },
  stormspire: {
    pulseSpeed: 2.0,
    particleColor: 0x59d4e3,
    flowDirection: [0.4, 0.1, 0.2]
  },
  nexus: {
    pulseSpeed: 0.7,
    particleColor: 0x5af0fc,
    flowDirection: [0, 0.05, 0]
  }
};

/**
 * Ambient intensity for a region crystal or landmark.
 */
export function getAmbientIntensity(region, time) {
  const ambient = REGION_AMBIENT[region];
  if (!ambient) return 0.7;
  return energyPulse(time, 0.4, 1.0, ambient.pulseSpeed);
}

/**
 * Simple particle emitter parameters for a region.
 */
export function getAmbientParticles(region, time) {
  const ambient = REGION_AMBIENT[region];
  if (!ambient) return null;

  return {
    color: ambient.particleColor,
    intensity: getAmbientIntensity(region, time),
    flow: ambient.flowDirection,
    bob: idleBob(time, 0.02, 0.5)
  };
}

/**
 * Nexus crystal multi-color cycle.
 */
export function getNexusCrystalColors(time) {
  const regions = ['emberforge', 'tideglass', 'frostspire', 'verdant', 'umbral', 'celestial'];
  const cycle = (time * 0.15) % regions.length;
  const index = Math.floor(cycle);
  const next = (index + 1) % regions.length;
  const t = cycle - index;

  return {
    current: REGION_AMBIENT[regions[index]]?.particleColor || 0x5af0fc,
    next: REGION_AMBIENT[regions[next]]?.particleColor || 0x5af0fc,
    blend: t
  };
}
