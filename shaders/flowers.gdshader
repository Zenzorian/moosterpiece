shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
// Flat cards of the far flowers.
#define LEAVES
#define MODE 8.
const int plant=2;
#include "meadow.gdshaderinc"
