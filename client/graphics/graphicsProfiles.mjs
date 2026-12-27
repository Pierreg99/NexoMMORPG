// Budgets are shared by the world, model viewer and post-processing pipeline.
export const GRAPHICS_PROFILES = Object.freeze({
  hyperreal: Object.freeze({
    pixelRatio: 2,
    shadows: true,
    shadowSize: 4096,
    grass: 32000,
    trees: 240,
    ao: true,
    bloom: true,
    detail: 1.25,
    particles: 1100,
    maxAnisotropy: 16,
    iblResolution: 512,
    waterDetail: 3,
    cloudLayers: 3
  }),
  cinematic: Object.freeze({ pixelRatio: 1.75, shadows: true, shadowSize: 2048, grass: 22000, trees: 190, ao: true, bloom: true, detail: 1, particles: 700 }),
  balanced: Object.freeze({ pixelRatio: 1.25, shadows: true, shadowSize: 1024, grass: 9000, trees: 110, ao: false, bloom: true, detail: 0.65, particles: 300 }),
  performance: Object.freeze({ pixelRatio: 1, shadows: false, shadowSize: 512, grass: 1800, trees: 55, ao: false, bloom: false, detail: 0, particles: 0 })
});

export function graphicsProfile(value) {
  return Object.hasOwn(GRAPHICS_PROFILES, value) ? value : 'balanced';
}

export function inspectGraphics(renderer) {
  const gl = renderer.getContext(), debug = gl.getExtension('WEBGL_debug_renderer_info');
  const name = debug ? gl.getParameter(debug.UNMASKED_RENDERER_WEBGL) : '';
  return { software: /swiftshader|llvmpipe|software/i.test(name), hdr: Boolean(gl.getExtension('EXT_color_buffer_float')) };
}
