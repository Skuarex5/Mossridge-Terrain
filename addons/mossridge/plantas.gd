extends RefCounted

static func mata() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var eje := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 3.0)
		var ancho := eje.cross(Vector3.UP) * 0.071
		var pie := eje * 0.052
		st.set_uv(Vector2(i * 0.5, 0))
		st.add_vertex(pie - ancho)
		st.add_vertex(pie + ancho)
		st.set_uv(Vector2(i * 0.5, 1))
		st.add_vertex(eje * 0.24 + Vector3.UP * [0.46, 0.61, 0.38][i])
	return st.commit()


static func arbol() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for piso in 4:
		var radio: float = [.28,1.52,1.29,.91][piso]
		var pie: float = [0.,1.15,2.03,3.12][piso]
		var alto: float = [4.2,3.7,4.55,5.38][piso]
		var color: Color = [Color("#715041"),Color("#294f42"),Color("#416752"),Color("#698849")][piso]
		for i in 7:
			var a := TAU*i/7.+piso*.52
			var b := a+TAU/7.
			var y1 := pie if piso==0 else pie+.19*sin(3.*a)
			var y2 := pie if piso==0 else pie+.19*sin(3.*b)
			st.set_color(color.lightened(.045*(1.+sin(a))))
			st.add_vertex(Vector3(cos(a)*radio,y1,sin(a)*radio))
			st.add_vertex(Vector3(cos(b)*radio,y2,sin(b)*radio))
			st.set_color(color.lightened(.18))
			st.add_vertex(Vector3(.12,alto,-.08))
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	return st.commit()
