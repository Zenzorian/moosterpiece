shader_type spatial;
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
// Buildings, things, the lawn and the garden: nothing to cut out. What has leaf cards takes hedge.tres.
const int plant=0;
#include "meadow.gdshaderinc"
