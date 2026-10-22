/**
 * Skill / ability effect animation logic.
 * Timing, phases, and visual intensity curves.
 */

import { energyPulse } from './animationCore.mjs';

export const SKILL_DEFINITIONS = {
  magmaForge: {
    region: 'emberforge',
    duration: 1.4,
    phases: ['windup', 'strike', 'impact'],
    color: 0xff5500
  },
  coralSurge: {
    region: 'tideglass',
    duration: 1.6,
    phases: ['gather', 'release', 'splash'],
    color: 0x00e5ff
  },
  rimeBarrier: {
    region: 'frostspire',
    duration: 2.0,
    phases: ['raise', 'hold', 'shatter'],
    color: 0x80f0ff
  },
  rootstriderCall: {
    region: 'verdant',
    duration: 1.8,
    phases: ['summon', 'grow', 'settle'],
    color: 0x66bb6a
  },
  shadeStep: {
    region: 'umbral',
    duration: 0.9,
    phases: ['dissolve', 'travel', 'reform'],
    color: 0xcc66ff
  },
  starRift: {
    region: 'celestial',
    duration: 1.5,
    phases: ['open', 'channel', 'close'],
    color: 0x4be9ef
  }
};

/**
 * Returns current phase and intensity for a skill.
 * @param {string} skillId
 * @param {number} elapsed time since cast start
 */
export function getSkillPhase(skillId, elapsed) {
  const def = SKILL_DEFINITIONS[skillId];
  if (!def) return { phase: 'idle', intensity: 0, progress: 0 };

  const progress = Math.min(elapsed / def.duration, 1);
  const phaseCount = def.phases.length;
  const phaseIndex = Math.min(Math.floor(progress * phaseCount), phaseCount - 1);
  const phaseProgress = (progress * phaseCount) % 1;

  let intensity = 0;
  if (phaseIndex === 0) intensity = phaseProgress;
  else if (phaseIndex === phaseCount - 1) intensity = 1 - phaseProgress;
  else intensity = 0.7 + energyPulse(elapsed, 0, 0.3, 6);

  return {
    phase: def.phases[phaseIndex],
    intensity,
    progress,
    color: def.color,
    finished: progress >= 1
  };
}

/**
 * Simple projectile or area effect parameters.
 */
export function getEffectParams(skillId, phase) {
  const def = SKILL_DEFINITIONS[skillId];
  if (!def) return null;

  const base = { color: def.color, scale: 1, opacity: 1 };

  switch (phase) {
    case 'windup':
    case 'gather':
    case 'raise':
    case 'summon':
    case 'dissolve':
    case 'open':
      return { ...base, scale: 0.4, opacity: 0.6 };
    case 'strike':
    case 'release':
    case 'hold':
    case 'grow':
    case 'travel':
    case 'channel':
      return { ...base, scale: 1.2, opacity: 1 };
    case 'impact':
    case 'splash':
    case 'shatter':
    case 'settle':
    case 'reform':
    case 'close':
      return { ...base, scale: 0.8, opacity: 0.4 };
    default:
      return base;
  }
}
