extends StaticBody2D

enum BlockType {
	DEFAULT
}

@export var type: BlockType = BlockType.DEFAULT
@onready var gm = $"/root/GameManager"

func damage(player_id):
	gm.on_destoryable_destroyed.call_deferred(self, player_id)
	queue_free()
