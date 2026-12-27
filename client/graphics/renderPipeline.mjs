import * as THREE from 'three';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { SSAOPass } from 'three/addons/postprocessing/SSAOPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { ShaderPass } from 'three/addons/postprocessing/ShaderPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
import { FXAAShader } from 'three/addons/shaders/FXAAShader.js';
import { GRAPHICS_PROFILES, graphicsProfile, inspectGraphics } from './graphicsProfiles.mjs';
import { COLOR_GRADE_PRESETS, resolveColorGradePreset, resolveHyperrealTier } from '../logic/hyperrealism.mjs';

/** Linear HDR -> AO -> highlight bloom -> filmic grade -> ACES/sRGB -> antialiasing. */
export function createRenderPipeline(renderer, scene, camera, { forceEffects = false } = {}) {
  const capabilities = inspectGraphics(renderer);
  let composer, ao, bloom, gradePass, fxaa, quality = 'performance', width = 1, height = 1, timeAcc = 0;
  const grade = {
    uniforms: {
      tDiffuse: { value: null },
      vignette: { value: 0.12 },
      filmGrain: { value: 0.0 },
      saturation: { value: 0.96 },
      contrast: { value: 1.0 },
      temperature: { value: 0.0 },
      tint: { value: 0.0 },
      lift: { value: new THREE.Vector3(0, 0, 0) },
      gamma: { value: new THREE.Vector3(1, 1, 1) },
      gain: { value: new THREE.Vector3(1, 1, 1) },
      uTime: { value: 0 }
    },
    vertexShader: 'varying vec2 vUv; void main(){vUv=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.0);}',
    fragmentShader: `
      uniform sampler2D tDiffuse;
      uniform float vignette;
      uniform float filmGrain;
      uniform float saturation;
      uniform float contrast;
      uniform float temperature;
      uniform float tint;
      uniform vec3 lift;
      uniform vec3 gamma;
      uniform vec3 gain;
      uniform float uTime;
      varying vec2 vUv;
      float hash12(vec2 p) {
        vec3 p3 = fract(vec3(p.xyx) * 0.1031);
        p3 += dot(p3, p3.yzx + 33.33);
        return fract((p3.x + p3.y) * p3.z);
      }
      void main() {
        vec4 c = texture2D(tDiffuse, vUv);
        vec3 rgb = max(c.rgb, vec3(0.0));
        // Subtle color temperature & tint shift
        rgb.r *= 1.0 + temperature * 0.14;
        rgb.b *= 1.0 - temperature * 0.14;
        rgb.g *= 1.0 + tint * 0.08;
        // Lift / Gamma / Gain filmic balance
        rgb = max(rgb + lift, vec3(0.0));
        rgb = pow(max(rgb, vec3(1e-5)), 1.0 / max(gamma, vec3(0.2)));
        rgb *= gain;
        // Contrast around mid-grey
        rgb = max((rgb - 0.18) * contrast + 0.18, vec3(0.0));
        // Saturation
        float l = dot(rgb, vec3(0.2126, 0.7152, 0.0722));
        rgb = max(mix(vec3(l), rgb, saturation), vec3(0.0));
        // Optical vignette
        vec2 p = vUv * (1.0 - vUv.yx);
        rgb *= mix(1.0, smoothstep(0.0, 0.22, p.x * p.y * 16.0), vignette);
        // Subtle organic film grain
        if (filmGrain > 0.0001) {
          float n = (hash12(vUv * 512.0 + fract(uTime * 17.3)) - 0.5) * 2.0;
          rgb = max(rgb + n * filmGrain * (0.35 + 0.65 * clamp(l, 0.0, 1.0)), vec3(0.0));
        }
        gl_FragColor = vec4(rgb, c.a);
      }
    `
  };

  let activeGradeId = 'auralis_filmic';

  function release() {
    if (!composer) return;
    // r169 SSAOPass.dispose omits its noise texture and SSAO shader material.
    // Release those here while keeping the vendored upstream source unchanged.
    ao?.noiseTexture?.dispose(); ao?.ssaoMaterial?.dispose();
    for (const pass of composer.passes) pass.dispose?.();
    composer.dispose(); composer = ao = bloom = gradePass = fxaa = null;
  }

  function resize(w, h) {
    width = Math.max(1, w); height = Math.max(1, h);
    if (!composer) return;
    composer.setPixelRatio(renderer.getPixelRatio());
    composer.setSize(width, height);
    fxaa.material.uniforms.resolution.value.set(1 / (width * renderer.getPixelRatio()), 1 / (height * renderer.getPixelRatio()));
  }

  function applyHyperrealSettings(settings = {}) {
    const tier = resolveHyperrealTier(settings.quality || quality);
    const preset = resolveColorGradePreset(settings.colorGrade || activeGradeId);
    activeGradeId = preset.id;
    const u = gradePass ? gradePass.uniforms : grade.uniforms;
    u.vignette.value = Number.isFinite(settings.vignetteStrength) ? settings.vignetteStrength : Math.max(tier.vignetteStrength, preset.vignette * (tier.id === 'performance' ? 0 : 1));
    u.filmGrain.value = tier.id === 'performance' ? 0 : (Number.isFinite(settings.filmGrain) ? settings.filmGrain : preset.filmGrain * (tier.id === 'hyperreal' ? 1.0 : 0.6));
    u.saturation.value = preset.saturation;
    u.contrast.value = preset.contrast;
    u.temperature.value = preset.temperature;
    u.tint.value = preset.tint;
    u.lift.value.set(preset.lift[0], preset.lift[1], preset.lift[2]);
    u.gamma.value.set(preset.gamma[0], preset.gamma[1], preset.gamma[2]);
    u.gain.value.set(preset.gain[0], preset.gain[1], preset.gain[2]);
    if (bloom) {
      const strength = Number.isFinite(settings.bloomStrength) ? settings.bloomStrength : tier.bloomStrength;
      bloom.strength = strength;
      bloom.threshold = Number.isFinite(settings.bloomThreshold) ? settings.bloomThreshold : tier.bloomThreshold;
      bloom.enabled = GRAPHICS_PROFILES[quality].bloom && strength > 0.001;
    }
  }

  return {
    setQuality(value) {
      quality = graphicsProfile(value);
      const profile = GRAPHICS_PROFILES[quality];
      const tier = resolveHyperrealTier(quality);
      if (quality === 'performance' || !capabilities.hdr || (capabilities.software && !forceEffects)) { release(); return; }
      // Balanced never keeps cinematic/hyperreal normal/depth targets allocated on mobile.
      if (composer && Boolean(ao) !== profile.ao) release();
      if (!composer) {
        const target = new THREE.WebGLRenderTarget(1, 1, { type: THREE.HalfFloatType });
        composer = new EffectComposer(renderer, target);
        composer.addPass(new RenderPass(scene, camera));
        if (profile.ao) {
          ao = new SSAOPass(scene, camera, 1, 1);
          ao.kernelRadius = quality === 'hyperreal' ? 0.95 : 0.75;
          ao.minDistance = 0.0008;
          ao.maxDistance = quality === 'hyperreal' ? 0.09 : 0.07;
          composer.addPass(ao);
        }
        bloom = new UnrealBloomPass(new THREE.Vector2(1, 1), tier.bloomStrength, 0.48, tier.bloomThreshold);
        composer.addPass(bloom);
        gradePass = new ShaderPass(grade);
        composer.addPass(gradePass);
        composer.addPass(new OutputPass());
        fxaa = new ShaderPass(FXAAShader); composer.addPass(fxaa);
      }
      if (ao) {
        ao.enabled = profile.ao;
        ao.kernelRadius = quality === 'hyperreal' ? 0.95 : 0.75;
      }
      bloom.enabled = profile.bloom;
      bloom.strength = tier.bloomStrength;
      bloom.threshold = tier.bloomThreshold;
      applyHyperrealSettings({ quality, colorGrade: activeGradeId });
      resize(width, height);
    },
    applyHyperrealSettings,
    resize,
    render(dt) {
      timeAcc += Number.isFinite(dt) ? dt : 0.016;
      if (gradePass) gradePass.uniforms.uTime.value = timeAcc;
      if (composer) composer.render(dt); else renderer.render(scene, camera);
    },
    diagnostics: () => ({
      postProcessing: Boolean(composer),
      ambientOcclusion: Boolean(ao?.enabled),
      bloom: Boolean(bloom?.enabled),
      hdr: capabilities.hdr,
      quality,
      colorGrade: activeGradeId
    }),
    dispose: release
  };
}
