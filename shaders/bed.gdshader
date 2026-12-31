shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
// The three beds that are watered: brush.tres with flowers that open.
const int plant=0;
#define BLOOM
#include "meadow.gdshaderinc"
