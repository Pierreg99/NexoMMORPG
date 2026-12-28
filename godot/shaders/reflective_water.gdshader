shader_type spatial;
render_mode blend_mix, cull_disabled, diffuse_burley, specular_schlick_ggx;

#define COASTAL_DEPTH
#define WATER_REFLECTION
#include "water_surface.gdshaderinc"
