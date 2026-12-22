extends Control

const NOMES := ["SANCAD", "CESG", "SewerGEMS", "OpenEsg"]
const DESCRICOES := ["Estacas e cotas", "Traçado compacto", "Lâmina final • y/D", "Material e declividade"]
const FUNDO := ["15212d", "fffef9", "f5f9ff", "ffffff"]
const TUBO := ["ffdc55", "25313c", "13588e", "a24b00"]
const TERRENO := ["ff725e", "8b4935", "34824c", "52695b"]
const TEXTO := ["6ce5f5", "222b38", "184269", "293441"]
const GRADE := ["314456", "dedad0", "d2e2f3", "e6e8eb"]

var indice := 0
var rows := []
var nodes := {}
var dados_nos := {}
var siglas := {}
var consultas := []
var campos := []
var altura := 16
var margem := 98
var tipos := {}
var degrau_max := INF
var saidas := {}
var escala_papel := Vector2.ZERO
var quedas := []

var abreviado := false


func _tipo(id: int) -> String:
	return str(dados_nos.get(id, {}).get("tipo", nodes[id].get("tipo", "")))


func _sigla(tipo: String) -> String:
	return str(siglas.get(tipo, tipo))


func _get_tooltip(pos: Vector2) -> String:
	for item in consultas:
		if item[0].has_point(pos):
			return item[1]
	if not perfil:
		for seg in segmentos:
			if pos.distance_to(Geometry2D.get_closest_point_to_segment(pos, seg[0], seg[1])) < 6:
				return _info(seg[2])
	return ""


func _info(r: Dictionary) -> String:
	return "%s  •  %s → %s  •  %s DN %d mm\nL %s m  •  i %s m/m  •  y/D final %s%%\nFundo %s → %s m  •  Recobrimento %s → %s m" % [
		r.nome, r.pv_i, r.pv_f, r.material, r.d, _br(r.L), _br(r.i, 5), _br(r.yd_f * 100, 1), _br(r.cc_m, 3), _br(r.cc_j, 3), _br(r.rec_m), _br(r.rec_j)]


func _simbolo(p: Vector2, tipo: String, cor: Color) -> void:
	var forma := PackedVector2Array()
	match tipo:
		"TL":
			forma = PackedVector2Array([p + Vector2(0, -6), p + Vector2(6, 5), p + Vector2(-6, 5)])
		"TR", "TT", "TP", "IQ":
			forma = PackedVector2Array([p + Vector2(0, -6), p + Vector2(6, 0), p + Vector2(0, 6), p + Vector2(-6, 0)])
		"CP", "PI", "ID":
			forma = PackedVector2Array([p + Vector2(-5, -5), p + Vector2(5, -5), p + Vector2(5, 5), p + Vector2(-5, 5)])
	if forma.is_empty():
		draw_circle(p, 5.5, fundo)
		draw_circle(p, 5.5, cor, false, 1.6, true)
	else:
		draw_colored_polygon(forma, fundo)
		forma.append(forma[0])
		draw_polyline(forma, cor, 1.6, true)
	if tipo in ["PV", "TR", "PI"]:
		draw_circle(p, 1.9, cor)
	elif tipo in ["TT", "TQ", "IQ"]:
		draw_polyline(PackedVector2Array([p + Vector2(-3, -1), p + Vector2(0, 2), p + Vector2(3, -1)]), cor, 2, true)
	elif tipo == "TP":
		draw_line(p - Vector2(3, 0), p + Vector2(3, 0), cor, 1.6)

var perfil := false
var zoom := 1.0
var centro := Vector2(0.5, 0.5)
var area := Rect2()
var lim := {}
var ocupados := []
var segmentos := []
var fundo: Color
var tinta: Color
var tubo: Color
var solo: Color
var grade: Color


func area_util() -> Rect2:
	if not perfil:
		return Rect2(46, 62, maxf(size.x - 92, 1), maxf(size.y - 105, 1))
	var esquerda := margem + 27
	return Rect2(esquerda, 51, maxf(size.x - esquerda - 30, 1), maxf(size.y - 67 - altura * campos.size(), 1))


func _br(x: float, dec := 2) -> String:
	return (("%." + str(dec) + "f") % x).replace(".", ",")


func _texto(pos: Vector2, s: String, cor: Color, fs := 11, largura := 200.0) -> void:
	draw_string(get_theme_default_font(), pos, s, HORIZONTAL_ALIGNMENT_LEFT, largura, fs, cor)


func _rotulo(pos: Vector2, s: String, cor: Color, faixa := false) -> void:
	var w := get_theme_default_font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 6
	var x := clampf(pos.x - w / 2, 4, size.x - w - 4)
	for delta in ([0] if faixa else [0, -16, 16]):
		var rect := Rect2(x, pos.y + delta - 12, w, 15)
		if rect.position.y < 34 or rect.end.y > (area.end.y + 7 if perfil else size.y - 3) or w > size.x - 8:
			continue
		if ocupados.any(func (outro): return outro.intersects(rect)):
			continue
		if not perfil and segmentos.any(func (seg): return _intercepta(rect.grow(2), seg[0], seg[1])):
			continue
		ocupados.append(rect)
		draw_rect(rect, fundo)
		_texto(rect.position + Vector2(3, 12), s, cor, 11, w)
		return


func _intercepta(rect: Rect2, a: Vector2, b: Vector2) -> bool:
	if not rect.intersects(Rect2(a, b - a).abs().grow(0.1)):
		return false
	var normal := (b - a).orthogonal()
	var afastamento := absf((rect.get_center() - a).dot(normal))
	return afastamento <= rect.size.dot(normal.abs()) * 0.5


func _draw() -> void:
	if size.x < 200 or size.y < 125:
		return
	fundo = Color(FUNDO[indice])
	tinta = Color(TEXTO[indice])
	tubo = Color(TUBO[indice])
	solo = Color(TERRENO[indice])
	grade = Color(GRADE[indice])
	draw_rect(Rect2(Vector2.ZERO, size), fundo)
	abreviado = false
	consultas.clear()
	tipos.clear()
	quedas.clear()
	if perfil:
		_configurar_quadro()
	area = area_util()
	ocupados.clear()
	segmentos.clear()
	if rows.is_empty():
		_texto(Vector2(18, 70), "Caminho descontínuo", tinta, 13)
	elif perfil:
		_perfil()
	else:
		_planta()
	draw_rect(Rect2(0, 0, size.x, 32), fundo)
	draw_line(Vector2(0, 32), Vector2(size.x, 32), grade)
	draw_rect(Rect2(12, 10, 4, 13), tubo)
	_texto(Vector2(24, 22), NOMES[indice], tinta, 15)
	var s: String = DESCRICOES[indice]
	if not perfil and rows.size() > 800 * zoom:
		s = "Amplie para ver rótulos"
	var w := get_theme_default_font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	if perfil:
		_legenda_perfil()
	else:
		var x := 133.0
		for tipo in tipos:
			var nome := _sigla(tipo)
			var passo := 32 + get_theme_default_font().get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			if x + passo > size.x - 4:
				break
			_simbolo(Vector2(x, 16), tipo, _cor_queda() if tipo in ["TT", "TQ"] else tubo)
			_texto(Vector2(x + 10, 20), nome, tinta, 11)
			x += passo
		if size.x - w - 14 > x:
			_texto(Vector2(size.x - w - 14, 21), s, tinta, 12)
	draw_rect(Rect2(Vector2.ZERO, size), grade, false)


func _cor(r: Dictionary) -> Color:
	if indice != 2:
		return tubo
	return Color("155e9e").lerp(Color("87359c"), clampf(r.yd_f, 0, 1))


func _descricao(r: Dictionary) -> String:
	match indice:
		0: return "%s  Ø%d  %s m  i=%s" % [r.nome, r.d, _br(r.L), _br(r.i, 4)]
		1: return "%s  Ø%d" % [r.nome, r.d]
		2: return "%s  y/D %s%%" % [r.nome, _br(r.yd_f * 100, 1)]
	return "%s  %s DN %d  •  %s%%" % [r.nome, r.material, r.d, _br(r.i * 100)]


func _planta() -> void:
	var pontos := {}
	var origem: Dictionary = nodes[rows[0].ni]
	var limites := Rect2()
	for r in rows:
		for id in [r.ni, r.nf]:
			if not pontos.has(id):
				var n: Dictionary = nodes[id]
				var p := Vector2(float(n.e) - float(origem.e), float(origem.n) - float(n.n))
				pontos[id] = p
				limites = limites.expand(p)
	var fator := minf(area.size.x / maxf(limites.size.x, 0.001), area.size.y / maxf(limites.size.y, 0.001))
	if escala_papel.x > 0:
		fator = escala_papel.x
	for id in pontos:
		pontos[id] = area.get_center() + ((pontos[id] - limites.get_center()) * fator + (Vector2(0.5, 0.5) - centro) * area.size) * zoom
	var tela := Rect2(0, 33, size.x, size.y - 33)
	var rotulos := []
	var nomes := []
	var densa := rows.size() > 800 * zoom
	for r in rows:
		var a: Vector2 = pontos[r.ni]
		var b: Vector2 = pontos[r.nf]
		if not tela.intersects(Rect2(a, b - a).abs().grow(2)):
			continue
		if not densa:
			segmentos.append([a, b, r])
		var cor := _cor(r)
		var meio := (a + b) / 2
		var eixo := a.direction_to(b)
		var lateral := eixo.orthogonal()
		draw_line(a, b, cor, [1.6, 1.3, 4.0, 2.6][indice], true)
		if a.distance_to(b) > 29:
			draw_colored_polygon(PackedVector2Array([meio + eixo * 6, meio - eixo * 5 + lateral * 4, meio - eixo * 5 - lateral * 4]), cor)
			if not densa and tela.has_point(meio):
				rotulos.append([meio, eixo, r, cor])
	for id in pontos:
		var p: Vector2 = pontos[id]
		if not tela.has_point(p):
			continue
		if densa:
			draw_circle(p, 1.7, tinta)
			continue
		var codigo := _tipo(id)
		tipos[codigo] = true
		var tipo := _sigla(codigo)
		var nome := str(nodes[id].nome)
		_simbolo(p, codigo, _cor_queda() if codigo in ["TQ", "TT"] else tubo)
		var dados: Dictionary = dados_nos.get(id, {})
		if bool(dados.get("degrau", false)) or codigo in ["PD", "ID"]:
			var v := Vector2.RIGHT
			for trecho in rows:
				if int(trecho.id) == int(dados.get("entrada_degrau", -1)):
					var mont: Dictionary = nodes[trecho.ni]
					var jus: Dictionary = nodes[trecho.nf]
					v = Vector2(float(mont.e) - float(jus.e), float(jus.n) - float(mont.n)).normalized()
					break
			var nrm := Vector2(-v.y, v.x)
			var centro := p + v * 4.5
			draw_colored_polygon(PackedVector2Array([centro - v * 2.3 - nrm * 1.6, centro + v * 2.3 - nrm * 1.6, centro + v * 2.3 + nrm * 1.6, centro - v * 2.3 + nrm * 1.6]), tubo)
		var info := "%s %s  •  Terreno %s m" % [tipo, nome, _br(nodes[id].ct, 3)]
		if dados.has("cc_min"):
			info += "\nFundo %s m  •  Profundidade %s m" % [_br(dados.cc_min, 3), _br(dados.prof)]
		if bool(dados.get("degrau", false)):
			info += "\nDegrau %s m" % _br(dados.get("queda_saida", 0), 3)
		if codigo in ["TQ", "TT"] or bool(dados.get("tq", false)):
			info += "\nTubo de queda • desnível máximo %s m" % _br(dados.get("queda", 0), 3)
		consultas.append([Rect2(p - Vector2.ONE * 9, Vector2.ONE * 18), info])
		ocupados.append(Rect2(p - Vector2.ONE * 7, Vector2.ONE * 14))
		if indice == 0:
			nome = "%s-%s  CT %s" % [tipo, nome, _br(nodes[id].ct)]
		elif indice == 3:
			nome = tipo + " " + nome
		var prioritario := codigo in ["TQ", "TT"]
		var item := [p, tipo + " " + str(nodes[id].nome) if prioritario else nome, str(nodes[id].nome), prioritario]
		if prioritario:
			nomes.push_front(item)
		else:
			nomes.append(item)
	for item in nomes:
		if item[3]:
			_nome_no(item)
	for item in rotulos:
		_nome_trecho(item[0], item[1], item[2], item[3])
	for item in nomes:
		if not item[3]:
			_nome_no(item)


func _tentar(pos: Vector2, texto: String, cor: Color) -> bool:
	var n := ocupados.size()
	_rotulo(pos, texto, cor, true)
	return ocupados.size() > n


func _nome_no(item: Array) -> void:
	var p: Vector2 = item[0]
	var cor := _cor_queda() if item[3] else tinta
	for texto in [item[1], item[2]]:
		var dx := get_theme_default_font().get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x / 2 + 13
		for offset in [Vector2(0, -12), Vector2(0, 21), Vector2(-dx, -7), Vector2(dx, -7), Vector2(-dx, 15), Vector2(dx, 15)]:
			if _tentar(p + offset, texto, cor):
				return


func _nome_trecho(meio: Vector2, eixo: Vector2, r: Dictionary, cor: Color) -> void:
	var normal := eixo.orthogonal()
	if normal.y > 0:
		normal = -normal
	for texto in [_descricao(r), "%s  DN %d" % [r.nome, r.d], str(r.nome)]:
		var w := get_theme_default_font().get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		var afastamento := absf(normal.x) * (w / 2 + 3) + absf(normal.y) * 7.5 + 5
		for deslocamento in [0, -13, 13]:
			for lado in [1, -1]:
				var pos: Vector2 = meio + normal * afastamento * lado + eixo * deslocamento + Vector2(0, 4)
				if pos.x - w / 2 < 3 or pos.x + w / 2 > size.x - 3:
					continue
				if _tentar(pos, texto, cor):
					consultas.append([ocupados[-1], _info(r)])
					return


func _cor_queda() -> Color:
	return Color("ff9176") if indice == 0 else Color("b22850")


func _queda(id: int, chegada, saida) -> Dictionary:
	var dados: Dictionary = dados_nos.get(id, {})
	if _tipo(id) not in ["TT", "TQ", "IQ"] or not dados.get("tq", false):
		return {}
	if chegada == null or saida == null or chegada - saida <= degrau_max + 1e-6:
		return {}
	return {"no": id, "entrada": chegada, "saida": saida, "altura": chegada - saida}


func _desenhar_queda(x: float, q: Dictionary) -> void:
	quedas.append(q)
	var alto := Vector2(x, _y(q.entrada))
	var baixo := Vector2(x, _y(q.saida))
	var lado := Vector2(-9, 0)
	var cor := _cor_queda()
	draw_polyline(PackedVector2Array([alto, alto + lado, baixo + lado, baixo]), cor, 2.4, true)
	if baixo.y - alto.y > 9:
		var ponta := (alto + baixo) / 2 + lado + Vector2(0, 3)
		draw_colored_polygon(PackedVector2Array([ponta, ponta + Vector2(-4, -6), ponta + Vector2(4, -6)]), cor)
	var texto := "TQ " + _br(q.altura, 2) + " m"
	_rotulo(Vector2(x - 48, baixo.y + 15), texto, cor)
	consultas.push_front([Rect2(x - 15, alto.y - 4, 20, baixo.y - alto.y + 8), "Tubo de queda • entrada %s m • saída %s m • desnível %s m" % [_br(q.entrada, 3), _br(q.saida, 3), _br(q.altura, 3)]])


func _x(dist: float) -> float:
	if escala_papel.x > 0:
		return area.get_center().x + (dist - lim.xmax / 2) * escala_papel.x
	return area.get_center().x + (dist / lim.xmax - centro.x) * area.size.x * zoom


func _y(z: float) -> float:
	if escala_papel.y > 0:
		return area.get_center().y - (z - (lim.ymax + lim.ymin) / 2) * escala_papel.y
	return area.end.y - (z - lim.ymin) * area.size.y / (lim.ymax - lim.ymin)


func _perfil() -> void:
	var trechos := []
	var passos := 4 if area.size.y > 125 else 2
	for k in passos + 1:
		var z := lerpf(lim.ymin, lim.ymax, float(k) / passos)
		var y := _y(z)
		draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), grade)

	var dist := 0.0
	var pontos := []

	var cruzamentos := []
	var chegada = null
	for r in rows:
		var a := _x(dist)
		var b := _x(dist + r.L)
		if b >= area.position.x and a <= area.end.x:
			var inicio := Vector2(a, _y(r.cc_m))
			var fim := Vector2(b, _y(r.cc_j))
			var topo := Vector2(a, _y(r.ct_m))
			for amostra in r.get("amostras_ct", []):
				var p := Vector2(_x(dist + amostra[0]), _y(amostra[1]))
				draw_line(topo, p, solo, 2, true)
				if indice == 0:
					draw_line(p, Vector2(p.x, area.end.y), grade)
				topo = p
			draw_line(topo, Vector2(b, _y(r.ct_j)), solo, 2, true)
			var h := Vector2(0, _y(r.cc_m) - _y(r.cc_m + r.d / 1000.0))
			draw_line(inicio, fim, _cor(r), 2, true)
			if indice != 1:
				draw_line(inicio - h, fim - h, _cor(r), 1, true)
			if indice == 2:
				draw_line(inicio - h * r.yd_f, fim - h * r.yd_f, Color("04b4d1"), 1.6, true)
			pontos.append([a, r.ct_m, r.cc_m, r.pv_i, dist, r.ni, _queda(r.ni, chegada, r.cc_m)])
			if r.id == rows[-1].id:
				pontos.append([b, r.ct_j, r.cc_j, r.pv_f, dist + r.L, r.nf, _queda(r.nf, r.cc_j, saidas.get(r.nf))])
			trechos.append([maxf(a, area.position.x), minf(b, area.end.x), r])
			cruzamentos.append_array(r.get("cruzamentos", []))
		chegada = r.cc_j
		dist += r.L

	draw_rect(Rect2(0, 33, area.position.x - 1, area.end.y - 32), fundo)
	draw_rect(Rect2(area.end.x + 1, 33, size.x - area.end.x - 1, area.end.y - 32), fundo)
	for k in passos + 1:
		var z := lerpf(lim.ymin, lim.ymax, float(k) / passos)
		_texto(Vector2(5, _y(z) + 4), _br(z), tinta, 10, 48)
	for dado in pontos:
		var x: float = dado[0]
		if x < area.position.x - 1 or x > area.end.x + 1:
			continue
		var alto := Vector2(x, _y(dado[1]))
		var dados: Dictionary = dados_nos.get(dado[5], {})
		dado[2] = dados.get("cc_min", dado[2])
		var baixo := Vector2(x, _y(dado[2]))
		draw_line(alto, baixo, tinta, 2, true)
		var codigo := _tipo(dado[5])
		var tem_tq := codigo in ["TT", "TQ"]
		if x >= area.position.x and x <= area.end.x:
			_simbolo(alto, codigo, _cor_queda() if tem_tq else tinta)
			ocupados.append(Rect2(alto - Vector2.ONE * 7, Vector2.ONE * 14))
			consultas.append([Rect2(x - 7, alto.y - 7, 14, baixo.y - alto.y + 15), "%s %s  •  Desnível máximo %s m" % [_sigla(codigo), dado[3], _br(dados.get("queda", 0), 3)]])
	for dado in pontos:
		if not dado[6].is_empty() and dado[0] >= area.position.x and dado[0] <= area.end.x:
			_desenhar_queda(dado[0], dado[6])
	_quadro(pontos, trechos)
	for hit in cruzamentos:
		var x := _x(hit.distancia)
		if x < area.position.x or x > area.end.x:
			continue
		var y := _y(hit.z) if hit.z != null else area.position.y
		var cor := Color("ff9755") if indice == 0 else Color("bd3327")
		if hit.z == null:
			draw_colored_polygon(PackedVector2Array([Vector2(x - 5, y), Vector2(x + 5, y), Vector2(x, y + 7)]), cor)
		else:
			draw_circle(Vector2(x, y), 4, cor)
		var texto := str(hit.nome) + " " + (_br(hit.z, 3) + " m" if hit.z != null else "sem cota")
		consultas.push_front([Rect2(x - 7, y - 6, 14, 15), texto])
		_rotulo(Vector2(x, y - 8 if hit.z != null else y + 20), texto, cor)

const TITULOS := {
	"no": "Nó", "dist": "Distância (m)", "ct": "Terreno (m)", "cf": "Fundo (m)", "prof": "Profund. (m)",
	"nome": "Trecho", "material": "Material", "d": "DN (mm)", "L": "Extensão (m)", "i": "Decliv. (%)",
	"yd_f": "y/D final (%)", "v_f": "V final (m/s)", "qj_f": "Q final (L/s)"
}


func _configurar_quadro() -> void:
	altura = 20 if size.y >= 480 else 16
	margem = 114 if altura == 20 else 90
	var destaque: String = ["L", "d", "yd_f", "i"][indice]
	campos = ["no", "dist", "ct", "cf", "prof", "nome", destaque]
	if size.y < 245:
		campos = ["no", "nome", destaque]
	elif size.y < 295:
		campos = ["no", "dist", "cf", "nome", destaque]
	elif size.y >= 480:
		for chave in ["material", "d", "L", "i", "yd_f", "v_f", "qj_f"]:
			if not campos.has(chave):
				campos.append(chave)


func _legenda_perfil() -> void:
	var x := 132.0
	var itens := [["Terreno", solo], ["Tubo", tubo]]
	if indice == 2:
		itens.append(["NA final", Color("04b4d1")])
	for item in itens:
		draw_line(Vector2(x, 16), Vector2(x + 16, 16), item[1], 2.5)
		_texto(Vector2(x + 21, 20), item[0], tinta, 11)
		x += 75
	if abreviado and size.x > x + 200:
		_texto(Vector2(x + 4, 20), "Amplie para ler os valores", tinta, 11)
	if size.x > x + 85:
		_texto(Vector2(size.x - 72, 20), "Cota (m)", tinta, 11)


func _valor(r: Dictionary, chave: String) -> String:
	match chave:
		"nome", "material": return str(r[chave])
		"d": return str(int(r.d))
		"i": return _br(r.i * 100, 3)
		"yd_f": return _br(r.yd_f * 100, 1)
		"qj_f": return _br(r.qj_f, 3)
	return _br(r[chave])


func _quadro(pontos: Array, trechos: Array) -> void:
	var y0 := size.y - altura * campos.size() - 3
	var fs := 12 if altura == 20 else 10
	var linha := grade.lerp(tinta, 0.18)
	var fonte := get_theme_default_font()
	var ultimo := float(margem)
	var fim_nos := campos.find("nome")
	for k in campos.size():
		var y := y0 + altura * k
		if k % 2 == 0:
			draw_rect(Rect2(1, y, size.x - 2, altura), fundo.lerp(grade, 0.38))
		draw_rect(Rect2(1, y, margem - 1, altura), fundo.lerp(grade, 0.72))
		draw_line(Vector2(1, y), Vector2(size.x - 1, y), linha, 1.5 if k == fim_nos else 1.0)
		_texto(Vector2(7, y + altura - 4), TITULOS[campos[k]], tinta, fs, margem - 9)
	draw_line(Vector2(margem, y0), Vector2(margem, size.y - 3), linha)
	var separador := y0 + fim_nos * altura
	for ponto in pontos:
		var x: float = ponto[0]
		if x < area.position.x - 0.1 or x > area.end.x + 0.1:
			continue
		var nome := _sigla(_tipo(ponto[5])) + " " + str(ponto[3])
		var valores := {"no": nome, "dist": _br(ponto[4], 1), "ct": _br(ponto[1]), "cf": _br(ponto[2]), "prof": _br(ponto[1] - ponto[2])}
		var largura := 0.0
		for chave in campos.slice(0, fim_nos):
			largura = maxf(largura, fonte.get_string_size(valores[chave], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 4)
		if largura > 54:
			valores.no = str(ponto[3])
			largura = 0.0
			for chave in campos.slice(0, fim_nos):
				largura = maxf(largura, fonte.get_string_size(valores[chave], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 4)
		consultas.append([Rect2(x - 10, y0, 20, separador - y0), "%s  •  %s m  •  Terreno %s m  •  Fundo %s m" % [nome, _br(ponto[4]), _br(ponto[1], 3), _br(ponto[2], 3)]])
		if x - largura / 2 < ultimo or x + largura / 2 > size.x:
			abreviado = true
			continue
		ultimo = x + largura / 2
		draw_line(Vector2(x, area.end.y), Vector2(x, y0), linha)
		for k in fim_nos:
			draw_string(fonte, Vector2(x - largura / 2, y0 + (k + 1) * altura - 4), valores[campos[k]], HORIZONTAL_ALIGNMENT_CENTER, largura, fs, tinta)
		consultas[-1][0] = Rect2(x - largura / 2, y0, largura, separador - y0)
	for trecho in trechos:
		var a: float = trecho[0]
		var b: float = trecho[1]
		if b <= a:
			continue
		var r: Dictionary = trecho[2]
		draw_line(Vector2(a, separador), Vector2(a, size.y - 3), linha)
		draw_line(Vector2(b, separador), Vector2(b, size.y - 3), linha)
		var resumo := _info(r)
		for chave in ["L", "i", "yd_f", "v_f", "qj_f"]:
			resumo += "\n%s  •  %s" % [TITULOS[chave], _valor(r, chave)]
		consultas.append([Rect2(a, separador, b - a, size.y - separador), resumo])
		for k in range(fim_nos, campos.size()):
			var s := _valor(r, campos[k])
			if campos[k] not in ["nome", "material"] and s.contains(",") and fonte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 3 > b - a:
				s = s.rstrip("0").trim_suffix(",")
			if fonte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 3 > b - a:
				abreviado = true
				s = "…"
			if b - a >= 11:
				draw_string(fonte, Vector2(a, y0 + (k + 1) * altura - 4), s, HORIZONTAL_ALIGNMENT_CENTER, b - a, fs, _cor(r) if k == fim_nos else tinta)
