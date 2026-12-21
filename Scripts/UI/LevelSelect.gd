extends Control

const levels = [
	{ 
		name = "Dev Level",
		path = "res://Levels/Dev.tscn"
	},
	{ 
		name = "Desert",
		path = "res://Levels/Desert.tscn"
	},
]

const free_labels = [
	{input_method = "keyboard1", label = "[center]Press [color=%s]%s[/color] to join[/center]", action = "player1_fire"},
	{input_method = "keyboard2", label = "[center]Press [color=%s]%s[/color] to join[/center]", action = "player2_fire"},
	{input_method = "keyboard3", label = "[center]Press [color=%s]%s[/color] to join[/center]", action = "player3_fire"},
	{input_method = "keyboard4", label = "[center]Press [color=%s]%s[/color] to join[/center]", action = "player4_fire"},
	{input_method = "gamepad", label = "[center]Press [color=%s]any button[/color] to join[/center]", action = null}
]

@onready var level_label = $CenterContainer/VBoxContainer/LevelSelector/Label
@onready var network_label = $MarginContainer/NetworkLabel
@onready var viewport = $CenterContainer/VBoxContainer/SubViewportContainer/PreviewViewport
@onready var player1 = $CenterContainer/VBoxContainer/Player1
@onready var player2 = $CenterContainer/VBoxContainer/Player2
@onready var player3 = $CenterContainer/VBoxContainer/Player3
@onready var player4 = $CenterContainer/VBoxContainer/Player4
@onready var gm = $"/root/GameManager"
@onready var nm = $"/root/NetworkManager"

var players = null

var player_count = 0
var current_level_index = 0
var switch_timer = 2
var free_label_index = 0

var used_input_methods = []
var controller_state = {}

func _ready():
	players = [
		{ ui = player1, input_method = null },
		{ ui = player2, input_method = null },
		{ ui = player3, input_method = null },
		{ ui = player4, input_method = null }
	]
	
	show_level(levels[current_level_index])
	update_player_display()
	
	if nm.is_network_game:
		nm.connect("player_joined", Callable(self, "_on_player_joined"))
		nm.connect("player_left", Callable(self, "_on_player_left"))
		nm.connect("server_joined", Callable(self, "_on_joined"))
		nm.connect("server_disconnect", Callable(self, "_on_leave"))
		nm.connect("change_level", Callable(self, "_on_change_level"))
		nm.connect("start_game", Callable(self, "_on_start_game"))
		
		if nm.is_server:
			network_label.text = "Hosting server"
		else:
			network_label.text = "Joining server"
	else:
		network_label.text = "Local game"
		
func _on_player_joined(player_id):
	add_player("network", player_id)
	
func _on_player_left(player_id):
	remove_player(player_id)
	
func _on_joined():
	network_label.text = "Server joined"
	
func _on_leave():
	get_tree().change_scene_to_file("res://Scripts/UI/JoinServer.tscn")
	
func _on_change_level(level_id):
	current_level_index = level_id
	print("change level to ", level_id)
	show_level(levels[current_level_index])
	
func _on_start_game():
	start_game()
	
func _process(delta):
	if Input.is_action_just_pressed("player1_fire"):
		if not used_input_methods.has("keyboard1"):
			add_player("keyboard1")
	if Input.is_action_just_pressed("player2_fire"):
		if not used_input_methods.has("keyboard2"):
			add_player("keyboard2")
	if Input.is_action_just_pressed("player3_fire"):
		if not used_input_methods.has("keyboard3"):
			add_player("keyboard3")
	if Input.is_action_just_pressed("player4_fire"):
		if not used_input_methods.has("keyboard4"):
			add_player("keyboard4")
			
	for controller in Input.get_connected_joypads():
		if not controller_state.has(controller):
			controller_state[controller] = false
			
		if Input.is_joy_button_pressed(controller, JOY_BUTTON_A):
			if not controller_state[controller]:
				if not used_input_methods.has("controller" + str(controller)):
					add_player("controller" + str(controller))
			controller_state[controller] = true
		else:
			controller_state[controller] = false
			
	switch_timer -= delta
	if switch_timer <= 0:
		switch_join_text()
		switch_timer = 2
	
func show_level(level):
	level_label.text = level["name"]
	generate_preview(level["path"])

func generate_preview(scenePath: String):
	for child in viewport.get_children():
		child.queue_free()
	
	var scene: Node = load(scenePath).instantiate()
	scene.preview = true
	scene.get_node("UI").queue_free()
	
	scene.set_process(false)
	scene.set_process_input(false)
	scene.set_physics_process(false)
	viewport.add_child(scene)

func _on_next_pressed():
	if not nm.is_network_game or nm.is_server:
		if current_level_index + 1 < levels.size():
			current_level_index += 1
			if nm.is_network_game:
				nm.send_set_level(current_level_index)
			show_level(levels[current_level_index])

func _on_prev_pressed():
	if not nm.is_network_game or nm.is_server:
		if current_level_index - 1 >= 0:
			current_level_index -= 1
			if nm.is_network_game:
				nm.send_set_level(current_level_index)
			show_level(levels[current_level_index])

func _on_start_pressed():
	if not nm.is_network_game or nm.is_server:
		if nm.is_network_game:
			nm.close_server()
			nm.send_start_game()
		gm.set_multiplayer_authority(1)
		start_game()

func _on_back_pressed():
	nm.reset_session()
	get_tree().change_scene_to_file("res://Scripts/UI/MainMenu.tscn")
	
func start_game():
	get_tree().change_scene_to_file(levels[current_level_index]["path"])
	
func add_player(input, player_id = -1):
	if player_count >= 4:
		return
	
	if input != "network":
		if nm.is_network_game:
			nm.send_add_player(player_count + 1)
		used_input_methods.push_back(input)
		
	players[player_count].input_method = input
	player_count = player_count + 1
	
	gm.add_player(input)
	
	update_player_display()
	
func remove_player(player_id):
	players[player_id-1].input_method = null
	player_count -= 1
	
	# Move players up if needed
	var reassign = []
	for i in range(player_id, 4):
		if players[i].input_method != null:
			reassign.push_back(players[i].input_method)
			players[i].input_method = null
	
	if not reassign.is_empty():
		for i in range(player_id-1, player_id - 1 + reassign.size()):
			players[i].input_method = reassign.pop_front()
	
	update_player_display()
	
func update_player_display():
	for i in range(player_count):
		var label = players[i].ui.get_node("Label")
		label.text = "[center][color=" + get_player_color(i) + "]Player " + str(i+1) + "[/color]  [img=26x26]" + get_input_icon(players[i].input_method) + "[/img][/center]"
		players[i].ui.show()
		
	if player_count == 4:
		return # we have no more player spaces available
		
	players[player_count].ui.show()
	var free_label = players[player_count].ui.get_node("Label")
	var action = free_labels[free_label_index].action
	var formats = [get_player_color(player_count)]
	if action != null:
		var action_list = InputMap.action_get_events(action)
		if action_list != null and not action_list.is_empty():
			formats.push_back(action_list.front().as_text())
	
	free_label.text = free_labels[free_label_index].label % (formats)
		
	for i in range(player_count + 1, 4):
		players[i].ui.hide()
		
func switch_join_text():
	free_label_index += 1
	if free_label_index >= free_labels.size():
		free_label_index = 0
		
	if used_input_methods.has(free_labels[free_label_index].input_method):
		switch_join_text() # input method is used switch again
		
	update_player_display()
	
func get_player_color(player_id):
	if player_id == 0:
		return "#28b162"
	if player_id == 1:
		return "#a03939"
	if player_id == 2:
		return "#398ea0"
	if player_id == 3:
		return "#8739a0"
		
func get_input_icon(input_method: String):
	if input_method.begins_with("keyboard"):
		return "Assets/UI/" + input_method + ".png"
	if input_method.begins_with("controller"):
		var input_device_id = int(input_method.trim_prefix("controller"))
		return "Assets/UI/controller" + str(input_device_id+1) + ".png"
	if input_method.begins_with("network"):
		return "Assets/UI/WIFI.png" #todo

func _on_connected():
	network_label.text = "Server joined"
