@tool
extends VBoxContainer

const UI = preload("estilo.gd")
const Terreno = preload("terreno.gd")
const EJEMPLO := "res://addons/mossridge/Valley.tscn"
var plugin: EditorPlugin
var selector := OptionButton.new()
var espacio := HBoxContainer.new()
var vista := SubViewport.new()
var camara := Camera3D.new()
var lienzo := SubViewportContainer.new()
var mensaje := Label.new()
var estado := Label.new()
var dialogo := EditorFileDialog.new()
var terrenos: Array[Node] = []
var centro := Vector3.ZERO
var distancia := 38.
var giro := .27
var inclinacion := -.83
var pendiente := ""
var nueva := false
var guardar_como := false
var agregar: Button
var guardar: Button
var idioma := OptionButton.new()
var en_uso := false

func _boton(fila: Container, texto: String, accion: Callable, icono: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.icon = EditorInterface.get_base_control().get_theme_icon(icono,"EditorIcons")
	UI.boton(b,"",texto==UI.local("Guardar"))
	b.pressed.connect(accion)
	fila.add_child(b)
	return b

func iniciar(p: EditorPlugin) -> void:
	plugin = p
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var barra := HFlowContainer.new()
	var cabecera := PanelContainer.new()
	cabecera.add_theme_stylebox_override("panel",UI.fondo(Color("20252d") if UI.oscuro() else Color("fafbfd")))
	add_child(cabecera)
	cabecera.add_child(barra)
	barra.add_theme_constant_override("h_separation",UI.px(6))
	UI.boton(selector)
	selector.tooltip_text = UI.local("Terreno activo")
	espacio.add_theme_constant_override("separation",UI.px(7))
	_boton(barra,UI.local("Nuevo"),_archivo.bind(true),"New")
	_boton(barra,UI.local("Abrir"),_archivo.bind(false),"Load")
	if ResourceLoader.exists(EJEMPLO):
		_boton(barra,UI.local("Ejemplo"),abrir.bind(EJEMPLO),"PackedScene")
	agregar = _boton(barra,UI.local("Añadir a escena"),_agregar,"Add")
	guardar = _boton(barra,UI.local("Guardar"),_guardar,"Save")
	selector.custom_minimum_size.x = 175*EditorInterface.get_editor_scale()
	selector.fit_to_longest_item = false
	selector.clip_text = true
	selector.item_selected.connect(_seleccionar)
	barra.add_child(selector)
	_boton(barra,UI.local("Centrar"),centrar,"CenterView")
	_boton(barra,UI.local("Superior"),_superior,"AxisY")
	UI.boton(idioma)
	idioma.add_item("Auto")
	idioma.add_item("Español")
	idioma.add_item("English")
	idioma.tooltip_text = "Idioma / Language"
	idioma.select(UI.preferencia())
	idioma.item_selected.connect(plugin._idioma)
	barra.add_child(idioma)
	espacio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(espacio)
	var fondo := PanelContainer.new()
	fondo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	espacio.add_child(fondo)
	lienzo.stretch = true
	lienzo.focus_mode = Control.FOCUS_ALL
	lienzo.mouse_default_cursor_shape = Control.CURSOR_CROSS
	lienzo.gui_input.connect(_entrada)
	lienzo.mouse_exited.connect(func():
		if en_uso: plugin._terminar())
	fondo.add_child(lienzo)
	vista.msaa_3d = Viewport.MSAA_2X
	vista.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	lienzo.add_child(vista)
	camara.cull_mask = 0xfffff
	camara.fov = 50
	camara.far = 1200
	vista.add_child(camara)
	camara.current = true
	mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mensaje.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mensaje.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mensaje.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mensaje.text = UI.local("No hay terrenos editables en esta escena.\n\nCreá uno con Nuevo o abrí una escena de terreno.")
	fondo.add_child(mensaje)
	estado.add_theme_font_size_override("font_size",UI.px(12))
	estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(estado)
	dialogo.access = EditorFileDialog.ACCESS_RESOURCES
	dialogo.file_selected.connect(_elegir_archivo)
	add_child(dialogo)
	plugin.scene_changed.connect(_cambio)
	EditorInterface.get_selection().selection_changed.connect(_lateral)
	get_tree().node_added.connect(_revisar)
	get_tree().node_removed.connect(_revisar)
	visibility_changed.connect(_visibilidad)
	_visibilidad.call_deferred()

func _visibilidad() -> void:
	if is_inside_tree() and is_instance_valid(plugin):
		activar.call_deferred(is_visible_in_tree())

func _archivo(crear: bool, guardar_actual := false) -> void:
	nueva = crear
	guardar_como = guardar_actual
	dialogo.file_mode = EditorFileDialog.FILE_MODE_SAVE_FILE if crear else EditorFileDialog.FILE_MODE_OPEN_FILE
	dialogo.filters = PackedStringArray(["*.tscn ; Escena de Godot"])
	dialogo.title = UI.local("Nuevo terreno") if crear else UI.local("Abrir escena con terreno")
	if guardar_actual: dialogo.title = UI.local("Guardar escena actual")
	dialogo.current_file = UI.local("Terreno")+".tscn" if crear else ""
	dialogo.popup_centered_ratio(.67)

func _elegir_archivo(ruta: String) -> void:
	if nueva:
		if not ruta.ends_with(".tscn"): ruta+=".tscn"
		if FileAccess.file_exists(ruta):
			estado.text = UI.local("Ese nombre ya existe. Elegí otro para el terreno nuevo.")
			return
		if guardar_como:
			EditorInterface.save_scene_as(ruta)
			return
		var raiz := Terreno.new()
		raiz.name = UI.local("Terreno")
		var escena := PackedScene.new()
		var error := escena.pack(raiz)
		raiz.free()
		if error!=OK or ResourceSaver.save(escena,ruta)!=OK:
			estado.text = UI.local("No se pudo guardar el terreno en ")+ruta
			return
		EditorInterface.get_resource_filesystem().scan()
	abrir(ruta)

func abrir(ruta: String) -> void:
	plugin._terminar()
	pendiente = ruta
	EditorInterface.open_scene_from_path(ruta)
	_reabrir.call_deferred()

func _reabrir() -> void:
	var raiz := EditorInterface.get_edited_scene_root()
	if pendiente.is_empty() or not raiz or raiz.scene_file_path!=pendiente: return
	pendiente = ""
	EditorInterface.set_main_screen_editor("Mossridge")
	actualizar()

func _guardar() -> void:
	plugin._terminar()
	var raiz := EditorInterface.get_edited_scene_root()
	if not raiz: return
	if raiz.scene_file_path.is_empty():
		_archivo(true,true)
		return
	var error := EditorInterface.save_scene()
	estado.text = UI.local("Guardado en ")+raiz.scene_file_path if error==OK else error_string(error)

func _agregar() -> void:
	var raiz := EditorInterface.get_edited_scene_root()
	if not raiz is Node3D: return
	var nodo := Terreno.new()
	nodo.name = UI.local("Terreno")
	if is_instance_valid(plugin.terreno):
		nodo.position = raiz.to_local(plugin.terreno.to_global(Vector3(Terreno.LADO,0,0)))
	var h := plugin.get_undo_redo()
	h.create_action(UI.local("Añadir terreno"),UndoRedo.MERGE_DISABLE,raiz)
	h.add_do_method(raiz,"add_child",nodo,true)
	h.add_do_method(nodo,"set_owner",raiz)
	h.add_do_reference(nodo)
	h.add_undo_method(raiz,"remove_child",nodo)
	h.commit_action()
	actualizar(nodo)

func _cambio(_raiz: Node) -> void:
	if not pendiente.is_empty(): _reabrir.call_deferred()
	elif en_uso: actualizar.call_deferred()
	else: _lateral.call_deferred()

var revisando := false
func _revisar(nodo: Node) -> void:
	if en_uso and nodo is Terreno and not revisando:
		revisando = true
		_comprobar.call_deferred()

func _comprobar() -> void:
	revisando = false
	if not en_uso: return
	var raiz := EditorInterface.get_edited_scene_root()
	if _buscar(raiz)!=terrenos: actualizar()

func _buscar(raiz: Node) -> Array[Node]:
	var lista: Array[Node] = []
	if raiz:
		if raiz is Terreno: lista.append(raiz)
		for n in raiz.find_children("*","Node3D",true,false):
			if n is Terreno and n.owner==raiz: lista.append(n)
	return lista

func _lateral() -> void:
	if en_uso: return
	var nodos := EditorInterface.get_selection().get_selected_nodes()
	var t: Node = nodos[0] if nodos.size()==1 and nodos[0] is Terreno else null
	plugin._edit(t)
	plugin.lateral.visible = t!=null
	plugin.panel.visible = t!=null

func activar(on: bool) -> void:
	if not is_inside_tree() or not is_instance_valid(plugin) or en_uso==on: return
	en_uso = on
	plugin._terminar()
	if on:
		plugin.lateral.hide()
		if plugin.panel.get_parent()!=espacio: plugin.panel.reparent(espacio,false)
		espacio.move_child(plugin.panel,0)
		actualizar()
	else:
		vista.world_3d = null
		if plugin.panel.get_parent()!=plugin.lateral: plugin.panel.reparent(plugin.lateral,false)
		_lateral()

func actualizar(preferido: Node = null) -> void:
	if not en_uso: return
	var raiz := EditorInterface.get_edited_scene_root()
	terrenos = _buscar(raiz)
	selector.clear()
	var elegido := 0
	for i in terrenos.size():
		var n := terrenos[i]
		selector.add_item(str(n.name) if n==raiz else str(raiz.get_path_to(n)))
		if n==preferido or (not preferido and n==plugin.terreno): elegido=i
	agregar.disabled = not raiz is Node3D
	guardar.disabled = terrenos.is_empty()
	selector.disabled = terrenos.is_empty()
	mensaje.visible = terrenos.is_empty()
	lienzo.visible = not terrenos.is_empty()
	plugin.panel.visible = not terrenos.is_empty()
	if terrenos.is_empty():
		plugin._edit(null)
		estado.text = UI.local("Nuevo crea una escena independiente. Añadir a escena inserta el terreno en la escena 3D actual.")
		return
	vista.world_3d = terrenos[elegido].get_world_3d()
	selector.select(elegido)
	_seleccionar(elegido)

func _seleccionar(i: int) -> void:
	plugin._edit(terrenos[i])
	centrar()
	estado.text = UI.local("Izquierdo para pintar  ·  Derecho para girar  ·  Central para desplazar  ·  Rueda para acercar")

func centrar() -> void:
	centro = Vector3.ZERO
	distancia = 38.
	giro = .27
	inclinacion = -.83
	_camara()

func _superior() -> void:
	inclinacion = -PI*.5
	giro = 0.
	_camara()

func _camara() -> void:
	if not is_instance_valid(plugin.terreno): return
	var t: Terreno = plugin.terreno
	centro.y = t.altura(Vector2(centro.x,centro.z))
	var rot := Basis(Vector3.UP,giro)*Basis(Vector3.RIGHT,inclinacion)
	camara.global_transform = Transform3D(t.global_basis.orthonormalized()*rot,t.to_global(centro+rot.z*distancia))

func _entrada(e: InputEvent) -> void:
	if not en_uso or not is_instance_valid(plugin.terreno): return
	if e is InputEventMouseButton and e.pressed:
		lienzo.grab_focus()
		if not e.ctrl_pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			distancia=clampf(distancia*(.85 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./.85),2.,420.)
			_camara()
			lienzo.accept_event()
			return
	if e is InputEventMouseMotion:
		if e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			giro -= e.relative.x*.006
			inclinacion = clampf(inclinacion-e.relative.y*.006,-PI*.5,-.09)
			_camara()
			return
		if e.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			centro -= Vector3(e.relative.x,0,e.relative.y).rotated(Vector3.UP,giro)*distancia/maxf(lienzo.size.y,1.)
			centro = centro.clamp(Vector3.ONE*-128.,Vector3.ONE*128.)
			_camara()
			return
	if plugin._pintar(camara,e)==EditorPlugin.AFTER_GUI_INPUT_STOP:
		lienzo.accept_event()
