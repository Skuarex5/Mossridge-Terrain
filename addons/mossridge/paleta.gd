@tool
extends VBoxContainer

const UI = preload("estilo.gd")
signal agregar(recurso: Resource, nombre: String)
signal retirar(id: int)
signal elegido
const RUTA = "res://MossridgeBrushes/biblioteca.tres"
var catalogo: Resource
var comunes: Array = []
var actual := {}
var tipo := OptionButton.new()
var color := ColorPickerButton.new()
var proyecto := CheckBox.new()
var retirar_comun := Button.new()
var confirmar := ConfirmationDialog.new()
var lista := OptionButton.new()
var selector := EditorResourcePicker.new()
var nombre := LineEdit.new()
var opciones := VBoxContainer.new()
var aviso := Label.new()
var mezcla := MenuButton.new()
var combinaciones := {}
var candidatos := {}
var multiple := CheckBox.new()
var rejilla := CheckBox.new()
var azar := CheckBox.new()
var escala := SpinBox.new()
var paso := SpinBox.new()
var giro := SpinBox.new()
var altura := SpinBox.new()
var quitar := Button.new()
var titulo := Label.new()
var seleccion := {}
var memoria := {}
var clave := ""
var nuevo := Button.new()
var categoria := -1
var t
var id := -1

func preparar() -> void:
	if FileAccess.file_exists(RUTA):
		catalogo = load(RUTA)
		if catalogo and catalogo.has_meta("pinceles"):
			comunes = catalogo.get_meta("pinceles")
		else:
			catalogo = null
	else:
		catalogo = Resource.new()
	UI.encabezado(titulo)
	UI.boton(lista)
	UI.boton(tipo)
	UI.boton(quitar,"Quitar")
	UI.boton(retirar_comun,"Quitar")
	UI.boton(nuevo,"Nuevo pincel",true)
	add_child(titulo)
	lista.fit_to_longest_item = false
	lista.clip_text = true
	lista.item_selected.connect(_seleccionar)
	add_child(lista)
	add_child(opciones)
	UI.boton(mezcla,"Modelo",true)
	mezcla.flat = false
	mezcla.get_popup().hide_on_checkable_item_selection = false
	mezcla.get_popup().index_pressed.connect(_alternar)
	opciones.add_child(mezcla)
	for par in [[multiple,UI.local("Pintar varias")],[rejilla,UI.local("Encajar en cuadrícula")],[azar,UI.local("Giro aleatorio")]]:
		par[0].text = par[1]
		opciones.add_child(par[0])
	_campo(UI.local("Separación (m)"),paso,.5,48,.25,3.)
	_campo(UI.local("Escala"),escala,.01,100,.01,1.)
	_campo(UI.local("Giro (°)"),giro,-360,360,5,0.)
	_campo(UI.local("Altura extra"),altura,-50,50,.01,0.)
	quitar.text = UI.local("Quitar de la lista")
	quitar.pressed.connect(func(): retirar.emit(id))
	opciones.add_child(quitar)
	retirar_comun.text = UI.local("Retirar del proyecto")
	retirar_comun.pressed.connect(func():
		confirmar.dialog_text = UI.local("¿Retirar «%s» del proyecto? Los trazos y modelos colocados se conservan.") % actual.nombre
		confirmar.popup_centered())
	add_child(retirar_comun)
	add_child(confirmar)
	confirmar.confirmed.connect(_retirar_comun)
	nuevo.text = UI.local("Nuevo pincel")
	nuevo.toggle_mode = true
	add_child(nuevo)
	var formulario := VBoxContainer.new()
	formulario.hide()
	nuevo.toggled.connect(func(on): formulario.visible = on)
	add_child(formulario)
	tipo.add_icon_item(UI.icono("Modelo"),UI.local("Modelo 3D"))
	tipo.add_icon_item(UI.icono("Pintar terreno"),UI.local("Color del terreno"))
	formulario.add_child(tipo)
	color.custom_minimum_size.y = 34 * EditorInterface.get_editor_scale()
	color.tooltip_text = UI.local("Elegí el color del pincel para este proyecto")
	color.edit_alpha = false
	color.color = Color("91b565")
	color.hide()
	formulario.add_child(color)
	var ayuda := Label.new()
	ayuda.text = UI.local("Arrastrá una escena 3D o malla")
	ayuda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	formulario.add_child(ayuda)
	selector.base_type = "PackedScene,Mesh"
	selector.resource_changed.connect(_nombre)
	selector.resource_selected.connect(func(r,inspeccionar):
		if inspeccionar: EditorInterface.edit_resource(r))
	formulario.add_child(selector)
	var usar := Button.new()
	usar.text = UI.local("Elegir nodo de la escena")
	UI.boton(usar,"Modelo")
	usar.pressed.connect(func(): EditorInterface.popup_node_selector(_nodo,["Node3D"]))
	formulario.add_child(usar)
	proyecto.text = UI.local("Guardar en el proyecto")
	proyecto.button_pressed = true
	tipo.item_selected.connect(func(i):
		for control in [selector,usar,ayuda,proyecto]: control.visible = i==0
		color.visible = i==1)
	nombre.placeholder_text = UI.local("Nombre del pincel")
	formulario.add_child(nombre)
	formulario.add_child(proyecto)
	var crear := Button.new()
	crear.text = UI.local("Añadir y seleccionar")
	UI.boton(crear,"Listo",true)
	crear.pressed.connect(func(): agregar.emit(null if tipo.selected==1 else selector.edited_resource,nombre.text.strip_edges()))
	formulario.add_child(crear)
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aviso.hide()
	add_child(aviso)
	aviso.add_theme_font_size_override("font_size",UI.px(12))
	hide()

func _campo(texto: String, control: SpinBox, minimo: float, maximo: float, incremento: float, inicial: float) -> void:
	var fila := HBoxContainer.new()
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(etiqueta)
	control.min_value = minimo
	control.max_value = maximo
	control.step = incremento
	control.value = inicial
	fila.add_child(control)
	opciones.add_child(fila)

func _nombre(recurso: Resource) -> void:
	avisar("")
	if not nombre.text.strip_edges().is_empty(): return
	if recurso:
		nombre.text = recurso.resource_path.get_file().get_basename() if not recurso.resource_path.is_empty() else recurso.get_class()

func _nodo(ruta: NodePath) -> void:
	if ruta.is_empty(): return
	var nodo := EditorInterface.get_edited_scene_root().get_node_or_null(ruta)
	if not nodo: return
	var recurso: Resource
	if not nodo.scene_file_path.is_empty():
		recurso = load(nodo.scene_file_path)
	elif nodo is MeshInstance3D and nodo.mesh:
		recurso = nodo.mesh.duplicate()
		for i in recurso.get_surface_count():
			recurso.surface_set_material(i,nodo.get_active_material(i))
	if not recurso:
		avisar(UI.local("Elegí una escena instanciada o un MeshInstance3D. Para un grupo, guardalo primero como escena."))
		return
	selector.edited_resource = recurso
	if nombre.text.strip_edges().is_empty(): nombre.text = nodo.name

func mostrar(terreno, modo: int) -> void:
	_recordar()
	if t!=terreno:
		seleccion.clear()
		memoria.clear()
		combinaciones.clear()
		selector.edited_resource = null
		nombre.clear()
	t = terreno
	categoria = modo
	visible = modo>=4 and is_instance_valid(t)
	id = -1
	actual = {}
	if not visible: return
	titulo.text = UI.local("Pinceles · ")+UI.local(t.MODOS[modo])
	lista.clear()
	lista.add_icon_item(UI.icono(t.MODOS[modo]),UI.local("Predeterminado"),0)
	var indice := 0
	var vinculados := {}
	for pincel in comunes:
		if pincel.modo!=modo: continue
		vinculados[pincel.uid] = true
		var pos := lista.item_count
		lista.add_item(pincel.nombre+UI.local(" · Proyecto"),t.biblioteca.size()+pos)
		lista.set_item_metadata(pos,pincel)
		if pincel.has("color"):
			var muestra := Image.create(20,20,false,Image.FORMAT_RGBA8)
			muestra.fill(pincel.color)
			lista.set_item_icon(pos,ImageTexture.create_from_image(muestra))
		else: lista.set_item_icon(pos,UI.icono("Modelo"))
		if seleccion.get(modo,"")==pincel.uid: indice=pos
	for i in t.biblioteca.size():
		var ficha: Dictionary = t.biblioteca[i]
		if ficha.modo!=modo or vinculados.has(ficha.get("proyecto","")): continue
		lista.add_icon_item(UI.icono("Modelo"),ficha.nombre,i+1)
		var ultimo := lista.item_count-1
		lista.set_item_tooltip(ultimo,ficha.recurso.resource_path)
		if seleccion.get(modo,"")==ficha.nombre: indice=ultimo
	lista.select(indice)
	_seleccionar(indice)

func _recordar() -> void:
	if not clave.is_empty():
		memoria[clave] = ajustes()
		clave = ""

func _seleccionar(indice: int) -> void:
	_recordar()
	actual = lista.get_item_metadata(indice) if lista.get_item_metadata(indice)!=null else {}
	id = lista.get_item_id(indice)-1
	if not actual.is_empty():
		id = -1
		for i in t.biblioteca.size():
			if t.biblioteca[i].get("proyecto","")==actual.uid:
				id = i
				break
	quitar.visible = actual.is_empty()
	retirar_comun.visible = not actual.is_empty()
	opciones.visible = id>=0 or actual.has("recurso")
	lista.tooltip_text = ""
	avisar(UI.local("Mayús borra el color y deja ver el terreno.") if actual.has("color") else "")
	seleccion[categoria] = actual.get("uid","")
	if opciones.visible:
		var ficha: Dictionary = t.biblioteca[id] if id>=0 else actual
		if actual.is_empty(): seleccion[categoria] = ficha.nombre
		clave = str(categoria)+"/"+seleccion[categoria]
		var mosaico := categoria in [4,5,8]
		var config: Dictionary = memoria.get(clave,ficha.get("ajustes",{}))
		rejilla.button_pressed = config.get("rejilla",mosaico)
		azar.button_pressed = config.get("azar",categoria in [6,7,9])
		multiple.button_pressed = config.get("multiple",false)
		paso.value = config.get("paso",3. if categoria==9 else 1.)
		altura.value = config.get("altura",.03 if mosaico else 0.)
		escala.value = config.get("escala",1.)
		giro.value = config.get("giro",0.)
		lista.tooltip_text = ficha.recurso.resource_path
		_preparar_mezcla(ficha)
		contar()
	elegido.emit()

func contar() -> void:
	if opciones.visible and combinaciones.get(clave,[]).size()>0:
		quitar.disabled = id>=0 and not t.biblioteca[id].grupos.is_empty()
		avisar(UI.local("Mayús borra solo los modelos de la mezcla."))
		return
	if id<0 or not is_instance_valid(t) or id>=t.biblioteca.size(): return
	var cuenta := 0
	for grupo in t.biblioteca[id].grupos.values(): cuenta+=grupo.size()
	quitar.disabled = cuenta>0
	quitar.tooltip_text = UI.local("Borrá primero sus instancias con Mayús.") if cuenta else ""
	avisar((UI.local("%d instancia") % cuenta if cuenta==1 else UI.local("%d instancias") % cuenta)+UI.local(" · Mayús borra solo este modelo."))

func ajustes() -> Dictionary:
	return {"multiple":multiple.button_pressed,"rejilla":rejilla.button_pressed,
			"azar":azar.button_pressed,"paso":paso.value,"altura":altura.value,
			"escala":escala.value,"giro":giro.value}

func guardar_comunes(nuevos: Array) -> bool:
	if not catalogo or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(RUTA.get_base_dir()))!=OK:
		avisar(UI.local("No se pudo abrir la biblioteca del proyecto."))
		return false
	catalogo.set_meta("pinceles",nuevos)
	if ResourceSaver.save(catalogo,RUTA)!=OK:
		catalogo.set_meta("pinceles",comunes)
		avisar(UI.local("No se pudo guardar la biblioteca del proyecto."))
		return false
	comunes = nuevos
	return true

func _retirar_comun() -> void:
	if actual.is_empty(): return
	var nuevos := comunes.duplicate()
	nuevos.erase(actual)
	if guardar_comunes(nuevos): mostrar(t,categoria)

func avisar(texto: String) -> void:
	aviso.text = texto
	aviso.visible = not texto.is_empty()

func _codigo(f: Dictionary) -> String:
	return f.get("uid",f.get("proyecto","local/%s/%s" % [f.modo,f.nombre]))

func _preparar_mezcla(principal: Dictionary) -> void:
	candidatos.clear()
	var popup := mezcla.get_popup()
	popup.clear()
	var base := _codigo(principal)
	candidatos[base] = principal
	for f in comunes + t.biblioteca:
		if f.has("recurso") and not candidatos.has(_codigo(f)):
			candidatos[_codigo(f)] = f
	var extras: Array = combinaciones.get(clave,[])
	combinaciones[clave] = extras.filter(func(k): return candidatos.has(k) and k!=base)
	for k in candidatos:
		var f: Dictionary = candidatos[k]
		var i := popup.item_count
		popup.add_check_item(UI.local(t.MODOS[f.modo])+" · "+f.nombre)
		popup.set_item_metadata(i,k)
		popup.set_item_checked(i,i==0 or k in combinaciones[clave])
		popup.set_item_disabled(i,i==0)
	mezcla.disabled = candidatos.size()==1
	mezcla.tooltip_text = UI.local("Creá otro pincel de modelo para combinarlo.") if mezcla.disabled else UI.local("Marcá los modelos que querés combinar con el pincel activo.")
	_resumen()

func _alternar(i: int) -> void:
	var popup := mezcla.get_popup()
	var k: String = popup.get_item_metadata(i)
	var extras: Array = combinaciones[clave]
	if k in extras: extras.erase(k)
	else:
		extras.append(k)
		multiple.button_pressed = true
	popup.set_item_checked(i,k in extras)
	_resumen()
	avisar("")
	contar()

func _resumen() -> void:
	var cantidad: int = combinaciones[clave].size()+1
	mezcla.text = UI.local("Mezclar modelos") if cantidad==1 else UI.local("Mezclar modelos · %d") % cantidad

func modelos_del_trazo(borrando: bool) -> Array[int]:
	var ids: Array[int] = []
	for k in [candidatos.keys()[0]] + combinaciones[clave]:
		var indice := -1
		for i in t.biblioteca.size():
			if _codigo(t.biblioteca[i])==k:
				indice = i
				break
		if indice<0 and not borrando:
			var f: Dictionary = candidatos[k]
			indice = t.biblioteca.size()
			t.biblioteca.append({"modo":f.modo,"nombre":f.nombre,"recurso":f.recurso,"grupos":{},"proyecto":f.uid})
		if k==candidatos.keys()[0]: id = indice
		if indice>=0: ids.append(indice)
	return ids
