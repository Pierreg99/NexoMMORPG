/**
 * NexoMMORPG Animation, World & Combat Logic – barrel export.
 * Import everything needed for character, vehicle, skill, ambient animations, N1 world expansion and N2 combat.
 */

export * from './animationCore.mjs';
export * from './characterAnimations.mjs';
export * from './vehicleAnimations.mjs';
export * from './skillAnimations.mjs';
export * from './regionEffects.mjs';
export * from './auralisSlice.mjs';
export * from './atmosphere-cycle.mjs';
export * from './world-expansion.mjs';
export * from './combat-overdrive.mjs';
export * from './progression-rpg.mjs';
export * from './avatar-mounts.mjs';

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
