extends RefCounted

const Calc = preload("res://calc.gd")
const INICIO := 300
const TEMAS := {
	"": "Visualização convencional", "status": "Situação hidráulica",
	"d": "Diâmetro (mm)", "material": "Material", "coletor": "Coletor", "interceptor": "Interceptores",
	"i": "Declividade (m/m)", "prof": "Profundidade máxima (m)", "rec": "Recobrimento mínimo (m)",
	"qj_i": "Vazão inicial real (L/s)", "qj_f": "Vazão final real (L/s)",
	"v_i": "Velocidade inicial (m/s)", "v_f": "Velocidade final (m/s)",
	"yd_i": "Lâmina inicial Y/D (%)", "yd_f": "Lâmina final Y/D (%)", "sigma": "Tensão trativa (Pa)"
}
const SITUACOES := {"Erro impeditivo": "cc2437", "Advertência": "e56809", "Atenção": "d4a000",
	"Sem restrição hidráulica": "008565", "Sem dados": "8794a4"}
const ESCALA := ["38277e", "295ab2", "008e9c", "56ac63", "d89b05"]


static func menu() -> Array:
	var itens := []
	for chave in TEMAS:
		itens.append(["chk", TEMAS[chave], INICIO + itens.size()])
	return itens


static func numero(x: float, casas: int) -> String:
	return (("%." + str(casas) + "f") % x).replace(".", ",")


static func valor(chave: String, r: Dictionary, t: Dictionary, grav: Dictionary) -> Variant:
	match chave:
		"interceptor": return "Interceptor" if Calc.eh_interceptor(t) else "Coletor"
		"coletor", "material": return str(r.get(chave, t.get(chave, ""))).strip_edges()
	if r.is_empty():
		return null
	match chave:
		"status":
			if int(r.get("status", 0)) >= 2:
				return "Erro impeditivo"
			if grav.has(int(t.id)):
				return SITUACOES.keys()[grav[int(t.id)]]
			if not r.has("status"):
				return null
			return "Advertência" if int(r.status) == 1 else "Sem restrição hidráulica"
		"prof": return maxf(r.pc_m, r.pc_j) if r.has("pc_m") and r.has("pc_j") else null
		"rec": return minf(r.rec_m, r.rec_j) if r.has("rec_m") and r.has("rec_j") else null
		"yd_i", "yd_f": return float(r[chave]) * 100.0 if r.has(chave) else null
	return r.get(chave)


static func montar(chave: String, trechos: Array, res: Dictionary, atual: bool) -> Dictionary:
	var mapa := {"cores": {}, "legenda": [], "dicas": {}}
	if chave == "":
		return mapa
	var cadastro := chave in ["material", "coletor", "interceptor"]
	if not cadastro and not atual:
		mapa.legenda.append(["Dimensione a rede (Ctrl+D)", Color.GRAY])
		return mapa
	var grav := {}
	if chave == "status":
		for o in res.get("obs", []):
			if o.size() < 3 or not o[2] is Dictionary or not o[2].has("tid"):
				continue
			var tid := int(o[2].tid)
			var nivel := ["Erro", "Advertência", "Atenção", "Informação"].find(o[2].gravidade)
			if nivel >= 0:
				grav[tid] = mini(grav.get(tid, 3), nivel)
	var valores := {}
	var grupos := {}
	var minimo := INF
	var maximo := -INF
	var categorias := cadastro or chave in ["d", "status"]
	for t in trechos:
		var tid := int(t.id)
		var r: Dictionary = res.get("rows", {}).get(tid, {}) if atual else {}
		var v = valor(chave, r, t, grav)
		if v == null or (v is String and v.is_empty()) or (not v is String and not is_finite(float(v))):
			v = null
		elif categorias:
			grupos[v] = true
		else:
			minimo = minf(minimo, v)
			maximo = maxf(maximo, v)
		valores[tid] = v
	var paleta := {}
	var rotulos := {}
	var casas := 6 if chave == "i" else 3
	if categorias:
		var ordem: Array = SITUACOES.keys() if chave == "status" else grupos.keys()
		if chave != "status":
			ordem.sort()
		for categoria in ordem:
			if not grupos.has(categoria):
				continue
			var n := paleta.size()
			paleta[categoria] = Color(SITUACOES[categoria]) if chave == "status" else Color.from_hsv(fmod(0.61 + n * 0.618034, 1.0), 0.83, 0.76)
			rotulos[categoria] = str(categoria)
	elif minimo <= maximo:
		var passo := (maximo - minimo) / 5.0
		while passo > 0 and passo < pow(10, -casas) and casas < 10:
			casas += 1
		for k in (1 if passo == 0 else 5):
			paleta[k] = Color(ESCALA[k if passo > 0 else 2])
			rotulos[k] = numero(minimo, casas) if passo == 0 else "%s a %s%s" % [
				numero(minimo + k * passo, casas), "< " if k < 4 else "", numero(minimo + (k + 1) * passo, casas)]
	var contagem := {}
	for tid in valores:
		var v = valores[tid]
		var grupo = v
		if v == null:
			paleta[null] = Color(SITUACOES["Sem dados"])
			rotulos[null] = "Sem dados"
		elif not categorias:
			grupo = 0 if minimo == maximo else clampi(floori(5.0 * (v - minimo) / (maximo - minimo)), 0, 4)
		mapa.cores[tid] = paleta[grupo]
		mapa.dicas[tid] = rotulos[grupo] if categorias or v == null else numero(v, casas)
		contagem[grupo] = int(contagem.get(grupo, 0)) + 1
	for grupo in paleta:
		if contagem.has(grupo):
			mapa.legenda.append(["%s  (%d)" % [rotulos[grupo], contagem[grupo]], paleta[grupo]])
	if trechos.is_empty():
		mapa.legenda.append(["Rede sem trechos", Color.GRAY])
	return mapa
