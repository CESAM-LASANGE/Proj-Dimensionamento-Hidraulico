extends Control
## Janela principal do DimEsgoto: projeto de redes de esgoto sanitário
## no estilo do CEsg (traçado gráfico, planilhas, dimensionamento, banco de dados).

const Calc = preload("res://calc.gd")
const Net = preload("res://net.gd")
const Db = preload("res://db.gd")
const Topo = preload("res://topo.gd")
const Dxf = preload("res://dxf.gd")
const Report = preload("res://report.gd")
const Mapa = preload("res://mapa_tematico.gd")
const PlanView = preload("res://plan_view.gd")
const GridTable = preload("res://grid_table.gd")
const Icons = preload("res://icons.gd")
const Dialogs = preload("res://dialogs.gd")
const Registro = preload("res://registro.gd")
const Cadastro = preload("res://cadastro.gd")
const Geo = preload("res://geo.gd")
const Gpkg = preload("res://gpkg.gd")
const Vetor = preload("res://vetor.gd")
const Atualizador = preload("res://atualizador.gd")

const APP_NAME := "OpenEsg"
## SemVer (a atualização automática compara versões X.Y.Z). 1.1 = versão do engenheiro;
## 1.2.0 = 1.1 integrada às fases 8 (onda A) e 9 do repositório.
const VERSAO := "1.2.0"
const CFG := "user://dimesgoto.cfg"
const DB_PADRAO := "user://cesgcust.json"
const PAGINA_RELEASES := "https://github.com/CESAM-LASANGE/Proj-Dimensionamento-Hidraulico/releases"

# ------------------------------------------------------------------ planilhas (cap. 3 do manual)
const SH_TRECHOS := [
	{"t": "Coletor", "k": "coletor", "w": 70, "f": "s"},
	{"t": "Nó Inicial", "k": "ni_nome", "w": 80, "f": "s"},
	{"t": "Nó Final", "k": "nf_nome", "w": 80, "f": "s"},
	{"t": "Extensão (m)", "k": "L", "w": 95, "f": "f2", "edit": true},
	{"t": "Nome do Trecho", "k": "nome", "w": 110, "f": "s", "edit": true},
	{"t": "Diâmetro (mm)", "k": "d", "w": 95, "f": "f0", "edit": true},
	{"t": "Cota Mon. (m)", "k": "cc_m", "w": 100, "f": "f3", "edit": true},
	{"t": "Cota Jus. (m)", "k": "cc_j", "w": 100, "f": "f3", "edit": true},
	{"t": "Fixa Diam.", "k": "fixa_d", "w": 75, "f": "chk", "edit": true},
	{"t": "Fixa Cotas", "k": "fixa_cotas", "w": 75, "f": "chk", "edit": true},
	{"t": "Fixa Ext.", "k": "fixa_ext", "w": 75, "f": "chk", "edit": true},
]
const SH_NOS := [
	{"t": "Nome do Coletor", "k": "coletor", "w": 100, "f": "s"},
	{"t": "Nó", "k": "nome", "w": 80, "f": "s", "edit": true},
	{"t": "Coordenada N (m)", "k": "n", "w": 120, "f": "f2", "edit": true},
	{"t": "Coordenada E (m)", "k": "e", "w": 120, "f": "f2", "edit": true},
	{"t": "Cota Terreno (m)", "k": "ct", "w": 110, "f": "f3", "edit": true},
	{"t": "Qpontual Ini (l/s)", "k": "qp_i", "w": 115, "f": "f4", "edit": true},
	{"t": "Qpontual Fim (l/s)", "k": "qp_f", "w": 115, "f": "f4", "edit": true},
	{"t": "Tipo do Nó", "k": "tipo", "w": 80, "f": "choice", "edit": true},
	{"t": "Cota confirmada", "k": "ct_ok", "w": 105, "f": "chk", "edit": true},
]
const SH_DIMENS := [
	{"t": "Coletor", "k": "coletor", "w": 70, "f": "s"},
	{"t": "Nó Inicial", "k": "ni_nome", "w": 80, "f": "s"},
	{"t": "Nó Final", "k": "nf_nome", "w": 80, "f": "s"},
	{"t": "Extensão (m)", "k": "L", "w": 95, "f": "f2"},
	{"t": "Nome do Trecho", "k": "nome", "w": 110, "f": "s"},
	{"t": "Recobr. Mín. (m)", "k": "recob", "w": 110, "f": "f3", "edit": true},
	{"t": "Prof. Máx. (m)", "k": "pmax", "w": 100, "f": "f2", "edit": true},
	{"t": "Situação", "k": "situacao", "w": 140, "f": "choice", "edit": true},
	{"t": "Crit. Interp.", "k": "crit", "w": 130, "f": "choice", "edit": true},
]
const SH_QUANT := [
	{"t": "Coletor", "k": "coletor", "w": 70, "f": "s"},
	{"t": "Nó Inicial", "k": "ni_nome", "w": 75, "f": "s"},
	{"t": "Nó Final", "k": "nf_nome", "w": 75, "f": "s"},
	{"t": "Extensão (m)", "k": "L", "w": 90, "f": "f2"},
	{"t": "Nome do Trecho", "k": "nome", "w": 100, "f": "s"},
	{"t": "Material", "k": "material", "w": 230, "f": "choice", "edit": true},
	{"t": "Tipo de Superfície", "k": "superficie", "w": 150, "f": "choice", "edit": true},
	{"t": "Tipo de Escoramento", "k": "escoramento", "w": 150, "f": "choice", "edit": true},
	{"t": "Aterro Compactado", "k": "aterro", "w": 115, "f": "chk", "edit": true},
]
const SH_RES := [
	{"t": "Col.", "k": "col", "w": 46, "f": "s"},
	{"t": "Trecho", "k": "tr", "w": 56, "f": "s"},
	{"t": "PV Ini\nPV Fim", "k": "pv", "w": 56, "f": "s"},
	{"t": "Ext.\n(m)", "k": "L", "w": 62, "f": "f2"},
	{"t": "Cont.Lin\n(l/s·km)", "k": "tx", "w": 70, "f": "f3"},
	{"t": "Cont.Tre\n(l/s)", "k": "ctr", "w": 64, "f": "f3"},
	{"t": "Q Pontual\n(l/s)", "k": "qp", "w": 66, "f": "f3"},
	{"t": "Q Mont.\n(l/s)", "k": "qm", "w": 64, "f": "f3"},
	{"t": "Q Jus.\n(l/s)", "k": "qj", "w": 64, "f": "f3"},
	{"t": "Diam.\n(mm)", "k": "d", "w": 52, "f": "f0"},
	{"t": "Decliv.\n(m/m)", "k": "i", "w": 64, "f": "f4"},
	{"t": "Cota Ter.\n(m)", "k": "ct", "w": 76, "f": "f3"},
	{"t": "Cota Col.\n(m)", "k": "cc", "w": 76, "f": "f3"},
	{"t": "Rec.Col.\n(m) mon/jus", "k": "rec", "w": 72, "f": "f3"},
	{"t": "Prof.Vala\n(m) mon/jus", "k": "pv_", "w": 76, "f": "f3"},
	{"t": "y/D\nini/fim", "k": "yd", "w": 52, "f": "f2"},
	{"t": "V (m/s)\nini/fim", "k": "v", "w": 56, "f": "f2"},
	{"t": "Arr.In (Pa)\nVc (m/s)", "k": "sv", "w": 70, "f": "f2"},
	{"t": "k (mm)\nini/fim", "k": "rug", "w": 82, "f": "f4"},
	{"t": "Larg.Vala\n(m)", "k": "larg", "w": 64, "f": "f2"},
	{"t": "Escoramento", "k": "esc", "w": 120, "f": "s"},
]
const SH_ORC := [
	{"t": "Código SINAPI", "k": "codigo", "w": 100, "f": "s"},
	{"t": "Descrição do item", "k": "desc", "w": 420, "f": "s"},
	{"t": "Unidade", "k": "un", "w": 75, "f": "s", "align": HORIZONTAL_ALIGNMENT_CENTER},
	{"t": "Quantidade", "k": "q", "w": 110, "f": "f2"},
	{"t": "Custo unitário (R$)", "k": "unit", "w": 140, "f": "f2"},
	{"t": "Custo total (R$)", "k": "total", "w": 150, "f": "f2"},
]
const SH_ORC_RESUMO := [
	{"t": "Etapa / grupo de serviços", "k": "desc", "w": 520, "f": "s"},
	{"t": "Participação (%)", "k": "percentual", "w": 150, "f": "f2"},
	{"t": "Custo total (R$)", "k": "total", "w": 170, "f": "f2"},
]
var obs_gravidade := OptionButton.new()
var obs_busca := LineEdit.new()
var obs_contagem := Label.new()
var obs_cache := []

const SH_OBS := [
	{"t": "Gravidade", "k": "gravidade", "w": 118, "f": "s"},
	{"t": "Coletor", "k": "coletor", "w": 88, "f": "s"},
	{"t": "Trecho (duplo clique)", "k": "trecho", "w": 160, "f": "s"},
	{"t": "Tipo", "k": "tipo", "w": 148, "f": "s"},
	{"t": "Calculado", "k": "calculado", "w": 130, "f": "s"},
	{"t": "Limite", "k": "limite", "w": 158, "f": "s"},
	{"t": "Observações", "k": "obs", "w": 760, "f": "s"},
]
## Colunas que ficam fixas à esquerda ao rolar a planilha para a direita.
const COLUNAS_FIXAS := {"res": 4, "trechos": 5, "dimens": 5, "quant": 5, "nos": 2}
const SHEETS := [["trechos", "Plan. Trechos"], ["nos", "Plan. Nós"], ["dimens", "Plan. Dimens."], ["quant", "Plan. Quant."],
	["res", "Resultados"], ["orc", "Orçamento detalhado"], ["orc_resumo", "Resumo do orçamento"], ["obs", "Observações"]]

var proj: Dictionary
var db: Dictionary
var topo = Topo.new()
var results: Dictionary = {}
var resultados_validos := false
var resultados_atuais := false
var opts: Dictionary = {}
var current_path := ""
var dirty := false
var classic := false
var pal: Dictionary = {}
var ultimo_res := "Ainda não definido"
var dlg

var bg_panel: PanelContainer
var menu_of := {}
var menus := {}
var tool_btns := {}
var toolbar_groups := {}
var toolbar_scroll: ScrollContainer
var workspace_split: HSplitContainer
var layer_tree: Tree
var layer_popup: PopupMenu
var layer_remove_dialog: ConfirmationDialog
var layer_rename_dialog: ConfirmationDialog
var layer_rename_edit: LineEdit
var layer_panel: Control
var layer_filter: LineEdit
var layer_empty_hint: Label
var layer_props: AcceptDialog
var layer_props_tabs: TabContainer
var layer_dxf_display_button: Button
var layer_color_edit: LineEdit
var layer_color_picker: ColorPickerButton
var layer_props_loading := false
var layer_color_row: HBoxContainer
var layer_width_row: HBoxContainer
var layer_labels_row: HBoxContainer
var layer_font_size_row: HBoxContainer
var layer_font_row: HBoxContainer
var layer_opacity_row: HBoxContainer
var layer_opacity_edit: SpinBox
var layer_width_edit: SpinBox
var layer_labels_edit: CheckBox
var layer_font_size_edit: SpinBox
var layer_font_edit: OptionButton
var layer_props_key := ""
var layer_fonts: Dictionary = {}
var plan
var sheets: TabContainer
var tables := {}
var view := "tracado"
var status_label: Label
var stale_label: Label
var coord_labels := {}
var modo_btns := {}
var file_dialog: FileDialog
var file_cb: Callable
var file_ext := ""
var confirm_dialog: ConfirmationDialog
var confirm_action := ""
var close_dialog: ConfirmationDialog
var apagar_dialog: ConfirmationDialog
var apagar_pendente := {}
## Atualização automática (fase 9, app/atualizador.gd)
var atualizador
var atu_info := {}
var atu_pagina := ""
var atu_pergunta: ConfirmationDialog
var atu_fim: ConfirmationDialog
var atu_erro: AcceptDialog
var atu_timer: Timer
var ultimo_alerta := ""
var sheets_box: VBoxContainer
var busca := ""
var _mono: SystemFont
var undo_stack: Array = []
var registro
var erro_btn: Button
var arg_simular_erro := false
var redo_stack: Array = []
var _estado: Dictionary = {}

var shot_path := ""
var frame_count := 0
var arg_vista := ""
var arg_aba := -1
var arg_dialogo := ""
## Ensaio da atualização (só diagnóstico, só servidor local): --ensaio-atualizacao=http://127.0.0.1:porta/releases.json
var arg_ensaio_atu := ""
## Projeto aberto pela linha de comando (--abrir=arquivo; o instalador associa os .oesg a isso)
var arg_projeto := ""


func _ready() -> void:

	get_tree().auto_accept_quit = false
	_migrar_dados_usuario_legados()
	registro = Registro.new()
	registro.name = "Registro"
	add_child(registro)
	registro.iniciar(APP_NAME, VERSAO)
	atualizador = Atualizador.new()
	atualizador.name = "Atualizador"
	atualizador.versao_atual = VERSAO
	add_child(atualizador)
	opts = _default_opts()
	_carregar_config()
	classic = bool(opts.get("classico", false))
	_parse_args()
	if shot_path != "":
		get_window().set_flag(Window.FLAG_NO_FOCUS, true)
	if not FileAccess.file_exists(_db_file()) and _db_file() == DB_PADRAO:
		Db.salvar(DB_PADRAO, Db.defaults())
	db = Db.carregar(_db_file())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dlg = Dialogs.new(self)
	_build_ui()
	_apply_theme()
	_novo()
	_mostrar(arg_vista if arg_vista != "" else "tracado")
	if arg_aba >= 0:
		sheets.current_tab = clampi(arg_aba, 0, SHEETS.size() - 1)
	set_status("Pronto. Projeto em branco. Abra ou crie um projeto, ou inicie o traçado com o botão 2; F1 mostra os comandos.")
	await get_tree().process_frame
	plan.ajuste_maximo()
	plan.hist.clear()
	registro.erros_mudaram.connect(_on_erros)
	if arg_simular_erro:
		_simular_erro()
		await get_tree().process_frame
		registro.verificar_godot_log()
	if arg_dialogo != "":
		_abrir_dialogo_teste(arg_dialogo)
	if OS.has_feature("template"):
		var n: int = Atualizador.limpar_antigo(OS.get_executable_path())
		if n > 0:
			registro.acao("Atualização: sobras da versão anterior removidas")
	if arg_ensaio_atu != "":
		_ensaio_atualizacao()
		return
	if arg_projeto != "":
		_load_from(arg_projeto)
	if deve_verificar_ao_abrir():
		await get_tree().create_timer(3.0).timeout
		verificar_atualizacao(false)



func _migrar_dados_usuario_legados() -> void:
	var destino := OS.get_user_data_dir().simplify_path()
	if destino.get_file() != APP_NAME:
		return
	var marcador := destino.path_join(".migrado-de-DimEsgoto-para-OpenEsg")
	if FileAccess.file_exists(marcador):
		return
	var origens: Array[String] = []
	var pasta_irma := destino.get_base_dir().path_join("DimEsgoto").simplify_path()
	var raiz_dados := OS.get_data_dir().simplify_path()
	var pastas_godot := ["Godot", "godot"]
	for pasta_godot in pastas_godot:
		origens.append(raiz_dados.path_join(pasta_godot).path_join("app_userdata").path_join("DimEsgoto").simplify_path())
	if not origens.has(pasta_irma):
		origens.append(pasta_irma)
	origens = origens.filter(func (origem: String) -> bool:
		return origem != destino and DirAccess.dir_exists_absolute(origem))
	if origens.is_empty():
		return
	var sucesso := true
	for origem in origens:
		if not _copiar_pasta_legada(origem, destino):
			sucesso = false
	if sucesso:
		var f := FileAccess.open(marcador, FileAccess.WRITE)
		if f != null:
			f.store_string("Migrated legacy user data without replacing existing files.\n")
			f.close()
	else:
		printerr("OpenEsg: migration from DimEsgoto could not be completed.")


func _copiar_pasta_legada(origem: String, destino: String) -> bool:
	if not DirAccess.dir_exists_absolute(destino) and DirAccess.make_dir_recursive_absolute(destino) != OK:
		return false
	var dir := DirAccess.open(origem)
	if dir == null:
		return false
	var sucesso := true
	for arquivo in dir.get_files():
		var de := origem.path_join(arquivo)
		var para := destino.path_join(arquivo)
		if not FileAccess.file_exists(para) and DirAccess.copy_absolute(de, para) != OK:
			sucesso = false
	var logs_origem := origem.path_join("logs")
	var logs_destino := destino.path_join("logs")
	if DirAccess.dir_exists_absolute(logs_origem):
		if not DirAccess.dir_exists_absolute(logs_destino) and DirAccess.make_dir_recursive_absolute(logs_destino) != OK:
			return false
		var logs := DirAccess.open(logs_origem)
		if logs == null:
			return false
		for arquivo_log in logs.get_files():
			var de_log := logs_origem.path_join(arquivo_log)
			var para_log := logs_destino.path_join(arquivo_log)
			if not FileAccess.file_exists(para_log) and DirAccess.copy_absolute(de_log, para_log) != OK:
				sucesso = false
	return sucesso
## Só para diagnóstico (--simular-erro): provoca um erro de script de propósito.
func _simular_erro() -> void:
	registro.acao("Diagnóstico: simulando um erro de script")
	var vazio := {}
	var _x = vazio["chave_inexistente"]


func _on_erros(n: int) -> void:
	erro_btn.visible = n > 0
	erro_btn.text = "  %d erro%s — ver registro  " % [n, "" if n == 1 else "s"]


func _abrir_dialogo_teste(qual: String) -> void:
	match qual:
		"dimensionamento":
			dlg.abrir_dimensionamento()
		"banco":
			dlg.abrir_banco()
		"no":
			dlg.abrir_no(int(proj["nodes"][3]["id"]))
		"trecho":
			dlg.abrir_trecho(int(proj["trechos"][2]["id"]))
		"perfil":
			for t in proj["trechos"]:
				if str(t["coletor"]) == "C1":
					plan.marked[int(t["id"])] = true
			perfil()
		"area":
			dlg.abrir_area()
		"registro":
			dlg.abrir_registro()
		"atualizacao":
			# janela de exemplo (capturas de tela): versão e notas fictícias
			_oferecer_atualizacao({"versao": "1.2.1", "teste": true, "item": {"tamanho": 34735620},
				"notas": "## Novidades\n- Exemplo de notas da versão.\n- Cada item aparece como uma linha da lista."})


# ------------------------------------------------------------------ captura de tela (testes)

func _parse_args() -> void:
	var args: Array = Array(OS.get_cmdline_args()) + Array(OS.get_cmdline_user_args())
	for i in args.size():
		var a := str(args[i])
		if a == "--screenshot" and i + 1 < args.size():
			shot_path = str(args[i + 1])
		elif a.begins_with("--screenshot="):
			shot_path = a.substr(13)
		elif a.begins_with("--vista="):
			arg_vista = a.substr(8)
		elif a.begins_with("--aba="):
			arg_aba = a.substr(6).to_int()
			if arg_vista == "":
				arg_vista = "planilhas"
		elif a.begins_with("--dialogo="):
			arg_dialogo = a.substr(10)
		elif a.begins_with("--abrir="):
			arg_projeto = a.substr(8)
		elif a == "--simular-erro":
			arg_simular_erro = true
		elif a.begins_with("--ensaio-atualizacao=") and a.substr(21).begins_with("http://127.0.0.1:"):
			arg_ensaio_atu = a.substr(21)
		elif a == "--classico":
			classic = true
	if shot_path != "" and shot_path.is_relative_path():
		var pwd := OS.get_environment("PWD")
		if pwd != "" and DirAccess.dir_exists_absolute(pwd):
			shot_path = pwd.path_join(shot_path)
		else:
			shot_path = ProjectSettings.globalize_path("res://").path_join(shot_path)


func _process(_delta: float) -> void:
	if shot_path == "":
		return
	frame_count += 1
	if frame_count >= 120:
		var path := shot_path
		shot_path = ""
		_take_shot(path)


func _take_shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err := img.save_png(path)
	if err != OK:
		printerr("Falha ao salvar captura em ", path, ": ", err)
	get_tree().quit(0 if err == OK else 1)


# ------------------------------------------------------------------ utilidades

func fmt(v, dec: int) -> String:
	return (("%." + str(dec) + "f") % float(v)).replace(".", ",")


func num(s: String) -> float:
	return s.strip_edges().replace(" ", "").replace(",", ".").to_float()


func fonte_mono() -> Font:
	if _mono == null:
		_mono = SystemFont.new()
		_mono.font_names = PackedStringArray(["DejaVu Sans Mono", "Liberation Mono", "Consolas", "Courier New", "monospace"])
	return _mono


func set_status(s: String) -> void:
	if status_label:
		status_label.text = s


func _mensagem_arquivo(titulo: String, caminho: String, sucesso: String, falha: String, ok: bool, detalhe := "") -> void:
	var texto := sucesso if ok else falha
	texto += "\nArquivo: %s" % caminho
	if detalhe != "":
		texto += "\n%s" % detalhe
	dlg.mensagem(titulo, texto)


func _update_title() -> void:
	var nome := current_path.get_file() if current_path != "" else str(proj.get("info", {}).get("projeto", "Sem título"))
	get_window().title = "%s - Dimensionamento de Coletores de Esgoto - %s%s" % [APP_NAME, nome, " *" if dirty else ""]


func marcar_alterado(acao := "dados") -> void:
	dirty = true
	resultados_atuais = false
	_registrar(acao)
	_update_title()
	_atualizar_menus()
	_atualizar_stale()


func on_changed(kind: String) -> void:
	dirty = true
	if kind != "visual":
		resultados_atuais = false
		# invariante da fase 8 (SPEC-8.03): nó de passagem com 2+ entradas é PV, venha a
		# mudança do traçado, da janela do nó, da planilha ou de outra edição (mesmo passo de desfazer)
		Net.ajustar_tipos(proj)
	registro.acao("Alteração: " + str(ROTULOS_ACAO.get(kind, kind)))
	_registrar(kind)
	_update_title()
	plan.redesenhar()
	Callable(self, "_refresh_layer_tree").call_deferred()
	if view == "planilhas":
		_refresh_sheet(sheets.current_tab)
	_atualizar_menus()
	_atualizar_stale()


func on_marcados() -> void:
	_atualizar_menus()
	var n: int = plan.marked.size()
	var nn: int = plan.sel_nos.size()
	if n > 0 or nn > 0:
		set_status("%d trecho(s) e %d nó(s) selecionado(s). Del apaga; os botões Deslocar, Dividir e Perfil da barra de ferramentas usam os trechos marcados." % [n, nn])


# ------------------------------------------------------------------ atualização automática (fase 9)

## Diagnóstico (tools/ensaio_atualizacao.py): verifica e instala sem perguntar, a partir de
## um servidor local, com a mesma chave pública e as mesmas conferências do uso normal.
func _ensaio_atualizacao() -> void:
	atualizador.api_url = arg_ensaio_atu
	var r: Dictionary = await atualizador.verificar()
	var b := {}
	if str(r.get("estado", "")) == "disponivel":
		b = await atualizador.baixar_e_instalar(r)
	print("ATUALIZACAO|%s|%s|%s|%s" % [VERSAO, r.get("estado", ""), r.get("versao", ""),
		b.get("motivo", r.get("motivo", "")) if not b.get("ok", false) else "instalada"])
	salvar_config()
	get_tree().quit(0 if b.get("ok", false) or str(r.get("estado", "")) == "atualizado" else 1)


## Só o programa exportado consulta a internet ao abrir (nunca nos testes nem pelo editor).
func deve_verificar_ao_abrir() -> bool:
	return OS.has_feature("template") and bool(opts.get("verificar_atualizacoes", true)) \
		and shot_path == "" and arg_dialogo == "" and DisplayServer.get_name() != "headless"


## Procura versão nova. `manual` (menu Ajuda) mostra também "já atualizado" e os erros;
## a verificação ao abrir só se manifesta quando há versão nova.
func verificar_atualizacao(manual: bool) -> Dictionary:
	if atualizador.ocupado:
		if manual:
			set_status("A atualização já está em andamento.")
		return {}
	if manual:
		set_status("Procurando versão nova…")
	var r: Dictionary = await atualizador.verificar()
	registro.acao("Atualização: verificação %s → %s %s" % ["manual" if manual else "ao abrir", r.get("estado", ""),
		str(r.get("versao", r.get("motivo", "")))])
	match str(r.get("estado", "")):
		"disponivel":
			_oferecer_atualizacao(r)
		"atualizado":
			if manual:
				set_status("Você já está com a versão mais recente (%s)." % VERSAO)
		_:
			if manual:
				_erro_atualizacao("Não foi possível verificar se há versão nova: %s." % r.get("motivo", "erro desconhecido"))
	return r


func _oferecer_atualizacao(r: Dictionary) -> void:
	atu_info = r
	var notas := _texto_simples(str(r.get("notas", "")))
	# as notas costumam começar com o título "Novidades", que a janela já mostra
	if notas.get_slice("\n", 0).strip_edges().trim_suffix(":").to_lower() == "novidades":
		notas = notas.substr(notas.find("\n") + 1).strip_edges() if notas.contains("\n") else ""
	if notas.length() > 900:
		notas = notas.substr(0, 900) + "…"
	var mb := float(r["item"]["tamanho"]) / 1048576.0
	atu_pergunta.dialog_text = "Há uma versão nova do %s: %s%s (você está com a %s).\n\n%s%sO programa baixa a versão nova (%s MB), confere a assinatura e troca o executável.\nSeus projetos e configurações não são alterados." % [
		APP_NAME, r["versao"], " — versão de teste" if bool(r.get("teste", false)) else "", VERSAO,
		"Novidades:\n" if notas != "" else "", notas + "\n\n" if notas != "" else "", fmt(mb, 1)]
	atu_pergunta.dialog_text = _quebrar_linhas(atu_pergunta.dialog_text, 78)
	atu_pergunta.reset_size()
	atu_pergunta.popup_centered()
	set_status("Versão nova disponível: %s." % r["versao"])


func instalar_atualizacao(info: Dictionary) -> Dictionary:
	if info.is_empty():
		return {}
	atu_timer.start()
	set_status("Baixando a versão %s…" % info.get("versao", ""))
	var r: Dictionary = await atualizador.baixar_e_instalar(info)
	atu_timer.stop()
	registro.acao("Atualização: instalação da %s → %s %s" % [info.get("versao", ""), "ok" if r.get("ok") else "falhou", r.get("motivo", "")])
	if r.get("ok", false):
		set_status("Versão %s instalada. Ela vale a partir da próxima vez que o programa abrir." % info.get("versao", ""))
		atu_fim.dialog_text = "A versão %s foi instalada.\n\nEla começa a valer quando o programa reiniciar. Se houver alterações não salvas, o programa pergunta antes." % info.get("versao", "")
		atu_fim.dialog_text = _quebrar_linhas(atu_fim.dialog_text, 78)
		atu_fim.reset_size()
		atu_fim.popup_centered()
	else:
		_erro_atualizacao("A atualização para a versão %s não foi instalada: %s.\n\nO programa atual continua funcionando normalmente." % [info.get("versao", ""), r.get("motivo", "")], str(info.get("pagina", "")))
	return r


func _erro_atualizacao(texto: String, pagina := "") -> void:
	atu_pagina = pagina if pagina.begins_with("https://github.com/") else PAGINA_RELEASES
	set_status(texto.get_slice("\n", 0))
	atu_erro.dialog_text = "%s\n\nVocê também pode baixar a versão nova à mão em:\n%s" % [texto, atu_pagina]
	atu_erro.dialog_text = _quebrar_linhas(atu_erro.dialog_text, 78)
	atu_erro.reset_size()
	atu_erro.popup_centered()


## Notas do release (Markdown do GitHub) em texto simples: sem #, **, ` e com • nas listas.
static func _texto_simples(md: String) -> String:
	var linhas: Array = []
	for l in md.replace("\r", "").split("\n"):
		var t := l.strip_edges()
		while t.begins_with("#"):
			t = t.substr(1).strip_edges()
		if t.begins_with("- ") or t.begins_with("* "):
			t = "• " + t.substr(2)
		linhas.append(t.replace("**", "").replace("`", ""))
	return "\n".join(PackedStringArray(linhas)).strip_edges()


## Quebra cada linha em até `largura` caracteres, nas palavras (as janelas não ficam largas demais).
static func _quebrar_linhas(txt: String, largura: int) -> String:
	var saida: Array = []
	for linha in txt.split("\n"):
		var atual := ""
		for palavra in linha.split(" "):
			if atual != "" and atual.length() + 1 + palavra.length() > largura:
				saida.append(atual)
				atual = palavra
			else:
				atual = palavra if atual == "" else atual + " " + palavra
		saida.append(atual)
	return "\n".join(PackedStringArray(saida))


func _progresso_atualizacao() -> void:
	var p: Vector2i = atualizador.progresso()
	if p.x < 0:
		return
	if p.y > 0:
		set_status("Baixando a versão %s… %d%% (%s de %s MB)" % [atu_info.get("versao", ""), int(100.0 * p.x / p.y),
			fmt(p.x / 1048576.0, 1), fmt(p.y / 1048576.0, 1)])
	else:
		set_status("Baixando a versão %s… %s MB" % [atu_info.get("versao", ""), fmt(p.x / 1048576.0, 1)])


## Alerta ao usuário (janela) para regras da rede que impedem a ação.
func alertar(titulo: String, texto: String) -> void:
	ultimo_alerta = texto
	registro.acao("Alerta: " + texto.get_slice("\n", 0))
	set_status(texto.get_slice("\n", 0))
	dlg.mensagem(titulo, texto)


func _atualizar_stale() -> void:
	if plan != null and plan.tema != "":
		plan.atualizar_tema()
	if stale_label == null:
		return
	if resultados_validos and not resultados_atuais:
		stale_label.text = "  Resultados desatualizados — Ctrl+D  "
		stale_label.visible = true
	else:
		stale_label.visible = false


# ------------------------------------------------------------------ desfazer / refazer

const ROTULOS_ACAO := {
	"traçado": "traçado", "mover": "mover nó", "no": "edição do nó", "trecho": "edição do trecho",
	"planilha": "edição na planilha", "apagar": "apagar seleção", "dividir": "dividir trecho",
	"deslocar": "deslocar trecho", "cotas": "recalcular cotas", "topo": "base topográfica",
	"dimensionamento": "dimensionamento", "dados": "dados do projeto", "banco": "banco de dados",
	"cadastro": "cadastro / SIG", "dxf_rede": "importação de rede (DXF)",
}
const MAX_DESFAZER := 100


## Foto do projeto: tudo copiado, menos a topografia (que só é trocada por inteiro e
## por isso pode ser guardada por referência) e os resultados (idem).
func _foto() -> Dictionary:
	var p := {}
	for k in proj.keys():
		if k == "topo":
			continue
		var v = proj[k]
		p[k] = v.duplicate(true) if (v is Dictionary or v is Array) else v
	return {
		"p": p,
		"topo": proj.get("topo", {}).duplicate(true),
		"res": results.duplicate(true),
		"rv": resultados_validos,
		"ra": resultados_atuais,
	}


func _reiniciar_historico() -> void:
	undo_stack.clear()
	redo_stack.clear()
	_estado = _foto()
	if plan != null:
		_atualizar_menus()


## Chamado depois de cada alteração: guarda o estado anterior na pilha de desfazer.
func _registrar(acao: String) -> void:
	var novo := _foto()
	if _estado.is_empty():
		_estado = novo
		return
	if novo["p"] == _estado["p"] and novo["topo"] == _estado["topo"] and novo["res"] == _estado["res"]:
		_estado = novo
		return
	_estado["acao"] = acao
	undo_stack.append(_estado)
	while undo_stack.size() > MAX_DESFAZER:
		undo_stack.pop_front()
	redo_stack.clear()
	_estado = novo


func _dialogo_aberto() -> bool:
	return _tem_janela_visivel(self)


func _tem_janela_visivel(no: Node) -> bool:
	for filho in no.get_children():
		if filho is Window and filho.visible and filho.exclusive:
			return true
		if _tem_janela_visivel(filho):
			return true
	return false


func desfazer() -> void:
	if undo_stack.is_empty():
		set_status("Nada para desfazer.")
		return
	if _dialogo_aberto():
		return
	plan.cancelar()
	var alvo: Dictionary = undo_stack.pop_back()
	var acao := str(alvo.get("acao", ""))
	var atual := _foto()
	atual["acao"] = acao
	redo_stack.append(atual)
	_restaurar(alvo)
	set_status("Desfeito: %s.  (Ctrl+Y refaz)" % ROTULOS_ACAO.get(acao, acao))


func refazer() -> void:
	if redo_stack.is_empty():
		set_status("Nada para refazer.")
		return
	if _dialogo_aberto():
		return
	plan.cancelar()
	var alvo: Dictionary = redo_stack.pop_back()
	var acao := str(alvo.get("acao", ""))
	var atual := _foto()
	atual["acao"] = acao
	undo_stack.append(atual)
	_restaurar(alvo)
	set_status("Refeito: %s." % ROTULOS_ACAO.get(acao, acao))


func _restaurar(f: Dictionary) -> void:
	var topo_antigo = proj.get("topo", {})
	var mde_antigo = proj.get("mde", {})
	var dxf_atual = proj.get("dxf_exportacao")
	var p: Dictionary = f["p"].duplicate(true)
	if dxf_atual is Dictionary: p["dxf_exportacao"] = dxf_atual.duplicate(true)
	else: p.erase("dxf_exportacao")
	p["topo"] = f["topo"].duplicate(true)
	proj = p
	if topo_antigo != f["topo"]:
		topo.from_dict(proj["topo"])
		_carregar_mde_projeto()
	elif mde_antigo != proj.get("mde", {}):
		_carregar_mde_projeto()
	results = f["res"].duplicate(true)
	resultados_validos = bool(f["rv"])
	resultados_atuais = bool(f["ra"])
	_estado = f.duplicate(true)
	_estado.erase("acao")
	plan.limpar_selecao()
	plan.trechos_destaque.clear()
	plan.rastro = {}
	plan.set_imagem(str(proj.get("imagem", "")))
	dirty = true
	_update_title()
	plan.redesenhar()
	if view == "planilhas":
		_refresh_sheet(sheets.current_tab)
	_atualizar_menus()
	_atualizar_stale()


func _shortcut_input(ev: InputEvent) -> void:
	if not (ev is InputEventKey and ev.pressed and not ev.echo):
		return
	var foco := get_viewport().gui_get_focus_owner()
	if foco is LineEdit or foco is TextEdit or _dialogo_aberto():
		return
	if ev.is_command_or_control_pressed():
		if ev.keycode == KEY_Z:
			if ev.shift_pressed:
				refazer()
			else:
				desfazer()
			get_viewport().set_input_as_handled()
			return
		if ev.keycode == KEY_Y:
			refazer()
			get_viewport().set_input_as_handled()
			return
		var zoom_atalhos := {KEY_I: 30, KEY_O: 31, KEY_0: 32, KEY_U: 33, KEY_J: 34, KEY_P: 35, KEY_A: 36, KEY_R: 37}
		if zoom_atalhos.has(ev.keycode):
			if view == "tracado":
				_on_menu(int(zoom_atalhos[ev.keycode]))
			get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ configuração

func _default_opts() -> Dictionary:
	return {
		"painel_camadas": true, "largura_painel_camadas": 230, "barras_ferramentas": {"121": true, "122": true, "123": true, "125": true},
		"orto": false, "osnap": true,
		"mostra_grid": true, "mostra_imagem": true, "rotulo_no": true, "rotulo_trecho": true, "rotulo_resultado": true, "espessura": 2,
		"topo_desenho": 0, "topo_texto": false, "topo_legenda": true, "topo_leg_int": 5.0,
		"cor_principal": "ee7340", "cor_secundaria": "f5cf4c", "ruas_desenho": true, "cor_ruas": "339eb8",
		"pontos_desenho": true, "pontos_valor": true, "cor_pontos": "2673bf",
		"exp_rede": true, "exp_ruas": true, "exp_topo": true, "exp_malha": true, "exp_margem": true, "exp_pontos": true, "exp_escala": 1000.0, "dxf_ultima_pasta": "",
		"cota_modo": "int", "raio": 100.0, "precisao": 3, "rastro": true, "raio_pontos": 100.0,
		"grava_res": true, "prefixo": "CESG", "res_num": 0, "data_dir": "", "db_path": "", "classico": false, "recentes": [],
		"verificar_atualizacoes": true,
	}


func _carregar_config() -> void:
	var cf := ConfigFile.new()
	if cf.load(CFG) != OK:
		return
	for k in opts.keys():
		if cf.has_section_key("opts", k):
			opts[k] = cf.get_value("opts", k)


func salvar_config() -> void:
	opts["classico"] = classic
	var cf := ConfigFile.new()
	for k in opts.keys():
		cf.set_value("opts", k, opts[k])
	cf.save(CFG)


func _db_file() -> String:
	var p := str(opts.get("db_path", ""))
	return p if p != "" else DB_PADRAO


func db_path_exibicao() -> String:
	return ProjectSettings.globalize_path(_db_file())


func aplicar_banco(novo: Dictionary) -> void:
	db = novo
	if not Db.salvar(_db_file(), db):
		set_status("Não foi possível gravar o banco em %s." % db_path_exibicao())
	else:
		set_status("Banco de itens de custo atualizado.")
	on_changed("banco")


func _data_dir() -> String:
	var d := str(opts.get("data_dir", ""))
	if d != "" and DirAccess.dir_exists_absolute(d):
		return d
	if current_path != "":
		return current_path.get_base_dir()
	return OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)


# ------------------------------------------------------------------ interface

func _build_ui() -> void:
	bg_panel = PanelContainer.new()
	bg_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	bg_panel.add_child(v)
	v.add_child(_build_menu())
	v.add_child(_build_toolbar())
	var stack := Control.new()
	stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.clip_contents = true
	workspace_split = HSplitContainer.new()
	workspace_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	workspace_split.split_offset = clampi(int(opts.get("largura_painel_camadas", 230)), 190, 600)
	workspace_split.dragged.connect(_on_workspace_split_dragged)
	v.add_child(workspace_split)
	layer_panel = _build_layer_panel()
	layer_panel.visible = bool(opts.get("painel_camadas", true))
	workspace_split.add_child(layer_panel)
	workspace_split.add_child(stack)
	plan = PlanView.new()
	plan.main = self
	plan.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plan.cursor_moved.connect(_on_cursor)
	stack.add_child(plan)
	sheets_box = VBoxContainer.new()
	sheets_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheets_box.add_theme_constant_override("separation", 0)
	sheets_box.visible = false
	stack.add_child(sheets_box)
	sheets_box.add_child(_build_barra_planilhas())
	sheets = TabContainer.new()
	sheets.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sheets.tabs_position = TabContainer.POSITION_BOTTOM
	sheets_box.add_child(sheets)
	var specs := {"trechos": SH_TRECHOS, "nos": SH_NOS, "dimens": SH_DIMENS, "quant": SH_QUANT, "res": SH_RES, "orc": SH_ORC, "obs": SH_OBS, "orc_resumo": SH_ORC_RESUMO}
	for sh in SHEETS:
		var gt := GridTable.new()
		gt.name = str(sh[0])
		gt.setup(specs[sh[0]])
		gt.choices_fn = Callable(self, "_choices")
		var key: String = sh[0]
		gt.set_congeladas(int(COLUNAS_FIXAS.get(key, 0)))


		gt.cells_changed.connect(func (ch): Callable(self, "_on_sheet_cells").call_deferred(key, ch))
		if key == "obs":
			gt.row_activated.connect(_on_observation_row_activated)
		if key in ["res", "obs", "orc"]:
			gt.tint_readonly = false
		if key == "obs":
			var painel := VBoxContainer.new()
			painel.name = "Observacoes"
			sheets.add_child(painel)
			painel.add_child(_barra_obs())
			gt.size_flags_vertical = Control.SIZE_EXPAND_FILL
			painel.add_child(gt)
		else:
			sheets.add_child(gt)
		sheets.set_tab_title(sheets.get_tab_count() - 1, str(sh[1]))
		tables[key] = gt
	sheets.tab_changed.connect(_on_sheet_tab_changed)
	v.add_child(_build_statusbar())
	_build_layer_properties()

	file_dialog = FileDialog.new()
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.use_native_dialog = true
	file_dialog.size = Vector2i(900, 560)
	file_dialog.file_selected.connect(_on_file_selected)
	file_dialog.dir_selected.connect(_on_file_selected)
	add_child(file_dialog)

	confirm_dialog = ConfirmationDialog.new()
	confirm_dialog.title = "Alterações não salvas"
	confirm_dialog.dialog_text = "O projeto atual tem alterações não salvas.\nDeseja descartá-las?"
	confirm_dialog.ok_button_text = "Descartar"
	confirm_dialog.cancel_button_text = "Cancelar"
	confirm_dialog.confirmed.connect(func(): _do_action(confirm_action))
	add_child(confirm_dialog)

	close_dialog = ConfirmationDialog.new()
	close_dialog.title = "Fechar o OpenEsg"
	close_dialog.dialog_text = "Deseja salvar o traçado antes de fechar?"
	close_dialog.ok_button_text = "Salvar"
	close_dialog.cancel_button_text = "Cancelar"
	close_dialog.add_button("Sair sem salvar", false, "sem_salvar")
	close_dialog.confirmed.connect(_salvar_e_fechar)
	close_dialog.custom_action.connect(func (acao: String):
		if acao == "sem_salvar":
			_finalizar_fechamento())
	add_child(close_dialog)

	apagar_dialog = ConfirmationDialog.new()
	apagar_dialog.title = "Apagar"
	apagar_dialog.ok_button_text = "Apagar"
	apagar_dialog.cancel_button_text = "Cancelar"
	apagar_dialog.confirmed.connect(func():
		if not apagar_pendente.is_empty():
			executar_apagar(apagar_pendente["trechos"], apagar_pendente["nos"])
		apagar_pendente = {})
	apagar_dialog.canceled.connect(func():
		apagar_pendente = {}
		set_status("Nada foi apagado."))
	add_child(apagar_dialog)
	atu_pergunta = ConfirmationDialog.new()
	atu_pergunta.name = "PerguntaAtualizacao"
	atu_pergunta.title = "Nova versão disponível"
	atu_pergunta.ok_button_text = "Atualizar agora"
	atu_pergunta.cancel_button_text = "Depois"
	atu_pergunta.confirmed.connect(func(): instalar_atualizacao(atu_info))
	add_child(atu_pergunta)
	atu_fim = ConfirmationDialog.new()
	atu_fim.name = "AtualizacaoInstalada"
	atu_fim.title = "Atualização instalada"
	atu_fim.ok_button_text = "Reiniciar agora"
	atu_fim.cancel_button_text = "Depois"
	atu_fim.confirmed.connect(func(): _ask_discard("reiniciar"))
	add_child(atu_fim)
	atu_erro = AcceptDialog.new()
	atu_erro.name = "AtualizacaoErro"
	atu_erro.title = "Atualização"
	atu_erro.add_button("Abrir a página de downloads", true, "pagina")
	atu_erro.custom_action.connect(func(_a): OS.shell_open(atu_pagina); atu_erro.hide())
	add_child(atu_erro)
	atu_timer = Timer.new()
	atu_timer.wait_time = 0.5
	atu_timer.timeout.connect(_progresso_atualizacao)
	add_child(atu_timer)


func _menu(mb: MenuBar, titulo: String, itens: Array) -> PopupMenu:
	var pm := PopupMenu.new()
	pm.name = titulo
	_preencher_menu(pm, itens)
	pm.id_pressed.connect(_on_menu)
	mb.add_child(pm)
	menus[titulo] = pm
	return pm


func _preencher_menu(pm: PopupMenu, itens: Array) -> void:
	for it in itens:
		if it.is_empty():
			pm.add_separator()
		elif it[0] == "sub":
			var sub := PopupMenu.new()
			sub.name = str(it[1])
			_preencher_menu(sub, it[2])
			sub.id_pressed.connect(_on_menu)
			pm.add_submenu_node_item(str(it[1]), sub)
			menus[str(it[1])] = sub
		elif it[0] == "chk":
			pm.add_check_item(str(it[1]), int(it[2]), int(it[3]) if it.size() > 3 else 0)
			menu_of[int(it[2])] = pm
		else:
			pm.add_item(str(it[0]), int(it[1]), int(it[2]) if it.size() > 2 else 0)
			menu_of[int(it[1])] = pm


func _build_menu() -> Control:
	var mb := MenuBar.new()
	mb.flat = true
	_menu(mb, "Arquivo", [["Novo projeto", 0, KEY_MASK_CTRL | KEY_N], ["Novo projeto com imagem...", 1], ["Abrir projeto...", 2], ["sub", "Projetos recentes", []], [], ["Salvar projeto", 7, KEY_F2], ["Salvar projeto como...", 8], ["Propriedades do projeto...", 16], [], ["Pasta de dados...", 14], [], ["Fechar projeto", 19, KEY_MASK_CTRL | KEY_Q]])
	_menu(mb, "Exibir", [["sub", "Mapa temático", Mapa.menu()], ["sub", "Ajustes da visualização", [["Configurar área de trabalho...", 20], ["Estilo do traçado da rede...", 21, KEY_MASK_CTRL | KEY_L], ["Exibição", 22, KEY_MASK_CTRL | KEY_X], ["chk", "Visual clássico", 28]]], ["sub", "Navegação", [["Zoom padrão", 32, KEY_MASK_CTRL | KEY_0], ["Voltar ao zoom anterior", 33, KEY_MASK_CTRL | KEY_U], ["Redesenhar visualização", 37, KEY_MASK_CTRL | KEY_R]]], ["Localizar elemento", 26, KEY_F5], ["Localizar próximo elemento", 27, KEY_F3], [], ["chk", "Orto (horizontal/vertical)", 38, KEY_F9], ["chk", "Osnap (captura magnética)", 39, KEY_F10], [], ["chk", "Painel de camadas", 120], ["sub", "Barras de ferramentas", [["chk", "Visualização", 123], ["chk", "Edição", 122], ["chk", "Arquivo", 121], ["chk", "Acesso rápido", 125]]]])
	_menu(mb, "Camadas", [["sub", "Adicionar camada", [["Arruamento e quadras (DXF, GPKG, SHP)...", 4], ["Curvas de nível (DXF, GPKG, SHP)...", 3], ["Pontos cotados (DXF, GPKG, SHP)...", 5], ["Outras - somente consulta (DXF, GPKG, SHP)...", 131], ["MDE do terreno dos PVs (GeoTIFF)...", 132], ["Interferências (GeoJSON)...", 93], ["Bacias contribuintes (GeoJSON)...", 92]]], ["sub", "Visibilidade das camadas", [["Mostrar todas", 133], ["Ocultar todas", 134]]], ["Remover camadas topográficas e MDE", 6]])
	menus["Camadas"].add_item("Restaurar ordem original", 137)
	_menu(mb, "Rede", [["Verificar rede...", 145],
		["sub", "Editar seleção", [["Propriedades em lote...", 146], ["Unir dois trechos...", 147], ["Inverter sentido...", 148], ["Alinhar nós...", 149]]], ["Voltar ao traçado da rede", 40, KEY_MASK_CTRL | KEY_T], ["Importar rede (GeoJSON)...", 96], ["Importar rede (DXF)...", 98], [], ["Importar ligações (CSV)...", 90]])
	_menu(mb, "Cálculos", [["sub", "Cotas do terreno", [["Configurar interpolação de CT...", 23, KEY_MASK_CTRL | KEY_S], ["Fixar coordenadas e cotas", 44, KEY_F6], ["Fixar cota do ponto mais próximo", 45, KEY_F7], ["Interpolar cotas nas curvas de nível", 46, KEY_F8], ["Recalcular cotas", 47]]], ["sub", "Dimensionamento e resultados", [["Dimensionar rede...", 42, KEY_MASK_CTRL | KEY_D], ["Planilhas", 41, KEY_MASK_CTRL | KEY_E], ["Planilha de observações", 43], ["Resumo executivo...", 150], ["sub", "Arquivo .RES", [["chk", "Gerar arquivo de resultados (.RES)", 24], ["Prefixo dos arquivos .RES...", 25]]]]]])
	_menu(mb, "Saídas", [["Comparar padrões gráficos...", 151], [], ["Exportar planta para DXF...", 9], ["sub", "Planilhas", [["Exportar planilha", 10], ["Exportar todas as planilhas (XLSX)...", 18]]], ["sub", "Relatórios", [["Balanço de contribuições", 97], ["Exportar memorial (TXT/PDF)...", 11], ["Exportar relatório de ligações (CSV)...", 91]]], ["sub", "Dados geográficos", [["Exportar rede para GeoJSON...", 95], ["Exportar rede para GeoPackage...", 99], ["Exportar interferências para GeoJSON...", 94]]], [], ["Imprimir", 12], ["Visualizar impressão", 13]])
	_menu(mb, "Banco de dados", [["Abrir cadastro de materiais, tubos, PVs e demais itens...", 60], [], ["Selecionar arquivo do banco...", 15], ["Usar banco de dados padrão", 17]])
	_menu(mb, "Ajuda", [["Conteúdo", 70, KEY_F1], ["Como usar?", 71], ["Créditos", 72], [], ["Registro de erros.", 73], [],
		["Verificar atualizações…", 74], ["chk", "Verificar atualizações ao abrir", 75]])
	menus["Ajuda"].set_item_checked(menus["Ajuda"].get_item_index(75), bool(opts.get("verificar_atualizacoes", true)))

	menus["Projeto"] = menus["Arquivo"]
	menus["Camada"] = menus["Camadas"]
	menus["Resultados"] = menus["Arquivo .RES"]

	menus["Opções"] = menus["Exibir"]
	var temas: PopupMenu = menus["Mapa temático"]
	for idx in temas.item_count:
		temas.set_item_as_radio_checkable(idx, true)
	temas.set_item_checked(0, true)
	var pm: PopupMenu = menus["Exibir"]
	var sub: PopupMenu = menus["Resultados"]
	sub.set_item_checked(sub.get_item_index(24), bool(opts.get("grava_res", true)))
	var menu_visualizacao: PopupMenu = menu_of[28]
	menu_visualizacao.set_item_checked(menu_visualizacao.get_item_index(28), classic)
	pm.set_item_checked(pm.get_item_index(120), bool(opts.get("painel_camadas", true)))
	var tbm: PopupMenu = menus["Barras de ferramentas"]
	for id in [121, 122, 123, 125]:
		var enabled := bool(opts.get("barras_ferramentas", {}).get(str(id), true))
		tbm.set_item_checked(tbm.get_item_index(id), enabled)
	_atualizar_recentes()
	var wrap := MarginContainer.new()
	wrap.add_theme_constant_override("margin_left", 4)
	wrap.add_child(mb)
	return wrap

func _build_toolbar() -> Control:
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 6)
	m.add_theme_constant_override("margin_top", 2)
	m.add_theme_constant_override("margin_bottom", 4)
	toolbar_scroll = ScrollContainer.new()
	toolbar_scroll.name = "BarraFerramentasRolavel"
	toolbar_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar_scroll.custom_minimum_size = Vector2(0, 38)
	toolbar_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	toolbar_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	m.add_child(toolbar_scroll)
	var h := HBoxContainer.new()
	h.name = "GruposFerramentas"
	h.add_theme_constant_override("separation", 5)
	toolbar_scroll.add_child(h)
	var grupos := {
		121: [["novo", 0, "Criar novo projeto (Ctrl+N)"], ["abre", 2, "Abrir projeto"], ["salva", 7, "Salvar projeto (F2)"]],
		122: [["desfazer", 80, "Desfazer última edição (Ctrl+Z)"], ["refazer", 81, "Refazer edição (Ctrl+Y)"], ["apaga", 50, "Apagar seleção (Delete)"], ["desmarca", 51, "Limpar seleção"], ["seleciona", 55, "Selecionar todos os elementos"], ["desloca", 52, "Deslocar trecho selecionado"], ["divide", 53, "Dividir trecho"]],
		123: [["zoom_mais", 30, "Aumentar zoom (Ctrl+I)"], ["zoom_menos", 31, "Reduzir zoom (Ctrl+O)"], ["janela", 34, "Zoom por janela (Ctrl+J)"], ["pan", 35, "Mover visualização - Pan (Ctrl+P)"], ["zoom_max", 36, "Ajustar à extensão (Ctrl+A)"]],
		125: [["verificar", 145, "Verificar rede antes do dimensionamento"], ["calculo", 42, "Abrir dimensionamento (Ctrl+D)"], ["planilhas", 41, "Abrir planilhas de resultados e orçamento (Ctrl+E)"], ["ruas", 4, "Adicionar camada de arruamento e quadras"], ["curvas", 3, "Adicionar camada de curvas de nível"], ["pontos", 5, "Adicionar camada de pontos cotados"], ["mde", 132, "Adicionar um MDE do terreno (GeoTIFF)"], ["perfil", 54, "Abrir perfil longitudinal e exportar perfil"], ["dxf", 9, "Exportar planta em DXF"], ["obs", 43, "Abrir relatório de observações do dimensionamento"], ["tracado", 40, "Voltar ao traçado da rede"], ["loc", 26, "Localizar elemento (F5)"]]
	}
	for gid in grupos:
		var gh := HBoxContainer.new()
		gh.add_theme_constant_override("separation", 1)
		if not h.get_child_count() == 0:
			var sep := VSeparator.new()
			sep.custom_minimum_size = Vector2(8, 22)
			var sep_line := StyleBoxLine.new()
			sep_line.color = pal.get("border", Color("c9d3de"))
			sep_line.thickness = 2
			sep_line.vertical = true
			sep.add_theme_stylebox_override("separator", sep_line)
			gh.add_child(sep)
		h.add_child(gh)
		toolbar_groups[gid] = gh
		gh.visible = bool(opts.get("barras_ferramentas", {}).get(str(gid), true))
		for it in grupos[gid]:
			var b := Button.new()
			b.custom_minimum_size = Vector2(68 if str(it[0]) == "tracado" else (46 if str(it[0]) in ["mde", "obs", "dxf", "loc"] else 32), 30)
			b.tooltip_text = it[2]
			b.focus_mode = Control.FOCUS_NONE
			var icon_id: String = it[0]
			if icon_id == "verificar":
				b.text = "Verificar"
			elif icon_id == "dxf":
				var rotulo := Label.new()
				rotulo.text = "DXF"
				rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
				rotulo.add_theme_font_size_override("font_size", 11)
				rotulo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
				rotulo.offset_top = -15
				rotulo.offset_bottom = -1
				b.add_child(rotulo)
				var seta := Control.new()
				seta.mouse_filter = Control.MOUSE_FILTER_IGNORE
				seta.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
				seta.offset_top = 2
				seta.offset_bottom = 11
				seta.draw.connect(func ():
					var centro := seta.size.x / 2.0
					var cor: Color = pal.get("text", Color.BLACK)
					seta.draw_line(Vector2(centro - 9, 4), Vector2(centro + 8, 4), cor, 1.5, true)
					seta.draw_polyline(PackedVector2Array([Vector2(centro + 4, 1), Vector2(centro + 8, 4), Vector2(centro + 4, 7)]), cor, 1.5, true))
				b.add_child(seta)
			elif icon_id in ["mde", "obs", "tracado", "loc"]:
				b.text = {"mde": "MDE", "obs": "OBS", "tracado": "Traçado", "loc": "LOC"}[icon_id]
			else:
				var ic := Control.new()
				ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
				ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				ic.offset_left = 5
				ic.offset_top = 4
				ic.offset_right = -5
				ic.offset_bottom = -4
				ic.draw.connect(func (): Icons.desenhar(ic, icon_id, ic.size, pal.get("text", Color.BLACK)))
				b.add_child(ic)
			var id: int = it[1]
			b.pressed.connect(func (): _on_menu(id))
			gh.add_child(b)
			tool_btns[id] = b
	_atualizar_separadores_toolbar()
	return m

func _build_layer_panel() -> Control:
	var panel := PanelContainer.new()
	panel.name = "PainelCamadas"
	panel.custom_minimum_size = Vector2(190, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)
	var heading := HBoxContainer.new()
	box.add_child(heading)
	var title := Label.new()
	title.text = "Camadas"
	title.add_theme_font_size_override("font_size", 15)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	var close_button := Button.new()
	close_button.text = "×"
	close_button.tooltip_text = "Fechar painel de camadas"
	close_button.custom_minimum_size = Vector2(28, 26)
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(func (): _set_layer_panel_visible(false))
	heading.add_child(close_button)
	var hint := Label.new()
	hint.text = "Botão direito: zoom, estilo e ações"
	hint.add_theme_font_size_override("font_size", 10)
	box.add_child(hint)
	layer_filter = LineEdit.new()
	layer_filter.name = "FiltroCamadas"
	layer_filter.placeholder_text = "Filtrar camadas..."
	layer_filter.clear_button_enabled = true
	layer_filter.text_changed.connect(func (_texto: String): _refresh_layer_tree())
	box.add_child(layer_filter)
	layer_empty_hint = Label.new()
	layer_empty_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layer_empty_hint.add_theme_font_size_override("font_size", 11)
	layer_empty_hint.visible = false
	box.add_child(layer_empty_hint)
	layer_tree = Tree.new()
	layer_tree.name = "ListaCamadas"
	layer_tree.hide_root = true
	layer_tree.columns = 2
	layer_tree.set_column_title(0, "")
	layer_tree.set_column_title(1, "")
	layer_tree.set_column_expand(0, false)
	layer_tree.set_column_custom_minimum_width(0, 25)
	layer_tree.set_column_expand(1, true)
	layer_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layer_tree.item_edited.connect(_on_layer_item_edited)
	layer_tree.gui_input.connect(_on_layer_tree_input)
	layer_tree.set_drag_forwarding(Callable(self, "_get_layer_drag_data"), Callable(self, "_can_drop_layer_data"), Callable(self, "_drop_layer_data"))
	layer_tree.tooltip_text = "Arraste uma camada para alterar sua ordem visual. O MDE permanece na base."
	box.add_child(layer_tree)
	layer_popup = PopupMenu.new()
	layer_popup.id_pressed.connect(_on_layer_context)
	add_child(layer_popup)
	layer_remove_dialog = ConfirmationDialog.new()
	layer_remove_dialog.title = "Remover camada de consulta"
	layer_remove_dialog.ok_button_text = "Remover"
	layer_remove_dialog.cancel_button_text = "Cancelar"
	layer_remove_dialog.confirmed.connect(_confirmar_remocao_outra)
	add_child(layer_remove_dialog)
	layer_rename_dialog = ConfirmationDialog.new()
	layer_rename_dialog.title = "Renomear camada de consulta"
	layer_rename_dialog.dialog_text = "Novo nome da camada:"
	layer_rename_dialog.ok_button_text = "Aplicar"
	layer_rename_dialog.cancel_button_text = "Cancelar"
	layer_rename_edit = LineEdit.new()
	layer_rename_edit.placeholder_text = "Nome da camada"
	layer_rename_edit.custom_minimum_size = Vector2(340, 0)
	layer_rename_dialog.add_child(layer_rename_edit)
	layer_rename_dialog.confirmed.connect(_confirmar_renomeacao_outra)
	add_child(layer_rename_dialog)
	return panel


func _atualizar_separadores_toolbar() -> void:
	var grupo_anterior_visivel := false
	for id in [121, 122, 123, 125]:
		var grupo: HBoxContainer = toolbar_groups.get(id)
		if grupo == null:
			continue
		for filho in grupo.get_children():
			if filho is VSeparator:
				filho.visible = grupo.visible and grupo_anterior_visivel
		if grupo.visible:
			grupo_anterior_visivel = true


func _layer_specs() -> Array:
	var out: Array = []
	if not proj.get("trechos", []).is_empty():
		out.append(["trechos", "Trechos da rede"])
	if not proj.get("nodes", []).is_empty():
		out.append(["nos", "Nós e PVs"])
	if not topo.ruas.is_empty():
		out.append(["ruas", "Arruamento"])
	if not topo.curvas.is_empty():
		out.append(["curvas", "Curvas de nível"])
	if not topo.pontos.is_empty():
		out.append(["pontos", "Pontos cotados"])
	if topo.mde != null:
		out.append(["mde", "MDE: " + str(proj.get("mde", {}).get("nome", "GeoTIFF"))])
	if not proj.get("bacias", []).is_empty():
		out.append(["bacias", "Bacias"])
	if not proj.get("ligacoes", []).is_empty():
		out.append(["ligacoes", "Ligações"])
	var interf: Dictionary = proj.get("interferencias", {})
	for camada in interf.get("camadas", []):
		out.append(["interferencia:" + str(camada), "Interferência: " + str(camada)])
	for camada in proj.get("outras", []):
		out.append(["outra:" + str(camada.get("id", camada.get("nome", "Camada"))), str(camada.get("nome", "Camada"))])
	return _ordenar_specs_camadas(out)


func _ordenar_specs_camadas(specs: Array) -> Array:
	var por_chave: Dictionary = {}
	for spec in specs:
		por_chave[str(spec[0])] = spec
	var padrao: Array = []
	for key in ["nos", "trechos", "ligacoes"]:
		if por_chave.has(key):
			padrao.append(por_chave[key])
	for prefixo in ["outra:", "interferencia:"]:
		for i in range(specs.size() - 1, -1, -1):
			var spec: Array = specs[i]
			if str(spec[0]).begins_with(prefixo):
				padrao.append(spec)
	for key in ["bacias", "pontos", "ruas", "curvas", "mde"]:
		if por_chave.has(key):
			padrao.append(por_chave[key])
	var chaves_padrao: Dictionary = {}
	for spec in padrao:
		chaves_padrao[str(spec[0])] = true
	for spec in specs:
		if not chaves_padrao.has(str(spec[0])):
			padrao.append(spec)
			chaves_padrao[str(spec[0])] = true
	var salvas: Array = proj.get("ordem_camadas", [])
	if salvas.is_empty():
		return padrao
	var ordenadas: Array = []
	var adicionadas: Dictionary = {}
	for key in salvas:
		var k := str(key)
		if por_chave.has(k) and not adicionadas.has(k):
			ordenadas.append(por_chave[k])
			adicionadas[k] = true
	for spec in padrao:
		var chave_nova := str(spec[0])
		if not adicionadas.has(chave_nova):
			ordenadas.append(spec)
			adicionadas[chave_nova] = true
	return ordenadas


func _indice_camada(key: String) -> int:
	var specs := _layer_specs()
	for i in specs.size():
		if str(specs[i][0]) == key:
			return i
	return -1


func _camadas_ordem_desenho() -> Array:
	var ordem: Array = _layer_specs().duplicate()
	ordem.reverse()
	return ordem


func _mover_camada(key: String, direcao: int) -> bool:
	if key == "mde":
		return false
	var specs := _layer_specs()
	var atual := _indice_camada(key)
	var destino := atual + direcao
	if atual < 0 or destino < 0 or destino >= specs.size():
		return false
	if str(specs[destino][0]) == "mde":
		return false
	return _mover_camada_para_indice(key, destino)


func _mover_camada_para_indice(key: String, indice_destino: int) -> bool:
	if key == "mde":
		return false
	var specs := _layer_specs()
	var atual := _indice_camada(key)
	if atual < 0:
		return false
	var ordem: Array = []
	for spec in specs:
		ordem.append(str(spec[0]))
	ordem.remove_at(atual)
	var indice_mde := ordem.find("mde")
	var maximo := indice_mde if indice_mde >= 0 else ordem.size()
	var destino := clampi(indice_destino, 0, maximo)
	ordem.insert(destino, key)
	if ordem == specs.map(func (spec): return str(spec[0])):
		return false
	proj["ordem_camadas"] = ordem
	on_changed("visual")
	set_status("Ordem das camadas atualizada.")
	return true


func _restaurar_ordem_camadas() -> bool:
	if not proj.has("ordem_camadas"):
		set_status("As camadas ja estao na ordem padrao.")
		return false
	proj.erase("ordem_camadas")
	on_changed("visual")
	set_status("Ordem padrao das camadas restaurada.")
	return true


func _get_layer_drag_data(position: Vector2) -> Variant:
	var item := layer_tree.get_item_at_position(position)
	if item == null:
		return null
	var key := str(item.get_metadata(0))
	if key == "" or key == "mde":
		return null
	layer_tree.set_selected(item, 1)
	var preview := Label.new()
	preview.text = item.get_text(1)
	preview.add_theme_color_override("font_color", Color("#183b56"))
	preview.add_theme_stylebox_override("normal", StyleBoxFlat.new())
	layer_tree.set_drag_preview(preview)
	return {"layer_key": key}


func _can_drop_layer_data(position: Vector2, data: Variant) -> bool:
	if not data is Dictionary or not data.has("layer_key"):
		return false
	var source := str(data["layer_key"])
	if source == "" or source == "mde":
		return false
	var alvo := layer_tree.get_item_at_position(position)
	if alvo == null:
		layer_tree.drop_mode_flags = Tree.DROP_MODE_INBETWEEN
		return true
	var key_alvo := str(alvo.get_metadata(0))
	if key_alvo == "mde" or key_alvo == source:
		return false
	layer_tree.drop_mode_flags = Tree.DROP_MODE_INBETWEEN
	return true


func _drop_layer_data(position: Vector2, data: Variant) -> void:
	if not data is Dictionary or not data.has("layer_key"):
		return
	var source := str(data["layer_key"])
	var specs := _layer_specs()
	var alvo := layer_tree.get_item_at_position(position)
	var indice_destino := specs.size()
	if alvo != null:
		var key_alvo := str(alvo.get_metadata(0))
		if key_alvo == "mde" or key_alvo == source:
			return
		var secao := layer_tree.get_drop_section_at_position(position)
		_mover_camada_para_alvo(source, key_alvo, secao > 0)
	else:
		_mover_camada_para_indice(source, indice_destino)


func _mover_camada_para_alvo(key: String, alvo_key: String, abaixo: bool) -> bool:
	var indice_alvo := _indice_camada(alvo_key)
	if indice_alvo < 0 or alvo_key == "mde" or key == alvo_key:
		return false
	return _mover_camada_para_indice(key, indice_alvo + (1 if abaixo else 0))


func _set_layer_panel_visible(show_panel: bool) -> void:



	layer_panel.visible = show_panel and view != "planilhas"
	var pm: PopupMenu = menus.get("Exibir")
	if pm != null:
		var index := pm.get_item_index(120)
		if index >= 0:
			pm.set_item_checked(index, show_panel)
	opts["painel_camadas"] = show_panel
	salvar_config()


func _on_workspace_split_dragged(offset: int) -> void:
	opts["largura_painel_camadas"] = clampi(offset, 190, 600)
	salvar_config()


func _definir_visibilidade_todas_camadas(visivel: bool) -> void:
	var specs := _layer_specs()
	if specs.is_empty():
		set_status("Nenhuma camada carregada.")
		return
	var all: Dictionary = proj.get("camadas", {})
	for spec in specs:
		var key := str(spec[0])
		var state: Dictionary = all.get(key, {})
		state["visivel"] = visivel
		all[key] = state
	proj["camadas"] = all
	on_changed("visual")
	set_status("Todas as camadas estão %s." % ("visíveis" if visivel else "ocultas"))


func _layer_state(key: String) -> Dictionary:
	var all: Dictionary = proj.get("camadas", {})
	var state: Dictionary = all.get(key, {})
	return state


func _layer_visible(key: String) -> bool:
	return bool(_layer_state(key).get("visivel", true))


func _layer_color(key: String, fallback: Color) -> Color:
	var hex := str(_layer_state(key).get("cor", ""))
	if hex.is_valid_html_color():
		return Color.from_string(hex, fallback)
	return fallback


func _layer_font(key: String) -> Font:
	var family := str(_layer_state(key).get("fonte", ""))
	if family == "":
		return get_theme_default_font()
	if not layer_fonts.has(family):
		var font := SystemFont.new()
		font.font_names = PackedStringArray([family, "Arial", "DejaVu Sans", "Liberation Sans", "sans-serif"])
		layer_fonts[family] = font
	return layer_fonts[family]


func _cor_opcao(nome: String, fallback: Color) -> Color:
	var valor = opts.get(nome, fallback)
	if valor is Color:
		return valor
	var html := str(valor)
	if html != "" and not html.begins_with("#"):
		html = "#" + html
	return Color.from_string(html, fallback) if html.is_valid_html_color() else fallback


func _cor_padrao_camada(key: String) -> Color:
	var fallback := Color("#8159a8")
	match key:
		"trechos", "nos":
			fallback = Color(0.12, 0.25, 0.75)
		"ruas":
			fallback = _cor_opcao("cor_ruas", Color("#339eb8"))
		"curvas":
			fallback = _cor_opcao("cor_principal", Color("#ee7340"))
		"pontos":
			fallback = _cor_opcao("cor_pontos", Color("#2673bf"))
		"bacias":
			fallback = Color(0.2, 0.6, 0.3, 0.9)
		"ligacoes":
			fallback = Color(0.2, 0.5, 0.2)
		"mde":
			fallback = Color("#8996a3")
		_:
			if key.begins_with("interferencia:"):
				var cores := [Color(0.0, 0.55, 0.85), Color(0.15, 0.6, 0.25), Color(0.75, 0.3, 0.75), Color(0.85, 0.5, 0.0), Color(0.45, 0.45, 0.45)]
				var nomes: Array = proj.get("interferencias", {}).get("camadas", [])
				var pos := nomes.find(key.trim_prefix("interferencia:"))
				fallback = cores[maxi(pos, 0) % cores.size()]
	return _layer_color(key, fallback)


func _icone_cor_camada(cor: Color) -> Texture2D:
	var imagem := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	imagem.fill(Color(0, 0, 0, 0))
	imagem.fill_rect(Rect2i(1, 1, 14, 14), Color("#596579"))
	imagem.fill_rect(Rect2i(3, 3, 10, 10), cor)
	return ImageTexture.create_from_image(imagem)


func _refresh_layer_tree() -> void:
	if layer_tree == null:
		return
	layer_tree.clear()
	var root := layer_tree.create_item()
	var specs := _layer_specs()
	var filtro := layer_filter.text.strip_edges().to_lower() if layer_filter != null else ""
	var visiveis := 0
	for spec in specs:
		var key := str(spec[0])
		var nome := str(spec[1])
		if filtro != "" and not nome.to_lower().contains(filtro) and not key.to_lower().contains(filtro):
			continue
		var item := layer_tree.create_item(root)
		item.set_text(1, nome)
		item.set_metadata(0, key)
		item.set_metadata(1, key)
		item.set_cell_mode(0, TreeItem.CELL_MODE_CHECK)
		item.set_editable(0, true)
		item.set_checked(0, _layer_visible(key))
		var cor := _cor_padrao_camada(key)
		item.set_icon(1, _icone_cor_camada(cor))
		item.set_icon_max_width(1, 16)
		item.set_tooltip_text(1, "Visibilidade apenas da visualização; os dados continuam disponíveis para o cálculo.")
		visiveis += 1
	if layer_empty_hint != null:
		layer_empty_hint.visible = visiveis == 0
		layer_empty_hint.text = "Nenhuma camada carregada." if specs.is_empty() else "Nenhuma camada encontrada."


func _on_layer_item_edited() -> void:
	var item := layer_tree.get_edited()
	if item == null or layer_tree.get_edited_column() != 0:
		return
	var key := str(item.get_metadata(0))
	var all: Dictionary = proj.get("camadas", {})
	var state: Dictionary = all.get(key, {})
	state["visivel"] = item.is_checked(0)
	all[key] = state
	proj["camadas"] = all
	on_changed("visual")


func _on_layer_tree_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		var item := layer_tree.get_item_at_position(event.position)
		if item != null:
			layer_tree.set_selected(item, 0)
			layer_props_key = str(item.get_metadata(0))
			_atualizar_menu_contextual_camada(layer_props_key)
			layer_popup.position = Vector2i(get_global_mouse_position())
			layer_popup.popup()
			layer_tree.accept_event()


func _on_layer_context(id: int) -> void:
	if id == 129:
		plan.zoom_na_camada(layer_props_key)
	elif id == 131:
		var nome := _nome_camada_consulta(layer_props_key)
		layer_remove_dialog.title = _titulo_remocao_camada(layer_props_key)
		layer_remove_dialog.dialog_text = "Remover “%s” deste projeto? O arquivo original não será apagado." % nome
		layer_remove_dialog.popup_centered()
	elif id == 132:
		layer_rename_edit.text = _nome_camada_consulta(layer_props_key)
		layer_rename_edit.select_all()
		layer_rename_dialog.popup_centered()
	elif id == 130:
		_open_layer_properties(layer_props_key)
	elif id == 135:
		_mover_camada(layer_props_key, -1)
	elif id == 136:
		_mover_camada(layer_props_key, 1)


func _atualizar_menu_contextual_camada(key: String) -> void:
	layer_popup.clear()
	layer_popup.add_item("Zoom para camada", 129)
	layer_popup.add_separator()
	if key.begins_with("outra:") or key.begins_with("interferencia:"):
		layer_popup.add_item("Renomear camada...", 132)
		layer_popup.add_item("Remover camada...", 131)
	if key != "mde":
		layer_popup.add_separator()
		layer_popup.add_item("Mover para cima", 135)
		layer_popup.add_item("Mover para baixo", 136)
		var specs := _layer_specs()
		var posicao := _indice_camada(key)
		var indice := layer_popup.get_item_index(135)
		layer_popup.set_item_disabled(indice, posicao <= 0)
		indice = layer_popup.get_item_index(136)
		var destino_baixo_tem_mde := posicao >= 0 and posicao + 1 < specs.size() and str(specs[posicao + 1][0]) == "mde"
		layer_popup.set_item_disabled(indice, posicao < 0 or posicao >= specs.size() - 1 or destino_baixo_tem_mde)
	layer_popup.add_item("Propriedades...", 130)


func _nome_outra_camada(key: String) -> String:
	if not key.begins_with("outra:"):
		return ""
	var ident := key.trim_prefix("outra:")
	for camada in proj.get("outras", []):
		if str(camada.get("id", camada.get("nome", "Camada"))) == ident:
			return str(camada.get("nome", "Camada"))
	return ""


func _nome_camada_consulta(key: String) -> String:
	if key.begins_with("interferencia:"):
		return key.trim_prefix("interferencia:")
	return _nome_outra_camada(key)


func _titulo_remocao_camada(key: String) -> String:
	if key.begins_with("interferencia:"):
		return "Remover camada de interfer" + String.chr(234) + "ncia"
	if key.begins_with("outra:"):
		return "Remover camada de consulta"
	return "Remover camada"


func _confirmar_renomeacao_outra() -> void:
	_renomear_outra_camada(layer_props_key, layer_rename_edit.text)


func _renomear_outra_camada(key: String, novo_nome: String) -> bool:
	if key.begins_with("interferencia:"):
		return _renomear_interferencia_camada(key, novo_nome)
	if not key.begins_with("outra:"):
		return false
	var ident := key.trim_prefix("outra:")
	var nome := novo_nome.strip_edges()
	if nome.is_empty():
		set_status("O nome da camada não pode ficar vazio.")
		return false
	var alvo: Dictionary = {}
	for camada in proj.get("outras", []):
		var id_camada := str(camada.get("id", camada.get("nome", "Camada")))
		if id_camada == ident:
			alvo = camada
		elif str(camada.get("nome", "")).strip_edges().to_lower() == nome.to_lower():
			set_status("Já existe uma camada de consulta com esse nome.")
			return false
	if alvo.is_empty():
		return false
	alvo["nome"] = nome
	on_changed("visual")
	set_status("Camada renomeada para “%s”." % nome)
	return true


func _renomear_interferencia_camada(key: String, novo_nome: String) -> bool:
	var ident := key.trim_prefix("interferencia:")
	var nome := novo_nome.strip_edges()
	if nome.is_empty():
		set_status("O nome da camada não pode ficar vazio.")
		return false
	var interf: Dictionary = proj.get("interferencias", {})
	var nomes: Array = interf.get("camadas", [])
	var indice := nomes.find(ident)
	if indice < 0:
		return false
	for existente in nomes:
		if str(existente) != ident and str(existente).strip_edges().to_lower() == nome.to_lower():
			set_status("Já existe uma camada de interferência com esse nome.")
			return false
	nomes[indice] = nome
	interf["camadas"] = nomes
	for feicao in interf.get("feicoes", []):
		if str(feicao.get("camada", "")) == ident:
			feicao["camada"] = nome
	proj["interferencias"] = interf
	var estilos: Dictionary = proj.get("camadas", {})
	if estilos.has(key):
		estilos["interferencia:" + nome] = estilos[key]
		estilos.erase(key)
	proj["camadas"] = estilos
	on_changed("visual")
	set_status("Camada de interferência renomeada.")
	return true


func _confirmar_remocao_outra() -> void:
	_remover_outra_camada(layer_props_key)


func _remover_outra_camada(key: String) -> bool:
	if key.begins_with("interferencia:"):
		return _remover_interferencia_camada(key)
	if not key.begins_with("outra:"):
		return false
	var ident := key.trim_prefix("outra:")
	var mantidas: Array = []
	var removida := false
	for camada in proj.get("outras", []):
		var id_camada := str(camada.get("id", camada.get("nome", "Camada")))
		if id_camada == ident:
			removida = true
		else:
			mantidas.append(camada)
	if not removida:
		return false
	proj["outras"] = mantidas
	var estilos: Dictionary = proj.get("camadas", {})
	estilos.erase(key)
	proj["camadas"] = estilos
	on_changed("visual")
	set_status("Camada de consulta removida do projeto.")
	return true


func _remover_interferencia_camada(key: String) -> bool:
	var nome := key.trim_prefix("interferencia:")
	var interf: Dictionary = proj.get("interferencias", {})
	var camadas: Array = interf.get("camadas", [])
	if not camadas.has(nome):
		return false
	var mantidas: Array = []
	for camada in camadas:
		if str(camada) != nome:
			mantidas.append(camada)
	interf["camadas"] = mantidas
	var feicoes_mantidas: Array = []
	for feicao in interf.get("feicoes", []):
		if str(feicao.get("camada", "")) != nome:
			feicoes_mantidas.append(feicao)
	interf["feicoes"] = feicoes_mantidas
	proj["interferencias"] = interf
	var estilos: Dictionary = proj.get("camadas", {})
	estilos.erase(key)
	proj["camadas"] = estilos
	on_changed("visual")
	set_status("Camada de interferência removida do projeto.")
	return true


func _build_layer_properties() -> void:
	layer_props = AcceptDialog.new()
	layer_props.title = "Propriedades da camada"
	layer_props.ok_button_text = "Aplicar"
	layer_props_tabs = TabContainer.new()
	layer_props_tabs.custom_minimum_size = Vector2(480, 290)
	layer_props.add_child(layer_props_tabs)
	var box := VBoxContainer.new()
	box.name = "Propriedades"
	box.add_theme_constant_override("separation", 8)
	layer_props_tabs.add_child(box)
	layer_color_row = HBoxContainer.new()
	layer_color_row.add_child(Label.new())
	layer_color_row.get_child(0).text = "Cor"
	layer_color_picker = ColorPickerButton.new()
	layer_color_picker.custom_minimum_size = Vector2(38, 28)
	layer_color_picker.tooltip_text = "Selecionar cor visualmente"
	layer_color_picker.color = Color("339eb8")
	layer_color_picker.color_changed.connect(_on_layer_color_chosen)
	layer_color_row.add_child(layer_color_picker)
	layer_color_edit = LineEdit.new()
	layer_color_edit.placeholder_text = "ex.: #339EB8"
	layer_color_row.add_child(layer_color_edit)
	box.add_child(layer_color_row)
	layer_width_row = HBoxContainer.new()
	var width_label := Label.new()
	width_label.text = "Espessura da linha"
	layer_width_row.add_child(width_label)
	layer_width_edit = SpinBox.new()
	layer_width_edit.min_value = 0.5
	layer_width_edit.max_value = 8.0
	layer_width_edit.step = 0.5
	layer_width_row.add_child(layer_width_edit)
	box.add_child(layer_width_row)
	layer_labels_row = HBoxContainer.new()
	layer_labels_edit = CheckBox.new()
	layer_labels_edit.text = "Exibir rótulos/valores"
	layer_labels_row.add_child(layer_labels_edit)
	box.add_child(layer_labels_row)
	layer_font_size_row = HBoxContainer.new()
	var font_label := Label.new()
	font_label.text = "Tamanho dos rótulos"
	layer_font_size_row.add_child(font_label)
	layer_font_size_edit = SpinBox.new()
	layer_font_size_edit.min_value = 6
	layer_font_size_edit.max_value = 30
	layer_font_size_edit.step = 1
	layer_font_size_edit.value = 11
	layer_font_size_row.add_child(layer_font_size_edit)
	box.add_child(layer_font_size_row)
	layer_font_row = HBoxContainer.new()
	var family_label := Label.new()
	family_label.text = "Fonte"
	layer_font_row.add_child(family_label)
	layer_font_edit = OptionButton.new()
	for family in ["Padrão do sistema", "Arial", "Segoe UI", "DejaVu Sans", "Consolas"]:
		layer_font_edit.add_item(family)
		layer_font_edit.set_item_metadata(layer_font_edit.item_count - 1, "" if family == "Padrão do sistema" else family)
	layer_font_row.add_child(layer_font_edit)
	box.add_child(layer_font_row)
	layer_opacity_row = HBoxContainer.new()
	var opacity_label := Label.new()
	opacity_label.text = "Opacidade do raster (%)"
	layer_opacity_row.add_child(opacity_label)
	layer_opacity_edit = SpinBox.new()
	layer_opacity_edit.min_value = 0
	layer_opacity_edit.max_value = 100
	layer_opacity_edit.step = 5
	layer_opacity_edit.value = 100
	layer_opacity_row.add_child(layer_opacity_edit)
	layer_opacity_row.visible = false
	box.add_child(layer_opacity_row)
	var exibicao_page := VBoxContainer.new()
	exibicao_page.name = "Exibição"
	exibicao_page.add_theme_constant_override("separation", 12)
	layer_props_tabs.add_child(exibicao_page)
	var explicacao_dxf := Label.new()
	explicacao_dxf.text = "Ajuste a exibição das camadas vetoriais do projeto, incluindo topografia, ruas, pontos cotados e opções de exportação."
	explicacao_dxf.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	exibicao_page.add_child(explicacao_dxf)
	layer_dxf_display_button = Button.new()
	layer_dxf_display_button.text = "Ajustes de exibição..."
	layer_dxf_display_button.pressed.connect(_abrir_ajustes_dxf_da_camada)
	exibicao_page.add_child(layer_dxf_display_button)
	layer_props.confirmed.connect(_save_layer_properties)
	add_child(layer_props)


func _open_layer_properties(key: String) -> void:
	layer_props_key = key
	var state := _layer_state(key)
	var raster := key == "mde"
	layer_color_row.visible = not raster
	layer_width_row.visible = not raster
	layer_labels_row.visible = not raster
	layer_font_size_row.visible = not raster
	layer_font_row.visible = not raster
	layer_opacity_row.visible = raster
	layer_props_loading = true
	layer_color_edit.text = str(state.get("cor", ""))
	var cor_salva := str(state.get("cor", ""))
	layer_color_picker.color = Color.from_string(cor_salva, Color("339eb8")) if cor_salva.is_valid_html_color() else Color("339eb8")
	layer_width_edit.value = float(state.get("espessura", 1.5))
	layer_labels_edit.button_pressed = bool(state.get("rotulos", true))
	layer_font_size_edit.value = float(state.get("tamanho", 11))
	layer_opacity_edit.value = clampf(float(state.get("opacidade", 1.0)) * 100.0, 0.0, 100.0)
	var family := str(state.get("fonte", ""))
	for i in layer_font_edit.item_count:
		if str(layer_font_edit.get_item_metadata(i)) == family:
			layer_font_edit.select(i)
			break
	layer_props_loading = false
	layer_props_tabs.current_tab = 0
	layer_props.popup_centered_clamped(Vector2i(520, 350))


func _abrir_ajustes_dxf_da_camada() -> void:
	var chave_camada := layer_props_key
	layer_props.hide()
	var dialogo_dxf: AcceptDialog = dlg.abrir_exibicao_dxf(0)
	dialogo_dxf.visibility_changed.connect(func ():
		if not dialogo_dxf.visible:
			Callable(self, "_retornar_propriedades_camada").call_deferred(chave_camada, 1))


func _retornar_propriedades_camada(chave: String, aba: int) -> void:
	_open_layer_properties(chave)
	layer_props_tabs.current_tab = aba


func _on_layer_color_chosen(cor: Color) -> void:
	if not layer_props_loading and layer_color_edit != null:
		layer_color_edit.text = cor.to_html(false)


func _save_layer_properties() -> void:
	var raster := layer_props_key == "mde"
	var color_text := layer_color_edit.text.strip_edges()
	if not raster and color_text != "" and not color_text.is_valid_html_color():
		dlg.mensagem("Propriedades da camada", "Informe uma cor hexadecimal válida, como #339EB8.")
		return
	var all: Dictionary = proj.get("camadas", {})
	var state: Dictionary = all.get(layer_props_key, {})
	if raster:
		state["opacidade"] = layer_opacity_edit.value / 100.0
	else:
		if color_text != "":
			state["cor"] = color_text
		state["espessura"] = layer_width_edit.value
		state["rotulos"] = layer_labels_edit.button_pressed
		state["tamanho"] = layer_font_size_edit.value
		state["fonte"] = str(layer_font_edit.get_item_metadata(layer_font_edit.selected))
	all[layer_props_key] = state
	proj["camadas"] = all
	on_changed("visual")
	_refresh_layer_tree()


func _build_statusbar() -> Control:
	var sbar := PanelContainer.new()
	sbar.name = "BarraStatus"
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 6)
	sbar.add_child(sh)
	for m in [["cc", "C+C", "Fixar cotas e coordenadas do ponto cotado mais próximo (F6)"],
			["prx", "PRX", "Fixar a cota do ponto cotado mais próximo (F7)"],
			["int", "INT", "Interpolação de cotas nas curvas de nível (F8)"],
			["mde", "MDE", "Cota do pixel GeoTIFF correspondente ao PV"]]:
		var b := Button.new()
		b.text = m[1]
		b.toggle_mode = true
		b.tooltip_text = m[2]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 11)
		b.custom_minimum_size = Vector2(38, 0)
		var modo: String = m[0]
		b.pressed.connect(func(): _set_modo(modo if str(opts["cota_modo"]) != modo else "none"))
		sh.add_child(b)
		modo_btns[modo] = b
	var sep := VSeparator.new()
	sh.add_child(sep)
	for m in [["orto", "ORTO", "Orto (F9): o trecho e o arrasto de nós ficam só na horizontal ou na vertical"],
			["osnap", "OSNAP", "Osnap (F10): magnetismo — o cursor gruda em PVs, pontos cotados, vértices de ruas, curvas de nível e ruas"]]:
		var b := Button.new()
		b.text = m[1]
		b.name = "Botao_" + m[0]
		b.toggle_mode = true
		b.tooltip_text = m[2]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 11)
		b.custom_minimum_size = Vector2(50, 0)
		var chave: String = m[0]
		b.pressed.connect(func(): alternar_orto() if chave == "orto" else alternar_osnap())
		sh.add_child(b)
		modo_btns[chave] = b
	status_label = Label.new()
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.clip_text = true
	sh.add_child(status_label)
	erro_btn = Button.new()
	erro_btn.visible = false
	erro_btn.focus_mode = Control.FOCUS_NONE
	erro_btn.tooltip_text = "O programa registrou erros. Clique para ver o rastreio."
	erro_btn.add_theme_color_override("font_color", Color(0.8, 0.1, 0.1))
	erro_btn.add_theme_color_override("font_hover_color", Color(0.8, 0.1, 0.1))
	erro_btn.add_theme_font_size_override("font_size", 12)
	erro_btn.pressed.connect(func(): dlg.abrir_registro())
	sh.add_child(erro_btn)
	stale_label = Label.new()
	stale_label.visible = false
	stale_label.add_theme_color_override("font_color", Color(0.75, 0.35, 0.0))
	sh.add_child(stale_label)
	for k in [["n", "N:", 110], ["e", "E:", 110], ["z", "Z:", 80], ["d", "Dist:", 90]]:
		var l := Label.new()
		l.text = "%s " % k[1]
		l.custom_minimum_size = Vector2(k[2], 0)
		l.add_theme_font_size_override("font_size", 12)
		sh.add_child(l)
		coord_labels[k[0]] = l
	return sbar


func _on_cursor(e: float, n: float, z: float, dist: float) -> void:
	coord_labels["n"].text = "N: %s" % fmt(n, 2)
	coord_labels["e"].text = "E: %s" % fmt(e, 2)
	coord_labels["z"].text = "Z: %s" % ("" if is_nan(z) else fmt(z, 2))
	coord_labels["d"].text = "Dist: %s" % (fmt(dist, 2) if dist > 0.0 else "-")


func _mostrar(v: String) -> void:
	view = "planilhas" if v == "planilhas" else "tracado"
	plan.visible = view == "tracado"
	sheets_box.visible = view == "planilhas"


	layer_panel.visible = view == "tracado" and bool(opts.get("painel_camadas", true))
	if view == "planilhas":
		_refresh_sheet(sheets.current_tab)
		tables[SHEETS[sheets.current_tab][0]].grab_focus()
	else:
		plan.grab_focus()
		plan.redesenhar()
	_atualizar_menus()


func _set_disabled(id: int, b: bool) -> void:
	if menu_of.has(id):
		var pm: PopupMenu = menu_of[id]
		pm.set_item_disabled(pm.get_item_index(id), b)
	if tool_btns.has(id):
		tool_btns[id].disabled = b
		tool_btns[id].modulate = Color(1, 1, 1, 0.35 if b else 1.0)


func _atualizar_menus() -> void:
	var nm: int = plan.marked.size()
	var tr := view == "tracado"
	for id in [50, 51]:
		_set_disabled(id, not plan.tem_selecao() or not tr)
	_set_disabled(53, nm == 0 or not tr)
	_set_disabled(55, not tr)
	_set_disabled(52, nm != 1 or not tr)
	_set_disabled(54, nm == 0 or not resultados_validos)
	_set_disabled(43, not resultados_validos)
	_set_disabled(133, _layer_specs().is_empty())
	_set_disabled(134, _layer_specs().is_empty())
	_set_disabled(9, proj["nodes"].is_empty() and topo.vazio())
	_set_disabled(10, tr)
	_set_disabled(13, tr)
	_set_disabled(27, tr)
	for id in [30, 31, 32, 33, 34, 35, 36, 37]:
		_set_disabled(id, not tr)
	_set_disabled(40, tr)
	_set_disabled(41, not tr)
	_set_disabled(80, undo_stack.is_empty())
	_set_disabled(81, redo_stack.is_empty())
	for k in [4, 5]:
		sheets.set_tab_disabled(k, not resultados_validos)
	sheets.set_tab_disabled(6, not resultados_validos)
	sheets.set_tab_disabled(7, not resultados_validos)
	atualizar_modos()


func atualizar_modos() -> void:
	var tem_p: bool = topo.tem_pontos()
	var tem_c: bool = topo.tem_curvas()
	var m := str(opts.get("cota_modo", "int"))
	for k in modo_btns.keys():
		var b: Button = modo_btns[k]
		if k in ["orto", "osnap"]:
			b.set_pressed_no_signal(bool(opts.get(k, k == "osnap")))
			continue
		b.disabled = (k == "int" and not tem_c) or (k in ["cc", "prx"] and not tem_p) or (k == "mde" and topo.mde == null)
		b.set_pressed_no_signal(m == k and not b.disabled)
	var po: PopupMenu = menus["Exibir"]
	po.set_item_checked(po.get_item_index(38), bool(opts.get("orto", false)))
	po.set_item_checked(po.get_item_index(39), bool(opts.get("osnap", true)))
	_set_disabled(44, not tem_p)
	_set_disabled(45, not tem_p)
	_set_disabled(46, not tem_c)


func alternar_orto() -> void:
	opts["orto"] = not bool(opts.get("orto", false))
	salvar_config()
	atualizar_modos()
	set_status("ORTO %s (F9): %s" % ["ligado" if opts["orto"] else "desligado",
		"trechos e arrasto de nós só na horizontal ou na vertical." if opts["orto"] else "traçado livre."])


func alternar_osnap() -> void:
	opts["osnap"] = not bool(opts.get("osnap", true))
	salvar_config()
	atualizar_modos()
	plan.snap = {}
	plan.over.queue_redraw()
	set_status("OSNAP %s (F10): %s" % ["ligado" if opts["osnap"] else "desligado",
		"o cursor gruda em PVs, pontos cotados, vértices de ruas, curvas de nível e ruas." if opts["osnap"] else "sem magnetismo."])


func _set_modo(m: String) -> void:
	if m == "int" and not topo.tem_curvas():
		set_status("Adicione uma camada de curvas de nível para usar esse modo.")
		m = str(opts["cota_modo"])
	elif (m == "cc" or m == "prx") and not topo.tem_pontos():
		set_status("Adicione uma camada de pontos cotados para usar esse modo.")
		m = str(opts["cota_modo"])
	elif m == "mde" and topo.mde == null:
		set_status("Adicione um MDE GeoTIFF antes de selecionar esse modo.")
		m = str(opts["cota_modo"])
	opts["cota_modo"] = m
	salvar_config()
	atualizar_modos()
	var nomes := {"none": "sem cálculo automático de cotas", "cc": "fixar cotas e coordenadas (ponto cotado mais próximo)",
		"prx": "fixar a cota do ponto cotado mais próximo", "int": "interpolação nas curvas de nível",
		"mde": "cota do pixel do MDE"}
	set_status("Modo do traçado: %s." % nomes.get(m, m))


# ------------------------------------------------------------------ cotas do terreno

func cota_auto(w: Vector2, rapido := false) -> Dictionary:
	var raio := float(opts.get("raio", 100.0))
	var nr := 8 * int(opts.get("precisao", 3))
	if rapido:
		if str(opts.get("cota_modo", "int")) == "mde" and topo.mde != null:
			return topo.mde.cota(w)
		if topo.tem_curvas():
			return topo.cota_curvas(w, raio, 12)
		var pq: Dictionary = topo.ponto_proximo(w, float(opts.get("raio_pontos", 100.0)))
		return {"ok": pq["ok"], "z": pq["pt"].z if pq["ok"] else NAN}
	match str(opts.get("cota_modo", "int")):
		"mde":
			if topo.mde != null: return topo.mde.cota(w)
		"cc":
			var pp: Dictionary = topo.ponto_proximo(w, float(opts.get("raio_pontos", 100.0)))
			if pp["ok"]:
				return {"ok": true, "z": pp["pt"].z, "w": Vector2(pp["pt"].x, pp["pt"].y)}
		"prx":
			var pp: Dictionary = topo.ponto_proximo(w, float(opts.get("raio_pontos", 100.0)))
			if pp["ok"]:
				return {"ok": true, "z": pp["pt"].z}
		"int":
			if topo.tem_curvas():
				return topo.cota_curvas(w, raio, nr)
	return {"ok": false, "z": NAN}


## criterio: 1 curvas, 2 pontos, 3 ambos
func cota_criterio(w: Vector2, criterio: int) -> Dictionary:
	if criterio == 4 and topo.mde != null:
		return topo.mde.cota(w)
	return topo.cota(w, criterio, float(opts.get("raio", 100.0)), 8 * int(opts.get("precisao", 3)), float(opts.get("raio_pontos", 100.0)))


func _cota_para_calculo(w: Vector2, crit: int) -> float:
	var r := cota_criterio(w, crit)
	return float(r["z"]) if bool(r["ok"]) else NAN


func recalcular_cotas(todos: bool, criterio: int) -> void:
	var ok := 0
	var falha := 0
	for n in proj["nodes"]:
		if not todos and bool(n.get("ct_ok", true)):
			continue
		var r := cota_criterio(Net.pos(n), criterio)
		if bool(r["ok"]):
			n["ct"] = snappedf(float(r["z"]), 0.001)
			n["ct_ok"] = true
			ok += 1
		else:
			n["ct_ok"] = false
			falha += 1
	on_changed("cotas")
	set_status("Cotas recalculadas: %d nó(s); %d sem cota (marcados com X vermelho)." % [ok, falha])


# ------------------------------------------------------------------ cálculo

func _normalizar_coordenadas_bacias() -> void:



	for bacia in proj.get("bacias", []):
		if not bacia is Dictionary or not bacia.get("poligono", []) is Array:
			continue
		var pontos: Array = []
		for ponto in bacia["poligono"]:
			if ponto is Array and ponto.size() >= 2:
				pontos.append([float(ponto[0]), float(ponto[1])])
			else:
				pontos.append(ponto)
		bacia["poligono"] = pontos



func resumo_desniveis(res: Dictionary) -> String:
	if not bool(res.get("ok", false)): return ""
	var nos := Net.node_map(proj)
	var degraus: Array[String] = []
	var tubos: Array[String] = []
	for id in res.get("nodes", {}):
		var nr: Dictionary = res.nodes[id]
		var nome := str(nos.get(int(id), {}).get("nome", id))
		if bool(nr.get("tq", false)): tubos.append(nome)
		elif bool(nr.get("degrau", false)): degraus.append(nome)
	var texto := "Verificação dos órgãos concluída."
	texto += "\nCom degrau: %d" % degraus.size()
	if not degraus.is_empty(): texto += " (nós %s)" % ", ".join(degraus.slice(0, 8))
	if degraus.size() > 8: texto += " e mais %d" % (degraus.size() - 8)
	texto += "\nCom tubo de queda: %d" % tubos.size()
	if not tubos.is_empty(): texto += " (nós %s)" % ", ".join(tubos.slice(0, 8))
	if tubos.size() > 8: texto += " e mais %d" % (tubos.size() - 8)
	return texto

func executar_calculo(gravar := true) -> Dictionary:
	plan.cancelar()
	_normalizar_coordenadas_bacias()
	if bool(proj["params"]["num_auto"]) and Calc.validar_rede(proj).is_empty():
		Net.renumerar(proj, true)
	var materiais_convertidos: Array = []
	if bool(proj["params"].get("rede_plastica", false)) and int(proj["params"].get("ajuste_rug", 0)) != 4:
		for t in proj.get("trechos", []):
			var material_atual := str(t.get("material", ""))
			if material_atual != "" and not Db.material_plastico(material_atual):
				t["material"] = "PVC"
				materiais_convertidos.append(str(t.get("nome", "?")))
	var t0 := Time.get_ticks_msec()
	_limpar_filtros_obs()
	results = Calc.calcular(proj, db, Callable(self, "_cota_para_calculo"))
	if not materiais_convertidos.is_empty():
		results["obs"].append([", ".join(PackedStringArray(materiais_convertidos)),
			"Opção Rede 100% Plástico: o material não plástico desses trechos foi substituído por PVC.", {"gravidade": "Atenção", "tipo": "Material"}])
		if str(results.get("luz", "")) == "verde":
			results["luz"] = "amarela"
	if bool(results["ok"]):
		var nos_calc := Net.node_map(proj)
		for id in results.get("nodes", {}):
			if nos_calc.has(int(id)):
				Net.aplicar_classificacao_no(nos_calc[int(id)], results.nodes[id])
		var tm := Net.trecho_map(proj)
		for tid in results["rows"].keys():
			var t: Dictionary = tm[tid]
			var r: Dictionary = results["rows"][tid]
			if not bool(t["fixa_d"]):
				t["d"] = r["d"]
			if not bool(t["fixa_cotas"]):
				t["cc_m"] = snappedf(float(r["cc_m"]), 0.001)
				t["cc_j"] = snappedf(float(r["cc_j"]), 0.001)
			if bool(proj["params"]["escoramento_auto"]):
				t["escoramento"] = r["esc"]
		results["orc"] = Calc.orcamento(proj, db, results)
		results["identificador"] = identificador()
	results["tempo_ms"] = Time.get_ticks_msec() - t0
	resultados_validos = bool(results["ok"])
	resultados_atuais = resultados_validos
	dirty = true
	# o arquivo .RES só é gravado para resultado aprovado (EVAL-104)
	if gravar and bool(opts.get("grava_res", true)) and bool(results.get("aprovado", false)):
		_gravar_res()
	_registrar("dimensionamento")
	plan.redesenhar()
	if view == "planilhas":
		_refresh_sheet(sheets.current_tab)
	_atualizar_menus()
	_atualizar_stale()
	_update_title()
	if not resultados_validos:
		set_status("O cálculo não pôde ser feito: %s" % " ".join(PackedStringArray(results["erros"])))
		registro.aviso("Dimensionamento bloqueado: %s" % " ".join(PackedStringArray(results["erros"])))
	elif not bool(results["aprovado"]):
		set_status("Resultado NÃO aprovado: há restrições impeditivas (ver Planilha de Observações). %d trechos calculados." % results["rows"].size())
		registro.acao("Dimensionamento com restrições impeditivas (não aprovado)")
	else:
		set_status("Dimensionamento concluído: %d trechos, %d observação(ões). Total orçado: R$ %s." % [
			results["rows"].size(), results["obs"].size(), fmt(results["orc"]["total"], 2)])
	return results


## Texto da janela de alertas da rede (trecho isolado / terreno sem caimento).
func texto_alertas(alertas: Array, max_itens := 12) -> String:
	var iso: Array = []
	var sc: Array = []
	var tl: Array = []
	for a in alertas:
		match str(a["tipo"]):
			"isolado":
				iso.append("• " + str(a["texto"]))
			"tl_meio":
				tl.append("• " + str(a["texto"]))
			_:
				sc.append("• " + str(a["texto"]))
	var partes: Array = []
	if not tl.is_empty():
		partes.append("TL NO MEIO DA REDE (%d):\n%s" % [tl.size(), "\n".join(PackedStringArray(tl.slice(0, max_itens)))]
			+ ("\n  … e mais %d" % (tl.size() - max_itens) if tl.size() > max_itens else ""))
	if not iso.is_empty():
		partes.append("TRECHOS ISOLADOS, SEM DESÁGUE NA REDE PRINCIPAL (%d):\n%s" % [iso.size(), "\n".join(PackedStringArray(iso.slice(0, max_itens)))]
			+ ("\n  … e mais %d" % (iso.size() - max_itens) if iso.size() > max_itens else ""))
	if not sc.is_empty():
		partes.append("TRECHOS COM TERRENO SEM CAIMENTO (%d):\n%s" % [sc.size(), "\n".join(PackedStringArray(sc.slice(0, max_itens)))]
			+ ("\n  … e mais %d" % (sc.size() - max_itens) if sc.size() > max_itens else ""))
	partes.append("O cálculo foi feito; os alertas também estão na Planilha de Observações.")
	return "\n\n".join(PackedStringArray(partes))


func _gravar_res() -> void:
	var prefixo := str(opts.get("prefixo", "CESG"))
	var nome := ""
	var path := ""
	var num := 0
	var dxf_dir := _diretorio_resultados_dxf()
	if dxf_dir != "":
		DirAccess.make_dir_recursive_absolute(dxf_dir)
		num = int(proj.get("resultados_res_num", 0)) + 1
		nome = "%s%03d.RES" % [prefixo, num]
		path = dxf_dir.path_join(nome)
		while FileAccess.file_exists(path):
			num += 1
			nome = "%s%03d.RES" % [prefixo, num]
			path = dxf_dir.path_join(nome)
	else:
		num = int(opts.get("res_num", 0)) + 1
		nome = "%s%03d.RES" % [prefixo, num]
		path = _data_dir().path_join(nome)
	if gravar_texto(path, Report.memorial(proj, results, "%s %s" % [APP_NAME, VERSAO], extra_memorial()), false, false):
		ultimo_res = nome
		if dxf_dir != "":
			proj["resultados_res_num"] = num
		else:
			opts["res_num"] = num
			salvar_config()


func _iniciar_serie_resultados_dxf(path: String) -> void:

	if not results.is_empty() or proj.has("resultados_dxf_subdir"):
		return
	var base_dir := current_path.get_base_dir() if current_path != "" else path.get_base_dir()
	var base_nome := path.get_file().get_basename().validate_filename()
	if base_nome == "":
		base_nome = "Projeto"
	var subdir := "Resultados_" + base_nome
	var destino := base_dir.path_join(subdir)
	var sufixo := 2
	while DirAccess.dir_exists_absolute(destino):
		subdir = "Resultados_%s_%02d" % [base_nome, sufixo]
		destino = base_dir.path_join(subdir)
		sufixo += 1
	var erro := DirAccess.make_dir_recursive_absolute(destino)
	if erro != OK:
		registro.aviso("Não foi possível criar a pasta de resultados %s (erro %d)." % [destino, erro])
		return
	proj["resultados_dxf_base"] = path.get_base_dir()
	proj["resultados_dxf_subdir"] = subdir
	proj["resultados_res_num"] = 0
	ultimo_res = "Ainda não definido"


func _diretorio_resultados_dxf() -> String:
	var subdir := str(proj.get("resultados_dxf_subdir", ""))
	if subdir == "":
		return ""
	var base := current_path.get_base_dir() if current_path != "" else str(proj.get("resultados_dxf_base", ""))
	return base.path_join(subdir) if base != "" else ""


# ------------------------------------------------------------------ rastreabilidade e bloqueio de exportação

## Identificador do conjunto projeto + parâmetros + topografia + banco + versão do motor (T4-03).
func identificador(motor := Calc.MOTOR_VERSAO) -> String:
	var dados := {"info": proj.get("info", {}), "area": proj.get("area", {}), "nodes": proj["nodes"], "trechos": proj["trechos"],
		"params": proj["params"], "referencia": proj.get("referencia", {}), "ligacoes": proj.get("ligacoes", []),
		"bacias": proj.get("bacias", []), "topo": JSON.stringify(topo.to_dict()).sha256_text(),
		"banco": Db.hash_conteudo(db), "motor": motor}
	return JSON.stringify(_sanear(dados)).sha256_text().substr(0, 16)


func extra_memorial() -> Dictionary:
	return {"banco": Db.identificacao(db), "materiais": db.get("materiais", []), "identificador": identificador()}


## "" se os resultados podem ser exportados como finais; senão, o motivo.
func motivo_bloqueio() -> String:
	if results.is_empty() or not resultados_validos:
		var erros: Array = results.get("erros", [])
		return "não há resultado de dimensionamento válido" + (" (%s)" % "; ".join(PackedStringArray(erros)) if not erros.is_empty() else "")
	if not resultados_atuais:
		return "os resultados estão desatualizados (o projeto mudou depois do cálculo) — dimensione novamente com Ctrl+D"
	if not bool(results.get("aprovado", false)):
		var imp := trechos_impeditivos()
		if imp.is_empty():
			return "o resultado não está aprovado: há restrições impeditivas (ver Planilha de Observações)"
		return "o resultado não está aprovado. Restrições impeditivas: %s%s. Corrija e dimensione de novo (Ctrl+D); detalhes na Planilha de Observações" % [
			"; ".join(PackedStringArray(imp.slice(0, 4))), " (e mais %d trecho(s))" % (imp.size() - 4) if imp.size() > 4 else ""]
	return ""


## Trechos com restrição impeditiva (status 2) e o motivo, para o aviso de bloqueio (SPEC-8.05):
## ["T4: lâmina inicial y/D = 1,00 maior que o limite de 0,75 …", …]
func trechos_impeditivos() -> Array:
	var out: Array = []
	var linhas: Array = results.get("rows", {}).values()
	linhas.sort_custom(func(a, b): return int(a["id"]) < int(b["id"]))
	for r in linhas:
		if int(r.get("status", 0)) < 2:
			continue
		var motivo := ""
		for o in r.get("obs", []):
			if str(o).begins_with("Verifique") and (str(o).contains("lâmina") or str(o).contains("nula") or str(o).contains("negativa") or motivo == ""):
				motivo = str(o).trim_prefix("Verifique: ").trim_suffix(".")
				if str(o).contains("lâmina"):
					break
		out.append("%s: %s" % [str(r["nome"]), motivo if motivo != "" else "restrição impeditiva"])
	return out


func _bloqueio(oque: String) -> Dictionary:
	var m := motivo_bloqueio()
	if m == "":
		return {}
	var msg := "Exportação de %s bloqueada: %s." % [oque, m]
	if oque.begins_with("planta"):
		msg += "\n\nA exportação da planta (Saídas › Exportar planta para DXF) gera só o traçado, sem resultados hidráulicos, enquanto o resultado não estiver aprovado e atualizado."
	set_status(msg.get_slice("\n", 0))
	registro.aviso(msg.replace("\n\n", " "))
	return {"ok": false, "motivo": msg}


func _avisar_bloqueio(oque: String) -> bool:
	var b := _bloqueio(oque)
	if b.is_empty():
		return false
	dlg.mensagem("Exportação bloqueada", str(b["motivo"]))
	return true


func info_rastreio() -> Dictionary:
	var b := Db.identificacao(db)
	return {"Projeto": str(proj.get("info", {}).get("projeto", "")), "Identificador do resultado": identificador(),
		"Aplicativo": "%s %s" % [APP_NAME, VERSAO], "Motor": Calc.MOTOR_VERSAO, "Banco": "%s (versão %s, conteúdo %s)" % [
		b["arquivo"] if b["arquivo"] != "" else "padrão", b["versao"], b["hash"]], "Referência espacial": Net.referencia_texto(proj),
		"Situação": "aprovado" if motivo_bloqueio() == "" else "não aprovado / desatualizado", "Separador decimal": "vírgula (CSV e HTML)"}


func exportar_memorial(path: String) -> Dictionary:
	var b := _bloqueio("memorial final")
	if not b.is_empty():
		return b
	var txt := Report.memorial(proj, results, "%s %s" % [APP_NAME, VERSAO], extra_memorial())
	var ok := false
	if path.get_extension().to_lower() == "pdf":
		ok = gravar_bytes(path, Report.pdf("Memorial de cálculo — %s" % str(proj["info"].get("projeto", "")), Array(txt.split("\n"))))
	else:
		ok = gravar_texto(path, txt)
	if ok:
		set_status("Memorial exportado: " + path)
	return {"ok": ok, "motivo": "" if ok else "falha ao gravar " + path}


func dados_exportacao_planta() -> Dictionary:
	return results if motivo_bloqueio() == "" else {}


func exportar_planta_configurada(path: String, cfg: Dictionary) -> bool:
	var dados := dados_exportacao_planta()
	var aprovados := not dados.is_empty()
	var exportador := preload("res://planta_dxf.gd").new()
	var texto: String = exportador.gerar(proj, dados, topo, cfg, identificador() if aprovados else "")
	var ok := not texto.is_empty() and gravar_texto(path, texto)
	if ok:
		set_status("Planta DXF salva: " + path + ("" if aprovados else " — sem resultados hidráulicos"))
		_mensagem_arquivo("Exportação da planta", path, "Planta exportada com êxito.",
			"Não foi possível exportar a planta.", true,
			"" if aprovados else "O arquivo contém o traçado sem resultados hidráulicos.")
	return ok


func exportar_planta(path: String) -> Dictionary:

	var com_resultados := motivo_bloqueio() == ""
	var dados: Dictionary = results if com_resultados else {}
	var rastreio := identificador() if com_resultados else ""
	var ok := gravar_texto(path, Report.dxf_planta(proj, dados, topo, opts, db, rastreio, "" if com_resultados else NOTA_TRACADO))
	if ok:
		set_status(("Planta exportada com resultados: " if com_resultados else "Planta exportada: traçado atual, sem resultados hidráulicos — ") + path)
	_mensagem_arquivo("Exportação da planta", path,
		"A exportação da planta foi concluída com êxito.",
		"Não foi possível exportar a planta.", ok,
		"O DXF contém apenas o traçado, sem resultados hidráulicos." if ok and not com_resultados else ("Motivo: falha ao gravar o arquivo." if not ok else ""))
	return {"ok": ok, "motivo": "" if ok else "falha ao gravar " + path, "com_resultados": com_resultados,
		"aviso": "" if com_resultados else "Planta do traçado atual, sem resultados hidráulicos. Dimensione com Ctrl+D para incluí-los."}


func exportar_perfil(rows: Array, titulo: String, path: String) -> Dictionary:
	var b := _bloqueio("perfil")
	if not b.is_empty():
		return b
	var ok := gravar_texto(path, Report.dxf_perfil(rows, titulo, float(opts.get("exp_escala", 1000.0)), identificador()))
	if ok:
		set_status("Perfil exportado: " + path)
	_mensagem_arquivo("Exportação do perfil", path,
		"O perfil foi exportado com êxito.",
		"Não foi possível exportar o perfil.", ok,
		"Motivo: falha ao gravar o arquivo." if not ok else "")
	return {"ok": ok, "motivo": "" if ok else "falha ao gravar " + path}


## Exporta uma aba de planilha (csv, xlsx, html ou pdf, pela extensão). Resultados e orçamento
## só saem como finais com resultado aprovado e atualizado.
func exportar_planilha_arquivo(key: String, path: String) -> Dictionary:
	if key in ["res", "orc", "orc_resumo"]:
		var b := _bloqueio("planilha de %s" % ("resultados" if key == "res" else "orçamento"))
		if not b.is_empty():
			return b
	var idx := -1
	for i in SHEETS.size():
		if SHEETS[i][0] == key:
			idx = i
	if idx < 0:
		dlg.mensagem("Exportação da planilha", "Não foi possível exportar: planilha desconhecida.")
		return {"ok": false, "motivo": "planilha desconhecida"}
	_refresh_sheet(idx)
	var dados: Array = tables[key].dados()
	var titulo: String = SHEETS[idx][1]
	var projeto := str(proj["info"].get("projeto", ""))
	var info := info_rastreio()
	var ok := false
	match path.get_extension().to_lower():
		"xlsx":
			ok = Report.gravar_xlsx(path, titulo, dados, info, int(COLUNAS_FIXAS.get(key, 0)))
			if not ok:
				registro.aviso("Falha ao gravar %s" % path)
		"html", "htm":
			ok = gravar_texto(path, Report.html(titulo, dados, projeto, "Identificador do resultado: %s • %s" % [info["Identificador do resultado"], info["Banco"]]))
		"pdf":
			var linhas: Array = ["Projeto: %s   •   Identificador do resultado: %s" % [projeto, info["Identificador do resultado"]], ""]
			linhas.append_array(Report.observacoes_pdf(dados) if key == "obs" else Report.tabela_texto(dados))
			ok = gravar_bytes(path, Report.pdf(titulo, linhas))
		_:
			ok = gravar_texto(path, Report.csv(dados), true)
	if ok:
		set_status("Planilha exportada: " + path)
	_mensagem_arquivo("Exportação da planilha", path,
		"A planilha foi exportada com êxito (%d linhas)." % dados.size(),
		"Não foi possível exportar a planilha.", ok,
		"Motivo: falha ao gravar o arquivo." if not ok else "")
	return {"ok": ok, "motivo": "" if ok else "falha ao gravar " + path, "linhas": dados.size()}


# ------------------------------------------------------------------ planilhas

func _choices(chave: String) -> Array:
	match chave:
		"tipo":
			return dlg._tipos_no()
		"situacao":
			return Db.nomes(db, "situacoes")
		"crit":
			return Calc.CRITERIOS
		"material":
			return Db.nomes(db, "materiais")
		"superficie":
			return Db.nomes(db, "pavimentos")
		"escoramento":
			return Db.nomes(db, "escoramentos")
	return []


func _refresh_sheet(idx: int) -> void:
	if idx < 0 or idx >= SHEETS.size():
		return
	var key: String = SHEETS[idx][0]
	var gt: GridTable = tables[key]
	if key == "res":
		_atualizar_cabecalho_rugosidade()
	match key:
		"trechos", "dimens", "quant":
			gt.set_rows(_rows_trechos(key))
		"nos":
			gt.set_rows(_rows_nos())
		"res":
			gt.set_rows(_rows_res())
		"orc":
			gt.set_rows(_rows_orc())
		"orc_resumo":
			gt.set_rows(_rows_orc_resumo())
		"obs":
			obs_cache = _rows_obs()
			_filtrar_obs()


func _on_sheet_tab_changed(idx: int) -> void:
	_refresh_sheet(idx)
	if idx >= 0 and idx < SHEETS.size() and str(SHEETS[idx][0]) == "obs":
		set_status("Duplo clique em uma observação ou pressione Enter para localizar o trecho no desenho.")


func _atualizar_cabecalho_rugosidade() -> void:
	if not tables.has("res"):
		return
	var metodo := int(proj.get("params", {}).get("metodo", 1))
	tables["res"].definir_titulo_coluna("rug", "Rug. n/k\nini/fim")


func _rows_trechos(key: String) -> Array:
	var nodes := Net.node_map(proj)
	var tm := Net.trecho_map(proj)
	var rows: Array = []
	for sq in Net.sequencias(proj):
		var first := true
		for tid in sq["trechos"]:
			var t: Dictionary = tm[tid]
			var r := {"_meta": tid, "coletor": str(sq["nome"]) if first else "",
				"ni_nome": str(nodes.get(int(t["ni"]), {}).get("nome", "?")), "nf_nome": str(nodes.get(int(t["nf"]), {}).get("nome", "?")),
				"L": Net.comprimento(nodes, t), "nome": str(t["nome"])}
			first = false
			match key:
				"trechos":
					r.merge({"d": t["d"], "cc_m": t["cc_m"], "cc_j": t["cc_j"], "fixa_d": t["fixa_d"], "fixa_cotas": t["fixa_cotas"],
						"fixa_ext": float(t.get("ext_fix", 0.0)) > 0.0})
				"dimens":
					r.merge({"recob": t["recob"], "pmax": t["pmax"], "situacao": t["situacao"], "crit": t.get("crit", "Global")})
				"quant":
					r.merge({"material": t["material"], "superficie": t["superficie"], "escoramento": t["escoramento"], "aterro": t["aterro"]})
			rows.append(r)
	return rows


func _rows_nos() -> Array:
	var nodes := Net.node_map(proj)
	var tm := Net.trecho_map(proj)
	var rows: Array = []
	var vistos := {}
	var linha := func(nid: int, col: String) -> Dictionary:
		var n: Dictionary = nodes[nid]
		vistos[nid] = true
		var tipo_exibido := str(n["tipo"])
		var tipo_calculado: bool = resultados_atuais and results.get("nodes", {}).has(nid)
		if tipo_calculado:
			var nr: Dictionary = results["nodes"][nid]
			if bool(nr.get("degrau", false)) or bool(nr.get("tq", false)):
				tipo_exibido = Db.rotulo_no(nr)
		return {"_meta": nid, "coletor": col, "nome": str(n["nome"]), "n": n["n"], "e": n["e"], "ct": n["ct"],
			"qp_i": n["qp_i"], "qp_f": n["qp_f"], "tipo": tipo_exibido, "ct_ok": bool(n.get("ct_ok", true)),
			"_ro": (["tipo"] if tipo_calculado else []) + ([] if Net.permite_vazao_pontual(str(n["tipo"])) else ["qp_i", "qp_f"]),
			"_st": {} if bool(n.get("ct_ok", true)) else {"cores": {"ct": Color(0.85, 0.1, 0.1)}}}
	for sq in Net.sequencias(proj):
		var first := true
		for tid in sq["trechos"]:
			var t: Dictionary = tm[tid]
			if first and nodes.has(int(t["ni"])):
				rows.append(linha.call(int(t["ni"]), str(sq["nome"])))
				first = false
			if nodes.has(int(t["nf"])):
				rows.append(linha.call(int(t["nf"]), ""))
	for n in proj["nodes"]:
		if not vistos.has(int(n["id"])):
			rows.append(linha.call(int(n["id"]), "—"))
	return rows


func _rows_res() -> Array:
	var rows: Array = []
	if not resultados_validos:
		return rows
	var rr: Dictionary = results["rows"]
	var verm := Color(0.8, 0.1, 0.1)
	for sq in Net.sequencias(proj):
		var first := true
		for tid in sq["trechos"]:
			if not rr.has(tid):
				continue
			var r: Dictionary = rr[tid]
			var dec_rug := 4 if Calc.eh_interceptor({"situacao": r.get("situacao", "")}) or int(proj["params"]["metodo"]) == 0 else 3
			var cores := {}
			if float(r["yd_f"]) > float(r["lim"]) + 1e-9:
				cores["yd"] = verm
			if float(r["sigma"]) < float(r.get("tensao_min_aplicada", proj["params"]["tensao_min"])) - 0.005:
				cores["sv"] = verm
			if float(r["v_f"]) > float(proj["params"]["v_max"]):
				cores["v"] = verm
			var st := {"cores": cores}
			if int(r["status"]) >= 2:
				st["color"] = verm
			rows.append({"_meta": tid, "_st": st, "col": str(sq["nome"]) if first else "", "tr": r["nome"], "pv": r["pv_i"], "L": r["L"],
				"tx": r["txi"], "ctr": r["ctr_i"], "qp": r["qp_i"], "qm": r["qm_i"], "qj": r["qj_i"], "d": r["d"], "i": r["i"],
				"ct": r["ct_m"], "cc": r["cc_m"], "rec": r["rec_m"], "pv_": r["pvala_m"], "yd": r["yd_i"], "v": r["v_i"],
				"sv": r["sigma"], "rug": fmt(r["rug_i"], dec_rug), "larg": r["larg"], "esc": r["esc"]})
			rows.append({"_meta": tid, "_st": st, "col": "", "tr": "", "pv": r["pv_f"], "L": "", "tx": r["txf"], "ctr": r["ctr_f"],
				"qp": r["qp_f"], "qm": r["qm_f"], "qj": r["qj_f"], "d": "", "i": "", "ct": r["ct_j"], "cc": r["cc_j"],
				"rec": r["rec_j"], "pv_": r["pvala_j"], "yd": r["yd_f"], "v": r["v_f"], "sv": r["vc"], "rug": fmt(r["rug_f"], dec_rug),
				"larg": "", "esc": ""})
			first = false
	return rows


func _rows_orc() -> Array:
	var rows: Array = []
	if not resultados_validos:
		return rows
	var cor_sec := Color("e9eef2")
	var cor_total := Color("dce7ef")
	if motivo_bloqueio() != "":
		rows.append({"_meta": null, "desc": "ORÇAMENTO PRELIMINAR — não aprovado ou desatualizado", "un": "", "q": "", "unit": "", "total": "",
			"_st": {"color": Color(0.65, 0.12, 0.12), "bg": Color("f7e8e8")}})
	for l in results["orc"]["linhas"]:
		var r := {"_meta": null, "codigo": str(l.get("codigo", "")), "desc": str(l.get("desc", "")), "un": str(l.get("un", "")), "q": "", "unit": "", "total": ""}
		match str(l["tipo"]):
			"sec":
				r["_st"] = {"color": Color("263746"), "bg": cor_sec}
			"item":
				if l.has("q"):
					r["q"] = fmt(l["q"], int(l.get("dec", 2)))
				if l.has("unit"):
					r["unit"] = l["unit"]
				elif l.has("c1") or l.has("c2"):
					r["unit"] = float(l.get("c1", 0.0)) + float(l.get("c2", 0.0))
				if l.has("total"):
					r["total"] = l["total"]
			"total":
				r["desc"] = "VALOR TOTAL DO ORÇAMENTO"
				r["total"] = l["total"]
				r["_st"] = {"color": Color("17324d"), "bg": cor_total}
		rows.append(r)
	return rows


func _rows_orc_resumo() -> Array:
	var rows: Array = []
	if not resultados_validos:
		return rows
	for item in results.get("orc", {}).get("resumo", []):
		var r := {"_meta": null, "desc": str(item.get("desc", "")),
			"percentual": fmt(float(item.get("percentual", 0.0)), 2), "total": fmt(float(item.get("total", 0.0)), 2)}
		if str(item.get("tipo", "")) == "total":
			r["_st"] = {"color": Color("17324d"), "bg": Color("dce7ef")}
		rows.append(r)
	return rows


func _barra_obs() -> Control:
	var barra := HBoxContainer.new()
	for opcao in ["Todas as gravidades", "Erro", "Advertência", "Atenção", "Informação", "Sem classificação"]:
		obs_gravidade.add_item(opcao)
	barra.add_child(obs_gravidade)
	obs_gravidade.item_selected.connect(func (_idx): _filtrar_obs())
	obs_busca.placeholder_text = "Buscar por coletor, trecho, tipo ou mensagem"
	obs_busca.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra.add_child(obs_busca)
	obs_busca.text_changed.connect(func (_texto): _filtrar_obs())
	barra.add_child(obs_contagem)
	var limpar := Button.new()
	limpar.text = "Limpar filtros"
	limpar.pressed.connect(func ():
		_limpar_filtros_obs()
		_filtrar_obs())
	barra.add_child(limpar)
	barra.tooltip_text = "A exportação desta aba respeita os filtros. Todas as planilhas inclui o relatório completo."
	return barra


func _limpar_filtros_obs() -> void:
	obs_gravidade.select(0)
	obs_busca.text = ""


func _filtrar_obs() -> void:
	var visiveis := []
	var busca := obs_busca.text.strip_edges()
	for linha in obs_cache:
		if obs_gravidade.selected > 0 and linha.gravidade != obs_gravidade.text:
			continue
		if not busca.is_empty() and not ("%s %s %s %s" % [linha.coletor, linha.trecho, linha.tipo, linha.obs]).containsn(busca):
			continue
		visiveis.append(linha)
	obs_contagem.text = "%d de %d" % [visiveis.size(), obs_cache.size()]
	if visiveis.is_empty():
		if not obs_cache.is_empty():
			visiveis.append({"obs": "Nenhuma ocorrência corresponde aos filtros."})
		elif not resultados_validos:
			visiveis.append({"obs": "Sem resultado de dimensionamento válido."})
		else:
			visiveis.append({"gravidade": "Conforme", "obs": "Nenhuma restrição encontrada no dimensionamento.",
				"_st": {"bg": Color("def5e5"), "color": Color("14532d")}})
	tables["obs"].set_rows(visiveis)


const CORES_OBS := {
	"Erro": ["fde2e2", "7b1717"], "Advertência": ["ffe5ca", "833500"],
	"Atenção": ["fff2cc", "684500"], "Informação": ["e8f2fb", "183b56"],
	"Sem classificação": ["edf0f3", "374151"]
}


func _rows_obs() -> Array:
	var rows := []
	var ids_por_nome := {}
	var coletores := {}
	for trecho in proj.get("trechos", []):
		var tid := int(trecho.id)
		ids_por_nome[str(trecho.nome).strip_edges()] = tid
		coletores[tid] = str(trecho.get("coletor", ""))
	for o in results.get("obs", []):
		if not o is Array or o.size() < 2:
			continue
		var nome := str(o[0]).strip_edges()
		var texto := str(o[1])
		var det: Dictionary = o[2] if o.size() > 2 and o[2] is Dictionary else {}
		var ids := []
		var grupos := []
		if det.has("tid"):
			ids.append(int(det.tid))
			grupos.append(str(det.coletor))
		elif nome != "Rede":
			for parte in nome.split(","):
				var tid: int = ids_por_nome.get(parte.strip_edges(), -1)
				if tid >= 0:
					ids.append(tid)
					if not grupos.has(coletores[tid]):
						grupos.append(coletores[tid])
		var grav := str(det.get("gravidade", "Atenção" if texto.begins_with("Alerta:") else "Sem classificação"))
		var cores: Array = CORES_OBS.get(grav, CORES_OBS["Sem classificação"])
		rows.append({"_meta": {"trechos": ids, "nomes": nome.split(",")}, "coletor": ", ".join(grupos),
			"trecho": nome if nome != "" else "Rede", "obs": texto, "gravidade": grav,
			"tipo": det.get("tipo", ""), "calculado": det.get("calculado", ""), "limite": det.get("limite", ""),
			"_st": {"bg": Color(cores[0]), "color": Color(cores[1])},
			"_tooltip": texto + ("\nDuplo clique ou Enter para localizar." if not ids.is_empty() else "")})
	return rows


func _on_observation_row_activated(metadata: Variant) -> void:
	if not metadata is Dictionary:
		set_status("Esta observação não está associada a um trecho específico.")
		return
	var ids: Array = metadata.get("trechos", [])
	if ids.is_empty():
		set_status("Esta observação se aplica à rede toda; não há um trecho específico para localizar.")
		return
	_mostrar("tracado")
	if not plan.localizar_trechos(ids):
		set_status("Não foi possível localizar o trecho associado a esta observação.")
		return
	var nomes: Array = metadata.get("nomes", [])
	set_status("Trecho(s) %s localizado(s). O destaque permanece até o próximo clique no desenho." % ", ".join(PackedStringArray(nomes)))


func _on_sheet_cells(key: String, changes: Array) -> void:
	var tm := Net.trecho_map(proj)
	var nodes := Net.node_map(proj)
	for c in changes:
		var meta = c[0]
		var k: String = c[1]
		var v = c[2]
		if meta == null:
			continue
		if key == "nos":
			var n: Dictionary = nodes.get(int(meta), {})
			if n.is_empty():
				continue
			match k:
				"nome":
					if str(v) != "":
						n["nome"] = str(v)
				"ct":
					n["ct"] = float(v)
					n["ct_ok"] = true
				"tipo":
					var tipo_novo := str(v).split("-")[0]
					if tipo_novo == "TP" and not Net.til_passagem_valido(proj, int(n.id)):
						set_status("TIL de passagem exige no máximo uma entrada e uma saída. Use PV na confluência.")
						continue
					Net.definir_tipo_no(n, tipo_novo)
				"qp_i", "qp_f":
					if Net.permite_vazao_pontual(str(n["tipo"])):
						n[k] = maxf(float(v), 0.0)
				_:
					n[k] = v
			continue
		var t: Dictionary = tm.get(int(meta), {})
		if t.is_empty():
			continue
		match k:
			"L":
				t["ext_fix"] = maxf(float(v), 0.0)
			"fixa_ext":
				t["ext_fix"] = Net.comprimento(nodes, t) if bool(v) else 0.0
			"nome":
				if str(v) != "":
					t["nome"] = str(v)
			"d":
				t["d"] = maxf(float(v), 0.0)
				t["fixa_d"] = float(v) > 0.0
			"cc_m", "cc_j":
				t[k] = float(v)
				t["fixa_cotas"] = true
			"recob", "pmax":
				t[k] = maxf(float(v), 0.0)
			_:
				t[k] = v
	on_changed("planilha")


# ------------------------------------------------------------------ comandos

func _on_menu(id: int) -> void:
	if id >= Mapa.INICIO and id < Mapa.INICIO + Mapa.TEMAS.size():
		var temas: PopupMenu = menus["Mapa temático"]
		for idx in temas.item_count:
			temas.set_item_checked(idx, temas.get_item_id(idx) == id)
		plan.tema = Mapa.TEMAS.keys()[id - Mapa.INICIO]
		plan.atualizar_tema()
		_mostrar("tracado")
		return
	if id >= 121 and id <= 125:
		var tbm: PopupMenu = menus["Barras de ferramentas"]
		var index := tbm.get_item_index(id)
		tbm.set_item_checked(index, not tbm.is_item_checked(index))
		if toolbar_groups.has(id):
			toolbar_groups[id].visible = tbm.is_item_checked(index)
		_atualizar_separadores_toolbar()
		var visibility: Dictionary = opts.get("barras_ferramentas", {})
		visibility[str(id)] = tbm.is_item_checked(index)
		opts["barras_ferramentas"] = visibility
		salvar_config()
		return
	if id >= 100 and id < 110:
		var rec: Array = opts.get("recentes", [])
		if id - 100 < rec.size():
			var path := str(rec[id - 100])
			_ask_discard("abrir_recente:" + path)
		return
	var rotulo := str(id)
	if menu_of.has(id):
		var pm: PopupMenu = menu_of[id]
		rotulo = pm.get_item_text(pm.get_item_index(id))
	registro.acao("Comando: " + rotulo)
	match id:
		0:
			_ask_discard("novo")
		1:
			_ask_discard("novo_imagem")
		2:
			_ask_discard("abrir")
		3:
			_ler_dxf("topografia")
		4:
			_ler_dxf("ruas")
		5:
			_ler_dxf("pontos")
		6:
			topo.limpar()
			proj["topo"] = {}
			proj.erase("mde")
			opts["cota_modo"] = "none"
			on_changed("topo")
			set_status("Base topográfica removida.")
		7:
			if current_path == "":
				_salvar_como()
			else:
				_save_to(current_path)
		8:
			_salvar_como()
		9:
			abrir_exportacao_planta()
		10:
			_exportar_planilha()
		11:
			if not _avisar_bloqueio("memorial final"):
				pedir_arquivo("salvar", ["*.txt ; Texto", "*.pdf ; PDF"], _safe_name() + "-memorial.txt", _exportar_memorial)
		90:
			pedir_arquivo("abrir", ["*.csv ; Ligações (CSV)"], "", importar_ligacoes)
		91:
			pedir_arquivo("salvar", ["*.csv ; Relatório (CSV)"], _safe_name() + "-ligacoes.csv", exportar_relatorio_ligacoes)
		92:
			pedir_arquivo("abrir", ["*.geojson, *.json ; GeoJSON"], "", importar_bacias)
		93:
			pedir_arquivo("abrir", ["*.geojson, *.json ; GeoJSON"], "", importar_interferencias)
		131:
			_pedir_vetor("outras")
		132:
			pedir_arquivo("abrir", ["*.tif, *.tiff ; Modelo Digital de Elevação GeoTIFF"], "", importar_mde)
		94:
			pedir_arquivo("salvar", ["*.geojson ; GeoJSON"], _safe_name() + "-interferencias.geojson", exportar_interferencias)
		95:
			pedir_arquivo("salvar", ["*.geojson ; GeoJSON"], _safe_name() + "-rede.geojson", exportar_rede_geojson)
		96:
			_ask_discard("importar_rede")
		97:
			dlg.texto_longo("Balanço de contribuições", texto_balanco(), "balanco.txt")
		98:
			_ler_dxf_rede()
		99:
			pedir_arquivo("salvar", ["*.gpkg ; GeoPackage"], _safe_name() + "-rede.gpkg", exportar_rede_gpkg)
		18:
			pedir_arquivo("salvar", ["*.xlsx ; Pasta de trabalho Excel"], _safe_name() + "-planilhas.xlsx", exportar_todas_planilhas)
		12:
			_imprimir()
		13:
			_imprimir()
		14:
			pedir_arquivo("pasta", [], "", _definir_data_dir)
		15:
			pedir_arquivo("abrir", ["*.json ; Banco de dados (JSON)"], "", _definir_banco, "Selecionar arquivo do banco de dados")
		17:
			opts["db_path"] = ""
			salvar_config()
			db = Db.carregar(_db_file())
			on_changed("banco")
			set_status("Usando o banco padrão: " + db_path_exibicao())
		16:
			dlg.abrir_propriedades()
		19:
			_perguntar_salvar_ao_fechar()
		20:
			dlg.abrir_area()
		21:
			dlg.abrir_tracado()
		22:
			dlg.abrir_exibicao_dxf(0)
		23:
			dlg.abrir_cotas()
		24:
			opts["grava_res"] = not bool(opts.get("grava_res", true))
			menus["Resultados"].set_item_checked(menus["Resultados"].get_item_index(24), bool(opts["grava_res"]))
			salvar_config()
		25:
			dlg.prompt("Prefixo p/ o arquivo", "Prefixo dos arquivos de resultados ([prefixo][número].RES):", str(opts.get("prefixo", "CESG")), _definir_prefixo)
		26:
			dlg.prompt("Localizar", "Forneça o nome do Elemento:", busca, _localizar.bind(false))
		27:
			_localizar(busca, true)
		28:
			classic = not classic
			var menu_visualizacao: PopupMenu = menu_of[28]
			menu_visualizacao.set_item_checked(menu_visualizacao.get_item_index(28), classic)
			salvar_config()
			_apply_theme()
			plan.redesenhar()
		120:
			var pm: PopupMenu = menus["Exibir"]
			var index := pm.get_item_index(120)
			var show_panel := not pm.is_item_checked(index)
			_set_layer_panel_visible(show_panel)
		133:
			_definir_visibilidade_todas_camadas(true)
		134:
			_definir_visibilidade_todas_camadas(false)
		137:
			_restaurar_ordem_camadas()
		38:
			alternar_orto()
		39:
			alternar_osnap()
		80:
			desfazer()
		81:
			refazer()
		30:
			plan.zoom(1.25)
		31:
			plan.zoom(0.8)
		32:
			plan.sem_zoom()
		33:
			plan.ultimo_zoom()
		34:
			plan.mode = "janela"
			plan.mouse_default_cursor_shape = Control.CURSOR_CROSS
			set_status("Janela: clique e arraste para definir a área a ampliar.")
		35:
			plan.mode = "pan"
			plan.mouse_default_cursor_shape = Control.CURSOR_DRAG
			set_status("Pan: arraste com o botão 1 para deslocar a vista; botão 2 ou Esc encerra.")
		36:
			plan.ajuste_maximo()
		37:
			plan.redesenhar()
			set_status("Desenho atualizado.")
		146:
			dlg.abrir_lote()
		147, 148, 149:
			dlg.prever_edicao(["unir", "inverter", "alinhar"][id - 147])
		150:
			dlg.resumo_executivo()
		151:
			if not resultados_validos or not resultados_atuais or results.rows.is_empty():
				dlg.mensagem("Prévia gráfica", "Dimensione a rede antes de comparar os padrões (Ctrl+D).")
			else:
				dlg.comparar_padroes()
		145:
			_verificar_rede()
		40:
			_mostrar("tracado")
		41:
			_mostrar("planilhas")
		42:
			_mostrar(view)
			dlg.abrir_dimensionamento()
		43:
			_mostrar("planilhas")
			sheets.current_tab = 7
			set_status("Duplo clique em uma observação ou pressione Enter para localizar o trecho no desenho.")
		44:
			_set_modo("cc")
		45:
			_set_modo("prx")
		46:
			_set_modo("int")
		47:
			dlg.abrir_recalcular()
		48:
			_ask_discard("exemplo")
		50:
			apagar_selecao()
		51:
			plan.limpar_selecao()
			plan.redesenhar()
			_atualizar_menus()
		55:
			plan.limpar_selecao()
			for n in proj["nodes"]:
				plan.sel_nos[int(n["id"])] = true
			for t in proj["trechos"]:
				plan.marked[int(t["id"])] = true
			plan.redesenhar()
			on_marcados()
		52:
			if plan.marked.size() == 1:
				dlg.abrir_desloca(int(plan.marked.keys()[0]))
		53:
			_dividir()
		54:
			perfil()
		60:
			dlg.abrir_banco()
		70:
			dlg.abrir_ajuda("conteudo")
		71:
			dlg.abrir_ajuda("como")
		73:
			dlg.abrir_registro()
		74:
			verificar_atualizacao(true)
		75:
			opts["verificar_atualizacoes"] = not bool(opts.get("verificar_atualizacoes", true))
			menus["Ajuda"].set_item_checked(menus["Ajuda"].get_item_index(75), bool(opts["verificar_atualizacoes"]))
			salvar_config()
			set_status("Verificação de atualizações ao abrir %s." % ["ligada" if opts["verificar_atualizacoes"] else "desligada"])
		72:
			dlg.mensagem("Créditos", "%s %s\n\nSoftware livre para dimensionamento de coletores de esgoto, com referência às normas brasileiras:\n- ABNT NBR 9649:1986 — Projeto de redes coletoras de esgoto sanitário;\n- ABNT NBR 12207:2016 — Projeto de interceptores de esgoto sanitário.\n\nInspirado no CEsg (FCTH) e no plugin QEsg do QGIS.\n\nDesenvolvido pelo CESAM-UEMS." % [APP_NAME, VERSAO])


## Exporta o perfil em PNG (requer renderização; no modo headless devolve ok=false).
func exportar_perfil_png(rows: Array, titulo: String, path: String, grid_modo := 0, escala := {}) -> Dictionary:
	var b := _bloqueio("perfil")
	if not b.is_empty():
		return b
	if DisplayServer.get_name() == "headless":
		return {"ok": false, "motivo": "renderização indisponível no modo headless"}
	var sv := SubViewport.new()
	sv.size = Vector2i(1600, 900)
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cp = load("res://profile_view.gd").new()
	cp.size = Vector2(1600, 900)
	cp.grid_modo = grid_modo
	if not escala.is_empty():
		cp.escala = escala.duplicate()
	cp.set_data(rows, titulo)
	sv.add_child(cp)
	add_child(sv)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	sv.queue_free()
	if img == null or img.is_empty():
		return {"ok": false, "motivo": "não foi possível renderizar o perfil"}
	var ok := gravar_bytes(path, img.save_png_to_buffer())
	set_status("Imagem do perfil salva em %s" % path if ok else "Falha ao salvar a imagem do perfil.")
	return {"ok": ok, "motivo": "" if ok else "falha ao gravar " + path, "tamanho": img.get_size()}


func abrir_exportacao_planta() -> void:
	var janela := preload("res://exportacao_planta.gd").new()
	add_child(janela)
	janela.iniciar(self)


func _exportar_planta() -> void:
	pedir_arquivo("salvar", ["*.dxf ; Desenho DXF"], _safe_name() + "-planta.dxf", exportar_planta)


## Nota na legenda da planta exportada sem resultados (EVAL-104: não pode parecer planta final).
const NOTA_TRACADO := "TRAÇADO SEM RESULTADOS DE DIMENSIONAMENTO (não é planta final)"


func _exportar_memorial(path: String) -> void:
	exportar_memorial(path)


# ------------------------------------------------------------------ cadastro e SIG (Fase 3)

func importar_ligacoes(path: String) -> Dictionary:
	var a: Dictionary = proj["area"]
	var r := Cadastro.importar_ligacoes(path, Rect2(float(a["e0"]), float(a["n0"]), float(a["le"]), float(a["ln"])))
	if not bool(r["ok"]):
		dlg.mensagem("Ligações", str(r["erro"]))
		registro.aviso("Importação de ligações falhou (%s): %s" % [path, r["erro"]])
		return r
	Cadastro.associar(proj, r["registros"])
	proj["ligacoes"] = r["registros"]
	var rs: Dictionary = r["resumo"]
	var pc: Dictionary = rs["por_categoria"]
	var msg := "%d ligações lidas (%d identificadores): %d válidas, %d duplicadas, %d fora da área, %d sem consumo, %d sem coordenada, %d inválidas." % [
		rs["lidos"], rs["ids_unicos"], pc["válida"], pc["duplicada"], pc["fora da área"], pc["sem consumo"], pc["sem coordenada"], pc["inválida"]]
	set_status(msg)
	if int(rs["lidos"]) > int(pc["válida"]):
		registro.aviso("Ligações (%s): %s" % [path.get_file(), msg])
	on_changed("cadastro")
	return r


func exportar_relatorio_ligacoes(path: String) -> Dictionary:
	var ok := gravar_texto(path, Cadastro.relatorio_csv(proj.get("ligacoes", [])), true)
	return {"ok": ok}


func importar_bacias(path: String) -> Dictionary:
	var g := Geo.ler(path)
	if not bool(g["ok"]):
		dlg.mensagem("Bacias", str(g["erro"]))
		registro.aviso("Importação de bacias falhou (%s): %s" % [path, g["erro"]])
		return g
	var bacias: Array = []
	for f in g["features"]:
		var pr: Dictionary = f.get("properties", {})
		var geom: Dictionary = f.get("geometry", {})
		if str(geom.get("type", "")) != "Polygon":
			continue
		var anel: Array = geom["coordinates"][0]
		bacias.append({"id": str(pr.get("id", "B%d" % (bacias.size() + 1))), "nome": str(pr.get("nome", "")),
			"pai": str(pr.get("pai", "")), "trecho_saida": str(pr.get("trecho_saida", "")), "poligono": anel})
	proj["bacias"] = bacias
	var erros := Cadastro.validar_bacias(proj)
	for e in erros:
		registro.aviso("Bacias: " + e)
	if not erros.is_empty():
		dlg.mensagem("Bacias — avisos", "• " + "\n• ".join(PackedStringArray(erros)))
	set_status("%d bacia(s) importada(s)." % bacias.size())
	on_changed("cadastro")
	if not bacias.is_empty() and proj.get("nodes", []).is_empty():
		plan.ajuste_maximo()
	return {"ok": true, "bacias": bacias, "erros": erros}


func importar_interferencias(path: String) -> Dictionary:
	var r := Geo.importar_interferencias(path)
	if not bool(r["ok"]):
		dlg.mensagem("Interferências", str(r["erro"]))
		registro.aviso("Importação de interferências falhou (%s): %s" % [path, r["erro"]])
		return r
	var atual: Dictionary = proj.get("interferencias", {"crs": r["crs"], "camadas": [], "feicoes": []})
	if not atual.has("camadas") or not atual["camadas"] is Array: atual["camadas"] = []
	if not atual.has("feicoes") or not atual["feicoes"] is Array: atual["feicoes"] = []
	if atual["feicoes"].is_empty(): atual["crs"] = r["crs"]
	elif str(atual.get("crs", "")) != str(r["crs"]):
		var erro_crs := "A nova camada de interferências usa CRS %s, diferente do CRS %s das camadas já carregadas." % [r["crs"], atual.get("crs", "")]
		dlg.mensagem("CRS incompatível", erro_crs)
		return {"ok": false, "erro": erro_crs}
	for camada in r["camadas"]:
		if not atual["camadas"].has(camada): atual["camadas"].append(camada)
	for feat in r["feicoes"]: atual["feicoes"].append(feat)
	var fontes: Array = atual.get("arquivos", []) if atual.get("arquivos", []) is Array else []
	fontes.append(path.get_file()); atual["arquivos"] = fontes
	proj["interferencias"] = atual
	for a in r["avisos"]:
		registro.aviso("Interferências: " + str(a))
	set_status("%d interferência(s) em %d camada(s): %s." % [r["feicoes"].size(), r["camadas"].size(), ", ".join(PackedStringArray(r["camadas"]))])
	on_changed("cadastro")
	if not r["feicoes"].is_empty() and proj.get("nodes", []).is_empty():
		plan.ajuste_maximo()
	return r


func exportar_interferencias(path: String) -> Dictionary:
	return {"ok": gravar_texto(path, Geo.exportar_interferencias(proj.get("interferencias", {})))}


func exportar_rede_geojson(path: String) -> Dictionary:
	var ok := gravar_texto(path, Geo.exportar_rede(proj))
	if ok:
		set_status("Rede exportada em GeoJSON: " + path)
	return {"ok": ok}


func importar_rede_geojson(path: String) -> Dictionary:
	var r := Geo.importar_rede(path, Calc.default_params(), db)
	if not bool(r["ok"]):
		dlg.mensagem("Rede GeoJSON", str(r["erro"]))
		registro.aviso("Importação de rede GeoJSON falhou (%s): %s" % [path, r["erro"]])
		return r
	var conv := Net.ajustar_tipos(r["proj"])
	_set_projeto(r["proj"], "")
	plan.ajuste_maximo()
	set_status("Rede importada de %s: %d nós e %d trechos.%s" % [path.get_file(), proj["nodes"].size(), proj["trechos"].size(),
		" %d nó(s) com 2 ou mais entradas passaram a PV." % conv.size() if not conv.is_empty() else ""])
	r["convertidos"] = conv
	return r


func texto_balanco() -> String:
	var b := Cadastro.balanco(proj)
	var s := "BALANÇO DE CONTRIBUIÇÕES (ligações → bacias → trechos)\n\n"
	s += "População válida: %s hab\nConsumo válido: %s l/dia\n" % [fmt(b["populacao_valida"], 0), fmt(b["consumo_valido_l_dia"], 1)]
	s += "Vazão das ligações válidas: %s l/s\nVazão lançada nos trechos: %s l/s\n\n" % [fmt(b["q_validas"], 6), fmt(b["q_lancada"], 6)]
	for bid in b["por_bacia"].keys():
		var x: Dictionary = b["por_bacia"][bid]
		s += "Bacia %s: %d ligações, %s hab, %s l/dia, %s l/s\n" % [bid, x["ligacoes"], fmt(x["populacao"], 0), fmt(x["consumo_l_dia"], 1), fmt(x["q"], 6)]
	if not b["nao_lancadas"].is_empty():
		s += "\nLigações válidas sem destino: %s\n" % ", ".join(PackedStringArray(b["nao_lancadas"]))
	for e in b["erros"]:
		s += "ERRO: %s\n" % e
	return s


func _definir_data_dir(path: String) -> void:
	opts["data_dir"] = path
	salvar_config()
	set_status("Pasta de dados: " + path)


func _definir_banco(path: String) -> void:
	opts["db_path"] = path
	salvar_config()
	db = Db.carregar(path)
	on_changed("banco")
	set_status("Banco de dados selecionado: " + path)


func _definir_prefixo(t: String) -> void:
	if t != "":
		opts["prefixo"] = t.substr(0, 200)
		salvar_config()


func _novo_com_imagem(path: String) -> void:
	_novo()
	proj["imagem"] = path
	plan.set_imagem(path)
	plan.sem_zoom()
	set_status("Imagem de fundo: %s. Ajuste a área de trabalho às dimensões reais da imagem." % path.get_file())
	dlg.abrir_area()


## Del / Trechos › Apaga seleção: confere as regras da rede e pede confirmação.
func apagar_selecao() -> void:
	plan.encerrar_tracado()
	if not plan.tem_selecao():
		set_status("Selecione o que apagar: clique num nó ou trecho, ou arraste uma caixa de seleção na área vazia.")
		return
	var trs: Dictionary = plan.marked.duplicate()
	var nos: Dictionary = plan.sel_nos.duplicate()
	var sim := Net.simular_apagar(proj, trs, nos)
	if not bool(sim["ok"]):
		alertar("Não é possível apagar", "\n\n".join(PackedStringArray(sim["erros"])) + "\n\nA rede não pode ficar com trechos sem saída.")
		return
	apagar_pendente = {"trechos": trs, "nos": nos}
	apagar_dialog.dialog_text = texto_confirmar_apagar(trs, nos, sim)
	apagar_dialog.popup_centered()


func texto_confirmar_apagar(trs: Dictionary, nos: Dictionary, sim: Dictionary) -> String:
	var nm := Net.node_map(proj)
	var tm := Net.trecho_map(proj)
	var partes: Array = []
	if nos.size() == 1 and trs.is_empty():
		var nid := int(nos.keys()[0])
		partes.append("Deseja mesmo apagar o ponto (nó) %s?" % (str(nm[nid]["nome"]) if nm.has(nid) else str(nid)))
	else:
		var t_nomes: Array = []
		for tid in trs.keys():
			if tm.has(int(tid)):
				t_nomes.append(str(tm[int(tid)]["nome"]))
		var n_nomes: Array = []
		for nid in nos.keys():
			if nm.has(int(nid)):
				n_nomes.append(str(nm[int(nid)]["nome"]))
		var lista := func(a: Array) -> String:
			return ", ".join(PackedStringArray(a.slice(0, 12))) + (" …" if a.size() > 12 else "")
		partes.append("Deseja mesmo apagar a seleção?")
		if not n_nomes.is_empty():
			partes.append("Pontos (nós): %s" % lista.call(n_nomes))
		if not t_nomes.is_empty():
			partes.append("Trechos: %s" % lista.call(t_nomes))
	partes.append("")
	partes.append("Serão removidos %d trecho(s) e %d nó(s)." % [int(sim["n_trechos"]), int(sim["n_nos"])])
	if not sim["unidos"].is_empty():
		partes.append("Trechos unidos no lugar dos pontos intermediários: %s." % ", ".join(PackedStringArray(sim["unidos"])))
	partes.append("Ctrl+Z desfaz.")
	return "\n".join(PackedStringArray(partes))


## Apaga trechos e nós aplicando as regras (Net.simular_apagar). Sem confirmação: usado depois
## do diálogo e pelos testes. Retorna o resultado da simulação.
func executar_apagar(trs: Dictionary, nos: Dictionary) -> Dictionary:
	plan.encerrar_tracado()
	var sim := Net.simular_apagar(proj, trs, nos)
	if not bool(sim["ok"]):
		alertar("Não é possível apagar", "\n\n".join(PackedStringArray(sim["erros"])))
		return sim
	proj["nodes"] = sim["nodes"]
	proj["trechos"] = sim["trechos"]
	plan.limpar_selecao()
	on_changed("apagar")
	set_status("%d trecho(s) e %d nó(s) apagado(s)%s. Ctrl+Z desfaz." % [int(sim["n_trechos"]), int(sim["n_nos"]),
		"; trechos unidos: " + ", ".join(PackedStringArray(sim["unidos"])) if not sim["unidos"].is_empty() else ""])
	return sim


## Compatibilidade: apaga a seleção atual sem pedir confirmação.
func apagar_marcados() -> Dictionary:
	if not plan.tem_selecao():
		set_status("Selecione os trechos ou nós antes de apagar.")
		return {"ok": false, "erros": ["nada selecionado"]}
	return executar_apagar(plan.marked.duplicate(), plan.sel_nos.duplicate())


func _dividir() -> void:
	if plan.marked.is_empty():
		return
	var k := 0
	for tid in plan.marked.keys():
		var novo := Net.dividir(proj, db, int(tid))
		if novo.is_empty():
			continue
		k += 1
		if str(opts.get("cota_modo", "int")) != "none":
			var cr := cota_auto(Net.pos(novo))
			if bool(cr["ok"]):
				novo["ct"] = snappedf(float(cr["z"]), 0.001)
				novo["ct_ok"] = true
	plan.marked.clear()
	on_changed("dividir")
	set_status("%d trecho(s) dividido(s) ao meio." % k)


func deslocar_trecho(tid: int, dist: float, esquerda: bool) -> void:
	var movidos := Net.deslocar_trecho(proj, tid, dist, esquerda)
	if movidos.is_empty():
		return
	for n in movidos:
		if str(opts.get("cota_modo", "int")) != "none":
			var cr := cota_auto(Net.pos(n))
			if bool(cr["ok"]):
				n["ct"] = snappedf(float(cr["z"]), 0.001)
	on_changed("deslocar")
	set_status("Trecho %s deslocado %s m para a %s." % [str(Net.trecho_map(proj)[tid]["nome"]), fmt(dist, 2), "esquerda" if esquerda else "direita"])


func perfil() -> void:
	if not resultados_validos or not resultados_atuais:
		dlg.mensagem("Perfil", "O perfil está disponível somente após o dimensionamento (Ctrl+D).")
		return
	if plan.marked.is_empty():
		dlg.mensagem("Perfil", "Marque os trechos: Ctrl + botão 1 sobre a seta de um trecho,\nou Shift + botão 1 para marcar o coletor inteiro.")
		return
	var ordem: Array = Net.ordem(proj)["order"]
	var rows: Array = []
	var nomes: Array = []
	for tid in ordem:
		if plan.marked.has(tid) and results["rows"].has(tid):
			rows.append(results["rows"][tid])
			if not str(results["rows"][tid]["coletor"]) in nomes:
				nomes.append(str(results["rows"][tid]["coletor"]))
	if rows.is_empty():
		return
	if not preparar_perfil(rows):
		dlg.mensagem("Perfil", "Marque um caminho contínuo no sentido do escoamento, sem ramificações.")
		return
	var titulo := "Perfil — coletor %s  (%s a %s)%s" % [", ".join(PackedStringArray(nomes)), rows[0]["nome"], rows[-1]["nome"],
		"  [DESATUALIZADO / NÃO APROVADO]" if motivo_bloqueio() != "" else ""]
	dlg.abrir_perfil(rows, titulo)



func preparar_perfil(rows: Array) -> bool:
	var entradas := {}
	for outra in results.rows.values():
		var no := int(outra.nf)
		if not entradas.has(no):
			entradas[no] = []
		entradas[no].append(outra)
	for k in rows.size():
		var r: Dictionary = rows[k].duplicate()
		if k > 0 and int(rows[k - 1].nf) != int(r.ni):
			return false
		var dados_no: Dictionary = results.nodes.get(int(r.ni), {})
		r["queda_no"] = dados_no.get("queda", 0.0)
		r["tipo_no"] = dados_no.get("tipo", "")
		r["tq_no"] = dados_no.get("tq", false)
		r["afluentes"] = []
		for entrada in entradas.get(int(r.ni), []):
			if k == 0 or int(entrada.id) != int(rows[k - 1].id):
				r.afluentes.append("%s (%s L/s)" % [entrada.nome, fmt(entrada.qj_f, 3)])
		rows[k] = r
	const InterferenciasPerfil = preload("res://interferencias_perfil.gd")
	var cadastro: Dictionary = proj.get("interferencias", {})
	var epsg := Gpkg.epsg(str(proj.get("referencia", {}).get("crs", "")))
	var visiveis := []
	var ignoradas := 0
	for f in cadastro.get("feicoes", []):
		if not _layer_visible("interferencia:" + str(f.camada)):
			continue
		var origem := Gpkg.epsg(str(f.get("crs", cadastro.get("crs", ""))).replace("::", ":"))
		if epsg > 0 and origem > 0 and origem != epsg:
			ignoradas += 1
			continue
		visiveis.append(f)
	if not visiveis.is_empty():
		InterferenciasPerfil.anexar(rows, Net.node_map(proj), visiveis)
	if ignoradas:
		set_status("Interferências omitidas do perfil por divergência de EPSG: %d" % ignoradas)
	return not rows.is_empty()


func _localizar(texto: String, proxima: bool) -> void:
	busca = texto
	if texto == "":
		return
	if view == "planilhas":
		var gt: GridTable = tables[SHEETS[sheets.current_tab][0]]
		if not gt.localizar(texto, proxima):
			set_status("\"%s\" não encontrado nesta planilha." % texto)
		return
	var n := Net.achar_no(proj, texto)
	if not n.is_empty():
		plan.centralizar(Net.pos(n))
		set_status("Nó %s localizado." % str(n["nome"]))
		return
	var t := Net.achar_trecho(proj, texto)
	if not t.is_empty():
		var nodes := Net.node_map(proj)
		plan.centralizar((Net.pos(nodes[int(t["ni"])]) + Net.pos(nodes[int(t["nf"])])) / 2.0)
		set_status("Trecho %s localizado." % str(t["nome"]))
		return
	set_status("Elemento \"%s\" não encontrado." % texto)


func abrir_no(nid: int) -> void:
	dlg.abrir_no(nid)


func abrir_trecho(tid: int) -> void:
	dlg.abrir_trecho(tid)


# ------------------------------------------------------------------ arquivos

func pedir_arquivo(modo: String, filtros: Array, nome: String, cb: Callable, titulo_dialogo: String = "") -> void:
	if _dialogo_aberto() and not file_dialog.visible:
		set_status("Feche a janela atual antes de abrir outro diálogo.")
		return
	file_cb = cb
	file_dialog.clear_filters()
	for f in filtros:
		file_dialog.add_filter(str(f))
	file_ext = ""
	if filtros.size() > 0:
		file_ext = str(filtros[0]).split(";")[0].strip_edges().replace("*", "")
	match modo:
		"abrir":
			file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
			file_dialog.title = "Abrir"
		"pasta":
			file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_DIR
			file_dialog.title = "Pasta de dados"
		_:
			file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
			file_dialog.title = "Salvar"
	if titulo_dialogo != "":
		file_dialog.title = titulo_dialogo
	file_dialog.current_dir = _data_dir()
	file_dialog.current_file = nome
	file_dialog.popup_centered_clamped(Vector2i(900, 560))


func _on_file_selected(path: String) -> void:
	if file_dialog.file_mode == FileDialog.FILE_MODE_SAVE_FILE and path.get_extension() == "" and file_ext != "":
		path += file_ext
	if file_cb.is_valid():
		file_cb.call(path)


## Grava de forma atômica: escreve num temporário e só então substitui o arquivo (T5-06).
## Se algo falhar, o arquivo anterior fica intacto e a falha é registrada.
func gravar_bytes(path: String, dados: PackedByteArray, avisar := true) -> bool:
	var tmp := path + ".tmp~"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	var err := FileAccess.get_open_error() if f == null else OK
	if f != null:
		f.store_buffer(dados)
		err = f.get_error()
		f.close()
		if err == OK:
			err = DirAccess.rename_absolute(tmp, path)
		if err != OK and FileAccess.file_exists(tmp):
			DirAccess.remove_absolute(tmp)
	if err != OK:
		if avisar:
			set_status("Não foi possível gravar em %s (%s). Nada foi alterado." % [path, error_string(err)])
		registro.aviso("Falha ao gravar %s (código %d: %s); o arquivo anterior foi preservado." % [path, err, error_string(err)])
		return false
	return true


func gravar_texto(path: String, text: String, bom := false, avisar := true) -> bool:
	var b := PackedByteArray()
	if bom:
		b.append_array(PackedByteArray([0xEF, 0xBB, 0xBF]))
	b.append_array(text.to_utf8_buffer())
	return gravar_bytes(path, b, avisar)


## Troca valores não representáveis em JSON (NaN, infinito) por null.
func _sanear(v):
	if v is float:
		return null if (is_nan(v) or is_inf(v)) else v
	if v is Dictionary:
		var d := {}
		for k in v.keys():
			d[str(k)] = _sanear(v[k])
		return d
	if v is Array:
		var a: Array = []
		for x in v:
			a.append(_sanear(x))
		return a
	if v is Vector2:
		return [v.x, v.y]
	return v


func _safe_name() -> String:
	var n := current_path.get_file().get_basename() if current_path != "" else str(proj["info"].get("projeto", "projeto"))
	n = n.strip_edges()
	return (n if n != "" else "projeto").validate_filename()


func _ask_discard(action: String) -> void:
	if dirty:
		confirm_action = action
		confirm_dialog.popup_centered()
	else:
		_do_action(action)


func _do_action(action: String) -> void:
	if action.begins_with("abrir_recente:"):
		_load_from(action.substr(14))
		return
	match action:
		"novo":
			_novo()
			dlg.abrir_area()
		"novo_imagem":
			pedir_arquivo("abrir", ["*.png, *.jpg, *.jpeg, *.bmp, *.webp, *.svg ; Imagens"], "", _novo_com_imagem)
		"abrir":
			pedir_arquivo("abrir", ["*.oesg, *.gpkg, *.esg ; Projetos OpenEsg", "*.oesg ; Projeto OpenEsg", "*.gpkg ; Projeto GeoPackage", "*.esg ; Projeto ESG", "*.json ; JSON"], "", _load_from)
		"importar_rede":
			pedir_arquivo("abrir", ["*.geojson, *.json ; GeoJSON"], "", importar_rede_geojson)
		"exemplo":
			_set_projeto(Net.exemplo(Calc.default_params(), db), "")
			executar_calculo(false)
			_reiniciar_historico()
			dirty = false
			_update_title()
			plan.ajuste_maximo()
			set_status("Rede de exemplo carregada.")
		"fim":
			_perguntar_salvar_ao_fechar()
		"reiniciar":
			salvar_config()
			registro.acao("Atualização: reiniciando na versão nova")
			OS.create_process(OS.get_executable_path(), [])
			get_tree().quit()


func _novo() -> void:
	_set_projeto(Net.novo_projeto(Calc.default_params()), "")
	plan.sem_zoom()
	_mostrar("tracado")
	set_status("Novo projeto. Leia a topografia (Arquivos › Lê DXF…) ou comece o traçado com o botão 2.")


func _set_projeto(p: Dictionary, path: String) -> void:
	proj = p
	if not proj.get("camadas", {}) is Dictionary:
		proj["camadas"] = {}
	topo.from_dict(proj.get("topo", {}))
	_carregar_mde_projeto()
	_limpar_filtros_obs()
	results = {}
	resultados_validos = false
	resultados_atuais = false
	current_path = path
	registro.projeto(path)
	dirty = false
	plan.limpar_selecao()
	plan.cancelar()
	plan.rastro = {}
	plan.trechos_destaque.clear()
	plan.destaque = Vector2(NAN, NAN)
	plan.set_imagem(str(proj.get("imagem", "")))
	if not topo.vazio():
		opts["cota_modo"] = "int" if topo.tem_curvas() else ("prx" if topo.tem_pontos() else ("mde" if topo.mde != null else "none"))
	_update_title()
	_refresh_layer_tree()
	_atualizar_menus()
	_atualizar_stale()
	plan.redesenhar()
	if view == "planilhas":
		_refresh_sheet(sheets.current_tab)
	_reiniciar_historico()


func _salvar_como() -> void:
	pedir_arquivo("salvar", ["*.oesg ; Projeto OpenEsg (padrão)", "*.gpkg ; Projeto GeoPackage", "*.esg ; Projeto ESG"], _safe_name() + ".oesg", func (path): _save_to(path))


func _dados_projeto() -> Dictionary:
	proj["topo"] = topo.to_dict()
	proj["formato"] = "dimesgoto"
	proj["versao"] = 3
	var dados := proj.duplicate()
	dados["banco"] = Db.identificacao(db)
	dados["resultados"] = {"dados": results, "validos": resultados_validos, "atuais": resultados_atuais}
	return dados


func salvar_preferencia_dxf(config: Dictionary) -> void:
	if proj.get("dxf_exportacao", {}) == config: return
	proj["dxf_exportacao"] = config.duplicate(true)
	dirty = true
	_update_title()


func _save_to(path: String, notificar := true) -> bool:
	var ext := path.get_extension().to_lower()
	var motivo := ""
	if not ext in ["oesg", "gpkg", "esg", "json"]:
		motivo = "Use .oesg (OpenEsg), .esg ou .gpkg (GeoPackage)."
	elif ext == "gpkg":
		motivo = Gpkg.motivo_impede_gravacao(path)
	if motivo != "":
		set_status("Projeto NÃO salvo: " + motivo)
		registro.aviso("Falha ao salvar projeto %s: %s" % [path, motivo])
		if notificar:
			_mensagem_arquivo("Salvamento do projeto", path, "Projeto salvo com êxito.", "Não foi possível salvar o projeto.", false, "Motivo: " + motivo)
		return false
	var dados := _dados_projeto()
	var texto := JSON.stringify(_sanear(dados), "  ")
	var ok := false
	if ext == "gpkg":
		var bytes := Gpkg.projeto(proj, results if motivo_bloqueio() == "" else {}, texto)
		if not bytes.is_empty():
			ok = gravar_bytes(path, bytes)
	else:
		ok = gravar_texto(path, texto)
	if ok:
		current_path = path
		dirty = false
		_lembrar_recente(path)
		_update_title()
		set_status("Projeto salvo: " + path)
		if notificar:
			_mensagem_arquivo("Salvamento do projeto", path, "O projeto foi salvo com êxito.", "Não foi possível salvar o projeto.", true)
		return true
	set_status("Projeto NÃO salvo: falha ao gravar %s. O arquivo anterior foi preservado." % path)
	if notificar:
		_mensagem_arquivo("Salvamento do projeto", path, "Projeto salvo com êxito.", "Não foi possível salvar o projeto.", false,
			"A gravação falhou; o arquivo anterior foi preservado.")
	return false


func _normalizar(data: Dictionary) -> Dictionary:
	var p := Net.novo_projeto(Calc.default_params())
	if data.get("dxf_exportacao") is Dictionary:
		p["dxf_exportacao"] = data["dxf_exportacao"].duplicate(true)
	for k in ["info", "area", "topo", "interferencias", "camadas", "outras", "mde"]:
		if data.get(k) is Dictionary:
			p[k] = data[k]
		elif k == "outras" and data.get(k) is Array:
			p[k] = data[k]
	if data.get("referencia") is Dictionary:
		for k in p["referencia"].keys():
			if data["referencia"].has(k):
				p["referencia"][k] = str(data["referencia"][k])
	if data.get("bacias") is Array:
		p["bacias"] = data["bacias"]
	if data.get("ligacoes") is Array:
		var regs: Array = []
		for r in data["ligacoes"]:
			if r is Dictionary:
				var x: Dictionary = r.duplicate()
				for k in ["e", "n", "dist", "populacao", "consumo"]:
					x[k] = float(x[k]) if (x.get(k) is float or x.get(k) is int) else NAN
				if x.has("linha"):
					x["linha"] = int(x["linha"])
				x["trecho"] = int(x.get("trecho", -1)) if x.get("trecho") != null else -1
				x["problemas"] = x.get("problemas", []) if x.get("problemas") is Array else []
				x["valido"] = bool(x.get("valido", false))
				regs.append(x)
		p["ligacoes"] = regs
	p["imagem"] = str(data.get("imagem", ""))
	var lp = data.get("params", {})
	if lp is Dictionary:
		for k in lp.keys():
			if p["params"].has(k):
				var dv = p["params"][k]
				p["params"][k] = bool(lp[k]) if dv is bool else (int(lp[k]) if dv is int else float(lp[k]))
	for k in ["n0", "e0", "ln", "le", "grid"]:
		p["area"][k] = float(p["area"].get(k, 0.0))
	var nds: Array = []
	for n in data.get("nodes", []):
		if not n is Dictionary:
			continue
		nds.append({"id": int(n.get("id", 0)), "nome": str(n.get("nome", "")), "e": float(n.get("e", 0.0)), "n": float(n.get("n", 0.0)),
			"ct": float(n.get("ct", 0.0)), "ct_ok": bool(n.get("ct_ok", true)), "tipo": str(n.get("tipo", "PV")),
			"qp_i": float(n.get("qp_i", 0.0)), "qp_f": float(n.get("qp_f", 0.0))})
		if n.has("tipo_base"): nds[-1]["tipo_base"] = str(n.tipo_base)
	p["nodes"] = nds
	var trs: Array = []
	for t in data.get("trechos", []):
		if not t is Dictionary:
			continue
		var base := Net.trecho_padrao(db)
		for k in base.keys():
			if t.has(k):
				var dv = base[k]
				base[k] = bool(t[k]) if dv is bool else (str(t[k]) if dv is String else float(t[k]))
		base["id"] = int(t.get("id", 0))
		base["nome"] = str(t.get("nome", ""))
		base["ni"] = int(t.get("ni", 0))
		base["nf"] = int(t.get("nf", 0))
		base["coletor"] = str(t.get("coletor", "C1"))
		base["material"] = Db.normalizar_nome_material(str(base.get("material", "")))
		trs.append(base)
	p["trechos"] = trs
	return p


## Erros de formato e de tipos de um arquivo de projeto (T5-04). Referências entre nós e
## trechos não são verificadas aqui: o motor de cálculo as aponta como erro estrutural.
func _validar_arquivo(data) -> Array:
	if not data is Dictionary:
		return ["o conteúdo não é um projeto (arquivo vazio ou JSON inválido)"]
	if data.has("parametros") and data.has("trechos") and not data.has("nodes"):
		return [] if data["trechos"] is Array else ["lista de trechos inválida no projeto da versão anterior"]
	var e: Array = []
	if not data.has("nodes") and not data.has("trechos"):
		return ["não é um projeto do %s (faltam as listas de nós e de trechos)" % APP_NAME]
	if not data.get("nodes") is Array:
		e.append("projeto sem a lista de nós (\"nodes\")")
	if not data.get("trechos") is Array:
		e.append("projeto sem a lista de trechos (\"trechos\")")
	if not e.is_empty():
		return e
	var num := func(v): return v is float or v is int
	for k in data["nodes"].size():
		var n = data["nodes"][k]
		if not n is Dictionary:
			e.append("nó nº %d: registro inválido" % (k + 1))
			continue
		for c in ["id", "e", "n", "ct"]:
			if not num.call(n.get(c)):
				e.append("nó nº %d (%s): campo \"%s\" ausente ou não numérico (%s)" % [k + 1, str(n.get("nome", "?")), c, str(n.get(c))])
	for k in data["trechos"].size():
		var t = data["trechos"][k]
		if not t is Dictionary:
			e.append("trecho nº %d: registro inválido" % (k + 1))
			continue
		for c in ["id", "ni", "nf"]:
			if not num.call(t.get(c)):
				e.append("trecho nº %d (%s): campo \"%s\" ausente ou não numérico (%s)" % [k + 1, str(t.get("nome", "?")), c, str(t.get(c))])
		for c in ["d", "cc_m", "cc_j", "ext_fix", "recob", "pmax"]:
			if t.has(c) and not num.call(t[c]):
				e.append("trecho nº %d (%s): campo \"%s\" não numérico (%s)" % [k + 1, str(t.get("nome", "?")), c, str(t[c])])
	if data.has("params") and not data["params"] is Dictionary:
		e.append("parâmetros (\"params\") inválidos")
	elif data.get("params") is Dictionary:
		for k in data["params"].keys():
			var v = data["params"][k]
			if Calc.default_params().has(k) and not (num.call(v) or v is bool):
				e.append("parâmetro \"%s\" com tipo inválido (%s)" % [k, str(v)])
	return e


func _load_from(path: String) -> bool:
	var texto := ""
	var erros: Array = []
	if path.get_extension().to_lower() == "gpkg":
		var gpkg := Gpkg.ler_projeto(path)
		if gpkg["ok"]:
			texto = gpkg["texto"]
		else:
			erros.append(gpkg["erro"])
	else:
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			set_status("Não foi possível abrir %s." % path)
			registro.aviso("Falha ao abrir %s (%s)" % [path, error_string(FileAccess.get_open_error())])
			return false
		texto = f.get_as_text()
		f.close()
	var j := JSON.new()
	var err_json := j.parse(texto) if erros.is_empty() else ERR_PARSE_ERROR
	var data = j.data if err_json == OK else null
	if not erros.is_empty():
		pass
	elif texto.strip_edges() == "":
		erros = ["o arquivo está vazio"]
	elif err_json != OK:
		erros = ["JSON inválido na linha %d: %s (arquivo corrompido ou incompleto)" % [j.get_error_line(), j.get_error_message()]]
	else:
		erros = _validar_arquivo(data)
	if not erros.is_empty():
		var lista := erros.slice(0, 8)
		dlg.mensagem("Arquivo corrompido ou inválido", "O arquivo %s não pôde ser aberto:\n• %s%s\n\nO projeto atual foi mantido." % [
			path.get_file(), "\n• ".join(PackedStringArray(lista)), "\n• … (+%d)" % (erros.size() - lista.size()) if erros.size() > lista.size() else ""])
		registro.aviso("Projeto rejeitado (%s): %s" % [path, "; ".join(PackedStringArray(erros))])
		set_status("Projeto não aberto: arquivo inválido. O projeto atual foi mantido.")
		return false
	var p: Dictionary
	var msg := "Projeto aberto: " + path
	if data.has("nodes"):
		p = _normalizar(data)
	else:
		p = Net.migrar_v2(data, Calc.default_params(), db)
		msg = "Projeto da versão anterior convertido. As extensões foram mantidas (Fixa Ext.); a planta é esquemática — ajuste os nós se quiser."
	# regras de tipo da fase 8: nó de passagem com 2+ entradas é PV (SPEC-8.03)
	var conv := Net.ajustar_tipos(p)
	if not conv.is_empty():
		var nomes: Array = []
		for c in conv:
			nomes.append("%s (era %s)" % [str(c["nome"]), str(c["de"])])
		msg += " — %d nó(s) com 2 ou mais entradas passaram a PV: %s." % [conv.size(), ", ".join(PackedStringArray(nomes))]
		registro.aviso("Ao abrir %s: nós convertidos em PV por terem 2+ entradas: %s" % [path, ", ".join(PackedStringArray(nomes))])
	var meio := Net.tls_no_meio(p)
	if not meio.is_empty():
		msg += " — %d TL(s) recebem rede: escolha o tipo na janela do nó (ver alertas ao dimensionar)." % meio.size()
	_set_projeto(p, path)
	set_status(msg)
	if data.get("banco") is Dictionary:
		_restaurar_banco(data["banco"])
	if data.get("resultados") is Dictionary:
		_restaurar_resultados(data["resultados"])
		if not conv.is_empty():
			resultados_atuais = false
			_atualizar_stale()
	_lembrar_recente(path)
	plan.ajuste_maximo()
	return true


func _restaurar_banco(b: Dictionary) -> void:
	var arq := str(b.get("arquivo", ""))
	if arq != "" and arq != _db_file() and FileAccess.file_exists(arq):
		opts["db_path"] = "" if arq == DB_PADRAO else arq
		db = Db.carregar(arq)
		salvar_config()
	if Db.hash_conteudo(db) != str(b.get("hash", "")):
		var msg := "O banco de itens de custo atual (%s) difere do usado quando o projeto foi salvo (%s, versão %s)." % [
			db_path_exibicao(), arq if arq != "" else "padrão", str(b.get("versao", "?"))]
		registro.aviso(msg)
		set_status(msg)


func _restaurar_resultados(r: Dictionary) -> void:
	var dados = r.get("dados", {})
	if not dados is Dictionary or dados.is_empty():
		return
	# o JSON devolve todo número como float: restaura chaves e campos inteiros
	for chave in ["rows", "nodes"]:
		var conv := {}
		var orig = dados.get(chave, {})
		if orig is Dictionary:
			for k in orig.keys():
				conv[int(k)] = orig[k]
		dados[chave] = conv
	for row in dados["rows"].values():
		# rug_iter_i/f (iterações do ajuste de rugosidade) entraram no motor 4.x
		for k in ["id", "ni", "nf", "status", "rug_iter_i", "rug_iter_f"]:
			if row.get(k) is float:
				row[k] = int(row[k])
	for l in dados.get("orc", {}).get("linhas", []):
		if l.get("dec") is float:
			l["dec"] = int(l["dec"])
		if l.get("unidades") is float:
			l["unidades"] = int(l["unidades"])
	_limpar_filtros_obs()
	results = dados
	resultados_validos = bool(r.get("validos", false))
	resultados_atuais = bool(r.get("atuais", false))
	# segurança: se o projeto/banco não correspondem ao identificador salvo, fica desatualizado
	if resultados_atuais and str(results.get("identificador", "")) != identificador():
		resultados_atuais = false
	_atualizar_menus()
	_atualizar_stale()
	plan.redesenhar()
	if view == "planilhas":
		_refresh_sheet(sheets.current_tab)
	_reiniciar_historico()


func _lembrar_recente(path: String) -> void:
	var rec: Array = opts.get("recentes", [])
	rec.erase(path)
	rec.push_front(path)
	while rec.size() > 4:
		rec.pop_back()
	opts["recentes"] = rec
	salvar_config()
	_atualizar_recentes()


func _atualizar_recentes() -> void:
	var pm: PopupMenu = menus["Projetos recentes"]
	pm.clear()
	var rec: Array = opts.get("recentes", [])
	for k in rec.size():
		pm.add_item("%d. %s" % [k + 1, str(rec[k])], 100 + k)
	if rec.is_empty():
		pm.add_item("(nenhum)", 109)
		pm.set_item_disabled(0, true)


func _ler_dxf(tipo: String) -> void:


	_pedir_vetor(tipo)


func _pedir_vetor(tipo: String) -> void:
	pedir_arquivo("abrir", ["*.dxf ; Desenho DXF", "*.gpkg ; GeoPackage vetorial", "*.shp ; Shapefile"], "", func (path):
		var ext: String = path.get_extension().to_lower()
		if ext != "dxf":
			var vector_info := Vetor.listar(path)
			if not bool(vector_info.get("ok", false)):
				dlg.mensagem("Importar camada", str(vector_info.get("erro", "Falha ao ler arquivo.")))
				return
			var titulos := {"topografia": "Curvas de nível - Seleção de camada", "ruas": "Arruamento / quadras - Seleção de camada",
				"pontos": "Pontos cotados - Seleção de camada", "outras": "Outras - Seleção de camadas"}
			dlg.abrir_layers(titulos.get(tipo, "Selecionar camada"), path, vector_info, [], func (sel): _preparar_importacao_vetorial(path, tipo, sel))
			return
		var dxf_info := Dxf.ler(path)
		if not bool(dxf_info["ok"]):
			dlg.mensagem("Leitura de DXF", str(dxf_info["erro"]))
			registro.aviso("Leitura de DXF falhou (%s): %s" % [path, str(dxf_info["erro"])])
			return
		if dxf_info["layers"].is_empty():
			dlg.mensagem("Leitura de DXF", "Nenhuma entidade reconhecida (Line, Polyline, Lwpolyline, Arc, Circle, Text ou Point).")
			return
		var titulos := {"topografia": "DXF Topografia - Seleção de Layers", "ruas": "DXF Ruas - Seleção de Layers", "pontos": "DXF Pontos Cotados - Seleção de Layers", "outras": "DXF - Outras camadas para consulta"}
		var prefs := {"topografia": ["CURVA", "NIVEL", "TOPO", "CN"], "ruas": ["QUADRA", "RUA", "LOTE", "VIARIO", "VIA", "MEIO"],
			"pontos": ["PTCT", "PONTO", "COTA", "PT"]}
		dlg.abrir_layers(titulos[tipo], path, dxf_info, prefs.get(tipo, []), func (sel): importar_outros_dxf(path, dxf_info, sel) if tipo == "outras" else importar_dxf(path, tipo, sel)))


func _preparar_importacao_vetorial(path: String, tipo: String, sel: Dictionary) -> void:
	if tipo in ["topografia", "pontos"]:
		var campos: Array = ["Z da geometria"]
		for camada in sel.keys():
			var r := Vetor.ler(path, str(camada))
			if not bool(r.get("ok", false)): continue
			for feat in r.get("features", []):
				var props: Dictionary = feat.get("properties", {})
				for nome in props.keys():
					if (props[nome] is int or props[nome] is float) and not campos.has(str(nome)):
						campos.append(str(nome))
		var preferred := ["cota", "z", "elevacao", "elevação", "altitude", "elevation", "nivel"]
		var escolhido := 0
		for i in campos.size():
			if preferred.has(str(campos[i]).to_lower()): escolhido = i; break
		if escolhido > 0:
			var first := str(campos[0]); campos.remove_at(0); campos.insert(0, str(campos[escolhido - 1])); campos[escolhido] = first
		if campos.size() > 1:
			dlg.abrir_campo_elevacao(path, campos, func (campo): _importar_vetores(path, tipo, sel, campo))
		else:
			_importar_vetores(path, tipo, sel, "Z da geometria")
	else:
		_importar_vetores(path, tipo, sel)


func _importar_vetores(path: String, tipo: String, sel: Dictionary, campo_elevacao := "Z da geometria") -> void:
	var todos: Array = []
	var falhas: Array = []
	var camada_adicionada := false
	for camada in sel.keys():
		var r := Vetor.ler(path, str(camada))
		if not bool(r.get("ok", false)):
			falhas.append("%s: %s" % [camada, r.get("erro", "erro de leitura")]); continue
		var crs_src := str(r.get("crs", ""))
		var epsg_src := Gpkg.epsg(crs_src)
		var epsg_proj := Gpkg.epsg(str(proj.get("referencia", {}).get("crs", "")))
		if epsg_src > 0 and epsg_proj > 0 and epsg_src != epsg_proj:
			falhas.append("%s: CRS EPSG:%d diferente do projeto EPSG:%d; reprojete a camada antes de importar." % [camada, epsg_src, epsg_proj]); continue
		if tipo == "outras":
			var externas: Array = proj.get("outras", [])
			var ident := "%s | %s" % [path.get_file(), str(camada)]
			var features: Array = r.get("features", [])
			externas.append({"id": _novo_id_outra(), "nome": ident, "origem": path, "features": features})
			proj["outras"] = externas
			camada_adicionada = camada_adicionada or not features.is_empty()
			continue
		for feat in r.get("features", []):
			var geom: Dictionary = feat.get("geometry", {})
			var props: Dictionary = feat.get("properties", {})
			match tipo:
				"ruas":
					for parte in _geometria_linhas(geom):
						if parte.size() >= 2:
							var linha := PackedVector2Array()
							for xy in parte: linha.append(Vector2(float(xy[0]), float(xy[1])))
							topo.ruas.append(linha)
							camada_adicionada = true
				"topografia":
					var z := _valor_elevacao(feat, campo_elevacao)
					if is_nan(z): continue
					for parte in _geometria_linhas(geom):
						if parte.size() >= 2:
							var linha := PackedVector2Array()
							for xy in parte: linha.append(Vector2(float(xy[0]), float(xy[1])))
							todos.append({"z": z, "pts": linha})
							camada_adicionada = true
				"pontos":
					if str(geom.get("type", "")) != "Point": continue
					var xy: Array = geom.get("coordinates", [])
					if xy.size() < 2: continue
					var z := _valor_elevacao(feat, campo_elevacao)
					if not is_nan(z):
						todos.append(Vector3(float(xy[0]), float(xy[1]), z))
						camada_adicionada = true
	if tipo == "topografia" and not todos.is_empty():
		var existing: Array = []
		for c in topo.curvas: existing.append({"z": c["z"], "pts": c["pts"]})
		existing.append_array(todos); topo.set_curvas(existing)
		proj["topo"] = topo.to_dict(); _set_origem_topografia(path); opts["cota_modo"] = "int"
	elif tipo == "pontos" and not todos.is_empty():
		var pts: Array = topo.pontos.duplicate(); pts.append_array(todos); topo.set_pontos(pts)
		proj["topo"] = topo.to_dict(); _set_origem_topografia(path)
		if not topo.tem_curvas(): opts["cota_modo"] = "prx"
	elif tipo == "ruas":
		proj["topo"] = topo.to_dict()
	if not falhas.is_empty():
		dlg.mensagem("Importação vetorial", "\n".join(PackedStringArray(falhas)))
	if tipo == "outras":
		set_status("Camada(s) adicionada(s) em Outras; disponível(is) apenas para consulta.")
		on_changed("cadastro")
	elif tipo == "topografia" and not todos.is_empty():
		set_status("Curvas de nível adicionadas. Elevações vieram do Z da geometria ou do atributo de cota/elevação.")
		on_changed("topo")
	elif tipo == "pontos" and not todos.is_empty():
		set_status("%d ponto(s) cotado(s) adicionados." % todos.size()); on_changed("topo")
	elif tipo == "ruas":
		set_status("Arruamento / limites de quadras adicionados."); on_changed("topo")
	else:
		dlg.mensagem("Importação vetorial", "Não foram encontradas feições compatíveis. Curvas precisam de geometria linear e elevação; pontos cotados precisam de geometria Point e elevação.")
	if camada_adicionada and proj.get("nodes", []).is_empty():
		plan.ajuste_maximo()


func importar_outros_dxf(path: String, info: Dictionary, sel: Dictionary) -> void:
	var por_camada := {}
	for ent in info.get("ents", []):
		var ly := str(ent.get("layer", ""))
		if not sel.has(ly): continue
		var geom := {}
		match str(ent.get("tipo", "")):
			"POLY":
				var coords: Array = []
				for p in ent.get("pts", PackedVector2Array()): coords.append([p.x, p.y, float(ent.get("z", 0.0))])
				if coords.size() >= 2: geom = {"type": "LineString", "coordinates": coords}
			"POINT":
				var p: Vector2 = ent.get("p", Vector2.ZERO)
				geom = {"type": "Point", "coordinates": [p.x, p.y, float(ent.get("z", 0.0))]}
			"TEXT":
				var p: Vector2 = ent.get("p", Vector2.ZERO)
				geom = {"type": "Point", "coordinates": [p.x, p.y, float(ent.get("z", 0.0))]}
		if geom.is_empty(): continue
		if not por_camada.has(ly): por_camada[ly] = []
		por_camada[ly].append({"type": "Feature", "geometry": geom, "properties": {"layer": ly, "texto": str(ent.get("s", ""))}})
	var externas: Array = proj.get("outras", [])
	for ly in por_camada.keys():
		externas.append({"id": _novo_id_outra(), "nome": "%s | %s" % [path.get_file(), ly], "origem": path, "features": por_camada[ly]})
		proj["outras"] = externas
	proj["outras"] = externas
	on_changed("cadastro")
	set_status("Camada(s) DXF adicionada(s) em Outras, somente para consulta.")


func _novo_id_outra() -> String:
	var usados := {}
	for camada in proj.get("outras", []): usados[str(camada.get("id", ""))] = true
	var base := "outra_%d" % Time.get_ticks_usec()
	var ident := base; var sufixo := 2
	while usados.has(ident):
		ident = "%s_%d" % [base, sufixo]; sufixo += 1
	return ident


func _geometria_linhas(geom: Dictionary) -> Array:
	var typ := str(geom.get("type", "")); var c = geom.get("coordinates", [])
	if typ == "LineString": return [c]
	if typ == "MultiLineString" or typ == "Polygon": return c
	if typ == "MultiPolygon":
		var out: Array = []; for poly in c: out.append_array(poly)
		return out
	return []


func _valor_elevacao(feat: Dictionary, campo := "Z da geometria") -> float:
	var g: Dictionary = feat.get("geometry", {})
	var c = g.get("coordinates", [])
	var ponto = null
	if str(g.get("type", "")) == "Point": ponto = c
	elif str(g.get("type", "")) == "LineString" and c is Array and not c.is_empty(): ponto = c[0]
	elif str(g.get("type", "")) == "MultiLineString" and c is Array and not c.is_empty() and not c[0].is_empty(): ponto = c[0][0]
	if campo == "Z da geometria": return float(ponto[2]) if ponto is Array and ponto.size() >= 3 else NAN
	var props: Dictionary = feat.get("properties", {})
	if campo != "" and (props.get(campo) is float or props.get(campo) is int): return float(props[campo])
	return NAN


func _set_origem_topografia(path: String) -> void:
	var ref: Dictionary = proj.get("referencia", {})
	ref["origem_topografia"] = path.get_file()
	ref["data_topografia"] = Time.get_date_string_from_system()
	proj["referencia"] = ref


func importar_mde(path: String) -> Dictionary:
	var raster = load("res://raster.gd").new()
	var r: Dictionary = raster.abrir(path)
	if not bool(r.get("ok", false)):
		dlg.mensagem("Modelo Digital de Elevação", str(r.get("erro", "GeoTIFF inválido.")))
		return r
	var epsg_raster := int(r.get("crs_epsg", -1))
	var epsg_projeto := Gpkg.epsg(str(proj.get("referencia", {}).get("crs", "")))
	if epsg_raster > 0 and epsg_projeto > 0 and epsg_raster != epsg_projeto:
		var erro_crs := "O CRS do MDE (EPSG:%d) difere do CRS do projeto (EPSG:%d). Reprojete o GeoTIFF para o CRS do projeto antes de importar." % [epsg_raster, epsg_projeto]
		dlg.mensagem("CRS incompatível", erro_crs)
		return {"ok": false, "erro": erro_crs}
	topo.mde = raster
	proj["mde"] = {"arquivo": path, "nome": path.get_file(), "largura": int(raster.largura), "altura": int(raster.altura), "geotransform": raster.geotransform}
	_set_origem_topografia(path)
	plan.ajuste_maximo()
	set_status("MDE carregado: %s (%d × %d). Selecione MDE como fonte de cotas dos PVs." % [path.get_file(), raster.largura, raster.altura])
	on_changed("topo")
	return {"ok": true}


func _carregar_mde_projeto() -> void:
	topo.mde = null
	var info: Dictionary = proj.get("mde", {})
	var path := str(info.get("arquivo", ""))
	if path == "": return
	if not FileAccess.file_exists(path):
		registro.aviso("O arquivo do MDE não foi encontrado: %s. Reimporte o GeoTIFF para usar suas cotas." % path)
		return
	var raster = load("res://raster.gd").new()
	var r: Dictionary = raster.abrir(path)
	if bool(r.get("ok", false)):
		topo.mde = raster
	else:
		registro.aviso("Não foi possível restaurar o MDE %s: %s" % [path, r.get("erro", "falha de leitura")])


## Importa curvas, ruas ou pontos cotados dos layers escolhidos, com diagnóstico (T2-06).
func importar_dxf(path: String, tipo: String, sel: Dictionary) -> Dictionary:
	var papel: String = {"topografia": "curvas", "ruas": "ruas", "pontos": "pontos"}.get(tipo, "curvas")
	var papeis := {}
	for ly in sel.keys():
		papeis[ly] = papel
	var r := Dxf.importar(path, sel, papeis)
	if not bool(r["ok"]):
		dlg.mensagem("Leitura de DXF", str(r["erro"]))
		registro.aviso("Leitura de DXF falhou (%s): %s" % [path, str(r["erro"])])
		set_status("DXF não importado: %s" % str(r["erro"]))
		return r
	var sem_rede: bool = proj["nodes"].is_empty()
	match tipo:
		"topografia":
			topo.set_curvas(r["curvas"])
			topo.textos = Dxf.textos(r["ents"], sel)
			opts["cota_modo"] = "int"
			set_status("%d curvas de nível lidas de %s." % [r["curvas"].size(), path.get_file()])
		"ruas":
			topo.ruas = r["ruas"]
			set_status("%d linhas de ruas lidas de %s." % [topo.ruas.size(), path.get_file()])
		"pontos":
			topo.set_pontos(r["pontos"])
			if not topo.tem_curvas():
				opts["cota_modo"] = "prx"
			set_status("%d pontos cotados lidos de %s." % [topo.pontos.size(), path.get_file()])
	if tipo != "ruas":
		var ref: Dictionary = proj["referencia"]
		ref["origem_topografia"] = path.get_file()
		ref["data_topografia"] = Time.get_date_string_from_system()
	var dxf_com_dados: bool = (
		(tipo == "topografia" and not r.get("curvas", []).is_empty())
		or (tipo == "ruas" and not r.get("ruas", []).is_empty())
		or (tipo == "pontos" and not r.get("pontos", []).is_empty()))
	if dxf_com_dados:
		_iniciar_serie_resultados_dxf(path)
	proj["topo"] = topo.to_dict()
	var avisos: Array = r["avisos"]
	for a in avisos:
		registro.aviso("DXF %s: %s" % [path.get_file(), a])
	if not avisos.is_empty():
		dlg.mensagem("Leitura de DXF — avisos", "• " + "\n• ".join(PackedStringArray(avisos)))
		set_status(status_label.text + "  Avisos: " + " ".join(PackedStringArray(avisos)))
	if sem_rede and not topo.vazio():
		var re: Rect2 = topo.extents().grow(20.0)
		var a: Dictionary = proj["area"]
		a["e0"] = floorf(re.position.x)
		a["n0"] = floorf(re.position.y)
		a["le"] = ceilf(re.size.x)
		a["ln"] = ceilf(re.size.y)
		plan.ajuste_maximo()
	on_changed("topo")
	return r


## Compatibilidade com chamadas antigas.
func _aplicar_dxf(tipo: String, _info: Dictionary, sel: Dictionary, path: String) -> void:
	importar_dxf(path, tipo, sel)


func _exportar_planilha() -> void:
	if view != "planilhas":
		set_status("Abra as planilhas (Ctrl+E) e escolha a aba a exportar.")
		return
	var sh: Array = SHEETS[sheets.current_tab]
	if sh[0] in ["res", "orc", "orc_resumo"] and _avisar_bloqueio("planilha"):
		return
	pedir_arquivo("salvar", ["*.csv ; Planilha CSV (Excel / LibreOffice)", "*.xlsx ; Pasta de trabalho Excel", "*.html ; Arquivo HTML", "*.pdf ; PDF"],
		"%s-%s.csv" % [_safe_name(), str(sh[0])], func(path): exportar_planilha_arquivo(str(sh[0]), path))


const FORMATOS_PLANILHA := {"csv": "*.csv ; Planilha CSV (Excel / LibreOffice)", "xlsx": "*.xlsx ; Pasta de trabalho Excel",
	"html": "*.html ; Arquivo HTML", "pdf": "*.pdf ; PDF"}


## Barra acima das planilhas: exporta a aba atual em cada formato ou todas de uma vez (XLSX).
func _build_barra_planilhas() -> Control:
	var m := MarginContainer.new()
	m.name = "BarraPlanilhas"
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 8)
	m.add_theme_constant_override("margin_top", 3)
	m.add_theme_constant_override("margin_bottom", 3)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	m.add_child(h)
	var l := Label.new()
	l.text = "Exportar esta planilha:"
	h.add_child(l)
	for fmt_ in ["csv", "xlsx", "html", "pdf"]:
		var b := Button.new()
		b.text = fmt_.to_upper()
		b.name = "Exp_" + fmt_
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = "Exporta a aba atual em %s" % fmt_.to_upper()
		var f: String = fmt_
		b.pressed.connect(func(): _exportar_planilha_fmt(f))
		h.add_child(b)
	var s := VSeparator.new()
	s.custom_minimum_size = Vector2(12, 0)
	h.add_child(s)
	var todas := Button.new()
	todas.name = "Exp_todas"
	todas.text = "Todas as planilhas (XLSX)…"
	todas.focus_mode = Control.FOCUS_NONE
	todas.tooltip_text = "Uma pasta de trabalho com uma aba por planilha (resultados e orçamento só com dimensionamento aprovado e atualizado)"
	todas.pressed.connect(func(): _on_menu(18))
	h.add_child(todas)
	return m


func _exportar_planilha_fmt(f: String) -> void:
	var sh: Array = SHEETS[sheets.current_tab]
	if sh[0] in ["res", "orc", "orc_resumo"] and _avisar_bloqueio("planilha"):
		return
	pedir_arquivo("salvar", [FORMATOS_PLANILHA[f]], "%s-%s.%s" % [_safe_name(), str(sh[0]), f],
		func(path): exportar_planilha_arquivo(str(sh[0]), path))


## Exporta todas as planilhas numa pasta de trabalho XLSX (uma aba por planilha + aba Info).
## Resultados e orçamento só entram com resultado aprovado e atualizado; observações, se houver.
func exportar_todas_planilhas(path: String) -> Dictionary:
	var abas: Array = []
	var omitidas: Array = []
	var bloq := motivo_bloqueio()
	for i in SHEETS.size():
		var key: String = SHEETS[i][0]
		var titulo: String = SHEETS[i][1]
		if key in ["res", "orc", "orc_resumo"] and bloq != "":
			omitidas.append("%s (%s)" % [titulo, bloq])
			continue
		if key == "obs" and results.get("obs", []).is_empty():
			omitidas.append("%s (sem observações)" % titulo)
			continue
		_refresh_sheet(i)
		if key == "obs":
			tables[key].set_rows(obs_cache)
		abas.append({"nome": titulo, "dados": tables[key].dados(), "fixas": int(COLUNAS_FIXAS.get(key, 0))})
		if key == "obs":
			_filtrar_obs()
	var info := info_rastreio()
	if not omitidas.is_empty():
		info["Planilhas não incluídas"] = "; ".join(PackedStringArray(omitidas))
	if view == "planilhas":
		_refresh_sheet(sheets.current_tab)
	var ok := Report.gravar_xlsx_abas(path, abas, info)
	if ok:
		set_status("%d planilha(s) exportada(s) em %s%s" % [abas.size(), path.get_file(),
			"  (não incluídas: %s)" % ", ".join(PackedStringArray(omitidas)) if not omitidas.is_empty() else ""])
		_mensagem_arquivo("Exportação das planilhas", path,
			"A exportação foi concluída com êxito (%d abas)." % abas.size(),
			"Não foi possível exportar as planilhas.", true,
			"Não incluídas: %s" % ", ".join(PackedStringArray(omitidas)) if not omitidas.is_empty() else "")
	else:
		registro.aviso("Falha ao gravar %s" % path)
		_mensagem_arquivo("Exportação das planilhas", path,
			"Exportação concluída.", "Não foi possível exportar as planilhas.", false,
			"Motivo: falha ao gravar o arquivo.")
	return {"ok": ok, "abas": abas.map(func(a): return a["nome"]), "omitidas": omitidas}


# ------------------------------------------------------------------ rede: DXF e GeoPackage

func _ler_dxf_rede() -> void:
	pedir_arquivo("abrir", ["*.dxf ; Desenho DXF"], "", func(path):
		var info := Dxf.ler(path)
		if not bool(info["ok"]):
			dlg.mensagem("Importação de rede (DXF)", str(info["erro"]))
			registro.aviso("Leitura de DXF da rede falhou (%s): %s" % [path, str(info["erro"])])
			return
		if info["layers"].is_empty():
			dlg.mensagem("Importação de rede (DXF)", "Nenhuma entidade reconhecida no arquivo.")
			return
		dlg.abrir_layers("DXF Rede - Seleção de Layers (linhas e polilinhas viram trechos)", path, info,
			["REDE", "ESGOTO", "COLETOR", "TRECHO", "ESG"], func(sel): importar_rede_dxf(path, sel)))


## Importa a rede de um DXF: cada LINE/POLYLINE/LWPOLYLINE dos layers escolhidos vira um coletor
## (desenhado de montante para jusante); vértices coincidentes (até 5 cm) viram o mesmo nó.
## Os trechos que violam as regras da rede são recusados e listados. A rede importada é somada
## ao projeto aberto; num projeto vazio ela é numerada automaticamente.
func importar_rede_dxf(path: String, sel: Dictionary) -> Dictionary:
	var info := Dxf.ler(path)
	if not bool(info["ok"]):
		dlg.mensagem("Importação de rede (DXF)", str(info["erro"]))
		return {"ok": false, "erro": str(info["erro"])}
	var polis: Array = []
	for e in info["ents"]:
		if str(e["tipo"]) == "POLY" and (sel.is_empty() or sel.has(str(e["layer"]))):
			polis.append(e["pts"])
	var vazio: bool = proj["nodes"].is_empty()
	var r := Net.de_polilinhas(polis, db, 0.05, Net._novo_id(proj["nodes"]), Net._novo_id(proj["trechos"]))
	if r["trechos"].is_empty():
		var erro := "Nenhum trecho válido nas linhas dos layers selecionados." + ("\n\n• " + "\n• ".join(PackedStringArray(r["avisos"])) if not r["avisos"].is_empty() else "")
		dlg.mensagem("Importação de rede (DXF)", erro)
		registro.aviso("Importação de rede DXF (%s): %s" % [path.get_file(), erro.get_slice("\n", 0)])
		return {"ok": false, "erro": erro, "avisos": r["avisos"]}
	_iniciar_serie_resultados_dxf(path)
	# coletores e nomes sem conflito com a rede já existente
	var base_col := int(Net.coletor_novo(proj).substr(1)) - 1
	var max_no := 0
	for n in proj["nodes"]:
		if str(n["nome"]).is_valid_int():
			max_no = maxi(max_no, int(n["nome"]))
	var max_tr := 0
	for t in proj["trechos"]:
		if str(t["nome"]).begins_with("T") and str(t["nome"]).substr(1).is_valid_int():
			max_tr = maxi(max_tr, int(str(t["nome"]).substr(1)))
	var k := 0
	for n in r["nodes"]:
		k += 1
		n["nome"] = str(max_no + k)
		var cr := cota_auto(Net.pos(n))
		if bool(cr["ok"]):
			n["ct"] = snappedf(float(cr["z"]), 0.001)
			n["ct_ok"] = true
	k = 0
	for t in r["trechos"]:
		k += 1
		t["nome"] = "T%d" % (max_tr + k)
		t["coletor"] = "C%d" % (base_col + int(str(t["coletor"]).substr(1)))
	proj["nodes"].append_array(r["nodes"])
	proj["trechos"].append_array(r["trechos"])
	if vazio:
		Net.renumerar(proj)
	# área de trabalho cobre a rede importada
	var bb := area_rect_proj()
	for n in proj["nodes"]:
		bb = bb.expand(Net.pos(n))
	if not bb.is_equal_approx(area_rect_proj()):
		bb = bb.grow(20.0)
		proj["area"]["e0"] = floorf(bb.position.x)
		proj["area"]["n0"] = floorf(bb.position.y)
		proj["area"]["le"] = ceilf(bb.size.x)
		proj["area"]["ln"] = ceilf(bb.size.y)
	plan.limpar_selecao()
	on_changed("dxf_rede")
	plan.ajuste_maximo()
	var avisos: Array = r["avisos"]
	for a in avisos:
		registro.aviso("DXF da rede %s: %s" % [path.get_file(), a])
	var sem_cota := 0
	for n in r["nodes"]:
		if not bool(n["ct_ok"]):
			sem_cota += 1
	if sem_cota > 0:
		avisos = avisos + ["%d nó(s) sem cota do terreno (sem topografia): informe as cotas ou leia a topografia e use Acionar › Recalcular cotas." % sem_cota]
	set_status("Rede importada de %s: %d nós e %d trechos%s." % [path.get_file(), r["nodes"].size(), r["trechos"].size(),
		", %d segmento(s) recusado(s)" % int(r["recusados"]) if int(r["recusados"]) > 0 else ""])
	if not avisos.is_empty():
		dlg.mensagem("Importação de rede (DXF) — avisos", "• " + "\n• ".join(PackedStringArray(avisos)))
	return {"ok": true, "nos": r["nodes"].size(), "trechos": r["trechos"].size(), "recusados": int(r["recusados"]), "avisos": avisos}


func area_rect_proj() -> Rect2:
	var a: Dictionary = proj["area"]
	return Rect2(float(a["e0"]), float(a["n0"]), float(a["le"]), float(a["ln"]))


## Exporta a rede em GeoPackage (.gpkg): camadas "pvs" e "trechos"; com resultado aprovado e
## atualizado, os trechos levam também os resultados do dimensionamento.
func exportar_rede_gpkg(path: String) -> Dictionary:
	var com_res := resultados_validos and motivo_bloqueio() == ""
	var dados := Gpkg.rede(proj, results if com_res else {})
	if dados.is_empty():
		dlg.mensagem("GeoPackage", "Não foi possível montar o GeoPackage.")
		return {"ok": false}
	var ok := gravar_bytes(path, dados)
	if ok:
		set_status("Rede exportada em GeoPackage: %s (%d PVs, %d trechos%s)." % [path.get_file(), proj["nodes"].size(), proj["trechos"].size(),
			", com resultados" if com_res else ", sem resultados — dimensione para incluí-los"])
	return {"ok": ok, "com_resultados": com_res, "bytes": dados.size()}


func _imprimir() -> void:
	if view == "planilhas":
		var sh: Array = SHEETS[sheets.current_tab]
		var path := ProjectSettings.globalize_path("user://impressao-planilha.html")
		if gravar_texto(path, Report.html(str(sh[1]), tables[sh[0]].dados(), str(proj["info"].get("projeto", "")))):
			OS.shell_open(path)
			set_status("Planilha aberta no navegador para impressão (Ctrl+P lá).")
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var r: Rect2 = plan.get_global_rect()
	var sub := img.get_region(Rect2i(r))
	var path := ProjectSettings.globalize_path("user://impressao-planta.png")
	if sub.save_png(path) == OK:
		OS.shell_open(path)
		set_status("Planta aberta no visualizador de imagens para impressão.")


func _perguntar_salvar_ao_fechar() -> void:
	close_dialog.dialog_text = "Deseja salvar o traçado antes de fechar?"
	close_dialog.popup_centered()


func _salvar_e_fechar() -> void:
	if current_path != "":
		if _save_to(current_path):
			_finalizar_fechamento()
		return
	pedir_arquivo("salvar", ["*.oesg ; Projeto OpenEsg (padrão)", "*.gpkg ; Projeto GeoPackage", "*.esg ; Projeto ESG"],
		_safe_name() + ".oesg", func (path):
			if _save_to(path):
				_finalizar_fechamento())


func _finalizar_fechamento() -> void:
	salvar_config()
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_perguntar_salvar_ao_fechar()


# ------------------------------------------------------------------ aparência

func _palette(c: bool) -> Dictionary:
	if c:
		return {
			"bg": Color("c0c0c0"), "panel": Color("c0c0c0"), "field": Color("ffffff"), "text": Color("000000"),
			"muted": Color("404040"), "accent": Color("000080"), "accent_text": Color("ffffff"), "border": Color("808080"),
			"button": Color("c0c0c0"), "button_hover": Color("d4d0c8"), "header": Color("000080"), "header_text": Color("ffffff"),
			"select": Color("000080"), "select_text": Color("ffffff"), "title_bg": Color("c0c0c0"), "status": Color("c0c0c0"),
		}
	return {
		"bg": Color("eef2f6"), "panel": Color("ffffff"), "field": Color("ffffff"), "text": Color("1d2733"),
		"muted": Color("5b6b7c"), "accent": Color("1f6fb2"), "accent_text": Color("ffffff"), "border": Color("c9d3de"),
		"button": Color("ffffff"), "button_hover": Color("e6f0fa"), "header": Color("17496f"), "header_text": Color("ffffff"),
		"select": Color("cfe3f6"), "select_text": Color("0f2740"), "title_bg": Color("e3eaf2"), "status": Color("e3eaf2"),
	}


func _sb(bgc: Color, border := Color(0, 0, 0, 0), bw := 0, radius := 0, mx := 8, my := 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bgc
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(radius)
	s.content_margin_left = mx
	s.content_margin_right = mx
	s.content_margin_top = my
	s.content_margin_bottom = my
	return s


func _bevel(bgc: Color, sunken := false, mx := 8, my := 4) -> StyleBoxFlat:
	var s := _sb(bgc, Color("ffffff") if not sunken else Color("808080"), 1, 0, mx, my)
	s.shadow_color = Color("000000") if not sunken else Color("ffffff")
	s.shadow_size = 1
	s.shadow_offset = Vector2(1, 1)
	return s


func _arrow_tex(col: Color, up: bool, w := 10, h := 6) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		var row := (h - 1 - y) if up else y
		var half := (w / 2.0) * (1.0 - float(row) / h)
		for x in w:
			if abs(x + 0.5 - w / 2.0) <= half:
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _check_tex(marcado: bool, radio: bool, borda: Color, marca: Color) -> ImageTexture:
	var n := 16
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var ctr := Vector2(7.5, 7.5)
	for y in n:
		for x in n:
			var p := Vector2(x, y)
			var col := Color(0, 0, 0, 0)
			if radio:
				var d := p.distance_to(ctr)
				if d <= 6.6:
					col = Color.WHITE
				if d > 5.6 and d <= 6.8:
					col = borda
				if marcado and d <= 3.3:
					col = marca
			else:
				if x >= 1 and x <= 14 and y >= 1 and y <= 14:
					col = Color.WHITE
					if x == 1 or x == 14 or y == 1 or y == 14:
						col = borda
				if marcado:
					var d1 := p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(3.5, 7.5), Vector2(6.5, 10.5)))
					var d2 := p.distance_to(Geometry2D.get_closest_point_to_segment(p, Vector2(6.5, 10.5), Vector2(11.5, 4.5)))
					if minf(d1, d2) <= 1.1:
						col = marca
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _make_theme(c: bool) -> Theme:
	var p := _palette(c)
	var t := Theme.new()
	t.default_font_size = 14
	if c:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Tahoma", "MS Sans Serif", "Liberation Sans", "DejaVu Sans", "Sans"])
		t.default_font = f
		t.default_font_size = 13
	var r := 0 if c else 4
	var field_sb: StyleBoxFlat = _bevel(p["field"], true, 6, 4) if c else _sb(p["field"], p["border"], 1, r, 6, 4)
	var field_focus: StyleBoxFlat = _bevel(p["field"], true, 6, 4) if c else _sb(p["field"], p["accent"], 1, r, 6, 4)
	var btn: StyleBoxFlat = _bevel(p["button"], false, 8, 4) if c else _sb(p["button"], p["border"], 1, r, 8, 4)
	var btn_h: StyleBoxFlat = _bevel(p["button_hover"], false, 8, 4) if c else _sb(p["button_hover"], p["accent"], 1, r, 8, 4)
	var btn_p: StyleBoxFlat = _bevel(p["button"], true, 8, 4) if c else _sb(p["select"], p["accent"], 1, r, 8, 4)

	t.set_stylebox("panel", "PanelContainer", _sb(p["panel"], p["border"], 0 if c else 1, r, 10, 8))
	t.set_stylebox("panel", "Panel", _sb(p["panel"]))
	for typ in ["Label", "CheckBox", "CheckButton"]:
		t.set_color("font_color", typ, p["text"])
	for typ in ["CheckBox"]:
		t.set_color("font_hover_color", typ, p["text"])
		t.set_color("font_pressed_color", typ, p["text"])
		t.set_color("font_hover_pressed_color", typ, p["text"])
		t.set_color("font_focus_color", typ, p["text"])
		t.set_color("font_disabled_color", typ, p["muted"])
	for typ in ["Button", "OptionButton"]:
		t.set_stylebox("normal", typ, btn)
		t.set_stylebox("hover", typ, btn_h)
		t.set_stylebox("pressed", typ, btn_p)
		t.set_stylebox("hover_pressed", typ, btn_p)
		t.set_stylebox("focus", typ, StyleBoxEmpty.new())
		t.set_stylebox("disabled", typ, btn)
		t.set_color("font_color", typ, p["text"])
		t.set_color("font_hover_color", typ, p["text"])
		t.set_color("font_pressed_color", typ, p["text"])
		t.set_color("font_hover_pressed_color", typ, p["text"])
		t.set_color("font_focus_color", typ, p["text"])
		t.set_color("font_disabled_color", typ, p["muted"])
	t.set_icon("arrow", "OptionButton", _arrow_tex(p["text"], false))
	var borda := Color("404040") if c else Color("7a8796")
	var marca: Color = Color("000000") if c else p["accent"]
	var ck := _check_tex(true, false, borda, marca)
	var uk := _check_tex(false, false, borda, marca)
	var rk := _check_tex(true, true, borda, marca)
	var ru := _check_tex(false, true, borda, marca)
	for typ in ["CheckBox", "PopupMenu"]:
		t.set_icon("checked", typ, ck)
		t.set_icon("unchecked", typ, uk)
		t.set_icon("radio_checked", typ, rk)
		t.set_icon("radio_unchecked", typ, ru)
		t.set_icon("checked_disabled", typ, _check_tex(true, false, Color(borda, 0.4), Color(marca, 0.4)))
		t.set_icon("unchecked_disabled", typ, _check_tex(false, false, Color(borda, 0.4), marca))
		t.set_icon("radio_checked_disabled", typ, _check_tex(true, true, Color(borda, 0.4), Color(marca, 0.4)))
		t.set_icon("radio_unchecked_disabled", typ, _check_tex(false, true, Color(borda, 0.4), marca))
	t.set_icon("checked", "Tree", ck)
	t.set_icon("unchecked", "Tree", uk)
	t.set_icon("checked_disabled", "Tree", _check_tex(true, false, Color(borda, 0.45), Color(marca, 0.45)))
	t.set_icon("unchecked_disabled", "Tree", _check_tex(false, false, Color(borda, 0.45), marca))
	t.set_stylebox("normal", "MenuBar", _sb(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, 10, 4))
	t.set_stylebox("hover", "MenuBar", _sb(p["select"], Color(0, 0, 0, 0), 0, 0, 10, 4))
	t.set_stylebox("pressed", "MenuBar", _sb(p["select"], Color(0, 0, 0, 0), 0, 0, 10, 4))
	t.set_stylebox("disabled", "MenuBar", _sb(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 0, 10, 4))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(k, "MenuBar", p["text"])
	if c:
		t.set_color("font_hover_color", "MenuBar", p["select_text"])
		t.set_color("font_pressed_color", "MenuBar", p["select_text"])
	t.set_stylebox("panel", "PopupMenu", _bevel(p["panel"], false, 4, 4) if c else _sb(p["panel"], p["border"], 1, r, 4, 4))
	t.set_stylebox("hover", "PopupMenu", _sb(p["select"], Color(0, 0, 0, 0), 0, 0, 8, 4))
	t.set_color("font_color", "PopupMenu", p["text"])
	t.set_color("font_hover_color", "PopupMenu", p["select_text"])
	t.set_color("font_disabled_color", "PopupMenu", Color(p["muted"], 0.6))
	t.set_color("font_accelerator_color", "PopupMenu", p["muted"])
	t.set_color("font_separator_color", "PopupMenu", p["accent"])
	var sep := StyleBoxLine.new()
	sep.color = p["border"]
	sep.thickness = 1
	t.set_stylebox("separator", "PopupMenu", sep)
	t.set_stylebox("labeled_separator_left", "PopupMenu", sep)
	t.set_stylebox("labeled_separator_right", "PopupMenu", sep)
	t.set_stylebox("separator", "HSeparator", sep)
	var vsep := StyleBoxLine.new()
	vsep.color = p["border"]
	vsep.vertical = true
	t.set_stylebox("separator", "VSeparator", vsep)
	for typ in ["LineEdit", "TextEdit"]:
		t.set_stylebox("normal", typ, field_sb)
		t.set_stylebox("focus", typ, field_focus)
		t.set_stylebox("read_only", typ, field_sb if typ == "TextEdit" else _sb(Color(1.0, 0.98, 0.83) if not c else p["bg"], p["border"], 1, r, 6, 4))
		t.set_color("font_color", typ, p["text"])
		t.set_color("font_readonly_color", typ, p["text"])
		t.set_color("font_uneditable_color", typ, p["text"])
		t.set_color("caret_color", typ, p["text"])
		t.set_color("selection_color", typ, Color(p["accent"], 0.35))
		t.set_color("font_selected_color", typ, p["text"])
		t.set_color("font_placeholder_color", typ, p["muted"])
	t.set_color("background_color", "TextEdit", p["field"])
	t.set_color("default_color", "RichTextLabel", p["text"])
	t.set_stylebox("normal", "RichTextLabel", _sb(p["field"], p["border"], 1, r, 10, 8))
	t.set_stylebox("panel", "ItemList", _bevel(p["field"], true, 4, 4) if c else _sb(p["field"], p["border"], 1, r, 4, 4))
	t.set_stylebox("focus", "ItemList", StyleBoxEmpty.new())
	t.set_stylebox("selected", "ItemList", _sb(p["select"]))
	t.set_stylebox("selected_focus", "ItemList", _sb(p["select"]))
	t.set_stylebox("hovered", "ItemList", _sb(Color(p["select"], 0.4)))
	t.set_color("font_color", "ItemList", p["text"])
	t.set_color("font_selected_color", "ItemList", p["select_text"])
	t.set_color("font_hovered_color", "ItemList", p["text"])
	t.set_constant("v_separation", "ItemList", 6)
	t.set_stylebox("panel", "Tree", _bevel(p["field"], true, 2, 2) if c else _sb(p["field"], p["border"], 1, r, 2, 2))
	t.set_stylebox("focus", "Tree", StyleBoxEmpty.new())
	t.set_stylebox("selected", "Tree", _sb(Color(0.1, 0.1, 0.1, 0.0), Color(0.05, 0.05, 0.05), 2))
	t.set_stylebox("selected_focus", "Tree", _sb(Color(0.1, 0.1, 0.1, 0.0), Color(0.05, 0.05, 0.05), 2))
	t.set_stylebox("cursor", "Tree", _sb(Color(0, 0, 0, 0), Color(0.05, 0.05, 0.05), 2))
	t.set_stylebox("cursor_unfocused", "Tree", _sb(Color(0, 0, 0, 0), p["border"], 1))
	var tb: StyleBoxFlat = _bevel(p["title_bg"], false, 4, 4) if c else _sb(p["title_bg"], p["border"], 0, 0, 4, 5)
	if not c:
		tb.border_width_bottom = 1
		tb.border_width_right = 1
	t.set_stylebox("title_button_normal", "Tree", tb)
	t.set_stylebox("title_button_hover", "Tree", tb)
	t.set_stylebox("title_button_pressed", "Tree", tb)
	t.set_color("title_button_color", "Tree", p["text"])
	t.set_color("font_color", "Tree", p["text"])
	t.set_color("font_selected_color", "Tree", p["text"])
	t.set_color("guide_color", "Tree", Color(0.75, 0.75, 0.75))
	t.set_constant("draw_guides", "Tree", 1)
	t.set_constant("v_separation", "Tree", 4)
	t.set_constant("item_margin", "Tree", 0)
	t.set_font_size("title_button_font_size", "Tree", 12)
	t.set_font_size("font_size", "Tree", 13)
	var tab_sel: StyleBoxFlat = _bevel(p["panel"], false, 12, 5) if c else _sb(p["panel"], p["border"], 1, 0, 12, 5)
	if not c:
		tab_sel.border_width_top = 3
		tab_sel.border_color = p["accent"]
	var tab_un: StyleBoxFlat = _bevel(Color("b0b0b0"), false, 12, 5) if c else _sb(p["bg"], Color(0, 0, 0, 0), 0, 0, 12, 5)
	t.set_stylebox("tab_selected", "TabContainer", tab_sel)
	t.set_stylebox("tab_unselected", "TabContainer", tab_un)
	t.set_stylebox("tab_hovered", "TabContainer", _sb(p["button_hover"], Color(0, 0, 0, 0), 0, 0, 12, 5))
	t.set_stylebox("tab_disabled", "TabContainer", tab_un)
	t.set_stylebox("tab_focus", "TabContainer", StyleBoxEmpty.new())
	t.set_stylebox("panel", "TabContainer", _bevel(p["panel"], false, 8, 8) if c else _sb(p["panel"], p["border"], 1, r, 8, 8))
	t.set_stylebox("tabbar_background", "TabContainer", StyleBoxEmpty.new())
	t.set_color("font_selected_color", "TabContainer", p["accent"] if not c else p["text"])
	t.set_color("font_unselected_color", "TabContainer", p["muted"])
	t.set_color("font_hovered_color", "TabContainer", p["text"])
	t.set_color("font_disabled_color", "TabContainer", Color(p["muted"], 0.45))
	for typ in ["HScrollBar", "VScrollBar"]:
		t.set_stylebox("scroll", typ, _sb(Color(p["border"], 0.25), Color(0, 0, 0, 0), 0, 4, 4, 4))
		t.set_stylebox("grabber", typ, _sb(Color(p["muted"], 0.55), Color(0, 0, 0, 0), 0, 4, 4, 4))
		t.set_stylebox("grabber_highlight", typ, _sb(Color(p["muted"], 0.8), Color(0, 0, 0, 0), 0, 4, 4, 4))
		t.set_stylebox("grabber_pressed", typ, _sb(p["accent"], Color(0, 0, 0, 0), 0, 4, 4, 4))
	t.set_stylebox("panel", "TooltipPanel", _sb(Color("ffffe1") if c else Color("1d2733"), p["border"], 1, r, 8, 5))
	t.set_color("font_color", "TooltipLabel", Color("000000") if c else Color("ffffff"))
	var win := _sb(p["header"], p["border"], 1, r, 0, 0)
	win.expand_margin_left = 6
	win.expand_margin_right = 6
	win.expand_margin_bottom = 6
	win.expand_margin_top = 30
	t.set_stylebox("embedded_border", "Window", win)
	t.set_stylebox("embedded_unfocused_border", "Window", win)
	t.set_color("title_color", "Window", p["header_text"])
	t.set_stylebox("panel", "AcceptDialog", _sb(p["panel"], Color(0, 0, 0, 0), 0, 0, 12, 12))
	return t


func _apply_theme() -> void:
	pal = _palette(classic)
	theme = _make_theme(classic)
	bg_panel.add_theme_stylebox_override("panel", _sb(pal["bg"], Color(0, 0, 0, 0), 0, 0, 0, 0))
	var sbar: PanelContainer = bg_panel.find_child("BarraStatus", true, false)
	if sbar:
		var ss: StyleBoxFlat = _bevel(pal["status"], true, 8, 2) if classic else _sb(pal["status"], pal["border"], 0, 0, 8, 3)
		if not classic:
			ss.border_width_top = 1
		sbar.add_theme_stylebox_override("panel", ss)
	if file_dialog:
		file_dialog.theme = ThemeDB.get_default_theme()
	for b in tool_btns.values():
		for ch in b.get_children():
			ch.queue_redraw()



func _verificar_rede() -> void:
	var itens := preload("res://verificar_rede.gd").verificar(proj)
	if itens.is_empty():
		dlg.mensagem("Verificar rede", "Nenhuma ocorrência nas verificações de cadastro e geometria.")
		return
	var janela := AcceptDialog.new()
	janela.title = "Verificar rede — %d ocorrência%s" % [itens.size(), "" if itens.size() == 1 else "s"]
	janela.get_ok_button().text = "Fechar"
	add_child(janela)
	janela.visibility_changed.connect(func ():
		if not janela.visible:
			janela.queue_free())
	var caixa := VBoxContainer.new()
	janela.add_child(caixa)
	var busca := LineEdit.new()
	busca.placeholder_text = "Filtrar por nome, erro, aviso ou texto"
	caixa.add_child(busca)
	var lista := ItemList.new()
	lista.size_flags_vertical = Control.SIZE_EXPAND_FILL
	caixa.add_child(lista)
	var detalhe := TextEdit.new()
	detalhe.editable = false
	detalhe.custom_minimum_size.y = 78
	detalhe.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	caixa.add_child(detalhe)
	lista.item_selected.connect(func (idx): detalhe.text = lista.get_item_text(idx))
	var dica := Label.new()
	dica.text = "Duplo clique ou Enter para localizar ocorrências com referência na planta."
	caixa.add_child(dica)
	var preencher := func (filtro: String):
		lista.clear()
		detalhe.text = ""
		for item in itens:
			var texto: String = ("Erro — " if item.get("erro", false) else "Aviso — ") + item.texto
			if filtro.is_empty() or texto.containsn(filtro):
				var idx := lista.add_item(texto)
				lista.set_item_metadata(idx, item)
				lista.set_item_tooltip(idx, texto)
				if item.get("erro", false):
					lista.set_item_custom_fg_color(idx, Color("d44838"))
		if lista.item_count > 0:
			detalhe.text = lista.get_item_text(0)
	preencher.call("")
	busca.text_changed.connect(preencher)
	lista.item_activated.connect(func (idx):
		var item: Dictionary = lista.get_item_metadata(idx)
		if not item.has("no") and not item.has("ids"):
			dica.text = "Ocorrência geral sem localização associada."
			return
		janela.hide()
		_mostrar("tracado")
		if item.has("no"):
			plan.centralizar(Net.pos(item.no))
		else:
			plan.localizar_trechos(item.ids)
		set_status(item.texto))
	janela.popup_centered_clamped(Vector2i(870, 430))


func aplicar_edicao_rede(sim: Dictionary, acao: String) -> void:
	for chave in ["nodes", "trechos", "ligacoes", "bacias"]:
		if proj.has(chave):
			proj[chave] = sim[chave]
	plan.limpar_selecao()
	plan.trechos_destaque.clear()
	on_changed(acao)
	set_status("Rede editada. Ctrl+Z desfaz a edição. Dimensione novamente com Ctrl+D.")
