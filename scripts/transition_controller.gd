extends Node2D

@onready var animation = $AnimationPlayer

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	animation.play("RESET")

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	
func fade_in() -> void:
	animation.play("fade_in")
	
func fade_out() -> void:
	animation.play("fade_out")

func fade_in_and_wait() -> void:
	"""Fade in and wait for animation to complete"""
	animation.play("fade_in")
	await animation.animation_finished

func fade_out_and_wait() -> void:
	"""Fade out and wait for animation to complete"""
	animation.play("fade_out")
	await animation.animation_finished
