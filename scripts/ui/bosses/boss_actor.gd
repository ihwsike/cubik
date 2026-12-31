class_name BossActor
extends Node2D
## A living boss for BossAvatarPanel. Its origin is the middle of the bottom edge of the art
## window, and nothing clips it: a boss may lean out of the card and reach the cube mat.
## To add one, make a scene with a script based on this class and put it into "Boss Scenes"
## of scenes/boss_avatar_panel.tscn under its id, then add the id to RunManager.BOSS_ROSTER.

## CALM with a full bar, ANGRY after losing a third of it, SAD (and battered) with less than a third
## left, LAUGHING when the player has run out of moves.
enum Mood { CALM, ANGRY, SAD, LAUGHING }


## The boss shows up. Called when its level starts.
func enter() -> void:
	pass


## The player has scored. [param power] is the damage as a share of the full HP.
func hit(_power: float) -> void:
	pass


## Shows its signature move right now.
func act() -> void:
	pass


func set_mood(_mood: Mood) -> void:
	pass


func defeat() -> void:
	pass


## The place where the boss lives: it replaces the cafe around the cube mat. null keeps the cafe.
func make_scenery() -> BossScenery:
	return null


## Free the cube mat (true) while the unfolded net needs the room, or take it again (false).
func set_mat_needed(_needed: bool) -> void:
	pass
