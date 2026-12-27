shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, shadows_disabled;
uniform float viento : hint_range(0., 2.) = 1.0;
uniform float ritmo : hint_range(0., 3.) = 1.0;
uniform vec3 raiz : source_color = vec3(.35,.46,.25);
uniform vec3 punta : source_color = vec3(.81,.82,.45);
varying float tono;
void vertex(){
	vec3 p = MODEL_MATRIX[3].xyz;
	float t = TIME*ritmo;
	float ola = sin(dot(p.xz,vec2(1.32,.78))-t*2.1);
	float brisa = sin(p.z*2.7+p.x*3.1-t*3.4);
	float h = UV.y;
	vec3 pos = VERTEX;
	pos.xz += vec2(1.,.32)*h*viento*(.075+.13*ola+.035*brisa)*length(MODEL_MATRIX[1].xyz);
	pos.y -= h*.034*ola*ola*viento*length(MODEL_MATRIX[1].xyz);
	VERTEX=pos;
	tono=.08*ola+.12*sin(p.z*1.3+p.x*.78)+.15*(INSTANCE_CUSTOM.x-.5)+UV.x*.08;
}
void fragment(){
	ALBEDO=mix(raiz,punta,clamp(.13+UV.y*.72+tono,0.,1.));
}


