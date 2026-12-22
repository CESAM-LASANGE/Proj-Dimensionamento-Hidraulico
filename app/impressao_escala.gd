extends ConfirmationDialog

const Vista = preload("res://previa_grafica.gd")
const FOLHAS := {"A4": Vector2i(297, 210), "A3": Vector2i(420, 297), "A2": Vector2i(594, 420), "A1": Vector2i(841, 594), "A0": Vector2i(1189, 841)}
const PX_MM := 4
var painel
var padrao := OptionButton.new()
var papel := OptionButton.new()
var orientacao := OptionButton.new()
var horizontal := OptionButton.new()
var vertical := OptionButton.new()
var aviso := Label.new()
var folha := Vector2i()
var desenho := Vector2i()
var escala := Vector2()
var perfil := false
var gerando := false
var cad := false
var origem_resultados: Dictionary


func _campo(g: GridContainer, nome: String, caixa: OptionButton, opcoes: Array, escolha: int) -> void:
	var label := Label.new()
	label.text = nome
	g.add_child(label)
	for item in opcoes:
		caixa.add_item(str(item) if item is String else "1:%d" % item)
		if item is int:
			caixa.set_item_metadata(caixa.item_count - 1, item)
	caixa.select(escolha)
	caixa.custom_minimum_size.x = 215
	caixa.item_selected.connect(_validar)
	g.add_child(caixa)


func iniciar(origem, exportar_cad := false) -> void:
	cad = exportar_cad
	origem_resultados = origem.main.results
	painel = origem
	perfil = painel.modo.selected == 1
	title = "Exportar DXF" if cad else "Imprimir em escala"
	ok_button_text = "Salvar DXF…" if cad else "Abrir prévia de impressão"
	get_cancel_button().text = "Fechar"
	dialog_hide_on_ok = false
	var caixa := VBoxContainer.new()
	caixa.add_theme_constant_override("separation", 10)
	add_child(caixa)
	var titulo := Label.new()
	titulo.text = painel.modo.text + "  •  " + painel.alvo.text
	caixa.add_child(titulo)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 20)
	caixa.add_child(g)
	_campo(g, "Padrão", padrao, Vista.NOMES, 3 if painel.estilo.selected == 0 else painel.estilo.selected - 1)
	_campo(g, "Papel", papel, FOLHAS.keys(), 1)
	_campo(g, "Orientação", orientacao, ["Paisagem", "Retrato"], 0)
	if cad:
		for k in range(2, 6):
			g.get_child(k).hide()
	_campo(g, "Escala horizontal" if perfil else "Escala da planta", horizontal, [100, 200, 250, 500, 750, 1000, 1500, 2000, 2500, 3000, 5000, 10000], 5 if cad else 9)
	_campo(g, "Escala vertical", vertical, [10, 20, 25, 50, 75, 100, 150, 200, 250, 300, 500, 1000], 5 if cad else 7)
	vertical.visible = perfil
	g.get_child(-2).visible = perfil
	aviso.custom_minimum_size = Vector2(415, 90)
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caixa.add_child(aviso)
	confirmed.connect(_escolher_dxf if cad else _abrir)
	close_requested.connect(queue_free)
	canceled.connect(queue_free)
	_validar()
	popup_centered(Vector2i(460, 380))


func _configurar() -> Vista:
	var base: Vista = painel.vistas[padrao.selected]
	var v := Vista.new()
	for chave in ["indice", "perfil", "lim", "rows", "nodes", "dados_nos", "siglas", "degrau_max", "saidas"]:
		v.set(chave, base.get(chave))
	v.size = Vector2(desenho) * PX_MM
	v.escala_papel = escala
	if perfil:
		v._configurar_quadro()
	return v


func _validar(_idx := 0) -> void:
	get_ok_button().disabled = true
	aviso.add_theme_color_override("font_color", Color("af3542"))
	if painel.vistas[0].rows.is_empty():
		aviso.text = "Escolha um caminho contínuo antes de imprimir."
		return
	if not is_same(origem_resultados, painel.main.results):
		aviso.text = "O cálculo mudou. Reabra o comparador."
		return
	var bloqueio: String = painel.main.motivo_bloqueio()
	if not bloqueio.is_empty():
		aviso.text = "Saída bloqueada porque " + bloqueio + "."
		return
	folha = FOLHAS[papel.text]
	if orientacao.selected == 1:
		folha = Vector2i(folha.y, folha.x)
	desenho = folha - Vector2i(24, 40)
	var h := float(horizontal.get_selected_metadata())
	var v := float(vertical.get_selected_metadata()) if perfil else h
	escala = Vector2(1000.0 * PX_MM / h, 1000.0 * PX_MM / v)
	if cad:
		aviso.remove_theme_color_override("font_color")
		aviso.text = "DXF em metros, somente a rede selecionada. A escala define o tamanho dos símbolos e textos. O zoom e o papel não limitam a saída."
		if perfil:
			aviso.text = "Perfil em metros, com quadro completo. Exagero vertical de %s×. O desenho inclui os cruzamentos das interferências visíveis." % ("%.3f" % (h / v)).replace(".", ",")
		get_ok_button().disabled = false
		return
	var vista := _configurar()
	var area := vista.area_util()
	var dimensoes := Vector2.ZERO
	if perfil:
		dimensoes = Vector2(vista.lim.xmax, vista.lim.ymax - vista.lim.ymin)
	else:
		var origem: Dictionary = vista.nodes[vista.rows[0].ni]
		var limites := Rect2()
		for r in vista.rows:
			for id in [r.ni, r.nf]:
				var n: Dictionary = vista.nodes[id]
				limites = limites.expand(Vector2(float(n.e) - float(origem.e), float(n.n) - float(origem.n)))
		dimensoes = limites.size
	vista.free()
	var precisa := dimensoes * escala
	if precisa.x > area.size.x + 0.001 or precisa.y > area.size.y + 0.001:
		aviso.text = "O desenho exige %.1f × %.1f mm e a área disponível é %.1f × %.1f mm. Aumente o papel ou o denominador da escala." % [precisa.x / PX_MM, precisa.y / PX_MM, area.size.x / PX_MM, area.size.y / PX_MM]
		return
	aviso.remove_theme_color_override("font_color")
	aviso.text = "A folha inclui toda a seleção, independentemente do zoom. Imprima a 100%% em %s, sem ajustar à página. Confira a barra de 50 mm." % papel.text
	if perfil:
		aviso.text += " Exagero vertical de %s×." % ("%.2f" % (h / v)).replace(".", ",")
	get_ok_button().disabled = gerando


func _html(png: PackedByteArray) -> String:
	var titulo: String = str(painel.main.proj.info.get("projeto", "")) + " • " + painel.modo.text + " • " + painel.alvo.text
	var legenda := "H " + horizontal.text + "   V " + vertical.text if perfil else horizontal.text
	return "<!doctype html><meta charset=\"utf-8\"><title>OpenEsg • Impressão</title>\n<style>@page{size:%dmm %dmm;margin:0}*{box-sizing:border-box}body{margin:0;padding:12mm;width:%dmm;font:10pt Arial;color:#182634}\nheader,footer{height:8mm;display:flex;align-items:center;justify-content:space-between;gap:4mm}\nstrong{white-space:nowrap;overflow:hidden;text-overflow:ellipsis}span{white-space:nowrap}\nimg{display:block;width:%dmm;height:%dmm}b{width:50mm;flex:none;text-align:center;border:0.3mm solid;border-top:0}\n@media screen{body{box-shadow:0 1px 12px #aaa}}</style>\n<header><strong>%s</strong><span>%s • %s</span></header>\n<img alt=\"Desenho em escala\" src=\"data:image/png;base64,%s\">\n<footer><span>OpenEsg • %s • Ctrl+P • 100%% sem ajuste</span><b>50 mm</b></footer>" \







			% [
		folha.x, folha.y, folha.x, desenho.x, desenho.y, titulo.xml_escape(), padrao.text, legenda, Marshalls.raw_to_base64(png), papel.text]


func _abrir() -> void:
	_validar()
	if get_ok_button().disabled:
		return
	gerando = true
	get_ok_button().disabled = true
	for item in [papel, padrao, orientacao, horizontal, vertical]:
		item.disabled = true
	var img := await _renderizar()
	for item in [papel, padrao, orientacao, horizontal, vertical]:
		item.disabled = false
	gerando = false
	_validar()
	if img == null or img.is_empty():
		aviso.text = "Falha ao renderizar a folha."
		return
	var path := ProjectSettings.globalize_path("user://openesg-escala.html")
	if painel.main.gravar_texto(path, _html(img.save_png_to_buffer())):
		if OS.shell_open(path) != OK:
			aviso.text = "Abra o arquivo de impressão em " + path
	else:
		aviso.text = "Não foi possível gravar a folha de impressão."




func _renderizar() -> Image:
	var sv := SubViewport.new()
	var v := _configurar()
	var fator := 2 if maxi(desenho.x, desenho.y) <= 594 else 1
	sv.size = desenho * PX_MM * fator
	sv.add_child(v)
	add_child(sv)
	sv.canvas_transform = Transform2D.IDENTITY.scaled(Vector2.ONE * fator)
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	sv.queue_free()
	return img


func _escolher_dxf() -> void:
	_validar()
	if get_ok_button().disabled:
		return
	var arquivo := FileDialog.new()
	arquivo.title = "Salvar DXF"
	arquivo.access = FileDialog.ACCESS_FILESYSTEM
	arquivo.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	arquivo.add_filter("*.dxf", "Desenho DXF")
	add_child(arquivo)
	arquivo.current_file = ("perfil-" if perfil else "planta-") + padrao.text + ".dxf"
	arquivo.file_selected.connect(_salvar_dxf)
	arquivo.visibility_changed.connect(func ():
		if not arquivo.visible:
			arquivo.queue_free())
	arquivo.popup_centered_clamped(Vector2i(840, 530))


func _salvar_dxf(path: String) -> void:
	_validar()
	if get_ok_button().disabled:
		return
	if path.get_extension().to_lower() != "dxf":
		aviso.text = "Use a extensão .dxf ao salvar o desenho."
		return
	var exportador := preload("res://dxf_padroes.gd").new()
	var h := int(horizontal.get_selected_metadata())
	var v := int(vertical.get_selected_metadata()) if perfil else h
	var texto := exportador.gerar(painel.vistas[padrao.selected], painel.main.proj, h, v, painel.main.identificador())
	exportador.free()
	if not texto.is_empty() and painel.main.gravar_texto(path, texto, false, false):
		aviso.text = "DXF salvo em " + path
		painel.main.set_status(aviso.text)
	else:
		aviso.text = "Não foi possível salvar o DXF em " + path
