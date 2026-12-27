/**
 * NexoMMORPG Slice N1 — Three.js Dynamic Atmosphere & World Landmarks Sync.
 * Drives directional sun, hemisphere light, fog, sky/background, stars, weather
 * particles, and 3D Portal Gates & Wayshrines smoothly without breaking existing presets.
 */

import * as THREE from 'three';

function hexToThreeColor(hex) {
  return new THREE.Color(hex);
}

export function createAtmosphereSync(scene, renderer, { regionColor = '#58f4ec' } = {}) {
  let sunLight = null;
  let hemiLight = null;
  scene.traverse(obj => {
    if (!sunLight && obj.isDirectionalLight) sunLight = obj;
    if (!hemiLight && obj.isHemisphereLight) hemiLight = obj;
  });

  // Lightweight starfield dome (visible at dusk/night/aurora).
  const starCount = 260;
  const starPositions = new Float32Array(starCount * 3);
  for (let i = 0; i < starCount; i++) {
    const theta = ((i * 137.508) % 360) * (Math.PI / 180);
    const phi = Math.acos(0.18 + ((i * 0.6180339887) % 1) * 0.82);
    const r = 165;
    starPositions[i * 3] = r * Math.sin(phi) * Math.cos(theta);
    starPositions[i * 3 + 1] = r * Math.cos(phi);
    starPositions[i * 3 + 2] = r * Math.sin(phi) * Math.sin(theta);
  }
  const starGeo = new THREE.BufferGeometry();
  starGeo.setAttribute('position', new THREE.BufferAttribute(starPositions, 3));
  const starMat = new THREE.PointsMaterial({
    color: 0xdceeff,
    size: 1.15,
    transparent: true,
    opacity: 0,
    depthWrite: false,
    fog: false
  });
  const starField = new THREE.Points(starGeo, starMat);
  starField.renderOrder = -1;
  scene.add(starField);

  // Lightweight weather particle field (rain / storm / mist / aurora).
  const weatherCount = 180;
  const weatherPositions = new Float32Array(weatherCount * 3);
  for (let i = 0; i < weatherCount; i++) {
    weatherPositions[i * 3] = (((i * 29.3) % 1) - 0.5) * 44;
    weatherPositions[i * 3 + 1] = ((i * 17.7) % 1) * 18 + 0.5;
    weatherPositions[i * 3 + 2] = (((i * 43.1) % 1) - 0.5) * 44;
  }
  const weatherGeo = new THREE.BufferGeometry();
  weatherGeo.setAttribute('position', new THREE.BufferAttribute(weatherPositions, 3));
  const weatherMat = new THREE.PointsMaterial({
    color: 0xbfd4e0,
    size: 0.2,
    transparent: true,
    opacity: 0,
    depthWrite: false
  });
  const weatherPoints = new THREE.Points(weatherGeo, weatherMat);
  scene.add(weatherPoints);

  const tintColor = hexToThreeColor(regionColor);
  const scratchColor = new THREE.Color();
  const scratchBg = new THREE.Color();
  let lastHint = 'none';
  let reducedMotion = false;

  function applyLighting(lighting) {
    if (!lighting) return;
    const elevRad = THREE.MathUtils.degToRad(Math.max(-18, lighting.sunElevation));
    const azimRad = THREE.MathUtils.degToRad(lighting.sunAzimuth);
    const radius = 58;
    if (sunLight) {
      sunLight.position.set(
        Math.cos(elevRad) * Math.sin(azimRad) * radius,
        Math.max(4, Math.sin(elevRad) * radius + 10),
        Math.cos(elevRad) * Math.cos(azimRad) * radius
      );
      sunLight.color.set(lighting.sunColorHex);
      sunLight.intensity = lighting.sunIntensity;
    }
    if (hemiLight) {
      hemiLight.color.set(lighting.skyTopHex);
      hemiLight.groundColor.set(lighting.ambientColorHex);
      hemiLight.intensity = lighting.ambientIntensity;
    }

    scratchBg.set(lighting.skyBottomHex).lerp(tintColor, 0.08);
    if (!scene.background || !scene.background.isColor) {
      scene.background = scratchBg.clone();
    } else {
      scene.background.copy(scratchBg);
    }

    scratchColor.set(lighting.fogColorHex).lerp(tintColor, 0.06);
    if (scene.fog) {
      scene.fog.color.copy(scratchColor);
      if (scene.fog.isFogExp2) {
        scene.fog.density = lighting.fogDensity;
      } else if (scene.fog.isFog) {
        const densityRatio = Math.max(0.4, lighting.fogDensity / 0.01);
        scene.fog.near = Math.max(8, 26 / densityRatio);
        scene.fog.far = Math.max(55, 220 / densityRatio);
      }
    }

    if (renderer && Number.isFinite(lighting.exposure)) {
      renderer.toneMappingExposure = lighting.exposure;
    }

    starMat.opacity = lighting.starOpacity;
    starField.visible = lighting.starOpacity > 0.01;

    lastHint = lighting.particleHint || 'none';
    if (lastHint === 'none') {
      weatherPoints.visible = false;
      weatherMat.opacity = 0;
    } else {
      weatherPoints.visible = true;
      if (lastHint === 'rain') {
        weatherMat.color.set(0xb9d4e6);
        weatherMat.size = 0.22;
        weatherMat.opacity = 0.55;
      } else if (lastHint === 'storm') {
        weatherMat.color.set(0x8aa8bf);
        weatherMat.size = 0.28;
        weatherMat.opacity = 0.72;
      } else if (lastHint === 'mist') {
        weatherMat.color.set(0xd7e6eb);
        weatherMat.size = 0.55;
        weatherMat.opacity = 0.28;
      } else if (lastHint === 'aurora') {
        weatherMat.color.set(0x63f5d4);
        weatherMat.size = 0.42;
        weatherMat.opacity = 0.58;
      }
    }
  }

  function update(dt, elapsedTime, playerPos) {
    if (playerPos) {
      starField.position.set(playerPos.x, 0, playerPos.z);
    }
    if (!weatherPoints.visible || reducedMotion || !dt) return;
    const pos = weatherGeo.attributes.position;
    const fallSpeed = lastHint === 'storm' ? 14 : lastHint === 'rain' ? 9.5 : lastHint === 'mist' ? 0.4 : -0.7;
    const drift = lastHint === 'storm' ? 4.5 : lastHint === 'aurora' ? Math.sin(elapsedTime * 0.7) * 1.1 : 0.35;
    const centerX = playerPos ? playerPos.x : 0;
    const centerZ = playerPos ? playerPos.z : 0;
    for (let i = 0; i < weatherCount; i++) {
      let x = pos.getX(i) + drift * dt;
      let y = pos.getY(i) - fallSpeed * dt;
      let z = pos.getZ(i);
      if (y < 0.3) y = 18.5;
      if (y > 19.0) y = 0.8;
      if (x > centerX + 22) x -= 44;
      if (x < centerX - 22) x += 44;
      if (z > centerZ + 22) z -= 44;
      if (z < centerZ - 22) z += 44;
      pos.setXYZ(i, x, y, z);
    }
    pos.needsUpdate = true;
  }

  return {
    applyLighting,
    update,
    setReducedMotion(value) { reducedMotion = Boolean(value); },
    dispose() {
      scene.remove(starField);
      scene.remove(weatherPoints);
      starGeo.dispose();
      starMat.dispose();
      weatherGeo.dispose();
      weatherMat.dispose();
    }
  };
}

/**
 * Places glowing 3D Portal Rings and Wayshrine Obelisks for the active region.
 */
export function createWorldLandmarks(scene, region, sampleHeight = () => 0) {
  const group = new THREE.Group();
  group.name = 'nexo-n1-landmarks';
  const portalRings = [];
  const shrineCrystals = new Map();

  if (region && Array.isArray(region.portals)) {
    for (const portal of region.portals) {
      const holder = new THREE.Group();
      const y = sampleHeight(portal.x, portal.z);
      holder.position.set(portal.x, y, portal.z);
      holder.lookAt(0, y, 0);

      const color = new THREE.Color(portal.color || '#58f4ec');
      const arch = new THREE.Mesh(
        new THREE.TorusGeometry(1.55, 0.12, 10, 28),
        new THREE.MeshStandardMaterial({
          color: 0x1e2c3a,
          emissive: color,
          emissiveIntensity: 1.4,
          roughness: 0.35,
          metalness: 0.65
        })
      );
      arch.position.y = 1.9;
      holder.add(arch);

      const core = new THREE.Mesh(
        new THREE.CircleGeometry(1.38, 24),
        new THREE.MeshBasicMaterial({
          color,
          transparent: true,
          opacity: 0.28,
          side: THREE.DoubleSide,
          depthWrite: false
        })
      );
      core.position.y = 1.9;
      holder.add(core);

      group.add(holder);
      portalRings.push({ arch, core, baseY: 1.9 });
    }
  }

  if (region && Array.isArray(region.shrines)) {
    for (const shrine of region.shrines) {
      const holder = new THREE.Group();
      const y = sampleHeight(shrine.x, shrine.z);
      holder.position.set(shrine.x, y, shrine.z);

      const plinth = new THREE.Mesh(
        new THREE.CylinderGeometry(0.65, 0.85, 0.55, 6),
        new THREE.MeshStandardMaterial({ color: 0x35424f, roughness: 0.7, metalness: 0.2 })
      );
      plinth.position.y = 0.27;
      holder.add(plinth);

      const crystalMat = new THREE.MeshStandardMaterial({
        color: 0x8ea0ad,
        emissive: 0x3b4956,
        emissiveIntensity: 0.6,
        roughness: 0.25,
        metalness: 0.5
      });
      const crystal = new THREE.Mesh(new THREE.OctahedronGeometry(0.45, 0), crystalMat);
      crystal.position.y = 1.35;
      holder.add(crystal);

      group.add(holder);
      shrineCrystals.set(shrine.id, { crystal, crystalMat });
    }
  }

  scene.add(group);

  return {
    group,
    syncUnlockedShrines(unlockedIds) {
      const unlocked = new Set(unlockedIds || []);
      for (const [id, entry] of shrineCrystals) {
        if (unlocked.has(id)) {
          entry.crystalMat.color.set(0xf7d774);
          entry.crystalMat.emissive.set(0xd99b26);
          entry.crystalMat.emissiveIntensity = 1.35;
        } else {
          entry.crystalMat.color.set(0x8ea0ad);
          entry.crystalMat.emissive.set(0x3b4956);
          entry.crystalMat.emissiveIntensity = 0.55;
        }
      }
    },
    update(dt, elapsedTime, reducedMotion = false) {
      if (reducedMotion) return;
      for (let i = 0; i < portalRings.length; i++) {
        portalRings[i].core.rotation.z += dt * 0.45;
      }
      for (const { crystal } of shrineCrystals.values()) {
        crystal.rotation.y += dt * 0.8;
        crystal.position.y = 1.35 + Math.sin(elapsedTime * 2.1) * 0.1;
      }
    },
    dispose() {
      scene.remove(group);
    }
  };
}
