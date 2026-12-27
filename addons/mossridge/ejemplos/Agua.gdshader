shader_type spatial;
render_mode unshaded, world_vertex_coords, cull_disabled;
#include "res://addons/mossridge/agua.gdshaderinc"
varying vec2 punto;
void vertex(){ punto = VERTEX.xz; }
void fragment(){ ALBEDO = pintar_agua(punto, 1.15, TIME*corriente); }
