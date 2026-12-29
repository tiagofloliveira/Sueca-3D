extends CanvasLayer

func _ready():
	process_mode=Node.PROCESS_MODE_ALWAYS

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_F1,KEY_ESCAPE]:
		var game=get_parent()
		if game.mode in ["count","end"] or (game.session and game.session.screen!="game"): return
		if e.keycode==KEY_ESCAPE and not game.banner.visible: return
		game.look=Vector2.ZERO
		game.banner.visible=not game.banner.visible
		game.banner.position.y=224
		game.banner.size.y=298
		game.banner.text="Tu e "+game.g.NOMES[2]+" contra "+game.g.NOMES[1]+" e "+game.g.NOMES[3]+"\nClica numa carta para a jogar, incluindo o trunfo exposto.\nClica numa bebida, no pastel, nos tremoços ou no cigarro.\nClica na loiça vazia para pedir outra dose.\nClica no empregado para repor o que falta.\nClica no letreiro do café para mudar o volume.\nBotão direito   ·   olhar à volta\nF1   ·   voltar"
		# The turn clock and network keep running while help is open.
		get_viewport().set_input_as_handled()


