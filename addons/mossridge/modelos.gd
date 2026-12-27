@tool
extends RefCounted

# Cada ficha conserva el recurso y los sellos por sector. Las coordenadas
# son locales al terreno. La altura se vuelve a calcular al esculpir.
var lotes := {}
var cambios := {}
var azar := RandomNumberGenerator.new()

func sector(t, p: Vector2) -> Vector2i:
	return Vector2i((p+Vector2.ONE*t.MITAD).clamp(Vector2.ZERO,Vector2.ONE*(t.LADO-.001)))/int(t.BLOQUE)*int(t.BLOQUE)

func _zona(t, centro: Vector2, radio: float) -> Array[Vector2i]:
	var a := sector(t,centro-Vector2.ONE*radio)
	var b := sector(t,centro+Vector2.ONE*radio)
	var lista: Array[Vector2i] = []
	for z in range(a.y,b.y+1,t.BLOQUE):
		for x in range(a.x,b.x+1,t.BLOQUE):
			lista.append(Vector2i(x,z))
	return lista

func _colocar(t, ids: Array[int], p: Vector2, opciones: Dictionary) -> void:
	if absf(p.x)>t.MITAD or absf(p.y)>t.MITAD: return
	var distancia: float = opciones.paso
	if opciones.rejilla:
		p = p.snapped(Vector2.ONE*distancia)
		if absf(p.x)>t.MITAD or absf(p.y)>t.MITAD: return
	var o := sector(t,p)
	var vecinos: Array[Vector2i] = []
	if not opciones.rejilla: vecinos = _zona(t,p,distancia)
	for candidato in ids:
		var ocupados: Dictionary = t.biblioteca[candidato].grupos
		if ocupados.get(o,{}).has(p): return
		for vecino in vecinos:
			for q in ocupados.get(vecino,{}):
				if p.distance_squared_to(q)<distancia*distancia*.999: return
	var id := ids[0]
	if ids.size()>1:
		var bolsa: Array = opciones.get("bolsa",[])
		if bolsa.is_empty():
			bolsa = ids.duplicate()
			opciones.bolsa = bolsa
		id = bolsa.pop_at(azar.randi_range(0,bolsa.size()-1))
	var grupos: Dictionary = t.biblioteca[id].grupos
	var giro := deg_to_rad(float(opciones.giro))
	if opciones.azar: giro += azar.randf_range(-PI,PI)
	if not grupos.has(o): grupos[o] = {}
	grupos[o][p] = Vector3(opciones.escala,giro,opciones.altura)
	cambios[Vector3i(id,o.x,o.y)] = true

func pintar(t, id: int, centro: Vector2, radio: float, fuerza: float, suavidad: float, borrar: bool, opciones: Dictionary, inicio: bool) -> void:
	var ids: Array[int] = [id]
	pintar_mezcla(t,ids,centro,radio,fuerza,suavidad,borrar,opciones,inicio)

func pintar_mezcla(t, ids: Array[int], centro: Vector2, radio: float, fuerza: float, suavidad: float, borrar: bool, opciones: Dictionary, inicio: bool) -> void:
	if borrar:
		for id in ids:
			var grupos: Dictionary = t.biblioteca[id].grupos
			for o in _zona(t,centro,radio):
				if not grupos.has(o): continue
				for p in grupos[o].keys():
					if centro.distance_to(p)<=radio:
						grupos[o].erase(p)
						cambios[Vector3i(id,o.x,o.y)] = true
				if grupos[o].is_empty(): grupos.erase(o)
		return
	if not opciones.multiple:
		if inicio: _colocar(t,ids,centro,opciones)
		return
	var paso: float = opciones.paso
	var origen := centro.snapped(Vector2.ONE*paso)
	var n := ceili(radio/paso)
	for z in range(-n,n+1):
		for x in range(-n,n+1):
			var p := origen+Vector2(x,z)*paso
			var d := centro.distance_to(p)/radio
			if d>=1.: continue
			if not opciones.rejilla:
				if azar.randf()>fuerza*(1.-smoothstep(1.-maxf(.001,suavidad),1.,d)): continue
				p += Vector2(azar.randf_range(-.18,.18),azar.randf_range(-.18,.18))*paso
			_colocar(t,ids,p,opciones)

func _forma(t, p: Vector2, ajustes: Vector3) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,ajustes.y).scaled(Vector3.ONE*ajustes.x),
			Vector3(p.x,t.altura(p)+ajustes.z,p.y))

func actualizar(t) -> void:
	for clave in cambios:
		var ficha: Dictionary = t.biblioteca[clave.x]
		var puntos: Dictionary = ficha.grupos.get(Vector2i(clave.y,clave.z),{})
		var recurso: Resource = ficha.recurso
		if puntos.is_empty():
			if lotes.has(clave):
				lotes[clave].free()
				lotes.erase(clave)
			continue
		if not lotes.has(clave):
			var nodo: Node3D = MultiMeshInstance3D.new() if recurso is Mesh else Node3D.new()
			nodo.name = "Pintura_%s_%s_%s" % [clave.x,clave.y,clave.z]
			t.add_child(nodo,false,Node.INTERNAL_MODE_BACK)
			lotes[clave] = nodo
		var lote: Node3D = lotes[clave]
		if recurso is Mesh:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = recurso
			mm.instance_count = puntos.size()
			var i := 0
			for p in puntos:
				mm.set_instance_transform(i,_forma(t,p,puntos[p]))
				i += 1
			(lote as MultiMeshInstance3D).multimesh = mm
		elif recurso is PackedScene:
			var existentes := {}
			for hijo in lote.get_children():
				var pos: Vector2 = hijo.get_meta("posicion")
				if not puntos.has(pos): hijo.free()
				else: existentes[pos] = hijo
			for p in puntos:
				var padre: Node3D = existentes.get(p)
				if padre==null:
					padre = Node3D.new()
					padre.set_meta("posicion",p)
					padre.transform = _forma(t,p,puntos[p])
					padre.add_child(recurso.instantiate())
					lote.add_child(padre)
				else: padre.transform = _forma(t,p,puntos[p])
	cambios.clear()

func sincronizar(t) -> void:
	for id in t.biblioteca.size():
		for o in t.biblioteca[id].grupos:
			if t.pendientes.get(o,false):
				cambios[Vector3i(id,o.x,o.y)] = true
	actualizar(t)

func restaurar(t, biblioteca: Array[Dictionary]) -> void:
	cambios.clear()
	# Conservar las escenas ajenas al trazo y su estado de ejecución.
	for clave in lotes.keys():
		var id: int = clave.x
		if id>=biblioteca.size() or t.biblioteca[id].recurso!=biblioteca[id].recurso:
			lotes[clave].free()
			lotes.erase(clave)
		else:
			var o := Vector2i(clave.y,clave.z)
			if t.biblioteca[id].grupos.get(o)!=biblioteca[id].grupos.get(o):
				cambios[clave] = true
	t.biblioteca = biblioteca.duplicate(true)
	for id in t.biblioteca.size():
		for o in t.biblioteca[id].grupos:
			var clave := Vector3i(id,o.x,o.y)
			if not lotes.has(clave): cambios[clave] = true
	actualizar(t)
