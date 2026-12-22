extends RefCounted

const Calc = preload("res://calc.gd")
const Net = preload("res://net.gd")
const PROXIMIDADE := 0.1


static func verificar(proj: Dictionary) -> Array:
	var itens := []
	for erro in Calc.validar_rede(proj):
		itens.append({"texto": erro, "erro": true})
	var nos := Net.node_map(proj)
	var nomes := {}
	var pontos: Array = nos.values()
	pontos.sort_custom(func (a, b): return float(a.e) < float(b.e))
	for i in pontos.size():
		var a: Dictionary = pontos[i]
		var chave := str(a.nome).strip_edges().to_lower()
		if chave != "" and nomes.has(chave):
			itens.append({"texto": "Nome de nó repetido: %s." % a.nome, "no": a})
		nomes[chave] = true
		if not a.get("ct_ok", true):
			itens.append({"texto": "Nó %s sem cota confirmada." % a.nome, "no": a})
		for j in range(i + 1, pontos.size()):
			var b: Dictionary = pontos[j]
			var dx := float(b.e) - float(a.e)
			if dx > PROXIMIDADE:
				break

			var dist := Vector2(dx, float(b.n) - float(a.n)).length()
			if dist <= PROXIMIDADE + 1e-7:
				itens.append({"texto": "Nós %s e %s a %.3f m. Confira a conexão." % [a.nome, b.nome, dist], "no": a})
	nomes.clear()
	var segmentos := []
	var completos := true
	for t in proj.trechos:
		var chave := str(t.nome).strip_edges().to_lower()
		if chave != "" and nomes.has(chave):
			itens.append({"texto": "Nome de trecho repetido: %s." % t.nome, "ids": [nomes[chave], t.id]})
		nomes[chave] = t.id
		if not nos.has(int(t.ni)) or not nos.has(int(t.nf)):
			completos = false
			continue
		var a: Dictionary = nos[int(t.ni)]
		var b: Dictionary = nos[int(t.nf)]
		var delta := Vector2(float(b.e) - float(a.e), float(b.n) - float(a.n))
		if delta.length() <= PROXIMIDADE + 1e-7:
			itens.append({"texto": "Trecho %s com extensão em planta de %.3f m." % [t.nome, delta.length()], "ids": [t.id]})
		segmentos.append({"t": t, "a": a, "delta": delta, "xmin": minf(a.e, b.e), "xmax": maxf(a.e, b.e),
			"ymin": minf(a.n, b.n), "ymax": maxf(a.n, b.n)})
	segmentos.sort_custom(func (a, b): return a.xmin < b.xmin)
	for i in segmentos.size():
		var s: Dictionary = segmentos[i]
		for j in range(i + 1, segmentos.size()):
			var r: Dictionary = segmentos[j]
			if r.xmin > s.xmax:
				break
			if r.ymin > s.ymax or r.ymax < s.ymin:
				continue
			var t: Dictionary = s.t
			var u: Dictionary = r.t
			var extremos := [u.ni, u.nf]
			if t.ni in extremos and t.nf in extremos and t.ni != t.nf:
				itens.append({"texto": "Trechos %s e %s com os mesmos nós." % [t.nome, u.nome], "ids": [t.id, u.id]})
			elif t.ni not in extremos and t.nf not in extremos:
				var p := Vector2(float(r.a.e) - float(s.a.e), float(r.a.n) - float(s.a.n))
				if Geometry2D.segment_intersects_segment(Vector2.ZERO, s.delta, p, p + r.delta) != null:
					itens.append({"texto": "Cruzamento em planta sem nó comum: %s e %s. Confira as cotas." % [t.nome, u.nome], "ids": [t.id, u.id]})
	if completos:
		for aviso in Calc.alertas_rede(proj):
			var ids := []
			for nome in aviso.trechos:
				ids.append(nomes[str(nome).strip_edges().to_lower()])
			itens.append({"texto": aviso.texto, "ids": ids})
	return itens
