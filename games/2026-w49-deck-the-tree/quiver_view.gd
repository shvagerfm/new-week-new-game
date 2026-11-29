class_name QuiverView
extends Control
## Right edge of the HUD: the ornaments still to throw on this tier, in their
## real colours, hanging on a golden cord. The next one sits at the bottom in a
## frosty slot with the count on a badge. After a throw the cord slides down;
## a new tier fills it again from the bottom.

const STEP_MAX := 40.0
const SIZE := 34.0  # ornament on the cord, px

var game: Game
var _t := 0.0
var _slide := 0.0  # > 0 right after a throw: the cord is still moving down
var _fill := 99.0  # seconds since the cord was refilled
var _last_n := -1
var _last_tier := -1


func _process(delta: float) -> void:
	_t += delta
	_fill += delta
	_slide = maxf(_slide - delta * maxf(6.0, _slide * 8.0), 0.0)
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	if game == null or game.level.is_empty() or game.state == Game.READY:
		_last_n = -1
		return
	var n := maxi(game.left - game.flying.size(), 0)
	if game.tier_index != _last_tier or n > _last_n:
		_fill = 0.0
		_slide = 0.0
	elif n < _last_n:
		_slide = minf(_slide + (_last_n - n), 3.0)
	_last_n = n
	_last_tier = game.tier_index
	var slot_c := Vector2(size.x - 62.0, size.y - 345.0)
	var col_bottom := slot_c.y - 74.0
	var col_top := 330.0
	var step := minf(STEP_MAX, (col_bottom - col_top) / maxf(n - 2, 1))
	# the slot: a frosty round frame
	var slot := Art.tex("ui/booster_slot")
	var slot_r := 46.0
	if slot:
		draw_texture_rect(slot, Rect2(slot_c - Vector2(slot_r, slot_r), Vector2(slot_r, slot_r) * 2.0), false)
	else:
		draw_circle(slot_c, slot_r, Color("0e2140"))
		draw_arc(slot_c, slot_r, 0.0, TAU, 40, Color("ffd25e"), 4.0)
	# the cord, from the slot up past the last ornament: two twisted gold strands
	var top_y := col_bottom - step * maxf(n - 2 + _slide, 0.0) - 26.0 if n > 1 else col_bottom
	if n > 1:
		var x := slot_c.x
		for strand in 2:
			var pts := PackedVector2Array()
			var y := slot_c.y - slot_r + 6.0
			while y > top_y:
				pts.append(Vector2(x + sin(y * 0.09 + strand * PI) * 3.0, y))
				y -= 6.0
			if pts.size() > 1:
				draw_polyline(pts, Color("8f6a1c") if strand == 0 else Color("f3d27a"), 2.5, true)
		draw_circle(Vector2(x, top_y), 5.0, Color("f3d27a"))
	# ornaments from the far end down, so nearer ones overlap farther ones
	for i in range(n - 1, -1, -1):
		var f := float(i) + _slide
		var pos: Vector2
		var sc := 1.0
		if f >= 1.0:
			pos = Vector2(slot_c.x + (11.0 if i % 2 == 0 else -11.0), col_bottom - (f - 1.0) * step)
		else:
			# sliding from the cord into the slot
			var k := ease(f, 0.6)
			pos = slot_c.lerp(Vector2(slot_c.x + 11.0, col_bottom), k)
			sc = lerpf(1.45, 1.0, k)
		# a refilled cord pops in from the bottom, one ornament after another
		var pop := clampf((_fill - i * 0.035) / 0.22, 0.0, 1.0)
		if pop <= 0.0:
			continue
		sc *= 1.0 + 2.70158 * pow(pop - 1.0, 3) + 1.70158 * pow(pop - 1.0, 2)
		var swing := sin(_t * 2.2 + i * 1.3) * 0.12
		_draw_ball(pos, SIZE * sc, game.next_color(i), swing, i == 0)
	# the count on a red badge under the slot
	var font := get_theme_default_font()
	var txt := "%d" % n
	var fs := 30
	var tw := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var bw := maxf(tw + 22.0, 44.0)
	var badge := Rect2(slot_c + Vector2(-bw * 0.5, slot_r - 14.0), Vector2(bw, 40))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("d4282f")
	sb.set_corner_radius_all(20)
	sb.border_color = Color("ffd25e")
	sb.set_border_width_all(3)
	sb.shadow_color = Color(0, 0, 0, 0.3)
	sb.shadow_size = 4
	draw_style_box(sb, badge)
	var base := badge.position + Vector2((bw - tw) * 0.5, 30)
	draw_string_outline(font, base, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0.3, 0.02, 0.04))
	draw_string(font, base, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


## One ornament hanging from its cap at `at` (the cap's top), tilted by `swing`.
func _draw_ball(at: Vector2, size_px: float, color: Color, swing: float, next: bool) -> void:
	var tex := Art.tex("ornament")
	if next:
		var g := 0.5 + 0.5 * sin(_t * 4.0)
		draw_circle(at + Vector2(0, size_px * 0.05), size_px * 0.62, Color(1.0, 0.92, 0.6, 0.12 + 0.12 * g))
	draw_set_transform(at, swing, Vector2.ONE)
	if tex:
		var s := size_px / tex.get_width() * 1.25
		var sz := tex.get_size() * s
		# the art's cap is at the top centre: hang it from there
		draw_texture_rect(tex, Rect2(Vector2(-sz.x * 0.5, -sz.y * 0.5), sz), false, color)
		var cap := Art.tex("ornament_cap")
		if cap:
			draw_texture_rect(cap, Rect2(Vector2(-sz.x * 0.5, -sz.y * 0.5), sz), false)
	else:
		draw_circle(Vector2.ZERO, size_px * 0.5, color.darkened(0.25))
		draw_circle(Vector2.ZERO, size_px * 0.5 - 2.5, color)
		draw_circle(Vector2(-size_px * 0.15, -size_px * 0.15), size_px * 0.12, Color(1, 1, 1, 0.65))
	draw_set_transform(Vector2.ZERO)
