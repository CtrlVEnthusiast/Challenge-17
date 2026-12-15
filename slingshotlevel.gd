extends Node2D

var score: int = 0

@onready var score_label: Label = $UI/ScoreLabel


func _ready() -> void:
	update_score()


func add_score(points: int) -> void:
	score += points
	update_score()


func update_score() -> void:
	score_label.text = "Score: " + str(score)
