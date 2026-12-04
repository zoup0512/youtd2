extends Node2D

# A compact world-space sign. Its foot points to the exact road position.
var heading: String
var caption: String
var tint: Color


func _ready():
	z_index = 24


func _draw():
	var font := Preloads.noto_sans_chinese_font
	var width := maxf(font.get_string_size(heading, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x,
			font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x) + 32
	var left := -width / 2.0
	var board := Rect2(left, -95, width, 67)
	draw_line(Vector2(0, -28), Vector2.ZERO, Color("#84633b"), 5.0)
	draw_circle(Vector2.ZERO, 4.0, tint)
	draw_rect(board, Color("#131c22ed"))
	draw_rect(board, Color("#a98859"), false, 2)
	draw_rect(Rect2(left, -95, width, 4), tint)
	draw_string(font, Vector2(left, -61), heading, HORIZONTAL_ALIGNMENT_CENTER, width, 25, Color("#fff3dc"))
	draw_string(font, Vector2(left, -37), caption, HORIZONTAL_ALIGNMENT_CENTER, width, 18, tint)
