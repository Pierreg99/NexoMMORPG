/**
 * NexoMMORPG Animation Logic – barrel export.
 * Import everything needed for character, vehicle, skill and ambient animations.
 */

export * from './animationCore.mjs';
export * from './characterAnimations.mjs';
export * from './vehicleAnimations.mjs';
export * from './skillAnimations.mjs';
export * from './regionEffects.mjs';
export * from './auralisSlice.mjs';

/**
 * Convenience factory that returns a ready-to-use animation controller.
 */
export function createAnimationController(region = 'nexus') {
  return {
    region,
    getCharacterOffsets: (state, time, moving) =>
      import('./characterAnimations.mjs').then(m => m.getCharacterOffsets(state, time, moving)),
    getVehicleOffsets: (type, time, speed) =>
      import('./vehicleAnimations.mjs').then(m => m.getVehicleOffsets(type, time, speed)),
    getSkillPhase: (skillId, elapsed) =>
      import('./skillAnimations.mjs').then(m => m.getSkillPhase(skillId, elapsed)),
    getAmbientIntensity: (time) =>
      import('./regionEffects.mjs').then(m => m.getAmbientIntensity(region, time))
  };
}
