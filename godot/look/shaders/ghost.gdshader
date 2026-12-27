shader_type spatial;
render_mode depth_prepass_alpha;
// Whatever soft.gdshader draws, see-through: for a ghost. (GeometryInstance3D.transparency does nothing in the Basic renderer.)
#define SEE_THROUGH
uniform float there : hint_range(0.0, 1.0) = 0.45;
#include "res://look/shaders/soft.gdshaderinc"
