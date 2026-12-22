extends Control

const Pos = preload("res://dxf_posicoes.gd")
var valores := {}
var botoes := {}

func configurar(posicoes: Dictionary) -> void:
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()
	botoes.clear()
	valores = Pos.normalizar(posicoes)
	custom_minimum_size = Vector2(700, 230)
	for i in range(1, 9):
		var chave := str(i)
		var b := MenuButton.new()
		b.flat = false
		b.clip_text = true
		b.tooltip_text = "Selecionar parâmetros da posição " + chave
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(b)
		botoes[chave] = b
		var menu := b.get_popup()
		menu.hide_on_checkable_item_selection = false
		var idx := 0
		for k in Pos.CAMPOS:
			menu.add_check_item(Pos.CAMPOS[k], idx)
			menu.set_item_metadata(idx, k)
			menu.set_item_checked(idx, valores[chave].has(k))
			idx += 1
		menu.id_pressed.connect(_alternar.bind(chave))
		atualizar_botao(chave)
	if not resized.is_connected(_arrumar): resized.connect(_arrumar)
	_arrumar()

func _alternar(id: int, chave: String) -> void:
	var menu: PopupMenu = botoes[chave].get_popup()
	var k: String = menu.get_item_metadata(id)
	if valores[chave].has(k):
		valores[chave].erase(k)
	else:
		valores[chave].append(k)
	menu.set_item_checked(id, valores[chave].has(k))
	atualizar_botao(chave)

func atualizar_botao(chave: String) -> void:
	var nomes := PackedStringArray()
	for k in valores[chave]: nomes.append(Pos.SIGLAS.get(k, k))
	var descricao := ", ".join(nomes) if not nomes.is_empty() else "—"
	botoes[chave].text = chave + " · " + descricao
	botoes[chave].tooltip_text = "Posição " + chave + " — " + descricao

func _arrumar() -> void:
	if botoes.size() != 8: return
	var w := size.x
	var bw := minf(138, (w - 100) / 3)
	var cx := w / 2
	var y := 119.0
	var pontos := {
		"1": Vector2(cx - bw / 2, y - 29), "2": Vector2(cx - bw / 2, y - 56),
		"3": Vector2(cx - bw / 2, y + 3), "4": Vector2(cx - bw / 2, y + 30),
		"5": Vector2(w - 43 - bw, y - 29), "6": Vector2(w - 43 - bw, y + 3),
		"7": Vector2(43, y - 29), "8": Vector2(43, y + 3)
	}
	for k in botoes:
		botoes[k].position = pontos[k]
		botoes[k].size = Vector2(bw, 27)
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var y := 119.0
	var cor := Color("#38799d")
	var tinta := Color("#888888")
	draw_line(Vector2(26, y), Vector2(w - 26, y), cor, 2, true)
	draw_line(Vector2(26, y - 12), Vector2(26, 42), tinta, 1, true)
	draw_line(Vector2(26, 42), Vector2(160, 42), tinta, 1, true)
	draw_line(Vector2(w - 26, y - 12), Vector2(w - 26, 42), tinta, 1, true)
	draw_line(Vector2(w - 26, 42), Vector2(w - 160, 42), tinta, 1, true)
	draw_circle(Vector2(26, y), 12, cor, false, 2, true)
	draw_circle(Vector2(w - 26, y), 12, cor, false, 2, true)
	var x := w / 2
	draw_colored_polygon(PackedVector2Array([Vector2(x - 10, y), Vector2(x + 10, y - 7), Vector2(x + 10, y + 7)]), cor)
	var fonte := ThemeDB.fallback_font
	draw_string(fonte, Vector2(12, 20), "Jusante (J)", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, tinta)
	draw_string(fonte, Vector2(w - 145, 20), "Montante (M)", HORIZONTAL_ALIGNMENT_RIGHT, 133, 14, tinta)
	draw_string(fonte, Vector2(32, 38), "CT J / CC J", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, tinta)
	draw_string(fonte, Vector2(w - 157, 38), "CT M / CC M", HORIZONTAL_ALIGNMENT_RIGHT, 124, 13, tinta)
	draw_string(fonte, Vector2(x - 85, 20), "Fluxo ←", HORIZONTAL_ALIGNMENT_CENTER, 170, 14, tinta)
	draw_string(fonte, Vector2(12, 211), "Selecione os parâmetros em cada posição. É possível marcar vários.", HORIZONTAL_ALIGNMENT_LEFT, w - 24, 14, tinta)
