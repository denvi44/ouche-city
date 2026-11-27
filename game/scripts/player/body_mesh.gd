class_name BodyMesh
## Carrosserie à arêtes chanfreinées : une boîte dont les 12 arêtes et les 8 coins sont taillés (rayon r), en facettes plates pour le cel-shading.
## Remplace les boîtes brutes des véhicules : les reflets accrochent les chanfreins, la silhouette n'a plus d'angles vifs.


static func rounded_box(size: Vector3, r: float) -> ArrayMesh:
	var h := size * 0.5
	r = clampf(r, 0.0, minf(h.x, minf(h.y, h.z)) - 0.004)
	var i := h - Vector3(r, r, r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, b: Vector3, c: Vector3) -> void:
		var n := (b - a).cross(c - a)
		if n.dot((a + b + c) / 3.0) > 0.0:      # sens horaire = face avant dans Godot : on oriente vers l'extérieur
			var t := b
			b = c
			c = t
		for v in [a, b, c]:
			st.add_vertex(v)
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		tri.call(a, b, c)
		tri.call(a, c, d)
	var s := [-1.0, 1.0]
	# Faces
	for sg in s:
		for u in s:
			pass
	for sg in s:
		quad.call(Vector3(sg * h.x, -i.y, -i.z), Vector3(sg * h.x, i.y, -i.z), Vector3(sg * h.x, i.y, i.z), Vector3(sg * h.x, -i.y, i.z))
		quad.call(Vector3(-i.x, sg * h.y, -i.z), Vector3(i.x, sg * h.y, -i.z), Vector3(i.x, sg * h.y, i.z), Vector3(-i.x, sg * h.y, i.z))
		quad.call(Vector3(-i.x, -i.y, sg * h.z), Vector3(i.x, -i.y, sg * h.z), Vector3(i.x, i.y, sg * h.z), Vector3(-i.x, i.y, sg * h.z))
	if r > 0.0:
		for a in s:
			for b in s:
				# arêtes parallèles à X, Y, Z
				quad.call(Vector3(-i.x, a * h.y, b * i.z), Vector3(i.x, a * h.y, b * i.z), Vector3(i.x, a * i.y, b * h.z), Vector3(-i.x, a * i.y, b * h.z))
				quad.call(Vector3(a * h.x, -i.y, b * i.z), Vector3(a * h.x, i.y, b * i.z), Vector3(a * i.x, i.y, b * h.z), Vector3(a * i.x, -i.y, b * h.z))
				quad.call(Vector3(a * h.x, b * i.y, -i.z), Vector3(a * h.x, b * i.y, i.z), Vector3(a * i.x, b * h.y, i.z), Vector3(a * i.x, b * h.y, -i.z))
				for c in s:
					tri.call(Vector3(a * h.x, b * i.y, c * i.z), Vector3(a * i.x, b * h.y, c * i.z), Vector3(a * i.x, b * i.y, c * h.z))
	st.generate_normals()
	return st.commit()
