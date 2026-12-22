extends SceneTree
## Fase 8 — pedidos do engenheiro de 17/11/2026 (tests/PHASE-8.md, docs/fase-8/).
##   T8-01 lâmina ≤ 75% com as duas vazões        T8-02 TL que recebe rede: pergunta e escolha
##   T8-03 2+ entradas: PV automático             T8-04 TIL de passagem
##   T8-05 exportação da planta                   T8-06 materiais sem marca
##   T8-07 numeração coletor/trecho               T8-08 comprimento ao traçar
##   T8-09 redesenhar                             T8-10 formato do projeto
## (T8-11, regressão das fases 0–7, é calculado pelo runner.)
## A onda B (T8-06, T8-07, T8-09, T8-10) foi respondida pela versão 1.1 do engenheiro, integrada
## na 1.2.0: os critérios [Q] seguem o que ele implementou (tests/DECISOES.md, fase 10).

const Lib = preload("lib.gd")
const Net = preload("res://net.gd")
const Db = preload("res://db.gd")
const Geo = preload("res://geo.gd")
const Report = preload("res://report.gd")
const Calc = preload("res://calc.gd")

var T
var m
var p


func _initialize() -> void:
	T = Lib.new()
	m = await T.novo_main(self)
	T.usar_banco_teste(m)
	m.opts["grava_res"] = false
	p = m.plan
	print("META|" + JSON.stringify(T.meta(m)))
	_t801()
	_t802()
	_t803()
	_t804()
	_t805()
	_t806()
	_t807()
	_t808()
	_t809()
	_t810()
	quit(T.fim())


# ------------------------------------------------------------------ utilidades

func _abrir(fixture: String) -> void:
	_fechar_janelas()
	T.carregar(m, fixture)
	m.opts["grava_res"] = false
	m._mostrar("tracado")
	p.limpar_selecao()
	m.ultimo_alerta = ""


func _fechar_janelas() -> void:
	for ch in m.get_children():
		if ch is AcceptDialog and ch.visible:
			ch.hide()


func _janela_visivel() -> String:
	for ch in m.get_children():
		if ch is AcceptDialog and ch.visible:
			return str(ch.name) + ": " + ch.dialog_text
	return ""


func _no(nome: String) -> Dictionary:
	return Net.achar_no(m.proj, nome)


func _tid(nome: String) -> int:
	return int(Net.achar_trecho(m.proj, nome)["id"])


func _s(w: Vector2) -> Vector2:
	return p.w2s(w)


func _clique(botao: int, s: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = botao
	ev.position = s
	ev.pressed = true
	p._gui_input(ev)
	var ev2: InputEventMouseButton = ev.duplicate()
	ev2.pressed = false
	p._gui_input(ev2)


## Inicia um coletor em "inicio" (área vazia) e clica no nó "alvo" (botão 1).
func _tracar_para(inicio: Vector2, alvo: Dictionary) -> void:
	m.opts["osnap"] = false
	_clique(MOUSE_BUTTON_RIGHT, _s(inicio))
	_clique(MOUSE_BUTTON_LEFT, _s(Net.pos(alvo)))


func _tipo(nome: String) -> String:
	return str(_no(nome).get("tipo", "?"))


## Janela da versão 1.1 que aparece ao ligar um trecho num TL ("Converter terminal de limpeza").
func _dialogo_tl() -> AcceptDialog:
	for ch in m.get_children():
		if ch is AcceptDialog and ch.visible and str(ch.title) == "Converter terminal de limpeza":
			return ch
	return null


func _opcoes_tl(d: AcceptDialog) -> OptionButton:
	if d == null:
		return null
	var ops := d.find_children("*", "OptionButton", true, false)
	return ops[0] if not ops.is_empty() else null


func _botao(d: AcceptDialog, texto: String) -> Button:
	if d == null:
		return null
	for b in d.find_children("*", "Button", true, false):
		if b.visible and str(b.text) == texto:
			return b
	return null


## Escolhe TP, PI ou PV na janela e aperta "Converter e conectar" (como o usuário).
func _escolher_tl(tipo: String) -> bool:
	var d := _dialogo_tl()
	var op := _opcoes_tl(d)
	var idx := ["TP", "PI", "PV"].find(tipo)
	if op == null or idx < 0:
		return false
	op.select(idx)
	d.get_ok_button().pressed.emit()
	return true


# ------------------------------------------------------------------ T8-01

## Dimensiona rede_unica.esg com vazão pontual na cabeceira (nó 1) e devolve a linha de T1.
func _calc_unica(qi: float, qf: float, fixa_d := 0.0) -> Dictionary:
	_abrir("rede_unica.esg")
	var cab := _no("1")
	# a partir da versão 1.1, TL não admite vazão pontual: a cabeceira vira PV para receber a carga
	cab["tipo"] = "PV"
	cab["qp_i"] = qi
	cab["qp_f"] = qf
	var t := Net.achar_trecho(m.proj, "T1")
	t["fixa_d"] = fixa_d > 0.0
	if fixa_d > 0.0:
		t["d"] = fixa_d
	m.executar_calculo(false)
	return T.linha(m, "T1")


## Limite de lâmina de uma vazão: 0,50 se a velocidade passa da crítica, senão 0,75.
func _lim(yd: float, v: float, d_mm: float) -> float:
	var rh: float = Lib.secao(clampf(yd, 0.001, 0.999), d_mm / 1000.0)["rh"]
	return 0.5 if v > 6.0 * sqrt(9.81 * rh) else 0.75


func _t801() -> void:
	var id := "T8-01"
	T.dado(id, "entrada", "rede_unica.esg (T1, 100 m), vazão pontual no nó 1; caso do print do engenheiro: início 35 l/s, fim 20 l/s")
	var r := _calc_unica(35.0, 20.0)
	T.check(id, float(r["d"]) > 150.0 and float(r["yd_i"]) <= 0.75 + 1e-9 and float(r["yd_f"]) <= 0.75 + 1e-9,
		"início 35 / fim 20 l/s: ø%d, y/D início %.2f e fim %.2f (a versão 1.1 sozinha dava ø350 com y/D início 1,00, aprovado)" % [int(r["d"]), float(r["yd_i"]), float(r["yd_f"])])
	T.check(id, float(r["yd_i"]) <= _lim(float(r["yd_i"]), float(r["v_i"]), float(r["d"])) + 1e-9,
		"limite da velocidade crítica também vale para a vazão de início (y/D %.2f, v %.2f m/s)" % [float(r["yd_i"]), float(r["v_i"])])
	T.check(id, bool(m.results["aprovado"]), "com o diâmetro maior, o resultado é aprovado")
	# início ≤ fim: resultados idênticos aos do motor 4.1 da versão 1.1 do engenheiro (valores
	# obtidos com o executável dele em 22/12/2026, mesma fixture e banco; perfil antigo com a
	# mínima construtiva de 0,0005 da fixture)
	var r2 := _calc_unica(20.0, 35.0)
	T.check(id, int(r2["d"]) == 400 and is_equal_approx(snappedf(float(r2["i"]), 1e-6), 0.0005) and is_equal_approx(snappedf(float(r2["cc_j"]), 1e-4), 98.2)
		and absf(float(r2["yd_f"]) - 0.714129) < 1e-6 and absf(float(r2["yd_i"]) - 0.484812) < 1e-6,
		"início 20 / fim 35 l/s: igual ao motor da versão 1.1 (ø%d, I %.4f, CC jus. %.2f, y/D %.4f / %.4f)" % [int(r2["d"]), float(r2["i"]), float(r2["cc_j"]), float(r2["yd_i"]), float(r2["yd_f"])])
	var r3 := _calc_unica(0.0, 0.0)
	T.check(id, int(r3["d"]) == 200 and absf(float(r3["i"]) - 0.0005) < 1e-9 and absf(float(r3["yd_f"]) - 0.606193) < 1e-6,
		"sem vazão pontual: igual ao motor da versão 1.1 (ø%d, I %.4f, y/D fim %.4f)" % [int(r3["d"]), float(r3["i"]), float(r3["yd_f"])])
	# diâmetro fixado em 150: nenhum diâmetro atende → impeditivo, citando a lâmina inicial
	var r4 := _calc_unica(35.0, 20.0, 150.0)
	var obs: String = " | ".join(PackedStringArray(r4.get("obs", [])))
	T.check(id, int(r4["status"]) == 2 and obs.contains("lâmina inicial") and not bool(m.results["aprovado"]),
		"ø150 fixado com 35 l/s no início: impeditivo e não aprovado (\"%s\")" % obs.left(120))
	T.check(id, Calc.MOTOR_VERSAO == "motor-4.2" and str(m.results.get("motor", "")) == "motor-4.2", "versão do motor: %s (motor 4.1 da versão 1.1 + lâmina nas duas vazões)" % Calc.MOTOR_VERSAO)


# ------------------------------------------------------------------ T8-02

func _t802() -> void:
	var id := "T8-02"
	T.dado(id, "entrada", "rede_unica.esg: TL 1 → PV 2 (saída); novo coletor traçado até o TL 1")
	for opcao in [["PI", "Poço de inspeção"], ["PV", "Poço de visita"], ["TP", "TIL de passagem"]]:
		_abrir("rede_unica.esg")
		p.ajustar(Rect2(-60, -60, 220, 120), false)
		var n0: int = m.proj["nodes"].size()
		var t0: int = m.proj["trechos"].size()
		var pilha0: int = m.undo_stack.size()
		_tracar_para(Vector2(-40, 30), _no("1"))
		var d := _dialogo_tl()
		if opcao[0] == "PI":
			var texto := ""
			if d != null:
				for lb in d.find_children("*", "Label", true, false):
					texto += str(lb.text) + " "
			T.check(id, d != null and texto.contains("TL 1") and texto.contains("Escolha o dispositivo"),
				"clicar no TL 1 abre a janela \"Converter terminal de limpeza\": \"%s\"" % texto.replace("\n", " ").left(120))
			var op := _opcoes_tl(d)
			var itens: Array = []
			if op != null:
				for k in op.item_count:
					itens.append(op.get_item_text(k))
			T.check(id, itens == ["TIL de passagem", "Poço de inspeção (PI)", "Poço de visita (PV)"] and op.selected == 0
				and str(d.get_ok_button().text) == "Converter e conectar" and _botao(d, "Cancela") != null,
				"opções: %s (padrão TIL de passagem); botões Converter e conectar / Cancela" % ", ".join(PackedStringArray(itens)))
			T.check(id, m.proj["trechos"].size() == t0 and _tipo("1") == "TL" and p.tracing,
				"antes da escolha: nenhum trecho novo, o nó continua TL, o traçado segue ativo")
		var ok: bool = _escolher_tl(opcao[0])
		T.check(id, ok and m.proj["trechos"].size() == t0 + 1 and _tipo("1") == opcao[0] and not p.tracing and _dialogo_tl() == null,
			"escolher %s: trecho criado, TL 1 vira %s, traçado finalizado" % [opcao[1], _tipo("1")])
		T.check(id, m.undo_stack.size() == pilha0 + 1, "a ligação e a troca do tipo são um passo só de desfazer (%d passo)" % (m.undo_stack.size() - pilha0))
		m.desfazer()
		T.check(id, m.proj["trechos"].size() == t0 and m.proj["nodes"].size() == n0 and _tipo("1") == "TL",
			"Ctrl+Z (%s): sem o trecho, sem o nó inicial e o nó 1 volta a ser TL" % opcao[0])
	# Cancela
	_abrir("rede_unica.esg")
	p.ajustar(Rect2(-60, -60, 220, 120), false)
	var n1: int = m.proj["nodes"].size()
	_tracar_para(Vector2(-40, 30), _no("1"))
	var dc := _dialogo_tl()
	var bc := _botao(dc, "Cancela")
	var cancelou := {"sim": false}
	if bc != null:
		dc.canceled.connect(func(): cancelou["sim"] = true)
		bc.pressed.emit()  # o Godot esconde a janela no quadro seguinte (hide adiado)
	T.check(id, bc != null and cancelou["sim"] and m.proj["trechos"].size() == 1 and _tipo("1") == "TL" and p.tracing,
		"Cancela: nenhum trecho novo, o TL continua TL e o traçado segue ativo")
	if dc != null:
		dc.hide()
	_clique(MOUSE_BUTTON_RIGHT, _s(Vector2(-40, 30)))
	T.check(id, not p.tracing and m.proj["nodes"].size() == n1, "finalizar depois de cancelar não deixa nó solto")
	# clicar num PV com saída: sem pergunta
	_abrir("rede_ramificada.esg")
	p.ajustar(Rect2(-20, -120, 240, 240), false)
	var tr0: int = m.proj["trechos"].size()
	_tracar_para(Vector2(150, 80), _no("C"))
	T.check(id, _dialogo_tl() == null and m.proj["trechos"].size() == tr0 + 1, "ligar num PV não abre a janela")
	# domínio: Net.ligar sem tipo é recusado com a regra "escolher_tipo"
	_abrir("rede_unica.esg")
	var tl := Net.novo_no(m.proj, Vector2(-40, 30), 100.5, true, "TL")
	var r := Net.ligar(m.proj, m.db, int(tl["id"]), int(_no("1")["id"]), "C9")
	T.check(id, not bool(r["ok"]) and str(r["regra"]) == "escolher_tipo" and m.proj["trechos"].size() == 1,
		"domínio: Net.ligar num TL sem escolher o tipo é recusado (regra \"%s\")" % r["regra"])
	var r2 := Net.ligar(m.proj, m.db, int(tl["id"]), int(_no("1")["id"]), "C9", "TL")
	T.check(id, not bool(r2["ok"]) and str(r2["regra"]) == "tipo_invalido", "domínio: TL não é opção para o TL que recebe rede")
	# DXF: polilinha que termina no início de outra → o nó é PV, sem pergunta
	var polis := [PackedVector2Array([Vector2(0, 0), Vector2(100, 0), Vector2(200, 0)]), PackedVector2Array([Vector2(-100, 50), Vector2(0, 0)])]
	var dx := Net.de_polilinhas(polis, m.db)
	var tipo0 := "?"
	for n in dx["nodes"]:
		if Net.pos(n).is_equal_approx(Vector2.ZERO):
			tipo0 = str(n["tipo"])
	T.check(id, tipo0 == "PV", "DXF: o início de coletor que recebe outra polilinha é PV, sem pergunta (%s)" % tipo0)


# ------------------------------------------------------------------ T8-03

func _t803() -> void:
	var id := "T8-03"
	for tipo1 in ["TP", "PI", "CP"]:
		_abrir("rede_unica.esg")
		p.ajustar(Rect2(-60, -60, 220, 120), false)
		_tracar_para(Vector2(-40, 30), _no("1"))
		if tipo1 == "CP":
			_escolher_tl("PV")
			_no("1")["tipo"] = "CP"
			m.on_changed("no")
		else:
			_escolher_tl(tipo1)
		var pilha0: int = m.undo_stack.size()
		_tracar_para(Vector2(-40, -30), _no("1"))
		var janela := _janela_visivel()
		T.check(id, _tipo("1") == "PV" and Net.entradas(m.proj, int(_no("1")["id"])).size() == 2 and janela == "",
			"%s com 1 entrada recebe a 2ª: vira PV, sem mensagem (%s)" % [tipo1, janela if janela != "" else "nenhuma janela"])
		if tipo1 == "TP":
			T.check(id, m.undo_stack.size() == pilha0 + 1, "2ª ligação + conversão: um passo de desfazer")
			m.desfazer()
			T.check(id, _tipo("1") == "TP" and Net.entradas(m.proj, int(_no("1")["id"])).size() == 1, "Ctrl+Z devolve o TIL de passagem com 1 entrada")
			m.refazer()
			T.check(id, _tipo("1") == "PV", "Ctrl+Y refaz a conversão em PV")
			# apagar uma das entradas: continua PV
			var ent := Net.entradas(m.proj, int(_no("1")["id"]))
			var r: Dictionary = m.executar_apagar({int(ent[0]["id"]): true}, {})
			T.check(id, bool(r["ok"]) and _tipo("1") == "PV" and Net.entradas(m.proj, int(_no("1")["id"])).size() == 1,
				"apagar uma das 2 entradas: o nó continua PV (não volta sozinho)")
	# dividir o trecho de chegada não muda o tipo
	_abrir("rede_unica.esg")
	p.ajustar(Rect2(-60, -60, 220, 120), false)
	_tracar_para(Vector2(-40, 30), _no("1"))
	_escolher_tl("TP")
	var chegada: Dictionary = Net.entradas(m.proj, int(_no("1")["id"]))[0]
	p.marked = {int(chegada["id"]): true}
	m._dividir()
	T.check(id, _tipo("1") == "TP" and Net.entradas(m.proj, int(_no("1")["id"])).size() == 1, "dividir o trecho de chegada não muda o tipo (continua TIL de passagem)")
	# janela do nó: tentar marcar TL num nó com 2 entradas → PV
	_abrir("rede_ramificada.esg")
	_no("C")["tipo"] = "TL"
	m.on_changed("no")
	T.check(id, _tipo("C") == "PV", "nó com 2 entradas marcado como TL pela janela do nó volta a PV")
	# TQ e TT não mudam
	for tq in ["TQ", "TT", "TR"]:
		_no("C")["tipo"] = tq
		Net.ajustar_tipos(m.proj)
		T.check(id, _tipo("C") == tq, "%s com 2 entradas não muda" % tq)
	# projeto da versão 3 com TL no meio da rede
	_abrir("rede_tl_meio_v3.esg")
	var st: String = m.status_label.text
	T.check(id, _tipo("C") == "PV" and st.contains("passaram a PV") and st.contains("C (era TL)"),
		"ao abrir: o TL C, com 2 entradas, vira PV e o status avisa (\"%s\")" % st.left(160))
	var meio := Net.tls_no_meio(m.proj)
	T.check(id, _tipo("D") == "TL" and meio.size() == 1 and str(meio[0]["nome"]) == "D", "o TL D, com 1 entrada, continua TL e é apontado como TL no meio da rede")
	m.executar_calculo(false)
	var al := ""
	for a in m.results.get("alertas", []):
		if str(a["tipo"]) == "tl_meio":
			al = str(a["texto"])
	T.check(id, al.contains("D") and al.contains("T3") and al.contains("TIL de passagem"), "alerta ao dimensionar: \"%s\"" % al.left(150))
	# versão 1.1: a janela de alertas ao calcular saiu; o alerta fica na Planilha de Observações
	var obs_tl := ""
	for o in m._rows_obs():
		if str(o.get("obs", "")).contains("TIL de passagem") and str(o.get("obs", "")).contains("T3"):
			obs_tl = str(o.get("obs", ""))
	T.check(id, obs_tl != "", "o alerta do TL no meio da rede está na Planilha de Observações (\"%s\")" % obs_tl.left(120))
	# domínio puro, sem interface
	var pj := {"nodes": [], "trechos": []}
	var a := Net.novo_no(pj, Vector2(0, 10), 101.0, true, "TL")
	var b := Net.novo_no(pj, Vector2(0, -10), 101.0, true, "TL")
	var c := Net.novo_no(pj, Vector2(50, 0), 100.0, true, "TP")
	var d := Net.novo_no(pj, Vector2(100, 0), 99.0, true, "PV")
	Net.novo_trecho(pj, m.db, int(c["id"]), int(d["id"]), "C1")
	Net.novo_trecho(pj, m.db, int(a["id"]), int(c["id"]), "C1")
	var r3 := Net.ligar(pj, m.db, int(b["id"]), int(c["id"]), "C2")
	T.check(id, bool(r3["ok"]) and str(c["tipo"]) == "PV" and r3["convertidos"].size() == 1, "domínio: Net.ligar converte o TIL de passagem em PV na 2ª entrada, sem interface")


# ------------------------------------------------------------------ T8-04

func _t804() -> void:
	var id := "T8-04"
	var padrao := Db.defaults()
	var tp := Db.pv(padrao, "TP")
	T.check(id, str(tp["nome"]) == "TIL de passagem" and str(tp["sigla_imp"]) == "TIL-P", "banco padrão: \"%s\" (sigla %s)" % [tp["nome"], tp["sigla_imp"]])
	T.check(id, "TP-TIL de passagem" in m.dlg._tipos_no(), "aparece em \"Tipo do nó\" na janela do nó")
	# banco antigo (banco_teste.json, sem o item): ganha o item, o resto fica igual
	var bruto = JSON.parse_string(FileAccess.get_file_as_string(Lib.BANCO_TESTE))
	var pv_arquivo := 0.0
	for r in bruto["pvs"]:
		if str(r["sigla"]) == "PV":
			pv_arquivo = float(r["custo"])
	T.check(id, not "TP" in bruto["pvs"].map(func(r): return str(r["sigla"])) and Db.pv(m.db, "TP")["nome"] == "TIL de passagem" and is_equal_approx(float(Db.pv(m.db, "PV")["custo"]), pv_arquivo),
		"banco antigo sem o item: acrescentado ao carregar; o custo do PV do arquivo (%s) ficou igual" % pv_arquivo)
	# planta: símbolo próprio (círculo extra) e legenda
	_abrir("rede_tl_meio_v3.esg")
	var dxf_tl := Report.dxf_planta(m.proj, {}, m.topo, m.opts, m.db)
	_no("D")["tipo"] = "TP"
	m.on_changed("no")
	var dxf_tp := Report.dxf_planta(m.proj, {}, m.topo, m.opts, m.db)
	var circ_tl := dxf_tl.count("\nCIRCLE\n")
	var circ_tp := dxf_tp.count("\nCIRCLE\n")
	var re_linha_pv := RegEx.create_from_string("\\nLINE\\n\\s*8\\nPV\\n")
	var lin_tl := re_linha_pv.search_all(dxf_tl).size()
	var lin_tp := re_linha_pv.search_all(dxf_tp).size()
	# símbolo da versão 1.1: TL = círculo pequeno; TIL de passagem = círculo do PV cortado por um
	# diâmetro horizontal (mesmo número de círculos, +1 linha no layer PV); a legenda fixa da
	# planta sempre traz o item "TIL de passagem (TIL-P)"
	T.check(id, circ_tp == circ_tl and lin_tp == lin_tl + 1 and dxf_tp.contains("TIL de passagem (TIL-P)"),
		"DXF da planta: TIL de passagem com o diâmetro horizontal e item na legenda (%d → %d linhas no layer PV)" % [lin_tl, lin_tp])
	T.check(id, dxf_tp.contains("TIL-P"), "DXF: sigla TIL-P junto ao nó")
	# orçamento e aviso de DN > 300
	m.executar_calculo(false)
	var no_orc := false
	for l in m.results.get("orc", {}).get("linhas", []):
		if str(l.get("desc", "")).contains("TIL de passagem (TIL-P)"):
			no_orc = true
	T.check(id, no_orc, "orçamento conta o TIL de passagem")
	var t4 := Net.achar_trecho(m.proj, "T4")
	t4["fixa_d"] = true
	t4["d"] = 350.0
	m.on_changed("trecho")
	m.executar_calculo(false)
	var obs: String = T.obs_de(m, "T4")
	T.check(id, obs.contains("TIL de passagem D aceita até DN 300") and int(T.linha(m, "T4")["status"]) == 1 and bool(m.results["aprovado"]),
		"trecho ø350 saindo do TIL de passagem: advertência, não impeditivo (\"%s\")" % obs.left(120))
	# persistência: salvar/abrir e GeoJSON
	var arq: String = T.tmp("fase8_tp.esg")
	m._save_to(arq)
	T.carregar(m, "rede_unica.esg")
	m._load_from(arq)
	T.check(id, _tipo("D") == "TP", "salvar e abrir mantém o TIL de passagem")
	var gj: String = T.tmp("fase8_tp.geojson")
	var f := FileAccess.open(gj, FileAccess.WRITE)
	f.store_string(Geo.exportar_rede(m.proj))
	f.close()
	var gi := Geo.importar_rede(gj, m.proj["params"], m.db)
	var tipo_gj := "?"
	for n in gi.get("proj", {}).get("nodes", []):
		if str(n["nome"]) == "D":
			tipo_gj = str(n["tipo"])
	T.check(id, tipo_gj == "TP", "GeoJSON: exporta e importa o tipo TP")


# ------------------------------------------------------------------ T8-05

func _t805() -> void:
	var id := "T8-05"
	var arq: String = T.tmp("fase8_planta.dxf")
	# caso do print depois da correção da lâmina: aprovado, a planta sai com resultados
	_calc_unica(35.0, 20.0)
	var e1: Dictionary = m.exportar_planta(arq)
	T.check(id, bool(m.results["aprovado"]) and bool(e1["ok"]) and bool(e1["com_resultados"]) and FileAccess.file_exists(arq),
		"rede do print (35 / 20 l/s) dimensionada: aprovada e a planta DXF com resultados é gravada")
	# trecho impeditivo: o motivo cita o trecho e a lâmina; a janela de exportação da versão 1.1
	# avisa que sai só o traçado (A7 + Saídas › Exportar planta para DXF)
	_calc_unica(35.0, 20.0, 150.0)
	var mot: String = m.motivo_bloqueio()
	# com a mínima construtiva da fixture (0,0005, regra do motor 4.x) o ø150 enche também no fim de
	# plano: o motivo cita a primeira restrição impeditiva do trecho (lâmina final ou inicial)
	T.check(id, mot.contains("T1: lâmina") and mot.contains("y/D = 1,00"), "resultado não aprovado: o motivo cita o trecho e a lâmina (\"%s\")" % mot.get_slice("\n", 0).left(170))
	m.abrir_exportacao_planta()
	var janela: ConfirmationDialog = null
	for ch in m.get_children():
		if ch is ConfirmationDialog and ch.visible and str(ch.title) == "Exportar planta para DXF":
			janela = ch
	var resumo := str(janela.resumo.text) if janela != null else ""
	T.check(id, resumo.begins_with("O traçado será exportado sem resultados hidráulicos") and resumo.contains("T1: lâmina"),
		"a janela de exportação avisa: \"%s\"" % resumo.left(150))
	var cfg: Dictionary = janela.configuracao() if janela != null else {}
	var arq_cfg: String = T.tmp("fase8_bloq_janela.dxf")
	var ok_cfg: bool = janela != null and m.exportar_planta_configurada(arq_cfg, cfg)
	var txt_cfg := FileAccess.get_file_as_string(arq_cfg)
	T.check(id, ok_cfg and txt_cfg.contains("SEM RESULTADOS HIDRAULICOS") and not txt_cfg.contains(m.identificador()),
		"pela janela: DXF gravado só com o traçado (marcado \"sem resultados hidráulicos\", sem identificador de resultado)")
	if janela != null:
		janela.hide()
		janela.queue_free()
	var tr: String = T.tmp("fase8_tracado.dxf")
	var e3: Dictionary = m.exportar_planta(tr)
	var txt := FileAccess.get_file_as_string(tr)
	T.check(id, bool(e3["ok"]) and not bool(e3["com_resultados"]) and txt.contains("TRAÇADO SEM RESULTADOS") and txt.contains("T1-100,00") and not txt.contains("ø") and not txt.contains("%%c"),
		"traçado com resultado não aprovado: DXF gravado com nomes e extensões, sem diâmetros e com a nota \"sem resultados\"")
	_abrir("rede_ramificada.esg")
	var e4: Dictionary = m.exportar_planta(T.tmp("fase8_tracado2.dxf"))
	T.check(id, bool(e4["ok"]) and not bool(e4["com_resultados"]) and not m.resultados_validos, "traçado sem nenhum cálculo: também exporta")
	var ids: Array = []
	for pm in m.menus.values():
		for k in pm.item_count:
			ids.append(pm.get_item_text(k))
	T.check(id, "Exportar planta para DXF..." in ids and not "Exporta traçado para DXF (sem resultados)…" in ids,
		"um comando só no menu Saídas (\"Exportar planta para DXF...\"), que exporta com ou sem resultados")


# ------------------------------------------------------------------ T8-06 (resposta Q6 na versão 1.1)

func _t806() -> void:
	var id := "T8-06"
	var padrao := Db.defaults()
	var nomes: Array = padrao["materiais"].map(func(x): return str(x["nome"]))
	T.check(id, nomes == ["PVC", "PEAD (polietileno de alta densidade)", "Concreto armado (CA, classe EA2)", "PVC corrugado", "Ferro fundido"],
		"banco padrão sem marca: %s" % ", ".join(PackedStringArray(nomes)))
	var txt := JSON.stringify(padrao)
	var marcas: Array = []
	for marca in ["Vinilfort", "Vinilfer", "Tigre", "DEFoFo"]:
		if txt.contains(marca):
			marcas.append(marca)
	T.check(id, marcas.is_empty(), "nenhuma marca em nenhum texto do banco padrão" + ("" if marcas.is_empty() else " (achou %s)" % str(marcas)))
	var listas := {}
	var pvc_sinapi := true
	for tb in padrao["tubos"]:
		var mat := str(tb["material"])
		if not listas.has(mat):
			listas[mat] = []
		listas[mat].append(int(tb["d"]))
		if mat == "PVC":
			pvc_sinapi = pvc_sinapi and str(tb["sinapi_fornecimento"]) != "" and float(tb["fornecimento"]) > 0.0 and float(tb["assentamento"]) > 0.0
	var distintas := {}
	for k in listas:
		distintas[str(listas[k])] = true
	T.check(id, listas.size() == 5 and distintas.size() >= 4, "cada material tem a sua tabela de diâmetros (%s)" % str(listas))
	T.check(id, pvc_sinapi and str(padrao.get("fonte_precos", {}).get("sistema", "")) == "SINAPI",
		"custos do PVC com código e preço SINAPI (%s)" % str(padrao.get("fonte_precos", {})))
	# banco antigo com nomes comerciais (banco_teste.json): vira "PVC", mantém os custos do arquivo
	var bruto = JSON.parse_string(FileAccess.get_file_as_string(Lib.BANCO_TESTE))
	var custo_arquivo := 0.0
	for tb in bruto["tubos"]:
		if str(tb["material"]) == "PVC Vinilfort Tigre - NBR7362" and int(tb["d"]) == 150:
			custo_arquivo = float(tb["fornecimento"])
	var antigo := Db.carregar(Lib.BANCO_TESTE)
	var nomes_antigo: Array = antigo["materiais"].map(func(x): return str(x["nome"]))
	T.check(id, "PVC" in nomes_antigo and not JSON.stringify(nomes_antigo).contains("Vinilf") and is_equal_approx(float(Db.tubo(antigo, "PVC", 150.0)["fornecimento"]), custo_arquivo),
		"banco antigo: materiais com marca viram \"PVC\" e o custo do arquivo fica (DN 150 = %s)" % custo_arquivo)
	# projeto antigo com o nome comercial no trecho
	_abrir("rede_unica.esg")
	m.executar_calculo(false)
	T.check(id, str(T.linha(m, "T1").get("material", "")) == "PVC", "rede_unica.esg (\"PVC Vinilfort Tigre - NBR7362\"): calculada como \"%s\"" % str(T.linha(m, "T1").get("material", "")))


# ------------------------------------------------------------------ T8-07 (resposta Q7 na versão 1.1)

func _num(nome: String) -> Vector2i:
	var partes := nome.split("-")
	if partes.size() != 2 or not partes[0].is_valid_int() or not partes[1].is_valid_int():
		return Vector2i(-1, -1)
	return Vector2i(int(partes[0]), int(partes[1]))


func _t807() -> void:
	var id := "T8-07"
	var achou := ""
	m.dlg.abrir_dimensionamento()
	for ch in m.find_children("*", "CheckBox", true, false):
		if str(ch.text).begins_with("Renumerar") or str(ch.text).begins_with("Numeração automática"):
			achou = str(ch.text)
	_fechar_janelas()
	T.check(id, achou == "Renumerar nós, coletores e trechos ao dimensionar", "rótulo da opção (versão 1.1): \"%s\"" % achou)
	# rede de exemplo (29 trechos, uma saída) com a numeração automática
	_fechar_janelas()
	m._do_action("exemplo")
	m.proj["params"]["num_auto"] = true
	m.executar_calculo(false)
	var trs: Array = m.proj["trechos"]
	var nm := Net.node_map(m.proj)
	var por_col := {}
	var formato_ok := true
	for t in trs:
		var k := _num(str(t["nome"]))
		if k.x < 1:
			formato_ok = false
			continue
		if not por_col.has(k.x):
			por_col[k.x] = {}
		por_col[k.x][k.y] = t
	T.check(id, formato_ok and por_col.size() > 1, "todos os trechos no formato coletor-ordem (%d coletores; ex.: %s, %s)" % [por_col.size(), trs[0]["nome"], trs[-1]["nome"]])
	# cada coletor: 1, 2, … sem buraco, de montante para jusante (nf de k = ni de k+1)
	var lig := Net.ligacoes(m.proj)
	var cadeias_ok := true
	var desagua_ok := true
	for c in por_col.keys():
		var n: int = por_col[c].size()
		for k in range(1, n + 1):
			if not por_col[c].has(k):
				cadeias_ok = false
		for k in range(1, n):
			if por_col[c].has(k) and por_col[c].has(k + 1) and int(por_col[c][k]["nf"]) != int(por_col[c][k + 1]["ni"]):
				cadeias_ok = false
		# o fim de um afluente cai num nó de um coletor de número menor (no meio dele ou no nó
		# final, a saída); o coletor 1 termina na saída da rede
		if por_col[c].has(n):
			var fim_c := int(por_col[c][n]["nf"])
			if int(c) == 1:
				desagua_ok = desagua_ok and lig["out"].get(fim_c, []).is_empty()
			else:
				var achou_menor := false
				for c2 in por_col.keys():
					if int(c2) < int(c):
						for t2 in por_col[c2].values():
							achou_menor = achou_menor or int(t2["ni"]) == fim_c or int(t2["nf"]) == fim_c
				desagua_ok = desagua_ok and achou_menor
	T.check(id, cadeias_ok, "em cada coletor os trechos seguem 1, 2, 3… de montante para jusante")
	T.check(id, desagua_ok, "o coletor 1 termina na saída e cada afluente deságua num coletor de número menor")
	# o coletor 1 é o caminho mais longo até a saída (conferência independente)
	var ordem: Array = Net.ordem(m.proj)["order"]
	var up := {}
	var trm := Net.trecho_map(m.proj)
	for tid in ordem:
		var t: Dictionary = trm[tid]
		var l := float(up.get(int(t["ni"]), 0.0)) + Net.comprimento(nm, t)
		up[int(t["nf"])] = maxf(float(up.get(int(t["nf"]), 0.0)), l)
	var maior := 0.0
	for v in up.values():
		maior = maxf(maior, float(v))
	var l1 := 0.0
	for t in por_col.get(1, {}).values():
		l1 += Net.comprimento(nm, t)
	T.check(id, absf(l1 - maior) < 0.001, "coletor 1 = caminho mais longo até a saída (%.3f m; conferência %.3f m)" % [l1, maior])
	var nomes_nos := {}
	for n in m.proj["nodes"]:
		nomes_nos[str(n["nome"])] = true
	var seq := true
	for k in range(1, m.proj["nodes"].size() + 1):
		seq = seq and nomes_nos.has(str(k))
	T.check(id, seq, "nós renumerados 1…%d" % m.proj["nodes"].size())
	var iguais := true
	for r in m.results["rows"].values():
		iguais = iguais and str(r["nome"]) == str(trm[int(r["id"])]["nome"])
	T.check(id, iguais, "os nomes da planilha de resultados são os do traçado")
	m._mostrar("tracado")
	m._localizar("2-1", false)
	T.check(id, m.status_label.text.contains("Trecho 2-1 localizado"), "Localizar acha \"2-1\" (%s)" % m.status_label.text)
	var arq: String = T.tmp("fase8_num.csv")
	var ex: Dictionary = m.exportar_planilha_arquivo("res", arq)
	T.check(id, bool(ex["ok"]) and FileAccess.get_file_as_string(arq).contains("1-1"), "a planilha de resultados exporta com os nomes coletor-ordem (sem \"/\" no nome)")
	# sem a opção, os nomes ficam como estavam
	trm.values()[0]["nome"] = "X1"
	m.proj["params"]["num_auto"] = false
	m.on_changed("trecho")
	m.executar_calculo(false)
	T.check(id, Net.achar_trecho(m.proj, "X1").size() > 0, "sem a opção: o nome dado pelo projetista fica")


# ------------------------------------------------------------------ T8-08

func _t808() -> void:
	var id := "T8-08"
	m._novo()
	var a := Net.novo_no(m.proj, Vector2(0, 0), 100.0, true, "TL")
	var b := Net.novo_no(m.proj, Vector2(45.32, 0), 99.0, true, "PV")
	var t := Net.novo_trecho(m.proj, m.db, int(a["id"]), int(b["id"]), "C1")
	m.on_changed("traçado")
	T.check(id, p.rotulo_trecho(t, null, Net.node_map(m.proj)) == "45,32 m", "sem cálculo, o rótulo do trecho é a extensão: \"%s\"" % p.rotulo_trecho(t, null, Net.node_map(m.proj)))
	b["e"] = 60.0
	m.on_changed("mover")
	T.check(id, p.rotulo_trecho(t, null, Net.node_map(m.proj)) == "60,00 m", "arrastar o nó atualiza: \"%s\"" % p.rotulo_trecho(t, null, Net.node_map(m.proj)))
	m.executar_calculo(false)
	var r = m.results.get("rows", {}).get(int(t["id"]))
	var txt: String = p.rotulo_trecho(t, r, Net.node_map(m.proj)) if r != null else ""
	T.check(id, txt.begins_with("ø") and txt.contains("I="), "depois de dimensionar: rótulo completo (\"%s\")" % txt)


# ------------------------------------------------------------------ T8-09 (resposta Q8 na versão 1.1)

func _t809() -> void:
	var id := "T8-09"
	_abrir("rede_ramificada.esg")
	p.rastro = {"ok": true, "z": 100.0, "w": Vector2(10, 10), "tipo": "interpolacao"}
	var pilha0: int = m.undo_stack.size()
	var sujo0: bool = m.dirty
	m._on_menu(37)
	T.check(id, p.rastro.is_empty() and m.status_label.text.contains("Desenho atualizado"),
		"Exibir › Navegação › Redesenhar visualização (Ctrl+R) limpa o rastro da cota (%s)" % m.status_label.text)
	T.check(id, m.undo_stack.size() == pilha0 and m.dirty == sujo0, "não cria passo de Desfazer nem marca o projeto como alterado")
	var atalho := false
	for pm in m.menus.values():
		for k in pm.item_count:
			for sub in pm.get_children():
				if sub is PopupMenu:
					for j in sub.item_count:
						if sub.get_item_id(j) == 37 and sub.get_item_accelerator(j) == (KEY_MASK_CTRL | KEY_R):
							atalho = true
	T.check(id, atalho, "o comando tem o atalho Ctrl+R")


# ------------------------------------------------------------------ T8-10 (resposta B4 na versão 1.1)

func _t810() -> void:
	var id := "T8-10"
	_abrir("rede_ramificada.esg")
	m.executar_calculo(false)
	var antes := {"nos": JSON.stringify(m._sanear(m.proj["nodes"])), "trechos": JSON.stringify(m._sanear(m.proj["trechos"])),
		"params": JSON.stringify(m._sanear(m.proj["params"])), "res": JSON.stringify(m._sanear(m.results.get("rows", {})))}
	var arq: String = T.tmp("fase8_formato.oesg")
	var salvo: bool = m._save_to(arq, false)
	var dados = JSON.parse_string(FileAccess.get_file_as_string(arq))
	T.check(id, salvo and dados is Dictionary and str(dados.get("formato", "")) == "dimesgoto" and int(dados.get("versao", 0)) == 3,
		"salvar grava .oesg: JSON \"formato\": \"dimesgoto\", \"versao\": 3")
	_abrir("rede_unica.esg")
	m._load_from(arq)
	var depois := {"nos": JSON.stringify(m._sanear(m.proj["nodes"])), "trechos": JSON.stringify(m._sanear(m.proj["trechos"])),
		"params": JSON.stringify(m._sanear(m.proj["params"])), "res": JSON.stringify(m._sanear(m.results.get("rows", {})))}
	var difs: Array = []
	for k in antes:
		if antes[k] != depois[k]:
			difs.append(k)
	T.check(id, difs.is_empty() and m.resultados_atuais, "abrir o .oesg devolve a mesma rede, parâmetros e resultados" + ("" if difs.is_empty() else " (diferem: %s)" % str(difs)))
	var abriram: Array = []
	for fx in ["rede_unica.esg", "rede_ramificada.esg", "rede_tl_meio_v3.esg"]:
		_abrir(fx)
		if m.current_path.ends_with(fx) and not m.proj["trechos"].is_empty():
			abriram.append(fx)
	T.check(id, abriram.size() == 3, "as fixtures .esg continuam abrindo (%s)" % ", ".join(PackedStringArray(abriram)))
	_abrir("rede_unica.esg")
	m._on_menu(8)
	var proposto: String = m.file_dialog.current_file
	m.file_dialog.hide()
	T.check(id, proposto.ends_with(".oesg"), "Salvar como propõe .oesg (\"%s\")" % proposto)
	# GeoPackage: salvar e abrir o projeto completo
	_abrir("rede_ramificada.esg")
	m.executar_calculo(false)
	var gp: String = T.tmp("fase8_formato.gpkg")
	if FileAccess.file_exists(gp):
		DirAccess.remove_absolute(gp)
	var ok_gp: bool = m._save_to(gp, false)
	var trechos_gp := JSON.stringify(m._sanear(m.proj["trechos"]))
	_abrir("rede_unica.esg")
	m._load_from(gp)
	T.check(id, ok_gp and JSON.stringify(m._sanear(m.proj["trechos"])) == trechos_gp, "GeoPackage (.gpkg): salvar e abrir devolve a mesma rede")
