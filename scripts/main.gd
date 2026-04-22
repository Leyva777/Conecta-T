extends Node2D

class_name GameManager

@export var num_fichas: int = 40

var board: Board
var ui_layer: Node
var board_visual: BoardVisual
var current_player: int = 1
var game_over: bool = false
var match_over: bool = false
var winner: int = 0

var score_player1: int = 0
var score_player2: int = 0
var round_number: int = 0

var turn_time_left: float = 33.0
var decorative_pieces = []

func _ready() -> void:
	board = get_node_or_null("Board") as Board
	ui_layer = get_node_or_null("UI")
	board_visual = get_node_or_null("BoardVisual") as BoardVisual

	if not board or not board_visual:
		return

	call_deferred("center_board")
	
	create_decorative_pieces()
	setup_game()

func center_board() -> void:
	if not board_visual or not board:
		return
		
	var screen_width = ProjectSettings.get_setting("display/window/size/viewport_width")
	if screen_width == null or screen_width == 0:
		var viewport_size = get_viewport_rect().size
		screen_width = viewport_size.x

	var board_width: float = board.COLS * (BoardVisual.PIECE_SIZE + BoardVisual.PADDING)
	var board_height: float = board.ROWS * (BoardVisual.PIECE_SIZE + BoardVisual.PADDING)
	
	board_visual.position.x = (screen_width - board_width) / 2.0
	board_visual.position.y = 100.0

func _process(delta: float) -> void:
	if not decorative_pieces.is_empty():
		var viewport_size = get_viewport_rect().size
		for piece in decorative_pieces:
			piece["x"] += piece["velocity"].x * delta
			piece["y"] += piece["velocity"].y * delta
			
			if piece["x"] < -150 or piece["x"] > viewport_size.x + 150:
				piece["velocity"].x *= -1
			if piece["y"] < -150 or piece["y"] > viewport_size.y + 150:
				piece["velocity"].y *= -1
				
		_refresh_visual()

	if not game_over and not match_over:
		if turn_time_left > 0:
			turn_time_left -= delta
			
			if turn_time_left <= 0:
				turn_time_left = 33.0
				current_player = 2 if current_player == 1 else 1
				if ui_layer and ui_layer.has_method("update_turn_display"):
					ui_layer.update_turn_display(current_player)
					
		if ui_layer and ui_layer.has_method("update_timer_display"):
			ui_layer.update_timer_display(int(ceil(turn_time_left)))

func create_decorative_pieces() -> void:
	var viewport_size = get_viewport_rect().size
	decorative_pieces.clear()
	
	for i in range(num_fichas):
		var piece = {
			"size": randf_range(20.0, 75.0),
			"color": Color(1.0, 0.2, 0.2) if i % 2 == 0 else Color(1.0, 0.9, 0.0),
			"opacity": 1.0,
			"velocity": Vector2(randf_range(-70, 70), randf_range(-70, 70))
		}
		
		if i % 2 == 0:
			piece["x"] = randf_range(-200, viewport_size.x * 0.25)
		else:
			piece["x"] = randf_range(viewport_size.x * 0.75, viewport_size.x + 200)
			
		piece["y"] = randf_range(-100, viewport_size.y + 100)
		decorative_pieces.append(piece)

func setup_game() -> void:
	board.reset_board()
	current_player = randi_range(1, 2) # TURNO INICIAL ALEATORIO
	turn_time_left = 33.0 
	
	game_over = false
	match_over = false 
	winner = 0
	round_number = 0
	score_player1 = 0
	score_player2 = 0
	
	if ui_layer and ui_layer.has_method("update_turn_display"):
		ui_layer.update_turn_display(current_player)
	if ui_layer and ui_layer.has_method("update_score_display"):
		ui_layer.update_score_display(score_player1, score_player2)
	_refresh_visual()

func _input(event: InputEvent) -> void:
	if not board or match_over:
		return
	
	if event.is_action_pressed("ui_cancel"):
		setup_game()
		return
	
	if game_over:
		if event.is_action_pressed("ui_accept"):
			reset_round() 
		return
	
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var mouse_pos = get_local_mouse_position()
			var local_mouse = mouse_pos - board_visual.position
			var col = get_column_from_position(local_mouse.x)
			
			if col >= 0 and col < board.COLS:
				place_piece(col)
				get_tree().root.set_input_as_handled()

func get_column_from_position(x: float) -> int:
	if x < 0:
		return -1
	var col_width: float = BoardVisual.PIECE_SIZE + BoardVisual.PADDING
	var board_width: float = board.COLS * col_width
	if x > board_width:
		return -1
	return int(x / col_width)

func place_piece(col: int) -> void:
	if board.place_piece(col, current_player):
		var row = board.ROWS - board.next_row[col]
		turn_time_left = 33.0
		
		if board.check_winner(col, row, current_player):
			game_over = true
			winner = current_player
			round_number += 1
			turn_time_left = 33.0
			if ui_layer and ui_layer.has_method("update_timer_display"):
				ui_layer.update_timer_display(int(ceil(turn_time_left)))
			
			if current_player == 1:
				score_player1 += 1
			else:
				score_player2 += 1
			
			_refresh_visual()
			
			if ui_layer and ui_layer.has_method("show_winner"):
				ui_layer.show_winner(current_player)
				
			if score_player1 >= 3 or score_player2 >= 3:
				match_over = true
				var match_winner_name = "ROJO" if score_player1 >= 3 else "AMARILLO"
				await get_tree().create_timer(1.0).timeout 
				show_match_winner_screen(match_winner_name)
			else:
				await get_tree().create_timer(2.0).timeout
				reset_round()
			
		elif board.is_board_full():
			game_over = true
			round_number += 1
			turn_time_left = 33.0
			if ui_layer and ui_layer.has_method("update_timer_display"):
				ui_layer.update_timer_display(int(ceil(turn_time_left)))
			_refresh_visual()
			
			if ui_layer and ui_layer.has_method("show_draw"):
				ui_layer.show_draw()
			
			await get_tree().create_timer(2.0).timeout
			reset_round()
		else:
			current_player = 2 if current_player == 1 else 1
			if ui_layer and ui_layer.has_method("update_turn_display"):
				ui_layer.update_turn_display(current_player)
		
		_refresh_visual()

func show_match_winner_screen(winner_name: String) -> void:
	var overlay = CanvasLayer.new()
	overlay.layer = 100 
	add_child(overlay)
	
	var bg = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0, 0, 0, 0.85) 
	overlay.add_child(bg)
	
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 30)
	center.add_child(vbox)
	
	var label = Label.new()
	label.text = "¡EL JUGADOR " + winner_name + " GANA LA PARTIDA!"
	label.add_theme_font_size_override("font_size", 48)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2) if winner_name == "ROJO" else Color(1.0, 0.9, 0.0))
	vbox.add_child(label)
	
	var button = Button.new()
	button.text = "Volver a Jugar"
	button.add_theme_font_size_override("font_size", 32)
	
	button.pressed.connect(func(): 
		overlay.queue_free()
		setup_game()
	)
	vbox.add_child(button)

func _refresh_visual() -> void:
	if board_visual:
		board_visual.refresh()

func reset_round() -> void:
	if match_over:
		return
	board.reset_board()
	current_player = randi_range(1, 2)
	turn_time_left = 33.0
	
	game_over = false
	winner = 0
	if ui_layer and ui_layer.has_method("update_turn_display"):
		ui_layer.update_turn_display(current_player)
	if ui_layer and ui_layer.has_method("update_score_display"):
		ui_layer.update_score_display(score_player1, score_player2)
	_refresh_visual()


