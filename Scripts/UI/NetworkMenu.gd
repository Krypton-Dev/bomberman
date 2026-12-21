extends Control

@onready var nm = $"/root/NetworkManager"

func _on_back_pressed():
	get_tree().change_scene_to_file("res://Scripts/UI/MainMenu.tscn")


func _on_host_pressed():
	var peer = ENetMultiplayerPeer.new()
	if peer.create_server(54545, 4) != OK:
		push_error("Unable to host on port 54545")
		return
	multiplayer.set_multiplayer_peer(peer)
	nm.enable_server()
	
	get_tree().change_scene_to_file("res://Scripts/UI/LevelSelect.tscn")


func _on_join_pressed():
	get_tree().change_scene_to_file("res://Scripts/UI/JoinServer.tscn")
