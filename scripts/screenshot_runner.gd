extends Node
## Dev tool: loads a target scene, waits, saves a real viewport screenshot.
## Usage: godot --path . scenes/screenshot.tscn -- --target=stage --out=res://docs/screenshots/stage1.png

func _ready() -> void:
	var target := "start"
	var out := "user://shot.png"
	var wait := 2.0
	var stage_n := 1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--target="):
			target = arg.trim_prefix("--target=")
		elif arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		elif arg.begins_with("--wait="):
			wait = float(arg.trim_prefix("--wait="))
		elif arg.begins_with("--stage="):
			stage_n = int(arg.trim_prefix("--stage="))
	var paths := {
		"start": "res://scenes/start_screen.tscn",
		"story": "res://scenes/story_intro.tscn",
		"stage": "res://scenes/stage1.tscn",
		"stage2": "res://scenes/stage2.tscn",
		"stage3": "res://scenes/stage3.tscn",
		"stage4": "res://scenes/stage4.tscn",
		"stage5": "res://scenes/stage5.tscn",
		"stage6": "res://scenes/stage6.tscn",
		"stage7": "res://scenes/stage7.tscn",
		"stage8": "res://scenes/stage8.tscn",
		"stage9": "res://scenes/stage9.tscn",
		"stage10": "res://scenes/stage10.tscn",
		"stage11": "res://scenes/stage11.tscn",
		"ending": "res://scenes/ending.tscn",
		"story2": "res://scenes/story_intro.tscn",
		"heli": "res://scenes/stage1.tscn",
		"walk": "res://scenes/stage1.tscn",
		"demo": "res://scenes/stage1.tscn",
		"idle": "res://scenes/stage1.tscn",
		"ladder": "res://scenes/stage1.tscn",
		"boba_beat": "res://scenes/stage1.tscn",
		"boba_escape": "res://scenes/stage1.tscn",
		"boba_demo": "res://scenes/stage1.tscn",
		"boba_floor": "res://scenes/stage1.tscn",
		"pause": "res://scenes/stage1.tscn",
		"hammer_throw": "res://scenes/stage1.tscn",
		"hammer_return": "res://scenes/stage1.tscn",
		"stage11_barrels": "res://scenes/stage11.tscn",
	}
	var scene_path: String = str(paths.get(target, "res://scenes/start_screen.tscn"))
	if target == "feet_audit":
		scene_path = "res://scenes/stage%d.tscn" % stage_n
	var inst: Node = (load(scene_path) as PackedScene).instantiate()
	add_child(inst)
	if target == "walk":
		# v0.5.0 proof: hold "right" and grab 3 frames ~0.15 s apart so the
		# walk cycle's leg positions can be compared still-to-still
		await get_tree().create_timer(0.4).timeout
		Input.action_press("move_right")
		await get_tree().create_timer(0.55).timeout
		for i in 3:
			await RenderingServer.frame_post_draw
			var wimg := get_viewport().get_texture().get_image()
			var werr := wimg.save_png("res://docs/screenshots/stage1-walk-%d.png" % (i + 1))
			print("WALKSHOT ", i + 1, " err=", werr)
			await get_tree().create_timer(0.15).timeout
		Input.action_release("move_right")
		get_tree().quit(0)
		return
	if target == "demo":
		# v0.5.0 proof clip: scripted run/jump demo for an external recorder
		await get_tree().create_timer(0.5).timeout
		Input.action_press("move_right")
		await get_tree().create_timer(1.2).timeout
		Input.action_press("jump")
		await get_tree().create_timer(0.1).timeout
		Input.action_release("jump")
		await get_tree().create_timer(2.0).timeout
		Input.action_release("move_right")
		Input.action_press("move_left")
		await get_tree().create_timer(1.4).timeout
		Input.action_release("move_left")
		Input.action_press("move_right")
		await get_tree().create_timer(0.9).timeout
		Input.action_press("jump")
		await get_tree().create_timer(0.1).timeout
		Input.action_release("jump")
		await get_tree().create_timer(1.6).timeout
		Input.action_release("move_right")
		get_tree().quit(0)
		return
	if target == "idle":
		# v0.5.1 proof: Nugget standing at spawn with the new idle pose —
		# full frame is saved; the close-up crop is made from it with PIL
		await get_tree().create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		var iimg := get_viewport().get_texture().get_image()
		var ierr := iimg.save_png(out)
		print("SCREENSHOT idle -> ", out, " err=", ierr, " size=", iimg.get_size())
		get_tree().quit(0 if ierr == OK else 1)
		return
	if target == "ladder":
		# v0.5.1 proof: actually CLIMB Stage 1's last ladder (L2 -> TOP,
		# the one reported broken in playtesting) and stand on the top platform
		await get_tree().create_timer(0.5).timeout
		inst.player.position = Vector2(110, 468)
		inst.player.velocity = Vector2.ZERO
		await get_tree().create_timer(0.3).timeout
		Input.action_press("move_up")
		await get_tree().create_timer(2.2).timeout
		Input.action_release("move_up")
		await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		var limg := get_viewport().get_texture().get_image()
		var lerr := limg.save_png(out)
		print("SCREENSHOT ladder -> ", out, " err=", lerr,
			" player_y=", inst.player.position.y)
		get_tree().quit(0 if lerr == OK else 1)
		return
	if target == "boba_beat":
		# v0.6.0 proof, v0.6.2 pose art: catch Boba mid chest-beat —
		# poll the idle sub-state until the beat starts, then shoot fast
		# (0.32 s in lands on the right-fist pound pose)
		var waited := 0.0
		while waited < 9.0 and inst.get("_boba_sub") != "beat":
			await get_tree().create_timer(0.1).timeout
			waited += 0.1
		await get_tree().create_timer(0.32).timeout
		await RenderingServer.frame_post_draw
		var bimg := get_viewport().get_texture().get_image()
		var berr := bimg.save_png(out)
		print("SCREENSHOT boba_beat -> ", out, " err=", berr, " sub=", inst.get("_boba_sub"))
		get_tree().quit(0 if berr == OK else 1)
		return
	if target == "boba_escape":
		# v0.6.0 proof: drop Nugget onto the top-right (triggers the clear
		# naturally) and catch Boba mid-run, hauling Madhu's cage away
		await get_tree().create_timer(0.5).timeout
		inst.player.position = Vector2(1150, 200)
		inst.player.velocity = Vector2.ZERO
		await get_tree().create_timer(0.42).timeout
		await RenderingServer.frame_post_draw
		var eimg := get_viewport().get_texture().get_image()
		var eerr := eimg.save_png(out)
		print("SCREENSHOT boba_escape -> ", out, " err=", eerr,
			" boba_state=", inst.get("_boba_state"))
		get_tree().quit(0 if eerr == OK else 1)
		return
	if target == "boba_demo":
		# v0.6.0 proof clip (external ffmpeg/x11grab recording, ~11 s):
		# idle stand -> chest-beat -> pace, Nugget teleports into the
		# aggro zone (roar, aimed barrels), then to the top: clear and
		# Boba runs off with the cage, overlay follows
		await get_tree().create_timer(3.2).timeout
		inst.player.position = Vector2(700, 368)
		inst.player.velocity = Vector2.ZERO
		await get_tree().create_timer(4.0).timeout
		inst.player.position = Vector2(1150, 200)
		inst.player.velocity = Vector2.ZERO
		await get_tree().create_timer(2.6).timeout
		get_tree().quit(0)
		return
	if target == "pause":
		# v0.6.1 proof: the pause overlay carries the music toggle
		await get_tree().create_timer(0.8).timeout
		inst.call("_show_overlay", "PAUSED", "Press Esc to resume", false)
		await get_tree().create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		var pimg := get_viewport().get_texture().get_image()
		var perr := pimg.save_png(out)
		print("SCREENSHOT pause -> ", out, " err=", perr)
		get_tree().quit(0 if perr == OK else 1)
		return
	if target == "feet_audit":
		# v0.8.0 audit: Boba standing at home in stage N — two captures
		# on consecutive frames, with and without Boba, so a pixel diff
		# isolates his rendered silhouette and the exact foot rows can
		# be measured against the platform's top visual surface.
		await get_tree().create_timer(0.7).timeout
		inst.set("_boba_sub", "stand")
		inst.set("_boba_sub_t", 0.0)
		var fb := inst.get("_boba") as Sprite2D
		fb.position.x = 1005.0
		inst.call("_boba_set_frame", inst.get("_boba_stand_tex"))
		await RenderingServer.frame_post_draw
		var wimg := get_viewport().get_texture().get_image()
		var werr := wimg.save_png("/tmp/audit_s%d_with.png" % stage_n)
		fb.visible = false
		await RenderingServer.frame_post_draw
		var nimg := get_viewport().get_texture().get_image()
		var nerr := nimg.save_png("/tmp/audit_s%d_without.png" % stage_n)
		print("SCREENSHOT feet_audit stage ", stage_n, " err=", werr, "/", nerr,
			" state=", inst.get("_boba_state"), " sub=", inst.get("_boba_sub"),
			" tex=", (fb.texture as Texture2D).resource_path)
		get_tree().quit(0 if werr == OK and nerr == OK else 1)
		return
	if target == "boba_floor":
		# v0.6.1 proof: Boba idling on his Stage 1 platform, cropped
		# tight on his feet at the platform surface (surface y = 240,
		# so the crop's bottom edge sits 40 px below the surface)
		await get_tree().create_timer(2.6).timeout
		await RenderingServer.frame_post_draw
		var fimg := get_viewport().get_texture().get_image()
		var ferr := fimg.get_region(Rect2i(830, 120, 450, 160)).save_png(out)
		print("SCREENSHOT boba_floor -> ", out, " err=", ferr)
		get_tree().quit(0 if ferr == OK else 1)
		return
	if target == "hammer_throw" or target == "hammer_return":
		# v1.0.2 proof: Thor-style throw on Stage 1's top platform —
		# mid-flight shoots ~0.22 s after the throw (hammer ~150 px
		# out, spinning); return waits for the "back" phase, then
		# shoots as it homes in on Nugget
		await get_tree().create_timer(0.5).timeout
		inst.player.position = Vector2(500, 240)
		inst.player.velocity = Vector2.ZERO
		inst.set("_facing", 1.0)
		inst.set("_hammer_time", 12.0)
		inst.call("_throw_hammer")
		if target == "hammer_throw":
			await get_tree().create_timer(0.22).timeout
		else:
			var waited2 := 0.0
			while waited2 < 3.0 and inst.get("_hammer_fly_phase") != "back":
				await get_tree().create_timer(0.05).timeout
				waited2 += 0.05
			await get_tree().create_timer(0.12).timeout
		await RenderingServer.frame_post_draw
		var himg := get_viewport().get_texture().get_image()
		var herr := himg.save_png(out)
		print("SCREENSHOT ", target, " -> ", out, " err=", herr,
			" fly=", (inst.get("_hammer_fly") as Node2D).position if inst.get("_hammer_fly") else Vector2.ZERO,
			" phase=", inst.get("_hammer_fly_phase"))
		get_tree().quit(0 if herr == OK else 1)
		return
	if target == "stage11_barrels":
		# v1.0.2 proof: the Stage 11 fix — poll until one of Boba's
		# thrown barrels is AIRBORNE above his platform (y < 200),
		# then shoot immediately, mid-throw
		var waited3 := 0.0
		var airborne := false
		while waited3 < 9.0 and not airborne:
			await get_tree().create_timer(0.05).timeout
			waited3 += 0.05
			for b in inst.get("_barrels"):
				if (b["node"] as Node2D).position.y < 200.0:
					airborne = true
		await RenderingServer.frame_post_draw
		var simg := get_viewport().get_texture().get_image()
		var serr := simg.save_png(out)
		print("SCREENSHOT stage11_barrels -> ", out, " err=", serr,
			" airborne=", airborne, " barrels=", (inst.get("_barrels") as Array).size())
		get_tree().quit(0 if serr == OK else 1)
		return
	if target == "story2":
		# v1.0.0: second comic page
		await get_tree().create_timer(0.4).timeout
		inst.call("advance_page")
		await get_tree().create_timer(0.4).timeout
	if target == "heli":
		# v1.0.0 proof: trigger Stage 1's clear and catch the escape
		# helicopter hovering over Boba as the cage is hooked up
		await get_tree().create_timer(0.5).timeout
		inst.call("_stage_clear")
		await get_tree().create_timer(0.9).timeout
	if target == "stage5":
		# hold the Python exposed so the boss is in frame
		await get_tree().create_timer(0.6).timeout
		var pd: Dictionary = inst.get("_boss_data")
		pd["phase"] = "exposed"
		pd["t"] = 999.0
		(inst.get("_boss") as Node2D).visible = true
		await get_tree().create_timer(0.3).timeout
	if target == "stage3":
		# catch a wrench in flight: force Monkey 1's throw, shoot mid-arc
		await get_tree().create_timer(1.3).timeout
		inst.call("throw_wrench", 0)
		await get_tree().create_timer(0.45).timeout
	else:
		await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(out)
	print("SCREENSHOT ", target, " -> ", out, " err=", err, " size=", img.get_size())
	get_tree().quit(0 if err == OK else 1)
