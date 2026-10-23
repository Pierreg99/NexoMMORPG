import * as THREE from 'three';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { SSAOPass } from 'three/addons/postprocessing/SSAOPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { ShaderPass } from 'three/addons/postprocessing/ShaderPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
import { FXAAShader } from 'three/addons/shaders/FXAAShader.js';
import { GRAPHICS_PROFILES, graphicsProfile, inspectGraphics } from './graphicsProfiles.mjs';

/** Linear HDR -> AO -> highlight bloom -> grade -> ACES/sRGB -> antialiasing. */
export function createRenderPipeline(renderer, scene, camera, { forceEffects = false } = {}) {
  const capabilities = inspectGraphics(renderer);
  let composer, ao, bloom, fxaa, quality = 'performance', width = 1, height = 1;
  const grade = {
    uniforms: { tDiffuse: { value: null }, vignette: { value: 0.12 } },
    vertexShader: 'varying vec2 vUv; void main(){vUv=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.0);}',
    fragmentShader: `uniform sampler2D tDiffuse; uniform float vignette; varying vec2 vUv;
      void main(){ vec4 c=texture2D(tDiffuse,vUv); float l=dot(c.rgb,vec3(.2126,.7152,.0722));
        c.rgb=mix(vec3(l),c.rgb,.96); vec2 p=vUv*(1.0-vUv.yx);
        c.rgb*=mix(1.0,smoothstep(0.0,.20,p.x*p.y*16.0),vignette); gl_FragColor=c; }`
  };
  function release() {
    if (!composer) return;
    // r169 SSAOPass.dispose omits its noise texture and SSAO shader material.
    // Release those here while keeping the vendored upstream source unchanged.
    ao?.noiseTexture?.dispose(); ao?.ssaoMaterial?.dispose();
    for (const pass of composer.passes) pass.dispose?.();
    composer.dispose(); composer = ao = bloom = fxaa = null;
  }
  function resize(w, h) {
    width = Math.max(1, w); height = Math.max(1, h);
    if (!composer) return;
    composer.setPixelRatio(renderer.getPixelRatio());
    composer.setSize(width, height);
    fxaa.material.uniforms.resolution.value.set(1 / (width * renderer.getPixelRatio()), 1 / (height * renderer.getPixelRatio()));
  }
  return {
    setQuality(value) {
      quality = graphicsProfile(value);
      const profile = GRAPHICS_PROFILES[quality];
      if (quality === 'performance' || !capabilities.hdr || (capabilities.software && !forceEffects)) { release(); return; }
      // Balanced never keeps cinematic normal/depth targets allocated on mobile.
      if (composer && Boolean(ao) !== profile.ao) release();
      if (!composer) {
        const target = new THREE.WebGLRenderTarget(1, 1, { type: THREE.HalfFloatType });
        composer = new EffectComposer(renderer, target);
        composer.addPass(new RenderPass(scene, camera));
        if (profile.ao) {
          ao = new SSAOPass(scene, camera, 1, 1);
          ao.kernelRadius = 0.75; ao.minDistance = 0.001; ao.maxDistance = 0.07;
          composer.addPass(ao);
        }
        bloom = new UnrealBloomPass(new THREE.Vector2(1, 1), 0.17, 0.45, 1.1);
        composer.addPass(bloom);
        composer.addPass(new ShaderPass(grade));
        composer.addPass(new OutputPass());
        fxaa = new ShaderPass(FXAAShader); composer.addPass(fxaa);
      }
      if (ao) ao.enabled = profile.ao; bloom.enabled = profile.bloom;
      resize(width, height);
    },
    resize,
    render(dt) { if (composer) composer.render(dt); else renderer.render(scene, camera); },
    diagnostics: () => ({ postProcessing: Boolean(composer), ambientOcclusion: Boolean(ao?.enabled), bloom: Boolean(bloom?.enabled), hdr: capabilities.hdr }),
    dispose: release
  };
}
