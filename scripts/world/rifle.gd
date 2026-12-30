extends Node3D
## Fusil de patrulla. La culata sigue el hombro y los dos brazos se resuelven
## en el espacio del esqueleto tras la locomoción.
const Detail = preload("res://scripts/world/quarters/detail.gd")
const Teams = preload("res://scripts/world/companies.gd")
var carbine := false
var aiming := false
var pitch := 0.
var treating := false
var reloading := false
var change := 0.
var sling := 0.
var magazine := Node3D.new()
var rig: Skeleton3D
var pose: Shoulder
var flash := OmniLight3D.new()
var kick := 0.
var lift := 0.


func _ready() -> void:
	var actor := get_parent() as PlayerAvatar
	if not actor.is_node_ready():
		await actor.ready
	rig = actor.get_skeleton()
	var wood := Color("#454c42") if carbine else Color("#785039")
	var iron := Color("#292f30")
	var trim := Color("#746c58")
	var art = Detail.new(self, "culata")
	art.rod(Vector3(0, -.055, -.236), Vector3(0, -.014, -.06), .056, wood, .101)
	art.box(Vector3(0, -.054, -.24), Vector3(.061, .111, .019), iron)
	art.rod(Vector3(0, -.022, -.077), Vector3(0, 0, .036), .055, wood, .054)
	art.box(Vector3(0, .018, .107), Vector3(.055, .068, .166), iron)
	art.box(Vector3(0, .054, .108), Vector3(.049, .011, .139), trim)
	magazine.position = Vector3(0, -.049, .133)
	add_child(magazine)
	var clip = Detail.new(magazine, "Cargador")
	clip.box(Vector3.ZERO, Vector3(.043, .096, .075), iron)
	clip.box(Vector3(0, -.048, 0), Vector3(.047, .009, .079), trim)
	clip.finish()
	art.rod(Vector3(0, -.005, .065), Vector3(0, -.059, .025), .012, trim)
	art.box(Vector3(0, .005, .288), Vector3(.052, .052, .233), wood)
	var tip := .48 if carbine else .673
	art.rod(Vector3(0, .032, .221), Vector3(0, .032, tip), .026, iron)
	art.box(Vector3(0, .034, tip - .035), Vector3(.031, .064, .02), iron)
	art.box(Vector3(0, .032, tip), Vector3(.035, .034, .044), iron)
	if carbine:
		art.box(Vector3(0, .077, .076), Vector3(.041, .043, .142), iron)
		for z in [.015, .13]:
			art.box(Vector3(0, .077, z), Vector3(.053, .052, .015), trim)
		art.box(Vector3(0, -.026, -.164), Vector3(.072, .087, .062), Color("#aba084"))
		art.box(Vector3(0, .01, .346), Vector3(.061, .066, .086), Color("#5b6776"))
	for z: float in [.192, .369]:
		art.box(Vector3(0, .014, z), Vector3(.059, .073, .018), iron)
	for j in 3:
		art.box(Vector3(0, .008, .32 + j * .012), Vector3(.055, .056, .009), Color("#a58e67"))
	art.rod(Vector3(.022, .032, .061), Vector3(.066, .029, .044), .014, trim)
	art.rod(Vector3(0, -.09, -.18), Vector3(0, -.222, .132), .013, wood, .021)
	art.rod(Vector3(0, -.222, .132), Vector3(0, -.01, .37), .013, wood, .021)
	art.finish()
	flash.position = Vector3(0, .036, tip + .037)
	flash.light_color = Color("#ffb566")
	flash.omni_range = 3.2
	flash.light_energy = 0.
	add_child(flash)
	pose = Shoulder.new()
	pose.weapon = self
	rig.add_child(pose)


func fire() -> void:
	kick = .78 if carbine else 1.


func _process(delta: float) -> void:
	change = move_toward(change, 1., delta * .58) if reloading else 0.
	sling = move_toward(sling, 1. if treating else 0., delta * 2.65)
	var pull := sin(PI * smoothstep(.13, .94, change))
	magazine.position = Vector3(.061 * pull, -.049 - pull * .198, .133 - .088 * pull)
	magazine.rotation.z = .39 * pull
	lift = move_toward(lift, 1. if aiming else 0., delta * 2.85)
	flash.light_energy = kick * 9. if kick > .56 else 0.
	kick = move_toward(kick, 0., delta * 5.5)


static func trace(root: Node3D, key: String, kind: String) -> void:
	var art = Detail.new(root, key)
	if kind == "marca":
		var color := Color(Teams.COLORS.get(key.get_slice("_", 2), "918172"))
		art.rod(Vector3(-.05, 0, 0), Vector3(0, 1.36, 0), .042, Detail.WOOD)
		for i in 3:
			art.rod(
				Vector3(-.155, .88 + i * .11, 0),
				Vector3(.19 + i * .02, .93 + i * .11, 0),
				.094,
				color,
				.025
			)
		for i in 2:
			art.box(Vector3(0, .07 + i * .12, 0), Vector3(.45, .14, .29), Detail.METAL, i * .36)
	else:
		for i in 5:
			var p := Vector3(art.rng.randf_range(-.32, .32), .009, art.rng.randf_range(-.29, .29))
			art.box(p, Vector3(.014, .014, .056), Detail.GOLD, i * .93)
	art.finish()


class Shoulder:
	extends SkeletonModifier3D
	var weapon: Node3D

	func _process_modification() -> void:
		var s := get_skeleton()
		if not is_instance_valid(weapon) or s == null:
			return
		var shoulder := s.get_bone_global_pose(s.find_bone("RightUpperArm")).origin
		var up: float = weapon.lift
		var recoil: float = weapon.kick
		var reload: float = sin(weapon.change * PI)
		var sling: float = weapon.sling
		var pitch: float = (
			.54 * (1. - up)
			- recoil * .09
			- up * clampf(weapon.pitch, -.65, .65)
			- .49 * reload
			+ .92 * sling
		)
		var basis := (
			Basis(Vector3.UP, .83 * (1. - up) + .33 * reload)
			* Basis(Vector3.RIGHT, pitch)
			* Basis(Vector3.BACK, -.42 * reload)
		)
		var start := (
			shoulder
			+ Vector3(.045 - .16 * sling, -.14 + .092 * up, .059 - .032 * recoil - .08 * sling)
		)
		var gun := Transform3D(basis, start + basis * Vector3(0, .042, .252))
		weapon.global_transform = s.global_transform * gun
		var clip: Vector3 = weapon.magazine.position + Vector3(.036, -.013, .0)
		var grip := Vector3(.039, -.038, .145).lerp(clip, smoothstep(.0, .34, reload))
		_arm(s, "Right", gun * Vector3(-.028, -.053, -.066), -1., sling)
		_arm(s, "Left", gun * grip, 1., sling)

	func _arm(s: Skeleton3D, side: String, wrist: Vector3, sign: float, sling: float) -> void:
		var arm := s.find_bone(side + "UpperArm")
		var elbow := s.find_bone(side + "LowerArm")
		var hand := s.find_bone(side + "Hand")
		if sling >= 1.:
			return
		wrist = wrist.lerp(s.get_bone_global_pose(hand).origin, sling)
		var start := s.get_bone_global_pose(arm).origin
		var upper := s.get_bone_pose_position(elbow).length()
		var lower := s.get_bone_pose_position(hand).length()
		var axis := start.direction_to(wrist)
		var d := clampf(start.distance_to(wrist), .05, upper + lower - .001)
		var along := (d * d + upper * upper - lower * lower) / (2. * d)
		var pole := Vector3(.53 * sign, -1., -.31).slide(axis).normalized()
		var joint := start + axis * along + pole * sqrt(maxf(0., upper * upper - along * along))
		_aim(s, arm, elbow, joint)
		_aim(s, elbow, hand, wrist)

	func _aim(s: Skeleton3D, bone: int, tip: int, goal: Vector3) -> void:
		var start := s.get_bone_global_pose(bone).origin
		var current := start.direction_to(s.get_bone_global_pose(tip).origin)
		var rot := Quaternion(current, start.direction_to(goal))
		var parent := (
			s.get_bone_global_pose(s.get_bone_parent(bone)).basis.get_rotation_quaternion()
		)
		s.set_bone_pose_rotation(
			bone, parent.inverse() * rot * parent * s.get_bone_pose_rotation(bone)
		)
