extends SceneTree
## Fase 10 — integração da versão 1.1 do engenheiro (OpenEsg) com a 0.3.0-alpha.1 (tests/PHASE-10.md).
##   T10-01 identidade e abertura em branco       T10-02 migração dos dados do DimEsgoto
##   T10-03 formatos ao abrir (+ --abrir no runner) T10-04 perfis NBR 9649/14486 e interceptor NBR 12207
##   T10-05 degraus: PD, ID, IQ e tipo-base        T10-06 regras do TIL de passagem
##   T10-07 banco: SINAPI e migração               T10-08 exportação da planta pela janela (3 padrões)
##   T10-09 menus da 1.1 + Ajuda da 0.3.0          T10-10 módulos novos (verificação, mapa temático, edição…)
##   T10-11 atualização automática preservada
## (T10-12, regressão das fases 0–9, é calculado pelo runner.)

const Lib = preload("lib.gd")
const Net = preload("res://net.gd")
const Db = preload("res://db.gd")
const Calc = preload("res://calc.gd")
const Dxf = preload("res://dxf.gd")
const Atu = preload("res://atualizador.gd")
const Verificar = preload("res://verificar_rede.gd")
const Mapa = preload("res://mapa_tematico.gd")
const Editar = preload("res://editar_rede.gd")
const Vetor = preload("res://vetor.gd")
const Sqlite = preload("res://sqlite_leitor.gd")

var T
var m


func _initialize() -> void:
	T = Lib.new()
	m = await T.novo_main(self, false)
	print("META|" + JSON.stringify(T.meta(m)))
	_t1001()
	_t1002()
	_t1003()
	T.usar_banco_teste(m)
	_t1004()
	_t1005()
	_t1006()
	_t1007()
	m.db = Db.carregar("")
	_t1008()
	_t1009()
	_t1010()
	_t1011()
	quit(T.fim())


func _abrir(fixture: String) -> void:
	for ch in m.get_children():
		if ch is AcceptDialog and ch.visible:
			ch.hide()
	T.carregar(m, fixture)
	m.opts["grava_res"] = false


func _ceil4(v: float) -> float:
	return ceil(v * 10000.0 - 1e-6) / 10000.0


func _gravar(path: String, txt: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(txt)
	f.close()


# ------------------------------------------------------------------ T10-01

func _t1001() -> void:
	var id := "T10-01"
	var v_proj := str(ProjectSettings.get_setting("application/config/version", ""))
	T.check(id, m.APP_NAME == "OpenEsg" and m.VERSAO == "1.2.0" and v_proj == m.VERSAO,
		"nome e versão: %s %s (project.godot %s)" % [m.APP_NAME, m.VERSAO, v_proj])
	T.check(id, OS.get_user_data_dir().simplify_path().get_file() == "OpenEsg",
		"dados do usuário na pasta OpenEsg (%s)" % OS.get_user_data_dir())
	T.check(id, m.proj["nodes"].is_empty() and m.proj["trechos"].is_empty() and not m.dirty and m.results.is_empty(),
		"abre com projeto em branco, sem alterações nem resultados")
	T.check(id, m.status_label.text.begins_with("Pronto. Projeto em branco"), "barra de status: \"%s\"" % m.status_label.text.left(90))
	T.check(id, get_root().title.begins_with("OpenEsg - "), "título da janela: \"%s\"" % get_root().title)


# ------------------------------------------------------------------ T10-02

func _t1002() -> void:
	var id := "T10-02"
	if OS.get_environment("XDG_DATA_HOME") == "" or OS.get_name() != "Linux":
		T.skip(id, "só roda com dados isolados (XDG_DATA_HOME do tests/run_tests.py, Linux)")
		return
	var destino := OS.get_user_data_dir().simplify_path()
	var marcador := destino.path_join(".migrado-de-DimEsgoto-para-OpenEsg")
	var origem := OS.get_data_dir().simplify_path().path_join("godot/app_userdata/DimEsgoto")
	DirAccess.make_dir_recursive_absolute(origem.path_join("logs"))
	DirAccess.remove_absolute(marcador)
	_gravar(origem.path_join("legado_teste.cfg"), "LEGADO")
	_gravar(origem.path_join("logs/antigo_teste.log"), "LOG ANTIGO")
	_gravar(origem.path_join("existente_teste.txt"), "VELHO")
	_gravar(destino.path_join("existente_teste.txt"), "NOVO")
	m._migrar_dados_usuario_legados()
	T.check(id, FileAccess.get_file_as_string(destino.path_join("legado_teste.cfg")) == "LEGADO"
		and FileAccess.get_file_as_string(destino.path_join("logs/antigo_teste.log")) == "LOG ANTIGO",
		"arquivos e registros do DimEsgoto copiados para a pasta OpenEsg")
	T.check(id, FileAccess.get_file_as_string(destino.path_join("existente_teste.txt")) == "NOVO",
		"arquivo que já existe na pasta nova não é substituído")
	T.check(id, FileAccess.file_exists(marcador), "marcador da migração gravado")
	DirAccess.remove_absolute(destino.path_join("legado_teste.cfg"))
	m._migrar_dados_usuario_legados()
	T.check(id, not FileAccess.file_exists(destino.path_join("legado_teste.cfg")), "com o marcador, a migração não roda de novo")
	T.check(id, FileAccess.get_file_as_string(origem.path_join("legado_teste.cfg")) == "LEGADO", "a pasta antiga fica intacta")
	for f in ["existente_teste.txt", "logs/antigo_teste.log"]:
		DirAccess.remove_absolute(destino.path_join(f))


# ------------------------------------------------------------------ T10-03

func _t1003() -> void:
	var id := "T10-03"
	m._do_action("abrir")
	var filtros := str(m.file_dialog.filters)
	m.file_dialog.hide()
	T.check(id, filtros.contains("*.oesg") and filtros.contains("*.gpkg") and filtros.contains("*.esg"),
		"Abrir aceita .oesg, .gpkg e .esg (%s)" % filtros.left(120))
	# projeto da versão 1.1 do engenheiro (exemplos/), aberto direto
	var ex := Lib.DIR.get_base_dir().path_join("exemplos/Rede coletora - Exemplo.oesg")
	var ok: bool = m._load_from(ex)
	T.check(id, ok and m.proj["trechos"].size() > 0 and m.current_path == ex,
		"exemplos/Rede coletora - Exemplo.oesg abre (%d nós, %d trechos)" % [m.proj["nodes"].size(), m.proj["trechos"].size()])
	var r: Dictionary = m.executar_calculo(false)
	T.check(id, bool(r["ok"]) and bool(r["aprovado"]), "e dimensiona com resultado aprovado (luz %s)" % r.get("luz", "?"))
	var dxf := Lib.DIR.get_base_dir().path_join("exemplos/OpenEsg-Exemplo.dxf")
	var lido := Dxf.ler(dxf)
	T.check(id, bool(lido.get("ok", false)) and lido.get("ents", []).size() > 0 and not FileAccess.get_file_as_string(dxf).contains("Voribeiro"),
		"exemplos/OpenEsg-Exemplo.dxf é lido (%d entidades) e não traz nome de usuário" % lido.get("ents", []).size())


# ------------------------------------------------------------------ T10-04

func _t1004() -> void:
	var id := "T10-04"
	# NBR 14486:2000 (PVC, Manning n = 0,010, tensão 0,6 Pa, I = 0,0035·Qi^-0,47)
	_abrir("rede_unica.esg")
	m.proj["params"]["metodo"] = 0
	m.proj["params"]["ajuste_rug"] = 4
	var res: Dictionary = m.executar_calculo(false)
	var r: Dictionary = T.linha(m, "T1")
	var esperado := _ceil4(0.0035 * pow(maxf(float(r.get("qj_i", 0.0)), 1.5), -0.47))
	T.check(id, bool(res["ok"]) and Lib.aprox(r.get("i", 0.0), esperado, 1e-9) and Lib.aprox(r.get("tensao_min_aplicada", 0.0), 0.6, 1e-9)
		and Lib.aprox(r.get("rug_i", 0.0), 0.010, 1e-9),
		"NBR 14486: I = %.4f (fórmula %.4f), tensão mínima %.1f Pa, n = %.3f" % [float(r.get("i", 0)), esperado, float(r.get("tensao_min_aplicada", 0)), float(r.get("rug_i", 0))])
	m.proj["params"]["metodo"] = 1
	res = m.executar_calculo(false)
	T.check(id, not bool(res["ok"]) and not res["erros"].is_empty(), "perfil NBR com a Fórmula Universal: recusado (%s)" % str(res["erros"]).left(110))
	m.proj["params"]["metodo"] = 0
	Net.achar_trecho(m.proj, "T1")["material"] = "Ferro fundido"
	res = m.executar_calculo(false)
	T.check(id, not bool(res["ok"]) and str(res["erros"]).contains("NBR 14486"), "NBR 14486 com material não PVC: recusado (%s)" % str(res["erros"]).left(110))
	# interceptor (NBR 12207): Manning n = 0,013, tensão 1,5 Pa, I = 0,00035·Q^-0,47 (Q em m³/s)
	_abrir("rede_unica.esg")
	Net.achar_trecho(m.proj, "T1")["situacao"] = "Interceptor"
	res = m.executar_calculo(false)
	r = T.linha(m, "T1")
	var q := maxf(float(r.get("qj_i", 0.0)), 1.5) / 1000.0
	var i_int := _ceil4(0.00035 * pow(q, -0.47))
	T.check(id, bool(res["ok"]) and Lib.aprox(r.get("i", 0.0), i_int, 1e-9) and Lib.aprox(r.get("tensao_min_aplicada", 0.0), 1.5, 1e-9)
		and Lib.aprox(r.get("rug_i", 0.0), 0.013, 1e-9),
		"interceptor: I = %.4f (fórmula %.4f), tensão mínima %.1f Pa, n = %.3f" % [float(r.get("i", 0)), i_int, float(r.get("tensao_min_aplicada", 0)), float(r.get("rug_i", 0))])
	T.check(id, "Interceptor" in Db.nomes(m.db, "situacoes"), "o banco ganha a situação \"Interceptor\" ao carregar")


# ------------------------------------------------------------------ T10-05

## Rede TL a → b → PV c com a chegada em b fixada: desnível em b = cc_j(a→b) − cc_m(b→c).
func _rede_degrau(tipo_b: String, cc_j: float, plastica := false) -> Dictionary:
	m._novo()
	m.opts["grava_res"] = false
	m.proj["params"]["rede_plastica"] = plastica
	var a := Net.novo_no(m.proj, Vector2(0, 0), 102.0, true, "TL")
	var b := Net.novo_no(m.proj, Vector2(50, 0), 100.5, true, tipo_b)
	var c := Net.novo_no(m.proj, Vector2(100, 0), 100.0, true, "PV")
	var t1 := Net.novo_trecho(m.proj, m.db, int(a["id"]), int(b["id"]), "C1")
	Net.novo_trecho(m.proj, m.db, int(b["id"]), int(c["id"]), "C1")
	t1["fixa_cotas"] = true
	t1["cc_m"] = cc_j + 0.4
	t1["cc_j"] = cc_j
	m.on_changed("traçado")
	var res: Dictionary = m.executar_calculo(false)
	return {"res": res, "b": b, "nr": m.results.get("nodes", {}).get(int(b["id"]), {})}


func _t1005() -> void:
	var id := "T10-05"
	# [tipo, cc de chegada, classificação esperada, caso, rede 100% plástica]
	var casos := [["PV", 99.3, "PD", "degrau", false], ["PV", 99.8, "TQ", "tubo de queda", false], ["PV", 99.8, "TT", "tubo de queda, rede 100% plástica", true],
		["PI", 99.3, "ID", "degrau", false], ["PI", 99.8, "IQ", "tubo de queda", false]]
	for c in casos:
		var x := _rede_degrau(c[0], c[1], c[4])
		var b: Dictionary = x["b"]
		var nr: Dictionary = x["nr"]
		var queda := float(nr.get("queda", 0.0))
		T.check(id, bool(x["res"]["ok"]) and str(b["tipo"]) == c[2] and Net.tipo_base_no(b) == c[0],
			"%s com %s (desnível %.2f m): classificado como %s, tipo-base %s" % [c[0], c[3], queda, str(b["tipo"]), Net.tipo_base_no(b)])
	for sig in [["PD", "PV-D"], ["ID", "PI-D"], ["IQ", "PI-TQ"]]:
		T.check(id, str(Db.pv(m.db, sig[0])["sigla_imp"]) == sig[1], "banco: %s com a sigla %s" % [sig[0], Db.pv(m.db, sig[0])["sigla_imp"]])
	# sem o desnível, volta ao tipo-base
	var y := _rede_degrau("PI", 99.3)
	var t1: Dictionary = m.proj["trechos"][0]
	t1["fixa_cotas"] = false
	m.on_changed("trecho")
	m.executar_calculo(false)
	var b2: Dictionary = y["b"]
	T.check(id, str(b2["tipo"]) == "PI" and not b2.has("tipo_base"), "sem o desnível, o nó volta a %s (sem tipo-base guardado)" % b2["tipo"])


# ------------------------------------------------------------------ T10-06

func _t1006() -> void:
	var id := "T10-06"
	var pj := {"nodes": [], "trechos": []}
	var a := Net.novo_no(pj, Vector2(0, 0), 101.0, true, "TL")
	var tp := Net.novo_no(pj, Vector2(50, 0), 100.5, true, "TP")
	var c := Net.novo_no(pj, Vector2(100, 0), 100.0, true, "PV")
	var d := Net.novo_no(pj, Vector2(100, 50), 100.0, true, "PV")
	Net.novo_trecho(pj, m.db, int(a["id"]), int(tp["id"]), "C1")
	Net.novo_trecho(pj, m.db, int(tp["id"]), int(c["id"]), "C1")
	T.check(id, str(tp["tipo"]) == "TP" and Net.til_passagem_valido(pj, int(tp["id"])), "TIL de passagem com 1 entrada e 1 saída: válido")
	T.check(id, not Net.til_passagem_valido(pj, int(tp["id"]), 0, 1), "uma 2ª saída o tornaria inválido")
	Net.novo_trecho(pj, m.db, int(tp["id"]), int(d["id"]), "C2")
	T.check(id, str(tp["tipo"]) == "PV", "ao ganhar a 2ª saída, o TIL de passagem vira PV")
	var tp_db := Db.pv(m.db, "TP")
	T.check(id, str(tp_db["nome"]) == "TIL de passagem" and is_zero_approx(float(tp_db["custo"])),
		"banco carregado ganha o TIL de passagem com custo a cadastrar (R$ %s)" % tp_db["custo"])


# ------------------------------------------------------------------ T10-07

func _t1007() -> void:
	var id := "T10-07"
	var padrao := Db.defaults()
	var fonte: Dictionary = padrao.get("fonte_precos", {})
	T.check(id, str(fonte.get("sistema")) == "SINAPI" and str(fonte.get("referencia")) == "10/2026",
		"banco padrão com preços SINAPI %s (%s)" % [fonte.get("referencia"), fonte.get("uf")])
	T.check(id, not "reducoes" in Db.ORDEM, "a tabela de reduções saiu do banco (versão 1.1)")
	# banco antigo com um preço zerado: o SINAPI preenche só o que está zerado
	var bruto = JSON.parse_string(FileAccess.get_file_as_string(Lib.BANCO_TESTE))
	for tb in bruto["tubos"]:
		if str(tb["material"]) == "PVC Vinilfort Tigre - NBR7362" and int(tb["d"]) == 200:
			tb["fornecimento"] = 0.0
	var arq: String = T.tmp("banco_zerado.json")
	_gravar(arq, JSON.stringify(bruto))
	var db := Db.carregar(arq)
	var t200 := Db.tubo(db, "PVC", 200.0)
	var t150 := Db.tubo(db, "PVC", 150.0)
	var sin := Db.sinapi_preco_tubo("PVC", 200)
	T.check(id, Lib.aprox(t200["fornecimento"], sin["preco"], 1e-9) and str(t200.get("sinapi_fornecimento", "")) == str(sin["codigo"]),
		"preço zerado do PVC DN 200 preenchido pelo SINAPI (R$ %s, código %s)" % [t200["fornecimento"], t200.get("sinapi_fornecimento", "")])
	T.check(id, Lib.aprox(t150["fornecimento"], 7.69, 1e-9), "preço cadastrado pelo usuário fica (PVC DN 150 = R$ %s)" % t150["fornecimento"])
	var nomes: Array = Db.nomes(db, "materiais")
	T.check(id, "PEAD (polietileno de alta densidade)" in nomes and "Ferro fundido" in nomes and "PVC corrugado" in nomes,
		"materiais da versão 1.1 acrescentados ao banco antigo (%s)" % ", ".join(PackedStringArray(nomes)))


# ------------------------------------------------------------------ T10-08

func _t1008() -> void:
	var id := "T10-08"
	m._do_action("exemplo")
	T.check(id, m.motivo_bloqueio() == "", "pré-condição: rede de exemplo aprovada e atual")
	m.abrir_exportacao_planta()
	var janela: ConfirmationDialog = null
	for ch in m.get_children():
		if ch is ConfirmationDialog and ch.visible and str(ch.title) == "Exportar planta para DXF":
			janela = ch
	if not T.check(id, janela != null, "Saídas › Exportar planta para DXF abre a janela da versão 1.1"):
		return
	T.check(id, str(janela.resumo.text) == "Rede com resultados aprovados e atuais.", "resumo: \"%s\"" % janela.resumo.text)
	var conjuntos := {}
	for pad in 3:
		janela.padrao.select(pad)
		janela._validar()
		var cfg: Dictionary = janela.configuracao()
		var arq: String = T.tmp("planta_padrao_%d.dxf" % pad)
		var ok: bool = m.exportar_planta_configurada(arq, cfg)
		var txt := FileAccess.get_file_as_string(arq)
		var lido := Dxf.ler(arq)
		var camadas := {}
		for e in lido.get("ents", []):
			camadas[str(e["layer"])] = true
		var ks: Array = camadas.keys()
		ks.sort()
		conjuntos[str(ks)] = true
		# padrão 0 (SANCAD): nomes provisórios "T<n>" saem na numeração coletor-ordem
		var nomes_ok := true
		var copia: Dictionary = m.proj.duplicate(true)
		if pad == 0:
			Net.renumerar(copia, true)
		for t in copia["trechos"]:
			nomes_ok = nomes_ok and txt.contains(str(t["nome"]))
		T.check(id, ok and bool(lido.get("ok", false)) and txt.contains("OpenEsg - " + m.identificador()) and nomes_ok,
			"padrão %d: DXF válido (%d entidades, %d camadas), com o identificador do resultado e o nome de todos os trechos" % [pad, lido.get("ents", []).size(), camadas.size()])
	T.check(id, conjuntos.size() == 3, "os três padrões gravam conjuntos de camadas diferentes")
	janela.hide()
	janela.queue_free()


# ------------------------------------------------------------------ T10-09

func _t1009() -> void:
	var id := "T10-09"
	var titulos: Array = m.menus.keys()
	var esperados := ["Arquivo", "Exibir", "Camadas", "Rede", "Cálculos", "Saídas", "Banco de dados", "Ajuda"]
	var faltam: Array = []
	for t in esperados:
		if not t in titulos:
			faltam.append(t)
	T.check(id, faltam.is_empty(), "menus da versão 1.1: %s" % ", ".join(PackedStringArray(titulos)) + ("" if faltam.is_empty() else " (faltam %s)" % str(faltam)))
	var ajuda: PopupMenu = m.menus.get("Ajuda")
	var i74 := ajuda.get_item_index(74) if ajuda != null else -1
	var i75 := ajuda.get_item_index(75) if ajuda != null else -1
	T.check(id, i74 >= 0 and i75 >= 0 and ajuda.get_item_text(i74) == "Verificar atualizações…" and ajuda.is_item_checkable(i75) and ajuda.is_item_checked(i75),
		"Ajuda mantém \"Verificar atualizações…\" e \"Verificar atualizações ao abrir\" (marcado) da 0.3.0")
	var painel := bool(m.opts.get("painel_camadas", false))
	m._on_menu(120)
	T.check(id, bool(m.opts.get("painel_camadas", false)) != painel, "Exibir › Painel de camadas liga e desliga o painel")
	m._on_menu(120)


# ------------------------------------------------------------------ T10-10

func _t1010() -> void:
	var id := "T10-10"
	m._do_action("exemplo")
	var itens: Array = Verificar.verificar(m.proj)
	var erros := itens.filter(func(x): return bool(x.get("erro", false)))
	T.check(id, erros.is_empty(), "Verificar rede: exemplo sem erro (%d aviso(s))" % itens.size())
	var copia: Dictionary = m.proj.duplicate(true)
	copia["nodes"][1]["nome"] = str(copia["nodes"][0]["nome"])
	var rep: Array = Verificar.verificar(copia)
	T.check(id, str(rep).contains("Nome de nó repetido"), "Verificar rede: aponta nome de nó repetido")
	var mapa: Dictionary = Mapa.montar("d", m.proj["trechos"], m.results, true)
	T.check(id, mapa["cores"].size() == m.proj["trechos"].size() and not mapa["legenda"].is_empty(),
		"Mapa temático por diâmetro: uma cor por trecho (%d) e legenda (%d itens)" % [mapa["cores"].size(), mapa["legenda"].size()])
	var ids: Array = [int(m.proj["trechos"][0]["id"]), int(m.proj["trechos"][1]["id"])]
	var prev: Dictionary = Editar.preparar(m.proj, "lote", ids, [], {"material": "PVC corrugado"})
	var mudou := 0
	if prev.has("dados"):
		for t in prev["dados"]["trechos"]:
			if int(t["id"]) in ids and str(t["material"]) == "PVC corrugado":
				mudou += 1
	T.check(id, mudou == 2 and str(m.proj["trechos"][0]["material"]) != "PVC corrugado",
		"Edição em lote: prévia com os 2 trechos alterados e o projeto intacto (%s)" % prev.get("mensagem", prev.get("erro", "")))
	var gp: String = T.tmp("fase10_rede.gpkg")
	if FileAccess.file_exists(gp):
		DirAccess.remove_absolute(gp)
	m._save_to(gp, false)
	var leitor = Sqlite.new()
	var camadas: Dictionary = Vetor.listar(gp)
	T.check(id, leitor.abrir(gp) and not camadas.is_empty(), "GeoPackage do projeto lido pelo leitor SQLite e pelo importador vetorial (%s)" % str(camadas).left(120))
	m._on_menu(151)
	var comp := false
	for ch in m.get_children():
		if ch is Window and ch.visible and str(ch.title).contains("padr"):
			comp = true
			ch.hide()
			ch.queue_free()
	T.check(id, comp, "Saídas › Comparar padrões gráficos abre a janela")


# ------------------------------------------------------------------ T10-11

func _t1011() -> void:
	var id := "T10-11"
	T.check(id, m.atualizador != null and m.atualizador.versao_atual == m.VERSAO, "atualizador presente, com a versão %s" % m.VERSAO)
	T.check(id, Atu.MANIFESTO == "dimesgoto-atualizacao.json" and Atu.FORMATO == "dimesgoto-atualizacao",
		"manifesto com o nome da 0.3.0-alpha.1 (%s): as cópias instaladas do DimEsgoto enxergam a 1.2.0" % Atu.MANIFESTO)
	var build := FileAccess.get_file_as_string(Lib.DIR.get_base_dir().path_join("tools/build_release.py"))
	T.check(id, build.contains("MANIFESTO = \"%s\"" % Atu.MANIFESTO) and build.contains("\"formato\": \"%s\"" % Atu.FORMATO),
		"tools/build_release.py publica o mesmo nome e formato")
	var cab := str(m.atualizador._cabecalhos())
	T.check(id, cab.contains("User-Agent: OpenEsg/%s" % m.VERSAO), "User-Agent: OpenEsg/%s" % m.VERSAO)
	T.check(id, m.deve_verificar_ao_abrir() == (OS.has_feature("template") and bool(m.opts.get("verificar_atualizacoes", true))) and bool(m._default_opts().get("verificar_atualizacoes", false)),
		"verificação ao abrir ligada por padrão (só no executável exportado)")
