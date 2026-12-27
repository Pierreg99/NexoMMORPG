/**
 * NexoMMORPG Slice N4 — 3D Three.js Sync for Skin Palette Tinting,
 * Dragon Mount Rigging (GLB + procedural wing-glider fallback) & Companion Followers.
 */
import * as THREE from 'three';

function collectMaterials(root) {
  const result = [];
  if (!root) return result;
  root.traverse(obj => {
    if (!obj.isMesh || !obj.material) return;
    const mats = Array.isArray(obj.material) ? obj.material : [obj.material];
    for (const mat of mats) {
      if (mat && !result.includes(mat)) result.push(mat);
    }
  });
  return result;
}

function disposeObjectTree(root, mixer = null) {
  if (mixer) {
    mixer.stopAllAction();
    if (root) mixer.uncacheRoot(root);
  }
  if (!root) return;
  const geometries = new Set();
  const materials = new Set();
  const textures = new Set();
  const skeletons = new Set();
  root.traverse(obj => {
    if (obj.isSkinnedMesh && obj.skeleton) skeletons.add(obj.skeleton);
    if (!obj.isMesh) return;
    if (obj.geometry) geometries.add(obj.geometry);
    const mats = Array.isArray(obj.material) ? obj.material : [obj.material];
    for (const m of mats) {
      if (!m) continue;
      materials.add(m);
      for (const value of Object.values(m)) {
        if (value?.isTexture) textures.add(value);
      }
    }
  });
  for (const s of skeletons) s.dispose();
  for (const g of geometries) g.dispose();
  for (const t of textures) t.dispose();
  for (const m of materials) m.dispose();
}

function buildProceduralDragonMount(mount) {
  const group = new THREE.Group();
  const rig = mount?.fallbackRig || {
    primaryColor: '#32c9de',
    accentColor: '#284c7d',
    glowColor: '#5af0fc'
  };
  const bodyMat = new THREE.MeshStandardMaterial({
    color: new THREE.Color(rig.primaryColor),
    roughness: 0.42,
    metalness: 0.28
  });
  const accentMat = new THREE.MeshStandardMaterial({
    color: new THREE.Color(rig.accentColor),
    roughness: 0.38,
    metalness: 0.45
  });
  const glowMat = new THREE.MeshStandardMaterial({
    color: new THREE.Color(rig.glowColor),
    emissive: new THREE.Color(rig.glowColor),
    emissiveIntensity: 0.85,
    roughness: 0.2,
    metalness: 0.1
  });

  const torso = new THREE.Mesh(new THREE.CapsuleGeometry(0.42, 1.35, 6, 12), bodyMat);
  torso.rotation.x = Math.PI / 2;
  torso.position.set(0, 0.55, 0);
  group.add(torso);

  const head = new THREE.Mesh(new THREE.ConeGeometry(0.32, 0.85, 6), accentMat);
  head.rotation.x = -Math.PI / 2;
  head.position.set(0, 0.72, -1.25);
  group.add(head);

  const crest = new THREE.Mesh(new THREE.OctahedronGeometry(0.18, 0), glowMat);
  crest.position.set(0, 0.96, -1.05);
  group.add(crest);

  const wingGeo = new THREE.BoxGeometry(1.75, 0.06, 0.78);
  const leftWingPivot = new THREE.Group();
  leftWingPivot.position.set(-0.36, 0.72, -0.05);
  const leftWing = new THREE.Mesh(wingGeo, accentMat);
  leftWing.position.set(-0.88, 0, 0.1);
  leftWingPivot.add(leftWing);
  group.add(leftWingPivot);

  const rightWingPivot = new THREE.Group();
  rightWingPivot.position.set(0.36, 0.72, -0.05);
  const rightWing = new THREE.Mesh(wingGeo, accentMat);
  rightWing.position.set(0.88, 0, 0.1);
  rightWingPivot.add(rightWing);
  group.add(rightWingPivot);

  const tail = new THREE.Mesh(new THREE.ConeGeometry(0.22, 1.35, 6), bodyMat);
  tail.rotation.x = Math.PI / 2;
  tail.position.set(0, 0.45, 1.35);
  group.add(tail);

  group.userData.wings = { leftWingPivot, rightWingPivot };
  return group;
}

function buildProceduralCompanionWisp(companion) {
  const group = new THREE.Group();
  const colors = companion?.colors || ['#5af0fc', '#32c9de', '#e0edf2'];
  const coreMat = new THREE.MeshStandardMaterial({
    color: new THREE.Color(colors[0]),
    emissive: new THREE.Color(colors[0]),
    emissiveIntensity: 1.1,
    roughness: 0.15,
    metalness: 0.2
  });
  const ringMat = new THREE.MeshStandardMaterial({
    color: new THREE.Color(colors[1] || colors[0]),
    emissive: new THREE.Color(colors[2] || colors[0]),
    emissiveIntensity: 0.6,
    roughness: 0.25,
    metalness: 0.55
  });

  const core = new THREE.Mesh(new THREE.OctahedronGeometry(0.22, 1), coreMat);
  group.add(core);

  const ring = new THREE.Mesh(new THREE.TorusGeometry(0.34, 0.032, 8, 24), ringMat);
  ring.rotation.x = Math.PI / 2.4;
  group.add(ring);

  group.userData.wispRing = ring;
  return group;
}

/**
 * Applies a cosmetic skin palette cleanly onto a loaded GLB avatar's materials.
 * Caches original base colors in material.userData so repeated skin swaps stay faithful.
 */
export function applySkinPaletteToActor(actorRoot, skin) {
  if (!actorRoot || !skin?.colors) return 0;
  const baseColor = new THREE.Color(skin.colors.base);
  const secondaryColor = new THREE.Color(skin.colors.secondary);
  const trimColor = new THREE.Color(skin.colors.trim);
  const glowColor = new THREE.Color(skin.colors.glow);

  const materials = collectMaterials(actorRoot);
  let updated = 0;

  materials.forEach((mat, index) => {
    if (!mat.color) return;
    if (!mat.userData.__nexoBaseColor) {
      mat.userData.__nexoBaseColor = mat.color.clone();
    }
    if (mat.emissive && !mat.userData.__nexoBaseEmissive) {
      mat.userData.__nexoBaseEmissive = mat.emissive.clone();
      mat.userData.__nexoBaseEmissiveIntensity = mat.emissiveIntensity ?? 0;
    }

    const name = (mat.name || '').toLowerCase();
    const orig = mat.userData.__nexoBaseColor;
    let tint = baseColor;
    let blend = 0.42;

    if (/glow|emissive|visor|core|energy|crystal/.test(name)) {
      tint = glowColor;
      blend = 0.72;
      if (mat.emissive) {
        mat.emissive.copy(glowColor);
        mat.emissiveIntensity = Math.max(0.55, mat.userData.__nexoBaseEmissiveIntensity || 0);
      }
    } else if (/trim|metal|buckle|gold|edge|accent/.test(name) || index % 3 === 2) {
      tint = trimColor;
      blend = 0.36;
      if (mat.emissive && mat.userData.__nexoBaseEmissive) {
        mat.emissive.copy(mat.userData.__nexoBaseEmissive);
        mat.emissiveIntensity = mat.userData.__nexoBaseEmissiveIntensity || 0;
      }
    } else if (/cloth|cape|pants|boot|under|dark|secondary/.test(name) || index % 3 === 1) {
      tint = secondaryColor;
      blend = 0.48;
      if (mat.emissive && mat.userData.__nexoBaseEmissive) {
        mat.emissive.copy(mat.userData.__nexoBaseEmissive);
        mat.emissiveIntensity = mat.userData.__nexoBaseEmissiveIntensity || 0;
      }
    } else {
      if (mat.emissive) {
        mat.emissive.copy(glowColor).multiplyScalar(0.18);
        mat.emissiveIntensity = Math.max(0.18, mat.userData.__nexoBaseEmissiveIntensity || 0);
      }
    }

    mat.color.copy(orig).lerp(tint, blend);
    mat.needsUpdate = true;
    updated += 1;
  });

  return updated;
}

export function createMountAvatarSync({ scene, loader, surfaces = null }) {
  let mountActor = null;
  let activeMountId = null;
  let mountLoadVersion = 0;

  let companionActor = null;
  let activeCompanionId = null;
  let companionLoadVersion = 0;

  function clearMount() {
    mountLoadVersion += 1;
    if (mountActor) {
      scene.remove(mountActor.root);
      disposeObjectTree(mountActor.root, mountActor.mixer);
      mountActor = null;
    }
    activeMountId = null;
  }

  function clearCompanion() {
    companionLoadVersion += 1;
    if (companionActor) {
      scene.remove(companionActor.root);
      disposeObjectTree(companionActor.root, companionActor.mixer);
      companionActor = null;
    }
    activeCompanionId = null;
  }

  function playBestClip(actor, wantedList) {
    if (!actor?.mixer || !actor.clips?.length) return;
    const names = actor.clips.map(c => c.name);
    const pick = wantedList.find(n => names.includes(n)) || names[0];
    if (!pick || actor.currentClip === pick) return;
    const clip = actor.clips.find(c => c.name === pick);
    if (!clip) return;
    const action = actor.mixer.clipAction(clip);
    action.reset().fadeIn(0.2).play();
    actor.action?.fadeOut(0.2);
    actor.action = action;
    actor.currentClip = pick;
  }

  async function ensureMountLoaded(mount) {
    const version = ++mountLoadVersion;
    activeMountId = mount.id;

    // Immediate procedural fallback while GLB loads (or if GLB is unavailable)
    const fallbackRoot = buildProceduralDragonMount(mount);
    if (mountActor) {
      scene.remove(mountActor.root);
      disposeObjectTree(mountActor.root, mountActor.mixer);
    }
    scene.add(fallbackRoot);
    mountActor = { root: fallbackRoot, mixer: null, clips: [], action: null, currentClip: null, procedural: true };

    if (!mount.glbPath || !loader) return;
    try {
      const gltf = await loader.loadAsync('../' + mount.glbPath);
      if (version !== mountLoadVersion) {
        disposeObjectTree(gltf.scene);
        return;
      }
      const root = gltf.scene;
      root.scale.setScalar(0.92);
      surfaces?.enhance?.(root, 'creature');
      const clips = gltf.animations || [];
      const mixer = clips.length ? new THREE.AnimationMixer(root) : null;

      if (mountActor) {
        scene.remove(mountActor.root);
        disposeObjectTree(mountActor.root, mountActor.mixer);
      }
      scene.add(root);
      mountActor = { root, mixer, clips, action: null, currentClip: null, procedural: false };
      playBestClip(mountActor, ['Idle', 'Walk', 'Fly']);
    } catch {
      // Keep procedural wing-glider fallback cleanly
    }
  }

  async function ensureCompanionLoaded(companion) {
    const version = ++companionLoadVersion;
    activeCompanionId = companion.id;

    const wispRoot = buildProceduralCompanionWisp(companion);
    if (companionActor) {
      scene.remove(companionActor.root);
      disposeObjectTree(companionActor.root, companionActor.mixer);
    }
    scene.add(wispRoot);
    companionActor = { root: wispRoot, mixer: null, clips: [], action: null, currentClip: null, procedural: true };

    if (!companion.glbPath || !loader) return;
    try {
      const gltf = await loader.loadAsync('../' + companion.glbPath);
      if (version !== companionLoadVersion) {
        disposeObjectTree(gltf.scene);
        return;
      }
      const root = gltf.scene;
      root.scale.setScalar(0.36);
      surfaces?.enhance?.(root, 'creature');
      const clips = gltf.animations || [];
      const mixer = clips.length ? new THREE.AnimationMixer(root) : null;

      if (companionActor) {
        scene.remove(companionActor.root);
        disposeObjectTree(companionActor.root, companionActor.mixer);
      }
      scene.add(root);
      companionActor = { root, mixer, clips, action: null, currentClip: null, procedural: false };
      playBestClip(companionActor, ['Fly', 'Idle', 'Walk']);
    } catch {
      // Keep procedural wisp fallback cleanly
    }
  }

  function update(state, catalog, playerPos, playerRotY, dt, elapsedSec, reducedMotion = false) {
    if (!state || !catalog) return;

    // 1. Mount sync
    if (state.mounted && state.selectedMountId) {
      const mount = catalog.byId.mounts.get(state.selectedMountId);
      if (mount && activeMountId !== mount.id) {
        ensureMountLoaded(mount);
      }
      if (mountActor) {
        const hoverBob = reducedMotion ? 0 : Math.sin(elapsedSec * (state.flying ? 3.2 : 1.8)) * (state.flying ? 0.14 : 0.04);
        mountActor.root.position.set(
          playerPos.x,
          playerPos.y - (state.flying ? 0.52 : 0.42) + hoverBob,
          playerPos.z
        );
        mountActor.root.rotation.y = playerRotY;

        if (mountActor.procedural && mountActor.root.userData.wings) {
          const { leftWingPivot, rightWingPivot } = mountActor.root.userData.wings;
          const flap = reducedMotion ? 0.08 : Math.sin(elapsedSec * (state.flying ? 6.5 : 2.2)) * (state.flying ? 0.52 : 0.12);
          leftWingPivot.rotation.z = flap;
          rightWingPivot.rotation.z = -flap;
        } else if (mountActor.mixer) {
          playBestClip(mountActor, state.flying ? ['Fly', 'Run', 'Idle'] : ['Walk', 'Idle', 'Fly']);
          mountActor.mixer.update(dt);
        }
      }
    } else if (mountActor || activeMountId) {
      clearMount();
    }

    // 2. Companion sync
    if (state.activeCompanionId) {
      const companion = catalog.byId.companions.get(state.activeCompanionId);
      if (companion && activeCompanionId !== companion.id) {
        ensureCompanionLoaded(companion);
      }
      if (companionActor && companion) {
        const angle = reducedMotion ? 0.85 : elapsedSec * companion.orbitSpeed;
        const bob = reducedMotion ? 0 : Math.sin(elapsedSec * 2.4) * 0.16;
        const cx = playerPos.x + Math.cos(angle) * companion.orbitRadius;
        const cz = playerPos.z + Math.sin(angle) * companion.orbitRadius;
        const cy = playerPos.y + companion.orbitHeight + bob;
        companionActor.root.position.set(cx, cy, cz);
        companionActor.root.rotation.y = -angle + Math.PI / 2;

        if (companionActor.procedural && companionActor.root.userData.wispRing && !reducedMotion) {
          companionActor.root.userData.wispRing.rotation.z += dt * 1.8;
        } else if (companionActor.mixer) {
          companionActor.mixer.update(dt);
        }
      }
    } else if (companionActor || activeCompanionId) {
      clearCompanion();
    }
  }

  return {
    applySkinPalette: applySkinPaletteToActor,
    update,
    dispose() {
      clearMount();
      clearCompanion();
    }
  };
}
