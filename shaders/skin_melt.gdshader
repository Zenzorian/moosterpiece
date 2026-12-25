shader_type spatial;
// The melting end of a hand or a boot, blended over the air of the valley (render_priority 2).
render_mode cull_disabled, depth_draw_never, ambient_light_disabled, specular_disabled;
#define MELT
#include "skin.gdshaderinc"
