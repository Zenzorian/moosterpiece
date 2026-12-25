shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
// The lawn of the yard: triangles, nothing to cut out.
#define MODE 2.
#define LAWN
const int plant=0;
#include "meadow.gdshaderinc"
