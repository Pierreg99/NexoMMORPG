# NexoMMORPG Animation Logic

Modular ES modules (`.mjs`) for animation state, procedural offsets and effect timing.

## Modules

| File | Purpose |
|------|---------|
| `animationCore.mjs` | Base constants, state machine, math helpers |
| `characterAnimations.mjs` | Character states, clip mapping, limb offsets |
| `vehicleAnimations.mjs` | Vehicle / mount hover, wheels, trails |
| `skillAnimations.mjs` | Skill phases, intensity curves, effect params |
| `regionEffects.mjs` | Ambient region pulses and particle parameters |
| `index.mjs` | Barrel export + convenience controller |

## Usage (Three.js)

```js
import { AnimationStateMachine, ANIMATION_STATES, getCharacterOffsets } from './logic/index.mjs';

const sm = new AnimationStateMachine();
sm.transition(ANIMATION_STATES.WALK);

function update(time, dt) {
  sm.update(dt);
  const offsets = getCharacterOffsets(sm.current, time, true);
  // apply offsets to bones or procedural meshes
}
```

These modules are independent of specific GLB clips and can drive both real AnimationMixer clips and procedural geometry.
