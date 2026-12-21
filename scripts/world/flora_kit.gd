class_name FloraKit
extends RefCounted
## Shared geometry for the flora builders: tapered tubes (trunks, limbs, culms), the
## recursive limb, a card-only crown shell and a parametric trunk. `s` is always a
## TreeBuilder.Surf taken untyped, because TreeBuilder references this file and a
## class_name cycle is a parse error.


## A tapered tube through `pts`. Frames are propagated (each ring reuses the previous
## ring's U axis, re-orthogonalised) so a curved branch does not corkscrew its bark.
static func tube(
	s,
	pts: PackedVector3Array,
	radii: PackedFloat32Array,
	flex: PackedFloat32Array,
	ao: PackedFloat32Array,
	sides: int,
	v_scale: float,
	flute: float,
	flute_phase: float
) -> void:
	var count := pts.size()
	if count < 2:
		return
	var rings: Array[PackedInt32Array] = []
	var u_axis := Vector3.RIGHT
	var run := 0.0
	var circ: float = maxf(radii[0], 0.02) * TAU
	var u_rep: float = maxf(1.0, roundf(circ / 2.2))

	for i in range(count):
		var fwd: Vector3
		if i == 0:
			fwd = (pts[1] - pts[0])
		elif i == count - 1:
			fwd = (pts[i] - pts[i - 1])
		else:
			fwd = (pts[i + 1] - pts[i - 1])
		if fwd.length_squared() < 1e-8:
			fwd = Vector3.UP
		fwd = fwd.normalized()
		if i > 0:
			run += pts[i].distance_to(pts[i - 1])
		# Re-orthogonalise the carried axis against the new forward direction.
		var u := u_axis - fwd * u_axis.dot(fwd)
		if u.length_squared() < 1e-6:
			u = (Vector3.RIGHT - fwd * fwd.x)
			if u.length_squared() < 1e-6:
				u = Vector3.FORWARD
		u = u.normalized()
		u_axis = u
		var w := fwd.cross(u).normalized()  # u x w = fwd is what the winding assumes
		var ring := PackedInt32Array()
		var r: float = radii[i]
		for k in range(sides + 1):
			var th := TAU * float(k) / float(sides)
			var rad := (cos(th) * u + sin(th) * w).normalized()
			var rr: float = r * (1.0 + flute * (0.30 * cos(3.0 * th + flute_phase) + 0.16 * cos(7.0 * th)))
			var p := pts[i] + rad * rr
			var tan := -sin(th) * u + cos(th) * w
			var uvv := Vector2(u_rep * float(k) / float(sides), -run / v_scale)
			var col := Color(flex[i], ao[i], 0.5, 0.0)
			ring.push_back(s.vert(p, rad, tan, col, uvv))
		rings.append(ring)

	for i in range(count - 1):
		var lo := rings[i]
		var hi := rings[i + 1]
		for k in range(sides):
			var want: Vector3 = (s.v[lo[k]] + s.v[lo[k + 1]] + s.v[hi[k]] + s.v[hi[k + 1]]) * 0.25 - (pts[i] + pts[i + 1]) * 0.5
			if want.length_squared() < 1e-8:
				want = Vector3.UP
			s.quad(lo[k], hi[k], hi[k + 1], lo[k + 1], want)


# --- Recursive limb --------------------------------------------------------
static func limb(
	bark, rng: RandomNumberGenerator, p: Dictionary, start: Vector3, dir: Vector3, length: float, radius: float, depth: int, tips: Array
) -> void:
	var segs: int = maxi(2, int(p.segs) - depth)
	var sides: int = maxi(3, int(p.sides) - depth * 2)
	var pts := PackedVector3Array()
	var radii := PackedFloat32Array()
	var flex := PackedFloat32Array()
	var ao := PackedFloat32Array()
	var cur := start
	var d: Vector3 = dir.normalized()
	var f0: float = float(p.flex0) + float(depth) * float(p.flex_step)
	var f1: float = f0 + float(p.flex_span)

	for i in range(segs + 1):
		var t := float(i) / float(segs)
		pts.push_back(cur)
		radii.push_back(maxf(0.012, lerpf(radius, radius * float(p.tip), t)))
		flex.push_back(clampf(lerpf(f0, f1, t), 0.0, 1.0))
		ao.push_back(clampf(lerpf(float(p.ao0), 1.0, t), 0.0, 1.0))
		if i < segs:
			var step := length / float(segs)
			d = ((d + Vector3(rng.randf_range(-1.0, 1.0), float(p.grav), rng.randf_range(-1.0, 1.0)) * float(p.wobble)).normalized())
			cur += d * step

	tube(bark, pts, radii, flex, ao, sides, float(p.bark_v), float(p.flute) * 0.5, rng.randf() * TAU)

	if depth < int(p.max_depth):
		var n: int = int(p.children) - (1 if depth > 0 else 0)
		for k in range(maxi(1, n)):
			var frac := rng.randf_range(0.5, 0.98)
			var ix := clampi(int(frac * float(segs)), 1, segs)
			var origin := pts[ix]
			var ang := rng.randf() * TAU
			var out := Vector3(cos(ang), 0.0, sin(ang))
			var cd := (pts[ix] - pts[ix - 1]).normalized() * float(p.align) + out * (1.0 - float(p.align)) + Vector3.UP * float(p.child_up)
			if cd.length_squared() < 1e-6:
				cd = Vector3.UP
			limb(
				bark,
				rng,
				p,
				origin,
				cd.normalized(),
				length * float(p.child_len) * rng.randf_range(0.82, 1.14),
				radii[ix] * float(p.child_rad),
				depth + 1,
				tips
			)
	else:
		tips.push_back(pts[segs])
		if segs >= 3:
			tips.push_back(pts[segs - 1].lerp(pts[segs], 0.5))


## A trunk as a tapered, lightly wandering tube. `p`: h, base_r, top (radius ratio at the
## top), flare (buttress strength), wander, sides, bark_v, flute, rings.
## Returns the centreline so callers can hang limbs off it.
static func trunk(bark, rng: RandomNumberGenerator, p: Dictionary, lod: int) -> PackedVector3Array:
	var rings: int = int(p.rings) if lod == 0 else maxi(3, int(p.rings) / 2)
	var h: float = p.h
	var pts := PackedVector3Array()
	var radii := PackedFloat32Array()
	var flex := PackedFloat32Array()
	var ao := PackedFloat32Array()
	var drift := Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)) * float(p.wander)
	for i in range(rings):
		var t := float(i) / float(rings - 1)
		pts.push_back(
			(
				Vector3(sin(t * 2.6 + float(p.h)) * 0.12 * float(p.wander), lerpf(-0.5, h, t), cos(t * 2.0) * 0.1 * float(p.wander))
				+ drift * t * t
			)
		)
		var fl: float = 1.0 + float(p.flare) * pow(maxf(0.0, 1.0 - t * 4.5), 2.0)
		radii.push_back(float(p.base_r) * fl * lerpf(1.0, float(p.top), pow(t, 0.8)))
		flex.push_back(t * t * 0.1)
		ao.push_back(lerpf(0.5, 1.0, t))
	var sides: int = int(p.sides) if lod == 0 else maxi(4, int(p.sides) - 3)
	tube(bark, pts, radii, flex, ao, sides, float(p.bark_v), float(p.flute), rng.randf() * TAU)
	return pts


## Ellipsoid shell filled with leaf-cluster cards. `cfg` is a FloraCards cfg; `count` is
## the number of clusters. Same recipe as TreeBuilder._canopy_shell (sprigs on an
## ellipsoid, growing outward with gravity mixed in, baked AO falling with depth), but
## card-only, so the flora builders carry no dependency on the sprig code.
static func shell(
	leaf,
	rng: RandomNumberGenerator,
	hub: Vector3,
	rx: float,
	ry: float,
	count: int,
	cfg: Dictionary,
	thick: float,
	y_lift: float,
	droop: float
) -> void:
	var n: int = maxi(1, int(round(float(count) * float(cfg.get("count_mul", 1.0)))))
	for i in range(n):
		var d := Vector3(rng.randfn(0.0, 1.0), rng.randfn(0.0, 1.0) * 0.8 + y_lift, rng.randfn(0.0, 1.0))
		if d.length_squared() < 1e-6:
			d = Vector3.UP
		d = d.normalized()
		var rr: float = 1.0 - thick * pow(rng.randf(), 0.55)
		var p := hub + Vector3(d.x * rx, d.y * ry, d.z * rx) * rr
		var shell_n := Vector3(d.x / maxf(rx, 0.01), d.y / maxf(ry, 0.01), d.z / maxf(rx, 0.01)).normalized()
		var grow := (
			shell_n + Vector3.DOWN * droop + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.2, 0.2), rng.randf_range(-0.3, 0.3))
		)
		var ao: float = clampf(0.46 + 0.54 * (1.0 - (1.0 - rr) / maxf(thick, 0.01)) + d.y * 0.15, 0.0, 1.0)
		FloraCards.cluster(leaf, rng, p, grow, hub, cfg, clampf(0.85 + rng.randf_range(-0.08, 0.08), 0.0, 1.0), ao)
