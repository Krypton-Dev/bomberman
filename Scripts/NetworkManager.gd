extends Node

var is_network_game = false
var is_server = false
var is_client = false
var connected = false

signal player_joined
signal player_left
signal server_joined
signal server_disconnect
signal change_level
signal start_game
signal refresh_inventory

var player_id_peers = [-1,-1,-1,-1]

func _ready():
	multiplayer.connect("peer_connected", Callable(self, "_player_connected"))
	multiplayer.connect("peer_disconnected", Callable(self, "_player_disconnected"))
	multiplayer.connect("connected_to_server", Callable(self, "_connected_ok"))
	multiplayer.connect("connection_failed", Callable(self, "_connection_failed"))
	multiplayer.connect("server_disconnected", Callable(self, "_connection_closed"))
	
func _connected_ok():
	connected = true
	emit_signal("server_joined")
	
func reset_session():
	connected = false
	is_client = false
	is_server = false
	is_network_game = false
	player_id_peers.fill(-1)
	GameManager.game_running = false
	GameManager.active_players.clear()
	GameManager.ready_peers.clear()
	GameManager.current_scene = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()

func _connection_failed():
	reset_session()
	emit_signal("server_disconnect")
	
func _connection_closed():
	var was_playing = GameManager.game_running
	reset_session()
	if was_playing:
		get_tree().change_scene_to_file("res://Scripts/UI/JoinServer.tscn")
		return
	emit_signal("server_disconnect")
	
func _player_disconnected(id):
	if is_server and not GameManager.game_running:
		GameManager.try_start_match.call_deferred()
	print(id, " disconnected")
	var remove_positions = []
	for i in range(0, 4):
		if player_id_peers[i] == id:
			player_id_peers[i] = -1
			remove_positions.push_back(i)
			emit_signal("player_left", i+1)
			
	for i in remove_positions:
		player_id_peers.remove_at(i)
		
	if player_id_peers.size() < 4:
		for i in range(player_id_peers.size(), 4):
			player_id_peers.push_back(-1)
			
func _player_connected(id):
	if not is_server:
		return
	for i in range(0, 4):
		if player_id_peers[i] != id and player_id_peers[i] != -1:
			rpc_id(id, "add_player", i+1, player_id_peers[i])
	
func enable_server():
	is_network_game = true
	is_server = true
	is_client = false
	connected = true
	
func enable_client():
	is_network_game = true
	is_server = false
	is_client = true
	connected = false
	
func close_server():
	multiplayer.multiplayer_peer.refuse_new_connections = true
	
func get_peer_of_player(player_id):
	return player_id_peers[player_id-1]
	
func send_add_player(player_id):
	player_id_peers[player_id-1] = multiplayer.get_unique_id()
	rpc("add_player", player_id, multiplayer.get_unique_id())
	
@rpc("any_peer", "reliable") func add_player(player_id: int, peer_id: int):
	var sender := multiplayer.get_remote_sender_id()
	if sender != 1 and sender != peer_id:
		return
	if player_id < 1 or player_id > 4 or player_id_peers[player_id - 1] != -1:
		return
	player_id_peers[player_id-1] = peer_id
	emit_signal("player_joined", player_id)
	
func send_set_level(level_id):
	rpc("set_level", level_id)
	
@rpc("authority", "reliable") func set_level(level_id):
	emit_signal("change_level", level_id)

func send_start_game():
	rpc("receive_start_game")
	
@rpc("authority", "reliable") func receive_start_game():
	emit_signal("start_game")
