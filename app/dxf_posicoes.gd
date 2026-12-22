extends RefCounted

const CAMPOS := {
	"nome": "Número do trecho", "d": "Diâmetro", "L": "Comprimento",
	"i": "Declividade", "prof_m": "Profundidade de montante",
	"prof_j": "Profundidade de jusante", "prof": "Profundidade máxima do trecho",
	"material": "Material", "v_f": "Velocidade final", "qj_i": "Vazão inicial",
	"qj_f": "Vazão final", "yd_f": "Lâmina relativa"
}
const SIGLAS := {
	"nome": "Trecho", "d": "DN", "L": "L", "i": "i", "prof_m": "P.M",
	"prof_j": "P.J", "prof": "Pmax", "material": "Mat", "v_f": "Vf",
	"qj_i": "Qi", "qj_f": "Qf", "yd_f": "y/D"
}

const UNIDADES := {
	"nome": "", "d": "mm", "L": "m", "i": "m/m", "prof_m": "m",
	"prof_j": "m", "prof": "m", "material": "", "v_f": "m/s",
	"qj_i": "L/s", "qj_f": "L/s", "yd_f": "%"
}
const CAMADAS_TEXTO := {
	"nome": "TXT_TRECHO", "L": "TXT_COMPRIMENTO", "d": "TXT_DIAMETRO",
	"prof_m": "TXT_PROF_M", "prof_j": "TXT_PROF_J", "prof": "TXT_PROFUNDIDADE",
	"i": "TXT_DECLIVIDADE", "material": "TXT_MATERIAL", "v_f": "TXT_VELOCIDADE",
	"qj_i": "TXT_VAZAO_I", "qj_f": "TXT_VAZAO_F", "yd_f": "TXT_LAMINA"
}

const CAMPOS_NOS := {"ct": "Cota do terreno", "cf": "Cota do coletor", "prof": "Profundidade", "nome": "Número do órgão"}

static func nos_de_campos(campos: Dictionary) -> Dictionary:
	return {"9": "ct" if campos.get("ct", true) else "",
		"10": "cf" if campos.get("cf", true) else "",
		"11": "prof" if campos.get("prof", true) else "",
		"12": "nome" if campos.get("nome", true) else ""}

static func normalizar_nos(dados: Dictionary) -> Dictionary:
	var saida := {}
	var usados := []
	for i in range(9, 13):
		var k := str(dados.get(str(i), ""))
		if not CAMPOS_NOS.has(k) or usados.has(k): k = ""
		saida[str(i)] = k
		if not k.is_empty(): usados.append(k)
	return saida

static func padrao() -> Dictionary:
	return {"1": ["nome"], "2": ["L"], "3": ["d"], "4": ["i"], "5": ["prof_m"], "6": [], "7": ["prof_j"], "8": []}


static func de_campos(campos: Dictionary) -> Dictionary:

	var saida := {}
	for i in range(1, 9): saida[str(i)] = []
	var lista := campos.keys()
	lista.sort_custom(func (a, b): return int(campos[a].get("ordem", 0)) < int(campos[b].get("ordem", 0)))
	for k in lista:
		var lado := int(campos[k].get("pos", 0))
		if lado == 1 or lado == 2:
			saida["1" if lado == 1 else "3"].append(k)
	return saida

static func normalizar(dados: Dictionary) -> Dictionary:
	var saida := {}
	for i in range(1, 9):
		var lista := []
		var recebidos = dados.get(str(i), [])
		if recebidos is Array:
			for k in recebidos:
				if CAMPOS.has(k) and not lista.has(k): lista.append(k)
		saida[str(i)] = lista
	return saida
