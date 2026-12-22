extends ConfirmationDialog

const Exportador = preload("res://planta_dxf.gd")
const Pos = preload("res://dxf_posicoes.gd")
const Marcador = preload("res://marcador_trecho.gd")
const MarcadorOrgao = preload("res://marcador_orgao.gd")
const CAMPOS := {"nome": "Nome do trecho", "L": "Comprimento", "material": "Material", "d": "Diâmetro", "i": "Declividade", "v_f": "Velocidade final", "qj_i": "Vazão inicial", "qj_f": "Vazão final", "yd_f": "Lâmina relativa"}
const CAMADAS := {"rede": "Rede", "ruas": "Ruas", "topo": "Topografia / curvas", "malha": "Malha", "margem": "Margem", "pontos": "Pontos cotados", "interferencias": "Interferências"}
var main
var padrao := OptionButton.new()
var escala := SpinBox.new()
var caixas := {}
var personalizar := Button.new()
var estado := {}
var resumo := Label.new()
var arquivo := FileDialog.new()


static func padrao_custom() -> Dictionary:
	var campos := {}
	var ordem := 0
	for k in CAMPOS:
		campos[k] = {"pos": 1 if k == "nome" else (2 if k in ["L", "d", "i"] else 0), "ordem": ordem}
		ordem += 1
	var cfg := {"campos": campos, "nos": {"nome": true, "ct": true, "cf": true, "prof": true},
		"altura": 2.5, "seta": 4.0, "decimais": 3,
		"layers": {"rede": "REDE", "setas": "SETAS", "nos": "PVS", "textos": "TEXTOS", "cotas": "COTAS", "ruas": "RUAS", "topo": "CURVAS_NIVEL", "malha": "MALHA", "margem": "MARGEM", "pontos": "PONTOS_COTADOS", "interferencias": "INTERFERENCIAS"},
		"cores": {"rede": 5, "setas": 1, "nos": 7, "textos": 7, "cotas": 1, "ruas": 8, "topo": 30, "malha": 9, "margem": 6, "pontos": 4, "interferencias": 140},
		"chamada_horizontal": true, "espessura": 0.0, "espessuras": {"rede": 0.0, "setas": 0.0, "nos": 0.0, "textos": 0.0, "cotas": 0.0, "ruas": 0.0, "topo": 0.0, "malha": 0.0, "margem": 0.0, "pontos": 0.0, "interferencias": 0.0}}
	for k in Pos.CAMADAS_TEXTO:
		cfg.layers["txt_" + str(k)] = Pos.CAMADAS_TEXTO[k]
		cfg.cores["txt_" + str(k)] = 7
		cfg.espessuras["txt_" + str(k)] = 0.0
	for k in {"pv": "PV", "tl": "TL", "pv_tq": "PV_TQ", "tp": "TP", "tr": "TR", "tt": "TT", "cp": "CP", "pi": "PI", "tq": "TQ", "ct": "TXT_COTA_TERRENO", "cc": "TXT_COTA_COLETOR", "legenda": "LEGENDA_DXF"}:
		cfg.layers[k] = {"pv": "PV", "tl": "TL", "pv_tq": "PV_TQ", "tp": "TP", "tr": "TR", "tt": "TT", "cp": "CP", "pi": "PI", "tq": "TQ", "ct": "TXT_COTA_TERRENO", "cc": "TXT_COTA_COLETOR", "legenda": "LEGENDA_DXF"}[k]
		cfg.cores[k] = 7
		cfg.espessuras[k] = 0.0
	cfg.layers["num_no"] = "TXT_NOME_NO"
	cfg.cores["num_no"] = 7
	cfg.espessuras["num_no"] = 0.0
	return cfg


static func normalizar_custom(dados: Dictionary) -> Dictionary:
	var base := padrao_custom()
	for k in base.keys():
		if not dados.has(k): continue
		if base[k] is Dictionary and dados[k] is Dictionary:
			for sub in base[k].keys():
				if dados[k].has(sub):
					base[k][sub] = dados[k][sub]
		else:
			base[k] = dados[k]

	if not dados.has("chamada_horizontal"):
		base.nos["prof"] = true
	if dados.get("posicoes") is Dictionary:
		base["posicoes"] = Pos.normalizar(dados.posicoes)
	if dados.get("posicoes_nos") is Dictionary:
		base["posicoes_nos"] = Pos.normalizar_nos(dados.posicoes_nos)
	return base


static func escrever_padrao_texto(custom: Dictionary) -> String:
	return JSON.stringify({"formato": "OpenEsg-padrao-DXF", "versao": 1, "personalizado": normalizar_custom(custom)}, "  ", true) + "\n"

static func ler_padrao_texto(texto: String) -> Dictionary:
	var dados = JSON.parse_string(texto)
	if not dados is Dictionary or dados.get("formato") != "OpenEsg-padrao-DXF" or int(dados.get("versao", 0)) != 1:
		return {"ok": false, "erro": "Arquivo de padrão DXF inválido ou versão não suportada."}
	var custom = dados.get("personalizado")
	if not custom is Dictionary or not custom.get("layers") is Dictionary or not custom.get("campos") is Dictionary or not custom.get("nos") is Dictionary:
		return {"ok": false, "erro": "O padrão está incompleto."}
	var base := padrao_custom()
	for k in ["altura", "seta", "decimais", "espessura"]:
		if custom.has(k) and not (custom[k] is float or custom[k] is int):
			return {"ok": false, "erro": "Valor numérico inválido: " + k}
	for k in CAMPOS:
		var campo = custom.campos.get(k)
		if not campo is Dictionary or not (campo.get("pos") is float or campo.get("pos") is int) or not (campo.get("ordem") is float or campo.get("ordem") is int):
			return {"ok": false, "erro": "Configuração de campo inválida: " + str(k)}
	for k in ["layers", "cores", "espessuras"]:
		if not custom.get(k) is Dictionary:
			return {"ok": false, "erro": "Seção inválida: " + str(k)}
		for chave in base[k]:
			if not custom[k].has(chave): continue
			var valor = custom[k][chave]
			if k == "layers" and not valor is String or k != "layers" and not (valor is float or valor is int):
				return {"ok": false, "erro": "Valor inválido na seção " + str(k)}
	return {"ok": true, "custom": normalizar_custom(custom)}


func _linha(p: Container, nome: String, controle: Control) -> void:
	var h := HBoxContainer.new()
	p.add_child(h)
	var l := Label.new()
	l.text = nome
	l.custom_minimum_size.x = 150
	h.add_child(l)
	h.add_child(controle)
	controle.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func iniciar(m) -> void:
	main = m
	var projeto_cfg: Dictionary = main.proj.get("dxf_exportacao", {})
	title = "Exportar planta para DXF"
	ok_button_text = "Exportar…"
	get_cancel_button().text = "Cancelar"
	dialog_hide_on_ok = false
	var v := VBoxContainer.new()
	add_child(v)
	var titulo := Label.new()
	titulo.text = "Camadas a exportar"
	v.add_child(titulo)
	for k in CAMADAS:
		var c := CheckBox.new()
		c.text = CAMADAS[k]
		var disponivel: bool = true
		match k:
			"rede": disponivel = not main.proj.get("trechos", []).is_empty()
			"ruas": disponivel = not main.topo.ruas.is_empty()
			"topo": disponivel = not main.topo.curvas.is_empty()
			"pontos": disponivel = not main.topo.pontos.is_empty()
			"interferencias": disponivel = not main.proj.get("interferencias", {}).get("feicoes", []).is_empty()
			"malha", "margem": disponivel = not main.proj.get("area", {}).is_empty()
		c.disabled = not disponivel
		c.button_pressed = disponivel and bool(projeto_cfg.get("camadas", {}).get(k, main.opts.get("exp_" + str(k), true)))
		v.add_child(c)
		caixas[k] = c
		c.toggled.connect(_validar)
	escala.min_value = 1
	escala.max_value = 100000
	escala.allow_greater = true
	escala.step = 1
	escala.value = maxf(1, float(projeto_cfg.get("escala", main.opts.get("exp_escala", 1000))))
	_linha(v, "Escala 1:", escala)
	for nome in ["SANCAD", "CESG", "Personalizado"]:
		padrao.add_item(nome)
	_linha(v, "Padrão gráfico", padrao)
	padrao.select(clampi(int(projeto_cfg.get("padrao", 0)), 0, 2))
	padrao.item_selected.connect(_mudar)
	personalizar.text = "Configurar personalizado…"
	personalizar.pressed.connect(_configurar)
	v.add_child(personalizar)
	estado = padrao_custom()
	if projeto_cfg.get("custom") is Dictionary:
		estado = normalizar_custom(projeto_cfg.custom)
	else:
		estado["posicoes"] = Pos.padrao()
	resumo.name = "ModoExportacaoDXF"
	resumo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	resumo.custom_minimum_size.x = 380
	v.add_child(resumo)
	arquivo.use_native_dialog = DisplayServer.get_name() != "headless" and not OS.has_environment("DIMESGOTO_TESTS")
	arquivo.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	arquivo.access = FileDialog.ACCESS_FILESYSTEM
	arquivo.title = "Salvar planta DXF"
	arquivo.add_filter("*.dxf", "Desenho DXF")
	add_child(arquivo)
	arquivo.file_selected.connect(_salvar)
	confirmed.connect(_escolher)
	canceled.connect(queue_free)
	close_requested.connect(queue_free)
	_mudar()
	popup_centered(Vector2i(440, 475))


func _mudar(_i := 0) -> void:
	personalizar.visible = padrao.selected == 2
	_validar()


func _validar(_v = null) -> void:
	var algum := false
	for c in caixas.values():
		algum = algum or c.button_pressed
	get_ok_button().disabled = not algum or not is_finite(escala.value) or escala.value < 1
	var motivo: String = main.motivo_bloqueio()
	# motivo do bloqueio com os trechos impeditivos (fase 8, SPEC-8.05)
	resumo.text = "Rede com resultados aprovados e atuais." if motivo == "" else "O traçado será exportado sem resultados hidráulicos: %s." % motivo
	if not algum:
		resumo.text = "Selecione ao menos uma camada."


func _aba(abas: TabContainer, titulo: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = titulo
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	abas.add_child(scroll)
	var conteudo := VBoxContainer.new()
	conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(conteudo)
	return conteudo


func _configurar() -> void:
	var d := ConfirmationDialog.new()
	d.title = "Padrão personalizado"
	d.ok_button_text = "Aplicar"
	d.get_cancel_button().text = "Cancelar"
	add_child(d)
	var abas := TabContainer.new()
	abas.custom_minimum_size = Vector2(700, 490)
	d.add_child(abas)
	var v := _aba(abas, "Trecho típico")
	var titulo := Label.new()
	titulo.text = "Trecho típico — posições dos rótulos"
	v.add_child(titulo)
	var marcador := Marcador.new()
	v.add_child(marcador)
	marcador.configurar(estado.get("posicoes", Pos.de_campos(estado.campos)))
	var legenda := Label.new()
	legenda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var itens := PackedStringArray()
	for k in Pos.CAMPOS:
		var unidade := str(Pos.UNIDADES[k])
		itens.append(str(Pos.SIGLAS[k]) + " = " + str(Pos.CAMPOS[k]) + (" (" + unidade + ")" if not unidade.is_empty() else ""))
	legenda.text = "Legenda\n" + "   •   ".join(itens)
	v.add_child(legenda)
	v = _aba(abas, "Dispositivos")
	var marcador_orgao := MarcadorOrgao.new()
	v.add_child(marcador_orgao)
	marcador_orgao.configurar(estado.get("posicoes_nos", Pos.nos_de_campos(estado.nos)))
	var legenda_nos := Label.new()
	legenda_nos.text = "9 e 10 ficam empilhadas. 11 e 12 ficam à direita, junto à chamada."
	legenda_nos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(legenda_nos)
	v = _aba(abas, "Aparência")
	var numeros := {}
	for k in {"altura": "Altura do texto (mm)", "seta": "Comprimento da seta (mm)", "decimais": "Casas decimais"}:
		var n := SpinBox.new()
		n.min_value = 0 if k in ["decimais", "espessura"] else 0.1
		n.max_value = 8 if k == "decimais" else 50
		n.step = 1 if k == "decimais" else 0.1
		n.value = estado[k]
		_linha(v, {"altura": "Texto (mm)", "seta": "Seta (mm)", "decimais": "Casas decimais", "espessura": "Espessura (mm)"}[k], n)
		numeros[k] = n
	var layers := {}
	var cores := {}
	for k in estado.layers:
		var e := LineEdit.new()
		e.text = str(estado.layers[k])
		_linha(v, "Layer " + str(k), e)
		layers[k] = e
		var n := SpinBox.new()
		n.min_value = 1
		n.max_value = 255
		n.value = estado.cores.get(k, 7)
		_linha(v, "Cor ACI " + str(k), n)
		cores[k] = n
	var espessuras := {}
	for k in estado.layers:
		var n := SpinBox.new()
		n.min_value = 0
		n.max_value = 5
		n.step = 0.1
		n.value = float(estado.get("espessuras", {}).get(k, 0))
		_linha(v, "Espessura " + str(k) + " (mm)", n)
		espessuras[k] = n
	var base_edicao: Dictionary = estado.duplicate(true)
	var coletar := func () -> Dictionary:
		var novo := padrao_custom()
		novo.campos = base_edicao.campos.duplicate(true)
		novo.posicoes = Pos.normalizar(marcador.valores)
		novo["posicoes_nos"] = Pos.normalizar_nos(marcador_orgao.valores)
		for k in novo.nos:
			novo.nos[k] = novo.posicoes_nos.values().has(k)
		for k in numeros:
			novo[k] = numeros[k].value
		for k in layers:
			var nome := Exportador.nome_camada(layers[k].text)
			if nome.is_empty():
				nome = str(novo.layers[k])
			novo.layers[k] = nome
			novo.cores[k] = int(cores[k].value)
		for k in espessuras:
			novo.espessuras[k] = espessuras[k].value
		return novo
	var aplicar := func (importado: Dictionary):
		base_edicao.clear()
		base_edicao.merge(importado.duplicate(true), true)
		marcador.configurar(importado.get("posicoes", Pos.de_campos(importado.campos)))
		marcador_orgao.configurar(importado.get("posicoes_nos", Pos.nos_de_campos(importado.nos)))
		for k in numeros: numeros[k].value = float(importado[k])
		for k in layers:
			layers[k].text = str(importado.layers[k])
			cores[k].value = float(importado.cores[k])
			if espessuras.has(k): espessuras[k].value = float(importado.espessuras[k])
	var arquivos := _aba(abas, "Padrões TXT")
	var ajuda := Label.new()
	ajuda.text = "Salve ou importe a configuração do personalizado para usar em outros projetos."
	ajuda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	arquivos.add_child(ajuda)
	var exportar := Button.new()
	exportar.text = "Salvar padrão em TXT..."
	arquivos.add_child(exportar)
	exportar.pressed.connect(func (): _arquivo_padrao(d, true, coletar, aplicar))
	var importar := Button.new()
	importar.text = "Importar padrão TXT..."
	arquivos.add_child(importar)
	importar.pressed.connect(func (): _arquivo_padrao(d, false, coletar, aplicar))
	d.confirmed.connect(func ():
		estado = coletar.call()
		main.salvar_preferencia_dxf(configuracao()))
	d.visibility_changed.connect(func ():
		if not d.visible:
			d.queue_free())
	d.popup_centered(Vector2i(760, 600))

func _arquivo_padrao(pai: Window, gravar: bool, coletar: Callable, aplicar: Callable) -> void:
	var f := FileDialog.new()
	f.access = FileDialog.ACCESS_FILESYSTEM
	f.file_mode = FileDialog.FILE_MODE_SAVE_FILE if gravar else FileDialog.FILE_MODE_OPEN_FILE
	f.title = "Salvar padrão DXF" if gravar else "Importar padrão DXF"
	f.add_filter("*.txt", "Padrão OpenEsg TXT")
	f.use_native_dialog = DisplayServer.get_name() != "headless" and not OS.has_environment("DIMESGOTO_TESTS")
	pai.add_child(f)
	f.file_selected.connect(func (path: String):
		if gravar:
			if path.get_extension().to_lower() != "txt": path += ".txt"
			var arq := FileAccess.open(path, FileAccess.WRITE)
			if arq == null:
				_erro_padrao(pai, "Não foi possível salvar o padrão.")
				return
			arq.store_string(escrever_padrao_texto(coletar.call()))
			var erro := arq.get_error()
			arq.close()
			if erro != OK: _erro_padrao(pai, "Não foi possível concluir a gravação.")
		else:
			var arq := FileAccess.open(path, FileAccess.READ)
			if arq == null:
				_erro_padrao(pai, "Não foi possível abrir o padrão.")
				return
			var resultado := ler_padrao_texto(arq.get_as_text())
			arq.close()
			if not resultado.ok: _erro_padrao(pai, str(resultado.erro))
			else: aplicar.call(resultado.custom))
	f.visibility_changed.connect(func ():
		if not f.visible: f.queue_free())
	f.popup_centered_ratio(0.7)

func _erro_padrao(pai: Window, mensagem: String) -> void:
	var aviso := AcceptDialog.new()
	aviso.dialog_text = mensagem
	pai.add_child(aviso)
	aviso.confirmed.connect(aviso.queue_free)
	aviso.close_requested.connect(aviso.queue_free)
	aviso.popup_centered()


func configuracao() -> Dictionary:
	var camadas := {}
	for k in caixas:
		camadas[k] = caixas[k].button_pressed
	return {"padrao": padrao.selected, "escala": escala.value, "camadas": camadas, "custom": estado.duplicate(true)}


func _pasta_inicial() -> String:
	var ultima := str(main.opts.get("dxf_ultima_pasta", ""))
	if not ultima.is_empty() and DirAccess.dir_exists_absolute(ultima):
		return ultima
	var projeto: String = main.current_path
	if not projeto.is_empty() and DirAccess.dir_exists_absolute(projeto.get_base_dir()):
		return projeto.get_base_dir()
	return main._data_dir()


func _escolher() -> void:
	_validar()
	if get_ok_button().disabled:
		return
	arquivo.current_dir = _pasta_inicial()
	arquivo.current_file = main._safe_name() + "-planta.dxf"
	arquivo.popup_centered_clamped(Vector2i(850, 540))


func _salvar(path: String) -> void:
	if path.get_extension().to_lower() != "dxf":
		path += ".dxf"
	var cfg := configuracao()
	var ok: bool = main.exportar_planta_configurada(path, cfg)
	if ok:
		main.salvar_preferencia_dxf(cfg)
		main.opts["dxf_ultima_pasta"] = path.get_base_dir()
		main.opts["exp_escala"] = escala.value
		main.opts["dxf_padrao"] = padrao.selected
		for k in caixas:
			main.opts["exp_" + str(k)] = caixas[k].button_pressed
		main.salvar_config()
		hide()
		queue_free()
	else:
		resumo.text = "Não foi possível gravar o DXF."
