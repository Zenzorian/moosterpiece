shader_type spatial;
// Depth alone of the melting end (render_priority 1): of all its layers skin_melt.gdshader then blends only the nearest.
render_mode cull_disabled, depth_draw_always, ambient_light_disabled, specular_disabled;
#define MELT
#define DEPTH
#include "skin.gdshaderinc"
