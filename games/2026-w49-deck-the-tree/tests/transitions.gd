extends SceneTree
## Plays levels with their full intro and every tier change, for a movie.
##   xvfb-run godot --path . --rendering-driver opengl3 --fixed-fps 30 \
##     --write-movie /tmp/w1.avi --script tests/transitions.gd -- --from=0 --to=9
## A bot throws when the aim says it is safe; after a short while on a tier the
## tier is finished for it, so every transition is seen without a long play.

var o := {"from": "0", "to": "9", "play": "2.2"}
var main
const FPS := 30.0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			o[a.substr(2).get_slice("=", 0)] = a.get_slice("=", 1)
	DisplayServer.window_set_size(Vector2i(720, 1280))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.PATH))
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _frames(n: int) -> void:
	for k in n:
		await process_frame


func _run() -> void:
	main.sfx.muted = true
	main.save.unlocked = 50
	await _frames(5)
	for i in range(int(o.from), int(o.to) + 1):
		main._last_started = -1
		main._start_level(i)
		var g: Game = main.game
		print("level ", i + 1, " theme ", g.level.theme, " tiers ", g.level.tiers.size(), " intro ", g.state == Game.INTRO)
		while g.state == Game.INTRO:
			await process_frame
		var on_tier := 0.0
		var last_tier := -1
		var wait := 0.0
		while g.state != Game.WON:
			g.shield = true
			if g.state == Game.PLAYING:
				if g.tier_index != last_tier:
					last_tier = g.tier_index
					on_tier = 0.0
				on_tier += 1.0 / FPS
				wait -= 1.0 / FPS
				if on_tier > float(o.play) and g.flying.is_empty():
					g.stars.clear()
					g.left = 0
				elif wait <= 0.0 and g.flying.is_empty() and g.aim_safe():
					g.throw()
					wait = 0.35
			elif g.state == Game.FAILED:
				print("  failed on level ", i + 1)
				break
			await process_frame
		await _frames(int(FPS * 2.0))  # the win panel
	quit()
