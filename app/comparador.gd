extends VBoxContainer

const Net = preload("res://net.gd")
const Vista = preload("res://previa_grafica.gd")

var main
var modo := OptionButton.new()
var alvo := OptionButton.new()
var estilo := OptionButton.new()
var grade := GridContainer.new()
var rodape := Label.new()
var caminhos := []
var vistas := []
var linhas := []
var zoom := 1.0
var centro := Vector2(0.5, 0.5)


func _opcao(barra: HBoxContainer, controle: OptionButton, nomes: Array) -> void:
	for nome in nomes:
		controle.add_item(nome)
	barra.add_child(controle)


func iniciar(m) -> void:
	main = m
	add_theme_constant_override("separation", 8)
	var barra := HBoxContainer.new()
	add_child(barra)
	_opcao(barra, modo, ["Planta", "Perfil longitudinal"])
	_opcao(barra, alvo, ["Rede completa"])
	caminhos.append(main.results.rows.values())
	var marcados := []
	for tid in Net.ordem(main.proj).order:
		if main.plan.marked.has(tid) and main.results.rows.has(tid):
			marcados.append(main.results.rows[tid])
	if not marcados.is_empty():
		alvo.add_item("Seleção")
		caminhos.append(marcados)
		alvo.select(1)
	for seq in Net.sequencias(main.proj):
		var grupo := []
		for tid in seq.trechos:
			if main.results.rows.has(tid):
				grupo.append(main.results.rows[tid])
		if not grupo.is_empty():
			alvo.add_item("Coletor " + str(seq.nome))
			caminhos.append(grupo)
	alvo.fit_to_longest_item = false
	alvo.custom_minimum_size.x = 100
	alvo.size_flags_horizontal = SIZE_EXPAND_FILL
	_opcao(barra, estilo, ["Comparar os quatro"] + Vista.NOMES)
	var ajustar := Button.new()
	ajustar.text = "Enquadrar"
	ajustar.pressed.connect(_ajustar)
	barra.add_child(ajustar)
	var imprimir := Button.new()
	imprimir.text = "Imprimir…"
	imprimir.pressed.connect(_impressao)
	barra.add_child(imprimir)
	var cad := Button.new()
	cad.text = "DXF…"
	cad.tooltip_text = "Exportar a planta ou o perfil selecionado em DXF"
	cad.pressed.connect(_exportar_dxf)
	barra.add_child(cad)
	grade.columns = 2
	grade.size_flags_vertical = SIZE_EXPAND_FILL
	grade.add_theme_constant_override("h_separation", 8)
	grade.add_theme_constant_override("v_separation", 8)
	add_child(grade)
	var nodes := Net.node_map(main.proj)
	var saidas := {}
	for r in main.results.rows.values():
		saidas[r.ni] = r.cc_m
	var siglas := {}
	for item in main.db.pvs:
		siglas[item.sigla] = item.get("sigla_imp", item.sigla)
	for i in Vista.NOMES.size():
		var vista := Vista.new()
		vista.indice = i
		vista.nodes = nodes
		vista.siglas = siglas
		vista.saidas = saidas
		vista.degrau_max = main.proj.params.degrau_max
		vista.dados_nos = main.results.nodes
		vista.size_flags_horizontal = SIZE_EXPAND_FILL
		vista.size_flags_vertical = SIZE_EXPAND_FILL
		vista.clip_contents = true
		vista.gui_input.connect(_navegar.bind(vista))
		grade.add_child(vista)
		vistas.append(vista)
	rodape.custom_minimum_size.x = 700
	rodape.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(rodape)
	modo.item_selected.connect(_atualizar)
	alvo.item_selected.connect(_atualizar)
	estilo.item_selected.connect(_exibir)
	_atualizar()


func _atualizar(_idx := 0) -> void:
	var perfil := modo.selected == 1
	alvo.set_item_disabled(0, perfil)
	if perfil and alvo.selected == 0:
		alvo.select(1)
	linhas = caminhos[alvo.selected].duplicate()
	var ok: bool = not perfil or main.preparar_perfil(linhas)
	rodape.text = ("Preliminar • " if main.motivo_bloqueio() != "" else "") + "Role para ampliar • Arraste para mover • Duplo clique para isolar • Passe o mouse para consultar valores, inclusive os indicados por …"
	if not ok:
		rodape.text = "O perfil exige um caminho contínuo. Escolha outro coletor ou marque trechos consecutivos na planta."
	var limites := {}
	if perfil and ok:
		var modelo := preload("res://profile_view.gd").new()
		modelo.rows = linhas
		limites = modelo.limites_auto()
		for r in linhas:
			for id in [r.ni, r.nf]:
				var fundo: float = main.results.nodes.get(id, {}).get("cc_min", limites.ymin)
				if fundo < limites.ymin:
					limites.ymin = fundo - limites.ypasso
		modelo.free()
	for vista in vistas:
		vista.lim = limites
		vista.perfil = perfil
		vista.rows = linhas if ok else []
	_ajustar()


func _exibir(idx: int) -> void:
	grade.columns = 2 if idx == 0 else 1
	for vista in vistas:
		vista.visible = idx == 0 or vista.indice == idx - 1
	_sincronizar()


func _ajustar() -> void:
	zoom = 1.0
	centro = Vector2(0.5, 0.5)
	_sincronizar()


func _sincronizar() -> void:
	for vista in vistas:
		vista.zoom = zoom
		vista.centro = centro
		vista.queue_redraw()


func _navegar(ev: InputEvent, vista: Control) -> void:
	var area: Rect2 = vista.area_util()
	if ev is InputEventMouseButton and ev.pressed:
		if ev.double_click and ev.button_index == MOUSE_BUTTON_LEFT:
			var idx: int = vista.indice + 1 if estilo.selected == 0 else 0
			estilo.select(idx)
			_exibir(idx)
			return
		if ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var anterior := zoom
			zoom = clampf(zoom * (1.3 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.3), 1, 128)
			centro += (ev.position - area.get_center()) / area.size * (1.0 / anterior - 1.0 / zoom)
			vista.accept_event()
	elif ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
		centro -= ev.relative / area.size / zoom
	else:
		return
	var limite := Vector2.ONE * (0.5 / zoom)
	centro = centro.clamp(limite, Vector2.ONE - limite)
	_sincronizar()

func _impressao() -> void:
	var janela := preload("res://impressao_escala.gd").new()
	add_child(janela)
	janela.iniciar(self)



func _exportar_dxf() -> void:
	var janela := preload("res://impressao_escala.gd").new()
	add_child(janela)
	janela.iniciar(self, true)
