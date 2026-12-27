# Mossridge Terrain para Godot 4.8

Abrí **Mossridge** en la barra superior de Godot o usá **Proyecto → Herramientas → Abrir Mossridge**. Si faltan ambos accesos, guardá tus cambios y reabrí el proyecto para que Godot cargue el complemento. Verificá que Mossridge Terrain esté activo en Proyecto → Ajustes del proyecto → Plugins.

En la barra superior elegí **Español**, **English** o **Auto**. La preferencia se guarda por proyecto. Los nodos nuevos se llaman **Terreno** en español y **Terrain** en inglés. Cambiar el idioma conserva los nombres existentes.

El panel encuentra los terrenos editables de la escena actual. Si hay varios, elegí uno en el desplegable. Podés seguir usando el panel lateral clásico al seleccionar el nodo en 3D.

- **Nuevo** crea un archivo de escena independiente con un terreno plano. Elegí un nombre nuevo. Para jugar en esa escena tendrás que añadir una cámara y un personaje.
- **Abrir** carga una escena .tscn. **Ejemplo** abre addons/mossridge/Valley.tscn si existe en el proyecto. F6 permite ver el valle desde la cámara de demostración.
- **Añadir a escena** inserta un terreno en la escena 3D actual. Si ya tenés uno seleccionado, el nuevo se coloca a su derecha. Se puede deshacer.
- **Guardar** guarda la escena completa. La vista del editor usa una cámara propia y no modifica la del juego.
- Girá con el botón derecho, desplazate con el central y acercate con la rueda. **Centrar** restablece la vista y **Superior** mira desde arriba.

Para otro proyecto copiá la carpeta addons/mossridge en la misma ruta y activá Mossridge Terrain en Proyecto → Ajustes del proyecto → Plugins. Agregá un nodo Terreno (Terrain en inglés) con el botón + del árbol de escena. Los terrenos nuevos empiezan planos.

## Pinceles permanentes por proyecto

En Prado, Tierra, Roca, Pasto, Agua o Vegetación pulsá **Nuevo pincel**. Elegí **Modelo 3D** o **Color del terreno**, dale un nombre único en esa categoría y pulsá **Añadir y seleccionar**. Los pinceles marcados con «Proyecto» se comparten entre todas las escenas de ese juego. La biblioteca se guarda automáticamente en `res://MossridgeBrushes/biblioteca.tres`. Incluí ese archivo y los recursos de los modelos al compartir el proyecto. **Retirar del proyecto** conserva la pintura y los modelos ya colocados en cada terreno.

Para pintar color, hacé clic en la muestra y elegí un tono. Ajustá radio, intensidad y suavidad. Todos los colores comparten una capa sobre la superficie. Mayús borra esa capa en la zona del pincel, conservando relieve, agua y vegetación. Usá **Predeterminado** para volver a las herramientas originales. Guardá la escena para conservar los trazos.

## Mezclar modelos en una pasada

Elegí un pincel de modelo y abrí **Mezclar modelos**. Marcá los pinceles adicionales, incluso de otras categorías. El modelo principal queda marcado. Para cambiarlo, elegí otro pincel en la lista principal. Las herramientas predeterminadas de pasto y vegetación son procedurales y los colores pintan una capa aparte. Para mezclarlos como objetos, creá pinceles de modelo con tus propias mallas o escenas.

Al marcar otro modelo se activa **Pintar varias**. Arrastrá para distribuirlos en orden aleatorio, usando cada uno una vez por ronda. El pincel principal define los ajustes comunes, incluida la separación. Si desactivás **Pintar varias**, cada clic coloca un modelo al azar. Mayús borra los modelos marcados dentro del radio. Deshacer revierte la pasada completa. La selección se recuerda mientras editás el mismo terreno y las colocaciones quedan guardadas con la escena.

## Pintar con tus modelos

1. En la pestaña Terreno elegí Vegetación, Roca, Agua, Tierra, Prado o Pasto. Cada categoría tiene su propia lista. Predeterminado recupera la herramienta original.
2. Pulsá **Nuevo pincel** y elegí **Modelo 3D**. Desmarcá **Guardar en el proyecto** si querés usarlo solo en el terreno actual. Arrastrá un archivo de escena 3D (.tscn, .scn, .glb o .gltf importado como escena) o una malla (.tres o .res). También podés usar **Elegir nodo de la escena**. Si elegís una instancia se usa su escena guardada. Si elegís un MeshInstance3D suelto se copia su malla con los materiales activos. Para conservar cambios locales, hijos o colisiones, guardá el conjunto como una escena 3D propia.
3. Escribí un nombre y pulsá **Añadir y seleccionar**. Un clic coloca una instancia. Para distribuir varias arrastrando, activá **Pintar varias**. Ajustá la separación, el giro, la escala y la altura del pivote. Los cambios solo afectan a las próximas colocaciones.
4. Mayús + arrastrar borra únicamente el pincel seleccionado dentro del radio. Si un modelo local queda vacío, podés quitarlo de la lista. Deshacer y rehacer se aplica a los trazos y a los cambios en la lista local.
5. Guardá con Ctrl + S. El terreno guarda los recursos, las posiciones y los ajustes del último trazo. Al esculpir, las instancias siguen la altura local. El origen del modelo se coloca sobre el suelo más la altura extra.

Para senderos y agua con piezas modulares, aplaná la superficie y activá la cuadrícula con una separación igual al lado de la pieza escalada. Desactivá el giro aleatorio. Estas piezas son objetos independientes y no se deforman siguiendo el suelo. Para pintar orillas continuas o tapar el pasto usá Agua → Predeterminado.

Las escenas generan instancias completas, incluidos sus scripts y colisiones. Usá escenas de utilería sin cámaras activas ni controladores de jugador. Para vegetación densa, preferí mallas simples, que se agrupan con MultiMesh por sector y no generan colisiones. Las instancias las administra el pincel y no se guardan como nodos editables individuales. Los ejemplos están en addons/mossridge/ejemplos.

## Pintar en 3D

Seleccioná el nodo en el árbol, activá Pintar terreno y arrastrá con el botón izquierdo. El anillo exterior indica el radio y el interior delimita el centro de mayor intensidad. Ctrl + rueda cambia el radio. Esc cancela el trazo. Deshacé y rehacé con los comandos habituales de Godot. Guardá la escena con Ctrl + S.

- Elevar y Hundir cambian la altura. Mayús invierte la dirección.
- Suavizar promedia alturas vecinas. Aplanar acerca la zona a la altura local indicada. Usá intensidad 1 para una plataforma.
- Prado, Tierra y Roca cambian el color del suelo. Mayús vuelve a Prado.
- Pasto y Vegetación en modo predeterminado pintan densidad. Mayús borra vegetación de la capa elegida. Para árboles conviene un radio de 5 m o más.
- Agua pinta la superficie y la espuma. Usá intensidad 1 para el centro y suavidad media para la orilla. Mayús borra el agua y recupera la vegetación oculta. Las intensidades bajas pueden requerir varias pasadas.
- Generar relieve reemplaza las alturas con ruido a partir de la semilla y la amplitud elegidas. Conserva la pintura. Probá una amplitud de 4 a 8 para colinas suaves.

Para un lago, aplaná el fondo y después pintá agua. Para un arroyo, suavizá el recorrido y pintá con un radio menor. Desde el inspector ajustá el viento, la corriente, los dos colores y el vector de dirección local X/Z. La corriente es común para todo el nodo.

## Alcance

Cada nodo ocupa 256 × 256 m, con sectores de 32 m, alturas cada metro y pintura cada medio metro. Conservá la escala en 1. El terreno genera colisión y niveles de detalle. El agua predeterminada sigue el relieve y permite caminar sobre ella. No simula profundidad ni natación. Los árboles predeterminados son decorativos. Los cambios de relieve y capas se guardan comprimidos dentro de la escena. No hace falta guardar mallas manualmente.
