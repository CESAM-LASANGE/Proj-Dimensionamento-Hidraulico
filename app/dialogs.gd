extends RefCounted
## Janelas de diálogo do DimEsgoto, seguindo as telas descritas no manual do CEsg.

const Net = preload("res://net.gd")
const Db = preload("res://db.gd")
const Calc = preload("res://calc.gd")
const GridTable = preload("res://grid_table.gd")
const ProfileView = preload("res://profile_view.gd")
const Report = preload("res://report.gd")

var main


func _init(m) -> void:
	main = m


# ------------------------------------------------------------------ utilidades de formulário

func _dlg(titulo: String, tam: Vector2i, ok := "OK", cancel := true) -> AcceptDialog:
	var d := AcceptDialog.new()
	d.title = titulo
	d.ok_button_text = ok
	d.min_size = tam
	d.wrap_controls = true
	if cancel:
		d.add_cancel_button("Cancela")
	d.visibility_changed.connect(func():
		if not d.visible:
			d.queue_free())
	main.add_child(d)
	if main.registro:
		main.registro.acao("Janela: " + titulo)
	return d


func _show(d: AcceptDialog) -> void:
	d.popup_centered_clamped(d.min_size)


func _vbox(sep := 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


func _hbox(sep := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


func _grid(cols := 2) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 6)
	return g


func _grupo(titulo: String) -> Array:
	var pc := PanelContainer.new()
	var v := _vbox(6)
	pc.add_child(v)
	var l := Label.new()
	l.text = titulo
	l.add_theme_color_override("font_color", main.pal["accent"])
	v.add_child(l)
	v.add_child(HSeparator.new())
	return [pc, v]


func _lbl(t: String, dica := "") -> Label:
	var l := Label.new()
	l.text = t
	l.tooltip_text = dica
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	return l


func _num(v, dec: int, w := 110) -> LineEdit:
	var le := LineEdit.new()
	le.text = main.fmt(v, dec)
	le.custom_minimum_size = Vector2(w, 0)
	le.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	le.select_all_on_focus = true
	return le


func _txt(v: String, w := 220) -> LineEdit:
	var le := LineEdit.new()
	le.text = v
	le.custom_minimum_size = Vector2(w, 0)
	return le


func _ro(v: String, w := 110) -> LineEdit:
	var le := LineEdit.new()
	le.text = v
	le.editable = false
	le.custom_minimum_size = Vector2(w, 0)
	le.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return le


func _opt(itens: Array, atual: String, w := 220) -> OptionButton:
	var ob := OptionButton.new()
	ob.custom_minimum_size = Vector2(w, 0)
	for i in itens.size():
		ob.add_item(str(itens[i]), i)
	var k := itens.find(atual)
	if k >= 0:
		ob.select(k)
	elif itens.size() > 0:
		ob.select(0)
	ob.fit_to_longest_item = false
	return ob


func _opt_txt(ob: OptionButton) -> String:
	return ob.get_item_text(ob.selected) if ob.selected >= 0 else ""


func _chk(t: String, v: bool) -> CheckBox:
	var c := CheckBox.new()
	c.text = t
	c.button_pressed = v
	return c


func _radios(itens: Array, atual: int, vertical := true) -> Array:
	var box: BoxContainer = _vbox(2) if vertical else _hbox(14)
	var grp := ButtonGroup.new()
	var btns: Array = []
	for i in itens.size():
		var c := CheckBox.new()
		c.text = str(itens[i])
		c.button_group = grp
		c.button_pressed = i == atual
		box.add_child(c)
		btns.append(c)
	return [box, btns]


func _radio_val(btns: Array) -> int:
	for i in btns.size():
		if btns[i].button_pressed:
			return i
	return 0


func _n(le: LineEdit) -> float:
	return main.num(le.text)


func _linha(g: GridContainer, rot: String, w: Control, dica := "") -> void:
	g.add_child(_lbl(rot, dica))
	w.tooltip_text = dica
	g.add_child(w)


func _tipos_no() -> Array:
	var out: Array = []
	for r in main.db["pvs"]:
		var sigla := "TQ-PV" if str(r["sigla"]) == "TQ" else str(r["sigla"])
		out.append("%s-%s" % [sigla, r["nome"]])
	return out


# ------------------------------------------------------------------ mensagens

func mensagem(titulo: String, texto: String) -> void:
	var d := _dlg(titulo, Vector2i(420, 120), "OK", false)
	# mensagens podem surgir de dentro de outra janela (ex.: avisos de importação): não exclusivas
	d.exclusive = false
	d.dialog_text = texto
	_show(d)


func texto_longo(titulo: String, texto: String, nome_arquivo := "listagem.txt") -> void:
	var d := _dlg(titulo, Vector2i(900, 560), "Fecha", false)
	d.exclusive = false
	var v := _vbox()
	d.add_child(v)
	var h := _hbox()
	v.add_child(h)
	var te := TextEdit.new()
	var b1 := Button.new()
	b1.text = "Copiar"
	b1.pressed.connect(func():
		DisplayServer.clipboard_set(texto)
		main.set_status("Texto copiado."))
	h.add_child(b1)
	var b2 := Button.new()
	b2.text = "Salvar como texto…"
	b2.pressed.connect(func(): main.pedir_arquivo("salvar", ["*.txt ; Texto"], nome_arquivo,
		func(p): main.gravar_texto(p, texto)))
	h.add_child(b2)
	te.text = texto
	te.editable = false
	te.custom_minimum_size = Vector2(860, 480)
	te.size_flags_vertical = Control.SIZE_EXPAND_FILL
	te.add_theme_font_override("font", main.fonte_mono())
	te.add_theme_font_size_override("font_size", 13)
	v.add_child(te)
	_show(d)


func prompt(titulo: String, rotulo: String, valor: String, cb: Callable) -> void:
	var d := _dlg(titulo, Vector2i(420, 110))
	var v := _vbox()
	d.add_child(v)
	v.add_child(_lbl(rotulo))
	var le := _txt(valor, 380)
	v.add_child(le)
	d.register_text_enter(le)
	d.confirmed.connect(func(): cb.call(le.text.strip_edges()))
	_show(d)
	le.grab_focus.call_deferred()
	le.select_all.call_deferred()


# ------------------------------------------------------------------ nó (manual 2.1)

func abrir_no(nid: int) -> void:
	var n: Dictionary = Net.node_map(main.proj).get(nid, {})
	if n.is_empty():
		return
	var dados_alterados := {"v": false}
	var d := _dlg("Definição do Nó", Vector2i(560, 400))
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(540, 360)
	d.add_child(tabs)
	var pg := _vbox(10)
	pg.name = "Dados do Nó"
	tabs.add_child(pg)
	var g := _grid()
	pg.add_child(g)
	var nome := _txt(str(n["nome"]), 260)
	_linha(g, "Nome:", nome, "Nome exibido na área de trabalho (até 40 caracteres).")
	nome.max_length = 40
	var qi := _num(n["qp_i"], 4)
	qi.name = "VazaoPontualInicio"
	qi.text_changed.connect(func (_texto: String): dados_alterados["v"] = true)
	_linha(g, "Vazão pontual - Início de plano (l/s):", qi, "Vazão concentrada de rede existente, elevatória ou grande contribuinte.")
	var qf := _num(n["qp_f"], 4)
	qf.name = "VazaoPontualFim"
	qf.text_changed.connect(func (_texto: String): dados_alterados["v"] = true)
	_linha(g, "Vazão pontual - Fim de plano (l/s):", qf, "Vazão concentrada de rede existente, elevatória ou grande contribuinte.")
	var tipos := _tipos_no()
	var atual := ""
	for t in tipos:
		if str(t).begins_with(str(n["tipo"]) + "-"):
			atual = t
	var nr = main.results.get("nodes", {}).get(nid) if main.resultados_validos else null
	var tipo_calc_exibido := false
	if nr != null and bool(nr.get("tq", false)):
		var sigla_calc := str(nr.get("tipo", ""))
		for t in tipos:
			if str(t).begins_with(sigla_calc + "-"):
				atual = t
				tipo_calc_exibido = true
	var tipo := _opt(tipos, atual, 260)
	tipo.name = "TipoNo"
	_linha(g, "Tipo do nó:", tipo)
	var tipo_alterado := {"v": false}
	tipo.item_selected.connect(func (_indice: int):
		tipo_alterado["v"] = true
		dados_alterados["v"] = true)

	var pontuais := {"permitido": true, "qi": qi.text, "qf": qf.text}
	var atualizar_pontuais := func (_indice: int):
		var permitido := Net.permite_vazao_pontual(_opt_txt(tipo).split("-")[0])
		if bool(pontuais["permitido"]) and not permitido:
			pontuais["qi"] = qi.text
			pontuais["qf"] = qf.text
			if _n(qi) != 0.0 or _n(qf) != 0.0:


				dados_alterados["v"] = true
			qi.text = main.fmt(0.0, 4)
			qf.text = main.fmt(0.0, 4)
		elif permitido and not bool(pontuais["permitido"]):
			qi.text = str(pontuais["qi"])
			qf.text = str(pontuais["qf"])
		pontuais["permitido"] = permitido
		for campo in [qi, qf]:
			campo.editable = permitido
			campo.focus_mode = Control.FOCUS_ALL if permitido else Control.FOCUS_NONE
			campo.tooltip_text = "Vazão concentrada de rede existente, elevatória ou grande contribuinte." if permitido else "TL e TIL de passagem não admitem vazão pontual. Ao confirmar, o valor será zero."
	tipo.item_selected.connect(atualizar_pontuais)
	atualizar_pontuais.call(tipo.selected)
	var h := _hbox(14)
	pg.add_child(h)
	var gs := _grupo("Situação")
	h.add_child(gs[0])
	var mini := Control.new()
	mini.custom_minimum_size = Vector2(170, 130)
	mini.draw.connect(func(): _mini_situacao(mini, nid))
	gs[1].add_child(mini)
	var gt := _grupo("Dados Topográficos")
	gt[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(gt[0])
	var g2 := _grid()
	gt[1].add_child(g2)
	var nn := _num(n["n"], 2, 130)
	nn.text_changed.connect(func (_texto: String): dados_alterados["v"] = true)
	_linha(g2, "Norte (m):", nn, "Coordenadas planas (arbitrárias ou UTM). As extensões dos trechos vêm delas.")
	var ee := _num(n["e"], 2, 130)
	ee.text_changed.connect(func (_texto: String): dados_alterados["v"] = true)
	_linha(g2, "Este (m):", ee)
	var ct := _num(n["ct"], 3, 130)
	_linha(g2, "Cota do terreno (m):", ct)
	var ct_ok := {"v": bool(n.get("ct_ok", true)), "mudou": false}
	ct.text_changed.connect(func (_t):
		ct_ok["mudou"] = true
		dados_alterados["v"] = true)
	var calc := OptionButton.new()
	calc.add_item("Calcular…", 0)
	calc.add_item("Interpola nas Curvas de Nível", 1)
	calc.add_item("Interpola nos Pontos Cotados", 2)
	calc.add_item("Interp. nas C. Nível + P. Cotados", 3)
	calc.disabled = main.topo.vazio()
	calc.set_item_disabled(1, not main.topo.tem_curvas())
	calc.set_item_disabled(2, not main.topo.tem_pontos())
	calc.set_item_disabled(3, not (main.topo.tem_curvas() and main.topo.tem_pontos()))
	calc.tooltip_text = "Habilitado após a leitura de uma base topográfica (curvas de nível ou pontos cotados)."
	calc.item_selected.connect(func(ix):
		if ix == 0:
			return
		var w := Vector2(_n(ee), _n(nn))
		var r: Dictionary = main.cota_criterio(w, ix)
		if bool(r["ok"]):
			ct.text = main.fmt(r["z"], 3)
			ct_ok["mudou"] = true
			dados_alterados["v"] = true
			main.set_status("Cota calculada: %s m." % main.fmt(r["z"], 3))
		else:
			main.set_status("Não foi possível calcular a cota neste ponto (aumente o raio de busca).")
		calc.select(0))
	gt[1].add_child(calc)
	# resultados
	var pr := ScrollContainer.new()
	pr.name = "Resultados"
	tabs.add_child(pr)
	var rt := Label.new()
	rt.add_theme_font_override("font", main.fonte_mono())
	pr.add_child(rt)
	if nr == null:
		rt.text = "Resultados disponíveis após o dimensionamento (Ctrl+D)."
	else:
		var pr_no: Dictionary = Db.pv(main.db, str(nr["tipo"]))
		var sigla_resultado := str(pr_no.get("sigla_imp", nr["tipo"]))
		var descricao := str(pr_no["nome"])
		if bool(nr.get("degrau", false)):
			sigla_resultado = Db.rotulo_no(nr)
			descricao = "TIL com degrau" if str(nr.tipo) == "TR" else ("Poço de inspeção com degrau" if str(nr.tipo) == "PI" else "Poço de visita com degrau")
		elif bool(nr.get("tq", false)) and str(nr.tipo) == "PI":
			sigla_resultado = Db.rotulo_no(nr)
			descricao = "Poço de inspeção com tubo de queda"
		var s := "Tipo adotado no cálculo: %s - %s\nProfundidade do poço: %s m\n" % [sigla_resultado, descricao, main.fmt(nr["prof"], 3)]
		if float(nr["queda"]) > 0.001:
			s += "Desnível (degrau) no nó: %s m%s\n" % [main.fmt(nr["queda"], 3), "  → tubo de queda" if bool(nr["tq"]) else ""]
		for c in nr["conexoes"]:
			s += "\nTrecho: %s\n  Diâmetro (mm) ............ %d\n  Recobrimento (m) ......... %s\n  Cota do coletor (m) ...... %s\n  Profundidade do coletor .. %s\n" % [
				str(c["trecho"]), int(c["d"]), main.fmt(c["rec"], 3), main.fmt(c["cc"], 3), main.fmt(c["prof"], 3)]
		rt.text = s
		if main.resultados_atuais:
			rt.text = _balanco_no(n) + s
		if not main.resultados_atuais:
			rt.text += "\n(Resultados desatualizados: dimensione novamente.)"
	var estado_ui_no := {"nome": nome.text, "qi": qi.text, "qf": qf.text, "tipo": _opt_txt(tipo),
		"n": nn.text, "e": ee.text, "ct": ct.text}
	d.confirmed.connect(func():
		if _opt_txt(tipo).split("-")[0] == "TP" and not Net.til_passagem_valido(main.proj, int(n.id)):
			main.alertar("TIL de passagem", "Este órgão possui mais de uma entrada ou saída. Selecione PV para uma confluência.")
			return
		var nome_novo := nome.text.strip_edges() if nome.text.strip_edges() != "" else str(n["nome"])
		var mudou_nome := nome_novo != str(n["nome"])
		var muda_qi_pendente := not Net.permite_vazao_pontual(str(n["tipo"])) and not is_equal_approx(float(n["qp_i"]), _n(qi))
		var muda_qf_pendente := not Net.permite_vazao_pontual(str(n["tipo"])) and not is_equal_approx(float(n["qp_f"]), _n(qf))
		var mudou_qi := qi.text != str(estado_ui_no["qi"]) or muda_qi_pendente
		var mudou_qf := qf.text != str(estado_ui_no["qf"]) or muda_qf_pendente
		var mudou_tipo := _opt_txt(tipo) != str(estado_ui_no["tipo"])
		var mudou_n := nn.text != str(estado_ui_no["n"])
		var mudou_e := ee.text != str(estado_ui_no["e"])
		var mudou_ct := ct.text != str(estado_ui_no["ct"])
		if not (mudou_nome or mudou_qi or mudou_qf or mudou_tipo or mudou_n or mudou_e or mudou_ct):
			return
		var antes := {"tipo": str(n["tipo"]), "qp_i": float(n["qp_i"]), "qp_f": float(n["qp_f"]),
			"n": float(n["n"]), "e": float(n["e"]), "ct": float(n["ct"]), "ct_ok": bool(n.get("ct_ok", true))}
		if mudou_nome: n["nome"] = nome_novo
		if mudou_qi: n["qp_i"] = maxf(_n(qi), 0.0)
		if mudou_qf: n["qp_f"] = maxf(_n(qf), 0.0)
		if mudou_tipo and (not tipo_calc_exibido or bool(tipo_alterado["v"])):
			Net.definir_tipo_no(n, _opt_txt(tipo).split("-")[0])
		if mudou_n: n["n"] = _n(nn)
		if mudou_e: n["e"] = _n(ee)
		if mudou_ct:
			n["ct"] = _n(ct)
			n["ct_ok"] = true
		var calculo_mudou: bool = (
			str(n["tipo"]) != antes["tipo"]
			or not is_equal_approx(float(n["qp_i"]), antes["qp_i"])
			or not is_equal_approx(float(n["qp_f"]), antes["qp_f"])
			or not is_equal_approx(float(n["n"]), antes["n"])
			or not is_equal_approx(float(n["e"]), antes["e"])
			or not is_equal_approx(float(n["ct"]), antes["ct"])
			or bool(n.get("ct_ok", true)) != antes["ct_ok"])
		if calculo_mudou:
			main.on_changed("no")
		elif mudou_nome:
			main.on_changed("visual"))
	nome.text_changed.connect(func (_texto: String): dados_alterados["v"] = true)
	_show(d)


func _mini_situacao(c: Control, nid: int) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color.WHITE)
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.6, 0.6, 0.6), false, 1.0)
	var nodes := Net.node_map(main.proj)
	var n0: Dictionary = nodes[nid]
	var p0 := Net.pos(n0)
	var raio := 10.0
	for t in main.proj["trechos"]:
		if int(t["ni"]) == nid or int(t["nf"]) == nid:
			var o: Dictionary = nodes[int(t["nf"]) if int(t["ni"]) == nid else int(t["ni"])]
			raio = maxf(raio, p0.distance_to(Net.pos(o)))
	var esc := (minf(c.size.x, c.size.y) / 2.0 - 8.0) / raio
	var ctr := c.size / 2.0
	var f := c.get_theme_default_font()
	for t in main.proj["trechos"]:
		if int(t["ni"]) == nid or int(t["nf"]) == nid:
			var o: Dictionary = nodes[int(t["nf"]) if int(t["ni"]) == nid else int(t["ni"])]
			var dv := (Net.pos(o) - p0) * esc
			var q := ctr + Vector2(dv.x, -dv.y)
			c.draw_line(ctr, q, Color(0.15, 0.3, 0.8), 1.5)
			c.draw_string(f, (ctr + q) / 2.0 + Vector2(3, -3), str(t["nome"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.BLACK)
	c.draw_circle(ctr, 5, Color.WHITE)
	c.draw_arc(ctr, 5, 0, TAU, 16, Color(0.15, 0.3, 0.8), 1.5)
	c.draw_string(f, ctr + Vector2(6, -6), str(n0["nome"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.8, 0.1, 0.1))


# ------------------------------------------------------------------ trecho (manual 2.2)

func abrir_trecho(tid: int) -> void:
	var t: Dictionary = Net.trecho_map(main.proj).get(tid, {})
	if t.is_empty():
		return
	var nodes := Net.node_map(main.proj)
	var a: Dictionary = nodes[int(t["ni"])]
	var b: Dictionary = nodes[int(t["nf"])]
	var r = main.results.get("rows", {}).get(tid) if main.resultados_validos else null
	var d := _dlg("Dados do Trecho %s" % str(t["nome"]), Vector2i(600, 470))
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(580, 430)
	d.add_child(tabs)
	# --- Dados geométricos
	var pg := _vbox(8)
	pg.name = "Dados Geométricos"
	tabs.add_child(pg)
	var g0 := _grid()
	pg.add_child(g0)
	var nome := _txt(str(t["nome"]), 260)
	_linha(g0, "Nome do trecho:", nome)
	g0.add_child(_lbl("Nó inicial / final:"))
	g0.add_child(_lbl("%s  →  %s" % [str(a["nome"]), str(b["nome"])]))
	pg.add_child(HSeparator.new())
	var g1 := _grid(3)
	pg.add_child(g1)
	var l_geo := Net.pos(a).distance_to(Net.pos(b))
	var ext := _num(Net.comprimento(nodes, t), 2)
	ext.editable = float(t.get("ext_fix", 0.0)) > 0.0
	var fx_ext := _chk("Fixa extensão", float(t.get("ext_fix", 0.0)) > 0.0)
	fx_ext.tooltip_text = "Desmarcado: a extensão vem das coordenadas dos nós. Marcado: usa o valor digitado (traçado esquemático)."
	fx_ext.toggled.connect(func(on):
		ext.editable = on
		if not on:
			ext.text = main.fmt(l_geo, 2))
	g1.add_child(_lbl("Extensão (m):"))
	g1.add_child(ext)
	g1.add_child(fx_ext)
	g1.add_child(_lbl("Cota do terreno - montante (m):"))
	g1.add_child(_ro(main.fmt(a["ct"], 3)))
	g1.add_child(Control.new())
	g1.add_child(_lbl("Cota do terreno - jusante (m):"))
	g1.add_child(_ro(main.fmt(b["ct"], 3)))
	g1.add_child(Control.new())
	g1.add_child(_lbl("Declividade do terreno (m/m):"))
	var lt := maxf(Net.comprimento(nodes, t), 0.01)
	g1.add_child(_ro(main.fmt(Calc.declividade(float(a["ct"]), float(b["ct"]), lt), 4)))
	g1.add_child(Control.new())
	pg.add_child(HSeparator.new())
	var g2 := _grid(3)
	pg.add_child(g2)
	var dd := _num(t["d"], 0)
	var fx_d := _chk("Fixa Diâmetro", bool(t["fixa_d"]))
	fx_d.tooltip_text = "Para verificação: o dimensionamento não altera o diâmetro informado."
	g2.add_child(_lbl("Diâmetro (mm):"))
	g2.add_child(dd)
	g2.add_child(fx_d)
	var ccm := _num(t["cc_m"], 3)
	var ccj := _num(t["cc_j"], 3)
	var fx_c := _chk("Fixa Cotas", bool(t["fixa_cotas"]))
	fx_c.tooltip_text = "O dimensionamento não altera as cotas do coletor informadas."
	var pm := _ro(main.fmt(Calc.profundidade(float(a["ct"]), float(t["cc_m"])), 3))
	var pj := _ro(main.fmt(Calc.profundidade(float(b["ct"]), float(t["cc_j"])), 3))
	var decl := _ro(main.fmt(Calc.declividade(float(t["cc_m"]), float(t["cc_j"]), lt), 4))
	var atualiza := func(_x):
		pm.text = main.fmt(Calc.profundidade(float(a["ct"]), _n(ccm)), 3)
		pj.text = main.fmt(Calc.profundidade(float(b["ct"]), _n(ccj)), 3)
		decl.text = main.fmt(Calc.declividade(_n(ccm), _n(ccj), _n(ext)), 4)
	ccm.text_changed.connect(atualiza)
	ccj.text_changed.connect(atualiza)
	g2.add_child(_lbl("Cota do coletor - montante (m):"))
	g2.add_child(ccm)
	g2.add_child(fx_c)
	g2.add_child(_lbl("Profundidade - montante (m):"))
	g2.add_child(pm)
	g2.add_child(Control.new())
	g2.add_child(_lbl("Cota do coletor - jusante (m):"))
	g2.add_child(ccj)
	g2.add_child(Control.new())
	g2.add_child(_lbl("Profundidade - jusante (m):"))
	g2.add_child(pj)
	g2.add_child(Control.new())
	g2.add_child(_lbl("Declividade do trecho (m/m):"))
	g2.add_child(decl)
	# --- Especificações
	var pe := _vbox(8)
	pe.name = "Especificações"
	tabs.add_child(pe)
	var gq := _grupo("Quantitativo")
	pe.add_child(gq[0])
	var g3 := _grid()
	gq[1].add_child(g3)
	var mat := _opt(Db.nomes(main.db, "materiais"), str(t["material"]), 280)
	_linha(g3, "Material do tubo:", mat)
	var esc := _opt(Db.nomes(main.db, "escoramentos"), str(t["escoramento"]), 280)
	_linha(g3, "Tipo de escoramento:", esc, "Definido automaticamente se 'Definição automática do escoramento' estiver marcada no dimensionamento.")
	var sup := _opt(Db.nomes(main.db, "pavimentos"), str(t["superficie"]), 280)
	_linha(g3, "Tipo de superfície do terreno:", sup)
	var at := _radios(["Sim", "Não"], 0 if bool(t["aterro"]) else 1, false)
	_linha(g3, "Aterro compactado:", at[0], "Sim: o reaterro é calculado com empolamento de 30%.")
	var gdp := _grupo("Dados de Projeto")
	pe.add_child(gdp[0])
	var g4 := _grid()
	gdp[1].add_child(g4)
	var rec := _num(t["recob"], 3)
	_linha(g4, "Recobrimento mínimo (m):", rec, "0 = usa o recobrimento geral da tela de dimensionamento.")
	var pmx := _num(t["pmax"], 3)
	_linha(g4, "Profundidade máxima (m):", pmx, "0 = usa a profundidade máxima geral.")
	var sit := _opt(Db.nomes(main.db, "situacoes"), str(t["situacao"]), 280)
	_linha(g4, "Situação:", sit, "Define o layer no DXF. Se selecionar Interceptor, aplica apenas neste trecho os critérios hidráulicos de interceptor; os demais mantêm os critérios de coletor.")
	var crit := _opt(Calc.CRITERIOS, str(t.get("crit", "Global")), 280)
	_linha(g4, "Critério de interpolação de cotas:", crit, "Global = critério escolhido na janela de dimensionamento.")
	# --- Resultados
	var prs := ScrollContainer.new()
	prs.name = "Resultados hidráulicos"
	tabs.add_child(prs)
	var lr := Label.new()
	lr.add_theme_font_override("font", main.fonte_mono())
	prs.add_child(lr)
	if r == null:
		lr.text = "Resultados disponíveis após o dimensionamento (Ctrl+D)."
	else:
		var f := Callable(main, "fmt")
		var s := ""
		s += "Extensão (m): %28s\nDiâmetro (mm): %27d\nDeclividade (m/m): %23s\nMaterial: %s\n\n" % [f.call(r["L"], 2), int(r["d"]), f.call(r["i"], 4), str(r["material"])]
		s += "%-26s %12s %12s\n" % ["", "Montante", "Jusante"]
		s += "%-26s %12s %12s\n" % ["Cota do terreno (m)", f.call(r["ct_m"], 3), f.call(r["ct_j"], 3)]
		s += "%-26s %12s %12s\n" % ["Cota do coletor (m)", f.call(r["cc_m"], 3), f.call(r["cc_j"], 3)]
		s += "%-26s %12s %12s\n" % ["Prof. do coletor (m)", f.call(r["pc_m"], 3), f.call(r["pc_j"], 3)]
		s += "%-26s %12s %12s\n" % ["Recobrimento (m)", f.call(r["rec_m"], 3), f.call(r["rec_j"], 3)]
		s += "%-26s %12s %12s\n\n" % ["Prof. da vala (m)", f.call(r["pvala_m"], 3), f.call(r["pvala_j"], 3)]
		s += "%-26s %12s %12s\n" % ["", "In. Plano", "Fim Plano"]
		s += "%-26s %12s %12s\n" % ["Contribuição linear (l/s.km)", f.call(r["txi"], 3), f.call(r["txf"], 3)]
		s += "%-26s %12s %12s\n" % ["Contribuição no trecho (l/s)", f.call(r["ctr_i"], 3), f.call(r["ctr_f"], 3)]
		s += "%-26s %12s %12s\n" % ["Vazão pontual (l/s)", f.call(r["qp_i"], 3), f.call(r["qp_f"], 3)]
		s += "%-26s %12s %12s\n" % ["Vazão a montante (l/s)", f.call(r["qm_i"], 3), f.call(r["qm_f"], 3)]
		s += "%-26s %12s %12s\n" % ["Vazão a jusante (l/s)", f.call(r["qj_i"], 3), f.call(r["qj_f"], 3)]
		s += "%-26s %12s %12s\n" % ["Relação y/D", f.call(r["yd_i"], 2), f.call(r["yd_f"], 2)]
		s += "%-26s %12s %12s\n" % ["Velocidade (m/s)", f.call(r["v_i"], 2), f.call(r["v_f"], 2)]
		s += "%-26s %12s\n" % ["Arraste (Pa)", f.call(r["sigma"], 2)]
		s += "%-26s %12s %12s\n" % ["Vel. crít. aeração (m/s)", "", f.call(r["vc"], 2)]
		s += "%-26s %12s %12s\n" % ["Rugosidade (n ou k mm)", f.call(r["rug_i"], 4), f.call(r["rug_f"], 4)]
		s += "\nEscoramento: %s   •   Largura da vala: %s m" % [str(r["esc"]), f.call(r["larg"], 2)]
		if not r["obs"].is_empty():
			s += "\n\n• " + "\n• ".join(PackedStringArray(r["obs"]))
		if not main.resultados_atuais:
			s += "\n\n(Resultados desatualizados: dimensione novamente.)"
		lr.text = s
		if main.resultados_atuais:
			lr.text = _criterios(t, r) + s
	var estado_ui_trecho := {"nome": nome.text, "ext": ext.text, "fx_ext": fx_ext.button_pressed,
		"d": dd.text, "fx_d": fx_d.button_pressed, "cc_m": ccm.text, "cc_j": ccj.text,
		"fx_c": fx_c.button_pressed, "material": _opt_txt(mat), "escoramento": _opt_txt(esc),
		"superficie": _opt_txt(sup), "aterro": _radio_val(at[1]), "recob": rec.text, "pmax": pmx.text,
		"situacao": _opt_txt(sit), "crit": _opt_txt(crit)}
	d.confirmed.connect(func():
		var nome_novo := nome.text.strip_edges() if nome.text.strip_edges() != "" else str(t["nome"])
		var ui_nome_mudou := nome.text != str(estado_ui_trecho["nome"])
		var ui_ext_mudou := ext.text != str(estado_ui_trecho["ext"]) or fx_ext.button_pressed != bool(estado_ui_trecho["fx_ext"])
		var ui_d_mudou := dd.text != str(estado_ui_trecho["d"]) or fx_d.button_pressed != bool(estado_ui_trecho["fx_d"])
		var ui_ccm_mudou := ccm.text != str(estado_ui_trecho["cc_m"])
		var ui_ccj_mudou := ccj.text != str(estado_ui_trecho["cc_j"])
		var ui_fxc_mudou := fx_c.button_pressed != bool(estado_ui_trecho["fx_c"])
		var ui_mat_mudou := _opt_txt(mat) != str(estado_ui_trecho["material"])
		var ui_esc_mudou := _opt_txt(esc) != str(estado_ui_trecho["escoramento"])
		var ui_sup_mudou := _opt_txt(sup) != str(estado_ui_trecho["superficie"])
		var ui_aterro_mudou := _radio_val(at[1]) != int(estado_ui_trecho["aterro"])
		var ui_rec_mudou := rec.text != str(estado_ui_trecho["recob"])
		var ui_pmax_mudou := pmx.text != str(estado_ui_trecho["pmax"])
		var ui_sit_mudou := _opt_txt(sit) != str(estado_ui_trecho["situacao"])
		var ui_crit_mudou := _opt_txt(crit) != str(estado_ui_trecho["crit"])
		if not (ui_nome_mudou or ui_ext_mudou or ui_d_mudou or ui_ccm_mudou or ui_ccj_mudou or ui_fxc_mudou or
			ui_mat_mudou or ui_esc_mudou or ui_sup_mudou or ui_aterro_mudou or ui_rec_mudou or ui_pmax_mudou or ui_sit_mudou or ui_crit_mudou):
			return
		var antes := t.duplicate(true)
		if ui_nome_mudou: t["nome"] = nome_novo
		if ui_ext_mudou: t["ext_fix"] = maxf(_n(ext), 0.01) if fx_ext.button_pressed else 0.0
		if ui_d_mudou:
			t["d"] = maxf(_n(dd), 0.0)
			t["fixa_d"] = fx_d.button_pressed and float(t["d"]) > 0.0
		if ui_ccm_mudou: t["cc_m"] = _n(ccm)
		if ui_ccj_mudou: t["cc_j"] = _n(ccj)
		if ui_fxc_mudou: t["fixa_cotas"] = fx_c.button_pressed
		if ui_mat_mudou: t["material"] = _opt_txt(mat)
		if ui_esc_mudou: t["escoramento"] = _opt_txt(esc)
		if ui_sup_mudou: t["superficie"] = _opt_txt(sup)
		if ui_aterro_mudou: t["aterro"] = _radio_val(at[1]) == 0
		if ui_rec_mudou: t["recob"] = maxf(_n(rec), 0.0)
		if ui_pmax_mudou: t["pmax"] = maxf(_n(pmx), 0.0)
		if ui_sit_mudou: t["situacao"] = _opt_txt(sit)
		if ui_crit_mudou: t["crit"] = _opt_txt(crit)
		var calculo_mudou := false
		for campo in ["ext_fix", "d", "fixa_d", "cc_m", "cc_j", "fixa_cotas", "material", "escoramento", "superficie", "aterro", "recob", "pmax", "situacao", "crit"]:
			var atual = t.get(campo)
			var original = antes.get(campo)
			if (atual is int or atual is float) and (original is int or original is float):
				if not is_equal_approx(float(atual), float(original)):
					calculo_mudou = true
					break
			elif atual != original:
				calculo_mudou = true
				break
		if calculo_mudou:
			main.on_changed("trecho")
		elif str(t["nome"]) != str(antes["nome"]):
			main.on_changed("visual"))
	_show(d)


# ------------------------------------------------------------------ dimensionamento (manual cap. 4)

func abrir_dimensionamento() -> void:
	var p: Dictionary = main.proj["params"]
	var d := _dlg("Dados Gerais para o Cálculo", Vector2i(760, 420), "OK")
	var v := _vbox(8)
	d.add_child(v)
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(740, 300)
	v.add_child(tabs)
	var ajuda := Label.new()
	ajuda.add_theme_font_size_override("font_size", 12)
	var campos := {}
	var textos_aplicados := {}
	var reg := func(chave: String, w: Control, texto: String):
		campos[chave] = w
		w.name = chave
		if w is LineEdit:
			textos_aplicados[chave] = w.text
		w.tooltip_text = texto
		w.focus_entered.connect(func(): ajuda.text = texto)
	# Dados de consumo
	var pc := _hbox(16)
	pc.name = "Dados de consumo"
	tabs.add_child(pc)
	var gi := _grupo("Início de Plano")
	gi[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_child(gi[0])
	var gfi := _grid()
	gi[1].add_child(gfi)
	var gf := _grupo("Fim de Plano")
	gf[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_child(gf[0])
	var gff := _grid()
	gf[1].add_child(gff)
	var defs_i := [["pop_ini", "População (hab):", 0, "População a ser servida no início do plano."],
		["qpc_ini", "Consumo efetivo per capta (l/hab/dia):", 1, "Consumo de água efetivo por habitante (descontadas as perdas) no início do plano."],
		["c_ini", "Coeficiente de retorno:", 2, "Relação entre a vazão de esgoto coletada e a de água abastecida."],
		["k2_ini", "K2:", 2, "Coeficiente da hora de maior consumo do dia de maior consumo."]]
	var defs_f := [["pop_fin", "População (hab):", 0, "População a ser servida no fim do plano."],
		["qpc_fin", "Consumo efetivo per capta (l/hab/dia):", 1, "Consumo per capta para o final do plano."],
		["c_fin", "Coeficiente de retorno:", 2, "Coeficiente de retorno no fim do plano."],
		["k1", "K1:", 2, "Coeficiente do dia de maior consumo."],
		["k2_fin", "K2:", 2, "Coeficiente da hora de maior consumo do dia de maior consumo."]]
	for df in defs_i:
		var le := _num(p[df[0]], df[2])
		gfi.add_child(_lbl(df[1]))
		gfi.add_child(le)
		reg.call(df[0], le, df[3])
	for df in defs_f:
		var le := _num(p[df[0]], df[2])
		gff.add_child(_lbl(df[1]))
		gff.add_child(le)
		reg.call(df[0], le, df[3])
	# Dados gerais
	var pgx := _vbox(8)
	pgx.name = "Dados Gerais"
	tabs.add_child(pgx)
	var gg := _grupo("Condições de Cálculo")
	pgx.add_child(gg[0])
	var g := _grid(4)
	gg[1].add_child(g)
	var defs_g := [
		["q_min", "Vazão Mínima (l/s):", 2, 1.0, "O valor informado é aplicado ao cálculo, mesmo abaixo de 1,5 L/s; desvios do critério normativo são listados nas observações."],
		["tensao_min", "Tensão Trativa Mínima (Pa):", 1, 1.0, "Mínimo para garantir a autolimpeza da rede, com a vazão inicial."],
		["d_min", "Diâmetro Mínimo (mm):", 0, 1.0, "Menor diâmetro a adotar, conforme a disponibilidade de materiais."],
		["v_max", "Velocidade Máxima (m/s):", 2, 1.0, "Admitida em função da resistência do material do coletor."],
		["infiltracao", "Taxa de Infiltração (l/s/km):", 2, 1.0, "Contribuição compulsória do lençol freático."],
		["degrau_min", "Alt. de Degrau Mínima (cm):", 0, 100.0, "Altura mínima de degrau adotada para reduzir a declividade do coletor."],
		["recob_min", "Recobrimento Mínimo (m):", 2, 1.0, "Recobrimento mínimo sobre a geratriz superior do tubo."],
		["degrau_max", "Alt. de Degrau Máxima (cm):", 0, 100.0, "Diferença positiva entre a cota de chegada e a saída indica degrau até este limite. Acima dele, indica tubo de queda."],
		["prof_max", "Profundidade Máxima (m):", 2, 1.0, "Acima dela é gerada uma observação na planilha de observações."],
		["i_min_constr", "Declividade Mínima (m/m):", 5, 1.0, "Valor abaixo de 0,00455 m/m substitui a declividade normativa no cálculo; cada trecho fora da NBR é indicado nas observações."],
		["dist_max_pv", "Distância Máx. entre PVs (m):", 1, 1.0, "Trechos mais longos geram aviso no traçado e observação no cálculo."]]
	var fatores := {}
	for df in defs_g:
		var le := _num(float(p[df[0]]) * float(df[3]), df[2], 100)
		g.add_child(_lbl(df[1]))
		g.add_child(le)
		reg.call(df[0], le, df[4])
		fatores[df[0]] = df[3]
	var numauto := _chk("Renumerar nós, coletores e trechos ao dimensionar", bool(p["num_auto"]))
	reg.call("num_auto", numauto, "")
	gg[1].add_child(numauto)
	# Critérios
	var pcr := _vbox(8)
	pcr.name = "Critérios de Cálculo"
	tabs.add_child(pcr)
	var hc := _hbox(16)
	pcr.add_child(hc)
	var gm := _grupo("Método de Cálculo")
	hc.add_child(gm[0])
	var rm := _radios(["Manning", "Fórmula Universal"], int(p["metodo"]), false)
	gm[1].add_child(rm[0])
	var ga := _grupo("Ajuste de rugosidade pela velocidade")
	ga[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hc.add_child(ga[0])
	var ajuste_inicial := int(p["ajuste_rug"])
	if ajuste_inicial in [3, 4] and int(p["metodo"]) != 0:
		ajuste_inicial = 2
	var ra := _radios(["Inferior (otimista)", "Superior (pessimista)", "Utiliza o valor do banco de dados", "NBR 9649 (Manning n = 0,013)", "NBR 14486:2000 (Manning n = 0,010)"], ajuste_inicial)
	ga[1].add_child(ra[0])
	ra[1][3].disabled = int(p["metodo"]) != 0
	ra[1][4].disabled = int(p["metodo"]) != 0
	rm[1][0].toggled.connect(func (ativo: bool):
		ra[1][3].disabled = not ativo
		ra[1][4].disabled = not ativo
		if not ativo and (ra[1][3].button_pressed or ra[1][4].button_pressed):
			ra[1][2].button_pressed = true)
	var gc := _grupo("Ajuste de Cotas Intermediárias")
	pcr.add_child(gc[0])
	var rc := _radios(["Utiliza somente as cotas de PV's", "Interpola nas curvas de nível", "Interpola nos pontos cotados"], int(p["cotas_interm"]))
	gc[1].add_child(rc[0])
	rc[1][1].disabled = not main.topo.tem_curvas()
	rc[1][2].disabled = not main.topo.tem_pontos()
	var hk := _hbox(24)
	gc[1].add_child(hk)
	var plast := _chk("Rede 100% Plástico", bool(p["rede_plastica"]))
	var estado_14486 := {"ativo": int(p.get("ajuste_rug", 0)) == 4,
		"anterior": bool(p.get("rede_plastica_pre_14486", p.get("rede_plastica", false)))}
	var atualizar_perfil := func ():
		var ativo: bool = ra[1][4].button_pressed
		if ativo and not bool(estado_14486["ativo"]):
			estado_14486["anterior"] = plast.button_pressed
			plast.button_pressed = true
		elif not ativo and bool(estado_14486["ativo"]):
			plast.button_pressed = bool(estado_14486["anterior"])
		estado_14486["ativo"] = ativo
		plast.disabled = ativo
	for rb in ra[1]:
		rb.toggled.connect(func (_pressed: bool): atualizar_perfil.call())
	plast.button_pressed = true if estado_14486["ativo"] else plast.button_pressed
	plast.disabled = bool(estado_14486["ativo"])
	plast.tooltip_text = "Atribui acessórios plásticos aos PVs. No perfil NBR 14486, os trechos precisam estar identificados como PVC e materiais incompatíveis bloqueiam o cálculo."
	hk.add_child(plast)
	var escauto := _chk("Definição automática do escoramento", bool(p["escoramento_auto"]))
	escauto.tooltip_text = "Escolhe o escoramento pela profundidade da vala (faixas do banco de dados)."
	hk.add_child(escauto)
	# rodapé: arquivo de resultados, luzes e Inicia
	var rod := _hbox(10)
	v.add_child(rod)
	var arq := Label.new()
	arq.text = "Arquivo de Resultados: %s" % main.ultimo_res
	arq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arq.add_theme_color_override("font_color", main.pal["accent"])
	rod.add_child(arq)
	var luzes := Control.new()
	luzes.custom_minimum_size = Vector2(76, 24)
	var estado := {"luz": main.results.get("luz", "") if main.resultados_atuais else ""}
	luzes.draw.connect(func():
		var cores := {"vermelha": Color(0.9, 0.1, 0.1), "amarela": Color(0.98, 0.85, 0.1), "verde": Color(0.1, 0.75, 0.2)}
		var k := 0
		for nome in ["vermelha", "amarela", "verde"]:
			var on: bool = estado["luz"] == nome
			var ctr := Vector2(12 + k * 26, 12)
			luzes.draw_circle(ctr, 10, Color(0.75, 0.75, 0.75))
			luzes.draw_circle(ctr, 8, cores[nome] if on else cores[nome].darkened(0.65).lerp(Color(0.85, 0.85, 0.85), 0.5))
			k += 1)
	rod.add_child(luzes)
	v.add_child(ajuda)
	ajuda.text = "Preencha os dados e clique em Inicia para dimensionar a rede."
	var aplica := func():
		var antes := p.duplicate(true)
		for k in campos.keys():
			var w = campos[k]
			if w is LineEdit:

				if w.text != textos_aplicados[k]:
					p[k] = main.num(w.text) / float(fatores.get(k, 1.0))
					textos_aplicados[k] = w.text
			elif w is CheckBox:
				p[k] = w.button_pressed
		for k in ["pop_ini", "pop_fin", "qpc_ini", "qpc_fin", "c_ini", "c_fin", "q_min", "d_min", "infiltracao", "recob_min",
				"prof_max", "tensao_min", "v_max", "degrau_min", "degrau_max", "i_min_constr", "dist_max_pv"]:
			p[k] = maxf(float(p[k]), 0.0)
		for k in ["k1", "k2_ini", "k2_fin"]:
			p[k] = maxf(float(p[k]), 1.0)
		p["metodo"] = _radio_val(rm[1])
		var ajuste_novo := _radio_val(ra[1])
		if ajuste_novo == 4:
			p["rede_plastica_pre_14486"] = bool(estado_14486["anterior"])
			p["rede_plastica"] = true
		else:
			p["rede_plastica"] = plast.button_pressed
		p["ajuste_rug"] = ajuste_novo
		p["cotas_interm"] = _radio_val(rc[1])
		p["escoramento_auto"] = escauto.button_pressed

		if p != antes:
			main.marcar_alterado()
	var salvar_apos_calculo := {"ativo": false}
	var executar_dimensionamento := func ():
		aplica.call()
		var res: Dictionary = main.executar_calculo()
		if bool(salvar_apos_calculo["ativo"]) and main.current_path != "":
			salvar_apos_calculo["ativo"] = false
			main._save_to(main.current_path, false)
		estado["luz"] = res.get("luz", "vermelha")
		luzes.queue_redraw()
		arq.text = "Arquivo de Resultados: %s" % main.ultimo_res
		var n_obs: int = res.get("obs", []).size()
		if str(estado["luz"]) == "verde":
			ajuda.text = "Dimensionamento concluído sem problemas."
		elif str(estado["luz"]) == "amarela":
			ajuda.text = "Dimensionamento concluído com %d observação(ões). Veja a Planilha de Observações (botão OBS)." % n_obs
		else:
			ajuda.text = "O cálculo não pôde ser concluído: %s" % " ".join(PackedStringArray(res.get("erros", ["verifique a rede."])))
		var resumo_orgaos: String = main.resumo_desniveis(res)
		if not resumo_orgaos.is_empty():
			ajuda.text += "\n" + resumo_orgaos
		d.ok_button_text = "OK"
	var preparar_dimensionamento := func ():
		var interf: Dictionary = main.proj.get("interferencias", {})
		var tem_dados: bool = (not main.proj.get("nodes", []).is_empty() or not main.proj.get("trechos", []).is_empty()
			or main.topo.tem_curvas() or main.topo.tem_pontos() or not main.topo.ruas.is_empty()
			or not interf.get("feicoes", []).is_empty())
		if main.current_path != "" or not main.dirty or not tem_dados:
			executar_dimensionamento.call()
			return
		var salvar := ConfirmationDialog.new()
		salvar.title = "Projeto ainda não salvo"
		salvar.dialog_text = "Este projeto ainda não foi salvo. Como deseja continuar?"
		salvar.ok_button_text = "Salvar e calcular"
		salvar.cancel_button_text = "Cancelar"
		salvar.add_button("Calcular sem salvar", false, "calcular_sem_salvar")
		d.add_child(salvar)
		salvar.confirmed.connect(func ():
			salvar.hide()
			var seletor := FileDialog.new()
			seletor.access = FileDialog.ACCESS_FILESYSTEM
			seletor.file_mode = FileDialog.FILE_MODE_SAVE_FILE
			seletor.title = "Salvar projeto antes do dimensionamento"
			seletor.current_dir = main._data_dir()
			seletor.current_file = main._safe_name() + ".oesg"
			seletor.add_filter("*.oesg ; Projeto OpenEsg")
			seletor.add_filter("*.gpkg ; GeoPackage")
			seletor.add_filter("*.esg ; Projeto ESG")
			seletor.file_selected.connect(func (path: String):
				if path.get_extension() == "":
					path += ".oesg"
				if main._save_to(path, false):
					salvar_apos_calculo["ativo"] = true
					executar_dimensionamento.call())
			d.add_child(seletor)
			seletor.popup_centered_clamped(Vector2i(900, 560)))
		salvar.custom_action.connect(func (acao: String):
			if acao == "calcular_sem_salvar":
				salvar.hide()
				executar_dimensionamento.call())
		salvar.canceled.connect(func (): salvar.hide())
		salvar.visibility_changed.connect(func ():
			if not salvar.visible:
				salvar.queue_free())
		_show(salvar)
	d.add_button("Inicia", false, "inicia")
	d.custom_action.connect(func (acao):
		if acao != "inicia":
			return
		var afetados: Array[String] = []
		if plast.button_pressed and _radio_val(ra[1]) != 4:
			for trecho in main.proj.get("trechos", []):
				var material := str(trecho.get("material", ""))
				if material != "" and not Db.material_plastico(material):
					afetados.append(str(trecho.get("nome", "?")))
		if not afetados.is_empty():
			var aviso := ConfirmationDialog.new()
			aviso.title = "Rede 100% plástica"
			aviso.dialog_text = "Os trechos %s estão cadastrados com material não plástico. Ao continuar, o material deles será alterado para PVC, e essa mudança também ficará no projeto salvo. Deseja continuar?" % ", ".join(afetados)


			d.add_child(aviso)
			aviso.confirmed.connect(func (): preparar_dimensionamento.call())
			aviso.visibility_changed.connect(func ():
				if not aviso.visible:
					aviso.queue_free())
			_show(aviso)
		else:
			preparar_dimensionamento.call())
	d.confirmed.connect(func(): aplica.call())
	_show(d)


# ------------------------------------------------------------------ opções

func abrir_area() -> void:
	var a: Dictionary = main.proj["area"]
	var d := _dlg("Área de Trabalho", Vector2i(440, 240))
	var v := _vbox()
	d.add_child(v)
	var g := _grid()
	v.add_child(g)
	var ln := _num(a["ln"], 2, 140)
	_linha(g, "Compr. direção N (m):", ln, "Dimensão da área de trabalho na direção norte-sul.")
	var le := _num(a["le"], 2, 140)
	_linha(g, "Compr. direção E (m):", le, "Dimensão da área de trabalho na direção este-oeste.")
	var n0 := _num(a["n0"], 2, 140)
	_linha(g, "Coordenada da origem N (m):", n0, "Ponto de referência (canto inferior esquerdo); arbitrário ou UTM.")
	var e0 := _num(a["e0"], 2, 140)
	_linha(g, "Coordenada da origem E (m):", e0)
	var gr := _num(a["grid"], 2, 140)
	_linha(g, "Grid (m):", gr, "Espaçamento do grid de coordenadas.")
	var nota := _lbl("Medidas em metros")
	nota.add_theme_font_size_override("font_size", 12)
	v.add_child(nota)
	d.confirmed.connect(func():
		a["ln"] = maxf(_n(ln), 1.0)
		a["le"] = maxf(_n(le), 1.0)
		a["n0"] = _n(n0)
		a["e0"] = _n(e0)
		a["grid"] = maxf(_n(gr), 0.0)
		main.marcar_alterado()
		main.plan.sem_zoom())
	_show(d)


func abrir_tracado() -> void:
	var o: Dictionary = main.opts
	var d := _dlg("Traçado da Rede", Vector2i(380, 280))
	var v := _vbox()
	d.add_child(v)
	var c1 := _chk("Mostrar grid de coordenadas", bool(o.get("mostra_grid", true)))
	var c2 := _chk("Mostrar imagem de fundo", bool(o.get("mostra_imagem", true)))
	var c3 := _chk("Rótulos dos nós (nome e cota)", bool(o.get("rotulo_no", true)))
	var c4 := _chk("Rótulos dos trechos", bool(o.get("rotulo_trecho", true)))
	var c5 := _chk("Resultados na planta (ø, extensão, declividade)", bool(o.get("rotulo_resultado", true)))
	for c in [c1, c2, c3, c4, c5]:
		v.add_child(c)
	var g := _grid()
	v.add_child(g)
	var esp := _opt(["1", "2", "3", "4"], str(int(o.get("espessura", 2))), 80)
	_linha(g, "Espessura do traço:", esp)
	d.confirmed.connect(func():
		o["mostra_grid"] = c1.button_pressed
		o["mostra_imagem"] = c2.button_pressed
		o["rotulo_no"] = c3.button_pressed
		o["rotulo_trecho"] = c4.button_pressed
		o["rotulo_resultado"] = c5.button_pressed
		o["espessura"] = int(_opt_txt(esp))
		main.salvar_config()
		main.plan.redesenhar())
	_show(d)


func abrir_exibicao_dxf(aba := 0, ao_exportar := Callable()) -> AcceptDialog:
	var o: Dictionary = main.opts
	var d := _dlg("Exibição", Vector2i(520, 300))
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(500, 260)
	d.add_child(tabs)
	# topografia
	var pt := _vbox()
	pt.name = "Topografia"
	tabs.add_child(pt)
	var h1 := _hbox(16)
	pt.add_child(h1)
	var gd := _grupo("Desenho")
	h1.add_child(gd[0])
	var desenho_inicial := 1 if int(o.get("topo_desenho", 0)) == 2 else 0
	var rd := _radios(["Desenha", "Não desenha"], desenho_inicial)
	gd[1].add_child(rd[0])
	var gt := _grupo("Texto")
	h1.add_child(gt[0])
	var ctx := _chk("Desenha", bool(o.get("topo_texto", false)))
	gt[1].add_child(ctx)
	var h2 := _hbox(16)
	pt.add_child(h2)
	var gl := _grupo("Legendas")
	h2.add_child(gl[0])
	var cleg := _chk("Desenha Legenda", bool(o.get("topo_legenda", true)))
	gl[1].add_child(cleg)
	var ints := [10.0, 5.0, 1.0]
	var rl := _radios(["10 em 10m", "5 em 5m", "1 em 1m"], maxi(ints.find(float(o.get("topo_leg_int", 5.0))), 0), false)
	gl[1].add_child(rl[0])
	var gco := _grupo("Cor")
	h2.add_child(gco[0])
	var gcc := _grid()
	gco[1].add_child(gcc)
	var cp := ColorPickerButton.new()
	cp.color = Color(str(o.get("cor_principal", "ee7340")))
	cp.custom_minimum_size = Vector2(50, 22)
	var cs := ColorPickerButton.new()
	cs.color = Color(str(o.get("cor_secundaria", "fad85a")))
	cs.custom_minimum_size = Vector2(50, 22)
	_linha(gcc, "Principal:", cp)
	_linha(gcc, "Secundária:", cs)
	# ruas
	var pr := _vbox()
	pr.name = "Ruas"
	tabs.add_child(pr)
	var crua := _chk("Desenha ruas", bool(o.get("ruas_desenho", true)))
	pr.add_child(crua)
	var gr := _grid()
	pr.add_child(gr)
	var corr := ColorPickerButton.new()
	corr.color = Color(str(o.get("cor_ruas", "339eb8")))
	corr.custom_minimum_size = Vector2(50, 22)
	_linha(gr, "Cor:", corr)
	# pontos
	var pp := _vbox()
	pp.name = "Ptos. Cotados"
	tabs.add_child(pp)
	var cpd := _chk("Desenha pontos cotados", bool(o.get("pontos_desenho", true)))
	var cpv := _chk("Mostra o valor das cotas", bool(o.get("pontos_valor", true)))
	pp.add_child(cpd)
	pp.add_child(cpv)
	var gp := _grid()
	pp.add_child(gp)
	var corp := ColorPickerButton.new()
	corp.color = Color(str(o.get("cor_pontos", "2673bf")))
	corp.custom_minimum_size = Vector2(50, 22)
	_linha(gp, "Cor:", corp)
	# exporta
	var pe := _hbox(20)
	pe.name = "Exporta"
	tabs.add_child(pe)
	var ge := _grupo("Exportar")
	pe.add_child(ge[0])
	var exps := [["exp_rede", "Rede"], ["exp_ruas", "Ruas"], ["exp_topo", "Topografia"], ["exp_malha", "Malha"],
		["exp_margem", "Margem"], ["exp_pontos", "Pontos Cotados"]]
	var cex := {}
	for e in exps:
		var c := _chk(e[1], bool(o.get(e[0], true)))
		ge[1].add_child(c)
		cex[e[0]] = c
	var ges := _grupo("Escala")
	pe.add_child(ges[0])
	var hs := _hbox(4)
	ges[1].add_child(hs)
	hs.add_child(_lbl("1:"))
	var escala := _num(o.get("exp_escala", 1000.0), 0, 100)
	hs.add_child(escala)
	tabs.current_tab = aba
	if ao_exportar.is_valid():
		for k in 3:
			tabs.set_tab_disabled(k, true)
		d.ok_button_text = "OK"
		var modo := Label.new()
		modo.name = "ModoExportacaoDXF"
		modo.custom_minimum_size = Vector2(230, 0)
		modo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		modo.text = "Planta com resultados hidráulicos aprovados e atualizados." if main.motivo_bloqueio() == "" else "Exportação do traçado atual, sem resultados hidráulicos. Use Ctrl+D para incluir o dimensionamento."
		ges[1].add_child(modo)
	var aplicar := func ():
		o["topo_desenho"] = 0 if _radio_val(rd[1]) == 0 else 2
		o["topo_texto"] = ctx.button_pressed
		o["topo_legenda"] = cleg.button_pressed
		o["topo_leg_int"] = ints[_radio_val(rl[1])]
		o["cor_principal"] = cp.color.to_html(false)
		o["cor_secundaria"] = cs.color.to_html(false)
		o["ruas_desenho"] = crua.button_pressed
		o["cor_ruas"] = corr.color.to_html(false)
		o["pontos_desenho"] = cpd.button_pressed
		o["pontos_valor"] = cpv.button_pressed
		o["cor_pontos"] = corp.color.to_html(false)
		for k in cex.keys():
			o[k] = cex[k].button_pressed
		o["exp_escala"] = maxf(_n(escala), 1.0)
		main.salvar_config()
		main.plan.redesenhar()
	if not ao_exportar.is_valid():
		d.add_button("Aplicar", false, "aplicar")
		d.custom_action.connect(func (acao: String):
			if acao == "aplicar":
				aplicar.call())
	d.confirmed.connect(func ():
		aplicar.call()
		if ao_exportar.is_valid():
			ao_exportar.call())
	_show(d)
	return d


func abrir_cotas() -> void:
	var o: Dictionary = main.opts
	var d := _dlg("Interpolador CT", Vector2i(470, 380))
	var v := _vbox()
	d.add_child(v)
	var gm := _grupo("Modo do Traçado")
	v.add_child(gm[0])
	var modos := ["none", "cc", "prx", "int", "mde"]
	var rm := _radios(["Sem cálculo automático de cotas", "Fixar cotas e coordenadas", "Fixar cota do ponto mais próximo",
		"Interpolação de cotas nas curvas de nível", "Usar cota do pixel do MDE GeoTIFF"], maxi(modos.find(str(o.get("cota_modo", "int"))), 0))
	gm[1].add_child(rm[0])
	rm[1][1].disabled = not main.topo.tem_pontos()
	rm[1][2].disabled = not main.topo.tem_pontos()
	rm[1][3].disabled = not main.topo.tem_curvas()
	rm[1][4].disabled = main.topo.mde == null
	var gp := _grupo("Parâmetros para interpolação nas curvas de nível")
	v.add_child(gp[0])
	var g := _grid()
	gp[1].add_child(g)
	var raio := _num(o.get("raio", 100.0), 2)
	_linha(g, "Raio de Busca (m):", raio, "Área de influência considerada no cálculo da cota. Durante o traçado, aparece como um círculo em volta do cursor. Sobre uma curva de nível, a cota é a da curva (sem interpolação).")
	var prec := HSlider.new()
	prec.min_value = 1
	prec.max_value = 10
	prec.step = 1
	prec.value = int(o.get("precisao", 3))
	prec.custom_minimum_size = Vector2(200, 0)
	_linha(g, "Precisão de Busca (mín. → máx.):", prec, "Quantidade de retas de maior declive pesquisadas (mais precisa = mais lenta).")
	var rastro := _chk("Rastro", bool(o.get("rastro", true)))
	rastro.tooltip_text = "Mostra a área de influência e as retas usadas no cálculo da cota."
	gp[1].add_child(rastro)
	d.confirmed.connect(func():
		o["cota_modo"] = modos[_radio_val(rm[1])]
		o["raio"] = maxf(_n(raio), 1.0)
		o["precisao"] = int(prec.value)
		o["rastro"] = rastro.button_pressed
		main.salvar_config()
		main.atualizar_modos())
	_show(d)


func abrir_recalcular() -> void:
	var o: Dictionary = main.opts
	var d := _dlg("Recalcular Cotas", Vector2i(560, 370))
	var v := _vbox()
	d.add_child(v)
	var h := _hbox(16)
	v.add_child(h)
	var gr := _grupo("Recalcular")
	h.add_child(gr[0])
	var rr := _radios(["Todos os pontos", "Somente pontos sem cotas confirmadas"], 1)
	gr[1].add_child(rr[0])
	var gc := _grupo("Critérios")
	gc[0].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(gc[0])
	var tc: bool = main.topo.tem_curvas()
	var tp: bool = main.topo.tem_pontos()
	var rc := _radios(["Curvas de Nível", "Pontos Cotados", "Curvas de Nível e Pontos Cotados", "MDE GeoTIFF (pixel do PV)"], 0 if tc else (1 if tp else 3))
	gc[1].add_child(rc[0])
	rc[1][0].disabled = not tc
	rc[1][1].disabled = not tp
	rc[1][2].disabled = not (tc and tp)
	rc[1][3].disabled = main.topo.mde == null
	var g := _grid()
	v.add_child(g)
	var raio := _num(o.get("raio", 100.0), 2)
	_linha(g, "Raio de Busca - curvas (m):", raio)
	var prec := HSlider.new()
	prec.min_value = 1
	prec.max_value = 10
	prec.step = 1
	prec.value = int(o.get("precisao", 3))
	prec.custom_minimum_size = Vector2(200, 0)
	_linha(g, "Precisão de Busca:", prec)
	var rp := _num(o.get("raio_pontos", 100.0), 2)
	_linha(g, "Precisão para cálculo de cota - pontos cotados (m):", rp, "Raio máximo para aceitar o ponto cotado mais próximo.")
	var nota := _lbl("Nós cujas cotas não puderem ser calculadas ficam marcados com um X vermelho.")
	nota.add_theme_font_size_override("font_size", 12)
	v.add_child(nota)
	d.confirmed.connect(func():
		o["raio"] = maxf(_n(raio), 1.0)
		o["precisao"] = int(prec.value)
		o["raio_pontos"] = maxf(_n(rp), 0.1)
		main.salvar_config()
		main.recalcular_cotas(_radio_val(rr[1]) == 0, _radio_val(rc[1]) + 1))
	if not tc and not tp and main.topo.mde == null:
		d.get_ok_button().disabled = true
		nota.text = "Adicione uma camada vetorial com cotas ou um MDE GeoTIFF antes de recalcular."
	_show(d)


func abrir_propriedades() -> void:
	var info: Dictionary = main.proj["info"]
	var ref: Dictionary = main.proj["referencia"]
	var d := _dlg("Propriedades do Projeto", Vector2i(520, 380))
	var v := _vbox()
	d.add_child(v)
	var g := _grid()
	v.add_child(g)
	var p := _txt(str(info.get("projeto", "")), 300)
	_linha(g, "Nome do projeto:", p)
	var r := _txt(str(info.get("responsavel", "")), 300)
	_linha(g, "Responsável técnico:", r)
	var l := _txt(str(info.get("local", "")), 300)
	_linha(g, "Município / bairro:", l)
	var gr := _grupo("Referência espacial")
	v.add_child(gr[0])
	var g2 := _grid()
	gr[1].add_child(g2)
	var crs := _txt(str(ref.get("crs", "")), 300)
	crs.placeholder_text = "ex.: EPSG:31983 (SIRGAS 2000 / UTM 23S)"
	_linha(g2, "Sistema de referência (CRS):", crs, "Deixe vazio se as coordenadas forem arbitrárias: o projeto fica como “referência não informada”.")
	var uh := _txt(str(ref.get("unidade_horizontal", "m")), 80)
	_linha(g2, "Unidade horizontal:", uh)
	var uv := _txt(str(ref.get("unidade_vertical", "m")), 80)
	_linha(g2, "Unidade vertical:", uv)
	var dv := _txt(str(ref.get("datum_vertical", "não informado")), 300)
	_linha(g2, "Datum vertical:", dv)
	var ot := _txt(str(ref.get("origem_topografia", "")), 300)
	_linha(g2, "Origem da base topográfica:", ot)
	var dt := _txt(str(ref.get("data_topografia", "")), 160)
	_linha(g2, "Data da base topográfica:", dt)
	var est := _lbl("Situação: " + Net.referencia_texto(main.proj))
	est.add_theme_font_size_override("font_size", 12)
	gr[1].add_child(est)
	d.confirmed.connect(func():
		info["projeto"] = p.text.strip_edges()
		info["responsavel"] = r.text.strip_edges()
		info["local"] = l.text.strip_edges()
		ref["crs"] = crs.text.strip_edges()
		ref["unidade_horizontal"] = uh.text.strip_edges()
		ref["unidade_vertical"] = uv.text.strip_edges()
		ref["datum_vertical"] = dv.text.strip_edges()
		ref["origem_topografia"] = ot.text.strip_edges()
		ref["data_topografia"] = dt.text.strip_edges()
		main.marcar_alterado())
	_show(d)


func abrir_desloca(tid: int) -> void:
	var t: Dictionary = Net.trecho_map(main.proj).get(tid, {})
	if t.is_empty():
		return
	var d := _dlg("Desloca Trecho %s" % str(t["nome"]), Vector2i(420, 160))
	var v := _vbox()
	d.add_child(v)
	v.add_child(_lbl("Translação paralela, mantendo a direção do trecho."))
	var g := _grid()
	v.add_child(g)
	var lado := _radios(["Esquerda", "Direita"], 0, false)
	_linha(g, "Lado (olhando no sentido do escoamento):", lado[0])
	var dist := _num(5.0, 2)
	_linha(g, "Deslocamento (m):", dist)
	d.confirmed.connect(func(): main.deslocar_trecho(tid, _n(dist), _radio_val(lado[1]) == 0))
	_show(d)


# ------------------------------------------------------------------ seleção de layers DXF

func abrir_layers(titulo: String, arquivo: String, info: Dictionary, preferidos: Array, cb: Callable) -> void:
	var d := _dlg(titulo, Vector2i(520, 420))
	var v := _vbox()
	d.add_child(v)
	v.add_child(_lbl("Arquivo: %s" % arquivo))
	var h := _hbox()
	v.add_child(h)
	var tree := Tree.new()
	tree.custom_minimum_size = Vector2(330, 300)
	tree.hide_root = true
	tree.columns = 2
	tree.set_column_expand(1, false)
	tree.set_column_custom_minimum_width(1, 70)
	var root := tree.create_item()
	var itens: Array = []
	var lays: Array = info["layers"]
	var algum := false
	for ly in lays:
		for pref in preferidos:
			if str(ly).to_upper().contains(pref):
				algum = true
	for ly in lays:
		var it := tree.create_item(root)
		it.set_cell_mode(0, TreeItem.CELL_MODE_CHECK)
		it.set_editable(0, true)
		it.set_text(0, str(ly))
		var marcar := not algum
		for pref in preferidos:
			if str(ly).to_upper().contains(pref):
				marcar = true
		it.set_checked(0, marcar)
		it.set_text(1, "%d ent." % int(info["contagem"].get(ly, 0)))
		itens.append(it)
	h.add_child(tree)
	var bv := _vbox()
	h.add_child(bv)
	var estado_ini: Array = []
	for it in itens:
		estado_ini.append(it.is_checked(0))
	for b in [["Marca Todos", 1], ["Desmarca Todos", 0], ["Reset", 2]]:
		var bt := Button.new()
		bt.text = b[0]
		var modo: int = b[1]
		bt.pressed.connect(func():
			for k in itens.size():
				itens[k].set_checked(0, estado_ini[k] if modo == 2 else modo == 1))
		bv.add_child(bt)
	d.confirmed.connect(func():
		var sel := {}
		for it in itens:
			if it.is_checked(0):
				sel[it.get_text(0)] = true
		cb.call(sel))
	_show(d)


func abrir_campo_elevacao(caminho: String, campos: Array, cb: Callable) -> void:
	var d := _dlg("Campo de elevação", Vector2i(480, 190))
	var v := _vbox()
	d.add_child(v)
	v.add_child(_lbl("Arquivo: %s" % caminho.get_file()))
	v.add_child(_lbl("Selecione o atributo que contém a cota. Se a geometria tiver Z, essa coordenada será usada automaticamente."))
	var opt := OptionButton.new()
	for campo in campos: opt.add_item(str(campo))
	if opt.item_count > 0: opt.select(0)
	v.add_child(opt)
	d.confirmed.connect(func (): cb.call(str(opt.get_item_text(opt.selected))))
	d.get_ok_button().text = "Continuar"
	_show(d)


# ------------------------------------------------------------------ banco de dados (manual cap. 6)

func abrir_banco() -> void:
	var copia: Dictionary = main.db.duplicate(true)
	var d := _dlg("Banco: %s" % main.db_path_exibicao(), Vector2i(900, 520), "OK")
	var v := _vbox()
	d.add_child(v)
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(880, 430)
	v.add_child(tabs)
	var tabelas := {}
	for k in Db.ORDEM:
		var spec: Dictionary = Db.SPECS[k]
		var pv := _vbox(6)
		pv.name = str(spec["titulo"])
		tabs.add_child(pv)
		var barra := _hbox(6)
		pv.add_child(barra)
		var gt := GridTable.new()
		gt.size_flags_vertical = Control.SIZE_EXPAND_FILL
		gt.setup(spec["cols"])
		gt.choices_fn = func(chave):
			if chave == "material":
				return Db.nomes(copia, "materiais")
			if chave == "uso":
				return Db.USOS
			return []
		var tabela: String = k
		var recarregar := func():
			var rows: Array = []
			for i in copia[tabela].size():
				var r: Dictionary = copia[tabela][i].duplicate()
				r["_meta"] = i
				rows.append(r)
			gt.set_rows(rows)
		gt.cells_changed.connect(func(ch):
			for c in ch:
				var i := int(c[0])
				if c[1] == "padrao" and bool(c[2]):
					for m in copia["materiais"]:
						m["padrao"] = false
				copia[tabela][i][c[1]] = c[2]
			if tabela == "materiais":
				recarregar.call())
		var b_ins := Button.new()
		b_ins.text = "+ Insere registro"
		b_ins.pressed.connect(func():
			var novo := {}
			for c in spec["cols"]:
				var f: String = c["f"]
				novo[c["k"]] = false if f == "chk" else ("" if f == "s" else 0.0)
			if tabela == "tubos":
				novo["material"] = Db.material_padrao(copia)
			elif tabela == "acessorios":
				novo["uso"] = "Manual"
			elif novo.has("nome"):
				novo["nome"] = "Novo item"
			copia[tabela].append(novo)
			recarregar.call())
		var b_del := Button.new()
		b_del.text = "− Elimina registro"
		b_del.pressed.connect(func():
			var sel: Array = []
			var it := gt.get_next_selected(null)
			while it != null:
				sel.append(int(it.get_metadata(0)))
				it = gt.get_next_selected(it)
			sel.sort()
			sel.reverse()
			var apagados := {}
			for i in sel:
				if not apagados.has(i):
					apagados[i] = true
					var removido: Dictionary = copia[tabela][i]
					copia[tabela].remove_at(i)
					if tabela == "materiais":
						# apagar um material apaga também os seus tubos
						var restantes: Array = []
						for tb in copia["tubos"]:
							if str(tb["material"]) != str(removido["nome"]):
								restantes.append(tb)
						copia["tubos"] = restantes
			recarregar.call())
		barra.add_child(b_ins)
		barra.add_child(b_del)
		var dica := _lbl("Clique numa célula selecionada para editar • botão direito nas colunas de lista • Ctrl+C / Ctrl+V")
		dica.add_theme_font_size_override("font_size", 12)
		dica.add_theme_color_override("font_color", main.pal["muted"])
		barra.add_child(dica)
		pv.add_child(gt)
		tabelas[k] = recarregar
		recarregar.call()
	tabs.tab_changed.connect(func(_i):
		for k in tabelas.keys():
			tabelas[k].call())
	var rod := _hbox()
	v.add_child(rod)
	var nota := _lbl("Preços unitários iguais a zero estão pendentes de pesquisa e cadastro; preencha antes de usar o orçamento.")
	nota.add_theme_font_size_override("font_size", 12)
	nota.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rod.add_child(nota)
	d.add_button("Imprimir", false, "imprimir")
	d.add_button("Salvar cópia…", false, "salvar")
	d.custom_action.connect(func(a):
		if a == "imprimir":
			texto_longo("Listagem do banco de dados", Db.listagem(copia), "banco-de-dados.txt")
		elif a == "salvar":
			main.pedir_arquivo("salvar", ["*.json ; Banco de itens de custo"], "cesgcust.json", func(path):
				if Db.salvar(path, copia):
					main.set_status("Cópia do banco salva em " + path)))
	d.confirmed.connect(func(): main.aplicar_banco(copia))
	_show(d)


# ------------------------------------------------------------------ perfil (manual 5.1.3)

func abrir_perfil(rows: Array, titulo: String) -> void:
	var w := Window.new()
	w.title = "Perfil"
	w.size = Vector2i(1060, 620)
	w.min_size = Vector2i(600, 400)
	w.wrap_controls = false
	w.transient = true
	w.close_requested.connect(w.queue_free)
	main.add_child(w)
	var bg := PanelContainer.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	w.add_child(bg)
	var v := _vbox(0)
	bg.add_child(v)
	var mb := MenuBar.new()
	mb.flat = true
	v.add_child(mb)
	var pv := ProfileView.new()
	pv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pv.set_data(rows, titulo)
	v.add_child(pv)
	var ajuda := _lbl("Clique no perfil para localizar o trecho na planta. Passe o mouse para consultar cotas e contribuições.")
	if rows.any(func (r): return not r.get("cruzamentos", []).is_empty()):
		ajuda.text = "Interferências em laranja • Losango na cota cadastrada ou interpolada • Triângulo sem cota. Clique no trecho para localizar."
	ajuda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(ajuda)
	var origem: Dictionary = main.results
	pv.localizar.connect(func (tid: int):
		if main.resultados_atuais and is_same(origem, main.results):
			main._mostrar("tracado")
			main.plan.localizar_trechos([tid])
			w.queue_free()
		else:
			ajuda.text = "A rede mudou. Reabra o perfil atualizado.")
	var sai := PopupMenu.new()
	sai.name = "Saídas"
	sai.add_item("Salvar imagem (PNG)…", 0)
	sai.add_item("Listagem", 1)
	sai.add_item("Exporta .TXT…", 2)
	sai.add_item("Exporta .DXF…", 3)
	sai.add_separator()
	sai.add_item("Fecha", 4, KEY_MASK_CTRL | KEY_F4)
	sai.id_pressed.connect(_perfil_menu.bind(w, pv, rows, titulo))
	mb.add_child(sai)
	var gr := PopupMenu.new()
	gr.name = "Grid"
	for i in 4:
		gr.add_radio_check_item(["Nenhum", "Horizontal", "Vertical", "Ambos"][i], i)
	gr.set_item_checked(0, true)
	gr.id_pressed.connect(func(id):
		pv.grid_modo = id
		for i in 4:
			gr.set_item_checked(i, i == id)
		pv.queue_redraw())
	mb.add_child(gr)
	var es := PopupMenu.new()
	es.name = "Escala"
	es.add_item("Definição da escala…", 0)
	es.id_pressed.connect(func(_id): abrir_escala_perfil(pv))
	mb.add_child(es)
	w.popup_centered()


func _perfil_menu(id: int, w: Window, pv, rows: Array, titulo: String) -> void:
	if id == 0:
		if not main._avisar_bloqueio("perfil"):
			main.pedir_arquivo("salvar", ["*.png ; Imagem PNG"], "perfil.png", func(path): main.exportar_perfil_png(rows, titulo, path, pv.grid_modo, pv.escala))
	elif id == 1:
		texto_longo("Listagem do perfil", pv.listagem(), "perfil.txt")
	elif id == 2:
		main.pedir_arquivo("salvar", ["*.txt ; Texto"], "perfil.txt", func(path): main.gravar_texto(path, pv.listagem()))
	elif id == 3:
		if not main._avisar_bloqueio("perfil"):
			main.pedir_arquivo("salvar", ["*.dxf ; DXF"], "perfil.dxf", func(path): main.exportar_perfil(rows, titulo, path))
	elif id == 4:
		w.queue_free()


func abrir_escala_perfil(pv) -> void:
	var lim: Dictionary = pv.limites_auto()
	var e: Dictionary = pv.escala
	var d := _dlg("Escala em perfil", Vector2i(560, 150))
	var g := _grid(5)
	d.add_child(g)
	for t in ["", "Mínimo:", "Máximo:", "Passo da Escala:", "Ajuste Automático:"]:
		g.add_child(_lbl(t))
	var campos := {}
	for eixo in ["x", "y"]:
		g.add_child(_lbl("Escala %s:" % eixo.to_upper()))
		var auto := bool(e["auto_" + eixo])
		for k in ["min", "max", "passo"]:
			var val: float = float(lim[eixo + k]) if auto else float(e[eixo + k])
			var le := _num(val, 2, 100)
			g.add_child(le)
			campos[eixo + k] = le
		var ca := _chk("", auto)
		g.add_child(ca)
		campos["auto_" + eixo] = ca
	d.confirmed.connect(func():
		for eixo in ["x", "y"]:
			e["auto_" + eixo] = campos["auto_" + eixo].button_pressed
			for k in ["min", "max", "passo"]:
				e[eixo + k] = _n(campos[eixo + k])
		pv.queue_redraw())
	_show(d)


# ------------------------------------------------------------------ registro de erros

func abrir_registro() -> void:
	var r = main.registro
	r.verificar_godot_log()
	var d := _dlg("Registro de erros", Vector2i(1060, 620), "Fecha", false)
	var v := _vbox()
	d.add_child(v)
	var info := Label.new()
	info.add_theme_font_size_override("font_size", 12)
	info.add_theme_color_override("font_color", main.pal["muted"])
	v.add_child(info)
	var filtro := _chk("Mostrar também avisos (falhas ao abrir/gravar arquivos, cálculo não concluído…)", true)
	v.add_child(filtro)
	var hs := HSplitContainer.new()
	hs.custom_minimum_size = Vector2(1040, 440)
	hs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(hs)
	var lista := ItemList.new()
	lista.custom_minimum_size = Vector2(400, 0)
	hs.add_child(lista)
	var det := TextEdit.new()
	det.editable = false
	det.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	det.add_theme_font_override("font", main.fonte_mono())
	det.add_theme_font_size_override("font_size", 12)
	det.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	hs.add_child(det)
	var entradas: Array = []
	var preencher := func():
		lista.clear()
		entradas.clear()
		var hist: Array = r.historico()
		hist.reverse()
		for e in hist:
			var nivel := str(e["nivel"])
			if nivel == "AVISO" and not filtro.button_pressed:
				continue
			var texto := str(e["texto"])
			for m in r.erros:
				if str(m["quando"]) == str(e["quando"]) and str(m["msg"]) == str(e["msg"]):
					texto = r.formatar(m)
			entradas.append(texto)
			var idx := lista.add_item("%s  %s  %s" % [str(e["quando"]), nivel, str(e["msg"]).left(90)])
			lista.set_item_custom_fg_color(idx, Color(0.8, 0.1, 0.1) if nivel in ["ERRO", "FALHA"] else Color(0.75, 0.4, 0.0))
			lista.set_item_tooltip(idx, str(e["msg"]))
		var kb: float = r.uso_em_disco() / 1024.0
		info.text = "Pasta: %s   •   ocupando %s KB (limite %d MB)   •   %d erro(s) nesta sessão" % [
			r.pasta_global(), main.fmt(kb, 0), r.LIMITE_PASTA / (1024 * 1024), r.total_erros()]
		if entradas.is_empty():
			det.text = "Nenhum erro registrado.\n\nQuando algo der errado, cada ocorrência aparece aqui com:\n  • a mensagem e o local no código (arquivo:linha);\n  • o rastreio das chamadas, quando disponível;\n  • as últimas ações feitas antes do erro;\n  • o projeto que estava aberto.\n\nErros iguais são agrupados e contados, para o registro não crescer."
		else:
			lista.select(0)
			det.text = entradas[0]
	lista.item_selected.connect(func(i): det.text = entradas[i])
	filtro.toggled.connect(func(_b): preencher.call())
	preencher.call()
	d.add_button("Limpar registros", false, "limpar")
	d.add_button("Registro completo", false, "completo")
	d.add_button("Abrir pasta", false, "pasta")
	d.add_button("Salvar relatório…", false, "salvar")
	d.add_button("Copiar", false, "copiar")
	d.custom_action.connect(func(acao):
		if acao == "copiar":
			DisplayServer.clipboard_set(det.text)
			main.set_status("Detalhe do erro copiado.")
		elif acao == "pasta":
			OS.shell_open(r.pasta_global())
		elif acao == "completo":
			texto_longo("Registro completo (dimesgoto.log)", r.texto_completo(), "dimesgoto-registro.txt")
		elif acao == "salvar":
			var rel := "RELATÓRIO DE ERROS — %s %s\nGodot %s • %s %s\nProjeto: %s\n\n" % [main.APP_NAME, main.VERSAO,
				Engine.get_version_info().get("string", "?"), OS.get_name(), OS.get_version(), main.current_path]
			rel += "\n\n".join(PackedStringArray(entradas)) if not entradas.is_empty() else "Nenhum erro registrado."
			main.pedir_arquivo("salvar", ["*.txt ; Texto"], "relatorio-de-erros.txt", func(path): main.gravar_texto(path, rel))
		elif acao == "limpar":
			var c := ConfirmationDialog.new()
			c.title = "Limpar registros"
			c.dialog_text = "Apagar todos os registros de erros e de sessões anteriores?"
			c.ok_button_text = "Apagar"
			c.cancel_button_text = "Cancelar"
			c.confirmed.connect(func():
				r.limpar_tudo()
				preencher.call())
			c.visibility_changed.connect(func():
				if not c.visible:
					c.queue_free())

			d.add_child(c)
			c.popup_centered())
	_show(d)


# ------------------------------------------------------------------ ajuda

const AJUDA := """[b]OpenEsg - comandos do traçado[/b]

[table=4]
[cell][b]Comando[/b][/cell][cell][b]Na área vazia[/b][/cell][cell][b]Sobre o nó[/b][/cell][cell][b]Sobre o trecho (caixa da seta)[/b][/cell]
[cell]Botão 1[/cell][cell]Cria nós intermediários (durante o traçado); arrastar: caixa de seleção[/cell][cell]Clique: seleciona; arrastar: move o nó[/cell][cell]Seleciona o trecho[/cell]
[cell]Botão 2[/cell][cell]Inicia o traçado / finaliza o traçado[/cell][cell]Propriedades do nó[/cell][cell]Propriedades do trecho[/cell]
[cell]Shift + botão 1[/cell][cell]—[/cell][cell]Continua o traçado a partir deste nó (só do último nó de um coletor)[/cell][cell]Marca o coletor inteiro[/cell]
[cell]Ctrl + botão 1[/cell][cell]Arrastar: soma uma caixa à seleção[/cell][cell]Soma / tira o nó da seleção[/cell][cell]Soma / tira o trecho da seleção[/cell]
[cell]Ctrl + botão 2[/cell][cell]—[/cell][cell]Mostra o nome do coletor[/cell][cell]—[/cell]
[/table]

• O traçado de cada coletor é feito sempre de [b]montante para jusante[/b]. Para criar um afluente, termine o traçado clicando (botão 1) sobre um nó existente.
• Ao ligar um trecho num TL, o programa pergunta qual dispositivo ele passa a ser: TIL de passagem, poço de inspeção (PI) ou poço de visita (PV). Cancelar desiste da ligação. Um nó que passa a receber 2 ou 3 trechos vira PV automaticamente.
• Logo depois de traçar, a extensão do trecho aparece em vermelho junto a ele. Depois de dimensionar, o rótulo mostra também o diâmetro e a declividade.
• Regras da rede: o afluente só pode ser ligado a um PV que já tenha saída (trecho de jusante), e cada PV recebe no máximo 3 trechos. Ligações fora dessas regras são recusadas com um aviso.
• Caixa de seleção: arraste o botão 1 numa área vazia; entra tudo o que estiver inteiramente dentro da caixa (nós e trechos com os dois nós dentro). Ctrl soma à seleção. Esc desfaz a seleção.
• Del apaga a seleção, sempre com confirmação. Apagar um ponto intermediário une os dois trechos; nós que ficam sem trechos saem junto, sem deixar resíduos. Não é possível apagar o trecho de jusante de um PV que recebe dois ou mais trechos, nem um PV com duas ou mais chegadas, porque esses trechos ficariam sem saída.
• Roda do mouse: zoom no cursor. Botão do meio: desloca a vista. Esc: cancela o comando. Para inserir um nó no meio de um trecho, use Trechos › Divide trecho.
• OSNAP (F10, botão na barra inferior): magnetismo. Perto de um PV, ponto cotado, vértice de rua, curva de nível ou rua, o cursor gruda no elemento, que aparece marcado em verde com o nome. Um PV colocado sobre um ponto cotado recebe a cota dele; sobre uma curva, a cota da curva, sem interpolação.
• ORTO (F9): o trecho em traçado e o nó arrastado ficam só na horizontal ou na vertical. O osnap tem prioridade sobre o orto.
• Durante o traçado, o círculo azul em volta do cursor é o raio de busca da interpolação (Cálculos > Interpolador CT). As retas cinzas e a reta magenta mostram as curvas usadas, e o texto mostra a cota que o próximo PV vai receber.
• Ao dimensionar, trechos isolados (sem deságue na rede principal), trechos com terreno sem caimento e TLs no meio da rede (projetos antigos) são listados na Planilha de Observações; o cálculo continua sem abrir uma janela de alerta.
• A planta com resultados só sai com o resultado aprovado e atualizado. Sem isso, a exportação da planta gera só o traçado, sem resultados hidráulicos, e avisa o motivo.
• Arquivos › Importa rede de DXF… lê linhas e polilinhas dos layers escolhidos como coletores (desenhados de montante para jusante). Arquivos › Cadastro e SIG › Exporta rede (GeoPackage)… gera um .gpkg com as camadas de PVs e trechos.
• Cotas do terreno: adicione curvas de nível, pontos cotados ou MDE GeoTIFF pelo menu Camada. O modo do traçado (C+C, PRX, INT ou MDE na barra inferior) calcula a cota de cada PV criado. Para curvas sem elevação em Z, escolha o atributo de cota; pontos cotados precisam ser geometria Point com Z ou atributo numérico de elevação. PVs sem cota confirmada ficam com um X vermelho.

• Arquivos > Salva como permite guardar o projeto completo em OpenEsg (.oesg, padrão), GeoPackage (.gpkg) ou ESG (.esg). Abra qualquer um desses formatos pelo comando Lê para continuar a edição; o arquivo inclui rede, topografia, parâmetros, cadastros e resultados. As camadas pvs e trechos ficam disponíveis para consulta no QGIS. Alterações externas nessas camadas não são sincronizadas com o projeto interno.

• No dimensionamento, marque Renumerar nós, coletores e trechos ao dimensionar para adotar o padrão 1-1, 1-2 etc. no coletor mais extenso. Seus afluentes diretos são os coletores 2, 3 etc., na ordem das ligações de montante para jusante; depois vêm os afluentes desses coletores. O traçado inicial usa nomes provisórios T1, T2 etc.

[b]Teclas de atalho[/b]
Ctrl+N novo • F2 salva • Ctrl+T traçado • Ctrl+E planilhas • Ctrl+D dimensionamento • F5 localizar • F3 localizar próxima
Ctrl+Z desfazer • Ctrl+Y ou Ctrl+Shift+Z refazer
Ctrl+I / Ctrl+O zoom • Ctrl+0 sem zoom • Ctrl+U último zoom • Ctrl+J janela • Ctrl+P pan • Ctrl+A ajuste máximo • Ctrl+R redesenha
Ctrl+L traçado da rede • Ctrl+X Exibição • Ctrl+S Interpolador CT • F6 / F7 / F8 modos de cota • F9 orto • F10 osnap

[b]Atualizações[/b]
Ao abrir, o programa procura versão nova no GitHub. Se houver, ele mostra as novidades e pergunta antes de instalar: baixa, confere a assinatura e troca o executável, e a versão nova vale a partir da próxima abertura. Ajuda › Verificar atualizações… procura na hora; Ajuda › Verificar atualizações ao abrir liga ou desliga a procura automática.

[b]Registro de erros[/b]
Ajuda › Registro de erros… (ou o aviso vermelho na barra de status) mostra cada erro com o local no código, o rastreio e as últimas ações feitas antes dele. Os arquivos ficam na pasta de dados do usuário (Windows: %APPDATA%\\OpenEsg\\logs; Linux: ~/.local/share/OpenEsg/logs) e ocupam no máximo cerca de 10 MB: o registro é rotacionado, erros repetidos são contados em vez de gravados de novo e os arquivos mais antigos são apagados automaticamente.

[b]Planilhas[/b]
Colunas brancas são editáveis; amarelas, só leitura. Clique numa célula já selecionada para editar. Botão 2 nas colunas de lista (tipo do nó, material, superfície, escoramento, situação, critério) abre as opções do banco de dados e aplica a todas as células selecionadas da coluna. Ctrl+C / Ctrl+V copiam e colam blocos de células (também com Excel/LibreOffice). As primeiras colunas (coletor, trecho, PV e extensão) ficam fixas ao rolar para a direita. A barra acima das planilhas exporta a aba atual em CSV, XLSX, HTML ou PDF, ou todas as planilhas numa pasta de trabalho XLSX.
"""

const COMO_USAR := """[b]Meu primeiro projeto (resumo do capítulo 7 do manual)[/b]

1. [b]Arquivos › Novo[/b] e defina a [b]Área de trabalho[/b] (comprimentos N e E, origem e grid).
2. [b]Arquivos › Lê DXF de topografia[/b]: escolha só os layers das curvas de nível. Depois [b]Lê DXF de ruas[/b] (layer das quadras). Também é possível usar [b]Novo com imagem[/b] ou um traçado esquemático.
3. [b]Traçado[/b] (Ctrl+T): botão 2 inicia um coletor na ponta seca; botão 1 em cada PV; botão 2 finaliza. Siga o caimento do terreno e coloque PVs nos cruzamentos.
4. Botão 2 sobre um nó ou trecho mostra e edita os dados (tipo do nó, vazões pontuais, material, pavimento, escoramento, recobrimento…).
5. [b]Planilhas[/b] (Ctrl+E): confira e edite tudo em forma de tabela (Plan. Trechos, Nós, Dimens., Quant.).
6. [b]Dimensionamento[/b] (Ctrl+D): informe população, consumo, coeficientes e critérios; clique [b]Inicia[/b]. Luz verde = sem problemas; amarela = veja as observações.
7. [b]Observações[/b] (botão OBS): corrija o que for possível e dimensione de novo.
8. Marque um coletor (Shift + botão 1 na seta) e use [b]Perfil[/b]. Exporte planta e perfil em DXF.
9. [b]Planilhas › Resultados / Orçamento[/b]: hidráulica completa, quantitativos e custos (preços do Banco de dados).

Para começar rapidamente: [b]Acionar › Carregar rede de exemplo[/b].
"""


func abrir_ajuda(qual: String) -> void:
	var d := _dlg("Ajuda" if qual != "como" else "Como usar?", Vector2i(860, 560), "Fecha", false)
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.custom_minimum_size = Vector2(840, 500)
	rt.text = AJUDA if qual != "como" else COMO_USAR
	d.add_child(rt)
	_show(d)



func converter_tl(nome: String, aplicar: Callable) -> void:
	var d := _dlg("Converter terminal de limpeza", Vector2i(500, 180), "Converter e conectar")
	var v := _vbox()
	d.add_child(v)
	v.add_child(_lbl("O TL %s passará a receber um trecho de montante.\nEscolha o dispositivo para esta ligação:" % nome))
	var op := _opt(["TIL de passagem", "Poço de inspeção (PI)", "Poço de visita (PV)"], "TIL de passagem", 340)
	v.add_child(op)
	v.add_child(_lbl("TIL de passagem: custo a cadastrar no banco de dados."))
	d.confirmed.connect(func ():
		aplicar.call(["TP", "PI", "PV"][op.selected]))
	_show(d)






func _par(nome: String, a: float, b: float) -> String:
	return "%-29s %11s %11s\n" % [nome, main.fmt(a, 3), main.fmt(b, 3)]


func _balanco_no(n: Dictionary) -> String:
	var s := "%-29s %11s %11s\n" % ["BALANÇO (L/s)", "Início", "Fim"]
	var qi := float(n.qp_i)
	var qf := float(n.qp_f)
	var saida := ""
	for r in main.results.rows.values():
		if int(r.nf) == int(n.id):
			s += _par("Entrada " + str(r.nome), r.qj_i, r.qj_f)
			qi += float(r.qj_i)
			qf += float(r.qj_f)
		if int(r.ni) == int(n.id):
			saida = str(r.nome)
	s += _par("Contribuição pontual", n.qp_i, n.qp_f)
	s += _par("Total no nó", qi, qf)
	return s + ("Fim da rede" if saida.is_empty() else "Saída para " + saida) + "  •  Sem piso hidráulico\n\n"


func _criterios(t: Dictionary, r: Dictionary) -> String:
	var p: Dictionary = main.proj.params
	var perfil: String = ["Otimista", "Pessimista", "Banco de dados", "NBR 9649", "NBR 14486"][int(p.get("ajuste_rug", 0))]
	var metodo := "Manning" if int(p.metodo) == 0 else "Universal"
	if Calc.eh_interceptor(t):
		perfil = "Interceptor • NBR 12207"
		metodo = "Manning"
	var s := "%s  •  %s\n" % [perfil, metodo]
	s += "%-29s %11s %11s\n" % ["VAZÕES (L/s)", "Início", "Fim"]
	s += _par("Real a jusante", r.qj_i, r.qj_f) + _par("Dimensionamento", r.qd_i, r.qd_f)
	s += "Declividades (m/m)\nTerreno %s   Mínima %s   Adotada %s\n" % [main.fmt((r.ct_m - r.ct_j) / r.L, 6), main.fmt(r.imin, 6), main.fmt(r.i, 6)]
	if not r.has("causa"):
		return s + "Recalcule para obter os critérios detalhados.\n\n"
	s += "Motivo: %s\n" % r.causa
	if r.ajuste_montante > 0.0005:
		s += "Compensação de montante: %s m\n" % main.fmt(r.ajuste_montante, 3)
	if r.ajuste_terreno > 0.0005:
		s += "Aprofundamento por cotas intermediárias: %s m\n" % main.fmt(r.ajuste_terreno, 3)
	s += "Variação de profundidade (jusante − montante): %s m\n" % main.fmt(r.pc_j - r.pc_m, 3)
	s += "\nVERIFICAÇÕES                 Calculado     Limite\n"
	for item in [["Arraste (Pa)", r.sigma, r.tensao_min_aplicada, "≥", r.sigma >= r.tensao_min_aplicada],
			["Y/D final", r.yd_f, r.lim, "≤", r.yd_f <= r.lim + 1e-9],
			["Velocidade (m/s)", r.v_f, p.v_max, "≤", r.v_f <= p.v_max + 1e-6],
			["Recobrimento (m)", minf(r.rec_m, r.rec_j), r.rec_exigido, "≥", minf(r.rec_m, r.rec_j) >= r.rec_exigido - 0.005],
			["Profundidade (m)", maxf(r.pc_m, r.pc_j), r.prof_limite, "≤", maxf(r.pc_m, r.pc_j) <= r.prof_limite + 1e-6],
			["I de verificação", r.i, r.imin_verificacao, "≥", r.i >= r.imin_verificacao - 1e-9]]:
		var casas := 6 if item[0] == "I de verificação" else 4
		s += "%-7s %-18s %10s %s %10s\n" % ["Atende" if item[4] else "Falha", item[0], main.fmt(item[1], casas), item[3], main.fmt(item[2], casas)]
	return s + "\n"


func abrir_lote() -> void:
	var ids: Array = main.plan.marked.keys()
	if ids.is_empty():
		mensagem("Propriedades em lote", "Selecione trechos com Ctrl + clique ou um coletor com Shift + clique.")
		return
	var d := _dlg("Propriedades em lote • %d trecho%s" % [ids.size(), "" if ids.size() == 1 else "s"], Vector2i(535, 380), "Revisar")
	d.dialog_hide_on_ok = false
	var caixa := _vbox()
	d.add_child(caixa)
	caixa.add_child(_lbl("Somente as propriedades marcadas serão aplicadas."))
	var g := _grid()
	caixa.add_child(g)
	var campos := {}
	var base: Dictionary = Net.trecho_map(main.proj)[ids[0]]
	for spec in [["material", "Material", "materiais"], ["superficie", "Pavimento", "pavimentos"],
			["escoramento", "Escoramento", "escoramentos"], ["situacao", "Situação", "situacoes"],
			["crit", "Interpolação", "crit"], ["aterro", "Aterro compactado", "aterro"],
			["recob", "Recobrimento mínimo (m)", ""], ["pmax", "Profundidade máxima (m)", ""]]:
		var chave: String = spec[0]
		var marca := _chk(spec[1], false)
		var campo: Control
		if spec[2] == "":
			campo = _num(base[chave], 3)
		elif chave == "aterro":
			campo = _opt(["Não", "Sim"], "Sim" if base.aterro else "Não")
		else:
			var opcoes: Array = Calc.CRITERIOS if chave == "crit" else Db.nomes(main.db, spec[2])
			campo = _opt(opcoes, str(base.get(chave, "")))
		if chave == "escoramento" and main.proj.params.escoramento_auto:
			marca.disabled = true
			marca.tooltip_text = "O dimensionamento está com escoramento automático."
		g.add_child(marca)
		g.add_child(campo)
		campos[chave] = [marca, campo]
	caixa.add_child(_lbl("Nos campos em metros, zero usa o valor geral do projeto."))
	var erro := _lbl("")
	caixa.add_child(erro)
	d.confirmed.connect(func ():
		var valores := {}
		for chave in campos:
			var par: Array = campos[chave]
			if not par[0].button_pressed:
				continue
			if par[1] is LineEdit:
				var texto := str(par[1].text).strip_edges().replace(",", ".")
				if not texto.is_valid_float() or not is_finite(float(texto)) or float(texto) < 0:
					erro.text = "Informe valores numéricos não negativos."
					return
				valores[chave] = float(texto)
			elif chave == "aterro":
				valores[chave] = par[1].selected == 1
			else:
				valores[chave] = _opt_txt(par[1])
		if valores.is_empty():
			erro.text = "Marque pelo menos uma propriedade."
			return
		d.hide()
		prever_edicao.call_deferred("lote", valores))
	_show(d)


func prever_edicao(acao: String, campos := {}) -> void:
	var proposta := preload("res://editar_rede.gd").preparar(main.proj, acao, main.plan.marked.keys(), main.plan.sel_nos.keys(), campos)
	if proposta.has("erro"):
		mensagem("Editar seleção", proposta.erro)
		return
	var d := _dlg("Revisar edição", Vector2i(485, 175), "Aplicar")
	var texto: String = proposta.mensagem
	for chave in campos:
		var valor := str(campos[chave])
		if chave == "aterro":
			valor = "Sim" if campos[chave] else "Não"
		texto += "\n%s: %s" % [{"crit": "Interpolação", "pmax": "Profundidade máxima (m)", "recob": "Recobrimento mínimo (m)", "situacao": "Situação", "superficie": "Pavimento"}.get(chave, str(chave).capitalize()), valor]
	var l := _lbl(texto)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 450
	d.add_child(l)
	d.confirmed.connect(func (): main.aplicar_edicao_rede(proposta.dados, acao))
	_show(d)


func resumo_executivo() -> void:
	if not main.resultados_validos or not main.resultados_atuais:
		mensagem("Resumo executivo", "Dimensione a rede com Ctrl+D para atualizar o resumo.")
		return
	var res: Dictionary = main.results
	var orc: Dictionary = res.get("orc", {})
	var total := 0.0
	var soma := 0.0
	var maxima := 0.0
	var coletores := {}
	var dispositivos := {}
	var grupos := {"Diâmetro": {}, "Material": {}, "Profundidade máxima do trecho": {}}
	var situacoes := {}
	var mapa := preload("res://mapa_tematico.gd").montar("status", main.proj.trechos, res, true)
	for r in res.rows.values():
		total += float(r.L)
		soma += float(r.L) * (float(r.pc_m) + float(r.pc_j)) / 2.0
		var prof := maxf(r.pc_m, r.pc_j)
		maxima = maxf(maxima, prof)
		coletores[r.coletor] = true
		var faixa := "1 · Até 2 m" if prof <= 2 else ("2 · > 2 a 4 m" if prof <= 4 else ("3 · > 4 a 6 m" if prof <= 6 else "4 · > 6 m"))
		var valores := [float(r.d), str(r.material), faixa]
		for i in grupos.size():
			var grupo: Dictionary = grupos[grupos.keys()[i]]
			grupo[valores[i]] = float(grupo.get(valores[i], 0)) + float(r.L)
		var situacao: String = mapa.dicas.get(int(r.id), "Sem dados")
		situacoes[situacao] = int(situacoes.get(situacao, 0)) + 1
	for n in res.nodes.values():
		dispositivos[n.tipo] = int(dispositivos.get(n.tipo, 0)) + 1
	var d := _dlg("Resumo executivo", Vector2i(700, 550), "Fechar", false)
	var scroll := ScrollContainer.new()
	d.add_child(scroll)
	var v := _vbox(10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	var nome := str(main.proj.info.get("projeto", "")).strip_edges()
	var cab := _lbl((nome if nome != "" else "Rede") + ("  •  Aprovada" if res.aprovado else "  •  Preliminar — restrições impeditivas"))
	cab.add_theme_font_size_override("font_size", 17)
	cab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(cab)
	v.add_child(_lbl("%s m   •   %d %s   •   %d %s   •   %d nós" % [main.fmt(total, 2), coletores.size(), "coletor" if coletores.size() == 1 else "coletores", res.rows.size(), "trecho" if res.rows.size() == 1 else "trechos", res.nodes.size()]))
	if total > 0:
		v.add_child(_lbl("Profundidade média ponderada pela extensão %s m   •   Máxima %s m" % [main.fmt(soma / total, 2), main.fmt(maxima, 2)]))
	if orc.has("total") and total > 0:
		v.add_child(_lbl("Orçamento%s   R$ %s   •   R$ %s/m" % ["" if res.aprovado else " preliminar", main.fmt(orc.total, 2), main.fmt(orc.total / total, 2)]))
		if orc.has("escavacao"):
			v.add_child(_lbl("Escavação %s m³   •   Reaterro %s m³" % [main.fmt(orc.escavacao, 2), main.fmt(orc.reaterro, 2)]))
		for linha in orc.get("linhas", []):
			if linha.get("tipo") == "item" and linha.has("total") and float(linha.get("q", 0)) > 0 and float(linha.total) == 0:
				v.add_child(_lbl("Há itens sem custo. Confira os preços no orçamento detalhado."))
				break
	for grupo in [dispositivos, situacoes]:
		var partes := []
		for chave in grupo:
			partes.append("%s: %d" % [chave, grupo[chave]])
		var linha := _lbl("   •   ".join(partes))
		linha.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(linha)
	for titulo in grupos:
		v.add_child(HSeparator.new())
		v.add_child(_lbl(titulo + "  •  Participação na extensão"))
		var g := _grid(3)
		v.add_child(g)
		var chaves: Array = grupos[titulo].keys()
		chaves.sort()
		for chave in chaves:
			var ext := float(grupos[titulo][chave])
			g.add_child(_lbl(("DN %s mm" % str(float(chave)).trim_suffix(".0").replace(".", ",")) if titulo == "Diâmetro" else str(chave)))
			var barra := ProgressBar.new()
			barra.add_theme_color_override("font_color", Color("172d44"))
			var fundo_barra := StyleBoxFlat.new()
			fundo_barra.bg_color = Color("eef2f6")
			barra.add_theme_stylebox_override("background", fundo_barra)
			var preenchimento := StyleBoxFlat.new()
			preenchimento.bg_color = Color("85c7ed")
			barra.add_theme_stylebox_override("fill", preenchimento)
			barra.custom_minimum_size = Vector2(200, 18)
			barra.value = 100.0 * ext / total if total > 0 else 0.0
			g.add_child(barra)
			g.add_child(_lbl(main.fmt(ext, 2) + " m"))
	_show(d)
func comparar_padroes() -> void:
	const Comparador = preload("res://comparador.gd")
	var d := _dlg("Comparar padrões gráficos", Vector2i(760, 510), "Fechar", false)
	d.unresizable = false
	var painel := Comparador.new()
	d.add_child(painel)
	painel.iniciar(main)
	d.popup_centered_clamped(Vector2i(1220, 738), 0.94)
