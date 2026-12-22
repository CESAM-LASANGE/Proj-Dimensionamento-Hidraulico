extends Control

const Pos = preload("res://dxf_posicoes.gd")
var valores := {}
var botoes := {}
var opcoes := ["", "ct", "cf", "prof", "nome"]

func configurar(dados: Dictionary) -> void:
	for filho in get_children():
		remove_child(filho)
		filho.queue_free()
	botoes.clear()
	valores = Pos.normalizar_nos(dados)
	custom_minimum_size = Vector2(640, 195)
	for i in range(9, 13):
		var chave := str(i)
		var b := OptionButton.new()
		b.clip_text = true
		for k in opcoes:
			b.add_item(chave + " · " + str(Pos.CAMPOS_NOS.get(k, "Omitido")))
		b.select(opcoes.find(valores[chave]))
		b.item_selected.connect(_selecionar.bind(chave))
		add_child(b)
		botoes[chave] = b
	if not resized.is_connected(_arrumar): resized.connect(_arrumar)
	_arrumar()

func _selecionar(indice: int, chave: String) -> void:
	var novo: String = opcoes[indice]
	var anterior: String = valores[chave]
	if not novo.is_empty():
		for outra in valores:
			if outra != chave and valores[outra] == novo:
				valores[outra] = anterior
				botoes[outra].select(opcoes.find(anterior))
				break
	valores[chave] = novo

func _arrumar() -> void:
	if botoes.size() != 4: return
	var x := 104.0
	var y := 79.0
	var w := minf(160, (size.x - 120) / 3)
	botoes["9"].position = Vector2(x, y - 35)
	botoes["10"].position = Vector2(x, y + 3)
	botoes["11"].position = Vector2(x + w + 12, y - 16)
	botoes["12"].position = Vector2(x + 2 * w + 24, y - 16)
	for b in botoes.values(): b.size = Vector2(w, 30)
	queue_redraw()

func _draw() -> void:
	var cor := Color("#38799d")
	var tinta := Color("#888888")
	draw_circle(Vector2(26, 151), 12, cor, false, 2, true)
	draw_line(Vector2(35, 143), Vector2(104, 79), cor, 2, true)
	draw_line(Vector2(104, 79), Vector2(264, 79), cor, 2, true)
	var fonte := ThemeDB.fallback_font
	draw_string(fonte, Vector2(12, 23), "Chamada do órgão acessório", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, tinta)
	draw_string(fonte, Vector2(104, 140), "Escolha o conteúdo de cada posição. Ao repetir um campo, as posições são trocadas.", HORIZONTAL_ALIGNMENT_LEFT, size.x - 115, 14, tinta)
