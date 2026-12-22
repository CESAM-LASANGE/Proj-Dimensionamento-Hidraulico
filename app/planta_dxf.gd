extends RefCounted

const Pos = preload("res://dxf_posicoes.gd")


const Dxf = preload("res://dxf.gd")
const Net = preload("res://net.gd")
const Geo = preload("res://geo.gd")
const CAMPOS := ["nome", "L", "material", "d", "i", "v_f", "qj_i", "qj_f", "yd_f"]
const NOMES := {"nome": "Trecho", "L": "L", "material": "Mat", "d": "DN", "i": "I", "v_f": "Vf", "qj_i": "Qi", "qj_f": "Qf", "yd_f": "y/D"}

class Escritor extends Dxf.Escritor:
	var e := 0.0
	var n := 0.0
	var blocos := false
	var larguras := {}

	func _p(c: int, v) -> void:
		if c in [10, 11, 12, 13]:
			v = float(v) + e
		elif c in [20, 21, 22, 23]:
			v = float(v) + n
		elif c == 1:
			v = str(v).replace("\n", " ").replace("\r", " ")
		super._p(c, v)

	func linha(ly: String, a: Vector2, b: Vector2) -> void:
		if float(larguras.get(ly, 0)) <= 0:
			super.linha(ly, a, b)
			return
		poli(ly, PackedVector2Array([a, b]))

	func poli(ly: String, pts: PackedVector2Array, z := 0.0, fechada := false) -> void:
		var largura := float(larguras.get(ly, 0))
		if largura <= 0 or pts.size() < 2:
			super.poli(ly, pts, z, fechada)
			return
		_ent("POLYLINE", ly)
		_p(66, 1)
		super._p(10, 0.0)
		super._p(20, 0.0)
		_p(30, z)
		_p(70, 1 if fechada else 0)
		_p(40, largura)
		_p(41, largura)
		for p in pts:
			_p(0, "VERTEX")
			_p(8, ly)
			_p(10, p.x)
			_p(20, p.y)
			_p(30, z)
		_p(0, "SEQEND")
		_p(8, ly)

	func triangulo(ly: String, a: Vector2, b: Vector2, c: Vector2) -> void:
		_ent("SOLID", ly)
		for i in 4:
			var p: Vector2 = [a, b, c, c][i]
			_p(10 + i, p.x)
			_p(20 + i, p.y)
			_p(30 + i, 0.0)

	func inserir(ly: String, bloco: String, p: Vector2, fator: float, ang := 0.0) -> void:
		_ent("INSERT", ly)
		_p(2, bloco)
		_p(10, p.x)
		_p(20, p.y)
		_p(30, 0.0)
		_p(41, fator)
		_p(42, fator)
		_p(43, fator)
		_p(50, ang)
		blocos = true

	func gerar() -> String:
		var txt := super.gerar()
		if not blocos:
			return txt

		var b := "0\nSECTION\n2\nBLOCKS\n"
		for nome in ["SANC_PV", "SANC_SETA", "SANC_TEXTOPVS"]:
			b += "0\nBLOCK\n8\n0\n2\n" + nome + "\n70\n0\n10\n0\n20\n0\n30\n0\n3\n" + nome + "\n1\n\n"
			match nome:
				"SANC_PV":
					b += "0\nCIRCLE\n8\n0\n10\n0\n20\n0\n30\n0\n40\n1\n"
				"SANC_SETA":
					b += "0\nSOLID\n8\n0\n10\n1\n20\n0\n30\n0\n11\n-1\n21\n-0.34\n31\n0\n12\n-1\n22\n0.34\n32\n0\n13\n-1\n23\n0.34\n33\n0\n"
				"SANC_TEXTOPVS":
					b += "0\nLINE\n8\n0\n10\n0\n20\n0\n30\n0\n11\n1\n21\n0\n31\n0\n"
			b += "0\nENDBLK\n8\n0\n"
		b += "0\nENDSEC\n"
		return txt.replace("0\nSECTION\n2\nENTITIES\n", b + "0\nSECTION\n2\nENTITIES\n")

static func nome_camada(s: String) -> String:
	return Dxf.nome_layer(s).left(63).strip_edges()
var w := Escritor.new()
var cfg := {}
var layers := {}
var cores := {}
var campos := {}
var ocupados := []
var linhas := []
var chamadas := []
var direcoes_nos := {}
var textos_ocupados := []
var h := 2.5
var seta := 4.0
var raio := 1.75
var dec := 3
var pad := 0
var ox := 0.0
var oy := 0.0

func _sanc_num(v: float, casas: int) -> String:
	return ("%." + str(casas) + "f") % v

func _sanc_comp(v: float) -> String:
	var s := _sanc_num(v, 2)
	if s.ends_with("00"): return s.left(s.length() - 3)
	if s.ends_with("0"): return s.left(s.length() - 1)
	return s

func _br(v: float, casas: int = -1) -> String:
	var n := dec if casas < 0 else casas
	return (("%." + str(n) + "f") % v).replace(".", ",")

func _local(e: float, n: float) -> Vector2:
	return Vector2(e - ox, n - oy)

func _layer(k: String) -> String:
	return str(layers[k])

func _definir(k: String, nome: String, cor: int) -> void:
	layers[k] = nome
	cores[k] = cor
	w.layer(nome, cor)

func _cor_diametro_cesg(dn: int) -> int:
	var cores_padrao := {100: 3, 150: 1, 200: 5, 250: 6, 300: 4, 350: 2, 400: 140, 450: 30, 500: 94, 600: 200, 700: 40, 800: 160}
	if cores_padrao.has(dn): return int(cores_padrao[dn])
	var alternativas := [10, 20, 50, 80, 110, 130, 170, 190, 210, 230]
	return 8 if dn <= 0 else alternativas[absi(dn) % alternativas.size()]

func _camada_rede_personalizada(dn: int) -> String:
	var base := str(cfg.custom.layers.get("rede", "REDE")).strip_edges()
	if base.is_empty() or base == "REDE": base = "ESG"
	return Dxf.nome_layer(base).left(50) + "-" + (str(dn) if dn > 0 else "SEM-DN")

func _estilos() -> void:
	var nomes := {}
	var pal := {}
	if pad == 0:
		nomes = {"rede": "SANC_REDE", "setas": "SANC_SETA", "nos": "SANC_PV", "textos": "SANC_TEXTO", "cotas": "SANC_TEXTOPVS", "numero": "SANC_NUMERO", "num_no": "SANC_NUMPV", "chamadas": "SANC_CHAMADAS"}
		pal = {"rede": 5, "setas": 1, "nos": 3, "textos": 3, "cotas": 3, "numero": 3, "num_no": 3, "chamadas": 1}
	elif pad == 1:
		nomes = {"rede": "Rede_Projetada", "setas": "Galerias", "nos": "PV", "cotas": "TXT-COTA_FUNDO", "ct": "TXT-COTA_TERRENO", "num_no": "TXT-NOME_NO", "tl": "TL",
			"nome": "TXT-NOMETRECHO", "L": "TXT-EXTENSAO", "d": "TXT-DIAM", "i": "TXT-DECLIV", "prof_m": "TXT-PROF-MONTANTE", "prof_j": "TXT-PROF-JUSANTE", "prof": "TXT-PROF"}
		pal = {"rede": 1, "setas": 7, "nos": 3, "cotas": 7, "ct": 7, "num_no": 3, "tl": 3, "nome": 5, "L": 7, "d": 7, "i": 7}
	else:
		nomes = cfg.custom.layers.duplicate()
		pal = cfg.custom.cores.duplicate()
		nomes["numero"] = nomes.textos
		nomes["num_no"] = nomes.get("num_no", nomes.nos)
		nomes["ct"] = nomes.get("ct", nomes.cotas)
		nomes["tl"] = nomes.get("tl", nomes.nos)
		pal["numero"] = pal.get("textos", 7)
		pal["num_no"] = pal.get("num_no", pal.get("nos", 7))
		for k in CAMPOS:
			nomes[k] = nomes.get("txt_" + str(k), nomes.textos)
			pal[k] = pal.get("txt_" + str(k), pal.get("textos", 7))
	for k in nomes:
		_definir(k, str(nomes[k]), int(pal.get(k, 7)))

	for k in CAMPOS:
		if not layers.has(k):
			layers[k] = layers.get("textos", layers.get("numero", "SANC_TEXTO"))
			cores[k] = 7
	for k in ["ct", "num_no", "tl", "numero"]:
		if not layers.has(k):
			layers[k] = layers.get("nos", "SANC_PV") if k == "tl" else layers.get("cotas", "SANC_TEXTOPVS")

func _texto(k: String, p: Vector2, s: String, ang := 0.0) -> void:
	if not s.is_empty():
		w.texto(_layer(k), p, h, s, ang, 1)
		textos_ocupados.append([_caixa(p, s, ang), s.length()])

func _texto_centro(k: String, p: Vector2, s: String, eixo: Vector2, normal: Vector2, cima: bool) -> void:

	var base := p + normal * (h * 1.0 if cima else -h * 2.0)
	w.texto(_layer(k), base, h, s, rad_to_deg(eixo.angle()), 1)
	var largura := _largura(s)
	ocupados.append(Rect2(base - eixo * largura / 2 - normal * h * 0.2, eixo * largura + normal * h * 1.4).abs().grow(h * 0.3))

func _largura(s: String) -> float:
	return maxf(h, s.length() * h * 0.72)

func _caixa(p: Vector2, s: String, ang := 0.0) -> Rect2:
	var eixo := Vector2.RIGHT.rotated(deg_to_rad(ang))
	var nrm := Vector2(-eixo.y, eixo.x)
	var a := p - eixo * _largura(s) / 2
	var b := p + eixo * _largura(s) / 2
	return Rect2(a, Vector2.ZERO).expand(b).expand(a + nrm * h).expand(b + nrm * h).grow(h * 0.18)

func _valor(r: Dictionary, k: String) -> String:
	if k == "prof":
		if not r.has("pc_m") or not r.has("pc_j"): return ""
		return _br(maxf(float(r.pc_m), float(r.pc_j)))
	if k == "prof_m" or k == "prof_j":
		var origem := "pc_m" if k == "prof_m" else "pc_j"
		if not r.has(origem) or r[origem] == null: return ""
		return _br(float(r[origem]))
	if not r.has(k) or r[k] == null:
		return ""
	match k:
		"nome", "material": return str(r[k])
		"d": return "%%c" + str(int(r[k]))
		"L": return _br(float(r[k]))
		"i": return _br(float(r[k]), maxi(dec, 4))
		"v_f": return _br(float(r[k])) + " m/s"
		"qj_i", "qj_f": return _br(float(r[k])) + " L/s"
		"yd_f": return _br(float(r[k]) * 100) + "%"
	return ""

func _rotulos(r: Dictionary) -> void:
	if pad == 0:
		var nome := _valor(r, "nome")
		_linha_texto(1, "numero", nome)
		var partes := [_valor(r, "L"), _valor(r, "d"), _valor(r, "i")]
		var validos := []
		for s in partes:
			if not str(s).is_empty(): validos.append(s)
		_linha_texto(2, "textos", " - ".join(validos))
	elif pad == 1:
		_linha_texto(1, "nome", _valor(r, "nome"))
		var cima := []
		var baixo := []
		for k in ["L"]:
			if not _valor(r, k).is_empty(): cima.append([k, _valor(r, k)])
		for k in ["d", "i"]:
			if not _valor(r, k).is_empty(): baixo.append([k, _valor(r, k)])
		for j in cima.size():
			_linha_texto(1, cima[j][0], cima[j][1])
		for j in baixo.size():
			_linha_texto(2 + j, baixo[j][0], baixo[j][1])
	else:
		var lista := CAMPOS.duplicate()
		lista.sort_custom(func (a, b): return float(cfg.custom.campos[a].ordem) < float(cfg.custom.campos[b].ordem))
		for lado in [1, 2]:
			var itens := []
			for k in lista:
				if int(cfg.custom.campos[k].pos) == lado and not _valor(r, k).is_empty():
					itens.append(_valor(r, k))
			_linha_texto(lado, "textos", "  |  ".join(itens))
var anotacoes := []

func _linha_texto(pos: int, k: String, s: String) -> void:
	if not s.is_empty():
		anotacoes.append([pos, k, s])

func _anotar_trecho(a: Vector2, b: Vector2, r: Dictionary) -> void:
	var dir := a.direction_to(b)
	if dir.is_zero_approx(): return
	var meio := (a + b) / 2
	var ang := rad_to_deg(dir.angle())
	var eixo := dir
	if ang > 90 or ang <= -90:
		eixo = -dir
	ang = rad_to_deg(eixo.angle())
	var normal := Vector2(-eixo.y, eixo.x)
	var tam := minf(seta / 2, a.distance_to(b) * 0.18)
	if pad == 0:
		w.inserir(_layer("setas"), "SANC_SETA", meio, tam, rad_to_deg(dir.angle()))
	else:
		var ponta := meio + dir * tam
		w.triangulo(_layer("setas"), ponta, meio - dir * tam + dir.orthogonal() * tam * 0.34, meio - dir * tam - dir.orthogonal() * tam * 0.34)
	ocupados.append(Rect2(meio - Vector2.ONE * tam, Vector2.ONE * tam * 2))
	if pad in [1, 2]:
		if pad == 1:
			_anotar_trecho_cesg(a, b, eixo, normal, ang, r)
			return
		var posicoes: Dictionary = cfg.custom.get("posicoes", Pos.de_campos(cfg.custom.campos))
		_anotar_posicoes(a, b, eixo, normal, ang, r, posicoes)
		return
	if pad == 0:

		var nome := str(r.get("nome", ""))
		var partes := []
		if r.get("L") != null: partes.append(_sanc_comp(float(r.L)))
		if r.get("d") != null: partes.append(str(int(r.d)))
		if r.get("i") != null: partes.append(_sanc_num(float(r.i), 4))
		var folga := maxf(h * 0.22, tam * 0.34 + h * 0.12)
		if not nome.is_empty():
			var pos_nome := meio + normal * folga
			_texto("numero", pos_nome, nome, ang)
			ocupados.append(_caixa(pos_nome, nome, ang))
		var dados := " - ".join(partes)
		if not dados.is_empty():
			var pos_dados := meio - normal * (folga + h)
			_texto("textos", pos_dados, dados, ang)
			ocupados.append(_caixa(pos_dados, dados, ang))
		return
	anotacoes.clear()
	_rotulos(r)
	var cont := {1: 0, 2: 0, 3: 0}
	for item in anotacoes:
		var lado: int = item[0]
		var desloc := h * (1.5 + float(cont[lado]) * 1.55)
		var p := meio + normal * desloc * (1 if lado == 1 else -1)
		var caixa := _caixa(p, item[2], ang)

		var tent := 0
		while _conflito(caixa) and tent < 12:
			desloc += h * 1.5
			p = meio + normal * desloc * (1 if lado == 1 else -1)
			caixa = _caixa(p, item[2], ang)
			tent += 1
		_texto(str(item[1]), p, str(item[2]), ang)
		ocupados.append(caixa)
		cont[lado] += 1

func _texto_cesg(k: String, p: Vector2, s: String, ang: float, altura: float) -> void:
	if s.is_empty(): return
	w.texto(_layer(k), p, altura, s, ang, 1)
	var eixo := Vector2.RIGHT.rotated(deg_to_rad(ang))
	var normal := eixo.orthogonal()
	var meia := eixo * maxf(altura, float(s.length()) * altura * 0.72) / 2
	var caixa := Rect2(p - meia, Vector2.ZERO).expand(p + meia).expand(p - meia + normal * altura).expand(p + meia + normal * altura)
	ocupados.append(caixa)
	textos_ocupados.append([caixa, s.length()])

func _anotar_extremidade(a: Vector2, b: Vector2, normal: Vector2, ang: float, k: String, s: String, montante: bool, acima: bool) -> void:
	if s.is_empty(): return
	var eixo := Vector2.RIGHT.rotated(deg_to_rad(ang))
	var hh := h
	var ancora := a.lerp(b, 0.15 if montante else 0.85)
	var p := Vector2.ZERO
	var caixa := Rect2()
	var achou := false
	for fator in [1.0, 0.9, 0.8, 0.7, 0.65]:
		hh = h * float(fator)
		for passo in 6:
			var afast := hh * (0.45 + passo * 0.7 if acima else -1.8 - passo * 0.7)
			p = ancora + normal * afast
			caixa = _caixa_orientada(p, eixo, normal, maxf(hh, float(s.length()) * hh * 0.72), hh)
			if not _conflito(caixa.grow(hh * 0.12)):
				achou = true
				break
		if achou: break
	var camada := "txt_" + k if pad == 2 and layers.has("txt_" + k) else k
	w.texto(_layer(camada), p, hh, s, ang, 1)
	ocupados.append(caixa)
	textos_ocupados.append([caixa, s.length()])

func _caixa_orientada(p: Vector2, eixo: Vector2, normal: Vector2, largura: float, altura: float) -> Rect2:
	var meia := eixo * largura / 2
	var alto := normal * altura
	return Rect2(p - meia, Vector2.ZERO).expand(p + meia).expand(p - meia + alto).expand(p + meia + alto)

func _anotar_trecho_cesg(a: Vector2, b: Vector2, eixo: Vector2, normal: Vector2, ang: float, r: Dictionary) -> void:
	var comp := a.distance_to(b)
	var hh := minf(h, comp / 42.0)
	var meio := (a + b) / 2
	_texto_cesg("nome", meio + normal * hh * 2.25, str(r.get("nome", "")), ang, hh)
	if r.get("L") != null: _texto_cesg("L", meio + normal * hh * 1.0, _br(float(r.L), 2), ang, hh)
	if r.get("i") != null: _texto_cesg("i", meio - normal * hh * 1.65, _br(float(r.i), 5), ang, hh)
	if r.get("d") != null:
		var pd := a.lerp(b, 0.15)
		_texto_cesg("d", pd - normal * hh * 1.65, "%%c" + str(int(r.d)), ang, hh)
	if r.get("pc_m") != null:
		_texto_cesg("prof_m", a.lerp(b, 0.15) + normal * hh * 0.3, _br(float(r.pc_m), 2), ang, hh)
	if r.get("pc_j") != null:
		_texto_cesg("prof_j", a.lerp(b, 0.85) + normal * hh * 0.3, _br(float(r.pc_j), 2), ang, hh)

func _valor_personalizado(r: Dictionary, k: String) -> String:
	if k == "prof" and r.get("pc_m") != null and r.get("pc_j") != null:
		return _br(maxf(float(r.pc_m), float(r.pc_j)), 2)
	if k in ["prof_m", "prof_j"]:
		var chave := "pc_m" if k == "prof_m" else "pc_j"
		if r.get(chave) == null: return ""
		return _br(float(r[chave]), 2)
	if r.get(k) == null: return ""
	match k:
		"L": return _br(float(r[k]), 2)
		"i":
			var valor := _br(float(r[k]), 4).trim_suffix("0").trim_suffix("0").trim_suffix("0").trim_suffix("0").trim_suffix(",")
			return valor
		"d": return "%%c" + str(int(r[k]))
		"v_f", "qj_i", "qj_f": return _br(float(r[k]), 2)
		"yd_f": return _br(float(r[k]) * 100, 2)
	return str(r[k])


func _anotar_posicoes(a: Vector2, b: Vector2, eixo: Vector2, normal: Vector2, ang: float, r: Dictionary, posicoes: Dictionary) -> void:
	var comp := a.distance_to(b)
	if comp < 0.001: return
	var pos := Pos.normalizar(posicoes)
	var itens := {}
	var alturas := {"centro": h, "M": h, "J": h}
	for i in range(1, 9):
		var partes := []
		for k in pos[str(i)]:
			var valor := _valor_personalizado(r, k)
			if not valor.is_empty():
				if k in ["material", "v_f", "qj_i", "qj_f", "yd_f"]:
					valor = str(Pos.SIGLAS[k]) + " " + valor
				partes.append([k, valor])
		itens[i] = partes
		var texto := " | ".join(partes.map(func (par): return str(par[1])))
		var grupo := "M" if i in [5, 6] else ("J" if i in [7, 8] else "centro")
		if not texto.is_empty():
			var largura_texto := float(texto.length()) * h * 0.72
			var fator := minf(1.0, comp * 0.7 / maxf(h, largura_texto))
			alturas[grupo] = maxf(h * 0.65, minf(float(alturas[grupo]), h * fator))
	for i in range(1, 9):
		var partes: Array = itens[i]
		if partes.is_empty(): continue
		if i >= 5 and partes.size() == 1:
			_anotar_extremidade(a, b, normal, ang, str(partes[0][0]), str(partes[0][1]), i in [5, 6], i in [5, 7])
			continue
		var grupo := "M" if i in [5, 6] else ("J" if i in [7, 8] else "centro")
		var hh: float = alturas[grupo]
		var cima := i in [1, 2, 5, 7]
		var externa := i in [2, 4]
		var largura := 0.0
		var medidas := []
		for par in partes:
			var medida := maxf(hh, float(str(par[1]).length()) * hh * 0.72)
			medidas.append(medida)
			largura += medida
		var esp := hh * 0.32
		largura += esp * (partes.size() - 1)
		var folga := hh * 0.45
		if grupo == "centro":
			folga = maxf(folga, minf(seta / 2, comp * 0.18) * 0.34 + hh * 0.25)
		var afast := folga + (hh * 1.04 if externa else 0.0)
		if not cima: afast = -folga - hh * (2.04 if externa else 1.0)
		var t := 0.5
		if grupo != "centro":

			t = 0.15 if grupo == "M" else 0.85
		var centro := a.lerp(b, t) + normal * afast
		for tentativa in 8:
			var caixa_teste := _caixa_orientada(centro, eixo, normal, largura, hh)
			if not _conflito(caixa_teste.grow(hh * 0.1)): break
			centro += normal * hh * (0.7 if cima else -0.7)
		var cursor := -largura / 2
		for j in partes.size():
			var k: String = partes[j][0]
			var p := centro + eixo * (cursor + float(medidas[j]) / 2)
			var camada := k if pad == 1 and layers.has(k) else ("txt_" + k if layers.has("txt_" + k) else "textos")
			w.texto(_layer(camada), p, hh, str(partes[j][1]), ang, 1)
			var meia_texto := eixo * float(medidas[j]) / 2
			var alto_texto := normal * hh
			var caixa_texto := Rect2(p - meia_texto, Vector2.ZERO).expand(p + meia_texto).expand(p - meia_texto + alto_texto).expand(p + meia_texto + alto_texto)
			textos_ocupados.append([caixa_texto, str(partes[j][1]).length()])
			cursor += float(medidas[j]) + esp
		var meia := eixo * largura / 2
		var alto := normal * hh
		var caixa := Rect2(centro - meia, Vector2.ZERO).expand(centro + meia).expand(centro - meia + alto).expand(centro + meia + alto)
		ocupados.append(caixa)


func _canto_inferior() -> Vector2:
	var xmin := INF
	var ymin := INF
	for i in range(0, w.corpo.size() - 1, 2):
		var codigo := int(w.corpo[i])
		if codigo >= 10 and codigo <= 13:
			xmin = minf(xmin, float(w.corpo[i + 1]) - ox)
		elif codigo >= 20 and codigo <= 23:
			ymin = minf(ymin, float(w.corpo[i + 1]) - oy)
	if not is_finite(xmin) or not is_finite(ymin): return Vector2.ZERO

	return Vector2(xmin - h * 5, ymin - h * 6)

func _simbolo_legenda(ly: String, p: Vector2, tipo: String) -> void:
	var r := h * 0.7
	if pad == 1:
		_simbolo_personalizado(-1, p, tipo, {"tq": tipo in ["TQ", "TT", "IQ"], "degrau": tipo in ["PD", "ID"]}, ly)
		return
	if pad == 0:
		if tipo in ["TQ", "TT", "IQ"]:
			w.circulo(ly, p, r)
			_ponto_queda(_layer("chamadas"), p, Vector2.LEFT)
		else:
			_simbolo_personalizado(-1, p, tipo, {"degrau": tipo in ["PD", "ID"]}, ly)
		return
	if pad == 2:
		_simbolo_personalizado(-1, p, tipo, {"tq": tipo in ["TQ", "TT", "IQ"], "degrau": tipo in ["PD", "ID"]}, ly)
		return
	if tipo == "TL" and pad == 0:
		w.poli(ly, PackedVector2Array([p + Vector2(0, r), p + Vector2(r, -r), p + Vector2(-r, -r)]), 0, true)
	elif tipo in ["PI", "ID", "IQ"] and pad == 0:
		w.poli(ly, PackedVector2Array([p + Vector2(r, r), p + Vector2(r, -r), p - Vector2(r, r), p + Vector2(-r, r)]), 0, true)
	else:
		w.circulo(ly, p, r * 0.5 if tipo == "TL" and pad == 1 else r)
		if tipo == "TP" or (pad == 1 and tipo in ["TR", "TT", "TQ"]):
			w.linha(ly, p - Vector2(r, 0), p + Vector2(r, 0))
		if tipo in ["TQ", "TT", "IQ"]:
			if pad == 1: w.linha(ly, p - Vector2(0, r), p + Vector2(0, r))
			else:
				for j in 12:
					w.triangulo(ly, p, p + Vector2.RIGHT.rotated(TAU * j / 12) * r * 0.23, p + Vector2.RIGHT.rotated(TAU * (j + 1) / 12) * r * 0.23)
		if tipo in ["PD", "ID"]:
			w.linha(ly, p - Vector2(r * 0.8, 0), p - Vector2(r * 0.2, 0))

func _ponto_queda(ly: String, p: Vector2, entrada: Vector2) -> void:
	var centro := p + entrada.normalized() * raio
	var r := raio * 0.23
	for j in 12:
		w.triangulo(ly, centro, centro + Vector2.RIGHT.rotated(TAU * j / 12) * r, centro + Vector2.RIGHT.rotated(TAU * (j + 1) / 12) * r)

func _linha_existente(ly: String, a: Vector2, b: Vector2) -> void:
	var comprimento := a.distance_to(b)
	if comprimento < 0.0001: return
	var dir := a.direction_to(b)
	var modulo := maxf(h * 1.25, comprimento / 2000.0)
	var pos := 0.0
	while pos < comprimento:
		w.linha(ly, a + dir * pos, a + dir * minf(pos + modulo * 0.64, comprimento))
		pos += modulo

func _legenda_planta(proj: Dictionary, res: Dictionary) -> void:
	var canto := _canto_inferior()
	var ly := "LEGENDA_DXF"
	w.layer(ly, 7)
	var th := h * 0.75
	var passo := h * 1.35
	var x := canto.x
	var y := canto.y
	w.texto(ly, Vector2(x, y), h, "LEGENDA")
	y -= passo * 1.4
	var dns := {}
	var tipos := {}
	var nos_rede := {}
	var existentes := false
	for t in proj.get("trechos", []):
		nos_rede[int(t.ni)] = true
		nos_rede[int(t.nf)] = true
		var situacao := str(t.get("situacao", "Rede Projetada")).to_lower()
		if situacao.contains("exist"):
			existentes = true
		else:
			var r: Dictionary = res.get("rows", {}).get(int(t.id), {})
			var dn := int(r.get("d", t.get("d", 0)))
			dns[dn] = true
	for n in proj.get("nodes", []):
		if not nos_rede.has(int(n.id)): continue
		var tipo := str(res.get("nodes", {}).get(int(n.id), {}).get("tipo", n.get("tipo", "PV")))
		tipos[tipo] = true
	var lista_dns := dns.keys()
	lista_dns.sort()
	for dn in lista_dns:
		var camada := _layer("rede")
		if pad == 2: camada = _camada_rede_personalizada(int(dn))
		elif pad == 1: camada = "Rede_Projetada_DN_" + (str(dn) if int(dn) > 0 else "SEM_DN")
		w.linha(camada, Vector2(x, y + th * 0.45), Vector2(x + h * 3, y + th * 0.45))
		w.texto(ly, Vector2(x + h * 4, y), th, "Rede projetada " + ("DN %d" % dn if int(dn) > 0 else "sem diâmetro"))
		y -= passo
	var camada_existente := "REDE_EXISTENTE" if pad == 2 else ("SANC_EXISTENTE" if pad == 0 else "Rede_Existente")
	if existentes: w.layer(camada_existente, 8)
	_linha_existente(camada_existente if existentes else ly, Vector2(x, y + th * 0.45), Vector2(x + h * 3, y + th * 0.45))
	w.texto(ly, Vector2(x + h * 4, y), th, "Rede existente")
	y -= passo * 1.3
	var nomes := {"PV": "Poço de visita", "PI": "Poço de inspeção", "TL": "Terminal de limpeza", "TP": "TIL de passagem", "TR": "TIL radial", "TT": "TIL com tubo de queda", "PD": "PV com degrau", "ID": "PI com degrau", "TQ": "PV com tubo de queda", "IQ": "PI com tubo de queda", "CP": "Caixa de passagem"}
	for tipo in nomes:
		if not tipos.has(tipo): continue
		_simbolo_legenda(ly, Vector2(x + h, y + th * 0.5), tipo)
		w.texto(ly, Vector2(x + h * 4, y), th, str(nomes[tipo]))
		y -= passo * 1.35
	y -= passo * 0.5
	w.texto(ly, Vector2(x, y), th, "TRECHO TÍPICO")
	y -= passo * 2
	var a := Vector2(x, y)
	var b := Vector2(x + h * (40 if pad in [1, 2] else 15), y)
	w.linha(ly, a, b)
	var meio_seta := (a + b) / 2
	w.triangulo(ly, meio_seta + Vector2(h * 0.8, 0), meio_seta + Vector2(-h * 0.8, h * 0.3), meio_seta + Vector2(-h * 0.8, -h * 0.3))
	w.circulo(ly, a, h * 0.7)
	w.circulo(ly, b, h * 0.7)
	var exemplo := {"nome": "1-1", "L": 53.0, "d": 150, "i": 0.0055, "pc_m": 1.5, "pc_j": 1.7, "material": "PVC", "v_f": 0.8, "qj_i": 2.0, "qj_f": 3.0, "yd_f": 0.4}
	var rot := "1-1"
	var dados := "53 - 150 - 0.0055"
	if pad == 1:
		_anotar_trecho_cesg(a, b, Vector2.RIGHT, Vector2(0, 1), 0, exemplo)
		y -= h * 5
	elif pad == 2:
		var posicoes: Dictionary = cfg.custom.get("posicoes", Pos.de_campos(cfg.custom.campos))
		_anotar_posicoes(a, b, Vector2.RIGHT, Vector2(0, 1), 0, exemplo, posicoes)
		y -= h * 7
	else:
		w.texto(ly, Vector2(x + h * 7, y + h * 0.7), th, rot, 0, 1)
		w.texto(ly, Vector2(x + h * 7, y - h * 1.6), th, dados, 0, 1)
		y -= h * 4
	w.circulo(ly, Vector2(x, y - h * 2), h * 0.65)
	w.linha(ly, Vector2(x + h * 0.5, y - h * 1.6), Vector2(x + h * 2, y))
	w.linha(ly, Vector2(x + h * 2, y), Vector2(x + h * 7, y))
	if pad == 2:
		var pos_nos: Dictionary = cfg.custom.get("posicoes_nos", Pos.nos_de_campos(cfg.custom.nos))
		var valores := {"ct": "100,000", "cf": "98,500", "prof": "1,50", "nome": "PV 1"}
		for i in range(9, 13):
			var k := str(pos_nos.get(str(i), ""))
			if not valores.has(k): continue
			var p := Vector2(x + h * 4.5, y + h * (0.25 if i == 9 else -1.1))
			if i >= 11: p = Vector2(x + h * (9 + 4 * (i - 11)), y - h * 0.4)
			w.texto(ly, p, th, str(valores[k]), 0, 1)
	else:
		w.texto(ly, Vector2(x + h * 4.5, y + h * 0.25), th, "100,00" if pad == 1 else "100,000", 0, 1)
		w.texto(ly, Vector2(x + h * 4.5, y - h * 1.1), th, "98,50" if pad == 1 else "98,500", 0, 1)
		w.texto(ly, Vector2(x + h * 8, y - h * 0.4), th, "1,50  PV-1" if pad == 1 else "1,50  PV 1")
	y -= passo * 2.5
	w.texto(ly, Vector2(x, y), th, "Cotas do terreno e do coletor (m)" if pad == 2 else "Cota do terreno acima da linha; cota do coletor abaixo (m)")
	y -= passo
	w.texto(ly, Vector2(x, y), th, "Profundidade (m) e identificação do órgão acessório")
	y -= passo
	w.texto(ly, Vector2(x, y), th, "Seta: sentido do fluxo")
	if pad != 2:
		y -= passo
		w.texto(ly, Vector2(x, y), th, "Trecho, comprimento (m), diâmetro (mm), declividade (m/m)")
	else:
		var usados := {}
		var posicoes: Dictionary = cfg.custom.get("posicoes", Pos.de_campos(cfg.custom.campos))
		for lista in posicoes.values():
			for k in lista: usados[k] = true
		for k in Pos.CAMPOS:
			if not usados.has(k): continue
			y -= passo
			var unidade := str(Pos.UNIDADES.get(k, ""))
			w.texto(ly, Vector2(x, y), th, str(Pos.CAMPOS[k]) + (" (" + unidade + ")" if not unidade.is_empty() else ""))
		for i in range(1, 9):
			var nomes_pos := []
			for k in posicoes.get(str(i), []):
				var unidade := str(Pos.UNIDADES.get(k, ""))
				nomes_pos.append(str(Pos.CAMPOS[k]) + (" (" + unidade + ")" if not unidade.is_empty() else ""))
			if nomes_pos.is_empty(): continue
			y -= passo
			w.texto(ly, Vector2(x, y), th, "Posição %d: %s" % [i, ", ".join(nomes_pos)])

func _conflito(c: Rect2) -> bool:
	for o in ocupados:
		if c.intersects(o): return true
	for l in linhas:
		if c.has_point(l[0]) or c.has_point(l[1]): return true
		var a: Vector2 = l[0]
		var b: Vector2 = l[1]
		var p := c.position
		var q := c.end
		for par in [[p, Vector2(q.x, p.y)], [Vector2(q.x, p.y), q], [q, Vector2(p.x, q.y)], [Vector2(p.x, q.y), p]]:
			if Geometry2D.segment_intersects_segment(a, b, par[0], par[1]) != null: return true
	return false

func _chamada(p: Vector2, textos: Array, k: String, divisao := -1, chaves: Array = []) -> void:
	if textos.is_empty(): return
	var largura := h * 2
	for s in textos: largura = maxf(largura, _largura(str(s)))
	var altura := h * 1.5 * textos.size() if divisao < 0 else h * (1.2 * textos.size() + 0.4)
	var direcoes := [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]
	var melhor := Rect2()
	var score := INF
	var destino := Vector2.ZERO
	for passo in range(1, 13):
		for dir in direcoes:
			var ponta: Vector2 = p + dir * (raio + h * (1.5 + passo * 1.4))
			var caixa := Rect2(Vector2(ponta.x if dir.x > 0 else ponta.x - largura, ponta.y if dir.y > 0 else ponta.y - altura), Vector2(largura, altura))
			var custo := float(passo) * 2
			if _conflito(caixa.grow(h * 0.3)): custo += 1000
			for l in linhas:
				if Geometry2D.segment_intersects_segment(p, ponta, l[0], l[1]) != null and l[0].distance_to(p) > raio * 1.1 and l[1].distance_to(p) > raio * 1.1:
					custo += 30
			if custo < score:
				score = custo
				melhor = caixa
				destino = ponta
		if score < 1000: break
	var linha_div := 0.0
	if divisao >= 0:
		linha_div = melhor.end.y - h * (1.1 + float(divisao - 1) * 1.2)
		destino = Vector2(melhor.position.x if p.x < melhor.get_center().x else melhor.end.x, linha_div)
	var inicio := p + p.direction_to(destino) * raio
	w.linha(_layer(k), inicio, destino)
	if divisao >= 0:
		var esquerda := Vector2(melhor.position.x, linha_div)
		var direita := Vector2(melhor.end.x, linha_div)
		w.linha(_layer(k), esquerda, direita)
		linhas.append([esquerda, direita])
	linhas.append([inicio, destino])
	ocupados.append(melhor)
	chamadas.append([inicio, destino])
	for j in textos.size():
		var y := melhor.end.y - h * (1.25 + j * 1.5)
		if divisao >= 0: y = melhor.end.y - h * (1.0 + j * 1.2)
		var pos := Vector2(melhor.get_center().x, y)
		var camada: String = chaves[j] if j < chaves.size() else k
		_texto(camada, pos, str(textos[j]))

func _camada_orgao(tipo: String, tubo_queda: bool) -> String:
	var chave := tipo.to_lower()
	if tipo == "PD": chave = "pv"
	if tipo in ["ID", "IQ"]: chave = "pi"
	if tipo == "TQ" or (tipo == "PV" and tubo_queda): chave = "pv_tq"
	if layers.has(chave): return _layer(chave)

	var nome := Dxf.nome_layer(tipo)
	if nome.is_empty(): nome = "OUTRO_ORGAO"
	w.layer(nome, 7)
	return nome


func _posicionar_chamada(p: Vector2, cw: float, largura: float, afastamento := 1.2, altura_pedida := 0.0) -> Dictionary:
	var altura := maxf(h * 3.0, altura_pedida)
	var caixa := Rect2()
	var shelf := Vector2.ZERO
	var lado := 1.0
	var melhor := INF


	for passo in range(1, 13):
		var d: float = raio + h * (afastamento + passo * 1.3)
		for dir in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var y: float = p.y + dir.y * d
			var x: float = p.x + d if dir.x > 0 else p.x - d - largura
			var candidata := Rect2(Vector2(x, y - altura / 2), Vector2(largura, altura))
			var ponta := Vector2(x if dir.x > 0 else x + largura, y)
			var custo := float(passo) * 3.0
			var regiao := candidata.expand(p).grow(h * 0.25)
			for item in textos_ocupados:
				if regiao.intersects(item[0]):
					custo += float(item[1]) * 10.0
			if _conflito(candidata.grow(h * 0.2)): custo += 10000.0
			for l in linhas:
				if l[0].distance_to(p) <= raio * 1.1 or l[1].distance_to(p) <= raio * 1.1: continue
				if Geometry2D.segment_intersects_segment(p, ponta, l[0], l[1]) != null:
					custo += 100.0
			if custo < melhor:
				melhor = custo
				caixa = candidata
				lado = dir.x


				shelf = Vector2(x if dir.x > 0 else x + largura - cw, y)
		if melhor <= float(passo + 1) * 3.0: break
	return {"caixa": caixa, "shelf": shelf, "lado": lado}

func _chamada_personalizada(p: Vector2, campos_no: Dictionary, tipo: String, n: Dictionary, conex: Array) -> void:
	var valores := {"ct": "", "cf": "", "prof": "", "nome": ""}
	if n.get("ct_ok", true):
		valores.ct = _br(float(n.ct), 3)
	if not conex.is_empty():
		var menor := INF
		for c in conex: menor = minf(menor, float(c[1]))
		valores.cf = _br(menor, 3)
		if not valores.ct.is_empty():
			valores.prof = _br(float(n.ct) - menor, 2)
	valores.nome = tipo + " " + str(n.nome)
	var posicoes: Dictionary = cfg.custom.get("posicoes_nos", Pos.nos_de_campos(campos_no))
	posicoes = Pos.normalizar_nos(posicoes)
	var campos := {}
	var chaves := {"ct": "ct", "cf": "cc", "prof": "cotas", "nome": "num_no"}
	for i in range(9, 13):
		var k: String = posicoes[str(i)]
		if not k.is_empty() and not str(valores[k]).is_empty():
			campos[i] = [str(valores[k]), chaves[k]]
	if campos.is_empty(): return


	var largura_campo := func (s: String) -> float: return maxf(h, s.length() * h * 0.9)
	var cw := h * 0.8
	for i in [9, 10]:
		if campos.has(i): cw = maxf(cw, largura_campo.call(str(campos[i][0])) + h * 0.8)
	var esp := h * 1.0
	var largura := cw
	for i in [11, 12]:
		if campos.has(i): largura += esp + largura_campo.call(str(campos[i][0]))
	var pos := _posicionar_chamada(p, cw, largura)
	var caixa: Rect2 = pos.caixa
	var shelf: Vector2 = pos.shelf
	var lado: float = pos.lado

	var esquerda_cota := shelf
	var direita_cota := shelf + Vector2(cw, 0)
	var encontro := esquerda_cota if lado > 0 else direita_cota
	var inicio := p + p.direction_to(encontro) * raio
	w.linha(_layer("cotas"), inicio, encontro)
	linhas.append([inicio, encontro])
	w.linha(_layer("cotas"), esquerda_cota, direita_cota)
	linhas.append([esquerda_cota, direita_cota])
	ocupados.append(caixa)
	chamadas.append([inicio, encontro])
	var centro_x := shelf.x + cw / 2
	if campos.has(9):
		_texto(str(campos[9][1]), Vector2(centro_x, shelf.y + h * 0.3), str(campos[9][0]))
	if campos.has(10):
		_texto(str(campos[10][1]), Vector2(centro_x, shelf.y - h * 1.3), str(campos[10][0]))

	var cursor := direita_cota.x if lado > 0 else esquerda_cota.x
	for i in [11, 12]:
		if not campos.has(i): continue
		var largura_texto: float = largura_campo.call(str(campos[i][0]))
		cursor += lado * esp
		_texto(str(campos[i][1]), Vector2(cursor + lado * largura_texto / 2, shelf.y - h * 0.45), str(campos[i][0]))
		cursor += lado * largura_texto


func _cotas_cesg(conex: Array) -> Array:
	var entradas := []
	var saidas := []
	for c in conex:
		if c.size() > 2 and str(c[2]) == "M": saidas.append(float(c[1]))
		else: entradas.append(float(c[1]))
	entradas.sort()
	entradas.reverse()
	saidas.sort()
	saidas.reverse()
	var ordenadas: Array = entradas + saidas
	var unicas := []
	var vistas := {}

	for i in range(ordenadas.size() - 1, -1, -1):
		var chave := _br(float(ordenadas[i]), 2)
		if vistas.has(chave): continue
		vistas[chave] = true
		unicas.append(ordenadas[i])
	unicas.reverse()
	return unicas

func _chamada_cesg(p: Vector2, tipo: String, n: Dictionary, conex: Array) -> void:
	var cotas := _cotas_cesg(conex)
	var terreno := _br(float(n.ct), 2) if n.get("ct_ok", true) and n.has("ct") else ""
	var textos := []
	if not terreno.is_empty(): textos.append(["ct", terreno])
	for cota in cotas: textos.append(["cotas", _br(float(cota), 2)])
	if textos.is_empty(): return
	var profundidade := _br(float(n.ct) - float(cotas[-1]), 2) if not terreno.is_empty() and not cotas.is_empty() else ""
	var nome := tipo + "-" + str(n.get("nome", ""))
	var cw := h
	for par in textos: cw = maxf(cw, str(par[1]).length() * h * 0.9 + h * 0.8)
	var laterais := [profundidade, nome]
	var largura := cw
	for s in laterais:
		if not str(s).is_empty(): largura += h + str(s).length() * h * 0.9
	var altura := h * (2.8 + maxi(0, textos.size() - 1) * 1.35)
	var pos := _posicionar_chamada(p, cw, largura, 1.2, altura)
	var lado: float = pos.lado
	var shelf: Vector2 = pos.shelf + Vector2(0, h * 0.65 * maxi(0, textos.size() - 2))
	var fim := shelf + Vector2(cw, 0)
	var encontro := shelf if lado > 0 else fim
	var inicio := p + p.direction_to(encontro) * raio
	w.linha(_layer("cotas"), inicio, encontro)
	w.linha(_layer("cotas"), shelf, fim)
	linhas.append([inicio, encontro])
	linhas.append([shelf, fim])
	chamadas.append([inicio, encontro])
	ocupados.append(pos.caixa)
	for j in textos.size():
		var y := shelf.y + h * 0.3 if j == 0 and not terreno.is_empty() else shelf.y - h * 1.3 - h * 1.35 * (j - (1 if not terreno.is_empty() else 0))
		_texto(str(textos[j][0]), Vector2(shelf.x + cw / 2, y), str(textos[j][1]))
	var cursor := fim.x if lado > 0 else shelf.x
	for j in laterais.size():
		var s := str(laterais[j])
		if s.is_empty(): continue
		var largura_s := maxf(h, s.length() * h * 0.9)
		cursor += lado * h
		_texto("cotas" if j == 0 else "num_no", Vector2(cursor + lado * largura_s / 2, shelf.y - h * 0.45), s)
		cursor += lado * largura_s

func _numero_sancad(p: Vector2, numero: String) -> void:
	if numero.is_empty(): return
	var largura := _largura(numero)
	var melhor := INF
	var destino := p

	for passo in range(1, 5):
		for dir in [Vector2(0, 1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1)]:
			var centro := p + Vector2(dir.x * (raio + largura / 2 + h * 0.2 * passo), dir.y * (raio + h * (0.2 + 0.35 * passo)))
			var base := centro - Vector2(0, h if dir.y < 0 else 0)
			var caixa := _caixa(base, numero)
			var custo := float(passo) * 2.0 + absf(dir.x) * 0.2 + (1.0 if dir.y < 0 else 0.0)
			if _conflito(caixa): custo += 1000.0
			for item in textos_ocupados:
				if caixa.intersects(item[0]): custo += float(item[1]) * 10.0
			if custo < melhor:
				melhor = custo
				destino = base
		if melhor < 1000: break
	_texto("num_no", destino, numero)
	ocupados.append(_caixa(destino, numero))

func _chamada_sancad(p: Vector2, n: Dictionary, conex: Array) -> void:
	_numero_sancad(p, str(n.get("nome", "")))
	var terreno := _sanc_num(float(n.ct), 3) if n.get("ct_ok", true) and n.has("ct") else ""
	var coletor := ""
	var profundidade := ""
	if not conex.is_empty():
		var menor := INF
		for c in conex: menor = minf(menor, float(c[1]))
		coletor = _sanc_num(menor, 3)
		if not terreno.is_empty(): profundidade = _sanc_num(float(n.ct) - menor, 3)
	if terreno.is_empty() and coletor.is_empty(): return
	var cw := h * 0.8
	for valor in [terreno, coletor]:
		if not valor.is_empty(): cw = maxf(cw, _largura(valor) + h * 0.25)
	var esp := h * 0.45
	var largura := cw + (esp + _largura(profundidade) if not profundidade.is_empty() else 0.0)
	var pos := _posicionar_chamada(p, cw, largura, 2.0)
	var shelf: Vector2 = pos.shelf
	var lado: float = pos.lado
	var caixa: Rect2 = pos.caixa
	var fim := shelf + Vector2(cw, 0)
	var encontro := shelf if lado > 0 else fim
	var inicio := p + p.direction_to(encontro) * raio
	w.linha(_layer("chamadas"), inicio, encontro)
	w.linha(_layer("chamadas"), shelf, fim)
	linhas.append([inicio, encontro])
	linhas.append([shelf, fim])
	ocupados.append(caixa)
	chamadas.append([inicio, encontro])
	var centro_x := shelf.x + cw / 2
	if not terreno.is_empty():
		_texto("ct", Vector2(centro_x, shelf.y + h * 0.12), terreno)
	if not coletor.is_empty():
		_texto("cotas", Vector2(centro_x, shelf.y - h * 1.12), coletor)
	if not profundidade.is_empty():
		var x := fim.x + esp + _largura(profundidade) / 2 if lado > 0 else shelf.x - esp - _largura(profundidade) / 2
		_texto("cotas", Vector2(x, shelf.y - h * 0.45), profundidade)

func _direcao_no(id: int, entrada := true) -> Vector2:
	var dados: Dictionary = direcoes_nos.get(id, {})
	var d: Vector2 = dados.get("entrada" if entrada else "saida", Vector2.RIGHT)
	if d.is_zero_approx(): return Vector2.RIGHT
	return d.normalized()

func _degrau_solido(centro: Vector2, u: Vector2, v: Vector2) -> void:
	var ly := "DEGRAU_SOLIDO"
	w.layer(ly, 7)
	var a := centro - u - v
	var b := centro + u - v
	var c := centro + u + v
	var d := centro - u + v
	w.triangulo(ly, a, b, c)
	w.triangulo(ly, a, c, d)

func _simbolo_personalizado(id: int, p: Vector2, tipo: String, dados: Dictionary, camada_override := "") -> void:
	var ly := camada_override if not camada_override.is_empty() else _camada_orgao(tipo, bool(dados.get("tq", false)))
	var entrada := _direcao_no(id)
	var normal := Vector2(-entrada.y, entrada.x)
	if tipo == "TL":
		var saida := _direcao_no(id, false)
		var eixo := Vector2(-saida.y, saida.x)
		w.circulo(ly, p - saida * raio * 0.3, raio * 0.7)
		var barra := p + saida * raio * 0.85
		w.linha(ly, barra - eixo * raio, barra + eixo * raio)
		return
	w.circulo(ly, p, raio)
	if tipo == "TP":
		var x := Vector2(1, 1).normalized() * raio * 0.82
		var y := Vector2(1, -1).normalized() * raio * 0.82
		w.linha(ly, p - x, p + x)
		w.linha(ly, p - y, p + y)
	elif bool(dados.get("tq", false)) or tipo in ["TQ", "TT", "IQ"]:

		var arco := PackedVector2Array()
		var limite := acos(0.7)
		for j in 17:
			var t := -limite + 2.0 * limite * float(j) / 16.0
			arco.append(p + entrada * raio * (1.4 - cos(t)) + normal * raio * sin(t))
		w.poli(ly, arco)
	elif tipo in ["PV", "TR", "PI", "PD", "ID"] and (bool(dados.get("degrau", false)) or tipo in ["PD", "ID"]):

		var centro := p + entrada * raio * 0.85
		var u := entrada * raio * 0.37
		var v := normal * raio * 0.19
		_degrau_solido(centro, u, v)

func _no(id: int, n: Dictionary, p: Vector2, conex: Array) -> void:
	var tipo := str(n.get("tipo", "PV"))
	var dados: Dictionary = n.get("_res", {})
	tipo = str(dados.get("tipo", tipo))
	if pad == 2:
		_simbolo_personalizado(id, p, tipo, dados)
	elif pad == 0:
		var tq := bool(dados.get("tq", false)) or tipo in ["TQ", "TT"]
		if tq:
			w.inserir(_layer("nos"), "SANC_PV", p, raio)
			_ponto_queda(_layer("chamadas"), p, _direcao_no(id))
		elif tipo == "PV":
			w.inserir(_layer("nos"), "SANC_PV", p, raio)
		else:
			_simbolo_personalizado(id, p, tipo, dados, _layer("nos"))
	elif pad == 1:
		var chave := "TL" if tipo == "TL" else ("PV_TQ" if tipo == "TQ" or bool(dados.get("tq", false)) else tipo)
		w.layer(chave, 7)
		_simbolo_personalizado(id, p, tipo, dados, chave)
	else:
		var ly := _layer("tl") if tipo == "TL" else _layer("nos")
		if pad == 2:
			ly = _camada_orgao(tipo, bool(dados.get("tq", false)))
		w.circulo(ly, p, raio * 0.5 if tipo == "TL" else raio)
		if tipo in ["TP", "TR", "TT", "TQ"]:
			w.linha(ly, p - Vector2(raio, 0), p + Vector2(raio, 0))
	if pad == 1 and bool(dados.get("tq", false)):
		var camada_tq := _camada_orgao(tipo, true) if pad == 2 else _layer("nos")
		w.linha(camada_tq, p - Vector2(0, raio), p + Vector2(0, raio))
	ocupados.append(Rect2(p - Vector2.ONE * raio, Vector2.ONE * raio * 2).grow(h * 0.3))
	var campos_no: Dictionary = cfg.custom.nos if pad == 2 else {"nome": true, "ct": true, "cf": true, "prof": false}
	var textos := []
	if campos_no.get("nome", false):
		textos.append(tipo + " " + str(n.nome))
	if campos_no.get("ct", false) and n.get("ct_ok", true):
		textos.append("CT " + _br(float(n.ct)))
	if campos_no.get("cf", false):
		for c in conex:
			textos.append("CF " + str(c[0]) + " " + _br(float(c[1])))
	if campos_no.get("prof", false) and not conex.is_empty():
		var menor := INF
		for c in conex: menor = minf(menor, float(c[1]))
		textos.append("Prof " + _br(float(n.ct) - menor))
	if pad == 2:
		_chamada_personalizada(p, campos_no, tipo, n, conex)
	elif pad == 0:
		_chamada_sancad(p, n, conex)
	elif pad == 1:
		_chamada_cesg(p, tipo, n, conex)
	else:
		_chamada(p, textos, "cotas")

func _chamada_camadas(p: Vector2, textos: Array) -> void:
	if textos.is_empty(): return
	var inicio := w.corpo.size()
	_chamada(p, textos, "cotas")
	var pos := inicio
	var idx := 0
	while pos < w.corpo.size() - 1:
		if w.corpo[pos] == "0" and w.corpo[pos + 1] == "TEXT" and idx < textos.size():
			var s := str(textos[idx])
			var chave := "ct" if s.begins_with("CT ") else ("num_no" if idx == 0 and not s.begins_with("CF ") else "cotas")
			w.corpo[pos + 3] = _layer(chave)
			idx += 1
		pos += 1

func _nomes_sancad(proj: Dictionary) -> Dictionary:


	var provis := {}
	for t in proj.trechos:
		var nome := str(t.get("nome", ""))
		if nome.begins_with("T") and nome.substr(1).is_valid_int():
			provis[int(t.id)] = true
	if provis.is_empty(): return {}
	var copia := proj.duplicate(true)
	Net.renumerar(copia, true)
	var nomes := {}
	for t in copia.trechos:
		if provis.has(int(t.id)): nomes[int(t.id)] = str(t.nome)
	return nomes

func gerar(proj: Dictionary, res: Dictionary, topo, config: Dictionary, identificador := "") -> String:
	cfg = config
	pad = clampi(int(cfg.get("padrao", 0)), 0, 2)
	var esc := maxf(1, float(cfg.get("escala", 1000)))
	if pad == 2:
		h = maxf(0.1, float(cfg.custom.altura)) * esc / 1000
		seta = maxf(0.1, float(cfg.custom.seta)) * esc / 1000
		dec = clampi(int(cfg.custom.decimais), 0, 8)
	else:
		h = 2.5 * esc / 1000
		seta = (5.0 if pad == 0 else 4.0) * esc / 1000
		dec = 3
	raio = h * 0.7
	w = Escritor.new()
	w.layer("0", 7)
	layers.clear()
	cores.clear()
	ocupados.clear()
	textos_ocupados.clear()
	linhas.clear()
	chamadas.clear()
	direcoes_nos.clear()
	_estilos()
	if pad == 2:
		for k in cfg.custom.layers:
			var mm := float(cfg.custom.get("espessuras", {}).get(k, 0))
			if k == "rede" and mm <= 0:
				mm = float(cfg.custom.get("espessura", 0))
			if mm > 0:
				w.larguras[_layer(k)] = mm * esc / 1000
	var nodes := Net.node_map(proj)
	var nomes_sancad := _nomes_sancad(proj) if pad == 0 else {}
	var origem: Dictionary = {}
	if not proj.nodes.is_empty():
		origem = proj.nodes[0]
	elif not proj.area.is_empty():
		origem = {"e": proj.area.get("e0", 0), "n": proj.area.get("n0", 0)}
	ox = float(origem.get("e", 0))
	oy = float(origem.get("n", 0))
	w.e = ox
	w.n = oy
	var cam: Dictionary = cfg.camadas
	if not res.is_empty() and identificador != "":
		w.comentario("OpenEsg - " + identificador)
	if res.is_empty():
		w.comentario("PLANTA DO TRACADO - SEM RESULTADOS HIDRAULICOS")
	var ativos := {}
	var conexoes := {}
	if cam.get("rede", false):
		for t in proj.trechos:
			if not nodes.has(int(t.ni)) or not nodes.has(int(t.nf)): continue
			var na: Dictionary = nodes[int(t.ni)]
			var nb: Dictionary = nodes[int(t.nf)]
			var a := _local(na.e, na.n)
			var b := _local(nb.e, nb.n)
			if a.distance_to(b) < 0.001: continue
			var r: Dictionary = {"nome": t.nome, "L": Net.comprimento(nodes, t), "material": t.get("material", "")}
			if res.get("rows", {}).has(int(t.id)):
				r.merge(res.rows[int(t.id)], true)
			var ly := _layer("rede")
			if pad == 2:
				var dn := int(r.get("d", t.get("d", 0)))
				ly = _camada_rede_personalizada(dn)
				w.layer(ly, int(cores.get("rede", 5)))
				if w.larguras.has(_layer("rede")): w.larguras[ly] = w.larguras[_layer("rede")]
			if pad == 1:
				var situacao := str(t.get("situacao", "Rede Projetada"))
				var dn := int(r.get("d", t.get("d", 0)))
				ly = "Rede_Projetada_DN_" + (str(dn) if dn > 0 else "SEM_DN") if situacao.to_lower().contains("projet") else ("Rede_Existente" if situacao.to_lower().contains("exist") else Dxf.nome_layer(situacao))
				if ly == "": ly = "Rede_Projetada"
				w.layer(ly, _cor_diametro_cesg(dn))
			var existente := str(t.get("situacao", "Rede Projetada")).to_lower().contains("exist")
			var dir := a.direction_to(b)
			var ini := int(t.ni)
			var fim := int(t.nf)
			if not direcoes_nos.has(ini): direcoes_nos[ini] = {}
			if not direcoes_nos.has(fim): direcoes_nos[fim] = {}
			direcoes_nos[ini]["saida"] = dir
			var cota := float(r.get("cc_j", -INF))
			if not direcoes_nos[fim].has("entrada") or cota > float(direcoes_nos[fim].get("cota", -INF)):
				direcoes_nos[fim]["entrada"] = -dir
				direcoes_nos[fim]["cota"] = cota
			if pad == 2:

				var ta := str(res.get("nodes", {}).get(ini, {}).get("tipo", na.get("tipo", "PV")))
				var tb := str(res.get("nodes", {}).get(fim, {}).get("tipo", nb.get("tipo", "PV")))
				var da := raio * 0.85 if ta == "TL" else raio
				var db := raio * 0.85 if tb == "TL" else raio
				var corte := minf(1.0, a.distance_to(b) * 0.45 / maxf(da, db))
				if existente:
					ly = "REDE_EXISTENTE"
					w.layer(ly, 8)
					_linha_existente(ly, a + dir * da * corte, b - dir * db * corte)
				else: w.linha(ly, a + dir * da * corte, b - dir * db * corte)
			else:
				if existente:
					ly = "SANC_EXISTENTE" if pad == 0 else "Rede_Existente"
					w.layer(ly, 8)
					_linha_existente(ly, a, b)
				else: w.linha(ly, a, b)
			linhas.append([a, b])
			ativos[t.ni] = [na, a]
			ativos[t.nf] = [nb, b]
			if r.has("cc_m"):
				if not conexoes.has(t.ni): conexoes[t.ni] = []
				if not conexoes.has(t.nf): conexoes[t.nf] = []
				conexoes[t.ni].append([str(t.nome) + " M", r.cc_m, "M"])
				conexoes[t.nf].append([str(t.nome) + " J", r.cc_j, "J"])
		if pad in [0, 2]:
			for t in proj.trechos:
				if not ativos.has(t.ni) or not ativos.has(t.nf): continue
				var r: Dictionary = {"nome": t.nome, "L": Net.comprimento(nodes, t), "material": t.get("material", "")}
				if res.get("rows", {}).has(int(t.id)): r.merge(res.rows[int(t.id)], true)
				if nomes_sancad.has(int(t.id)): r.nome = nomes_sancad[int(t.id)]
				_anotar_trecho(ativos[t.ni][1], ativos[t.nf][1], r)
		for id in ativos:
			var p: Vector2 = ativos[id][1]
			var n: Dictionary = ativos[id][0].duplicate()
			n["_res"] = res.get("nodes", {}).get(int(id), {})
			_no(id, n, p, conexoes.get(id, []))
		if pad == 1:
			for t in proj.trechos:
				if not ativos.has(t.ni) or not ativos.has(t.nf): continue
				var r: Dictionary = {"nome": t.nome, "L": Net.comprimento(nodes, t), "material": t.get("material", "")}
				if res.get("rows", {}).has(int(t.id)): r.merge(res.rows[int(t.id)], true)
				_anotar_trecho(ativos[t.ni][1], ativos[t.nf][1], r)
	_base(cam, proj, topo, esc)
	if cam.get("rede", false) and not ativos.is_empty():
		_legenda_planta(proj, res)

	var usadas := {"0": true}
	for i in range(0, w.corpo.size() - 1, 2):
		if w.corpo[i] == "8": usadas[w.corpo[i + 1]] = true
	for ly in w.layers.keys():
		if not usadas.has(ly): w.layers.erase(ly)
	return w.gerar()

func _base(cam: Dictionary, proj: Dictionary, topo, esc: float) -> void:
	for par in [["ruas", "Ruas", 8], ["topo", "Curvas_Nivel", 30], ["malha", "Malha", 9], ["margem", "Margem", 6], ["pontos", "Pontos_Cotados", 4], ["interferencias", "Interferencias", 140]]:
		if not cam.get(par[0], false): continue
		var ly: String = _layer(par[0]) if pad == 2 else str(par[1])
		if pad != 2: w.layer(ly, par[2])
		match par[0]:
			"ruas":
				for linha in topo.ruas:
					_poli_global(ly, linha)
			"topo":
				for cv in topo.curvas:
					_poli_global(ly, cv.pts, float(cv.z))
			"pontos":
				for pt in topo.pontos:
					w.ponto(ly, Vector3(float(pt.x) - ox, float(pt.y) - oy, pt.z))
					_texto_global(ly, float(pt.x) + h, float(pt.y) + h, _br(pt.z))
			"interferencias":
				for f in proj.get("interferencias", {}).get("feicoes", []):
					for linha in Geo.linhas(f):
						if linha.size() == 1:
							w.ponto(ly, Vector3(float(linha[0].x) - ox, float(linha[0].y) - oy, 0))
						else: _poli_global(ly, linha)
			"margem", "malha":
				var a: Dictionary = proj.get("area", {})
				if a.is_empty(): continue
				var e := float(a.e0) - ox
				var n := float(a.n0) - oy
				var le := float(a.le)
				var ln := float(a.ln)
				if par[0] == "margem":
					w.poli(ly, PackedVector2Array([Vector2(e, n), Vector2(e + le, n), Vector2(e + le, n + ln), Vector2(e, n + ln)]), 0, true)
				else:
					var g := float(a.get("grid", 0))
					if g <= 0 or (le + ln) / g > 20000: continue
					var x := ceilf((e + ox) / g) * g - ox
					while x <= e + le:
						w.linha(ly, Vector2(x, n), Vector2(x, n + ln))
						x += g
					var y := ceilf((n + oy) / g) * g - oy
					while y <= n + ln:
						w.linha(ly, Vector2(e, y), Vector2(e + le, y))
						y += g

func _poli_global(ly: String, pts, z := 0.0) -> void:
	var locais := PackedVector2Array()
	for p in pts:
		locais.append(_local(float(p.x), float(p.y)))
	w.poli(ly, locais, z)

func _texto_global(ly: String, e: float, n: float, s: String) -> void:
	w.texto(ly, _local(e, n), h * 0.8, s)
