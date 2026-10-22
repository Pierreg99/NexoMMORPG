/**
 * NexoMMORPG Animation Core
 * Base utilities for procedural and clip-driven animations.
 * Compatible with Three.js AnimationMixer.
 */

export const ANIMATION_STATES = {
  IDLE: 'idle',
  WALK: 'walk',
  RUN: 'run',
  ATTACK: 'attack',
  CAST: 'cast',
  HIT: 'hit',
  DEATH: 'death',
  JUMP: 'jump',
  MOUNT: 'mount',
  SPECIAL: 'special'
};

export const REGION_COLORS = {
  emberforge: { primary: 0xe85d6d, glow: 0xff9770 },
  tideglass: { primary: 0x5b90ea, glow: 0x61ebdc },
  frostspire: { primary: 0x7ec8e3, glow: 0x5af0fc },
  verdant: { primary: 0x4caf50, glow: 0x8bc34a },
  umbral: { primary: 0x8d69d9, glow: 0xff6da8 },
  celestial: { primary: 0xe0edf2, glow: 0x4be9ef },
  stormspire: { primary: 0x6b8dac, glow: 0x59d4e3 },
  nexus: { primary: 0x32c9de, glow: 0x5af0fc }
};

/**
 * Simple state machine for animation blending.
 */
export class AnimationStateMachine {
  constructor(initial = ANIMATION_STATES.IDLE) {
    this.current = initial;
    this.previous = null;
    this.blendTime = 0.25;
    this.elapsed = 0;
  }

  transition(to) {
    if (to === this.current) return;
    this.previous = this.current;
    this.current = to;
    this.elapsed = 0;
  }

  update(dt) {
    this.elapsed += dt;
    return Math.min(this.elapsed / this.blendTime, 1);
  }
}

/**
 * Procedural bob / idle offset.
 */
export function idleBob(time, amplitude = 0.03, frequency = 1.8) {
  return Math.sin(time * frequency) * amplitude;
}

/**
 * Walk cycle step offset for limbs.
 */
export function walkStep(time, speed = 1, amplitude = 0.12) {
  return Math.sin(time * 10 * speed) * amplitude;
}

/**
 * Simple pulse for glow / energy effects.
 */
export function energyPulse(time, min = 0.4, max = 1.0, frequency = 2.5) {
  const t = (Math.sin(time * frequency) + 1) * 0.5;
  return min + t * (max - min);
}
