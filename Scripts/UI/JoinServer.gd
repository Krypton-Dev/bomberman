extends Control

@onready var input = $CenterContainer/VBoxContainer/ServerIP
@onready var nm = $"/root/NetworkManager"

func _on_back_pressed():
	get_tree().change_scene_to_file("res://Scripts/UI/NetworkMenu.tscn")


func _on_join_pressed():
	var peer = ENetMultiplayerPeer.new()
	if peer.create_client(input.text, 54545) != OK:
		input.grab_focus()
		return
	multiplayer.multiplayer_peer = peer
	nm.enable_client()
	
	get_tree().change_scene_to_file("res://Scripts/UI/LevelSelect.tscn")
