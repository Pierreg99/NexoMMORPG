extends RefCounted
## Closed architectural meshes with metre-scale bevels and physical texture UVs.

static func face(surface: SurfaceTool, points: Array, interior: Vector3=Vector3.ZERO) -> void:
	var center := Vector3.ZERO
	for point in points:center += point
	center /= points.size()
	var normal: Vector3 = (points[2]-points[0]).cross(points[1]-points[0]).normalized()
	if normal.dot(center-interior)<0:
		points.reverse()
		normal = -normal
	for i in range(1,points.size()-1):
		for point in [points[0],points[i],points[i+1]]:
			surface.set_normal(normal)
			var uv := Vector2(point.x,point.z)
			if absf(normal.x)>.7:uv=Vector2(point.z,point.y)
			elif absf(normal.z)>.7:uv=Vector2(point.x,point.y)
			surface.set_uv(uv*.5)
			surface.add_vertex(point)

static func beveled_box(size: Vector3, bevel: float=.06) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := size*.5
	var b := minf(bevel,minf(half.x,minf(half.y,half.z))*.4)
	var rings: Array = []
	for data in [Vector2(-half.y,b),Vector2(-half.y+b,0),Vector2(half.y-b,0),Vector2(half.y,b)]:
		var x: float = half.x-data.y
		var z: float = half.z-data.y
		rings.append([Vector3(-x+b,data.x,-z),Vector3(x-b,data.x,-z),Vector3(x,data.x,-z+b),Vector3(x,data.x,z-b),Vector3(x-b,data.x,z),Vector3(-x+b,data.x,z),Vector3(-x,data.x,z-b),Vector3(-x,data.x,-z+b)])
	for row in range(3):
		for i in range(8):
			var j := (i+1)%8
			face(s,[rings[row][i],rings[row][j],rings[row+1][j],rings[row+1][i]])
	face(s,rings[0].duplicate())
	face(s,rings[3].duplicate())
	s.generate_tangents()
	return s.commit()

static func deck() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(12):
		var a := i*TAU/12+.012
		var b := (i+1)*TAU/12-.012
		# Keep the round deck inside the hexagonal support's 3.64 m apothem.
		var top: Array = [Vector3(cos(a),.08,sin(a)),Vector3(cos(a)*3.5,.08,sin(a)*3.5),Vector3(cos(b)*3.5,.08,sin(b)*3.5),Vector3(cos(b),.08,sin(b))]
		var lower: Array = []
		for point in top:lower.append(point-Vector3.UP*.08)
		var center := Vector3.ZERO
		for point in top:center+=point
		for point in lower:center+=point
		center/=8
		face(s,top.duplicate(),center)
		face(s,lower.duplicate(),center)
		for edge in range(4):
			var next := (edge+1)%4
			face(s,[top[edge],top[next],lower[next],lower[edge]],center)
	s.generate_tangents()
	return s.commit()
