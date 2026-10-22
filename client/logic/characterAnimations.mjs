/**
 * Character animation logic for NexoMMORPG regions.
 * Provides state-driven procedural offsets and clip name mapping.
 */

import { ANIMATION_STATES, idleBob, walkStep, energyPulse } from './animationCore.mjs';

export const CHARACTER_CLIPS = {
  [ANIMATION_STATES.IDLE]: 'Idle',
  [ANIMATION_STATES.WALK]: 'Walk',
  [ANIMATION_STATES.RUN]: 'Run',
  [ANIMATION_STATES.ATTACK]: 'Attack_A',
  [ANIMATION_STATES.CAST]: 'Cast',
  [ANIMATION_STATES.HIT]: 'Hit',
  [ANIMATION_STATES.DEATH]: 'Death',
  [ANIMATION_STATES.JUMP]: 'Jump'
};

export const REGION_CHARACTERS = {
  emberforge: {
    id: 'emberforge-warden',
    preferredIdle: 'Idle',
    attackSpeed: 1.1,
    glowColor: 0xff9770
  },
  tideglass: {
    id: 'tideglass-scout',
    preferredIdle: 'Idle',
    attackSpeed: 1.0,
    glowColor: 0x61ebdc
  },
  frostspire: {
    id: 'frostspire-sentinel',
    preferredIdle: 'Idle',
    attackSpeed: 0.9,
    glowColor: 0x5af0fc
  },
  verdant: {
    id: 'verdant-guardian',
    preferredIdle: 'Idle',
    attackSpeed: 0.95,
    glowColor: 0x8bc34a
  },
  umbral: {
    id: 'umbral-shade',
    preferredIdle: 'Idle',
    attackSpeed: 1.2,
    glowColor: 0xff6da8
  },
  celestial: {
    id: 'celestial-aether',
    preferredIdle: 'Idle',
    attackSpeed: 1.05,
    glowColor: 0x4be9ef
  }
};

/**
 * Returns procedural offsets for a character based on current state.
 * @param {string} state
 * @param {number} time
 * @param {boolean} moving
 */
export function getCharacterOffsets(state, time, moving = false) {
  const bob = idleBob(time);
  const step = moving ? walkStep(time) : 0;

  switch (state) {
    case ANIMATION_STATES.WALK:
    case ANIMATION_STATES.RUN:
      return {
        bodyY: bob * 0.5,
        leftLeg: step,
        rightLeg: -step,
        leftArm: -step * 0.6,
        rightArm: step * 0.6
      };
    case ANIMATION_STATES.ATTACK:
      return {
        bodyY: bob * 0.3,
        attackPhase: Math.sin(time * 8) * 0.4
      };
    case ANIMATION_STATES.CAST:
      return {
        bodyY: bob,
        glow: energyPulse(time),
        castRise: Math.sin(time * 3) * 0.15
      };
    default:
      return {
        bodyY: bob,
        leftArm: idleBob(time, 0.02, 1.2),
        rightArm: idleBob(time + 0.5, 0.02, 1.2)
      };
  }
}

/**
 * Maps region + state to preferred clip name.
 */
export function getClipForState(region, state) {
  const base = CHARACTER_CLIPS[state] || 'Idle';
  const char = REGION_CHARACTERS[region];
  if (!char) return base;
  if (state === ANIMATION_STATES.IDLE) return char.preferredIdle;
  return base;
}
