shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#define LEAVES
// 1 orchard and forest, 2 meadow instances, 3 courtyard tree (split into several meshes).
// 4 the ground, painted by land.gdshaderinc.
uniform int plant=0;
#include "meadow.gdshaderinc"
