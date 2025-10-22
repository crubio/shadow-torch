extends Control

@onready var animate_left = $TorchLeft
@onready var animate_right = $TorchRight

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	animate_left.play("burn")
	animate_right.play("burn")

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
