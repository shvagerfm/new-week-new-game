class_name Intro
extends Node
## The level-start intro, drawn by Game while state == INTRO. A real 3D camera
## move over a 3D scene: the bare tree (Tree3D), and the level's background
## laid flat as the ground of a snowy plain.
##   0.0–1.4 s  front view, low behind the elf: he tosses an ornament up and
##              catches it, the bare tree stands ahead, sky and forest behind
##   1.4–3.8 s  the camera cranes up and tips down until it looks straight
##              down, the horizon slides away and the plain opens up
##   3.8–4.6 s  top view: it lands exactly on the game's 2D layout, the bare
##              tree turns into the first tier and the game starts
## The elf and the sack stay 2D (the same rig as in the game) but are pinned to
## their spots on the 3D ground, so they move and shrink with the camera.

const FRONT_END := 1.4
const CRANE_END := 3.8
const FOV := 40.0
const PXU := 106.67  # screen pixels per world unit on the ground in the final top view

var crane := 0.0  # 0 front .. 1 top, eased (the elf reads it to calm his toss)

var g: Game
var _tree: Tree3D
var _vp: SubViewport
var _cam: Camera3D
var _env: Environment
var _height := 16.0  # the camera's final height, set from the screen size
var _sky_col := Color("9fb6dd")  # the fog: the colour of the sky at the horizon
var _fog := 0.02  # fog density at the start; less indoors
var _ground_is_bg := false  # the 3D ground is the level's own background picture


static func available() -> bool:
	return Art.tex("tree_needles") != null and Art.tex("elf_top_body") != null \
		and Art.tex("elf_top_head") != null


func setup(game: Game) -> void:
	g = game
	g._layout(g.t)  # g.center: where the tree will stand
	var size := g.get_viewport_rect().size
	_height = size.y / (2.0 * PXU * tan(deg_to_rad(FOV) * 0.5))
	_tree = Tree3D.new()
	_tree.bare = true
	_tree.show_lights = false
	add_child(_tree)
	_tree.show_tree(g.level, [], false)
	_vp = _tree.detach_view(Vector2i(size))
	_tree.pivot().position = _to_world(g.center)
	_cam = Camera3D.new()
	_cam.fov = FOV
	_cam.far = 400.0
	_vp.add_child(_cam)
	_cam.make_current()
	for c in _vp.get_children():
		if c is WorldEnvironment:
			_env = (c as WorldEnvironment).environment
	var sky := _world_tex("intro/sky_", "intro/front_sky")
	if sky:
		var img := sky.get_image()
		if img:
			if img.is_compressed():
				img.decompress()
			img = img.get_region(Rect2i(0, img.get_height() - 8, img.get_width(), 8))
			img.resize(1, 1, Image.INTERPOLATE_BILINEAR)
			_sky_col = img.get_pixel(0, 0).lerp(Color.WHITE, 0.15)
	if g.level.get("theme", "") == "workshop":
		_fog = 0.006
	if _env:
		_env.fog_enabled = true
		_env.fog_light_color = _sky_col
		_env.fog_density = 0.03
	_build_ground(size)
	_place_camera(0.0)


## Screen point of the final top view -> point on the ground.
func _to_world(p: Vector2) -> Vector3:
	var size := g.get_viewport_rect().size
	return Vector3((p.x - size.x * 0.5) / PXU, 0.0, (p.y - size.y * 0.5) / PXU)


func _build_ground(size: Vector2) -> void:
	# only top-down pictures can lie on the ground; the other worlds' backgrounds
	# are painted from the front, so the forest clearing stands in for them
	var theme_name: String = g.level.get("theme", "forest")
	var tex := Art.tex("intro/bg_top_" + theme_name)
	if tex == null:
		tex = Art.tex("intro/bg_top_forest")
	_ground_is_bg = tex != null and tex == Art.tex("intro/bg_top_" + theme_name)
	# The level's picture, laid on the ground exactly where the final top view
	# frames it, with a plain of its colour beyond, out to the horizon.
	# Outdoors a ring of copies goes round it (their fir trees at the edges join
	# up into a forest). The workshop is one room: no copies, its picture fades
	# at the rim into a wooden floor of the colour of its edges.
	var tile := size / PXU
	var indoor: bool = g.level.get("theme", "") == "workshop"
	var snow := Color("dfe8f6")
	if tex:
		var img := tex.get_image()
		if img:
			if img.is_compressed():
				img.decompress()
			if indoor:
				snow = _edge_colour(img)
			else:
				img.resize(1, 1, Image.INTERPOLATE_BILINEAR)
				snow = img.get_pixel(0, 0)
	var plain := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	plain.mesh = pm
	if indoor and tex:
		pm.size = tile
		var sm := ShaderMaterial.new()
		sm.shader = _rim_shader()
		sm.set_shader_parameter("tex", tex)
		sm.set_shader_parameter("rim", snow)
		sm.set_shader_parameter("width", Vector2(0.06, 0.06 * tile.x / tile.y))
		plain.material_override = sm
	else:
		var n := 3  # odd: one tile stays centred on the screen
		pm.size = tile * n
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if tex:
			mat.albedo_texture = tex
		else:
			mat.albedo_color = snow
		mat.texture_repeat = true
		mat.uv1_scale = Vector3(n, n, 1)
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		plain.material_override = mat
	_vp.add_child(plain)
	var far := MeshInstance3D.new()
	var fm := PlaneMesh.new()
	fm.size = Vector2(600, 600)
	far.mesh = fm
	far.position.y = -0.02
	var mat2 := StandardMaterial3D.new()
	mat2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat2.albedo_color = snow
	far.material_override = mat2
	_vp.add_child(far)


## Unshaded picture that fades into a flat colour over its outer rim.
static func _rim_shader() -> Shader:
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 rim : source_color;
uniform vec2 width = vec2(0.05);
void fragment() {
	vec2 d = min(UV, 1.0 - UV) / width;
	float k = smoothstep(0.0, 1.0, min(d.x, d.y));
	ALBEDO = mix(rim.rgb, texture(tex, UV).rgb, k);
}
"""
	return sh


## The average colour of a picture's outer rim (a few pixels deep).
static func _edge_colour(img: Image) -> Color:
	var w := img.get_width()
	var h := img.get_height()
	var sum := Color(0, 0, 0, 0)
	var cnt := 0
	var step := maxi(1, mini(w, h) / 64)
	for d in [2, 6]:
		for x in range(0, w, step):
			sum += img.get_pixel(x, d) + img.get_pixel(x, h - 1 - d)
			cnt += 2
		for y in range(0, h, step):
			sum += img.get_pixel(d, y) + img.get_pixel(w - 1 - d, y)
			cnt += 2
	return Color(sum.r / cnt, sum.g / cnt, sum.b / cnt)


## t: 0 front .. 1 top. The camera hangs on a crane: it circles up around a
## target point that slides from the middle of the tree down to the ground.
func _place_camera(t: float) -> void:
	var tree_at := _tree.pivot().position
	var t0 := Vector3(tree_at.x, 1.8, tree_at.z)
	var target := t0.lerp(Vector3.ZERO, t)
	# from far back with a long lens (the elf is not much bigger than the tree)
	# to straight overhead with the game's wider one
	var d := lerpf(20.0, _height, t)
	var th := lerpf(deg_to_rad(3.0), PI * 0.5, t)
	_cam.fov = lerpf(24.0, FOV, t)
	# a little to the right at first, so the elf stands off to the side of the tree
	var pos := target + d * Vector3(0.0, sin(th), cos(th)) + Vector3(0.7 * (1.0 - t), 0.0, 0.0)
	var up := Vector3(0.0, cos(th), -sin(th))
	_cam.global_transform = Transform3D(Basis.looking_at(target - pos, up), pos)
	if _env:
		_env.fog_density = _fog * pow(1.0 - t, 2.0)


## Where a game-screen point on the ground is now, and how much bigger things
## look there than in the final top view.
func _project(p: Vector2) -> Array:
	var w := _to_world(p)
	if _cam.is_position_behind(w):
		return [p, 1.0]
	var s := _cam.unproject_position(w)
	var s2 := _cam.unproject_position(w + Vector3(0.5, 0.0, 0.0))
	return [s, (s2 - s).length() / (0.5 * PXU)]


func _pin(p: Vector2) -> Transform2D:
	var pr := _project(p)
	var k: float = pr[1]
	return Transform2D(0.0, Vector2(k, k), 0.0, pr[0] - p * k)


func draw(vp: Vector2, theme: Dictionary) -> void:
	var it := g.intro_t
	crane = smoothstep(FRONT_END, CRANE_END, it)
	_tree.pivot().position = _to_world(g.center)
	# ease the crane in and out a second time: the move starts and lands softly
	var c := crane * crane * (3.0 - 2.0 * crane)
	var settle := smoothstep(CRANE_END, Game.INTRO_LEN, it)
	_place_camera(c)

	# ---- sky and the forest on the horizon, behind the 3D ground
	var horizon := vp.y * 0.5
	var far := Vector3(0.0, 0.0, -250.0)
	if not _cam.is_position_behind(far):
		horizon = _cam.unproject_position(far).y
	else:
		horizon = -vp.y
	if horizon > 0.0:
		_sky(vp, horizon)
	# ---- the 3D scene: ground and the bare tree
	g.draw_texture_rect(_vp.get_texture(), Rect2(Vector2.ZERO, vp), false)
	# ---- landing: the game's own picture takes over, the bare tree becomes tier 1
	if settle > 0.0:
		# the same picture as the 3D ground under it, or a crossfade into the
		# level's own world
		var bg_a := 1.0 if _ground_is_bg else smoothstep(0.0, 0.8, settle)
		_cover(vp, theme, bg_a)
		g._alpha = smoothstep(0.0, 0.8, settle)
		var sc := lerpf(0.85, 1.0, settle)
		g._xf = Transform2D(0.0, Vector2(sc, sc), 0.0, g.center * (1.0 - sc))
		g.draw_set_transform_matrix(g._xf)
		g._draw_tier(theme, g.center, g.radius)
		g._xf = Transform2D.IDENTITY
		g.draw_set_transform(Vector2.ZERO)
		g._alpha = 1.0
		# the 3D tree fades over the tier as it goes
		g.draw_texture_rect(_vp.get_texture(), Rect2(Vector2.ZERO, vp), false, Color(1, 1, 1, 1.0 - smoothstep(0.0, 0.7, settle)))
	# ---- the elf and his sack, pinned to the ground
	g.toss_t = it
	var feet := g.elf_pos()
	g._view = _pin(g.sack_pos())
	g._draw_sack()
	g._view = _pin(feet)
	g._hand = Vector2.INF
	g._draw_elf_rig()
	g._view = Transform2D.IDENTITY
	# ---- falling snow over everything, streaking as the camera moves
	var streak := sin(c * PI) * 26.0
	for s in g.snow:
		var p := Vector2(fposmod(s.x * vp.x + sin(g.t * 0.6 + s.y * 9.0) * 20.0, vp.x),
			fposmod(s.y * vp.y + g.t * 40.0 * s.z - c * 900.0 * s.z, vp.y))
		if streak > 1.0:
			g.draw_line(p, p + Vector2(0, streak * s.z), Color(1, 1, 1, 0.3 * s.z), (2.0 + 2.0 * s.z) * 1.4)
		g.draw_circle(p, 2.0 + 2.0 * s.z, Color(1, 1, 1, 0.55 * s.z))


## The game's background, with an alpha.
func _cover(vp: Vector2, theme: Dictionary, a: float) -> void:
	var theme_name: String = g.level.get("theme", "forest")
	var bg := Art.tex("intro/bg_top_" + theme_name)
	if bg == null:
		bg = Art.tex("bg_" + theme_name)
	if bg == null:
		if a >= 1.0:
			g._draw_background(vp, theme)
		return
	var sc := maxf(vp.x / bg.get_width(), vp.y / bg.get_height())
	var sz := Vector2(bg.get_width(), bg.get_height()) * sc
	g.draw_texture_rect(bg, Rect2((vp - sz) * 0.5, sz), false, Color(1, 1, 1, a))


## The night sky down to the horizon line, and the dark forest standing on it.
func _sky(vp: Vector2, horizon: float) -> void:
	var sky := _world_tex("intro/sky_", "intro/front_sky")
	if sky:
		var w := vp.x
		var h := sky.get_height() * (w / sky.get_width())
		# the sky's lighter bottom edge sits on the horizon
		g.draw_texture_rect(sky, Rect2(0.0, horizon + 60.0 - h, w, h), false)
	else:
		g.draw_rect(Rect2(0.0, 0.0, vp.x, horizon + 60.0), Color("173057"))
	var forest := _world_tex("intro/horizon_", "intro/front_forest")
	if forest:
		var w2 := vp.x * 1.1
		var h2 := forest.get_height() * (w2 / forest.get_width())
		var b := _alpha_bottom(forest)
		g.draw_texture_rect(forest, Rect2((vp.x - w2) * 0.5, horizon + 6.0 - h2 * b, w2, h2), false)


## A world's own picture (prefix + theme), or the forest one.
func _world_tex(prefix: String, fallback: String) -> Texture2D:
	var t := Art.tex(prefix + String(g.level.get("theme", "forest")))
	return t if t else Art.tex(fallback)


## The lowest painted row of a picture, as a share of its height (cached).
var _bottoms := {}
func _alpha_bottom(tex: Texture2D) -> float:
	if _bottoms.has(tex):
		return _bottoms[tex]
	var b := 1.0
	var img := tex.get_image()
	if img:
		if img.is_compressed():
			img.decompress()
		var used := img.get_used_rect()
		b = float(used.end.y) / img.get_height()
	_bottoms[tex] = b
	return b
