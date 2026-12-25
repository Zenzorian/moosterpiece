shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
// Standing grass and flowers of the meadow: triangles, nothing to cut out.
#define MODE 2.
const int plant=2;
#include "meadow.gdshaderinc"
