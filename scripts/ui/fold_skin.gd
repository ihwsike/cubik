class_name FoldSkin
extends Control
## The picture behind a card that can be folded, see [PaperFold].

var is_folded := false
## 0: at rest, 1: squeezed. Animated while the card folds and unfolds.
var squeeze := 0.0:
	set(value):
		squeeze = value
		_on_squeeze()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(refresh)


func set_folded(folded: bool) -> void:
	is_folded = folded
	refresh()


## Extra space around the title of the folded card: left, top, right, bottom.
func folded_margins() -> Vector4:
	return Vector4.ZERO


func refresh() -> void:
	queue_redraw()


func _on_squeeze() -> void:
	pass
