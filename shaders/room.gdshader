shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
// The walls of the house and all that stands in it. Outside of its rooms this is paint.gdshader.
const int plant=0;
#define ROOM
#include "meadow.gdshaderinc"
