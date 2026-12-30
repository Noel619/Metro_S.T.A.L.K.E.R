extends SceneTree


func _initialize():
	run.call_deferred()


func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	var clips = {}
	for name in ["llamador", "inquilino"]:
		clips[name] = {}
		for clip in (
			["reposo", "carrera", "imitacion", "embestida"]
			if name == "llamador"
			else ["escucha", "aparicion"]
		):
			var actor = (
				load(
					"res://scripts/world/" + ("caller" if name == "llamador" else "tenant") + ".gd"
				)
				. new()
			)
			var fps = 30
			var frames = 120
			if name == "inquilino":
				frames = 138
				actor.exhibition = true
			root.add_child(actor)
			if name == "llamador":
				if clip == "carrera":
					actor.moving = true
					actor._step = 1
				elif clip == "imitacion":
					actor.imitate()
				elif clip == "embestida":
					actor.lunge()
			elif clip == "aparicion":
				actor.emerge_demo(true)
			var rig = actor._rig
			var track = {}
			var last = {}
			for j in frames + 1:
				actor._process(0.0 if j == 0 else 1.0 / fps)
				for i in rig.get_bone_count():
					var bone = rig.get_bone_name(i)
					if not track.has(bone):
						track[bone] = {"rotation": [], "translation": [], "scale": []}
					var trans = rig.get_bone_pose_position(i)
					if i == 0:
						trans += rig.position
					var sc = rig.get_bone_pose_scale(i)
					var q = rig.get_bone_pose_rotation(i).normalized()
					if last.has(i) and q.dot(last[i]) < 0:
						q = -q
					last[i] = q
					track[bone].rotation.append([q.x, q.y, q.z, q.w])
					track[bone].translation.append([trans.x, trans.y, trans.z])
					track[bone].scale.append([sc.x, sc.y, sc.z])
			clips[name][clip] = track
			actor.free()
	var file = FileAccess.open("res://build/poses.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(clips))
	file.close()
	quit()
