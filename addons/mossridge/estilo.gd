@tool
extends RefCounted

# Contornos de 24 unidades, rasterizados a la escala del editor.
const ICONOS = {
	"Elevar":["84bfff","M2 19Q6 19 9 14T15 14Q18 19 22 19M12 11V2M8 6L12 2 16 6"],
	"Hundir":["84bfff","M2 14Q6 14 9 19T15 19Q18 14 22 14M12 2V12M8 8L12 12 16 8"],
	"Suavizar":["84bfff","M2 9Q7 3 12 9T22 9M2 16Q7 10 12 16T22 16"],
	"Aplanar":["84bfff","M3 16H21M5 20H19M12 2V12M8 8L12 12 16 8"],
	"Prado":["abd882","M2 19Q9 9 22 16M2 13Q7 11 12 14M12 9A3 3 0 1 1 18 9M15 2V1M9 5L8 4M21 5L22 4"],
	"Tierra":["edb785","M2 8L12 3 22 8 12 13ZM2 12L12 17 22 12M2 16L12 21 22 16"],
	"Roca":["c5bedc","M2 17L6 7 14 3 20 9 22 18 15 21 5 20ZM6 7L12 11 20 9M12 11L15 21"],
	"Pasto":["a0d975","M3 20H21M7 20Q6 13 2 9Q9 11 11 18Q9 9 15 3Q13 11 14 16Q16 10 22 9Q18 13 17 20"],
	"Agua":["62cef7","M12 2C10 6 5 10 5 14A7 7 0 0 0 19 14C19 10 14 6 12 2ZM8 14Q8 17 11 18"],
	"Vegetación":["67dca9","M12 2L5 11H8L3 18H21L16 11H19ZM12 18V22"],
	"Generar relieve":["69dabe","M2 19L10 4 15 13 18 8 23 19ZM7 10L10 12 13 10"],
	"Pintar terreno":["69dabe","M8 13L18 3Q21 1 21 5L12 16ZM8 13Q4 13 4 17L2 21Q12 22 12 16"],
	"Nuevo pincel":["69dabe","M12 5V19M5 12H19"],
	"Quitar":["f59c98","M3 6H21M9 6V3H15V6M6 6L7 21H17L18 6M10 10V17M14 10V17"],
	"Modelo":["88c4ff","M3 7L12 2 21 7V17L12 22 3 17ZM3 7L12 12 21 7M12 12V22"],
	"Listo":["69dabe","M3 12L9 18 21 5"]
}

static func px(n: float) -> int:
	return roundi(n*EditorInterface.get_editor_scale())

static func oscuro() -> bool:
	return EditorInterface.get_base_control().get_theme_color("font_color","Label").get_luminance()>.5

static func acento() -> Color:
	return Color("70dfc4") if oscuro() else Color("006952")

static func icono(nombre: String) -> Texture2D:
	var forma: Array = ICONOS[nombre]
	var color := Color(forma[0])
	if not oscuro(): color = color.darkened(.46)
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="20" height="20" viewBox="0 0 24 24"><path stroke="#%s" stroke-width="1.9" fill="none" stroke-linecap="round" stroke-linejoin="round" d="%s"/></svg>' % [color.to_html(false),forma[1]]
	var img := Image.new()
	img.load_svg_from_string(svg,EditorInterface.get_editor_scale())
	return ImageTexture.create_from_image(img)

static func fondo(color: Color, borde := Color.TRANSPARENT, margen := 9) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = color
	estilo.set_corner_radius_all(px(7))
	estilo.set_border_width_all(maxi(1,px(1)))
	estilo.border_color = color.lerp(Color(borde,1.),borde.a) if color.a==1. else borde
	estilo.content_margin_left = px(margen)
	estilo.content_margin_right = px(margen)
	estilo.content_margin_top = px(5)
	estilo.content_margin_bottom = px(5)
	return estilo

static func boton(b: Button, dibujo := "", principal := false) -> void:
	if not dibujo.is_empty(): b.icon = icono(dibujo)
	var base := Color("313842") if oscuro() else Color("edf1f5")
	var tinta := Color("f0f4fa") if oscuro() else Color("202937")
	var linea := Color(tinta,.09)
	var activo := fondo(base.lerp(acento(),.19),acento())
	b.custom_minimum_size.y = px(35)
	b.add_theme_constant_override("h_separation",px(7))
	b.add_theme_stylebox_override("normal",fondo(base.lerp(acento(),.12),Color(acento(),.45)) if principal else fondo(base,linea))
	b.add_theme_stylebox_override("hover",fondo(base.lerp(acento(),.10),Color(acento(),.65)))
	b.add_theme_stylebox_override("pressed",activo)
	b.add_theme_stylebox_override("hover_pressed",activo)
	b.add_theme_stylebox_override("disabled",fondo(Color(base,.45)))
	b.add_theme_color_override("font_color",acento() if principal else tinta)
	for estado in ["pressed","hover","hover_pressed"]:
		b.add_theme_color_override("font_"+estado+"_color",acento())
		b.add_theme_color_override("icon_"+estado+"_color",Color.WHITE)

static func encabezado(l: Label) -> void:
	l.add_theme_color_override("font_color",acento())
	l.add_theme_font_size_override("font_size",px(12))
	l.add_theme_font_override("font",EditorInterface.get_base_control().get_theme_font("bold","EditorFonts"))
	l.uppercase = true
	l.custom_minimum_size.y = px(24)
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM


const EN = {
	"Elevar": "Raise",
	"Hundir": "Lower",
	"Suavizar": "Smooth",
	"Aplanar": "Flatten",
	"Prado": "Meadow",
	"Tierra": "Soil",
	"Roca": "Rock",
	"Pasto": "Grass",
	"Agua": "Water",
	"Vegetación": "Vegetation",
	"Pintar terreno": "Paint terrain",
	"Relieve": "Sculpt",
	"Superficie y vegetación": "Surfaces and foliage",
	"Ajustes del pincel": "Brush settings",
	"Radio": "Radius",
	"Intensidad": "Strength",
	"Suavidad": "Softness",
	"Altura al aplanar": "Target height",
	"Arrastrá para pintar.\nMayús borra o invierte.\nCtrl + rueda cambia el radio.\nEsc cancela el trazo.": "Drag to paint.\nShift erases or reverses.\nCtrl + wheel adjusts radius.\nEsc cancels the stroke.",
	"Generación procedural": "Procedural terrain",
	"Semilla": "Seed",
	"Altura del ruido": "Amplitude",
	"Generar relieve": "Generate terrain",
	"Reemplaza las alturas y mantiene las capas pintadas. Se puede deshacer.": "Replace heights and keep painted layers. You can undo this.",
	"Abrir Terreno": "Open Mossridge",
	"Escribí un nombre para el pincel.": "Enter a brush name.",
	"Elegí una escena de modelo distinta del terreno.": "Choose a separate model scene.",
	"El modelo necesita una raíz 3D y no puede incluir terrenos.": "Use a 3D root without any terrain nodes.",
	"Cargá una escena 3D o una malla.": "Load a 3D scene or mesh.",
	"Ya hay un pincel con ese nombre. Elegí otro.": "That brush name is taken. Choose another.",
	"Añadir modelo": "Add model",
	"Quitar modelo": "Remove model",
	"Pintar modelos": "Paint models",
	"Terreno · ": "Terrain · ",
	"Nuevo pincel": "New brush",
	"Pintar varias": "Scatter instances",
	"Encajar en cuadrícula": "Snap to grid",
	"Giro aleatorio": "Random yaw",
	"Separación (m)": "Spacing (m)",
	"Escala": "Scale",
	"Giro (°)": "Yaw (°)",
	"Altura extra": "Height offset",
	"Quitar de la lista": "Remove from list",
	"Retirar del proyecto": "Remove from project",
	"¿Retirar «%s» del proyecto? Los trazos y modelos colocados se conservan.": "Remove “%s” from this project? Existing strokes and models will stay.",
	"Modelo 3D": "3D model",
	"Color del terreno": "Terrain color",
	"Elegí el color del pincel para este proyecto": "Select a brush color for this project",
	"Arrastrá una escena 3D o malla": "Drop a 3D scene or mesh here",
	"Elegir nodo de la escena": "Pick a scene node",
	"Guardar en el proyecto": "Save to project",
	"Nombre del pincel": "Brush name",
	"Añadir y seleccionar": "Add and select",
	"Elegí una escena instanciada o un MeshInstance3D. Para un grupo, guardalo primero como escena.": "Pick a scene instance or MeshInstance3D. Save groups as scenes first.",
	"Pinceles · ": "Brushes · ",
	"Predeterminado": "Default",
	" · Proyecto": " · Project",
	"Mayús borra el color y deja ver el terreno.": "Shift erases color to reveal the terrain.",
	"Mayús borra solo los modelos de la mezcla.": "Shift erases only models in this mix.",
	"Borrá primero sus instancias con Mayús.": "Erase instances with Shift first.",
	"%d instancia": "%d instance",
	"%d instancias": "%d instances",
	" · Mayús borra solo este modelo.": " · Shift erases this model only.",
	"No se pudo abrir la biblioteca del proyecto.": "Could not open the project library.",
	"No se pudo guardar la biblioteca del proyecto.": "Could not save the project library.",
	"Creá otro pincel de modelo para combinarlo.": "Create another model brush to mix.",
	"Marcá los modelos que querés combinar con el pincel activo.": "Check models to mix with the active brush.",
	"Mezclar modelos": "Mix models",
	"Mezclar modelos · %d": "Mix models · %d",
	"Terreno activo": "Active terrain",
	"Nuevo": "New",
	"Abrir": "Open",
	"Ejemplo": "Demo",
	"Añadir a escena": "Add to scene",
	"Guardar": "Save",
	"Centrar": "Center",
	"Superior": "Top",
	"No hay terrenos editables en esta escena.\n\nCreá uno con Nuevo o abrí una escena de terreno.": "No editable terrain in this scene.\n\nChoose New or open a terrain scene.",
	"Nuevo terreno": "New terrain",
	"Abrir escena con terreno": "Open terrain scene",
	"Guardar escena actual": "Save current scene",
	"Terreno": "Terrain",
	"Ese nombre ya existe. Elegí otro para el terreno nuevo.": "That name is taken. Pick another for the new terrain.",
	"No se pudo guardar el terreno en ": "Could not save terrain to ",
	"Guardado en ": "Saved to ",
	"Añadir terreno": "Add terrain",
	"Nuevo crea una escena independiente. Añadir a escena inserta el terreno en la escena 3D actual.": "New creates a separate scene. Add to scene inserts terrain in this 3D scene.",
	"Izquierdo para pintar  ·  Derecho para girar  ·  Central para desplazar  ·  Rueda para acercar": "Left drag to paint  ·  Right drag to orbit  ·  Middle drag to pan  ·  Scroll to zoom"
}

static func local(text: String) -> String:
	var opcion := preferencia()
	if opcion==1: return text
	if opcion==2: return EN.get(text,text)
	var language := str(TranslationServer.call("get_tool_locale")) if TranslationServer.has_method("get_tool_locale") else str(EditorInterface.get_editor_settings().get_setting("interface/editor/editor_language"))
	if language in ["auto","<null>",""]: language = "es" if EditorInterface.get_base_control().tr("Save")=="Guardar" else "en"
	return text if language.begins_with("es") else EN.get(text,text)

static func preferencia() -> int:
	return int(EditorInterface.get_editor_settings().get_project_metadata("mossridge","language",0))

static func traducir(texto: String) -> String:
	if EN.has(texto): return local(texto)
	var original = EN.find_key(texto)
	return local(original) if original!=null else texto

# Translate only plugin labels. Keep typed text, scene names and resources intact.
static func actualizar_idioma(nodo: Node) -> void:
	if nodo is Window or nodo is EditorResourcePicker or nodo is SubViewportContainer: return
	if nodo is Control:
		nodo.tooltip_text = traducir(nodo.tooltip_text)
	if nodo is OptionButton: return
	if nodo is Label or nodo is Button:
		nodo.text = traducir(nodo.text)
	if nodo is LineEdit:
		nodo.placeholder_text = traducir(nodo.placeholder_text)
	for hijo in nodo.get_children():
		actualizar_idioma(hijo)

