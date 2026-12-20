class_name ArchKit
extends RefCounted
## Kit, a multi-surface mesh builder, and the 2-D plan helpers the remaining procedural
## builders use. Front faces are CLOCKWISE; Kit.trin() emits (a, c, b) so callers can pass
## vertices counter-clockwise-as-seen-from-outside. Every material uses a normal map, so
## Kit.commit() generates tangents on every surface.

class Kit:
	extends RefCounted
	var _t: Dictionary = {}
	var _order: Array = []

	func s(key: String) -> SurfaceTool:
		if _t.has(key):
			return _t[key]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_t[key] = st
		_order.append(key)
		return st

	## a, b, c counter-clockwise as seen from OUTSIDE. Emitted reversed because Godot
	## front faces are clockwise.
	func trin(
		key: String, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, ua: Vector2, ub: Vector2, uc: Vector2
	) -> void:
		var st := s(key)
		st.set_normal(na)
		st.set_uv(ua)
		st.add_vertex(a)
		st.set_normal(nc)
		st.set_uv(uc)
		st.add_vertex(c)
		st.set_normal(nb)
		st.set_uv(ub)
		st.add_vertex(b)

	func tri(key: String, a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
		var n: Vector3 = (b - a).cross(c - a)
		if n.length_squared() < 1e-14:
			return
		n = n.normalized()
		trin(key, a, b, c, n, n, n, ua, ub, uc)

	func quad(key: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
		tri(key, a, b, c, ua, ub, uc)
		tri(key, a, c, d, ua, uc, ud)

	func quadn(
		key: String,
		a: Vector3,
		b: Vector3,
		c: Vector3,
		d: Vector3,
		na: Vector3,
		nb: Vector3,
		nc: Vector3,
		nd: Vector3,
		ua: Vector2,
		ub: Vector2,
		uc: Vector2,
		ud: Vector2
	) -> void:
		trin(key, a, b, c, na, nb, nc, ua, ub, uc)
		trin(key, a, c, d, na, nc, nd, ua, uc, ud)

	## Auto-UV planar quad: u runs a->b, v runs a->d, both in metres.
	func quadp(key: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, uo := Vector2.ZERO) -> void:
		var w: float = a.distance_to(b)
		var h: float = a.distance_to(d)
		var w2: float = d.distance_to(c)
		quad(key, a, b, c, d, uo, uo + Vector2(w, 0.0), uo + Vector2(w2, h), uo + Vector2(0.0, h))

	func box(key: String, xf: Transform3D, size: Vector3, uv_off := Vector2.ZERO) -> void:
		var hx: float = size.x * 0.5
		var hy: float = size.y * 0.5
		var hz: float = size.z * 0.5
		var p := func(x: float, y: float, z: float) -> Vector3: return xf * Vector3(x, y, z)
		var faces := [
			# each: 4 corners CCW from outside, plus uv axis pair
			[[Vector3(hx, -hy, hz), Vector3(hx, -hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz)], 2, 1],
			[[Vector3(-hx, -hy, -hz), Vector3(-hx, -hy, hz), Vector3(-hx, hy, hz), Vector3(-hx, hy, -hz)], 2, 1],
			[[Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, hy, -hz), Vector3(-hx, hy, -hz)], 0, 2],
			[[Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz), Vector3(-hx, -hy, hz)], 0, 2],
			[[Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz)], 0, 1],
			[[Vector3(hx, -hy, -hz), Vector3(-hx, -hy, -hz), Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz)], 0, 1],
		]
		for f in faces:
			var cs: Array = f[0]
			var ai: int = f[1]
			var bi: int = f[2]
			var uv: Array = []
			for cv in cs:
				var v: Vector3 = cv
				uv.append(Vector2(v[ai], v[bi]) + uv_off)
			quad(
				key,
				p.call(cs[0].x, cs[0].y, cs[0].z),
				p.call(cs[1].x, cs[1].y, cs[1].z),
				p.call(cs[2].x, cs[2].y, cs[2].z),
				p.call(cs[3].x, cs[3].y, cs[3].z),
				uv[0],
				uv[1],
				uv[2],
				uv[3]
			)

	## Side band between two matching closed loops (lo below, hi above). Flat shaded.
	func band(key: String, lo: Array, hi: Array, uo: float = 0.0) -> void:
		var n: int = lo.size()
		var u: float = uo
		for i in range(n):
			var j: int = (i + 1) % n
			var a: Vector3 = lo[i]
			var b: Vector3 = lo[j]
			var c: Vector3 = hi[j]
			var d: Vector3 = hi[i]
			var w: float = Vector2(b.x - a.x, b.z - a.z).length()
			var h0: float = d.y - a.y
			var h1: float = c.y - b.y
			quad(key, a, b, c, d, Vector2(u, 0.0), Vector2(u + w, 0.0), Vector2(u + w, h1), Vector2(u, h0))
			u += w

	## Smooth-shaded band; normals supplied per loop vertex.
	func band_n(key: String, lo: Array, hi: Array, nl: Array, nh: Array, v0: float, v1: float, uscale: float) -> void:
		var n: int = lo.size()
		var u: float = 0.0
		for i in range(n):
			var j: int = (i + 1) % n
			var w: float = lo[i].distance_to(lo[j])
			quadn(
				key,
				lo[i],
				lo[j],
				hi[j],
				hi[i],
				nl[i],
				nl[j],
				nh[j],
				nh[i],
				Vector2(u * uscale, v0),
				Vector2((u + w) * uscale, v0),
				Vector2((u + w) * uscale, v1),
				Vector2(u * uscale, v1)
			)
			u += w

	## Horizontal annulus between an outer and inner loop. up=true faces +Y.
	func annulus(key: String, outer: Array, inner: Array, up: bool) -> void:
		var n: int = outer.size()
		for i in range(n):
			var j: int = (i + 1) % n
			var a: Vector3 = outer[i]
			var b: Vector3 = outer[j]
			var c: Vector3 = inner[j]
			var d: Vector3 = inner[i]
			if up:
				quad(key, a, b, c, d, Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z), Vector2(d.x, d.z))
			else:
				quad(key, d, c, b, a, Vector2(d.x, d.z), Vector2(c.x, c.z), Vector2(b.x, b.z), Vector2(a.x, a.z))

	## Fan cap over a loop. up=true faces +Y, otherwise -Y.
	func cap(key: String, loop: Array, up: bool) -> void:
		var n: int = loop.size()
		if n < 3:
			return
		var ctr := Vector3.ZERO
		for v in loop:
			ctr += v
		ctr /= float(n)
		for i in range(n):
			var j: int = (i + 1) % n
			var a: Vector3 = loop[i]
			var b: Vector3 = loop[j]
			if up:
				tri(key, ctr, a, b, Vector2(ctr.x, ctr.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
			else:
				tri(key, ctr, b, a, Vector2(ctr.x, ctr.z), Vector2(b.x, b.z), Vector2(a.x, a.z))

	## Surface of revolution. profile is (radius, y) bottom to top.
	func lathe(
		key: String,
		profile: PackedVector2Array,
		sides: int,
		xf: Transform3D,
		smooth: bool = true,
		cap_bottom: bool = false,
		cap_top: bool = false
	) -> void:
		var m: int = profile.size()
		if m < 2:
			return
		var rmax: float = 0.0
		for p in profile:
			rmax = maxf(rmax, p.x)
		var rings: Array = []
		var norms: Array = []
		for li in range(m):
			var ring: Array = []
			var nr: Array = []
			var dr: float
			var dy: float
			if li == 0:
				dr = profile[1].x - profile[0].x
				dy = profile[1].y - profile[0].y
			elif li == m - 1:
				dr = profile[m - 1].x - profile[m - 2].x
				dy = profile[m - 1].y - profile[m - 2].y
			else:
				dr = profile[li + 1].x - profile[li - 1].x
				dy = profile[li + 1].y - profile[li - 1].y
			var n2 := Vector2(dy, -dr)
			if n2.length_squared() < 1e-12:
				n2 = Vector2(1.0, 0.0)
			n2 = n2.normalized()
			for i in range(sides):
				var th: float = TAU * float(i) / float(sides)
				var cs: float = cos(th)
				var sn: float = sin(th)
				ring.append(xf * Vector3(profile[li].x * cs, profile[li].y, -profile[li].x * sn))
				nr.append((xf.basis * Vector3(n2.x * cs, n2.y, -n2.x * sn)).normalized())
			rings.append(ring)
			norms.append(nr)
		var v: float = 0.0
		for li in range(m - 1):
			var seglen: float = Vector2(profile[li + 1].x - profile[li].x, profile[li + 1].y - profile[li].y).length()
			if smooth:
				band_n(key, rings[li], rings[li + 1], norms[li], norms[li + 1], v, v + seglen, 1.0)
			else:
				band(key, rings[li], rings[li + 1], v)
			v += seglen
		if cap_bottom:
			cap(key, rings[0], false)
		if cap_top:
			cap(key, rings[m - 1], true)

	func cyl(
		key: String,
		xf: Transform3D,
		r0: float,
		r1: float,
		h: float,
		sides: int,
		cap_bottom: bool = true,
		cap_top: bool = true,
		smooth: bool = true
	) -> void:
		var prof := PackedVector2Array([Vector2(r0, 0.0), Vector2(r1, h)])
		lathe(key, prof, sides, xf, smooth, cap_bottom, cap_top)

	## Poly-tube swept along a path. Good for ropes, withies and rough poles.
	func tube(key: String, path: Array, r: float, sides: int) -> void:
		if path.size() < 2:
			return
		var up := Vector3.UP
		var rings: Array = []
		var norms: Array = []
		for i in range(path.size()):
			var fwd: Vector3
			if i == 0:
				fwd = (path[1] - path[0])
			elif i == path.size() - 1:
				fwd = (path[i] - path[i - 1])
			else:
				fwd = (path[i + 1] - path[i - 1])
			if fwd.length_squared() < 1e-12:
				fwd = Vector3.FORWARD
			fwd = fwd.normalized()
			var ref: Vector3 = up if absf(fwd.dot(up)) < 0.94 else Vector3.RIGHT
			var sx: Vector3 = fwd.cross(ref).normalized()
			var sy: Vector3 = sx.cross(fwd).normalized()
			var ring: Array = []
			var nr: Array = []
			for j in range(sides):
				var th: float = TAU * float(j) / float(sides)
				var d: Vector3 = sx * cos(th) + sy * sin(th)
				ring.append(path[i] + d * r)
				nr.append(d)
			rings.append(ring)
			norms.append(nr)
		var v: float = 0.0
		for i in range(path.size() - 1):
			var l: float = path[i].distance_to(path[i + 1])
			band_n(key, rings[i], rings[i + 1], norms[i], norms[i + 1], v, v + l, 1.0)
			v += l
		cap(key, rings[0], false)
		cap(key, rings[rings.size() - 1], true)

	func commit() -> ArrayMesh:
		var mesh := ArrayMesh.new()
		for key in _order:
			var st: SurfaceTool = _t[key]
			st.generate_tangents()
			st.index()
			st.set_material(ArchMats.mat(key))
			st.commit(mesh)
		return mesh

	func node(nm: String) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.name = nm
		mi.mesh = commit()
		return mi


# ===========================================================================
# 2-D plan helpers. All loops CLOCKWISE in (x, z).
# ===========================================================================
static func signed_area(poly: Array) -> float:
	var a: float = 0.0
	var n: int = poly.size()
	for i in range(n):
		var p: Vector2 = poly[i]
		var q: Vector2 = poly[(i + 1) % n]
		a += p.x * q.y - q.x * p.y
	return a * 0.5


static func ensure_cw(poly: Array) -> Array:
	if signed_area(poly) > 0.0:
		poly.reverse()
	return poly


static func circle_poly(r: float, n: int, jitter: float = 0.0, rg: RandomNumberGenerator = null) -> Array:
	var out: Array = []
	for i in range(n):
		var th: float = TAU * float(i) / float(n)
		var rr: float = r
		if jitter > 0.0 and rg != null:
			rr += rg.randf_range(-jitter, jitter)
		out.append(Vector2(rr * cos(th), -rr * sin(th)))
	return out


static func rect_poly(hx: float, hz: float, per_side: int) -> Array:
	var corners := [Vector2(hx, -hz), Vector2(-hx, -hz), Vector2(-hx, hz), Vector2(hx, hz)]
	var out: Array = []
	for i in range(4):
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		for k in range(per_side):
			out.append(a.lerp(b, float(k) / float(per_side)))
	return ensure_cw(out)


static func inset_poly(poly: Array, t: float) -> Array:
	var n: int = poly.size()
	var out: Array = []
	for i in range(n):
		var p: Vector2 = poly[i]
		var pm: Vector2 = poly[(i - 1 + n) % n]
		var pn: Vector2 = poly[(i + 1) % n]
		var d0: Vector2 = (p - pm).normalized()
		var d1: Vector2 = (pn - p).normalized()
		var n0 := Vector2(d0.y, -d0.x)
		var n1 := Vector2(d1.y, -d1.x)
		var bis: Vector2 = n0 + n1
		if bis.length_squared() < 1e-9:
			bis = n1
		bis = bis.normalized()
		var k: float = maxf(0.35, bis.dot(n1))
		out.append(p + bis * (t / k))
	return out


static func scale_poly(poly: Array, s: float) -> Array:
	var out: Array = []
	for p in poly:
		out.append(p * s)
	return out


static func rot_poly(poly: Array, ang: float) -> Array:
	var out: Array = []
	var c: float = cos(ang)
	var s: float = sin(ang)
	for p in poly:
		out.append(Vector2(p.x * c - p.y * s, p.x * s + p.y * c))
	return out


static func loop3(poly: Array, y: float, xf: Transform3D = Transform3D.IDENTITY) -> Array:
	var out: Array = []
	for p in poly:
		out.append(xf * Vector3(p.x, y, p.y))
	return out
