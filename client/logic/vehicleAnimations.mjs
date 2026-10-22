/**
 * Vehicle / mount animation logic.
 * Procedural hover, wheel/track spin, and energy trails.
 */

import { energyPulse, idleBob } from './animationCore.mjs';

export const VEHICLE_TYPES = {
  magmaCrawler: {
    region: 'emberforge',
    hoverAmplitude: 0.08,
    wheelSpeed: 2.4,
    trailColor: 0xff5500
  },
  coralSkimmer: {
    region: 'tideglass',
    hoverAmplitude: 0.12,
    finSpeed: 1.8,
    trailColor: 0x00e5ff
  },
  iceGlider: {
    region: 'frostspire',
    hoverAmplitude: 0.15,
    wingSpeed: 1.5,
    trailColor: 0x80f0ff
  },
  vineRunner: {
    region: 'verdant',
    hoverAmplitude: 0.06,
    trackSpeed: 2.0,
    trailColor: 0x66bb6a
  },
  shadeRover: {
    region: 'umbral',
    hoverAmplitude: 0.1,
    wheelSpeed: 2.2,
    trailColor: 0xcc66ff
  },
  quantumFlyer: {
    region: 'celestial',
    hoverAmplitude: 0.18,
    enginePulse: 3.0,
    trailColor: 0x4be9ef
  },
  galeCruiser: {
    region: 'stormspire',
    hoverAmplitude: 0.14,
    sailSpeed: 1.6,
    trailColor: 0x59d4e3
  }
};

/**
 * Procedural vehicle pose offsets.
 * @param {string} typeKey
 * @param {number} time
 * @param {number} speed 0..1
 */
export function getVehicleOffsets(typeKey, time, speed = 0) {
  const type = VEHICLE_TYPES[typeKey];
  if (!type) return { y: 0, roll: 0, glow: 1 };

  const hover = idleBob(time, type.hoverAmplitude, 1.4 + speed);
  const tilt = Math.sin(time * 0.7) * 0.04 * speed;

  return {
    y: hover,
    roll: tilt,
    pitch: speed * 0.06,
    glow: energyPulse(time, 0.5, 1.0, type.enginePulse || 2.0),
    wheelRotation: time * (type.wheelSpeed || 2) * speed,
    trailIntensity: speed
  };
}

/**
 * Returns suggested trail particle parameters for a vehicle.
 */
export function getTrailParams(typeKey, speed) {
  const type = VEHICLE_TYPES[typeKey];
  if (!type || speed < 0.05) return null;
  return {
    color: type.trailColor,
    density: Math.floor(4 + speed * 8),
    lifetime: 0.6 + speed * 0.4,
    spread: 0.3
  };
}
