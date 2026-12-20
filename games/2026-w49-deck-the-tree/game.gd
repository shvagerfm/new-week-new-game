class_name Game
extends Node2D
## One level: the tiers of a Christmas tree spin one after another and the elf
## throws ornaments at them. Draws itself (placeholder art, replaced by PNGs in
## art/ when they exist, see Art).

signal won(time: float, all_candies: bool)
signal failed(reason: String)
signal tier_finished(index: int)
signal changed  # HUD needs a refresh
signal popup(text: String, color: Color)
signal sound(name: String)

enum { READY, PLAYING, TRANSITION, FAILED, WON, INTRO }

const SPEED := 3000.0  # ornament flight, px/s
const STICK := 64.0  # pin length from the rim to the ball
const BALL := 22.0
const COOLDOWN := 0.14
const HIT_ARC := deg_to_rad(13.0)  # candies and stars count within this
const TRANS := 1.35  # seconds from one tier to the next
const INTRO_LEN := 4.6  # the level-start intro: front view, 3D camera crane, top view
const ORNAMENT_COLORS := [Color("e8333a"), Color("f6c343"), Color("3d8bfd"), Color("d9dde8"),
	Color("a355e0"), Color("ff7ac8")]
const THEMES := {
	"forest": {"sky": [Color("0d1b2e"), Color("27466b")], "tier": [Color("1f5a36"), Color("2f7d4a"), Color("49a061")], "trim": Color("e9f1ff")},
	"gingerbread": {"sky": [Color("1d1430"), Color("5a3b5e")], "tier": [Color("1d5236"), Color("2c7247"), Color("3f8f58")], "trim": Color("c98b4d")},
	"ice": {"sky": [Color("0b2034"), Color("2b6c8a")], "tier": [Color("2c6c6a"), Color("3f8d88"), Color("8fd3d0")], "trim": Color("e6fbff")},
	"workshop": {"sky": [Color("2a1320"), Color("6b2c3a")], "tier": [Color("1e5a3a"), Color("2b7a4c"), Color("44985f")], "trim": Color("e84a4a")},
	"square": {"sky": [Color("08061a"), Color("2f2457")], "tier": [Color("174c33"), Color("226b45"), Color("38905c")], "trim": Color("ffd25e")},
}

var level: Dictionary
var state := READY
var tier_index := 0
var tier: Dictionary
var rotor: Rotor
var rot := 0.0  # radians, the tier's current angle
var left := 0  # ornaments still to throw on this tier
var hp_max := 0
var phase_index := 0
var stuck: Array = []  # {a: local angle, color}
var flying: Array = []  # {pos, color, fire}
var debris: Array = []  # {pos, vel, ang, spin, color, kind, life}
var sparks: Array = []  # {pos, vel, life, color, size}
var candies: Array = []  # local angles
var stars: Array = []
var candies_total := 0
var ice: Array = []  # [center, half width] radians
var elapsed := 0.0
var t := 0.0
var cooldown := 0.0
var throw_anim := 0.0
var shake := 0.0
var flash := 0.0
var slow_t := 0.0
var aim_t := 0.0
var shield := false
var fire_next := false
var used_boosters := {}
var continued := false
var fail_reason := ""
var transition_t := 0.0
var done_tiers: Array = []  # per finished tier: Array of ornament colors
var snow: Array = []
var center := Vector2.ZERO
var radius := 160.0
var time_scale := 1.0
var _end_timer := 0.0
# feel: drawing only, never touches the physics
var bump := 0.0  # tier scale wobble
var bump_v := 0.0
var kick := Vector2.ZERO  # tier nudge away from a hit
var kick_v := Vector2.ZERO
var glow := 0.0  # gold glow when a tier is done
var hurt := 0.0  # red tint after a clash
var rings: Array = []  # {pos, r, life, color}
var elf_win := 0.0  # 0..1 blends the elf into its happy / sad pose
var elf_sad := 0.0
var _hand := Vector2.INF  # where the rigged elf's hand is, for the next ornament
var preview_3d := false  # main.gd shows a 3D tree at the top left instead
var sack_hops: Array = []  # {k: 0..1, color}: ornaments hopping from the sack to the hand
var sack_bump := 0.0
var queue: Array = []  # colours of the next ornaments to throw, front first
# Between tiers the camera seems to rise up the tree: the finished tier swells
# and fades below, the next one comes up from the middle, golden motes fly from
# the old tier to the 3D tree in the corner.
var _old := {}  # the finished tier: stuck, rot, spd, center, radius, candies, stars, ice, tier
var _final := false  # the transition after the last tier (no next tier)
var _alpha := 1.0  # fade for whatever tier is being drawn
var rise := 0.0  # extra snow drift while rising
var motes: Array = []  # {from, to, delay, k}
var preview_target := Vector2(74, 270)  # where finished tiers land on the corner tree
var intro_t := 0.0
var intro: Intro  # the 3D camera move at the start of a level, while state == INTRO
## Where the elf and the sack are drawn, on top of their game spots: the intro
## moves and scales them with its 3D camera. Identity in the game itself.
var _view := Transform2D.IDENTITY
var toss_t := -1.0  # >= 0: the elf tosses the next ornament up and catches it (the intro)
const TOSS_PERIOD := 1.15


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 70:
		snow.append(Vector3(rng.randf(), rng.randf(), rng.randf_range(0.4, 1.0)))


func start(index: int, with_intro := false) -> void:
	level = Levels.get_level(index)
	tier_index = 0
	done_tiers = []
	elapsed = 0.0
	used_boosters = {}
	queue.clear()
	motes.clear()
	_old = {}
	_final = false
	rise = 0.0
	continued = false
	candies_total = 0
	_candies_hit = 0
	for tr in level.tiers:
		candies_total += tr.candies.size()
	debris.clear()
	sparks.clear()
	rings.clear()
	bump = 0.0
	bump_v = 0.0
	kick = Vector2.ZERO
	kick_v = Vector2.ZERO
	hurt = 0.0
	glow = 0.0
	_begin_tier()
	state = PLAYING
	if intro:
		intro.queue_free()
		intro = null
	if with_intro and Intro.available():
		state = INTRO
		intro_t = 0.0
		intro = Intro.new()
		add_child(intro)
		intro.setup(self)


func _begin_tier() -> void:
	tier = level.tiers[tier_index].duplicate(true)
	phase_index = 0
	left = tier.n
	hp_max = tier.n
	flying.clear()
	_apply_layout(tier)
	changed.emit()


## Sets rotation, hanging ornaments, ice and items from a tier or boss phase.
func _apply_layout(d: Dictionary) -> void:
	rotor = Rotor.new(d.rot)
	stuck.clear()
	for a in d.get("pre", []):
		stuck.append({"a": deg_to_rad(a), "color": _rand_color()})
	ice.clear()
	for p in d.get("ice", []):
		ice.append([deg_to_rad(p[0]), deg_to_rad(p[1]) * 0.5])
	if d.has("candies"):
		candies = d.candies.map(func(a): return deg_to_rad(a))
	if d.has("stars"):
		stars = d.stars.map(func(a): return deg_to_rad(a))
	tier["move"] = d.get("move", tier.get("move", 0.0))
	tier["pulse"] = d.get("pulse", tier.get("pulse", 0.0))


func is_boss_tier() -> bool:
	return tier.has("phases")


func _rand_color() -> Color:
	return ORNAMENT_COLORS[randi() % ORNAMENT_COLORS.size()]


## The colour of the i-th ornament still to throw (0 = the one in the elf's hand).
func next_color(i: int) -> Color:
	while queue.size() <= i:
		queue.append(_rand_color())
	return queue[i]


# ------------------------------------------------------------------ geometry

func _layout(at_t: float) -> void:
	var vp := get_viewport_rect().size
	var base_r: float = tier.get("radius", 160.0)
	# a third of the way down the screen, clear of the HUD at the top
	var top := 150.0
	if Levels.is_boss(level.get("index", 0)):
		top = 215.0  # the boss health bar sits under the title
	var bottom := vp.y - 330.0
	var cy := clampf(vp.y * 0.34, top + base_r + STICK + 10.0, bottom - base_r - STICK - 60.0)
	# during the intro the tree stands still; sway and breathing start with the spin
	var k := smoothstep(3.0, INTRO_LEN, intro_t) if state == INTRO else 1.0
	center = Vector2(vp.x * 0.5 + sin(at_t * 1.25) * tier.get("move", 0.0) * k, cy)
	radius = base_r * (1.0 + tier.get("pulse", 0.0) * sin(at_t * 2.2) * k)


func elf_pos() -> Vector2:
	var vp := get_viewport_rect().size
	return Vector2(vp.x * 0.5, vp.y - 175.0)


func spawn_pos() -> Vector2:
	return elf_pos() + Vector2(0, -160)


func _dir(local_a: float) -> Vector2:
	return Vector2.from_angle(local_a + rot)


## Does a flying ornament (pin tip, ball) touch a hanging one (rim point, ball)?
static func _hits(tip: Vector2, ball: Vector2, rim: Vector2, sb: Vector2) -> bool:
	return _seg_dist(tip, rim, sb) < 5.0 or tip.distance_to(sb) < BALL + 3.0 \
		or ball.distance_to(sb) < BALL * 2.0 - 4.0 or _seg_dist(sb, tip, ball) < BALL


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


static func _ang_diff(a: float, b: float) -> float:
	return absf(wrapf(a - b, -PI, PI))


# ------------------------------------------------------------------ input

func throw() -> void:
	if state == INTRO:
		# a tap skips ahead to the end of the camera move
		intro_t = maxf(intro_t, INTRO_LEN - 0.45)
		return
	if state != PLAYING or cooldown > 0.0 or left - flying.size() <= 0:
		return
	cooldown = COOLDOWN
	throw_anim = 1.0
	flying.append({"pos": spawn_pos(), "color": next_color(0), "fire": fire_next})
	queue.pop_front()
	fire_next = false
	sound.emit("throw")
	if remaining_total() > 1:
		sack_hops.append({"k": 0.0, "color": next_color(0)})
		sack_bump = 1.0
	changed.emit()


## Ornaments still to throw in the whole level (this tier and the ones after).
func remaining_total() -> int:
	var n := left - flying.size()
	for i in range(tier_index + 1, level.get("tiers", []).size()):
		n += int(level.tiers[i].n)
	return n


func use_booster(kind: String) -> bool:
	if state != PLAYING or used_boosters.has(kind):
		return false
	match kind:
		"slow":
			slow_t = 5.0
		"shield":
			if shield:
				return false
			shield = true
		"aim":
			aim_t = 8.0
		"magnet":
			if stuck.is_empty():
				return false
			_remove_near_bottom(3)
		"fire":
			if fire_next:
				return false
			fire_next = true
	used_boosters[kind] = true
	sound.emit("booster")
	changed.emit()
	return true


func _remove_near_bottom(count: int) -> void:
	var bottom := PI * 0.5 - rot
	stuck.sort_custom(func(x, y): return _ang_diff(x.a, bottom) < _ang_diff(y.a, bottom))
	for i in mini(count, stuck.size()):
		var s: Dictionary = stuck.pop_front()
		_knock_off(s)


func _knock_off(s: Dictionary) -> void:
	var d := _dir(s.a)
	debris.append({"pos": center + d * (radius + STICK * 0.5), "vel": d * 420.0 + Vector2(0, -200),
		"ang": d.angle(), "spin": randf_range(-12, 12), "color": s.color, "kind": "ornament", "life": 1.6})


## After a rewarded ad on the fail panel.
func continue_after_fail() -> void:
	continued = true
	if fail_reason == "stars":
		left += 3
	else:
		_remove_near_bottom(2)
	shield = true
	state = PLAYING
	changed.emit()


# ------------------------------------------------------------------ update

func _process(delta: float) -> void:
	var dt := delta * time_scale
	t += dt
	_update_fx(dt)
	if state == READY:
		queue_redraw()
		return
	if state == INTRO:
		intro_t += delta
		_layout(t)
		rot += deg_to_rad(rotor.step(dt)) * dt * smoothstep(3.0, INTRO_LEN, intro_t)
		if intro_t >= INTRO_LEN:
			state = PLAYING
			toss_t = -1.0
			_view = Transform2D.IDENTITY
			intro.queue_free()
			intro = null
			changed.emit()
		queue_redraw()
		return
	var spd := rotor.step(dt) if state != FAILED else rotor.speed * 0.3
	if slow_t > 0.0:
		spd *= 0.4
		slow_t -= dt
	if state == PLAYING:
		# Spin and flight move together in small steps, so fast tiers can't skip
		# an ornament past a hanging one between frames.
		var steps := 8
		var sdt := dt / steps
		for k in steps:
			_layout(t - dt + sdt * (k + 1))
			rot += deg_to_rad(spd) * sdt
			_update_flying(sdt)
	else:
		_layout(t)
		rot += deg_to_rad(spd) * dt
	aim_t = maxf(aim_t - dt, 0.0)
	cooldown -= dt
	throw_anim = maxf(throw_anim - dt * 5.0, 0.0)
	if state == PLAYING:
		elapsed += delta
		if left <= 0 and flying.is_empty():
			_tier_complete()
	elif state == TRANSITION:
		transition_t += dt
		var p := clampf(transition_t / TRANS, 0.0, 1.0)
		rise += dt * 1300.0 * sin(p * PI)
		_old.rot += deg_to_rad(_old.spd) * dt
		# the last tier has nothing to rise to: go on once it has faded away
		if transition_t >= TRANS or (_final and transition_t >= TRANS * 0.8):
			_old = {}
			if _final:
				_win()
			else:
				state = PLAYING
	elif state == FAILED or state == WON:
		_end_timer -= delta
		if _end_timer <= 0.0 and _end_timer > -100.0:
			_end_timer = -1000.0
			time_scale = 1.0
			if state == FAILED:
				failed.emit(fail_reason)
			else:
				var all_c := candies_total == 0 or _candies_hit == candies_total
				won.emit(elapsed, all_c)
	queue_redraw()


var _candies_hit := 0


func _update_flying(dt: float) -> void:
	var i := 0
	while i < flying.size():
		var f: Dictionary = flying[i]
		f.pos.y -= SPEED * dt
		if _check(f) != "":
			flying.remove_at(i)
		else:
			i += 1


## Returns "" while still flying, otherwise what happened.
func _check(f: Dictionary) -> String:
	var tip: Vector2 = f.pos
	var ball: Vector2 = tip + Vector2(0, STICK)
	for j in range(stuck.size() - 1, -1, -1):
		var s: Dictionary = stuck[j]
		var d := _dir(s.a)
		var sb := center + d * (radius + STICK)
		if _hits(tip, ball, center + d * radius, sb):
			if f.fire:
				stuck.remove_at(j)
				_knock_off(s)
				_burst(sb, Color("ff9a3c"), 14)
				sound.emit("fire")
				continue
			if shield:
				shield = false
				_bounce(f)
				_burst(tip, Color("8fd8ff"), 12)
				popup.emit(Loc.t("shield"), Color("8fd8ff"))
				sound.emit("shield")
				changed.emit()
				return "shielded"
			_bounce(f)
			_fail("clash", tip)
			return "clash"
	if tip.distance_to(center) <= radius:
		var a := wrapf((tip - center).angle() - rot, -PI, PI)
		for p in ice:
			if _ang_diff(a, p[0]) < p[1]:
				if f.fire:
					ice.erase(p)
					_burst(tip, Color("c9f4ff"), 18)
					sound.emit("shatter")
					break
				if shield:
					shield = false
					_bounce(f)
					popup.emit(Loc.t("shield"), Color("8fd8ff"))
					sound.emit("shield")
					changed.emit()
					return "shielded"
				_burst(tip, Color("c9f4ff"), 20)
				_bounce(f)
				_fail("ice", tip)
				sound.emit("shatter")
				return "ice"
		_stick(f, a)
		return "stuck"
	return ""


func _stick(f: Dictionary, a: float) -> void:
	stuck.append({"a": a, "color": f.color})
	left -= 1
	shake = maxf(shake, 5.0)
	flash = 1.0
	var rim := center + _dir(a) * radius
	_burst(rim, Color("fff6c8"), 6)
	var theme: Dictionary = THEMES.get(level.get("theme", "forest"), THEMES.forest)
	_burst(rim, theme.tier[2], 7, "needle")
	_burst(rim, Color(1, 1, 1, 0.8), 3, "puff")
	rings.append({"pos": rim, "r": 10.0, "life": 1.0, "color": Color("fff6c8")})
	bump_v -= 1.1
	kick_v += (center - rim).normalized() * 240.0
	sound.emit("thunk")
	for c in candies.duplicate():
		if _ang_diff(a, c) < HIT_ARC:
			candies.erase(c)
			_candies_hit += 1
			_burst(rim, Color("ff6b8a"), 14)
			popup.emit(Loc.t("candy"), Color("ff9bb0"))
			sound.emit("candy")
	for s in stars.duplicate():
		if _ang_diff(a, s) < HIT_ARC:
			stars.erase(s)
			_burst(rim, Color("ffd84a"), 18)
			sound.emit("star")
	if is_boss_tier():
		var phases: Array = tier.phases
		if phase_index < phases.size() and left <= phases[phase_index].at and left > 0:
			_next_phase(phases[phase_index])
			phase_index += 1
	changed.emit()


func _next_phase(p: Dictionary) -> void:
	for s in stuck:
		_knock_off(s)
	var keep_stars := stars
	_apply_layout(p)
	stars = keep_stars
	shake = 16.0
	flash = 2.0
	bump_v += 2.4
	rings.append({"pos": center, "r": radius, "life": 1.0, "color": Color("ffd25e")})
	popup.emit(Loc.t("phase"), Color("ffd25e"))
	sound.emit("phase")


func _bounce(f: Dictionary) -> void:
	debris.append({"pos": f.pos + Vector2(0, STICK * 0.5), "vel": Vector2(randf_range(-260, 260), 700),
		"ang": PI * 0.5, "spin": randf_range(-16, 16), "color": f.color, "kind": "ornament", "life": 1.6})


func _fail(reason: String, at: Vector2) -> void:
	state = FAILED
	fail_reason = reason
	shake = 18.0
	hurt = 1.0
	time_scale = 0.4
	_burst(at, Color("ffffff"), 16)
	_burst(at, Color("e9f2ff"), 12, "shard")
	_burst(at, Color("ff5a4e"), 6, "shard")
	rings.append({"pos": at, "r": 8.0, "life": 1.0, "color": Color("ff8a80")})
	sound.emit("clash" if reason == "clash" else "fail")
	_end_timer = 0.75
	changed.emit()


func _tier_complete() -> void:
	if not stars.is_empty():
		state = FAILED
		fail_reason = "stars"
		sound.emit("fail")
		_end_timer = 0.5
		changed.emit()
		return
	var colors := []
	for s in stuck:
		colors.append(s.color)
	done_tiers.append(colors)
	_old = {"stuck": stuck.duplicate(true), "rot": rot, "spd": rotor.speed, "center": center,
		"radius": radius, "candies": candies.duplicate(), "stars": stars.duplicate(),
		"ice": ice.duplicate(true), "tier": tier}
	state = TRANSITION
	transition_t = 0.0
	_final = tier_index == level.tiers.size() - 1
	# golden motes carry the tier to the corner tree; it pops in there as they land
	var n_t: int = level.tiers.size()
	var to := preview_target + Vector2(0, 46.0 - 92.0 * float(tier_index) / maxf(n_t - 1, 1))
	for k in 14:
		var from := center + Vector2.from_angle(TAU * k / 14.0 + rot) * radius * randf_range(0.6, 1.0)
		motes.append({"from": from, "to": to, "delay": 0.05 + 0.025 * k, "k": 0.0,
			"bend": Vector2(randf_range(-160, 160), randf_range(-220, -60))})
	glow = 1.0
	bump_v += 1.8
	rings.append({"pos": center, "r": radius, "life": 1.0, "color": Color("ffe680")})
	sound.emit("tier")
	tier_finished.emit(tier_index)
	popup.emit(Loc.t("perfect"), Color("ffe680"))
	if _final:
		time_scale = 0.6
	else:
		# the next tier is live (spinning, items in place) but can't be hit yet
		tier_index += 1
		_begin_tier()
	for k in 3:
		_burst(center + Vector2.from_angle(randf() * TAU) * radius, Color("fff2a8"), 10)
	changed.emit()


func _win() -> void:
	state = WON
	_end_timer = 0.35
	sound.emit("win")
	changed.emit()


## kind: "dot" sparkle, "needle" fir needle, "puff" snow puff, "shard" glass shard.
func _burst(at: Vector2, color: Color, n: int, kind := "dot") -> void:
	for i in n:
		var v := Vector2.from_angle(randf() * TAU) * randf_range(120, 420)
		var life := randf_range(0.3, 0.7)
		var size := randf_range(2.5, 6.0)
		match kind:
			"needle":
				life = randf_range(0.5, 0.9)
				size = randf_range(7.0, 11.0)
			"puff":
				v *= 0.25
				life = randf_range(0.5, 0.8)
				size = randf_range(9.0, 15.0)
			"shard":
				v = Vector2.from_angle(randf() * TAU) * randf_range(200, 620)
				life = randf_range(0.8, 1.3)
				size = randf_range(6.0, 12.0)
		sparks.append({"pos": at, "vel": v, "life": life, "max": life, "color": color, "size": size,
			"kind": kind, "ang": randf() * TAU, "spin": randf_range(-14, 14)})


func _update_fx(dt: float) -> void:
	shake = maxf(shake - dt * 40.0, 0.0)
	flash = maxf(flash - dt * 4.0, 0.0)
	for s in sparks:
		s.pos += s.vel * dt
		s.vel *= 0.92 if s.kind == "dot" or s.kind == "puff" else 0.97
		if s.kind == "needle" or s.kind == "shard":
			s.vel.y += 900.0 * dt
		s.ang += s.spin * dt
		s.life -= dt
	# the tier springs back after hits (in small steps: a stiff spring blows up
	# when a slow frame makes dt large)
	var n_sub := ceili(dt / 0.008)
	var h := dt / maxf(n_sub, 1)
	for _i in n_sub:
		bump_v += (-260.0 * bump - 14.0 * bump_v) * h
		bump += bump_v * h
		kick_v += (-260.0 * kick - 14.0 * kick_v) * h
		kick += kick_v * h
	glow = maxf(glow - dt * 2.0, 0.0)
	sack_bump = maxf(sack_bump - dt * 4.0, 0.0)
	for hp in sack_hops:
		hp.k += dt / 0.22
	sack_hops = sack_hops.filter(func(hp): return hp.k < 1.0)
	var happy: bool = state == WON or (state == TRANSITION and _final)
	elf_win = move_toward(elf_win, 1.0 if happy else 0.0, dt * 5.0)
	elf_sad = move_toward(elf_sad, 1.0 if state == FAILED else 0.0, dt * 4.0)
	hurt = maxf(hurt - dt * 1.5, 0.0)
	for m in motes:
		if m.delay > 0.0:
			m.delay -= dt
			continue
		m.k += dt / 0.55
		if m.k >= 1.0:
			_burst(m.to, Color("fff2a8"), 3)
	var landed := motes.filter(func(m): return m.k >= 1.0)
	if not landed.is_empty() and landed.size() == motes.size():
		# the last mote is in: a ring around the corner tree
		rings.append({"pos": landed[0].to, "r": 24.0, "life": 0.8, "color": Color("ffe680")})
	motes = motes.filter(func(m): return m.k < 1.0)
	for r in rings:
		r.life -= dt * 2.2
	rings = rings.filter(func(r): return r.life > 0.0)
	sparks = sparks.filter(func(s): return s.life > 0.0)
	for d in debris:
		d.vel.y += 1500.0 * dt
		d.pos += d.vel * dt
		d.ang += d.spin * dt
		d.life -= dt
	debris = debris.filter(func(d): return d.life > 0.0)
	position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake if shake > 0.0 else Vector2.ZERO


## Would a throw right now land safely? null when unknown (no aim booster).
func aim_safe() -> bool:
	return not is_nan(predict_landing(true))


## Flies a ghost ornament from the elf with the tier's real spin program and
## returns where it would land (radians, in the tier's frame), or NAN if it would
## hit a hanging ornament or (with check_ice) an ice plate. Used by the aim
## booster and the test bot. A small margin makes it a bit cautious.
func predict_landing(check_ice := false) -> float:
	var vp := get_viewport_rect().size
	var ghost := rotor.clone()
	var tip := spawn_pos()
	var ang := rot
	var frame := 1.0 / 60.0
	var steps := 8
	var sdt := frame / steps
	var tt := 0.0
	for f in 60:
		var spd := ghost.step(frame)
		if slow_t - tt > 0.0:
			spd *= 0.4
		for k in steps:
			tt += sdt
			ang += deg_to_rad(spd) * sdt
			tip.y -= SPEED * sdt
			var tf := t + tt
			var c := Vector2(vp.x * 0.5 + sin(tf * 1.25) * tier.get("move", 0.0), center.y)
			var r: float = tier.get("radius", 160.0) * (1.0 + tier.get("pulse", 0.0) * sin(tf * 2.2))
			if tip.y > c.y + r + STICK + BALL * 2.0 + 10.0:
				continue
			for s in stuck:
				for m in [0.0, -0.05, 0.05]:
					var d := Vector2.from_angle(s.a + ang + m)
					if _hits(tip, tip + Vector2(0, STICK), c + d * r, c + d * (r + STICK)):
						return NAN
			if tip.distance_to(c) <= r:
				var a := wrapf((tip - c).angle() - ang, -PI, PI)
				if check_ice:
					for p in ice:
						if _ang_diff(a, p[0]) < p[1] + 0.05:
							return NAN
				return a
	return NAN


# ------------------------------------------------------------------ drawing

var _xf := Transform2D.IDENTITY


func _draw() -> void:
	var vp := get_viewport_rect().size
	var theme: Dictionary = THEMES.get(level.get("theme", "forest"), THEMES.forest)
	if state == INTRO:
		if intro:
			intro.draw(vp, theme)
		return
	_draw_background(vp, theme)
	if state == READY:
		return
	if not preview_3d:
		_draw_tree_preview(vp, theme)
	var wob := 1.0 + bump
	var tier_xf := Transform2D(0.0, Vector2(wob, wob), 0.0, center * (1.0 - wob) + kick)
	if state == TRANSITION and not _old.is_empty():
		_draw_rise(theme, tier_xf)
	elif state != WON:  # the finished tree has risen away: don't pop its top tier back
		_xf = tier_xf
		draw_set_transform_matrix(_xf)
		_draw_tier(theme, center, radius)
	if glow > 0.0 and state != TRANSITION and state != WON:
		draw_circle(center, radius * 1.03, Color(1.0, 0.88, 0.45, 0.28 * glow))
	_xf = Transform2D.IDENTITY
	_alpha = 1.0
	draw_set_transform(Vector2.ZERO)
	if aim_t > 0.0 and state == PLAYING:
		var ok := aim_safe()
		var col := Color(0.4, 1.0, 0.5, 0.75) if ok else Color(1.0, 0.35, 0.35, 0.75)
		var sp := spawn_pos()
		var y := sp.y
		while y > center.y + radius * 0.6:
			draw_line(Vector2(sp.x, y), Vector2(sp.x, y - 14), col, 4.0)
			y -= 28
	for f in flying:
		var b: Vector2 = f.pos + Vector2(0, STICK)
		var tc: Color = Color("ff9a3c") if f.fire else f.color
		for k in 6:
			var y0 := BALL + 18.0 * k
			draw_line(b + Vector2(0, y0), b + Vector2(0, y0 + 18.0), Color(tc, 0.45 * (1.0 - k / 6.0)), BALL * 1.6 * (1.0 - k / 7.0))
		_draw_ornament(b, PI * 0.5, f.color, f.fire)
	for d in debris:
		_draw_ornament(d.pos, d.ang, d.color, false)
	_draw_elf()
	_draw_motes()
	for r in rings:
		var rr: float = r.r + (1.0 - r.life) * 70.0
		draw_arc(r.pos, rr, 0.0, TAU, 40, Color(r.color, r.life * 0.8), 2.0 + 5.0 * r.life)
	for s in sparks:
		var k := clampf(s.life * 2.0, 0.0, 1.0)
		match s.kind:
			"needle":
				var d: Vector2 = Vector2.from_angle(s.ang) * s.size * 0.5
				draw_line(s.pos - d, s.pos + d, Color(s.color, k), 3.0)
			"puff":
				var grow: float = 1.0 + (1.0 - s.life / s.max) * 1.2
				draw_circle(s.pos, s.size * grow, Color(s.color, s.color.a * k * 0.7))
			"shard":
				var u: Vector2 = Vector2.from_angle(s.ang) * s.size
				var w: Vector2 = u.orthogonal() * 0.45
				draw_colored_polygon(PackedVector2Array([s.pos + u, s.pos - u * 0.6 + w, s.pos - u * 0.4 - w]),
					Color(s.color, k))
			_:
				draw_circle(s.pos, s.size * k, s.color)
	if hurt > 0.0:
		var vp2 := get_viewport_rect().size
		draw_rect(Rect2(-position - Vector2(20, 20), vp2 + Vector2(40, 40)), Color(1.0, 0.15, 0.1, 0.22 * hurt))


## Between tiers, as if the camera rose up the tree seen from above: the
## finished tier swells past the camera and fades, the next (smaller, higher)
## tier comes up out of the middle and grows to its size.
func _draw_rise(theme: Dictionary, tier_xf: Transform2D) -> void:
	var p := clampf(transition_t / TRANS, 0.0, 1.0)
	var oc: Vector2 = _old.center
	var orr: float = _old.radius
	# the old tier: speeds away under the camera
	var so := 1.0 + 1.7 * pow(p, 1.6)
	_alpha = 1.0 - smoothstep(0.15, 0.8, p)
	if _alpha > 0.0:
		_xf = Transform2D(0.0, Vector2(so, so), 0.0, oc * (1.0 - so)) * tier_xf
		draw_set_transform_matrix(_xf)
		var rays := Art.tex("ui/win_burst")
		if rays:
			_push(oc, t * 0.9, orr * 3.4 / rays.get_width())
			draw_texture(rays, -rays.get_size() * 0.5, Color(1, 1, 1, _alpha * (1.0 - p)))
			_pop()
		if glow > 0.0:
			draw_circle(oc, orr * 1.03, _fade(Color(1.0, 0.88, 0.45, 0.28 * glow)))
		_with_old(func(): _draw_tier(theme, oc, orr))
	if _final:
		return
	# the next tier: rises from far below and settles at its size
	var pn := smoothstep(0.18, 1.0, p)
	var sn := lerpf(0.25, 1.0, 1.0 - pow(1.0 - pn, 3.0))
	sn *= 1.0 + 0.06 * sin(pn * PI)  # a little overshoot as it arrives
	_alpha = smoothstep(0.18, 0.6, p)
	if _alpha > 0.0:
		_xf = Transform2D(0.0, Vector2(sn, sn), 0.0, center * (1.0 - sn))
		draw_set_transform_matrix(_xf)
		_draw_tier(theme, center, radius)


## Runs f with the finished tier's state in place of the live one.
func _with_old(f: Callable) -> void:
	var keep := [stuck, rot, candies, stars, ice, tier]
	stuck = _old.stuck
	rot = _old.rot
	candies = _old.candies
	stars = _old.stars
	ice = _old.ice
	tier = _old.tier
	f.call()
	stuck = keep[0]
	rot = keep[1]
	candies = keep[2]
	stars = keep[3]
	ice = keep[4]
	tier = keep[5]


func _draw_motes() -> void:
	var tex := Art.tex("tree_light")
	for m in motes:
		if m.delay > 0.0:
			continue
		var k: float = ease(m.k, 1.6)
		var a: Vector2 = m.from
		var b: Vector2 = m.to
		var ctrl: Vector2 = a.lerp(b, 0.5) + m.bend
		for j in 4:
			var kk := maxf(k - j * 0.05, 0.0)
			var pos := a.lerp(ctrl, kk).lerp(ctrl.lerp(b, kk), kk)
			var sz := (14.0 - j * 3.0) * (1.0 - 0.4 * k)
			if tex:
				draw_texture_rect(tex, Rect2(pos - Vector2(sz, sz), Vector2(sz, sz) * 2.0), false,
					Color(1, 1, 1, 1.0 - j * 0.22))
			else:
				draw_circle(pos, sz * 0.5, Color(1.0, 0.9, 0.5, 1.0 - j * 0.22))


func _draw_background(vp: Vector2, theme: Dictionary) -> void:
	var bg := Art.tex("intro/bg_top_" + level.get("theme", "forest"))
	if bg == null:
		bg = Art.tex("bg_" + level.get("theme", "forest"))
	if bg:
		var sc := maxf(vp.x / bg.get_width(), vp.y / bg.get_height())
		var sz := Vector2(bg.get_width(), bg.get_height()) * sc
		draw_texture_rect(bg, Rect2((vp - sz) * 0.5 - position, sz), false)
	else:
		var top: Color = theme.sky[0]
		var bot: Color = theme.sky[1]
		var bands := 24
		for i in bands:
			var y0 := vp.y * i / bands
			draw_rect(Rect2(-20, y0 - 20 * int(i == 0), vp.x + 40, vp.y / bands + 1 + 20 * int(i == 0)), top.lerp(bot, float(i) / bands))
		# distant fir silhouettes and snowy ground
		var hill := Color(bot.darkened(0.45), 1.0)
		for i in 9:
			var x := vp.x * (i + 0.5) / 8.0 - 40.0
			var h := 120.0 + 40.0 * sin(i * 2.3)
			var gy := vp.y - 300.0
			draw_colored_polygon(PackedVector2Array([Vector2(x - 50, gy), Vector2(x, gy - h), Vector2(x + 50, gy)]), hill)
		draw_rect(Rect2(-20, vp.y - 300, vp.x + 40, 320), Color("dfe9f5"))
		draw_rect(Rect2(-20, vp.y - 300, vp.x + 40, 10), Color("b7c7dc"))
	for s in snow:
		var p := Vector2(fposmod(s.x * vp.x + sin(t * 0.6 + s.y * 9.0) * 20.0, vp.x),
			fposmod(s.y * vp.y + (t * 40.0 + rise) * s.z, vp.y))
		var streak := 0.0
		if state == TRANSITION:
			streak = sin(clampf(transition_t / TRANS, 0.0, 1.0) * PI) * 26.0 * s.z
		if streak > 1.0:
			draw_line(p - Vector2(0, streak), p, Color(1, 1, 1, 0.4 * s.z), (2.0 + 2.0 * s.z) * 1.6)
		draw_circle(p, 2.0 + 2.0 * s.z, Color(1, 1, 1, 0.55 * s.z))


func _draw_tier(theme: Dictionary, c: Vector2, r: float) -> void:
	var boss_top := is_boss_tier()
	var tex := Art.tex("boss_star" if boss_top else "tier_" + level.get("theme", "forest"))
	# ornaments hanging behind are drawn first so the pins tuck under the rim
	for s in stuck:
		var d := _dir(s.a)
		_draw_ornament(c + d * (r + STICK), d.angle(), s.color, false, c + d * (r - 8.0))
	if tex:
		_push(c, rot, 2.0 * r / tex.get_width())
		draw_texture(tex, -Vector2(tex.get_width(), tex.get_height()) * 0.5, _fade(Color.WHITE))
		_pop()
	elif boss_top:
		_draw_star_body(c, r)
	else:
		var cols: Array = theme.tier
		var pts := PackedVector2Array()
		var n := 36
		for i in n * 2:
			var a := rot + TAU * i / (n * 2)
			pts.append(c + Vector2.from_angle(a) * (r * (1.0 if i % 2 == 0 else 0.9)))
		draw_colored_polygon(pts, _fade(cols[0]))
		draw_circle(c, r * 0.86, _fade(cols[1]))
		for k in 3:
			var rr := r * (0.78 - 0.2 * k)
			for i in 18:
				var a := rot + TAU * (i + 0.5 * k) / 18.0
				var tip := c + Vector2.from_angle(a) * rr
				var b1 := c + Vector2.from_angle(a - 0.12) * (rr - 26.0)
				var b2 := c + Vector2.from_angle(a + 0.12) * (rr - 26.0)
				draw_colored_polygon(PackedVector2Array([tip, b1, b2]), _fade(cols[2] if k % 2 == 0 else cols[0]))
		draw_circle(c, r * 0.16, _fade(Color("6b4428")))
		draw_circle(c, r * 0.1, _fade(Color("8a5a36")))
		# a garland in the theme's trim colour
		for i in 24:
			var a := rot + TAU * i / 24.0
			draw_circle(c + Vector2.from_angle(a) * r * 0.62, 4.5, _fade(theme.trim))
	if flash > 0.0:
		draw_circle(c, r, _fade(Color(1, 1, 1, 0.12 * minf(flash, 1.0))))
	for p in ice:
		var pts := PackedVector2Array()
		var steps := 10
		for i in steps + 1:
			var a: float = rot + p[0] - p[1] + 2.0 * p[1] * i / steps
			pts.append(c + Vector2.from_angle(a) * (r + 2.0))
		for i in range(steps, -1, -1):
			var a: float = rot + p[0] - p[1] + 2.0 * p[1] * i / steps
			pts.append(c + Vector2.from_angle(a) * (r - 22.0))
		draw_colored_polygon(pts, _fade(Color(0.75, 0.93, 1.0, 0.92)))
		draw_polyline(pts, _fade(Color(1, 1, 1, 0.9)), 2.0)
	for a in candies:
		_draw_candy(c + _dir(a) * (r + 6.0), a + rot)
	for a in stars:
		_draw_goal_star(c + _dir(a) * (r + 4.0), a + rot + PI * 0.5)


func _draw_star_body(c: Vector2, r: float) -> void:
	draw_circle(c, r, _fade(Color("b8860b")))
	draw_circle(c, r * 0.93, _fade(Color("f2c230")))
	_draw_star(c, r * 0.8, Color("ffe680"), rot - PI * 0.5)
	_draw_star(c, r * 0.5, Color("fff4c2"), rot - PI * 0.5)
	# a face, so the boss has a personality
	var eye := Vector2(r * 0.17, -r * 0.06)
	for sx in [-1.0, 1.0]:
		var e := c + Vector2(eye.x * sx, eye.y).rotated(rot)
		draw_circle(e, r * 0.06, Color("3b2a10"))
	var hp_k := float(left) / maxf(hp_max, 1)
	var brow := Color("3b2a10")
	for sx in [-1.0, 1.0]:
		var a0 := c + Vector2(r * 0.08 * sx, -r * 0.16).rotated(rot)
		var a1 := c + Vector2(r * 0.27 * sx, -r * (0.2 + 0.06 * (1.0 - hp_k))).rotated(rot)
		draw_line(a0, a1, brow, 5.0)
	draw_arc(c + Vector2(0, r * 0.12).rotated(rot), r * 0.14, rot + 0.3, rot + PI - 0.3, 12, brow, 5.0)


func _draw_star(at: Vector2, size: float, color: Color, ang: float) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var rr := size if i % 2 == 0 else size * 0.45
		pts.append(at + Vector2.from_angle(ang + TAU * i / 10.0) * rr)
	draw_colored_polygon(pts, _fade(color))
	draw_polyline(pts + PackedVector2Array([pts[0]]), _fade(color.darkened(0.35)), 2.0)


## Sprite transforms on top of the tier's own (it shrinks into the preview between tiers).
func _push(at: Vector2, ang: float, sc := 1.0) -> void:
	draw_set_transform_matrix(_xf * Transform2D(ang, Vector2(sc, sc), 0.0, at))


func _pop() -> void:
	draw_set_transform_matrix(_xf)


## Tiers fade in and out between tiers: every colour drawn for one goes through this.
func _fade(c: Color) -> Color:
	return Color(c.r, c.g, c.b, c.a * _alpha)


func _draw_goal_star(at: Vector2, ang: float) -> void:
	var tex := Art.tex("ui/goal_star")
	if tex == null:
		_draw_star(at, 17.0, Color("ffd84a"), ang)
		return
	_push(at, ang + PI * 0.5)
	draw_texture_rect(tex, Rect2(-22, -22, 44, 44), false, _fade(Color.WHITE))
	_pop()


func _draw_candy(at: Vector2, ang: float) -> void:
	var tex := Art.tex("ui/candy")
	if tex:
		_push(at, ang + PI * 0.5)
		draw_texture_rect(tex, Rect2(-24, -24, 48, 48), false, _fade(Color.WHITE))
		_pop()
		return
	var d := Vector2.from_angle(ang + PI * 0.5)
	for sx in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([at + d * 10 * sx, at + d * 22 * sx + d.orthogonal() * 8,
			at + d * 22 * sx - d.orthogonal() * 8]), Color("ff4d6d"))
	draw_circle(at, 11.0, Color("fff3f6"))
	draw_arc(at, 7.0, ang, ang + PI, 8, Color("ff4d6d"), 4.0)


func _draw_ornament(ball: Vector2, ang: float, color: Color, fire: bool, pin_from := Vector2.INF) -> void:
	var d := Vector2.from_angle(ang)
	var pin_start := pin_from if pin_from != Vector2.INF else ball - d * STICK
	var tex := Art.tex("ornament")
	draw_line(pin_start, ball - d * BALL, _fade(Color("d8c27a")), 4.0)
	draw_line(ball - d * BALL, ball - d * (BALL - 2.0), _fade(Color("8f7a3a")), 8.0)
	if tex:
		_push(ball, ang - PI * 0.5, 2.4 * BALL / tex.get_width())
		draw_texture(tex, -Vector2(tex.get_width(), tex.get_height()) * 0.5, _fade(color))
		# an untinted gold cap on top, if the art comes in two parts
		var cap := Art.tex("ornament_cap")
		if cap:
			draw_texture(cap, -Vector2(cap.get_width(), cap.get_height()) * 0.5, _fade(Color.WHITE))
		_pop()
	else:
		draw_circle(ball, BALL, _fade(color.darkened(0.25)))
		draw_circle(ball, BALL - 2.5, _fade(color))
		draw_circle(ball - Vector2(4, 4), 4.0, _fade(Color(1, 1, 1, 0.65)))
	if fire:
		for i in 5:
			var off := Vector2(randf_range(-6, 6), randf_range(0, 24))
			draw_circle(ball + off, randf_range(5, 10), Color(1.0, randf_range(0.4, 0.7), 0.1, 0.7))


## The elf seen from above and behind, built from four parts (art/elf_top_*.png):
## it breathes, throws with its right arm, hops with both arms up on a win and
## slumps on a fail. Part coordinates are in the source sheet's pixels.
func _draw_elf_rig() -> void:
	var body := Art.tex("elf_top_body")
	var head := Art.tex("elf_top_head")
	var arm_t := Art.tex("elf_top_arm_throw")
	var arm_f := Art.tex("elf_top_arm_free")
	const S := 0.27
	const SHOULDER_R := Vector2(89, -335)
	const SHOULDER_L := Vector2(-91, -335)
	const NECK := Vector2(0, -380)
	const HAND := Vector2(28, -275)  # in the throwing arm, from its shoulder pivot
	var b := sin(t * 3.2)
	var w := elf_win
	var sad := elf_sad
	var hop := (5.0 + 3.0 * sin(t * 3.0)) * w  # a happy stretch up on a win, no bouncing
	# where the rest hand must be: just above the ornament that is about to fly
	var rest_rot := 0.3
	var rest_hand := SHOULDER_R + HAND.rotated(rest_rot)
	var hold := spawn_pos() + Vector2(0, STICK - 18.0)
	var feet := hold - rest_hand * S
	# shadow on the snow
	var sh := 1.0 - hop / 70.0
	draw_set_transform_matrix(_view * Transform2D(0.0, Vector2(1.0, 0.32), 0.0, feet + Vector2(0, -14)))
	draw_circle(Vector2.ZERO, 66.0 * sh, _fade(Color(0, 0, 0, 0.22 * sh)))
	# body frame: feet at the origin, leaning towards the tree on a throw
	var lean := throw_anim
	var root := _view * Transform2D(-0.05 * lean, Vector2(S * (1.0 + 0.01 * b), S * (1.0 + 0.02 * b - 0.04 * sad)), 0.0,
		feet + Vector2(0, -10.0 * lean - hop + 6.0 * sad))
	# the free arm swings back as the other one throws; up in the air on a win
	var rf := lerpf(0.15 + 0.05 * b + 0.3 * lean, PI - 0.5 + 0.18 * sin(t * 4.5), w) + 0.1 * sad
	draw_set_transform_matrix(root * Transform2D(rf, SHOULDER_L))
	draw_texture(arm_f, -Vector2(50, 18), _fade(Color.WHITE))
	draw_set_transform_matrix(root)
	draw_texture(body, -Vector2(136, 410), _fade(Color.WHITE))
	# the throwing arm: snaps straight at the tree, then settles back
	var rt := lerpf(rest_rot - 0.33 * lean + 0.03 * b, -0.45 + 0.18 * sin(t * 4.5 + 1.6), w)
	rt = lerpf(rt, PI - 0.25, sad)
	# the intro: a slow toss and catch. The hand lifts as the ornament leaves it,
	# comes down to meet it and dips a little with its weight.
	var toss_k := 0.0
	var ph := 0.0
	if toss_t >= 0.0:
		toss_k = 1.0 - smoothstep(0.25, 0.7, intro.crane if intro else 1.0)
		ph = fposmod(toss_t / TOSS_PERIOD, 1.0)
		rt = rest_rot - 0.2 * sin(TAU * ph) * toss_k
	var reload := clampf(-cooldown / 0.16, 0.0, 1.0)
	var ext := 1.0 + 0.14 * lean - 0.1 * (1.0 - reload) * (1.0 - lean)
	var arm_xf := root * Transform2D(rt, Vector2(1.0, ext), 0.0, SHOULDER_R)
	draw_set_transform_matrix(arm_xf)
	draw_texture(arm_t, -Vector2(72, 335), _fade(Color.WHITE))
	_hand = arm_xf * HAND
	# the head bobs, nods forward on a throw and hangs on a fail
	var hxf := root * Transform2D(0.03 * sin(t * 1.7) - 0.04 * lean, Vector2.ONE * (1.0 - 0.06 * sad), 0.0,
		NECK + Vector2(0, -150 - 4.0 * b - 12.0 * lean - 20.0 * sad))
	draw_set_transform_matrix(hxf)
	draw_texture(head, -Vector2(201, 210), _fade(Color.WHITE))
	draw_set_transform(Vector2.ZERO)
	if toss_t >= 0.0:
		var k := _view.get_scale().x
		var ball := _hand + Vector2(0, 4.0 * k)
		var spin := 0.0
		if ph < 0.7:
			var u := ph / 0.7
			ball.y -= 170.0 * k * toss_k * 4.0 * u * (1.0 - u)
			spin = sin(u * PI) * 0.5 * toss_k
		_xf = Transform2D(0.0, Vector2(k, k), 0.0, ball * (1.0 - k))
		draw_set_transform_matrix(_xf)
		_draw_ornament(ball, PI * 0.5 + spin, next_color(0), fire_next)
		_xf = Transform2D.IDENTITY
		draw_set_transform(Vector2.ZERO)


func sack_pos() -> Vector2:
	return elf_pos() + Vector2(-205, -40)


## The toy sack next to the elf: full, half or empty as the level goes on.
func _draw_sack() -> void:
	if level.is_empty():
		return
	var total := 0
	for tr in level.tiers:
		total += int(tr.n)
	var k := float(remaining_total()) / maxf(total, 1)
	var name := "sack_empty"
	if k > 0.55:
		name = "sack_full"
	elif k > 0.0:
		name = "sack_half"
	var tex := Art.tex(name)
	if tex == null:
		return
	var base := sack_pos()
	var size := 150.0
	var sq := 0.06 * sin(sack_bump * PI)
	var breath := 0.012 * sin(t * 2.3)
	draw_set_transform_matrix(_view * Transform2D(0.0, Vector2(1.0, 0.3), 0.0, base + Vector2(0, size * 0.42)))
	draw_circle(Vector2.ZERO, size * 0.42, _fade(Color(0, 0, 0, 0.2)))
	draw_set_transform_matrix(_view * Transform2D(0.0, Vector2(1.0 + sq, 1.0 - sq + breath), 0.0, base + Vector2(0, size * 0.45)))
	draw_texture_rect(tex, Rect2(-size * 0.5, -size, size, size), false, _fade(Color.WHITE))
	draw_set_transform(Vector2.ZERO)


func _draw_hops() -> void:
	var from := sack_pos() + Vector2(0, -60)
	var to := _hand if _hand != Vector2.INF else spawn_pos() + Vector2(0, STICK)
	for hp in sack_hops:
		var k: float = hp.k
		var p := from.lerp(to, k) + Vector2(0, -90.0 * sin(k * PI))
		draw_circle(p, 9.0 * (0.7 + 0.3 * k), hp.color)
		draw_circle(p + Vector2(-3, -3), 3.0, Color(1, 1, 1, 0.6))


func _draw_elf() -> void:
	_draw_sack()
	var p := elf_pos()
	var tex := Art.tex("elf")
	_hand = Vector2.INF
	var rigged: bool = Art.tex("elf_top_body") != null and Art.tex("elf_top_head") != null \
		and Art.tex("elf_top_arm_throw") != null and Art.tex("elf_top_arm_free") != null
	var lift := -10.0 * throw_anim
	if rigged:
		_draw_elf_rig()
	elif tex:
		# The art raises its hand at the top left, so it is shifted right to put
		# that hand under the throw line. It moves around its feet: breathing,
		# a stretch on each throw, a happy stretch up on a win, a slump on a fail.
		var h := 250.0
		var sc := h / tex.get_height()
		var w := tex.get_width() * sc
		var feet := p + Vector2(w * 0.34, h * 0.34)
		var breath := sin(t * 3.2) * 0.018
		var sx := 1.0 - breath * 0.6 - 0.06 * throw_anim
		var sy := 1.0 + breath + 0.09 * throw_anim
		var tilt := -0.07 * throw_anim
		var hop := 0.0
		if state == WON or (state == TRANSITION and _final):
			hop = 5.0 + 3.0 * sin(t * 3.0)
		elif state == FAILED:
			sx *= 1.04
			sy *= 0.93
			tilt = 0.09
		var sh := 1.0 - hop / 70.0
		draw_set_transform(feet + Vector2(0, -6), 0.0, Vector2(1.0, 0.28))
		draw_circle(Vector2.ZERO, 62.0 * sh, Color(0, 0, 0, 0.22 * sh))
		draw_set_transform_matrix(Transform2D(tilt, Vector2(sx, sy), 0.0, feet - Vector2(0, hop)))
		draw_texture_rect(tex, Rect2(-w * 0.5, -h, w, h), false)
		draw_set_transform(Vector2.ZERO)
	else:
		# body, belt, head, hat, ears
		draw_colored_polygon(PackedVector2Array([p + Vector2(-48, 70), p + Vector2(48, 70), p + Vector2(26, -10), p + Vector2(-26, -10)]), Color("2e9e4f"))
		draw_rect(Rect2(p + Vector2(-40, 30), Vector2(80, 12)), Color("7a3b16"))
		draw_rect(Rect2(p + Vector2(-8, 28), Vector2(16, 16)), Color("ffd25e"))
		var head := p + Vector2(0, -42 + lift * 0.5)
		for sx in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([head + Vector2(24 * sx, -4), head + Vector2(48 * sx, -16), head + Vector2(26 * sx, 10)]), Color("f2c19c"))
		draw_circle(head, 30, Color("f6cfae"))
		draw_circle(head + Vector2(-10, 0), 4, Color("2a1a12"))
		draw_circle(head + Vector2(10, 0), 4, Color("2a1a12"))
		draw_circle(head + Vector2(-18, 10), 6, Color(1, 0.5, 0.5, 0.45))
		draw_circle(head + Vector2(18, 10), 6, Color(1, 0.5, 0.5, 0.45))
		draw_arc(head + Vector2(0, 8), 9, 0.3, PI - 0.3, 8, Color("8a3a2a"), 3.0)
		draw_colored_polygon(PackedVector2Array([head + Vector2(-32, -14), head + Vector2(32, -14), head + Vector2(22, -58), head + Vector2(40, -96), head + Vector2(2, -66)]), Color("d8343a"))
		draw_rect(Rect2(head + Vector2(-34, -20), Vector2(68, 12)), Color("f4f4f4"))
		draw_circle(head + Vector2(40, -96), 9, Color("f4f4f4"))
		# arm with the next ornament
		var hand := p + Vector2(40, -40 + lift * 3.0)
		draw_line(p + Vector2(22, 0), hand, Color("2e9e4f"), 12.0)
		draw_circle(hand, 9, Color("f6cfae"))
	_draw_hops()
	if state == PLAYING and left - flying.size() > 0 and cooldown <= 0.0:
		# the next ornament pops into the hand
		var k := clampf(-cooldown / 0.16, 0.0, 1.0)
		var s := 1.0 + 2.70158 * pow(k - 1.0, 3) + 1.70158 * pow(k - 1.0, 2)
		var hold := spawn_pos() + Vector2(0, STICK + sin(t * 3.2) * 2.0)
		if _hand != Vector2.INF:
			hold = _hand + Vector2(0, 4)
		_xf = Transform2D(0.0, Vector2(s, s), 0.0, hold * (1.0 - s))
		draw_set_transform_matrix(_xf)
		_draw_ornament(hold, PI * 0.5, next_color(0), fire_next)
		_xf = Transform2D.IDENTITY
		draw_set_transform(Vector2.ZERO)
	if shield:
		draw_arc(p + Vector2(0, -20), 100, 0, TAU, 40, Color(0.55, 0.85, 1.0, 0.6 + 0.2 * sin(t * 6)), 5.0)


## Left side: the tree as it is being built, finished tiers stacked bottom-up.
func _draw_tree_preview(vp: Vector2, theme: Dictionary) -> void:
	var total: int = level.tiers.size()
	TreeArt.draw_tree(self, Rect2(14, 150, 112, 180), total, done_tiers, theme, false, tier_index if state != WON else -1, t)
