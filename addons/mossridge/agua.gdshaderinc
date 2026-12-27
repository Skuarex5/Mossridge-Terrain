uniform vec3 cauce : source_color = vec3(.16,.38,.46);
uniform vec3 orilla : source_color = vec3(.39,.69,.64);
uniform vec3 espuma : source_color = vec3(.92,.95,.83);
uniform float corriente : hint_range(0.,3.) = .75;
uniform vec2 direccion = vec2(.12,1.);
float azar(vec2 a){
	vec3 v=fract(a.xyx*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float tinta(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(azar(i),azar(i+vec2(1,0)),f.x),mix(azar(i+vec2(0,1)),azar(i+1.),f.x),f.y);
}
// El borde vale cero en la costa y aumenta hacia el centro.
vec3 pintar_agua(vec2 p,float borde,float t){
	vec2 q=p-direccion*t*.38;
	float veta=tinta(q*vec2(.77,1.5));
	vec2 r=q+vec2(.18*sin(q.y*2.1+t),.10*sin(q.x*3.2+t*.7)+.15*veta);
	float fondo=tinta(p*.56+.17*veta);
	float ondas=tinta(r*vec2(1.6,5.8));
	float luces=tinta(r*vec2(2.8,9.4)+vec2(.17*t,.5*ondas));
	float profundidad=smoothstep(0.,1.55,borde+.48*fondo-.2);
	vec3 agua=mix(orilla,cauce,profundidad);
	agua*=.82+.31*fondo+.14*veta;
	agua=mix(agua,orilla,.26*smoothstep(.47,.6,ondas));
	float brillo=smoothstep(.73,.82,luces)*smoothstep(.49,.78,ondas);
	float costa=1.-smoothstep(.012,.058,borde);
	float trazo=1.-smoothstep(.012,.042,abs(borde-.13-.12*veta-.05*ondas));
	float reflejo=smoothstep(.79,.85,ondas)*(.25+.35*veta);
	return mix(agua,espuma,max(.72*costa,max(trazo*.56*smoothstep(.3,.7,veta),max(brillo*.82,reflejo))));
}
