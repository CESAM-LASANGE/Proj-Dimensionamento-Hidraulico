extends "res://previa_grafica.gd"


const Dxf = preload("res://dxf.gd")
const CORES := [[2, 4, 1], [7, 7, 30], [5, 5, 3], [32, 7, 94]]



class EscritorLocal extends Dxf.Escritor:
	var leste := 0.0
	var norte := 0.0

	func _p(code: int, val) -> void:
		if code in [10, 11]:
			val = float(val) + leste
		elif code in [20, 21]:
			val = float(val) + norte
		if code == 1:
			val = str(val).replace("\r", " ").replace("\n", " ")
		super._p(code, val)


var w := EscritorLocal.new()
var h := 1.0
var exagero := 1.0
var referencia := 0.0
var origem_tela := Vector2.ZERO
var camada_texto := "ROTULOS"
var unidade := 1.0
var pendentes := []


func gerar(base: Control, projeto: Dictionary, eh: int, ev: int, identificador: String) -> String:
	if base.rows.is_empty() or eh <= 0 or ev <= 0:
		return ""
	for chave in ["indice", "perfil", "lim", "rows", "nodes", "dados_nos", "siglas", "degrau_max", "saidas"]:
		set(chave, base.get(chave))
	w = EscritorLocal.new()
	pendentes.clear()
	ocupados.clear()
	segmentos.clear()
	consultas.clear()
	h = 0.0025 * eh
	unidade = h / 10.0
	exagero = float(eh) / ev
	var cores: Array = CORES[indice]
	for par in [["0", 7], ["TUBO", cores[0]], ["DISPOSITIVOS", cores[1]], ["TERRENO", cores[2]],
			["TUBOS_QUEDA", 6], ["TEXTO_NO", cores[1]], ["TEXTO_TRECHO", cores[0]], ["TITULO", 7],
			["CHAMADAS", 8], ["SETAS", cores[0]], ["GRADE", 8], ["QUADRO", cores[1]], ["NA_FINAL", 4], ["INTERFERENCIAS", 30]]:
		w.layer(par[0], par[1])
	var titulo := ("PERFIL" if perfil else "PLANTA") + " - " + str(NOMES[indice]) + " - " + str(projeto.info.get("projeto", ""))
	w.comentario("OpenEsg - " + str(NOMES[indice]) + " - " + identificador)
	var topo: Vector2
	if perfil:
		topo = _perfil_cad()
		titulo += "  " + str(rows[0].nome) + " a " + str(rows[-1].nome)
		titulo += "  H 1:%d  V 1:%d  Referencia %s m" % [eh, ev, _br(referencia, 2)]
	else:
		topo = _planta_cad(projeto)
		titulo += "  1:%d  (m)" % eh
	w.texto("TITULO", topo, h, titulo)
	w.texto("TITULO", topo + Vector2(0, 2 * h), h * 0.7, "OpenEsg - " + identificador)
	return w.gerar()


func _dispositivo(p: Vector2, id: int, raio: float) -> void:
	var tipo := _tipo(id)
	var ly := "TUBOS_QUEDA" if tipo in ["TT", "TQ"] else "DISPOSITIVOS"
	var x := Vector2(raio, 0)
	var y := Vector2(0, raio)
	match tipo:
		"TL":
			w.poli(ly, PackedVector2Array([p + y, p + x - y, p - x - y]), 0, true)
		"TR", "TT", "TP":
			w.poli(ly, PackedVector2Array([p + y, p + x, p - y, p - x]), 0, true)
		"PI", "CP":
			w.poli(ly, PackedVector2Array([p + x + y, p + x - y, p - x - y, p - x + y]), 0, true)
		_:
			w.circulo(ly, p, raio)
	if tipo in ["TT", "TQ"]:
		w.poli(ly, PackedVector2Array([p - x * 0.5, p - y * 0.5, p + x * 0.5]))
	elif tipo == "TP":
		w.linha(ly, p - x * 0.5, p + x * 0.5)
	elif tipo in ["PV", "TR", "PI"]:
		w.circulo(ly, p, raio * 0.28)


func _tela(p: Vector2) -> Vector2:
	return origem_tela + Vector2(p.x, -p.y) / unidade



func _rotulo(pos: Vector2, s: String, _cor_texto: Color, _faixa := false) -> void:
	var largura := maxf(12, s.length() * 6.8 + 5)
	var rect := Rect2(pos - Vector2(largura / 2, 12), Vector2(largura, 16))
	if ocupados.any(func (outro): return outro.intersects(rect)):
		return
	if segmentos.any(func (seg): return _intercepta(rect.grow(1), seg[0], seg[1])):
		return
	ocupados.append(rect)
	var p := (pos - origem_tela) * unidade
	w.texto(camada_texto, Vector2(p.x, -p.y), h * 0.8, s, 0, 1)


func _planta_cad(projeto: Dictionary) -> Vector2:
	var origem: Dictionary = nodes[rows[0].ni]
	w.leste = origem.e
	w.norte = origem.n
	var pontos := {}
	var limites := Rect2()
	var situacoes := {}
	for t in projeto.trechos:
		situacoes[int(t.id)] = Dxf.nome_layer(str(t.get("situacao", "REDE")))
	for r in rows:
		for id in [r.ni, r.nf]:
			if not pontos.has(id):
				var n: Dictionary = nodes[id]
				pontos[id] = Vector2(float(n.e) - w.leste, float(n.n) - w.norte)
				limites = limites.expand(pontos[id])
	origem_tela = Vector2(-limites.position.x, limites.end.y) / unidade + Vector2(320, 320)
	size = limites.size / unidade + Vector2(640, 640)
	for r in rows:
		var a: Vector2 = pontos[r.ni]
		var b: Vector2 = pontos[r.nf]
		var ly := "%s_DN%d" % [str(situacoes.get(r.id, "REDE")).left(19), r.d]
		var cor: int = CORES[indice][0]
		if indice == 2:
			var classe := clampi(int(r.yd_f * 5), 0, 4)
			ly += "_Y%d" % classe
			cor = [151, 153, 171, 191, 211][classe]
		w.layer(ly, cor)
		w.linha(ly, a, b)
		var dir := a.direction_to(b)
		var mid := (a + b) / 2
		var tam := minf(h * 0.75, a.distance_to(b) / 5)
		var lado := dir.orthogonal() * tam * 0.6
		w.poli("SETAS", PackedVector2Array([mid + dir * tam, mid - dir * tam + lado, mid - dir * tam - lado]), 0, true)
		segmentos.append([_tela(a), _tela(b), r])
	var nomes := []
	for id in pontos:
		var centro_no := _tela(pontos[id])
		ocupados.append(Rect2(centro_no - Vector2(8, 8), Vector2(16, 16)))
		_dispositivo(pontos[id], id, h * 0.7)
		var tipo := _tipo(id)
		var nome := _sigla(tipo) + " " + str(nodes[id].nome)
		if indice == 0:
			nome += " CT " + _br(nodes[id].ct)
		var item := [centro_no, nome, str(nodes[id].nome), tipo in ["TT", "TQ"]]
		nomes.append(item)
	camada_texto = "TEXTO_NO"
	for item in nomes:
		if item[3]:
			_identificar_no(item)
	camada_texto = "TEXTO_TRECHO"
	for seg in segmentos:
		var meio: Vector2 = (seg[0] + seg[1]) / 2
		var antes := ocupados.size()
		_nome_trecho(meio, seg[0].direction_to(seg[1]), seg[2], tubo)
		if ocupados.size() == antes:
			pendentes.append([meio, _descricao(seg[2]), camada_texto])
	camada_texto = "TEXTO_NO"
	for item in nomes:
		if not item[3]:
			_identificar_no(item)

	pendentes.sort_custom(func (a, b): return a[0].y < b[0].y)
	var y := limites.end.y
	for item in pendentes:
		var p: Vector2 = (item[0] - origem_tela) * unidade
		p.y = -p.y
		y = minf(y, p.y)
		var destino := Vector2(limites.end.x + 22 * h, y)
		w.linha("CHAMADAS", p, destino)
		w.texto(item[2], destino + Vector2(h, 0), 0.8 * h, item[1])
		y -= 1.6 * h
	return Vector2(limites.position.x, limites.end.y + 6 * h)


func _identificar_no(item: Array) -> void:
	var antes := ocupados.size()
	_nome_no(item)
	if ocupados.size() == antes:
		pendentes.append([item[0], item[1], camada_texto])

func _cad_y(z: float) -> float:
	return (z - referencia) * exagero


func _perfil_cad() -> Vector2:
	referencia = floorf(lim.ymin)
	var topo := ceilf(lim.ymax)
	var passo := maxf(1, ceilf(1.6 * h / exagero))
	var z := referencia
	while z <= topo:
		w.linha("GRADE", Vector2(0, _cad_y(z)), Vector2(lim.xmax, _cad_y(z)))
		w.texto("GRADE", Vector2(-h, _cad_y(z)), h * 0.7, _br(z, 1), 0, 2)
		z += passo
	var dist := 0.0
	var pontos := []
	var trechos := []
	var chegada = null
	for r in rows:
		var fim := dist + float(r.L)
		var terreno := PackedVector2Array([Vector2(dist, _cad_y(r.ct_m))])
		for amostra in r.get("amostras_ct", []):
			terreno.append(Vector2(dist + amostra[0], _cad_y(amostra[1])))
		terreno.append(Vector2(fim, _cad_y(r.ct_j)))
		w.poli("TERRENO", terreno)
		var a := Vector2(dist, _cad_y(r.cc_m))
		var b := Vector2(fim, _cad_y(r.cc_j))
		var diam := Vector2(0, exagero * r.d / 1000.0)
		w.linha("TUBO", a, b)
		if indice != 1:
			w.linha("TUBO", a + diam, b + diam)
		if indice == 2:
			w.linha("NA_FINAL", a + diam * r.yd_f, b + diam * r.yd_f)
		pontos.append([dist, r.ni, r.ct_m, r.cc_m, _queda(r.ni, chegada, r.cc_m)])
		trechos.append([dist, fim, r])
		for hit in r.get("cruzamentos", []):
			var p := Vector2(hit.distancia, _cad_y(topo if hit.z == null else hit.z))
			var nome := str(hit.nome) + " - "
			if hit.z == null:
				w.poli("INTERFERENCIAS", PackedVector2Array([p - Vector2(h, 0), p + Vector2(h, 0), p - Vector2(0, h)]), 0, true)
				nome += "sem cota"
			else:
				w.circulo("INTERFERENCIAS", p, h * 0.5)
				nome += _br(hit.z, 3) + " m"
			w.texto("INTERFERENCIAS", p + Vector2(0, h), h * 0.8, nome, 0, 1)
		dist = fim
		chegada = r.cc_j
	var ultimo: Dictionary = rows[-1]
	pontos.append([dist, ultimo.nf, ultimo.ct_j, ultimo.cc_j, _queda(ultimo.nf, chegada, saidas.get(ultimo.nf))])
	for item in pontos:
		var x: float = item[0]
		var id: int = item[1]
		item[3] = dados_nos.get(id, {}).get("cc_min", item[3])
		var alto := Vector2(x, _cad_y(item[2]))
		w.linha("DISPOSITIVOS", alto, Vector2(x, _cad_y(item[3])))
		_dispositivo(alto, id, 0.5 * h)
		var q: Dictionary = item[4]
		if not q.is_empty():
			var entrada := Vector2(x, _cad_y(q.entrada))
			var saida := Vector2(x, _cad_y(q.saida))
			var offset := Vector2(h, 0)
			w.poli("TUBOS_QUEDA", PackedVector2Array([entrada, entrada - offset, saida - offset, saida]))
			w.texto("TUBOS_QUEDA", saida - offset - Vector2(0, h), 0.8 * h, "TQ " + _br(q.altura, 3) + " m", 0, 2)
	_quadro_cad(pontos, trechos)
	return Vector2(0, _cad_y(topo) + 4 * h)


func _quadro_cad(pontos: Array, trechos: Array) -> void:
	size = Vector2(1200, 800)
	_configurar_quadro()
	var divisao := campos.find("nome")
	var esquerda := -18 * h
	var direita: float = pontos[-1][0] + 6 * h
	var y := -2 * h
	for k in campos.size():
		var chave: String = campos[k]
		var celulas := []
		var altura_linha := 1.6 * h
		if k < divisao:
			for j in pontos.size():
				var p: Array = pontos[j]
				var valor := ""
				match chave:
					"no": valor = _sigla(_tipo(p[1])) + " " + str(nodes[p[1]].nome)
					"dist": valor = _br(p[0], 2)
					"ct": valor = _br(p[2], 3)
					"cf": valor = _br(p[3], 3)
					"prof": valor = _br(p[2] - p[3], 2)
				var espaco: float = minf(trechos[maxi(0, j - 1)][2].L, trechos[mini(j, trechos.size() - 1)][2].L)
				celulas.append([p[0], espaco, valor])
		else:
			for t in trechos:
				celulas.append([(t[0] + t[1]) / 2, t[1] - t[0], _valor(t[2], chave)])
		for c in celulas:
			var largura: float = (str(c[2]).length() * 0.68 + 0.6) * h
			c.append(largura > c[1])
			if c[3]:
				altura_linha = maxf(altura_linha, largura)
		w.linha("GRADE", Vector2(esquerda, y), Vector2(direita, y))
		y -= altura_linha
		w.texto("QUADRO", Vector2(esquerda + h, y + 0.4 * h), 0.7 * h, TITULOS[chave])
		for c in celulas:
			var pos := Vector2(c[0], y + altura_linha / 2)
			var tam := minf(0.7 * h, c[1] * 0.65) if c[3] else 0.7 * h
			pos += Vector2(tam / 2, 0) if c[3] else Vector2(0, -tam / 2)
			w.texto("QUADRO", pos, tam, c[2], 90 if c[3] else 0, 1)
		if k >= divisao:
			for p in pontos:
				w.linha("GRADE", Vector2(p[0], y), Vector2(p[0], y + altura_linha))
	w.linha("GRADE", Vector2(esquerda, y), Vector2(direita, y))
	for x in [esquerda, -6 * h, direita]:
		w.linha("GRADE", Vector2(x, y), Vector2(x, -2 * h))
