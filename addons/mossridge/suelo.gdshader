shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
#include "res://addons/mossridge/agua.gdshaderinc"
uniform sampler2D capas : filter_linear, repeat_disable;
uniform sampler2D pintura : source_color, filter_linear, repeat_disable;
uniform vec4 pincel=vec4(0.);
uniform vec3 prado : source_color=vec3(.62,.69,.42);
uniform vec3 camino : source_color=vec3(.81,.67,.48);
uniform vec3 roca : source_color=vec3(.54,.53,.51);
varying vec3 normal_local;
varying vec2 p;
void vertex(){
	p=VERTEX.xz;
	normal_local=NORMAL;
}
void fragment(){
	vec4 mapa=texture(capas,UV);
	float grano=tinta(p*3.7);
	float mancha=tinta(p*.54)*.52+tinta(p*.15)*.29+grano*.19;
	float luz=dot(normalize(normal_local),normalize(vec3(-.45,1.,.33)));
	float suelo=mapa.r*2.;
	vec3 base=mix(prado,camino,smoothstep(.15,.85,suelo));
	base=mix(base,roca,max(smoothstep(1.14,1.8,suelo),1.-smoothstep(.55,.79,normal_local.y)));
	base*= (.68+.52*mancha)*(.52+.53*luz);
	float d=(mapa.b-.46)*3.2+.15*(grano-.5);
	base=mix(base,camino*(.6+.6*mancha),smoothstep(-.55,-.08,d));
	if(d>-.025){
		base=mix(base,pintar_agua(p,d,TIME*corriente),smoothstep(-.025,.022,d));
	}
	vec4 tono=texture(pintura,UV);
	base=mix(base,tono.rgb*(.68+.52*mancha)*(.52+.53*luz),tono.a);
	if(pincel.z>0.){
		float radio=length(p-pincel.xy);
		float ancho=max(fwidth(radio)*1.4,.025);
		float anillo=min(abs(radio-pincel.z),abs(radio-pincel.w));
		base=mix(base,vec3(1.,.83,.38),1.-smoothstep(ancho*.35,ancho,anillo));
	}
	ALBEDO=base;
}
