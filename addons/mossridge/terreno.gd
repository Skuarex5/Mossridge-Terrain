@tool
extends Node3D

const LADO := 256
const N := LADO + 1
const MITAD := LADO / 2
const BLOQUE := 32
const MAPA := LADO * 2 + 1
const PLANTAS = preload("plantas.gd")
const SUELO = preload("suelo.gdshader")
const HIERBA = preload("pasto.gdshader")
const MODOS := ["Elevar", "Hundir", "Suavizar", "Aplanar", "Prado", "Tierra", "Roca", "Pasto", "Agua", "Vegetación"]
@export_storage var biblioteca: Array[Dictionary] = []
var modelos := preload("modelos.gd").new()
signal biblioteca_actualizada

func restaurar_biblioteca(estado: Array[Dictionary]) -> void:
	modelos.restaurar(self,estado)
	biblioteca_actualizada.emit()

@export_storage var datos := PackedByteArray()
@export_storage var ejemplo := false
@export_range(0.,3.,.05) var corriente := .75:
	set(v):
		corriente = v
		if suelo: suelo.set_shader_parameter("corriente",v)
@export var direccion := Vector2(.12,1.):
	set(v):
		direccion = v
		if suelo: suelo.set_shader_parameter("direccion",v)
@export_color_no_alpha var agua_profunda := Color("#296175"):
	set(v):
		agua_profunda = v
		if suelo: suelo.set_shader_parameter("cauce",v)
@export_color_no_alpha var agua_clara := Color("#63b0a3"):
	set(v):
		agua_clara = v
		if suelo: suelo.set_shader_parameter("orilla",v)
@export_range(0.,2.,.05) var viento := 1.:
	set(v):
		viento = v
		if hierba: hierba.set_shader_parameter("viento",v)

var suelo := ShaderMaterial.new()
var hierba := ShaderMaterial.new()
var alturas := PackedFloat32Array()
var capas: Image
var tinta: Image
var textura_tinta: ImageTexture
var actualizar_tinta := false
var textura: ImageTexture
var sectores := {}
var colision := HeightMapShape3D.new()
var mata: ArrayMesh
var arbol: ArrayMesh
var indices := PackedInt32Array()
var niveles := {}
var pendientes := {}
var pintar := false
var relieve := false

func _ready() -> void:
	if capas: return
	suelo.shader = SUELO
	hierba.shader = HIERBA
	suelo.set_shader_parameter("corriente",corriente)
	suelo.set_shader_parameter("direccion",direccion)
	suelo.set_shader_parameter("cauce",agua_profunda)
	suelo.set_shader_parameter("orilla",agua_clara)
	hierba.set_shader_parameter("viento",viento)
	mata = PLANTAS.mata()
	mata.surface_set_material(0,hierba)
	arbol = PLANTAS.arbol()
	indices = _indices(1)
	niveles = {.065:_indices(4), .18:_indices(8)}
	var cuerpo := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	colision.map_width = N
	colision.map_depth = N
	forma.shape = colision
	cuerpo.add_child(forma)
	add_child(cuerpo,false,Node.INTERNAL_MODE_BACK)
	restaurar(datos)

func guardar() -> PackedByteArray:
	var bruto := alturas.to_byte_array()
	bruto.append_array(capas.get_data())
	bruto.append_array(tinta.get_data())
	datos = "KHT2".to_ascii_buffer()
	datos.append_array(bruto.compress(FileAccess.COMPRESSION_ZSTD))
	return datos

func restaurar(estado: PackedByteArray) -> void:
	datos = estado
	tinta = Image.create(MAPA,MAPA,false,Image.FORMAT_RGBA8)
	tinta.fill(Color(0,0,0,0))
	actualizar_tinta = true
	if estado.is_empty():
		alturas.resize(N*N)
		alturas.fill(0.)
		capas = Image.create(MAPA,MAPA,false,Image.FORMAT_RGBA8)
		capas.fill(Color(0,0,0,0))
		if ejemplo: _muestra()
	else:
		var corte := N*N*4
		var con_tinta := estado.slice(0,4)=="KHT2".to_ascii_buffer()
		var fin := corte+MAPA*MAPA*4
		var total := fin+MAPA*MAPA*4 if con_tinta else fin
		var bruto := (estado.slice(4) if con_tinta else estado).decompress(total,FileAccess.COMPRESSION_ZSTD)
		if bruto.size()!=total:
			push_error("Datos de terreno incompletos")
			return
		alturas = bruto.slice(0,corte).to_float32_array()
		capas = Image.create_from_data(MAPA,MAPA,false,Image.FORMAT_RGBA8,bruto.slice(corte,fin))
		if con_tinta: tinta = Image.create_from_data(MAPA,MAPA,false,Image.FORMAT_RGBA8,bruto.slice(fin))
	_todo()

func _todo() -> void:
	for z in range(0,LADO,BLOQUE):
		for x in range(0,LADO,BLOQUE):
			pendientes[Vector2i(x,z)] = true
	pintar = true
	relieve = true
	actualizar()

func generar(semilla: int, amplitud: float) -> void:
	var ruido := FastNoiseLite.new()
	ruido.seed = semilla
	ruido.frequency = .015
	ruido.fractal_octaves = 4
	for z in N:
		for x in N:
			alturas[z*N+x] = amplitud*ruido.get_noise_2d(x,z)
	_todo()

func _muestra() -> void:
	for z in N:
		for x in N:
			var u := float(x-MITAD)
			var v := float(z-MITAD)
			alturas[z*N+x] = smoothstep(7.,35.,absf(u))*(3.+2.*sin(u*.18+v*.13)+1.7*cos(v*.24))
	for j in range(MAPA):
		for i in range(2*MITAD-84,2*MITAD+84):
			var u := i*.5-MITAD
			var v := j*.5-MITAD
			var d := absf(u-2.8-1.75*sin(.23*v)-.52*sin(.61*v))
			var camino := absf(u+4.5+1.6*cos(v*.26))
			var verde := smoothstep(1.1,1.95,camino)*smoothstep(3.,3.45,d)
			var bosque := smoothstep(9.,16.,absf(u))*.68
			capas.set_pixel(i,j,Color(.5*(1.-smoothstep(.7,1.5,camino)),verde,1.-smoothstep(1.8,3.5,d),bosque))

func altura(p: Vector2) -> float:
	var u := clampf(p.x+MITAD,0,LADO-.0001)
	var v := clampf(p.y+MITAD,0,LADO-.0001)
	var i := int(v)*N+int(u)
	u -= floorf(u)
	v -= floorf(v)
	if u+v<=1.:
		return alturas[i]*(1.-u-v)+alturas[i+1]*u+alturas[i+N]*v
	return alturas[i+N+1]*(u+v-1.)+alturas[i+N]*(1.-u)+alturas[i+1]*(1.-v)

func mostrar(p: Vector2, radio: float, suavidad: float) -> void:
	suelo.set_shader_parameter("pincel",Vector4(p.x,p.y,radio,radio*(1.-suavidad)))

func aplicar(modo: int, centro: Vector2, radio: float, fuerza: float, suavidad: float, objetivo: float, borrar: bool, tono := Color.TRANSPARENT) -> void:
	var escala := 1 if modo<4 else 2
	var c := (centro+Vector2.ONE*MITAD)*escala
	var r := radio*escala
	var previo := alturas.duplicate() if modo==2 else PackedFloat32Array()
	for z in range(maxi(0,floori(c.y-r)),mini(LADO*escala,ceili(c.y+r))+1):
		for x in range(maxi(0,floori(c.x-r)),mini(LADO*escala,ceili(c.x+r))+1):
			var distancia := Vector2(x,z).distance_to(c)/r
			if distancia>=1.: continue
			var peso := fuerza*(1.-smoothstep(1.-maxf(.001,suavidad),1.,distancia))
			if modo<4:
				var i := z*N+x
				match modo:
					0,1: alturas[i] = clampf(alturas[i]+peso*(1. if (modo==0)!=borrar else -1.),-100.,100.)
					2:
						var media := (previo[i-mini(x,1)]+previo[i+mini(LADO-x,1)]+previo[i-mini(z,1)*N]+previo[i+mini(LADO-z,1)*N])*.25
						alturas[i] = lerpf(previo[i],media,peso)
					3: alturas[i] = lerpf(alturas[i],objetivo,peso)
			elif tono.a>0.:
				var pixel := tinta.get_pixel(x,z)
				if borrar: pixel.a *= 1.-peso
				else: pixel = pixel.blend(Color(tono,peso))
				tinta.set_pixel(x,z,pixel)
			else:
				var color := capas.get_pixel(x,z)
				var canal := maxi(0,modo-6)
				var valor := 0. if borrar else minf(1.,(modo-4)*.5)
				color[canal] = lerpf(color[canal],valor,peso)
				capas.set_pixel(x,z,color)
	if modo>=4 and tono.a>0.:
		actualizar_tinta = true
		return
	pintar = pintar or modo>=4
	relieve = relieve or modo<4
	var a := centro+Vector2.ONE*MITAD
	var margen := Vector2.ONE*(radio+1.5)
	var bajo := Vector2i((a-margen).max(Vector2.ZERO))/BLOQUE
	var alto := Vector2i((a+margen).min(Vector2.ONE*(LADO-1)))/BLOQUE
	for z in range(bajo.y,alto.y+1):
		for x in range(bajo.x,alto.x+1):
			var origen := Vector2i(x,z)*BLOQUE
			pendientes[origen] = modo<4 or pendientes.get(origen,false)

func actualizar() -> void:
	if actualizar_tinta:
		if textura_tinta: textura_tinta.update(tinta)
		else:
			textura_tinta = ImageTexture.create_from_image(tinta)
			suelo.set_shader_parameter("pintura",textura_tinta)
		actualizar_tinta = false
	if pintar:
		if textura: textura.update(capas)
		else:
			textura = ImageTexture.create_from_image(capas)
			suelo.set_shader_parameter("capas",textura)
	if relieve: colision.map_data = alturas
	for o in pendientes:
		if not sectores.has(o):
			var sector := MeshInstance3D.new()
			sector.material_override = suelo
			sector.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(sector,false,Node.INTERNAL_MODE_BACK)
			sectores[o] = sector
		var sector: MeshInstance3D = sectores[o]
		if pendientes[o]: sector.mesh = _malla(o)
		_sembrar(sector,o)
	if relieve: modelos.sincronizar(self)
	pendientes.clear()
	relieve = false
	pintar = false

# Los bordes mantienen todos los vértices al cambiar de nivel entre sectores.
func _indices(paso: int) -> PackedInt32Array:
	var lista := PackedInt32Array()
	var n := BLOQUE+1
	for z in range(0,BLOQUE,paso):
		for x in range(0,BLOQUE,paso):
			var i := z*n+x
			if paso==1:
				lista.append_array(PackedInt32Array([i,i+1,i+n,i+1,i+n+1,i+n]))
				continue
			var centro := i+paso/2*(n+1)
			var esquinas := [i,i+paso,i+paso*(1+n),i+paso*n]
			var bordes := [z==0,x+paso==BLOQUE,z+paso==BLOQUE,x==0]
			for k in 4:
				var salto := 1 if bordes[k] else paso
				var delta: int = [1,n,-1,-n][k]
				for j in range(0,paso,salto):
					lista.append(centro)
					lista.append(esquinas[k]+j*delta)
					lista.append(esquinas[k]+(j+salto)*delta)
	return lista

func _malla(o: Vector2i) -> ArrayMesh:
	var puntos := PackedVector3Array()
	var normales := PackedVector3Array()
	var uv := PackedVector2Array()
	for z in range(o.y,o.y+BLOQUE+1):
		for x in range(o.x,o.x+BLOQUE+1):
			var i := z*N+x
			puntos.append(Vector3(x-MITAD,alturas[i],z-MITAD))
			normales.append(Vector3(alturas[i-mini(x,1)]-alturas[i+mini(LADO-x,1)],2.,
					alturas[i-mini(z,1)*N]-alturas[i+mini(LADO-z,1)*N]).normalized())
			uv.append((Vector2(x,z)*2.+Vector2.ONE*.5)/MAPA)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = puntos
	a[Mesh.ARRAY_NORMAL] = normales
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],niveles)
	return m

func _sembrar(sector: Node, o: Vector2i) -> void:
	for tipo in 2:
		var lote: MultiMeshInstance3D
		if sector.get_child_count()<=tipo:
			lote = MultiMeshInstance3D.new()
			lote.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lote.extra_cull_margin = .65
			lote.visibility_range_end = 52. if tipo==0 else 135.
			sector.add_child(lote)
		else: lote = sector.get_child(tipo)
		var rng := RandomNumberGenerator.new()
		rng.seed = o.y*N+o.x+tipo*39071
		var formas: Array[Transform3D] = []
		var paso := 1 if tipo==0 else 8
		for j in range(0,BLOQUE*2,paso):
			for i in range(0,BLOQUE*2,paso):
				var x := o.x*2+i
				var z := o.y*2+j
				var pos := Vector2(x,z)+Vector2(rng.randf(),rng.randf())*paso
				var chance := rng.randf()
				var giro := rng.randf()*TAU
				var tam := rng.randf_range(.58,1.18)
				if tipo==1: tam *= 1.36
				var color := capas.get_pixel(roundi(pos.x),roundi(pos.y))
				if color.b>.31 or chance>=(color.g if tipo==0 else color.a): continue
				pos = pos*.5-Vector2.ONE*MITAD
				var y := altura(pos)-(.026 if tipo==0 else .13)
				formas.append(Transform3D(Basis(Vector3.UP,giro).scaled(Vector3.ONE*tam),Vector3(pos.x,y,pos.y)))
		if formas.is_empty():
			lote.multimesh = null
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mata if tipo==0 else arbol
		mm.instance_count = formas.size()
		for i in formas.size(): mm.set_instance_transform(i,formas[i])
		lote.multimesh = mm
