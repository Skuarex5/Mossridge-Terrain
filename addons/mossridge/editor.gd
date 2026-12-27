@tool
extends EditorPlugin

const UI = preload("estilo.gd")
const Terreno = preload("terreno.gd")
var tipo_registrado := ""
var terreno: Terreno
var panel: PanelContainer
var lateral := VBoxContainer.new()
var espacio_terreno := EditorDock.new()
var pantalla = preload("pantalla.gd").new()
var caja: VBoxContainer
var activo: CheckButton
var modo := 0
var radio: HSlider
var fuerza: HSlider
var suavidad: HSlider
var nivel: SpinBox
var semilla: SpinBox
var amplitud: HSlider
var anterior := PackedByteArray()
var ultimo := Vector2.ZERO
var trazo := false
var borrar := false
var paleta = preload("paleta.gd").new()
var ficha := -1
var modelos_activos: Array[int] = []
var previo: Array[Dictionary] = []
var configuracion := {}


func _enter_tree() -> void:
	_registrar_terreno()
	panel = PanelContainer.new()
	panel.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	pantalla.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	panel.add_theme_stylebox_override("panel",UI.fondo(Color("20252d") if UI.oscuro() else Color("fafbfd"),Color(UI.acento(),.12),3))
	var margen := MarginContainer.new()
	for lado in ["left","right","top","bottom"]:
		margen.add_theme_constant_override("margin_"+lado,UI.px(7))
	panel.add_child(margen)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.x = 285*EditorInterface.get_editor_scale()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margen.add_child(scroll)
	caja = VBoxContainer.new()
	caja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(caja)
	caja.add_theme_constant_override("separation",UI.px(5))
	activo = CheckButton.new()
	activo.text = UI.local("Pintar terreno")
	activo.add_theme_color_override("icon_pressed_color",Color.WHITE)
	activo.icon = UI.icono("Pintar terreno")
	activo.add_theme_constant_override("h_separation",UI.px(8))
	activo.button_pressed = true
	activo.toggled.connect(func(on):
		if not on: _terminar())
	caja.add_child(activo)
	var grid: GridContainer
	var grupo := ButtonGroup.new()
	for i in Terreno.MODOS.size():
		if i==0 or i==4:
			UI.encabezado(_texto(UI.local("Relieve") if i==0 else UI.local("Superficie y vegetación")))
			grid = GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override("h_separation",UI.px(6))
			grid.add_theme_constant_override("v_separation",UI.px(5))
			caja.add_child(grid)
		var b := Button.new()
		b.text = UI.local(Terreno.MODOS[i])
		UI.boton(b,Terreno.MODOS[i])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.button_group = grupo
		b.button_pressed = i==0
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_elegir.bind(i))
		grid.add_child(b)

	caja.add_child(paleta)
	paleta.preparar()
	paleta.agregar.connect(_agregar)
	paleta.retirar.connect(_retirar)
	paleta.elegido.connect(func(): activo.button_pressed = true)
	UI.encabezado(_texto(UI.local("Ajustes del pincel")))
	radio = _barra(UI.local("Radio"),1.,24.,.25,3.)
	fuerza = _barra(UI.local("Intensidad"),.05,1.,.05,.9)
	suavidad = _barra(UI.local("Suavidad"),0.,1.,.05,.55)
	nivel = _numero(UI.local("Altura al aplanar"),-100,100,.1,0)
	nivel.get_parent().hide()
	var ayuda := _texto(UI.local("Arrastrá para pintar.\nMayús borra o invierte.\nCtrl + rueda cambia el radio.\nEsc cancela el trazo."))
	ayuda.add_theme_font_size_override("font_size",UI.px(12))
	ayuda.add_theme_color_override("font_color",Color("aebdcd") if UI.oscuro() else Color("485868"))
	UI.encabezado(_texto(UI.local("Generación procedural")))
	semilla = _numero(UI.local("Semilla"),0,99999,1,73)
	amplitud = _barra(UI.local("Altura del ruido"),0.,35.,.5,9.)
	var generar := Button.new()
	generar.text = UI.local("Generar relieve")
	UI.boton(generar,"Generar relieve")
	generar.tooltip_text = UI.local("Reemplaza las alturas y mantiene las capas pintadas. Se puede deshacer.")
	generar.pressed.connect(_generar)
	caja.add_child(generar)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lateral.add_child(panel)
	add_control_to_container(CONTAINER_SPATIAL_EDITOR_SIDE_LEFT,lateral)
	lateral.hide()
	espacio_terreno.title = "Mossridge"
	espacio_terreno.layout_key = "MossridgeTerrain"
	espacio_terreno.icon_name = "MeshInstance3D"
	espacio_terreno.default_slot = EditorDock.DOCK_SLOT_MAIN_SCREEN
	espacio_terreno.available_layouts = EditorDock.DOCK_LAYOUT_MAIN_SCREEN
	espacio_terreno.closable = false
	espacio_terreno.add_child(pantalla)
	add_dock(espacio_terreno)
	pantalla.iniciar(self)
	add_tool_menu_item(UI.local("Abrir Terreno"),_abrir_terreno)
	set_input_event_forwarding_always_enabled()
	panel.hide()

func _abrir_terreno() -> void:
	espacio_terreno.make_visible()

func _texto(t: String) -> Label:
	var l := Label.new()
	l.text = t
	caja.add_child(l)
	return l

func _barra(t: String, minimo: float, maximo: float, paso: float, valor: float) -> HSlider:
	var fila := HBoxContainer.new()
	caja.add_child(fila)
	var etiqueta := Label.new()
	etiqueta.text = t
	etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(etiqueta)
	var l := Label.new()
	l.add_theme_color_override("font_color",UI.acento())
	fila.add_child(l)
	var h := HSlider.new()
	h.min_value = minimo
	h.max_value = maximo
	h.step = paso
	h.add_theme_stylebox_override("grabber_area",UI.fondo(UI.acento(),Color.TRANSPARENT,0))
	h.add_theme_stylebox_override("grabber_area_highlight",UI.fondo(UI.acento().lightened(.15),Color.TRANSPARENT,0))
	var actualizar := func(v): l.text = str(roundi(v*100))+" %" if maximo==1. else str(snappedf(v,.01))+" m"
	h.value_changed.connect(actualizar)
	actualizar.call(valor)
	h.value = valor
	caja.add_child(h)
	return h

func _numero(t: String, minimo: float, maximo: float, paso: float, valor: float) -> SpinBox:
	var fila := HBoxContainer.new()
	caja.add_child(fila)
	var etiqueta := Label.new()
	etiqueta.text = t
	etiqueta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(etiqueta)
	var campo := SpinBox.new()
	campo.min_value = minimo
	campo.max_value = maximo
	campo.step = paso
	campo.value = valor
	fila.add_child(campo)
	return campo

func _elegir(i: int) -> void:
	_terminar()
	modo = i
	nivel.get_parent().visible = i==3
	_refrescar()
	activo.button_pressed = true

func _refrescar() -> void:
	paleta.mostrar(terreno,modo)

func _agregar(recurso: Resource, nombre: String) -> void:
	if not is_instance_valid(terreno) or modo<4: return
	var es_color: bool = paleta.tipo.selected==1
	if nombre.is_empty():
		paleta.avisar(UI.local("Escribí un nombre para el pincel."))
		return
	if es_color: pass
	elif recurso is PackedScene:
		var raiz := EditorInterface.get_edited_scene_root()
		if recurso.resource_path==raiz.scene_file_path or not recurso.can_instantiate():
			paleta.avisar(UI.local("Elegí una escena de modelo distinta del terreno."))
			return
		var copia: Node = recurso.instantiate()
		var valido := copia is Node3D and not copia is Terreno
		for hijo in copia.find_children("*","Node3D",true,false):
			if hijo is Terreno: valido = false
		copia.free()
		if not valido:
			paleta.avisar(UI.local("El modelo necesita una raíz 3D y no puede incluir terrenos."))
			return
	elif not recurso is Mesh:
		paleta.avisar(UI.local("Cargá una escena 3D o una malla."))
		return
	for item in terreno.biblioteca + paleta.comunes:
		if item.modo==modo and item.nombre==nombre:
			paleta.avisar(UI.local("Ya hay un pincel con ese nombre. Elegí otro."))
			return
	if es_color or paleta.proyecto.button_pressed:
		var registro := {"modo":modo,"nombre":nombre,"uid":Resource.generate_scene_unique_id()}
		if es_color: registro.color = paleta.color.color
		else: registro.recurso = recurso
		if not paleta.guardar_comunes(paleta.comunes+[registro]): return
		paleta.seleccion[modo] = registro.uid
	else:
		previo = terreno.biblioteca.duplicate(true)
		terreno.biblioteca.append({"modo":modo,"nombre":nombre,"recurso":recurso,"grupos":{}})
		paleta.seleccion[modo] = nombre
		_historial_modelos(UI.local("Añadir modelo"))
	paleta.selector.edited_resource = null
	paleta.nombre.clear()
	paleta.nuevo.button_pressed = false
	_refrescar()

func _retirar(id: int) -> void:
	if id<0 or not terreno.biblioteca[id].grupos.is_empty(): return
	previo = terreno.biblioteca.duplicate(true)
	var nueva := previo.duplicate(true)
	nueva.remove_at(id)
	terreno.restaurar_biblioteca(nueva)
	_historial_modelos(UI.local("Quitar modelo"))

func _historial_modelos(accion: String) -> void:
	if previo!=terreno.biblioteca:
		var historial := get_undo_redo()
		historial.create_action(accion,UndoRedo.MERGE_DISABLE,terreno)
		historial.add_do_method(terreno,"restaurar_biblioteca",terreno.biblioteca.duplicate(true))
		historial.add_undo_method(terreno,"restaurar_biblioteca",previo)
		historial.commit_action(false)
	previo = []

func _exit_tree() -> void:
	_terminar()
	remove_tool_menu_item(UI.local("Abrir Terreno"))
	remove_control_from_container(CONTAINER_SPATIAL_EDITOR_SIDE_LEFT,lateral)
	lateral.queue_free()
	remove_dock(espacio_terreno)
	espacio_terreno.queue_free()
	remove_custom_type(tipo_registrado)

func _edit(objeto: Object) -> void:
	_terminar()
	if is_instance_valid(terreno) and terreno.biblioteca_actualizada.is_connected(_refrescar):
		terreno.biblioteca_actualizada.disconnect(_refrescar)
	terreno = objeto as Terreno
	if terreno: terreno.biblioteca_actualizada.connect(_refrescar)
	_refrescar()

func _generar() -> void:
	if not is_instance_valid(terreno): return
	anterior = terreno.guardar()
	terreno.generar(int(semilla.value),amplitud.value)
	_historial(UI.local("Generar relieve"))

func _historial(nombre: String) -> void:
	var nuevo := terreno.guardar()
	if anterior==nuevo: return
	var historial := get_undo_redo()
	historial.create_action(nombre,UndoRedo.MERGE_DISABLE,terreno)
	historial.add_do_method(terreno,"restaurar",nuevo)
	historial.add_undo_method(terreno,"restaurar",anterior)
	historial.commit_action(false)
	anterior = PackedByteArray()

func _terminar(cancelar := false) -> void:
	if is_instance_valid(terreno):
		terreno.mostrar(Vector2.ZERO,0.,0.)
		if trazo and ficha>=0:
			trazo = false
			if cancelar: terreno.restaurar_biblioteca(previo)
			else: _historial_modelos(UI.local("Pintar modelos"))
			paleta.contar()
		elif trazo:
			if cancelar: terreno.restaurar(anterior)
			else: _historial(UI.local("Terreno · ")+UI.local(Terreno.MODOS[modo]))
	trazo = false

# Intersección local, independiente de la física y de los objetos sobre el suelo.
func _impacto(camara: Camera3D, pixel: Vector2) -> Vector2:
	var origen := terreno.to_local(camara.project_ray_origin(pixel))
	var dir := (terreno.global_basis.inverse()*camara.project_ray_normal(pixel)).normalized()
	var caja3 := AABB(Vector3(-128,-101,-128),Vector3(256,202,256))
	var entrada = caja3.intersects_ray(origen,dir)
	if entrada==null: return Vector2.INF
	var p: Vector3 = origen if caja3.has_point(origen) else entrada
	var paso := dir*.45
	for i in 980:
		var xz := Vector2(p.x,p.z)
		if absf(p.x)>128.001 or absf(p.z)>128.001: break
		if p.y<=terreno.altura(xz):
			var a := p-paso
			for j in 9:
				var medio := (a+p)*.5
				if medio.y>terreno.altura(Vector2(medio.x,medio.z)): a=medio
				else: p=medio
			return Vector2(p.x,p.z)
		p+=paso
	return Vector2.INF

func _forward_3d_gui_input(camara: Camera3D, evento: InputEvent) -> int:
	if pantalla.en_uso: return AFTER_GUI_INPUT_PASS
	return _pintar(camara,evento)

func _pintar(camara: Camera3D, evento: InputEvent) -> int:
	if not is_instance_valid(terreno) or not panel.visible or not activo.button_pressed:
		return AFTER_GUI_INPUT_PASS
	if evento is InputEventKey and evento.pressed and evento.keycode==KEY_ESCAPE and trazo:
		_terminar(true)
		return AFTER_GUI_INPUT_STOP
	if not evento is InputEventMouse: return AFTER_GUI_INPUT_PASS
	if evento is InputEventMouseButton:
		if evento.ctrl_pressed and evento.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if evento.pressed: radio.value += .5 if evento.button_index==MOUSE_BUTTON_WHEEL_UP else -.5
			return AFTER_GUI_INPUT_STOP
		if evento.button_index!=MOUSE_BUTTON_LEFT: return AFTER_GUI_INPUT_PASS
		if not evento.pressed and trazo:
			_terminar()
			return AFTER_GUI_INPUT_STOP
	if evento.alt_pressed or evento.button_mask & MOUSE_BUTTON_MASK_MIDDLE or evento.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		return AFTER_GUI_INPUT_PASS
	if evento is InputEventMouseMotion and trazo and not evento.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_terminar()
	var punto := _impacto(camara,evento.position)
	if not punto.is_finite():
		_terminar()
		return AFTER_GUI_INPUT_PASS
	terreno.mostrar(punto,radio.value,suavidad.value)
	var inicio: bool = evento is InputEventMouseButton and evento.pressed
	if inicio:
		ficha = paleta.id
		if ficha>=0 or paleta.actual.has("recurso"):
			previo = terreno.biblioteca.duplicate(true)
			modelos_activos = paleta.modelos_del_trazo(evento.shift_pressed)
			if modelos_activos.is_empty(): return AFTER_GUI_INPUT_STOP
			ficha = modelos_activos[0]
			configuracion = paleta.ajustes()
			if not evento.shift_pressed: terreno.biblioteca[ficha].ajustes = configuracion.duplicate()
		else: anterior = terreno.guardar()
		trazo = true
		borrar = evento.shift_pressed
		ultimo = punto
	if not trazo: return AFTER_GUI_INPUT_PASS
	var distancia := punto.distance_to(ultimo)
	var paso := minf(.8,radio.value*.24)
	var cantidad := 1 if inicio else floori(distancia/paso)
	if cantidad==0: return AFTER_GUI_INPUT_STOP
	var avance := (punto-ultimo).normalized()*paso
	for i in cantidad:
		ultimo += avance
		if ficha>=0:
			terreno.modelos.pintar_mezcla(terreno,modelos_activos,ultimo,radio.value,fuerza.value,suavidad.value,borrar,configuracion,inicio)
		else: terreno.aplicar(modo,ultimo,radio.value,fuerza.value,suavidad.value,nivel.value,borrar,paleta.actual.get("color",Color.TRANSPARENT))
	if ficha>=0: terreno.modelos.actualizar(terreno)
	else: terreno.actualizar()
	return AFTER_GUI_INPUT_STOP

func _registrar_terreno() -> void:
	if not tipo_registrado.is_empty(): remove_custom_type(tipo_registrado)
	tipo_registrado = UI.local("Terreno")
	add_custom_type(tipo_registrado,"Node3D",Terreno,EditorInterface.get_base_control().get_theme_icon("MeshInstance3D","EditorIcons"))

func _idioma(indice: int) -> void:
	remove_tool_menu_item(UI.local("Abrir Terreno"))
	EditorInterface.get_editor_settings().set_project_metadata("mossridge","language",indice)
	if tipo_registrado != UI.local("Terreno"): _registrar_terreno()
	add_tool_menu_item(UI.local("Abrir Terreno"),_abrir_terreno)
	UI.actualizar_idioma(pantalla)
	if not pantalla.is_ancestor_of(panel): UI.actualizar_idioma(panel)
	paleta.tipo.set_item_text(0,UI.local("Modelo 3D"))
	paleta.tipo.set_item_text(1,UI.local("Color del terreno"))
	var pintando := activo.button_pressed
	_refrescar()
	activo.button_pressed = pintando

