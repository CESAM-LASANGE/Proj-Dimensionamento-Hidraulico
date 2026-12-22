extends RefCounted



static func _numero(valor) -> bool:
	return (valor is float or valor is int) and is_finite(float(valor))


static func _xy(p) -> bool:
	return p is Array and p.size() >= 2 and _numero(p[0]) and _numero(p[1])


static func _atributo(props: Dictionary):
	for chave in props:
		if str(chave).strip_edges().to_lower() in ["cota", "cota_m", "z", "elevacao", "elevação"]:
			var valor := str(props[chave]).strip_edges().replace(",", ".")
			if valor.is_valid_float() and is_finite(valor.to_float()):
				return valor.to_float()
	return null


static func _cruzar(a: Dictionary, dx: float, dy: float, c: Array, d: Array) -> Dictionary:
	var x := float(c[0]) - float(a.e)
	var y := float(c[1]) - float(a.n)
	var t: float
	var u := 0.0
	if d.is_empty():
		t = (x * dx + y * dy) / (dx * dx + dy * dy)
		if absf(x * dy - y * dx) > 0.01 * sqrt(dx * dx + dy * dy):
			return {}
	else:
		var ex := float(d[0]) - float(c[0])
		var ey := float(d[1]) - float(c[1])
		var det := dx * ey - dy * ex
		if absf(det) < 1e-12:
			return {}
		t = (x * ey - y * ex) / det
		u = (x * dy - y * dx) / det
	if t < -1e-9 or t > 1.0 + 1e-9 or u < -1e-9 or u > 1.0 + 1e-9:
		return {}
	var z = null
	var zc := c.size() > 2 and _numero(c[2])
	var zd := d.size() > 2 and _numero(d[2])
	if zc and zd:
		z = lerpf(c[2], d[2], clampf(u, 0, 1))
	elif zc and u <= 1e-9:
		z = c[2]
	elif zd and u >= 1.0 - 1e-9:
		z = d[2]
	return {"fracao": clampf(t, 0, 1), "z": z}


static func anexar(rows: Array, nodes: Dictionary, feicoes: Array) -> void:
	var inicio := 0.0
	var vistos := {}
	for r in rows:
		r.cruzamentos = []
		var a: Dictionary = nodes[int(r.ni)]
		var b: Dictionary = nodes[int(r.nf)]
		var dx := float(b.e) - float(a.e)
		var dy := float(b.n) - float(a.n)
		if dx != 0 or dy != 0:
			for i in feicoes.size():
				var f: Dictionary = feicoes[i]
				var coords = f.get("coords")
				if not coords is Array:
					continue
				var pontos: bool = f.tipo in ["Point", "MultiPoint"]
				var partes: Array = [[coords]] if f.tipo == "Point" else ([coords] if f.tipo in ["MultiPoint", "LineString"] else coords)
				for linha in partes:
					if not linha is Array:
						continue
					for j in range(linha.size() if pontos else linha.size() - 1):
						if not _xy(linha[j]) or (not pontos and not _xy(linha[j + 1])):
							continue
						var hit := _cruzar(a, dx, dy, linha[j], [] if pontos else linha[j + 1])
						if hit.is_empty():
							continue
						hit.distancia = inicio + hit.fracao * r.L
						hit.nome = ("%s %s" % [f.camada, f.get("id", "")]).strip_edges()
						hit.fonte = "geometria"
						if hit.z == null:
							hit.z = _atributo(f.get("props", {}))
							hit.fonte = "atributo" if hit.z != null else "sem cota"

						var chave := "%d/%.6f/%s" % [i, hit.distancia, str(hit.z)]
						if not vistos.has(chave):
							vistos[chave] = true
							r.cruzamentos.append(hit)
		r.cruzamentos.sort_custom(func (a1, b1): return a1.distancia < b1.distancia)
		inicio += r.L
