class_name Tree3D
extends SubViewportContainer
## A real 3D Christmas tree that spins: the small one at the top left of the
## level (tiers appear as they are finished, the rest are ghosts) and the big
## one on the win panel. Tiers are cones wrapped in art/tree_needles*.png, the
## ornaments are the colours the player threw, a garland of lights blinks and a
## star sits on top once the tree is complete.

const NEEDLES := {"forest": "tree_needles", "gingerbread": "tree_needles_gingerbread",
	"ice": "tree_needles_ice", "workshop": "tree_needles_workshop", "square": "tree_needles_square"}
const SEG := 40

var spin_speed := 0.6  # radians per second
var show_lights := true
var bare := false  # every tier in needles, no ornaments or lights: the tree before the level

var _cam: Camera3D
var _vp: SubViewport
var _pivot: Node3D
var _tiers_root: Node3D
var _star: Sprite3D
var _lights: Array = []  # [Sprite3D, phase]
var _level: Dictionary = {}
var _done_count := -1
var _t := 0.0


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.8, 0.95)
	e.ambient_light_energy = 0.7
	env.environment = e
	_vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.light_energy = 1.25
	sun.rotation = Vector3(deg_to_rad(-35), deg_to_rad(-40), 0)
	_vp.add_child(sun)
	_cam = Camera3D.new()
	_cam.fov = 30.0
	_cam.position = Vector3(0, 3.2, 10.2)  # frames the pot up to the star
	_cam.rotation.x = deg_to_rad(-4)
	_vp.add_child(_cam)
	_pivot = Node3D.new()
	_vp.add_child(_pivot)
	_build_static()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	_pivot.rotation.y += spin_speed * delta
	for l in _lights:
		var s: Sprite3D = l[0]
		var k: float = 0.55 + 0.45 * sin(_t * 3.0 + l[1])
		s.modulate = Color(1, 1, 1, k)
	if _star and _star.visible:
		_star.scale = Vector3.ONE * (1.0 + 0.06 * sin(_t * 4.0))


## Shows a level's tree with `done` finished tiers (each an Array of ornament
## colours). Only rebuilds when something changed; a newly finished tier pops in.
func show_tree(level: Dictionary, done: Array, complete := false) -> void:
	var same_level: bool = not _level.is_empty() and _level.get("index", -1) == level.get("index", -2) \
		and _level.get("tiers", []).size() == level.get("tiers", []).size()
	var popped: bool = same_level and done.size() == _done_count + 1
	if same_level and done.size() == _done_count and _star.visible == complete:
		return
	_level = level
	_done_count = done.size()
	_build_tiers(done)
	_star.visible = complete
	if popped and done.size() > 0:
		var node: Node3D = _tiers_root.get_child(done.size() - 1)
		node.scale = Vector3.ONE * 1.35
		var tw := create_tween()
		tw.tween_property(node, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Lends the 3D world to another camera (the level-start intro): the tree is
## drawn off screen into a viewport of this size and stops spinning. Returns
## the viewport; the caller adds its own camera, ground and lights to it.
func detach_view(px: Vector2i) -> SubViewport:
	stretch = false
	spin_speed = 0.0
	self_modulate.a = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vp.size = px
	_vp.transparent_bg = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_cam.current = false
	return _vp


func pivot() -> Node3D:
	return _pivot


# ------------------------------------------------------------------ building

func _build_static() -> void:
	# a red bucket and the trunk
	var pot := MeshInstance3D.new()
	pot.mesh = _frustum(0.62, 0.5, 0.55, 0.0, 1.0, true)
	pot.material_override = _mat("tree_pot", Color("c8333a"))
	_pivot.add_child(pot)
	var trunk := MeshInstance3D.new()
	trunk.mesh = _frustum(0.14, 0.2, 3.6, 0.5, 2.0, false)
	trunk.material_override = _mat("tree_bark", Color("7a4a26"))
	_pivot.add_child(trunk)
	_tiers_root = Node3D.new()
	_pivot.add_child(_tiers_root)
	_star = Sprite3D.new()
	_star.texture = Art.tex("tree_star")
	_star.pixel_size = 0.0034
	_star.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_star.shaded = false
	# above the tip and drawn over the needles: at the tip the cone hid half of it
	_star.position = Vector3(0, 4.42, 0)
	_star.no_depth_test = true
	_star.render_priority = 10
	_star.visible = false
	_vp.add_child(_star)  # not on the pivot: a billboard anyway


func _build_tiers(done: Array) -> void:
	for c in _tiers_root.get_children():
		c.queue_free()
	_lights.clear()
	var n: int = maxi(_level.get("tiers", []).size(), 1)
	var theme: String = _level.get("theme", "forest")
	var needles := _mat(NEEDLES.get(theme, "tree_needles"), Color("2f7d4a"), true)
	var ghost := _mat(NEEDLES.get(theme, "tree_needles"), Color("2f7d4a"), true)
	ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost.albedo_color = Color(0.8, 0.92, 1.0, 0.38)
	ghost.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + int(_level.get("index", 0))
	# tiers from the bottom up: wide skirts that overlap like a real fir
	var y0 := 0.75
	var top := 4.05
	var h := (top - y0) / (n * 0.78 + 0.22)
	for i in n:
		var node := Node3D.new()
		var yb := y0 + i * h * 0.78
		var yt := yb + h * 1.25
		var rb := 1.55 * (1.0 - 0.62 * float(i) / maxf(n, 2))
		var rt := 0.12
		node.position.y = yb
		var cone := MeshInstance3D.new()
		cone.mesh = _frustum(rt, rb, yt - yb, 0.0, 3.0, false)
		var finished := bare or i < done.size()
		cone.material_override = needles if finished else ghost
		node.add_child(cone)
		_tiers_root.add_child(node)
		if not finished or bare:
			continue
		var colors: Array = done[i]
		var count := clampi(colors.size(), 3, 14)
		for k in count:
			var a := TAU * k / count + rng.randf_range(-0.2, 0.2)
			var v := rng.randf_range(0.35, 0.85)  # 0 top of the tier .. 1 bottom edge
			var y := (yt - yb) * (1.0 - v)
			var r := lerpf(rt, rb, v) + 0.05
			var ball := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.11
			sm.height = 0.22
			sm.radial_segments = 16
			sm.rings = 8
			ball.mesh = sm
			var bm := StandardMaterial3D.new()
			bm.albedo_color = colors[k % colors.size()] if not colors.is_empty() else Color("e8333a")
			bm.metallic = 0.35
			bm.roughness = 0.22
			bm.metallic_specular = 0.8
			ball.material_override = bm
			ball.position = Vector3(cos(a) * r, y, sin(a) * r)
			node.add_child(ball)
		if show_lights and Art.tex("tree_light"):
			for k in 10:
				var a2 := TAU * k / 10.0 + i * 0.7
				var v2 := 0.25 + 0.6 * float(k) / 10.0
				var light := Sprite3D.new()
				light.texture = Art.tex("tree_light")
				light.pixel_size = 0.0045
				light.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				light.shaded = false
				light.no_depth_test = false
				light.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
				light.position = Vector3(cos(a2), 0, sin(a2)) * (lerpf(rt, rb, v2) + 0.07) + Vector3(0, (yt - yb) * (1.0 - v2), 0)
				node.add_child(light)
				_lights.append([light, rng.randf() * TAU])


func _mat(tex_name: String, fallback: Color, needles := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var tex := Art.tex(tex_name)
	if tex:
		m.albedo_texture = tex
	else:
		m.albedo_color = fallback
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if needles:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.45
	return m


## A cone frustum's side wall (and optionally a bottom cap): u wraps around
## u_repeat times, v runs from the top edge (0) to the bottom edge (1).
static func _frustum(r_top: float, r_bot: float, height: float, y_base: float, u_repeat: float, cap: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var slope := Vector2(height, r_bot - r_top).normalized()
	for s in SEG:
		var a0 := TAU * s / SEG
		var a1 := TAU * (s + 1) / SEG
		var u0 := u_repeat * s / SEG
		var u1 := u_repeat * (s + 1) / SEG
		var pts := [
			[Vector3(cos(a0) * r_top, y_base + height, sin(a0) * r_top), Vector2(u0, 0), a0],
			[Vector3(cos(a1) * r_top, y_base + height, sin(a1) * r_top), Vector2(u1, 0), a1],
			[Vector3(cos(a1) * r_bot, y_base, sin(a1) * r_bot), Vector2(u1, 1), a1],
			[Vector3(cos(a0) * r_bot, y_base, sin(a0) * r_bot), Vector2(u0, 1), a0],
		]
		for idx in [0, 2, 1, 0, 3, 2]:
			var p: Array = pts[idx]
			var ang: float = p[2]
			st.set_normal(Vector3(cos(ang) * slope.x, slope.y, sin(ang) * slope.x))
			st.set_uv(p[1])
			st.add_vertex(p[0])
		if cap:
			st.set_normal(Vector3.DOWN)
			st.set_uv(Vector2(0.5, 1))
			for v in [Vector3(0, y_base, 0), Vector3(cos(a0) * r_bot, y_base, sin(a0) * r_bot), Vector3(cos(a1) * r_bot, y_base, sin(a1) * r_bot)]:
				st.add_vertex(v)
	return st.commit()
