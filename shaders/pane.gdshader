shader_type spatial;
render_mode cull_back, ambient_light_disabled, specular_disabled;
// The panes of the house: painted from afar, clear from close by and from the rooms.
#define PANE
const int plant=0;
#include "meadow.gdshaderinc"
