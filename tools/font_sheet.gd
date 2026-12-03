extends Control
## A specimen sheet of the Whisker Round lettering, to check it after a change:
##   godot --path . res://tools/font_sheet.tscn -- --shot=sheet.png

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			await get_tree().create_timer(0.5).timeout
			get_viewport().get_texture().get_image().save_png(a.substr(7))
			get_tree().quit()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.99, 0.96, 0.92))
	var fb := UiTheme.font_bold()
	var fr := UiTheme.font_regular()
	var ink := UiTheme.INK
	var y := 60.0
	for s in ["ABCDEFGHIJKLMNOPQRSTUVWXYZ", "abcdefghijklmnopqrstuvwxyz", "0123456789 .,!?:;'\"-–—+/()%&·×=*#_•…<>[]°→←↑↓★♪@$"]:
		draw_string(fb, Vector2(40, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, ink)
		y += 62.0
	draw_string(fb, Vector2(40, y), "Find the golden yarn! Toadstool Bounce-Off · Wizard's Tower", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, ink)
	y += 34.0
	for fs in [12, 14, 16, 18]:
		draw_string(fr, Vector2(40, y), "%d px: Wider jumps & gentler hazards, quick brown fox jumps over the lazy dog 0123456789" % fs, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.40, 0.30, 0.52))
		y += 26.0
	y += 60.0
	UiTheme.draw_puffy(self, Vector2(40, y), "Whisker Isles Paw Prix", HORIZONTAL_ALIGNMENT_LEFT, -1, 76, Color(1.0, 0.78, 0.22), Color(0.62, 0.22, 0.30))
	y += 110.0
	UiTheme.draw_puffy(self, Vector2(40, y), "Tidepool Tumble", HORIZONTAL_ALIGNMENT_LEFT, -1, 60, Color(0.28, 0.80, 1.0), Color(0.08, 0.28, 0.60), {"sticker": true})
	UiTheme.draw_puffy(self, Vector2(640, y), "1st", HORIZONTAL_ALIGNMENT_LEFT, -1, 90, Color.WHITE, Color(0.62, 0.36, 0.04))
	UiTheme.draw_puffy(self, Vector2(820, y), "3 2 1 GO!", HORIZONTAL_ALIGNMENT_LEFT, -1, 110, Color(0.40, 0.90, 0.62), Color(0.06, 0.40, 0.30), {"sticker": true})
	y += 80.0
	var x := 40.0
	for it in [["GO!", UiTheme.MINT], ["Play Again", UiTheme.CORAL], ["Next Round", UiTheme.GOLD], ["Start", UiTheme.LAVENDER]]:
		UiTheme.draw_puffy(self, Vector2(x, y), it[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color.WHITE, (it[1] as Color).darkened(0.5))
		x += 230.0
	UiTheme.draw_puffy(self, Vector2(x, y), "Settings 20px", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.56, 0.62), Color(0.5, 0.12, 0.26))
	UiTheme.draw_puffy(self, Vector2(x + 220, y), "128", HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color.WHITE, Color(0.18, 0.12, 0.28))
