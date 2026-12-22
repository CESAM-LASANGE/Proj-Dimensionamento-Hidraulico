extends RefCounted
## Banco de itens de custo (equivalente ao CESGCUST do manual, cap. 6).
## Materiais, tubos, tipos de PV, pavimentos, situações, escoramentos e
## acessórios. Os preços são apenas referências: o usuário
## deve atualizá-los no menu Banco de dados.

const USOS := ["Terminal de limpeza", "Tubo de queda", "Manual"]

const SPECS := {
	"materiais": {"titulo": "Materiais", "cols": [
		{"t": "Material", "k": "nome", "w": 280, "f": "s", "edit": true},
		{"t": "n Manning", "k": "n", "w": 90, "f": "f4", "edit": true},
		{"t": "Rugosidade k (mm)", "k": "k", "w": 130, "f": "f3", "edit": true},
		{"t": "Padrão", "k": "padrao", "w": 70, "f": "chk", "edit": true}]},
	"tubos": {"titulo": "Tubos", "cols": [
		{"t": "Material", "k": "material", "w": 280, "f": "choice", "edit": true},
		{"t": "Diâmetro (mm)", "k": "d", "w": 100, "f": "f0", "edit": true},
		{"t": "Largura da vala (m)", "k": "largura", "w": 130, "f": "f2", "edit": true},
		{"t": "Fornecimento (R$/m)", "k": "fornecimento", "w": 140, "f": "f2", "edit": true},
		{"t": "Assentamento (R$/m)", "k": "assentamento", "w": 140, "f": "f2", "edit": true}]},
	"pvs": {"titulo": "PVs", "cols": [
		{"t": "Sigla", "k": "sigla", "w": 70, "f": "s", "edit": true},
		{"t": "Sigla p/ impressão", "k": "sigla_imp", "w": 120, "f": "s", "edit": true},
		{"t": "Descrição", "k": "nome", "w": 260, "f": "s", "edit": true},
		{"t": "Custo un. (R$/m prof.)", "k": "custo", "w": 150, "f": "f2", "edit": true}]},
	"pavimentos": {"titulo": "Pavimentos", "cols": [
		{"t": "Tipo de pavimento", "k": "nome", "w": 220, "f": "s", "edit": true},
		{"t": "Retirada (R$/m²)", "k": "retirada", "w": 130, "f": "f2", "edit": true},
		{"t": "Colocação (R$/m²)", "k": "colocacao", "w": 130, "f": "f2", "edit": true}]},
	"situacoes": {"titulo": "Situações", "cols": [
		{"t": "Situação de trecho de rede (vira layer no DXF)", "k": "nome", "w": 360, "f": "s", "edit": true}]},
	"escoramentos": {"titulo": "Escoramentos", "cols": [
		{"t": "Tipo de escoramento", "k": "nome", "w": 220, "f": "s", "edit": true},
		{"t": "Prof. mínima (m)", "k": "pmin", "w": 120, "f": "f2", "edit": true},
		{"t": "Prof. máxima (m)", "k": "pmax", "w": 120, "f": "f2", "edit": true},
		{"t": "Custo (R$/m²)", "k": "custo", "w": 120, "f": "f2", "edit": true}]},
	"acessorios": {"titulo": "Acessórios", "cols": [
		{"t": "Descrição", "k": "nome", "w": 280, "f": "s", "edit": true},
		{"t": "Diâmetro (mm)", "k": "d", "w": 100, "f": "f0", "edit": true},
		{"t": "Uso no orçamento", "k": "uso", "w": 160, "f": "choice", "edit": true},
		{"t": "Custo (R$/un)", "k": "custo", "w": 110, "f": "f2", "edit": true}]},
}

## TIL de passagem: peça de 1 entrada e 1 saída, DN 100 a 300 (pedido de 17/11/2026). Acima
## disso o cálculo só avisa. A linha do banco (sigla TP / TIL-P) vem de til_passagem().
const TIL_PASSAGEM_DN_MAX := 300.0

const ORDEM := ["materiais", "tubos", "pvs", "pavimentos", "situacoes", "escoramentos", "acessorios"]

# Larguras de vala para tubos de PVC (tabela do manual, item 6.2.2)
# [diâmetro até, [0-2 m por classe de escoramento], [2-4 m por classe]]
# classes: 0 = sem escoramento/pontalete, 1 = descontínuo/contínuo, 2 = especial, 3 = metálico-madeira
const LARGURAS := [
	[150, [0.50, 0.60, 0.65, 0.85], [0.60, 0.70, 0.75, 0.85]],
	[200, [0.55, 0.65, 0.70, 0.90], [0.65, 0.75, 0.80, 0.90]],
	[250, [0.60, 0.70, 0.75, 0.95], [0.70, 0.80, 0.85, 0.95]],
	[300, [0.65, 0.75, 0.80, 1.00], [0.75, 0.85, 0.90, 1.00]],
	[350, [0.70, 0.80, 0.85, 1.05], [0.80, 0.90, 0.95, 1.05]],
	[400, [0.75, 0.85, 0.90, 1.10], [0.85, 0.90, 1.00, 1.10]],
]


static func defaults() -> Dictionary:



	var materiais := [
		{"nome": "PVC", "n": 0.01, "k": 0.0015, "padrao": true},
		{"nome": "PEAD (polietileno de alta densidade)", "n": 0.01, "k": 0.0015, "padrao": false},
		{"nome": "Concreto armado (CA, classe EA2)", "n": 0.013, "k": 0.3, "padrao": false},
		{"nome": "PVC corrugado", "n": 0.01, "k": 0.06, "padrao": false},
		{"nome": "Ferro fundido", "n": 0.013, "k": 0.25, "padrao": false},
	]
	var tubos: Array = []
	for m in materiais:
		var diametros: Array = []
		match str(m["nome"]):
			"Concreto armado (CA, classe EA2)":
				diametros = [300, 350, 400]
			"Ferro fundido":
				diametros = [150, 200, 250, 300, 350, 400]
			"PVC corrugado":
				diametros = [150, 200, 250, 300, 350, 400]
			"PEAD (polietileno de alta densidade)":
				diametros = [250, 300, 400, 450, 500, 600, 800, 900, 1000, 1200, 1500]
			_:
				diametros = [100, 150, 200, 250, 300, 350, 400]
		for d in diametros:
			var preco_sinapi := sinapi_preco_tubo(str(m["nome"]), d)
			var assent_sinapi := sinapi_preco_assentamento(str(m["nome"]), d)
			tubos.append({"material": str(m["nome"]), "d": float(d), "largura": 0.0,
				"fornecimento": float(preco_sinapi.get("preco", 0.0)),
				"assentamento": float(assent_sinapi.get("preco", 0.0)),
				"sinapi_fornecimento": str(preco_sinapi.get("codigo", "")),
				"sinapi_assentamento": str(assent_sinapi.get("codigo", ""))})
	var db := {
		"formato": "dimesgoto-banco", "versao": 1,
		"fonte_precos": {"sistema": "SINAPI", "referencia": "10/2026", "uf": "SP", "desoneracao": false},
		"materiais": materiais,
		"tubos": tubos,
		"pvs": [
			til_passagem(),
			{"sigla": "CP", "sigla_imp": "CP", "nome": "Caixa de Passagem", "custo": 0.0},
			{"sigla": "PI", "sigla_imp": "PI", "nome": "Poço de Inspeção", "custo": 85.00},
			{"sigla": "PV", "sigla_imp": "PV", "nome": "Poço de Visita", "custo": 131.60},
			{"sigla": "TL", "sigla_imp": "TL", "nome": "Terminal de Limpeza", "custo": 45.00},
			{"sigla": "TQ", "sigla_imp": "TQ-PV", "nome": "PV com tubo de queda", "custo": 137.6},
			{"sigla": "TR", "sigla_imp": "TIL", "nome": "TIL radial de PVC", "custo": 98.0},
			{"sigla": "TT", "sigla_imp": "TIL-TQ", "nome": "TIL de PVC com tubo de queda", "custo": 112.0},
		],
		"pavimentos": [
			{"nome": "Asfáltico", "retirada": 5.16, "colocacao": 10.50},
			{"nome": "Cimentado", "retirada": 3.20, "colocacao": 8.40},
			{"nome": "Concreto", "retirada": 6.80, "colocacao": 14.20},
			{"nome": "Gramado", "retirada": 1.10, "colocacao": 2.60},
			{"nome": "Ladrilho Hidráulico", "retirada": 4.10, "colocacao": 12.80},
			{"nome": "Mosaico", "retirada": 4.10, "colocacao": 13.50},
			{"nome": "Paralelepípedo", "retirada": 3.40, "colocacao": 7.90},
			{"nome": "Sem revestimento", "retirada": 0.0, "colocacao": 0.0},
		],
		"situacoes": [
			{"nome": "Rede Projetada"}, {"nome": "Rede Existente"}, {"nome": "Rede 1a Etapa"},
			{"nome": "Rede 2a Etapa"}, {"nome": "Coletor Tronco"}, {"nome": "Interceptor"},
		],
		"escoramentos": [
			{"nome": "Sem escoramento", "pmin": 0.0, "pmax": 1.25, "custo": 0.0},
			{"nome": "Pontalete", "pmin": 1.25, "pmax": 2.0, "custo": 3.10},
			{"nome": "Descontínuo", "pmin": 2.0, "pmax": 2.3, "custo": 5.40},
			{"nome": "Contínuo", "pmin": 2.3, "pmax": 3.0, "custo": 8.59},
			{"nome": "Especial", "pmin": 3.0, "pmax": 4.5, "custo": 12.80},
			{"nome": "Metálico e Madeira", "pmin": 4.5, "pmax": 99.0, "custo": 21.50},
		],
		"acessorios": [
			{"nome": "Curva PVC 45° diam. 100 mm", "d": 100.0, "uso": "Manual", "custo": 11.00},
			{"nome": "Curva PVC 90° diam. 100 mm", "d": 100.0, "uso": "Terminal de limpeza", "custo": 14.50},
			{"nome": "Curva PVC 90° diam. 150 mm", "d": 150.0, "uso": "Terminal de limpeza", "custo": 26.50},
			{"nome": "Curva PVC 90° diam. 200 mm", "d": 200.0, "uso": "Terminal de limpeza", "custo": 48.00},
			{"nome": "Tampão PVC diam. 100 mm", "d": 100.0, "uso": "Terminal de limpeza", "custo": 9.80},
			{"nome": "Tampão PVC diam. 150 mm", "d": 150.0, "uso": "Terminal de limpeza", "custo": 18.99},
			{"nome": "Tampão PVC diam. 200 mm", "d": 200.0, "uso": "Terminal de limpeza", "custo": 31.00},
		],
	}
	garantir_acessorios_tubo_queda(db)
	garantir_orgaos_degrau(db)
	return db




static func garantir_acessorios_tubo_queda(db: Dictionary) -> void:
	for d in [100, 150, 200, 250, 300, 350, 400]:
		for item in ["Curva de raio longo PVC", "Tê PVC"]:
			var nome := "%s para tubo de queda diam. %d mm" % [item, d]
			var existe := false
			for a in db.get("acessorios", []):
				if str(a.get("nome", "")) == nome:
					existe = true
					break
			if not existe:
				db["acessorios"].append({"nome": nome, "d": float(d), "uso": "Tubo de queda", "custo": 0.0})


## Carrega o banco. Campos auxiliares (não gravados): _origem ("padrao", "arquivo", "ausente",
## "invalido") e _arquivo. Um banco ausente ou ilegível NÃO é trocado em silêncio: o cálculo
## é bloqueado por validar() até o usuário escolher outro banco ou o padrão.
static func carregar(path: String) -> Dictionary:
	var base := defaults()
	base["_arquivo"] = path
	if path == "":
		base["_origem"] = "padrao"
		return base
	if not FileAccess.file_exists(path):
		base["_origem"] = "ausente"
		return base
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		base["_origem"] = "invalido"
		return base
	var data = JSON.parse_string(f.get_as_text())
	f.close()
	if not data is Dictionary:
		base["_origem"] = "invalido"
		return base
	base["_origem"] = "arquivo"
	if data.has("versao"):
		base["versao"] = data["versao"]
	for k in ORDEM:
		if data.has(k) and data[k] is Array:
			base[k] = _normalizar(k, data[k])
	normalizar_materiais_legados(base)
	atualizar_precos_sinapi_2026_10(base)
	garantir_til_passagem(base)
	garantir_orgaos_degrau(base)
	garantir_acessorios_tubo_queda(base)
	garantir_situacao_interceptor(base)
	return base


static func garantir_situacao_interceptor(db: Dictionary) -> void:
	for item in db.get("situacoes", []):
		if str(item.get("nome", "")).strip_edges().to_lower() == "interceptor":
			return
	db["situacoes"].append({"nome": "Interceptor"})




static func normalizar_materiais_legados(db: Dictionary) -> void:
	for m in db.get("materiais", []):
		m["nome"] = normalizar_nome_material(str(m.get("nome", "")))
	var mat_unicos: Array = []
	var vistos := {}
	for m in db.get("materiais", []):
		var nome := str(m.get("nome", ""))
		if vistos.has(nome):
			continue
		vistos[nome] = true
		mat_unicos.append(m)
	db["materiais"] = mat_unicos
	for t in db.get("tubos", []):
		t["material"] = normalizar_nome_material(str(t.get("material", "")))
		if not t.has("sinapi_fornecimento"):
			t["sinapi_fornecimento"] = str(t.get("sinapi", ""))
		if not t.has("sinapi_assentamento"):
			t["sinapi_assentamento"] = ""
	var tubos_unicos: Array = []
	var chaves_tubos := {}
	for t in db.get("tubos", []):
		var chave := "%s|%s" % [str(t.get("material", "")), str(t.get("d", ""))]
		if chaves_tubos.has(chave):
			continue
		chaves_tubos[chave] = true
		tubos_unicos.append(t)
	db["tubos"] = tubos_unicos

	for pv_ in db.get("pvs", []):
		if str(pv_.get("sigla", "")) == "TR":
			pv_["nome"] = "TIL radial de PVC"
		elif str(pv_.get("sigla", "")) == "TT":
			pv_["nome"] = "TIL de PVC com tubo de queda"
	var padrao := defaults()
	for m in padrao["materiais"]:
		if not vistos.has(str(m["nome"])):
			db["materiais"].append(m.duplicate(true))
			vistos[str(m["nome"])] = true
	for tubo_ in padrao["tubos"]:
		var existe := false
		for atual in db.get("tubos", []):
			if str(atual.get("material", "")) == str(tubo_["material"]) and absf(float(atual.get("d", 0.0)) - float(tubo_["d"])) < 0.5:
				existe = true
				break
		if not existe:
			db["tubos"].append(tubo_.duplicate(true))


static func normalizar_nome_material(nome: String) -> String:
	var baixo := nome.to_lower()
	if baixo.begins_with("pvc ") and not baixo.contains("corrugado"):
		return "PVC"
	return nome






static func sinapi_preco_tubo(material: String, d: int) -> Dictionary:
	var nome := normalizar_nome_material(material)
	if nome == "PVC":
		var pvc := {100: [36365, 51.63], 150: [41936, 101.26], 200: [41930, 171.96],
			250: [41931, 269.33], 300: [41932, 414.54], 350: [41933, 585.85], 400: [41934, 682.29]}
		if pvc.has(d):
			return {"codigo": str(pvc[d][0]), "preco": float(pvc[d][1])}
	elif nome == "PVC corrugado":
		var pvc_corrugado := {150: [38032, 75.75], 200: [38033, 128.76], 250: [38034, 201.71],
			300: [38035, 296.74], 350: [38036, 399.74], 400: [38037, 528.01]}
		if pvc_corrugado.has(d):
			return {"codigo": str(pvc_corrugado[d][0]), "preco": float(pvc_corrugado[d][1])}
	elif nome == "Concreto armado (CA, classe EA2)":
		var concreto := {300: [40335, 190.21], 400: [7740, 195.09]}
		if concreto.has(d):
			return {"codigo": str(concreto[d][0]), "preco": float(concreto[d][1])}
	elif nome.begins_with("PEAD") or nome.contains("polietileno de alta densidade"):
		var pead := {250: [41779, 98.3], 300: [41780, 154.01], 400: [41781, 249.61],
			500: [44812, 373.02], 600: [41782, 551.7], 800: [41783, 897.37],
			1000: [41785, 1382.37], 1200: [41786, 1910.53]}
		if pead.has(d):
			return {"codigo": str(pead[d][0]), "preco": float(pead[d][1])}
	return {}




static func atualizar_precos_sinapi_2026_10(db: Dictionary) -> void:
	db["fonte_precos"] = {"sistema": "SINAPI", "referencia": "10/2026", "uf": "SP", "desoneracao": false}
	for tubo_ in db.get("tubos", []):
		var d := int(round(float(tubo_.get("d", 0.0))))
		var item_forn := sinapi_preco_tubo(str(tubo_.get("material", "")), d)
		var item_assent := sinapi_preco_assentamento(str(tubo_.get("material", "")), d)
		if not item_forn.is_empty():
			if float(tubo_.get("fornecimento", 0.0)) <= 0.0:
				tubo_["fornecimento"] = float(item_forn["preco"])
				if str(tubo_.get("sinapi_fornecimento", "")).is_empty():
					tubo_["sinapi_fornecimento"] = str(item_forn["codigo"])
		if not item_assent.is_empty():
			if float(tubo_.get("assentamento", 0.0)) <= 0.0:
				tubo_["assentamento"] = float(item_assent["preco"])
				if str(tubo_.get("sinapi_assentamento", "")).is_empty():
					tubo_["sinapi_assentamento"] = str(item_assent["codigo"])




static func sinapi_preco_assentamento(material: String, d: int) -> Dictionary:
	var nome := normalizar_nome_material(material)
	if nome == "PVC":
		var pvc := {100: [90733, 5.18], 150: [90734, 6.19], 200: [90735, 7.15],
			250: [90736, 8.17], 300: [90737, 9.19], 350: [90738, 10.21], 400: [90739, 12.89]}
		if pvc.has(d):
			return {"codigo": str(pvc[d][0]), "preco": float(pvc[d][1])}
	elif nome == "PVC corrugado":
		var pvc_corrugado := {150: [90740, 8.58], 200: [90741, 10.43], 250: [90742, 15.41],
			300: [90743, 24.53], 350: [90744, 21.56], 400: [90745, 29.11]}
		if pvc_corrugado.has(d):
			return {"codigo": str(pvc_corrugado[d][0]), "preco": float(pvc_corrugado[d][1])}
	elif nome.begins_with("PEAD") or nome.contains("polietileno de alta densidade"):
		var pead := {250: [94870, 2.35], 300: [94872, 3.42], 450: [90746, 7.22],
			600: [90747, 23.41], 800: [94876, 35.4], 900: [94878, 41.05],
			1000: [94880, 52.53], 1200: [94882, 61.22], 1500: [94884, 78.86]}
		if pead.has(d):
			return {"codigo": str(pead[d][0]), "preco": float(pead[d][1])}
	return {}


static func material_pvc(nome: String) -> bool:
	var material := normalizar_nome_material(nome).to_upper()
	return material.begins_with("PVC") or material.contains("POLICLORETO DE VINILA")


static func material_plastico(nome: String) -> bool:
	var material := normalizar_nome_material(nome).to_upper()
	return material.contains("PVC") or material.contains("PEAD") or material.contains("POLIETILENO")


## Identificação do banco para relatórios: arquivo, versão e hash do conteúdo.
static func identificacao(db: Dictionary) -> Dictionary:
	return {"arquivo": str(db.get("_arquivo", "")), "origem": str(db.get("_origem", "padrao")),
		"versao": str(db.get("versao", "?")), "hash": hash_conteudo(db)}


static func hash_conteudo(db: Dictionary) -> String:
	var limpo := {}
	for k in ORDEM:
		limpo[k] = db.get(k, [])
	return JSON.stringify(limpo).sha256_text().substr(0, 16)


## Problemas do banco que impedem o cálculo, com tabela e registro (T5-05).
static func validar(db: Dictionary, proj := {}) -> Array:
	var erros: Array = []
	match str(db.get("_origem", "padrao")):
		"ausente":
			erros.append("Banco de itens de custo não encontrado: %s. Escolha outro em Arquivos › Parâmetros ou use o banco padrão." % str(db.get("_arquivo", "")))
			return erros
		"invalido":
			erros.append("Banco de itens de custo ilegível (JSON inválido): %s." % str(db.get("_arquivo", "")))
			return erros
	var mats := nomes(db, "materiais")
	var com_tubo := {}
	var k := 0
	for t in db.get("tubos", []):
		k += 1
		var d := float(t.get("d", NAN))
		if is_nan(d) or d <= 0.0:
			erros.append("Banco › tubos: registro %d (material \"%s\") com diâmetro inválido (%s)." % [k, str(t.get("material", "")), str(t.get("d", ""))])
		else:
			com_tubo[str(t.get("material", ""))] = true
		if not str(t.get("material", "")) in mats:
			erros.append("Banco › tubos: registro %d usa o material \"%s\", que não está cadastrado em materiais." % [k, str(t.get("material", ""))])
	for m in db.get("materiais", []):
		if not com_tubo.has(str(m["nome"])):
			erros.append("Banco › materiais: \"%s\" não tem nenhum tubo com diâmetro válido cadastrado." % str(m["nome"]))
		for c in ["n", "k"]:
			var v := float(m.get(c, NAN))
			if is_nan(v) or v <= 0.0:
				erros.append("Banco › materiais: \"%s\" com %s inválido (%s)." % [str(m["nome"]), "n de Manning" if c == "n" else "rugosidade k", str(m.get(c, ""))])
	for pv_ in db.get("pvs", []):
		var c := float(pv_.get("custo", NAN))
		if is_nan(c) or c < 0.0:
			erros.append("Banco › pvs: registro \"%s\" sem custo válido (%s)." % [str(pv_.get("sigla", "?")), str(pv_.get("custo", "ausente"))])
	for t in proj.get("trechos", []):
		var mat := str(t.get("material", ""))
		if mat != "" and not mat in mats:
			erros.append("Trecho %s: material \"%s\" não existe no banco (tabela materiais)." % [str(t.get("nome", "?")), mat])
	return erros


static func _normalizar(tabela: String, linhas: Array) -> Array:
	var out: Array = []
	var cols: Array = SPECS[tabela]["cols"]
	for l in linhas:
		if not l is Dictionary:
			continue
		var r := {}
		for c in cols:
			var k: String = c["k"]
			var f: String = c["f"]
			var v = l.get(k, null)
			if f == "chk":
				r[k] = bool(v) if v != null else false
			elif f == "s" or f == "choice":
				r[k] = str(v) if v != null else ""
			else:
				# valor ausente ou não numérico vira NaN para a validação apontar o registro
				r[k] = float(v) if (v is float or v is int or (v is String and str(v).is_valid_float())) else NAN
		out.append(r)
	return out


static func salvar(path: String, db: Dictionary) -> bool:
	var limpo := {}
	for k in db.keys():
		if not str(k).begins_with("_"):
			limpo[k] = db[k]
	var tmp := path + ".tmp~"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(limpo, "  "))
	f.close()
	return DirAccess.rename_absolute(tmp, path) == OK


static func nomes(db: Dictionary, tabela: String, chave := "nome") -> Array:
	var out: Array = []
	for r in db.get(tabela, []):
		out.append(str(r.get(chave, "")))
	return out


static func material(db: Dictionary, nome: String) -> Dictionary:
	for m in db["materiais"]:
		if str(m["nome"]) == nome:
			return m
	return material_padrao_dict(db)


static func material_padrao_dict(db: Dictionary) -> Dictionary:
	for m in db["materiais"]:
		if bool(m.get("padrao", false)):
			return m
	if db["materiais"].size() > 0:
		return db["materiais"][0]
	return {"nome": "", "n": 0.013, "k": 0.25, "padrao": true}


static func material_padrao(db: Dictionary) -> String:
	return str(material_padrao_dict(db)["nome"])


static func diametros(db: Dictionary, mat: String) -> Array:
	var out: Array = []
	for t in db["tubos"]:
		if str(t["material"]) == mat and float(t["d"]) > 0.0 and not float(t["d"]) in out:
			out.append(float(t["d"]))
	out.sort()
	return out


static func tubo(db: Dictionary, mat: String, d: float) -> Dictionary:
	for t in db["tubos"]:
		if str(t["material"]) == mat and absf(float(t["d"]) - d) < 0.5:
			return t
	return {}



static func garantir_orgaos_degrau(db: Dictionary) -> void:
	for item in [
		{"sigla": "PD", "sigla_imp": "PV-D", "nome": "Poço de visita com degrau"},
		{"sigla": "ID", "sigla_imp": "PI-D", "nome": "Poço de inspeção com degrau"},
		{"sigla": "IQ", "sigla_imp": "PI-TQ", "nome": "Poço de inspeção com tubo de queda"}]:
		if str(pv(db, str(item.sigla)).nome) == str(item.sigla):
			var novo: Dictionary = item.duplicate()
			novo["custo"] = 0.0
			db["pvs"].append(novo)


static func rotulo_no(nr: Dictionary) -> String:
	var tipo := str(nr.get("tipo", "PV"))
	if tipo == "PD": return "PV-D"
	if tipo == "ID": return "PI-D"
	if tipo == "IQ": return "PI-TQ"
	if bool(nr.get("tq", false)) and tipo == "PI": return "PI-TQ"
	if bool(nr.get("degrau", false)):
		if tipo == "TR": return "TIL-D"
		return tipo + "-D"
	if tipo == "TQ": return "TQ-PV"
	if tipo == "TT": return "TIL-TQ"
	if tipo == "TR": return "TIL"
	return tipo

static func pv(db: Dictionary, sigla: String) -> Dictionary:
	for r in db["pvs"]:
		if str(r["sigla"]) == sigla:
			return r
	return {"sigla": sigla, "sigla_imp": sigla, "nome": sigla, "custo": 0.0}


static func linha(db: Dictionary, tabela: String, nome: String) -> Dictionary:
	for r in db.get(tabela, []):
		if str(r.get("nome", "")) == nome:
			return r
	return {}


static func primeiro(db: Dictionary, tabela: String, preferido := "") -> String:
	var ns := nomes(db, tabela)
	if preferido in ns:
		return preferido
	return str(ns[0]) if ns.size() > 0 else preferido


static func escoramento_por_prof(db: Dictionary, prof: float) -> String:
	var melhor := ""
	var maior_pmax := -1.0
	for e in db["escoramentos"]:
		var a := float(e["pmin"])
		var b := float(e["pmax"])
		if prof >= a - 1e-6 and prof < b - 1e-6:
			return str(e["nome"])
		if b > maior_pmax:
			maior_pmax = b
			melhor = str(e["nome"])
	return melhor


static func _classe_esc(nome: String) -> int:
	var n := nome.to_lower()
	if n.contains("metál") or n.contains("metal") or n.contains("madeira"):
		return 3
	if n.contains("especial"):
		return 2
	if n.contains("contínuo") or n.contains("continuo"):
		return 1
	return 0


## Largura da vala (m) em função do diâmetro, profundidade e escoramento.
## O valor do banco só vale se for maior que o da tabela (manual 6.2.2).
static func largura_vala(db: Dictionary, mat: String, d: float, prof: float, esc: String) -> float:
	var cls := _classe_esc(esc)
	var faixa := 1 if prof <= 2.0 else 2
	var w := 0.0
	var achou := false
	for r in LARGURAS:
		if d <= float(r[0]) + 0.5:
			w = float(r[faixa][cls])
			achou = true
			break
	if not achou:
		var ult: Array = LARGURAS[-1]
		w = float(ult[faixa][cls]) + (d - 400.0) / 1000.0
	if prof > 4.0 and cls == 2:
		w += 0.20
	var t := tubo(db, mat, d)
	if not t.is_empty():
		w = maxf(w, float(t["largura"]))
	return w


static func listagem(db: Dictionary) -> String:
	var s := "BANCO DE ITENS DE CUSTO\n" + "=".repeat(80) + "\n"
	for k in ORDEM:
		var spec: Dictionary = SPECS[k]
		s += "\n%s\n%s\n" % [str(spec["titulo"]).to_upper(), "-".repeat(80)]
		var cols: Array = spec["cols"]
		var head := ""
		for c in cols:
			head += str(c["t"]).rpad(int(c["w"]) / 8) + " "
		s += head + "\n"
		for r in db.get(k, []):
			var ln := ""
			for c in cols:
				var v = r.get(c["k"], "")
				var f: String = c["f"]
				var txt := ""
				if f == "chk":
					txt = "Sim" if bool(v) else "Não"
				elif f == "s" or f == "choice":
					txt = str(v)
				else:
					txt = (("%." + f.substr(1) + "f") % float(v)).replace(".", ",")
				ln += txt.rpad(int(c["w"]) / 8) + " "
			s += ln + "\n"
	s += "\nPreços de referência: outubro de 2026, SP, sem desoneração, quando houver composição equivalente.\n"
	s += "Obs.: preços de fornecimento/assentamento iguais a zero estão pendentes de cadastro; atualize-os antes de usar o orçamento.\n"
	return s



static func til_passagem() -> Dictionary:
	return {"sigla": "TP", "sigla_imp": "TIL-P", "nome": "TIL de passagem", "custo": 0.0}


static func garantir_til_passagem(db: Dictionary) -> void:
	for item in db["pvs"]:
		if str(item["sigla"]) == "TP":
			return
	db["pvs"].append(til_passagem())
