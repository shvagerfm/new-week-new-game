class_name Intro
extends RefCounted
## The level-start intro (art/intro/*.png), drawn by Game while state == INTRO.
##   0.0–1.5 s  front view: the elf waves at us, the bare tree stands behind him
##   1.5–3.1 s  the camera rises and tilts down: sky and horizon slide away, a
##              45° view passes through, the clearing opens up from above
##   3.1–3.9 s  top view settles: the bare tree from above grows into the first
##              tier, the elf (top-down rig) and the sack fade in, the game starts
## Every layer moves at its own speed, so the turn reads as depth, not a cut.

const FRONT_END := 1.5
const TILT_END := 3.1

# pieces of the front elf. The body, head and blink are 1024x1024 pictures on
# the same canvas; the two arm pieces are 512x512 and drawn ARM_SCALE larger.
const BODY_FEET := Vector2(512, 987)
const SHOULDER := Vector2(402, 548)  # where the waving arm joins the body
const NECK := Vector2(485, 505)  # the head turns about this point
const ARM_SCALE := 1.65
const UPPER_SHOULDER := Vector2(255, 214)  # elf_front_upper_arm.png, hanging down
const UPPER_ELBOW := Vector2(255, 300)
const FORE_ELBOW := Vector2(250, 330)  # elf_front_forearm.png, pointing up


static func available() -> bool:
	return Art.tex("intro/front_sky") != null and Art.tex("intro/elf_front_body_nohead") != null \
		and Art.tex("intro/tree_top_empty") != null


static func draw(g: Game, vp: Vector2, theme: Dictionary) -> void:
	var it := g.intro_t
	var c := smoothstep(FRONT_END, TILT_END, it)  # the camera turn, 0 front .. 1 top
	var settle := smoothstep(TILT_END, Game.INTRO_LEN, it)
	var front_a := 1.0 - smoothstep(0.32, 0.52, c)
	var mid_a := smoothstep(0.3, 0.48, c) * (1.0 - smoothstep(0.66, 0.84, c))
	var top_a := smoothstep(0.64, 0.84, c)
	# a slow push-in while the elf waves
	var push := 1.0 + 0.04 * clampf(it / FRONT_END, 0.0, 1.0)

	# ---- backgrounds, back to front
	_full(g, "intro/front_sky", vp, Vector2(0, -c * vp.y * 0.95), push, front_a + mid_a)
	# the 45° ground lies under the front layers and shows as they fade
	var mid_bg := smoothstep(0.18, 0.34, c) * (1.0 - smoothstep(0.66, 0.84, c))
	_full(g, "intro/mid_ground", vp, Vector2(0, (1.0 - smoothstep(0.2, 0.7, c)) * 420.0), 1.0, mid_bg)
	_strip(g, "intro/front_forest", vp, 67.0 - c * 1000.0, 1.0 - 0.4 * c, push, front_a)
	var gy := 640.0 - c * 860.0
	var ground := Art.tex("intro/front_ground")
	if ground and front_a > 0.0:
		var w := vp.x * push
		var h := 640.0 * (1.0 + 2.2 * c)
		g.draw_texture_rect(ground, Rect2((vp.x - w) * 0.5, gy, w, h), false, Color(1, 1, 1, front_a))
	var theme_name: String = g.level.get("theme", "forest")
	var top_name := "intro/bg_top_" + theme_name
	if Art.tex(top_name) == null:
		top_name = "bg_" + theme_name
	_full(g, top_name, vp, Vector2.ZERO, lerpf(1.3, 1.0, smoothstep(0.55, 1.0, c)), top_a)

	# ---- the tree
	var tf := Art.tex("intro/tree_front_empty")
	if tf and front_a > 0.0:
		var h := 420.0 * push
		var sz := Vector2(tf.get_width(), tf.get_height()) * (h / 1038.0)  # 1038 = tree height in the picture
		var feet := Vector2(470, 812.0 - c * 300.0)
		g.draw_texture_rect(tf, Rect2(feet - Vector2(sz.x * 0.5, sz.y * 1095.0 / tf.get_height()), sz), false,
			Color(1, 1, 1, front_a))
	var tm := Art.tex("intro/tree_mid_empty")
	if tm and mid_a > 0.0:
		var k := smoothstep(0.2, 0.75, c)
		var at := Vector2(470, 560).lerp(g.center, k)
		var w2 := lerpf(330.0, g.radius * 1.7, k)
		g.draw_texture_rect(tm, Rect2(at - Vector2(w2, w2) * 0.5, Vector2(w2, w2)), false, Color(1, 1, 1, mid_a))
	var tt := Art.tex("intro/tree_top_empty")
	if tt and top_a > 0.0:
		# the whole bare tree from above, then the camera closes in on its first tier
		var d := g.radius * 2.0 * lerpf(0.82, 1.1, settle)
		var a := top_a * (1.0 - smoothstep(0.35, 0.9, settle))
		g.draw_set_transform(g.center, g.rot * 0.3, Vector2.ONE)
		g.draw_texture_rect(tt, Rect2(-Vector2(d, d) * 0.5, Vector2(d, d)), false, Color(1, 1, 1, a))
		g.draw_set_transform(Vector2.ZERO)
	if settle > 0.0:
		g._alpha = smoothstep(0.2, 0.8, settle)
		var sc := lerpf(0.9, 1.0, settle)
		g._xf = Transform2D(0.0, Vector2(sc, sc), 0.0, g.center * (1.0 - sc))
		g.draw_set_transform_matrix(g._xf)
		g._draw_tier(theme, g.center, g.radius)
		g._xf = Transform2D.IDENTITY
		g.draw_set_transform(Vector2.ZERO)

	# ---- tree tops at the edges, closest to the camera: they rush in fastest
	_full(g, "intro/top_trees_edge", vp, Vector2.ZERO, lerpf(2.0, 1.0, smoothstep(0.45, 1.0, c)),
		smoothstep(0.45, 0.8, c) * (1.0 - settle))

	# ---- the elf
	_draw_front_elf(g, it, c, front_a)
	var em := Art.tex("intro/elf_mid")
	if em and mid_a > 0.0:
		var k2 := smoothstep(0.25, 0.8, c)
		var feet2 := Vector2(225, 1250).lerp(Vector2(307, 1150), k2)
		var h2 := lerpf(560.0, 300.0, k2)
		var s2 := h2 / 883.0  # figure height in the picture
		g.draw_texture_rect(em, Rect2(feet2 - Vector2(537, 975) * s2, Vector2(1024, 1024) * s2), false,
			Color(1, 1, 1, mid_a))
	g._alpha = top_a
	if top_a > 0.0:
		g._draw_elf()
	g._alpha = 1.0

	# ---- falling snow over everything, streaking as the camera moves
	var streak := sin(c * PI) * 30.0
	for s in g.snow:
		var p := Vector2(fposmod(s.x * vp.x + sin(g.t * 0.6 + s.y * 9.0) * 20.0, vp.x),
			fposmod(s.y * vp.y + g.t * 40.0 * s.z - c * 900.0 * s.z, vp.y))
		if streak > 1.0:
			g.draw_line(p, p + Vector2(0, streak * s.z), Color(1, 1, 1, 0.35 * s.z), (2.0 + 2.0 * s.z) * 1.5)
		g.draw_circle(p, 2.0 + 2.0 * s.z, Color(1, 1, 1, 0.55 * s.z))


## The front elf: a headless body, a head that tilts and nods, and an arm in two
## pieces that waves from the elbow. He breathes and shifts his weight slowly
## from foot to foot. No hopping: he stands still.
static func _draw_front_elf(g: Game, it: float, c: float, a: float) -> void:
	var body := Art.tex("intro/elf_front_body_nohead")
	var head := Art.tex("intro/elf_front_head")
	var upper := Art.tex("intro/elf_front_upper_arm")
	var fore := Art.tex("intro/elf_front_forearm")
	if body == null or head == null or a <= 0.0:
		return
	var s := 0.6 * (1.0 + 0.25 * c)  # the camera rises past him: he grows and drops away
	var feet := Vector2(215, 1170.0 + c * 200.0)
	var col := Color(1, 1, 1, a)
	# shadow on the snow
	g.draw_set_transform(feet, 0.0, Vector2(1.0, 0.25))
	g.draw_circle(Vector2.ZERO, 120.0 * s, Color(0, 0, 0, 0.2 * a))
	var breath := sin(it * 2.4)
	var sway := 0.018 * sin(it * 1.3)  # leaning a little from one foot to the other
	var root := Transform2D(sway, Vector2(s * (1.0 - 0.004 * breath), s * (1.0 + 0.01 * breath)), 0.0, feet) \
		* Transform2D(0.0, -BODY_FEET)

	# the arm, behind the body so the shoulder hides under the sleeve. The hand
	# comes up, then the forearm waves from the elbow while the upper arm only
	# gives a little; the wave calms down as the camera starts to move.
	if upper and fore:
		var up := smoothstep(0.0, 0.4, it)
		var calm := 1.0 - 0.6 * c
		var w := sin(it * 6.0) * up * calm
		var ua := lerpf(0.35, 1.7, up) + 0.06 * w  # 0 hangs down, PI/2 points out to the side
		var fa := lerpf(2.9, 0.0, up) + 0.38 * w  # 0 points straight up
		var shoulder := root * Transform2D(ua, Vector2(ARM_SCALE, ARM_SCALE), 0.0, SHOULDER)
		var elbow := shoulder * Transform2D(0.0, UPPER_ELBOW - UPPER_SHOULDER)
		g.draw_set_transform_matrix(elbow * Transform2D(fa - ua, -FORE_ELBOW.rotated(fa - ua)))
		g.draw_texture(fore, Vector2.ZERO, col)
		g.draw_set_transform_matrix(shoulder * Transform2D(0.0, -UPPER_SHOULDER))
		g.draw_texture(upper, Vector2.ZERO, col)
	g.draw_set_transform_matrix(root)
	g.draw_texture(body, Vector2.ZERO, col)

	# the head leans towards the waving hand, nods once as he says hello, and
	# follows the breathing a touch behind the body
	var nod := sin(clampf((it - 0.45) / 0.5, 0.0, 1.0) * PI) * 0.07
	var tilt := -0.07 * smoothstep(0.1, 0.5, it) * (1.0 - c) + 0.025 * sin(it * 1.3 + 0.8) + nod
	var head_xf := root * Transform2D(tilt, NECK + Vector2(0, -2.0 * breath)) * Transform2D(0.0, -NECK)
	g.draw_set_transform_matrix(head_xf)
	var blink := Art.tex("intro/elf_front_blink")
	if blink and fposmod(it, 2.2) > 2.05:
		g.draw_texture(blink, Vector2.ZERO, col)
	else:
		g.draw_texture(head, Vector2.ZERO, col)
	g.draw_set_transform(Vector2.ZERO)


## A full-screen picture, covering the viewport, nudged by off and scaled about the centre.
static func _full(g: Game, name: String, vp: Vector2, off: Vector2, sc: float, a: float) -> void:
	var tex := Art.tex(name)
	if tex == null or a <= 0.0:
		return
	var k := maxf(vp.x / tex.get_width(), vp.y / tex.get_height()) * sc
	var sz := Vector2(tex.get_width(), tex.get_height()) * k
	g.draw_texture_rect(tex, Rect2((vp - sz) * 0.5 + off, sz), false, Color(1, 1, 1, minf(a, 1.0)))


## A full-width horizontal layer at height y, squashed vertically by sy.
static func _strip(g: Game, name: String, vp: Vector2, y: float, sy: float, push: float, a: float) -> void:
	var tex := Art.tex(name)
	if tex == null or a <= 0.0:
		return
	var w := vp.x * push
	var h := tex.get_height() * (w / tex.get_width())
	g.draw_texture_rect(tex, Rect2((vp.x - w) * 0.5, y + h * (1.0 - sy), w, h * sy), false, Color(1, 1, 1, a))
