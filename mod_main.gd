extends Node

const LOG_NAME := "KohanMathers-BearlyMagicalCharacters:Main"
const BEARS: Array[String] = ["Bearemy", "Beart", "Bearthany", "Grizear"]
const MODEL_SCALE := 1.2
const CARD_SIZE := Vector2(176, 176)
const SLOT_SCENE := "res://gui/character_select/character_slot/character_slot.tscn"

var _dir := ""
var _characters: Array[Resource] = []


func _init() -> void:
	_dir = ModLoaderMod.get_unpacked_dir().path_join("KohanMathers-BearlyMagicalCharacters")


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)
	_register.call_deferred()


func _register() -> void:
	var manager := get_node("/root/CharactersManager")
	for bear_name in BEARS:
		var character := _make_character(bear_name)
		if character:
			manager._characters.append(character)
			_characters.append(character)
	ModLoaderLog.info("Added %d bears" % _characters.size(), LOG_NAME)


func _make_character(bear_name: String) -> Resource:
	var file := bear_name.to_lower()
	var model_scene := load(_dir.path_join("models/%s.glb" % file)) as PackedScene
	var portrait := load(_dir.path_join("portraits/%s.png" % file)) as Texture2D
	if not model_scene or not portrait:
		ModLoaderLog.error("Missing files for " + bear_name, LOG_NAME)
		return null

	var character: Resource = load("res://characters/_character/character.gd").new()
	character.character_name = bear_name
	character.character_image = portrait
	character._body_scene = _make_body(bear_name, model_scene)
	character.animations = load("res://characters/_character/character_animations.gd").new()
	return character


func _make_body(bear_name: String, model_scene: PackedScene) -> PackedScene:
	var body := Node3D.new()
	body.set_script(load("res://characters/_character/character_body.gd"))
	body.name = bear_name

	var model := model_scene.instantiate() as Node3D
	model.name = "Model"
	model.scale = Vector3.ONE * MODEL_SCALE
	body.add_child(model)
	model.owner = body

	var source := model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var library := AnimationLibrary.new()
	for clip in ["idle", "run", "jump", "punch", "stun"]:
		var animation := source.get_animation(clip).duplicate() as Animation
		if clip in ["idle", "run", "stun"]:
			animation.loop_mode = Animation.LOOP_LINEAR
		library.add_animation(clip, animation)

	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	player.deterministic = true
	body.add_child(player)
	player.owner = body
	player.root_node = NodePath("../Model")
	player.add_animation_library("animations", library)
	body.animation_player = player

	var scene := PackedScene.new()
	scene.pack(body)
	body.free()
	return scene


func _on_node_added(node: Node) -> void:
	if node.name == &"CharactersGrid":
		node.ready.connect(_add_slots.bind(node), CONNECT_ONE_SHOT)


func _add_slots(grid: Control) -> void:
	for character in _characters:
		var slot := load(SLOT_SCENE).instantiate() as Control
		slot._character = character
		grid.add_child(slot)
	grid.add_theme_constant_override("separation", 16)
	for slot in grid.get_children():
		var image := slot.get_node("%CharacterImage") as TextureRect
		image.custom_minimum_size = CARD_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
