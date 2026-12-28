/**
 * NexoMMORPG Slice N6 — 3D In-World NPC Actors with Nameplates & Quest Markers.
 * Reuses shared geometries across NPCs and disposes all GPU resources cleanly.
 */

import * as THREE from 'three';
import { getNpcsForRegion, getNpcQuestStatus, kNpcRoles } from '../logic/world-npcs.mjs';

function createNameplateTexture(name, roleLabel, accentColor, questStatus) {
  const canvas = document.createElement('canvas');
  canvas.width = 384;
  canvas.height = 112;
  const ctx = canvas.getContext('2d');
  ctx.clearRect(0, 0, canvas.width, canvas.height);

  // Quest / Trade marker badge above nameplate
  const badge = questStatus === 'turnin'
    ? '?'
    : questStatus === 'available'
      ? '!'
      : questStatus === 'active'
        ? '...'
        : '';

  if (badge) {
    ctx.fillStyle = questStatus === 'turnin' ? '#f5cf6e' : questStatus === 'available' ? '#58f4ec' : '#a9bec4';
    ctx.beginPath();
    ctx.arc(192, 22, 18, 0, Math.PI * 2);
    ctx.fill();
    ctx.strokeStyle = '#0c1518';
    ctx.lineWidth = 3;
    ctx.stroke();
    ctx.fillStyle = '#091114';
    ctx.font = 'bold 24px system-ui, sans-serif';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillText(badge, 192, 23);
  }

  // Nameplate backing
  ctx.fillStyle = 'rgba(11, 20, 22, 0.84)';
  ctx.strokeStyle = accentColor || '#d4b67b';
  ctx.lineWidth = 2;
  ctx.beginPath();
  ctx.roundRect(18, 48, 348, 56, 8);
  ctx.fill();
  ctx.stroke();

  ctx.fillStyle = '#f2ede0';
  ctx.font = '600 22px Georgia, serif';
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  ctx.fillText(name, 192, 68);

  ctx.fillStyle = accentColor || '#b9d8d3';
  ctx.font = '600 13px system-ui, sans-serif';
  ctx.fillText(roleLabel.toUpperCase(), 192, 91);

  const texture = new THREE.CanvasTexture(canvas);
  texture.needsUpdate = true;
  return texture;
}

export function createNpcActors(scene, regionId, sampleHeight = () => 0, initialRpgState = null) {
  const npcs = getNpcsForRegion(regionId);
  const group = new THREE.Group();
  group.name = 'n6-npc-actors';
  scene.add(group);

  // Shared pooled geometries to keep WebGL2 memory low
  const sharedGeos = {
    cloak: new THREE.CylinderGeometry(0.28, 0.44, 1.05, 10),
    torso: new THREE.CapsuleGeometry(0.24, 0.42, 5, 10),
    head: new THREE.SphereGeometry(0.21, 12, 10),
    pauldron: new THREE.SphereGeometry(0.14, 8, 8),
    staff: new THREE.CylinderGeometry(0.025, 0.03, 1.7, 6),
    orb: new THREE.OctahedronGeometry(0.14, 0),
    ring: new THREE.TorusGeometry(0.72, 0.032, 6, 28)
  };

  const ownedMaterials = [];
  const ownedTextures = [];
  const entries = [];

  for (let i = 0; i < npcs.length; i++) {
    const npc = npcs[i];
    const root = new THREE.Group();
    const y = sampleHeight(npc.position.x, npc.position.z);
    root.position.set(npc.position.x, y, npc.position.z);

    const cloakMat = new THREE.MeshStandardMaterial({
      color: npc.cloakColor || '#264246',
      roughness: 0.72,
      metalness: 0.12
    });
    const accentMat = new THREE.MeshStandardMaterial({
      color: npc.accentColor || '#58f4ec',
      emissive: npc.accentColor || '#58f4ec',
      emissiveIntensity: 0.45,
      roughness: 0.35,
      metalness: 0.45
    });
    const skinMat = new THREE.MeshStandardMaterial({
      color: '#dfc3a7',
      roughness: 0.65,
      metalness: 0.05
    });
    const metalMat = new THREE.MeshStandardMaterial({
      color: '#8e9699',
      roughness: 0.35,
      metalness: 0.7
    });
    ownedMaterials.push(cloakMat, accentMat, skinMat, metalMat);

    const bodyGroup = new THREE.Group();
    const cloak = new THREE.Mesh(sharedGeos.cloak, cloakMat);
    cloak.position.y = 0.56;
    cloak.castShadow = true;
    bodyGroup.add(cloak);

    const torso = new THREE.Mesh(sharedGeos.torso, cloakMat);
    torso.position.y = 1.18;
    torso.castShadow = true;
    bodyGroup.add(torso);

    const head = new THREE.Mesh(sharedGeos.head, skinMat);
    head.position.y = 1.66;
    head.castShadow = true;
    bodyGroup.add(head);

    const leftPauldron = new THREE.Mesh(sharedGeos.pauldron, accentMat);
    leftPauldron.position.set(-0.3, 1.38, 0);
    bodyGroup.add(leftPauldron);

    const rightPauldron = new THREE.Mesh(sharedGeos.pauldron, accentMat);
    rightPauldron.position.set(0.3, 1.38, 0);
    bodyGroup.add(rightPauldron);

    const staff = new THREE.Mesh(sharedGeos.staff, metalMat);
    staff.position.set(0.46, 0.92, 0.14);
    bodyGroup.add(staff);

    const orb = new THREE.Mesh(sharedGeos.orb, accentMat);
    orb.position.set(0.46, 1.84, 0.14);
    bodyGroup.add(orb);

    root.add(bodyGroup);

    const ring = new THREE.Mesh(sharedGeos.ring, accentMat);
    ring.rotation.x = -Math.PI / 2;
    ring.position.y = 0.05;
    root.add(ring);

    const questStatus = getNpcQuestStatus(npc, initialRpgState);
    const labelTex = createNameplateTexture(
      npc.name,
      kNpcRoles[npc.role] || npc.role,
      npc.accentColor,
      questStatus
    );
    ownedTextures.push(labelTex);
    const spriteMat = new THREE.SpriteMaterial({
      map: labelTex,
      transparent: true,
      depthWrite: false
    });
    ownedMaterials.push(spriteMat);
    const sprite = new THREE.Sprite(spriteMat);
    sprite.position.set(0, 2.55, 0);
    sprite.scale.set(2.45, 0.72, 1);
    root.add(sprite);

    group.add(root);
    entries.push({
      npc,
      root,
      bodyGroup,
      orb,
      ring,
      sprite,
      spriteMat,
      questStatus,
      phase: i * 1.35
    });
  }

  function syncQuestMarkers(rpgState) {
    for (const entry of entries) {
      const nextStatus = getNpcQuestStatus(entry.npc, rpgState);
      if (nextStatus === entry.questStatus) continue;
      entry.questStatus = nextStatus;
      const oldMap = entry.spriteMat.map;
      const nextTex = createNameplateTexture(
        entry.npc.name,
        kNpcRoles[entry.npc.role] || entry.npc.role,
        entry.npc.accentColor,
        nextStatus
      );
      entry.spriteMat.map = nextTex;
      entry.spriteMat.needsUpdate = true;
      ownedTextures.push(nextTex);
      if (oldMap) oldMap.dispose();
    }
  }

  function update(dt, elapsed, playerPos, reducedMotion = false) {
    for (const entry of entries) {
      if (!reducedMotion) {
        entry.bodyGroup.position.y = Math.sin(elapsed * 2.0 + entry.phase) * 0.04;
        entry.orb.rotation.y += dt * 1.4;
        entry.ring.rotation.z += dt * 0.45;
      } else {
        entry.bodyGroup.position.y = 0;
      }
      if (playerPos) {
        const dx = playerPos.x - entry.root.position.x;
        const dz = playerPos.z - entry.root.position.z;
        const dist = Math.hypot(dx, dz);
        if (dist < 6.5 && dist > 0.01) {
          const targetYaw = Math.atan2(dx, dz);
          entry.bodyGroup.rotation.y = targetYaw;
        }
      }
    }
  }

  function dispose() {
    scene.remove(group);
    for (const geo of Object.values(sharedGeos)) geo.dispose();
    for (const mat of ownedMaterials) mat.dispose();
    for (const tex of ownedTextures) tex.dispose();
    entries.length = 0;
  }

  return {
    count: npcs.length,
    syncQuestMarkers,
    update,
    dispose
  };
}
