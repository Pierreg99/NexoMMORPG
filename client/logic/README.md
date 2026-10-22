# NexoMMORPG Client Logic

Independent ES modules for animation and the Auralis solo gameplay slice.

## Modules

| File | Purpose |
| --- | --- |
| `animationCore.mjs` | Animation states, blend timing and math helpers |
| `characterAnimations.mjs` | Character states, clip mapping and procedural offsets |
| `vehicleAnimations.mjs` | Mount hover, wheel motion and trails |
| `skillAnimations.mjs` | Skill phases, intensity curves and effect parameters |
| `regionEffects.mjs` | Ambient pulses and particle parameters |
| `auralisSlice.mjs` | World bounds, tree collision, encounter, quest, pickups and save schema |
| `index.mjs` | Barrel exports and animation controller |

## Auralis solo slice

`auralisSlice.mjs` is renderer-independent. It keeps movement and quest state in plain objects, so the GLB scene can apply the rules without coupling them to Three.js.

The first local loop is:

1. Reach the dragon and press E to begin **First Contact**.
2. Find and collect three visible Nexus shards.
3. Return to the dragon and claim 25 Nexus Essence.
4. Continue from the saved position and quest state after a reload.

Tree positions are exported from this module and reused by the scene, keeping the visible trunks aligned with collision checks. Save data uses a versioned localStorage key. This is a local prototype; the save and reward are not server-authoritative.

## Animation usage

```js
import { AnimationStateMachine, ANIMATION_STATES, getCharacterOffsets } from './index.mjs';

const machine = new AnimationStateMachine();
machine.transition(ANIMATION_STATES.WALK);

function update(time, dt) {
  machine.update(dt);
  const offsets = getCharacterOffsets(machine.current, time, true);
  // apply offsets to bones or procedural meshes
}
```

Animation modules remain independent of specific GLB clips and can drive both AnimationMixer clips and procedural geometry.
