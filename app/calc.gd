extends RefCounted
## Motor de cálculo: dimensionamento de redes coletoras de esgoto sanitário
## (critérios da NBR 9649), quantitativos e orçamento — conforme o manual do CEsg.

const Db = preload("res://db.gd")
const Net = preload("res://net.gd")
const Cadastro = preload("res://cadastro.gd")

## Versão do motor de cálculo (entra no identificador de rastreabilidade dos resultados).
## motor-4.1 = versão 1.1 do engenheiro (perfis NBR 9649/14486, interceptor NBR 12207, DN por busca
## contínua); motor-4.2 = 4.1 + lâmina conferida também com a vazão de início (pedido P8-04).
const MOTOR_VERSAO := "motor-4.2"
## Configuração normativa adotada (aparece no memorial).
const NORMA := "ABNT NBR 9649:1986 (redes coletoras) e ABNT NBR 12207:2016 (interceptores marcados por trecho) - tensão trativa, declividade mínima, lâmina máxima e velocidade crítica"

const G := 9.81
const GAMMA := 10000.0 # peso específico do esgoto (N/m3)
const NU := 1.01e-6 # viscosidade cinemática (m2/s)
const THETA_MAX := 5.278 # ângulo central de vazão máxima em seção circular
const BERCO := 0.15 # altura do berço (m): prof. da vala = prof. do coletor + berço
const YD_MAX := 0.75
const Q_MIN_HIDRAULICA_L_S := 1.5
const CRITERIOS := ["Global", "Cotas de PV's", "Curvas de Nível", "Pontos Cotados"]

# Ajuste de rugosidade pela velocidade (curvas lidas dos gráficos do manual, 4.1.1).
# Índice 0 = inferior (otimista), 1 = superior (pessimista). Pares [v (m/s), valor].
const CURVA_N := [
	[[0.5, 0.0118], [1.0, 0.0104], [1.5, 0.0094], [2.0, 0.0088]],
	[[0.5, 0.0128], [1.0, 0.0112], [1.5, 0.0100], [2.0, 0.0092]],
]
const CURVA_K := [
	[[0.5, 1.00], [0.75, 0.45], [1.0, 0.25], [1.5, 0.10], [2.0, 0.05]],
	[[0.5, 1.40], [0.75, 0.75], [1.0, 0.45], [1.5, 0.18], [2.0, 0.08]],
]


static func default_params() -> Dictionary:
	return {
		# Dados de consumo
		"pop_ini": 1500.0, "qpc_ini": 200.0, "c_ini": 0.8, "k2_ini": 1.5,
		"pop_fin": 2500.0, "qpc_fin": 200.0, "c_fin": 0.8, "k1": 1.2, "k2_fin": 1.5,
		# Dados gerais
		"q_min": 1.5, "d_min": 150.0, "infiltracao": 0.0, "recob_min": 1.35, "prof_max": 4.5,
		"tensao_min": 1.0, "v_max": 5.0, "degrau_min": 0.05, "degrau_max": 0.65, "i_min_constr": 0.00455,
		"dist_max_pv": 100.0, "num_auto": false,
		# Critérios de cálculo
		"metodo": 1, # 0 = Manning, 1 = Fórmula Universal
		"ajuste_rug": 0, # 0 = inferior (otimista), 1 = superior (pessimista), 2 = valor do banco
		"cotas_interm": 0, # 0 = só cotas de PVs, 1 = curvas de nível, 2 = pontos cotados
		"rede_plastica": true, "escoramento_auto": true,
		"rede_plastica_pre_14486": false,
	}


# ------------------------------------------------------------------ hidráulica

static func _interp(tab: Array, v: float) -> float:
	if v <= float(tab[0][0]):
		return float(tab[0][1])
	for k in range(1, tab.size()):
		if v <= float(tab[k][0]):
			var a: Array = tab[k - 1]
			var b: Array = tab[k]
			return lerpf(float(a[1]), float(b[1]), (v - float(a[0])) / (float(b[0]) - float(a[0])))
	return float(tab[-1][1])


static func _vel(rh: float, i: float, metodo: int, val: float) -> float:
	if rh <= 0.0 or i <= 0.0:
		return 0.0
	if metodo == 0:
		return pow(rh, 2.0 / 3.0) * sqrt(i) / val
	var s := sqrt(8.0 * G * rh * i)
	var arg := (val / 1000.0) / (14.8 * rh) + 2.51 * NU / (4.0 * rh * s)
	return -2.0 * s * log(arg) / log(10.0)


static func _q_theta(th: float, d: float, i: float, metodo: int, val: float) -> float:
	var a := d * d / 8.0 * (th - sin(th))
	var rh := a / (d * th / 2.0)
	return a * _vel(rh, i, metodo, val)


static func _resolve(q: float, d: float, i: float, metodo: int, val: float) -> Dictionary:
	var qmax := _q_theta(THETA_MAX, d, i, metodo, val)
	if q > qmax:
		var af := PI * d * d / 4.0
		return {"ok": false, "yd": 1.0, "v": q / af, "rh": d / 4.0}
	var lo := 0.0001
	var hi := THETA_MAX


	for _k in 32:
		var mid := (lo + hi) / 2.0
		if _q_theta(mid, d, i, metodo, val) < q:
			lo = mid
		else:
			hi = mid
	var th := (lo + hi) / 2.0
	var a := d * d / 8.0 * (th - sin(th))
	return {"ok": true, "yd": (1.0 - cos(th / 2.0)) / 2.0, "v": q / a, "rh": a / (d * th / 2.0)}


## Escoamento uniforme em seção circular parcialmente cheia.
## q em m3/s, d em m, i em m/m. rug = {metodo, n, k (mm), ajuste}.
static func escoamento(q: float, d: float, i: float, rug: Dictionary) -> Dictionary:
	if q <= 0.0 or i <= 0.0 or d <= 0.0:
		return {"ok": false, "yd": 0.0, "v": 0.0, "rh": 0.0, "rug": 0.0}
	var metodo := int(rug["metodo"])
	var aj := int(rug["ajuste"])
	var val: float = (0.013 if aj == 3 else 0.01) if metodo == 0 and aj in [3, 4] else (float(rug["n"]) if metodo == 0 else float(rug["k"]))
	var res := _resolve(q, d, i, metodo, val)
	var convergiu := true
	var iteracoes := 0
	if aj in [0, 1]:
		var tab: Array = CURVA_N[aj] if metodo == 0 else CURVA_K[aj]
		for _k in 6:
			var novo := _interp(tab, float(res["v"]))
			iteracoes += 1
			convergiu = absf(novo - val) <= absf(val) * 0.002
			val = novo
			res = _resolve(q, d, i, metodo, val)
			if convergiu:
				break
	res["convergiu"] = convergiu
	res["iteracoes"] = iteracoes
	res["rug"] = val
	return res


static func _ceil4(v: float) -> float:
	return ceil(v * 10000.0 - 1e-6) / 10000.0


static func _floor4(v: float) -> float:
	return floor(v * 10000.0 + 1e-6) / 10000.0


## Declividade que produz a tensão trativa mínima com a vazão inicial.
static func i_tensao(q: float, d: float, rug: Dictionary, smin: float) -> float:
	var i := 0.0055 * pow(maxf(q * 1000.0, 0.1), -0.47)
	if smin <= 0.0:
		return 0.0
	for _k in 30:
		var h := escoamento(q, d, i, rug)
		if not bool(h["ok"]):
			i = minf(i * 1.6, 1.0)
			continue
		var s := GAMMA * float(h["rh"]) * i
		if s <= 0.0:
			i = minf(i * 2.0, 1.0)
			continue
		var r := smin / s
		if absf(r - 1.0) < 0.0005:
			break
		i = clampf(i * pow(r, 1.4), 1e-6, 1.0)
	return i


static func eh_interceptor(t: Dictionary) -> bool:
	return str(t.get("situacao", "")).strip_edges().to_lower().begins_with("interceptor")


static func formula_i_interceptor_aplicavel(p: Dictionary, rug: Dictionary) -> bool:


	return true


static func i_min_interceptor(qi_ls: float, d: float, rug: Dictionary, p: Dictionary) -> float:
	if formula_i_interceptor_aplicavel(p, rug):

		return 0.00035 * pow(maxf(qi_ls, 0.001) / 1000.0, -0.47)
	return i_tensao(maxf(qi_ls, 0.001) / 1000.0, d, rug, 1.5)


## Maior declividade para a qual a velocidade não passa de vmax.
static func i_vmax(q: float, d: float, rug: Dictionary, vmax: float) -> float:
	var lo := 1e-6
	var hi := 1.0
	if float(escoamento(q, d, hi, rug)["v"]) <= vmax:
		return hi
	for _k in 40:
		var mid := sqrt(lo * hi)
		if float(escoamento(q, d, mid, rug)["v"]) > vmax:
			hi = mid
		else:
			lo = mid
	return lo


# ------------------------------------------------------------------ grandezas usadas pelas telas
# (as telas não recalculam nada por conta própria: chamam estas funções)

static func declividade(cota_montante: float, cota_jusante: float, extensao: float) -> float:
	return (cota_montante - cota_jusante) / maxf(extensao, 0.01)


static func profundidade(cota_terreno: float, cota_coletor: float) -> float:
	return cota_terreno - cota_coletor


# ------------------------------------------------------------------ validação (EVAL-104 / EVAL-105)

const PARAMS_ROTULOS := {
	"pop_ini": "População inicial", "pop_fin": "População final",
	"qpc_ini": "Consumo efetivo per capita inicial", "qpc_fin": "Consumo efetivo per capita final",
	"c_ini": "Coeficiente de retorno inicial", "c_fin": "Coeficiente de retorno final",
	"k1": "Coeficiente K1", "k2_ini": "Coeficiente K2 inicial", "k2_fin": "Coeficiente K2 final",
	"q_min": "Vazão mínima", "d_min": "Diâmetro mínimo", "infiltracao": "Taxa de infiltração",
	"recob_min": "Recobrimento mínimo", "prof_max": "Profundidade máxima", "tensao_min": "Tensão trativa mínima",
	"v_max": "Velocidade máxima", "degrau_min": "Altura de degrau mínima", "degrau_max": "Altura de degrau máxima",
	"i_min_constr": "Declividade mínima construtiva", "dist_max_pv": "Distância máxima entre PVs",
}


## Lista de erros impeditivos nos parâmetros. Vazia = parâmetros aceitos.
static func validar_params(p: Dictionary) -> Array:
	var erros: Array = []
	var padrao := default_params()
	for k in PARAMS_ROTULOS.keys():
		var v = p.get(k, padrao[k])
		if not (v is float or v is int) or is_nan(float(v)) or is_inf(float(v)):
			erros.append("%s inválido(a): valor não numérico (%s)." % [PARAMS_ROTULOS[k], str(v)])
	if not erros.is_empty():
		return erros
	var f := func(k): return float(p.get(k, padrao[k]))
	for k in ["pop_ini", "pop_fin", "infiltracao", "degrau_min", "degrau_max"]:
		if f.call(k) < 0.0:
			erros.append("%s não pode ser negativo(a) (%s)." % [PARAMS_ROTULOS[k], _br(f.call(k), 2)])
	for k in ["qpc_ini", "qpc_fin", "q_min", "d_min", "recob_min", "prof_max", "tensao_min", "v_max", "i_min_constr", "dist_max_pv"]:
		if f.call(k) <= 0.0:
			erros.append("%s deve ser maior que zero (%s)." % [PARAMS_ROTULOS[k], _br(f.call(k), 4)])
	for k in ["c_ini", "c_fin"]:
		if f.call(k) <= 0.0 or f.call(k) > 1.0:
			erros.append("%s deve estar entre 0 e 1 (%s)." % [PARAMS_ROTULOS[k], _br(f.call(k), 2)])
	for k in ["k1", "k2_ini", "k2_fin"]:
		if f.call(k) < 1.0 or f.call(k) > 3.0:
			erros.append("%s deve estar entre 1,0 e 3,0 (%s)." % [PARAMS_ROTULOS[k], _br(f.call(k), 2)])
	if f.call("degrau_min") > f.call("degrau_max"):
		erros.append("Altura de degrau mínima (%s m) maior que a máxima (%s m)." % [_br(f.call("degrau_min"), 2), _br(f.call("degrau_max"), 2)])
	if f.call("prof_max") <= f.call("recob_min"):
		erros.append("Profundidade máxima (%s m) deve ser maior que o recobrimento mínimo (%s m)." % [_br(f.call("prof_max"), 2), _br(f.call("recob_min"), 2)])
	if f.call("v_max") > 10.0:
		erros.append("Velocidade máxima acima de 10 m/s (%s) não é aceitável." % _br(f.call("v_max"), 2))
	if not int(p.get("metodo", 1)) in [0, 1] or not int(p.get("ajuste_rug", 0)) in [0, 1, 2, 3, 4] or not int(p.get("cotas_interm", 0)) in [0, 1, 2]:
		erros.append("Critérios de cálculo com opção inexistente (método, ajuste de rugosidade ou cotas intermediárias).")
	if int(p.get("metodo", 1)) != 0 and int(p.get("ajuste_rug", 0)) in [3, 4]:
		erros.append("Os perfis NBR 9649 e NBR 14486 só podem ser usados com o método de Manning.")
	return erros




static func classe_desnivel(desnivel: float, limite: float) -> String:
	if desnivel <= 1e-6: return "plano"
	if desnivel > limite + 1e-6: return "tq"
	return "degrau"
## Erros estruturais da rede (impedem o cálculo).
static func validar_rede(proj: Dictionary) -> Array:
	var erros: Array = []
	var nodes := Net.node_map(proj)
	var trs: Array = proj.get("trechos", [])
	if trs.is_empty():
		erros.append("A rede não tem trechos. Use o Traçado para desenhar os coletores.")
		return erros
	for n in nodes.values():
		if not Net.permite_vazao_pontual(str(n.get("tipo", "PV"))) and (float(n.get("qp_i", 0.0)) != 0.0 or float(n.get("qp_f", 0.0)) != 0.0):
			erros.append("O nó %s (%s) não admite vazão pontual de início ou fim de plano. Zere esses campos nas propriedades ou altere o tipo do órgão acessório." % [str(n["nome"]), str(n["tipo"])])
	var cont_til := {}
	for n in nodes.values():
		if str(n.get("tipo", "")) == "TP": cont_til[int(n.id)] = [0, 0]
	for t in trs:
		if cont_til.has(int(t.get("nf", -1))): cont_til[int(t.nf)][0] += 1
		if cont_til.has(int(t.get("ni", -1))): cont_til[int(t.ni)][1] += 1
	for nid in cont_til:
		if cont_til[nid][0] > 1 or cont_til[nid][1] > 1:
			erros.append("O TIL de passagem %s admite somente uma entrada e uma saída. Altere o órgão para PV." % str(nodes[nid].nome))
	for t in trs:
		var ni := int(t.get("ni", -1))
		var nf := int(t.get("nf", -1))
		if not nodes.has(ni):
			erros.append("Trecho %s: nó inicial (id %d) inexistente." % [str(t.get("nome", "?")), ni])
		if not nodes.has(nf):
			erros.append("Trecho %s: nó final (id %d) inexistente." % [str(t.get("nome", "?")), nf])
		if ni == nf:
			erros.append("Trecho %s sem conexão: começa e termina no mesmo nó." % str(t.get("nome", "?")))
	var saidas := {}
	for t in trs:
		saidas[int(t["ni"])] = int(saidas.get(int(t["ni"]), 0)) + 1
	for nid in saidas.keys():
		if int(saidas[nid]) > 1:
			var nome: String = str(nodes[nid]["nome"]) if nodes.has(nid) else str(nid)
			erros.append("O nó %s tem %d trechos saindo dele (múltiplas saídas); cada nó deve ter uma única saída." % [nome, saidas[nid]])
	if bool(Net.ordem(proj)["ciclo"]):
		erros.append("Há trechos formando um laço (ciclo): a água voltaria ao mesmo nó. Confira o sentido dos trechos.")
	return erros


## Alertas da rede (advertências, não impedem o cálculo):
##   • "isolado": trechos de uma parte da rede que não deságua na rede principal (a rede tem
##     mais de um ponto final; a principal é a parte com mais trechos, depois a mais extensa);
##   • "sem_caida": terreno sem caimento no sentido do escoamento (CT jusante ≥ CT montante).
## Retorna [{tipo, trechos: [nomes], texto}].
static func alertas_rede(proj: Dictionary) -> Array:
	var out: Array = []
	var nodes := Net.node_map(proj)
	var trs: Array = proj.get("trechos", [])
	if trs.is_empty():
		return out
	# partes conectadas (união-busca pelos nós)
	var pai := {}
	var achar := func(x: int) -> int:
		while int(pai.get(x, x)) != x:
			pai[x] = int(pai.get(int(pai[x]), int(pai[x])))
			x = int(pai[x])
		return x
	for t in trs:
		var a: int = achar.call(int(t["ni"]))
		var b: int = achar.call(int(t["nf"]))
		if a != b:
			pai[a] = b
	var partes := {}
	for t in trs:
		var r: int = achar.call(int(t["ni"]))
		if not partes.has(r):
			partes[r] = {"trechos": [], "ext": 0.0, "saida": -1}
		partes[r]["trechos"].append(t)
		partes[r]["ext"] = float(partes[r]["ext"]) + Net.comprimento(nodes, t)
	if partes.size() > 1:
		var lig := Net.ligacoes(proj)
		for r in partes.keys():
			for t in partes[r]["trechos"]:
				if lig["out"].get(int(t["nf"]), []).is_empty():
					partes[r]["saida"] = int(t["nf"])
		var chaves: Array = partes.keys()
		chaves.sort_custom(func(x, y):
			var px: Dictionary = partes[x]
			var py: Dictionary = partes[y]
			if px["trechos"].size() != py["trechos"].size():
				return px["trechos"].size() > py["trechos"].size()
			return float(px["ext"]) > float(py["ext"]))
		var principal: Dictionary = partes[chaves[0]]
		var nome_saida := Net.nome_no(proj, int(principal["saida"]))
		for k in range(1, chaves.size()):
			var parte: Dictionary = partes[chaves[k]]
			var nomes: Array = []
			for t in parte["trechos"]:
				nomes.append(str(t["nome"]))
			out.append({"tipo": "isolado", "trechos": nomes, "texto":
				"Trecho(s) isolado(s), sem deságue na rede principal: %s (termina no nó %s; a rede principal sai pelo nó %s). Ligue-o(s) à rede ou confira se é outra bacia." % [
				", ".join(PackedStringArray(nomes)), Net.nome_no(proj, int(parte["saida"])), nome_saida]})
	for t in trs:
		var a = nodes.get(int(t["ni"]))
		var b = nodes.get(int(t["nf"]))
		if a == null or b == null:
			continue
		var cm := float(a["ct"])
		var cj := float(b["ct"])
		if cj >= cm:
			out.append({"tipo": "sem_caida", "trechos": [str(t["nome"])], "texto":
				"Trecho %s com terreno sem caimento: cota do terreno a jusante (%s m) %s a de montante (%s m). O coletor vai ficar mais profundo; confira as cotas ou o sentido." % [
				t["nome"], _br(cj, 3), "igual" if is_equal_approx(cj, cm) else "maior que", _br(cm, 3)]})
	# TL que recebe rede (projeto anterior à fase 8): o tipo precisa ser escolhido (SPEC-8.03)
	for n in Net.tls_no_meio(proj):
		var chegando: Array = []
		for t in Net.entradas(proj, int(n["id"])):
			chegando.append(str(t["nome"]))
		out.append({"tipo": "tl_meio", "trechos": chegando, "texto":
			"O nó %s é TL (terminal de limpeza), mas recebe o trecho %s: TL é só início de rede. Abra o nó e escolha PV, PI ou TIL de passagem." % [
			str(n["nome"]), ", ".join(PackedStringArray(chegando))]})
	return out


# ------------------------------------------------------------------ dimensionamento

static func taxas(p: Dictionary, ltot: float) -> Array:
	if ltot <= 0.0:
		return [0.0, 0.0]
	var inf := float(p["infiltracao"]) / 1000.0
	var ti := float(p["c_ini"]) * float(p["qpc_ini"]) * float(p["k2_ini"]) * float(p["pop_ini"]) / (86400.0 * ltot) + inf
	var tf := float(p["c_fin"]) * float(p["qpc_fin"]) * float(p["k1"]) * float(p["k2_fin"]) * float(p["pop_fin"]) / (86400.0 * ltot) + inf
	return [ti, tf]


static func _crit(t: Dictionary, p: Dictionary) -> int:
	var c := CRITERIOS.find(str(t.get("crit", "Global")))
	if c <= 0:
		return int(p["cotas_interm"])
	return c - 1


## Dimensiona toda a rede. cota_fn(w: Vector2, criterio: int) -> float (NAN se não houver)
## é usada para as cotas intermediárias do terreno ao longo dos trechos.
static func materiais_incompativeis_nbr14486(proj: Dictionary) -> Array:
	var incompat: Array = []
	for t in proj.get("trechos", []):

		if not Db.material_pvc(str(t.get("material", ""))):
			incompat.append("%s (%s)" % [str(t.get("nome", "?")), str(t.get("material", "sem material"))])
	return incompat


static func calcular(proj: Dictionary, db: Dictionary, cota_fn: Callable) -> Dictionary:
	var p: Dictionary = proj["params"]
	var nodes := Net.node_map(proj)
	var trs := Net.trecho_map(proj)
	var res := {"ok": false, "aprovado": false, "rows": {}, "nodes": {}, "obs": [], "erros": [], "luz": "vermelha",
		"tx_i": 0.0, "tx_f": 0.0, "ltot": 0.0, "motor": MOTOR_VERSAO}
	# erros impeditivos: o cálculo não é feito e nenhum resultado é apresentado como válido
	for e in validar_params(p):
		res["erros"].append("Parâmetro: " + e)
	for e in validar_rede(proj):
		res["erros"].append(e)
	if int(p.get("ajuste_rug", 0)) == 4:
		var incompat := materiais_incompativeis_nbr14486(proj)
		if not incompat.is_empty():
			res["erros"].append("NBR 14486:2000: o perfil aplica-se a tubos de PVC. Materiais incompatíveis ou não identificados como PVC: %s. Altere os materiais para PVC com justificativa técnica documentada ou selecione outro perfil." % ", ".join(PackedStringArray(incompat)))
	for e in Db.validar(db, proj):
		res["erros"].append(e)
	if not res["erros"].is_empty():
		for e in res["erros"]:
			res["obs"].append(["Rede", e, {"gravidade": "Erro", "tipo": "Validação"}])
		return res
	var ord := Net.ordem(proj)
	var lig := Net.ligacoes(proj)
	var inc: Dictionary = lig["inc"]
	var out: Dictionary = lig["out"]
	var extra: Dictionary = Cadastro.vazoes_por_trecho(proj)
	var ltot := 0.0
	var comp := {}
	for tid in trs.keys():
		var l := Net.comprimento(nodes, trs[tid])
		comp[tid] = l
		ltot += l
	var tx := taxas(p, ltot)
	res["tx_i"] = tx[0]
	res["tx_f"] = tx[1]
	res["ltot"] = ltot
	var rows: Dictionary = res["rows"]
	for tid in ord["order"]:
		var t: Dictionary = trs[tid]
		if not nodes.has(int(t["ni"])) or not nodes.has(int(t["nf"])):
			continue
		var up_rows: Array = []
		for u in inc.get(int(t["ni"]), []):
			if rows.has(u):
				up_rows.append(rows[u])
		rows[tid] = _dim(p, db, t, nodes[int(t["ni"])], nodes[int(t["nf"])], float(comp[tid]), up_rows, tx, cota_fn, float(extra.get(tid, 0.0)))
	# nós: tipo calculado, degraus e tubos de queda
	for nid in nodes.keys():
		var nd: Dictionary = nodes[nid]
		var tipo := Net.tipo_base_no(nd)
		var cc_min := INF
		var conex: Array = []
		var queda := 0.0
		var queda_saida := 0.0
		var entrada_degrau := -1
		var cc_entradas: Array[float] = []
		var r_out = null
		for tid in out.get(nid, []):
			if rows.has(tid):
				r_out = rows[tid]
		for tid in inc.get(nid, []):
			if not rows.has(tid):
				continue
			var r: Dictionary = rows[tid]
			cc_min = minf(cc_min, float(r["cc_j"]))
			cc_entradas.append(float(r["cc_j"]))
			conex.append({"trecho": r["nome"], "d": r["d"], "rec": r["rec_j"], "cc": r["cc_j"], "prof": r["pc_j"]})
			if r_out != null:
				var desnivel := float(r["cc_j"]) - float(r_out["cc_m"])
				if desnivel > queda_saida:
					queda_saida = desnivel
					entrada_degrau = int(tid)
				queda = maxf(queda, queda_saida)


		var queda_entradas := 0.0
		if cc_entradas.size() > 1:
			var cc_entrada_min := cc_entradas[0]
			var cc_entrada_max := cc_entradas[0]
			for cc_entrada in cc_entradas:
				cc_entrada_min = minf(cc_entrada_min, cc_entrada)
				cc_entrada_max = maxf(cc_entrada_max, cc_entrada)
			queda_entradas = cc_entrada_max - cc_entrada_min
			queda = maxf(queda, queda_entradas)
		if r_out != null:
			cc_min = minf(cc_min, float(r_out["cc_m"]))
			conex.append({"trecho": r_out["nome"], "d": r_out["d"], "rec": r_out["rec_m"], "cc": r_out["cc_m"], "prof": r_out["pc_m"]})
		var elegivel := tipo in ["PV", "PI", "TR", "TQ", "TT"]
		var classe := classe_desnivel(queda_saida, float(p["degrau_max"])) if elegivel else "plano"
		var tq := classe == "tq"
		var degrau := classe == "degrau"
		var plast := bool(p["rede_plastica"])
		var tipo_calc := tipo
		if tq and tipo == "PI":
			tipo_calc = "IQ"
		elif tq and tipo in ["PV", "TR", "TQ", "TT"]:
			tipo_calc = "TT" if plast else "TQ"
		elif degrau and tipo in ["PV", "PI"]:
			tipo_calc = "PD" if tipo == "PV" else "ID"
		elif plast and tipo == "PV" and not degrau:
			tipo_calc = "TR"
		if cc_min == INF:
			cc_min = float(nd["ct"])
		var prof := float(nd["ct"]) - cc_min
		res["nodes"][nid] = {"tipo": tipo_calc, "queda": queda, "queda_entradas": queda_entradas, "queda_saida": queda_saida, "entrada_degrau": entrada_degrau, "degrau": degrau, "tq": tq, "prof": prof, "cc_min": cc_min, "conexoes": conex}
		if tq and r_out != null:
			var rotulo_tq := "PI-TQ" if tipo_calc in ["PI", "IQ"] else ("TQ-PV" if tipo_calc == "TQ" else "TIL-TQ")
			_observar(r_out["obs"], r_out["_detalhes"], "Informação", "Tubo de queda", "Nó %s classificado como %s, com tubo de queda (desnível de %s m)." % [str(nd["nome"]), rotulo_tq, _br(queda, 2)],
				_br(queda, 3) + " m", "Degrau ≤ " + _br(p["degrau_max"], 3) + " m")
			if int(r_out["status"]) == 0:
				r_out["status"] = 1
		if degrau and r_out != null:
			_observar(r_out["obs"], r_out["_detalhes"], "Informação", "Degrau no PV",
				"Nó %s com degrau de %s m entre chegada e saída." % [str(nd["nome"]), _br(queda_saida, 3)],
				_br(queda_saida, 3) + " m", "Degrau máximo = " + _br(p["degrau_max"], 3) + " m")
		# TIL de passagem: peça de DN 100 a 300 (fase 8, áudio do engenheiro: "existe em DN 100,
		# 150 e até 300"). Só avisa: não bloqueia o cálculo.
		if tipo == "TP":
			for c in conex:
				if float(c["d"]) > Db.TIL_PASSAGEM_DN_MAX + 0.5:
					var alvo = r_out if r_out != null else rows.get(_trecho_por_nome(rows, str(c["trecho"])))
					if alvo != null:
						_observar(alvo["obs"], alvo["_detalhes"], "Advertência", "TIL de passagem",
							"Verifique: o TIL de passagem %s aceita até DN %d (trecho %s com DN %d)." % [
							str(nd["nome"]), int(Db.TIL_PASSAGEM_DN_MAX), str(c["trecho"]), int(c["d"])],
							"DN %d mm" % int(c["d"]), "≤ DN %d mm" % int(Db.TIL_PASSAGEM_DN_MAX))
						alvo["status"] = maxi(int(alvo["status"]), 1)
					break
	# observações na ordem dos coletores
	for sq in Net.sequencias(proj):
		for tid in sq["trechos"]:
			if not rows.has(tid):
				continue
			var r: Dictionary = rows[tid]
			for idx in r["obs"].size():
				var detalhe: Dictionary = r["_detalhes"][idx]
				detalhe["tid"] = tid
				detalhe["coletor"] = r["coletor"]
				res["obs"].append([str(r["nome"]), r["obs"][idx], detalhe])
			r.erase("_detalhes")
	for e in res["erros"]:
		res["obs"].push_front(["Rede", e, {"gravidade": "Erro", "tipo": "Validação"}])
	res["ok"] = rows.size() == trs.size()
	var impeditivo := false
	for r in rows.values():
		if int(r["status"]) >= 2:
			impeditivo = true
	# aprovado = calculado sem erro estrutural e sem restrição impeditiva (advertências são permitidas)
	res["aprovado"] = bool(res["ok"]) and not impeditivo
	if not bool(res["ok"]) or impeditivo:
		res["luz"] = "vermelha"
	elif not res["obs"].is_empty():
		res["luz"] = "amarela"
	else:
		res["luz"] = "verde"
	# alertas da rede (trecho isolado / terreno sem caimento / TL no meio): vão para a planilha de
	# observações, mas não mudam o status dos trechos nem a luz, que continua refletindo só a hidráulica
	res["alertas"] = alertas_rede(proj)
	for al in res["alertas"]:
		var trechos_alerta: Array = al.get("trechos", [])
		var identificacao := ", ".join(PackedStringArray(trechos_alerta)) if not trechos_alerta.is_empty() else "Rede"
		res["obs"].append([identificacao, "Alerta: " + str(al["texto"]), {"gravidade": "Atenção", "tipo": "Traçado"}])
	return res


static func _trecho_por_nome(rows: Dictionary, nome: String) -> int:
	for tid in rows.keys():
		if str(rows[tid]["nome"]) == nome:
			return int(tid)
	return -1


static func _avaliar(p: Dictionary, t: Dictionary, dd: float, l: float, ct_m: float, ct_j: float, recob: float,
		up_rows: Array, qd_i: float, qd_f: float, rug: Dictionary, amostras: Array) -> Dictionary:
	var d := dd / 1000.0
	var qi_ls := maxf(qd_i, 0.001)
	var interceptor := eh_interceptor(t)
	var perfil := int(p.get("ajuste_rug", 0))
	var perfil_nbr := perfil in [3, 4]
	var qi_criterio_ls := maxf(qi_ls, Q_MIN_HIDRAULICA_L_S) if (perfil_nbr or interceptor) else qi_ls
	var tensao_alvo := 1.5 if interceptor else (0.6 if perfil == 4 else (1.0 if perfil == 3 else float(p["tensao_min"])))
	var i_nbr := 0.0
	if interceptor and formula_i_interceptor_aplicavel(p, rug):

		i_nbr = 0.00035 * pow(qi_criterio_ls / 1000.0, -0.47)
	elif not interceptor and perfil == 3:
		i_nbr = 0.0055 * pow(qi_criterio_ls, -0.47)
	elif not interceptor and perfil == 4:
		i_nbr = 0.0035 * pow(qi_criterio_ls, -0.47)
	elif not interceptor and is_equal_approx(float(p["tensao_min"]), 1.0):
		i_nbr = 0.0055 * pow(qi_criterio_ls, -0.47)
	var i_configurada := float(p["i_min_constr"])

	var i_override := false if (perfil_nbr or interceptor) else (i_configurada <= 0.00455 + 1e-9)
	var i_piso_configurada := 0.0 if perfil_nbr or interceptor else i_configurada
	var i_tensao_exata := 0.0
	if not perfil_nbr and not interceptor and not i_override:
		i_tensao_exata = i_tensao(qi_ls / 1000.0, d, rug, tensao_alvo)
	var imin := i_configurada if i_override else maxf(i_piso_configurada, _ceil4(maxf(i_nbr, i_tensao_exata)))
	var cc_m: float
	var cc_j: float
	var i: float
	var vred := false
	var causa := "Cotas de fundo fixadas pelo projetista"
	var ajuste_montante := 0.0
	var ajuste_terreno := 0.0
	if bool(t.get("fixa_cotas", false)):
		cc_m = float(t["cc_m"])
		cc_j = float(t["cc_j"])
		i = (cc_m - cc_j) / l
	else:
		var cc_m0 := ct_m - recob - d
		for u in up_rows:
			# alinhamento pela geratriz superior
			cc_m0 = minf(cc_m0, float(u["cc_j"]) + float(u["d"]) / 1000.0 - d)
		ajuste_montante = ct_m - recob - d - cc_m0
		var cc_jmax := ct_j - recob - d
		i = maxf(imin, (cc_m0 - cc_jmax) / l)
		cc_m = cc_m0
		if i > imin:
			causa = "Terreno com compensação de montante" if ajuste_montante > 1e-8 else "Declividade do terreno"
		elif i_override or i_piso_configurada >= imin:
			causa = "Mínima construtiva configurada"
		elif i_tensao_exata > i_nbr:
			causa = "Mínima por tensão trativa"
		else:
			causa = "Mínima pela fórmula normativa"
		# velocidade máxima: reduz a declividade e cria um degrau no nó de montante
		if float(escoamento(qd_f / 1000.0, d, i, rug)["v"]) > float(p["v_max"]) and i > imin:
			var iv := _floor4(i_vmax(qd_f / 1000.0, d, rug, float(p["v_max"])))
			if iv >= imin and iv < i:
				var queda := cc_m0 - (cc_jmax + iv * l)
				queda = maxf(queda, float(p["degrau_min"]))
				cc_m = cc_m0 - queda
				i = maxf(imin, _ceil4((cc_m - cc_jmax) / l))
				vred = true
				causa = "Redução por velocidade máxima e degrau"
		# cotas intermediárias do terreno ao longo do trecho
		var antes_amostras := cc_m
		for a in amostras:
			cc_m = minf(cc_m, float(a[1]) - recob - d + i * float(a[0]))
		ajuste_terreno = antes_amostras - cc_m
		cc_j = cc_m - i * l
	var hf := escoamento(qd_f / 1000.0, d, i, rug)
	var vc := 6.0 * sqrt(G * float(hf["rh"]))
	var lim := YD_MAX
	if float(hf["v"]) > vc:
		lim = 0.5
	var ok_f: bool = bool(hf["ok"]) and float(hf["yd"]) <= lim + 1e-9
	# Lâmina também com a vazão de início de plano quando ela é maior que a de fim
	# (motor 3.2/4.2, pedido de 17/11/2026: "a lâmina não pode dar maior que 75% nunca").
	# Com início ≤ fim a verificação de início nunca é mais restritiva (y/D e v/vc crescem
	# com a vazão), por isso só é feita quando o início é maior: os demais casos ficam idênticos.
	var ok_i := true
	var lim_i := YD_MAX
	var hi := {}
	if qd_i > qd_f + 1e-9:
		hi = escoamento(qd_i / 1000.0, d, i, rug)
		if float(hi["v"]) > 6.0 * sqrt(G * float(hi["rh"])):
			lim_i = 0.5
		ok_i = bool(hi["ok"]) and float(hi["yd"]) <= lim_i + 1e-9
	var ok: bool = i > 0.0 and ok_f and ok_i
	return {"causa": causa, "ajuste_montante": ajuste_montante, "ajuste_terreno": ajuste_terreno,
		"d": dd, "cc_m": cc_m, "cc_j": cc_j, "i": i, "imin": imin, "hf": hf, "vc": vc, "lim": lim, "ok": ok, "vred": vred,
		"ok_f": ok_f, "ok_i": ok_i, "hi": hi, "lim_i": lim_i}


## Menor diâmetro (contínuo, em mm inteiros) que atende ao critério hidráulico; depois o _dim
## arredonda para o DN comercial cadastrado (versão 1.1 do engenheiro).

static func _diametro_formula(p: Dictionary, t: Dictionary, dn_minimo: float, l: float, ct_m: float, ct_j: float,
		recob: float, up_rows: Array, qd_i: float, qd_f: float, rug: Dictionary, amostras: Array) -> Dictionary:
	var d_lo := maxf(dn_minimo, 1.0)
	var esc_lo := _avaliar(p, t, d_lo, l, ct_m, ct_j, recob, up_rows, qd_i, qd_f, rug, amostras)
	if bool(esc_lo["ok"]):
		var d_minimo: float = ceil(d_lo - 1e-9)
		return {"ok": true, "d": d_minimo, "esc": _avaliar(p, t, d_minimo, l, ct_m, ct_j, recob, up_rows, qd_i, qd_f, rug, amostras)}
	var d_hi := maxf(d_lo + 1.0, d_lo * 1.5)
	var esc_hi: Dictionary = {}
	while d_hi <= 100000.0:
		esc_hi = _avaliar(p, t, d_hi, l, ct_m, ct_j, recob, up_rows, qd_i, qd_f, rug, amostras)
		if bool(esc_hi["ok"]):
			break
		d_lo = d_hi
		esc_lo = esc_hi
		d_hi *= 1.5
	if esc_hi.is_empty() or not bool(esc_hi.get("ok", false)):
		return {"ok": false, "d": ceil(d_lo - 1e-9), "esc": esc_lo}
	for _k in 24:
		if d_hi - d_lo <= 0.1:
			break
		var d_mid := (d_lo + d_hi) / 2.0
		var esc_mid := _avaliar(p, t, d_mid, l, ct_m, ct_j, recob, up_rows, qd_i, qd_f, rug, amostras)
		if bool(esc_mid["ok"]):
			d_hi = d_mid
			esc_hi = esc_mid
		else:
			d_lo = d_mid
			esc_lo = esc_mid
	var d_calculado: float = ceil(d_hi - 1e-9)
	var esc_calculado: Dictionary = _avaliar(p, t, d_calculado, l, ct_m, ct_j, recob, up_rows, qd_i, qd_f, rug, amostras)
	return {"ok": bool(esc_calculado["ok"]), "d": d_calculado, "esc": esc_calculado}


static func _observar(obs: Array, detalhes: Array, gravidade: String, tipo: String, texto: String,
		calculado := "", limite := "") -> void:
	obs.append(texto)
	detalhes.append({"gravidade": gravidade, "tipo": tipo, "calculado": calculado, "limite": limite})


static func _dim(p: Dictionary, db: Dictionary, t: Dictionary, ni: Dictionary, nf: Dictionary, l: float,
		up_rows: Array, tx: Array, cota_fn: Callable, q_lig := 0.0) -> Dictionary:
	var obs: Array = []
	var detalhes := []
	var status := 0
	var interceptor := eh_interceptor(t)
	var piso_declividade_configurada := 0.0 if int(p.get("ajuste_rug", 0)) in [3, 4] else float(p["i_min_constr"])
	if interceptor and is_equal_approx(piso_declividade_configurada, 0.00455):
		piso_declividade_configurada = 0.0
	if l <= 0.0:
		_observar(obs, detalhes, "Erro", "Extensão", "Verifique: extensão nula; adotado 1 m.", "0 m", "> 0 m")
		status = 2
		l = 1.0
	# vazões pontuais do nó + contribuição de ligações/bacias atribuídas a este trecho
	var qp_i := float(ni.get("qp_i", 0.0)) + q_lig
	var qp_f := float(ni.get("qp_f", 0.0)) + q_lig
	var qm_i := 0.0
	var qm_f := 0.0
	var d_up := 0.0
	for u in up_rows:
		qm_i += float(u["qj_i"])
		qm_f += float(u["qj_f"])
		d_up = maxf(d_up, float(u["d"]))
	var ctr_i := float(tx[0]) * l
	var ctr_f := float(tx[1]) * l
	var qj_i := qm_i + qp_i + ctr_i
	var qj_f := qm_f + qp_f + ctr_f


	var qmin_hid_l_s := float(p.get("q_min", Q_MIN_HIDRAULICA_L_S))
	var qd_i := maxf(qj_i, qmin_hid_l_s)
	if int(p.get("ajuste_rug", 0)) in [3, 4] or eh_interceptor(t):
		qd_i = maxf(qd_i, Q_MIN_HIDRAULICA_L_S)
	var qd_f := maxf(qj_f, qmin_hid_l_s)
	var mrow := Db.material(db, str(t.get("material", "")))
	var mat := str(mrow["nome"])
	var rug := {"metodo": int(p["metodo"]), "n": float(mrow["n"]), "k": float(mrow["k"]), "ajuste": int(p["ajuste_rug"])}
	if interceptor:


		rug["metodo"] = 0
		rug["n"] = 0.013
		rug["ajuste"] = 3
	var recob := float(t.get("recob", 0.0))
	if recob <= 0.0:
		recob = float(p["recob_min"])
	var pmax := float(t.get("pmax", 0.0))
	if pmax <= 0.0:
		pmax = float(p["prof_max"])
	var ct_m := float(ni["ct"])
	var ct_j := float(nf["ct"])
	var amostras: Array = []
	var crit := _crit(t, p)
	if crit != 0 and l > 15.0 and cota_fn.is_valid():
		var nseg := int(ceil(l / 10.0))
		for s in range(1, nseg):
			var f := float(s) / nseg
			var w := Net.pos(ni).lerp(Net.pos(nf), f)
			var z: float = cota_fn.call(w, crit)
			if not is_nan(z):
				amostras.append([l * f, z])
	var dn_minimo := maxf(float(p["d_min"]), d_up)
	var d: float
	var esc: Dictionary
	if bool(t.get("fixa_d", false)) and float(t.get("d", 0.0)) > 0.0:
		var d_fixo := float(t["d"])
		d = maxf(ceil(d_fixo), ceil(dn_minimo))
		esc = _avaliar(p, t, d, l, ct_m, ct_j, recob, up_rows, qd_i, qd_f, rug, amostras)
		if d > d_fixo + 1e-6:
			_observar(obs, detalhes, "Atenção", "Diâmetro", "O diâmetro fixado (DN %s mm) foi elevado para DN %s mm para respeitar o DN mínimo do projeto e não reduzir em relação ao trecho de montante." % [_br(d_fixo, 2), _br(d, 2)], _br(d, 0) + " mm", "≥ " + _br(dn_minimo, 2) + " mm")
	else:
		var busca := _diametro_formula(p, t, dn_minimo, l, ct_m, ct_j, recob, up_rows, qd_i, qd_f, rug, amostras)
		d = float(busca["d"])
		esc = busca["esc"]
		if not bool(busca["ok"]):
			_observar(obs, detalhes, "Erro", "Diâmetro", "Verifique: não foi possível encontrar diâmetro que atenda ao critério hidráulico até 100.000 mm; mantido o menor diâmetro calculado dentro do limite de busca.", "", "≤ 100.000 mm")
			status = 2
		var cadastrado := false
		for dn_comercial in Db.diametros(db, mat):
			var dn := float(dn_comercial)


			if dn >= d - 1e-6:
				d = dn
				esc = _avaliar(p, t, d, l, ct_m, ct_j, recob, up_rows, qd_i, qd_f, rug, amostras)
				cadastrado = true
				break
		if not cadastrado:
			_observar(obs, detalhes, "Atenção", "Cadastro", "DN calculado: %s mm. Esse diâmetro não está cadastrado para o material %s; mantido o diâmetro calculado. Cadastre o DN no banco ou selecione um material que possua esse DN e dimensione novamente." % [_br(d, 0), mat], _br(d, 0) + " mm")
	var i: float = esc["i"]
	var cc_m: float = esc["cc_m"]
	var cc_j: float = esc["cc_j"]
	var hf: Dictionary = esc["hf"]
	var hi := escoamento(qd_i / 1000.0, d / 1000.0, i, rug)
	for fase in ["início", "fim"]:
		var h: Dictionary = hi if fase == "início" else hf
		if not h.get("convergiu", true):
			_observar(obs, detalhes, "Advertência", "Rugosidade", "Ajuste de rugosidade sem convergência no %s de plano após %d iterações. Confira o resultado." % [fase, h["iteracoes"]], str(h["iteracoes"]) + " iterações", "Δ relativo ≤ 0,2%")
			status = maxi(status, 1)
	var sigma := GAMMA * float(hi["rh"]) * i
	var pc_m := ct_m - cc_m
	var pc_j := ct_j - cc_j
	var rec_m := pc_m - d / 1000.0
	var rec_j := pc_j - d / 1000.0
	if bool(t.get("fixa_cotas", false)):
		_observar(obs, detalhes, "Informação", "Cotas fixas", "Cotas de fundo fixadas manualmente: montante %s m e jusante %s m." % [_br(cc_m, 3), _br(cc_j, 3)])
	if bool(t.get("fixa_d", false)) and float(t.get("d", 0.0)) > 0.0 and absf(float(t["d"]) - d) < 0.5:
		_observar(obs, detalhes, "Informação", "Diâmetro fixo", "Diâmetro fixado manualmente: DN %s mm." % _br(float(t["d"]), 0), _br(d, 2) + " mm")
	if i <= 0.0:
		_observar(obs, detalhes, "Erro", "Declividade", "Verifique: declividade do trecho nula ou negativa.", _br(i, 6) + " m/m", "> 0 m/m")
		status = 2
	elif i < piso_declividade_configurada - 1e-9:
		_observar(obs, detalhes, "Advertência", "Declividade", "Declividade adotada de %s m/m menor que o mínimo configurado de %s m/m." % [_br(i, 5), _br(piso_declividade_configurada, 5)], _br(i, 6) + " m/m", "≥ " + _br(piso_declividade_configurada, 6) + " m/m")
		status = maxi(status, 1)
	if not bool(esc["ok_f"]) and i > 0.0:
		_observar(obs, detalhes, "Erro", "Lâmina Y/D", "Verifique: lâmina final y/D = %s maior que o limite de %s." % [_br(float(hf["yd"]), 2), _br(float(esc["lim"]), 2)], _br(hf["yd"], 4), "≤ " + _br(esc["lim"], 4))
		status = 2
	if not bool(esc["ok_i"]) and i > 0.0:
		_observar(obs, detalhes, "Erro", "Lâmina Y/D", "Verifique: lâmina inicial y/D = %s maior que o limite de %s (vazão de início maior que a de fim)." % [
			_br(float(esc["hi"]["yd"]), 2), _br(float(esc["lim_i"]), 2)], _br(esc["hi"]["yd"], 4), "≤ " + _br(esc["lim_i"], 4))
		status = 2
	var tensao_min_aplicada := 1.5 if interceptor else (0.6 if int(p.get("ajuste_rug", 0)) == 4 else (1.0 if int(p.get("ajuste_rug", 0)) == 3 else float(p["tensao_min"])))
	if sigma < tensao_min_aplicada:
		if interceptor:
			_observar(obs, detalhes, "Advertência", "Tensão trativa", "Não atende à tensão trativa mínima do interceptor: arraste calculado %s Pa; mínimo exigido %s Pa." % [
				_br(sigma, 3), _br(tensao_min_aplicada, 3)], _br(sigma, 5) + " Pa", "≥ " + _br(tensao_min_aplicada, 5) + " Pa")
		else:
			_observar(obs, detalhes, "Advertência", "Tensão trativa", "Não atende à tensão trativa mínima de norma: arraste calculado %s Pa; mínimo exigido %s Pa." % [
				_br(sigma, 3), _br(tensao_min_aplicada, 3)], _br(sigma, 5) + " Pa", "≥ " + _br(tensao_min_aplicada, 5) + " Pa")
		status = maxi(status, 1)
	var qmin_norm_l_s := Q_MIN_HIDRAULICA_L_S
	var qi_hid_l_s := qd_i
	var qf_hid_l_s := qd_f
	if qi_hid_l_s < qmin_norm_l_s - 1e-6 or qf_hid_l_s < qmin_norm_l_s - 1e-6:
		_observar(obs, detalhes, "Advertência", "Vazão mínima", "Não atende à vazão mínima de norma (1,5 L/s): vazões hidráulicas Qi=%s e Qf=%s L/s." % [
			_br(qi_hid_l_s, 3), _br(qf_hid_l_s, 3)], _br(minf(qi_hid_l_s, qf_hid_l_s), 3) + " L/s", "≥ " + _br(qmin_norm_l_s, 3) + " L/s")
		status = maxi(status, 1)
	var qi_norm_l_s := maxf(float(qj_i), qmin_norm_l_s)
	var qi_verif_l_s := maxf(qi_hid_l_s, qmin_norm_l_s)
	var imin_norma := i_min_interceptor(qi_verif_l_s, d / 1000.0, rug, p) if interceptor else (0.0035 * pow(qi_norm_l_s, -0.47) if int(p.get("ajuste_rug", 0)) == 4 else 0.0055 * pow(qi_norm_l_s, -0.47))
	if i < imin_norma - 1e-9:
		if interceptor:
			_observar(obs, detalhes, "Advertência", "Declividade", "Não atende à declividade mínima do interceptor (ABNT NBR 12207:2016): I=%s m/m; para Qi de %s L/s, Imin=%s m/m." % [
				_br(i, 5), _br(qi_verif_l_s, 3), _br(imin_norma, 5)], _br(i, 6) + " m/m", "≥ " + _br(imin_norma, 6) + " m/m")
		else:
			var norma := "NBR 14486" if int(p.get("ajuste_rug", 0)) == 4 else "NBR 9649"
			_observar(obs, detalhes, "Advertência", "Declividade", "Não atende à declividade mínima da %s: I=%s m/m; para Qi de norma (%s L/s), Imin=%s m/m." % [
				norma, _br(i, 5), _br(qi_norm_l_s, 3), _br(imin_norma, 5)], _br(i, 6) + " m/m", "≥ " + _br(imin_norma, 6) + " m/m")
		status = maxi(status, 1)
	if float(hf["v"]) > float(p["v_max"]) + 1e-6:
		_observar(obs, detalhes, "Advertência", "Velocidade", "Verifique: velocidade final de %s m/s maior que a máxima." % _br(float(hf["v"]), 2), _br(hf["v"], 3) + " m/s", "≤ " + _br(p["v_max"], 3) + " m/s")
		status = maxi(status, 1)
	if float(esc["lim"]) < YD_MAX and bool(esc["ok"]):
		_observar(obs, detalhes, "Atenção", "Velocidade crítica", "Velocidade final maior que a crítica: lâmina limitada a 50%.", _br(hf["yd"], 4), "Y/D ≤ " + _br(esc["lim"], 4))
		status = maxi(status, 1)
	if float(esc["lim_i"]) < YD_MAX and bool(esc["ok"]):
		_observar(obs, detalhes, "Atenção", "Velocidade crítica", "Velocidade inicial maior que a crítica: lâmina limitada a 50%.", _br(esc["hi"]["yd"], 4), "Y/D ≤ " + _br(esc["lim_i"], 4))
		status = maxi(status, 1)
	if pc_m > pmax + 1e-6:
		_observar(obs, detalhes, "Advertência", "Prof. montante", "Verifique: Prof. a montante é maior que prof. máxima", _br(pc_m, 3) + " m", "≤ " + _br(pmax, 3) + " m")
		status = maxi(status, 1)
	if pc_j > pmax + 1e-6:
		_observar(obs, detalhes, "Advertência", "Prof. jusante", "Verifique: Prof. de jusante é maior que prof. máxima", _br(pc_j, 3) + " m", "≤ " + _br(pmax, 3) + " m")
		status = maxi(status, 1)
	if rec_m < recob - 0.005 or rec_j < recob - 0.005:
		_observar(obs, detalhes, "Advertência", "Recobrimento", "Verifique: recobrimento menor que o mínimo (%s m)." % _br(recob, 2), _br(minf(rec_m, rec_j), 3) + " m", "≥ " + _br(recob, 3) + " m")
		status = maxi(status, 1)
	if l > float(p["dist_max_pv"]) + 1e-6:
		_observar(obs, detalhes, "Advertência", "Extensão", "Verifique: Compr. do trecho maior que dist. máx. entre PV's", _br(l, 3) + " m", "≤ " + _br(p["dist_max_pv"], 3) + " m")
		status = maxi(status, 1)
	if not bool(ni.get("ct_ok", true)) or not bool(nf.get("ct_ok", true)):
		_observar(obs, detalhes, "Atenção", "Cota do terreno", "Verifique: cota de terreno não confirmada em um dos nós.")
		status = maxi(status, 1)
	var pvala_m := pc_m + BERCO
	var pvala_j := pc_j + BERCO
	var esc_nome := str(t.get("escoramento", ""))
	if bool(p["escoramento_auto"]):
		esc_nome = Db.escoramento_por_prof(db, (pvala_m + pvala_j) / 2.0)
	var larg := Db.largura_vala(db, mat, d, maxf(pvala_m, pvala_j), esc_nome)
	return {
		"id": int(t["id"]), "nome": str(t["nome"]), "coletor": str(t.get("coletor", "")),
		"ni": int(ni["id"]), "nf": int(nf["id"]), "pv_i": str(ni["nome"]), "pv_f": str(nf["nome"]),
		"L": l, "material": mat, "txi": float(tx[0]) * 1000.0, "txf": float(tx[1]) * 1000.0,
		"ctr_i": ctr_i, "ctr_f": ctr_f, "qp_i": qp_i, "qp_f": qp_f,
		"q_lig": q_lig, "qm_i": qm_i, "qm_f": qm_f, "qj_i": qj_i, "qj_f": qj_f, "qd_i": qd_i, "qd_f": qd_f,
		"d": d, "i": i, "imin": float(esc["imin"]), "ct_m": ct_m, "ct_j": ct_j, "cc_m": cc_m, "cc_j": cc_j,
		"rec_m": rec_m, "rec_j": rec_j, "pc_m": pc_m, "pc_j": pc_j, "pvala_m": pvala_m, "pvala_j": pvala_j,
		"yd_i": float(hi["yd"]), "yd_f": float(hf["yd"]), "v_i": float(hi["v"]), "v_f": float(hf["v"]),
		"vc": float(esc["vc"]), "sigma": sigma, "tensao_min_aplicada": tensao_min_aplicada,
		"amostras_ct": amostras, "causa": esc.causa, "ajuste_montante": esc.ajuste_montante, "ajuste_terreno": esc.ajuste_terreno,
		"imin_verificacao": imin_norma, "rec_exigido": recob, "prof_limite": pmax,
		"rug_iter_i": hi.get("iteracoes", 0), "rug_iter_f": hf.get("iteracoes", 0),
		"rug_conv_i": hi.get("convergiu"), "rug_conv_f": hf.get("convergiu"),
		"rug_i": float(hi["rug"]), "rug_f": float(hf["rug"]),
		"lim": float(esc["lim"]), "larg": larg, "esc": esc_nome, "vred": bool(esc["vred"]),
		"superficie": str(t.get("superficie", "")), "aterro": bool(t.get("aterro", false)),
		"situacao": str(t.get("situacao", "")), "status": status, "obs": obs, "_detalhes": detalhes,
	}


# ------------------------------------------------------------------ quantitativos e orçamento

static func orcamento(proj: Dictionary, db: Dictionary, res: Dictionary) -> Dictionary:
	var p: Dictionary = proj["params"]
	var rows: Dictionary = res.get("rows", {})
	var tubos := {}
	var tubos_ord: Array = []
	var pav := {}
	var escor := {}
	var vol := [0.0, 0.0, 0.0, 0.0]
	var reaterro := 0.0
	var faixas := [0.0, 2.0, 4.0, 6.0, 1e9]
	for r in rows.values():
		var chave := "%s|%d" % [r["material"], int(r["d"])]
		if not tubos.has(chave):
			tubos[chave] = 0.0
			tubos_ord.append(chave)
		tubos[chave] = float(tubos[chave]) + float(r["L"])
		var l := float(r["L"])
		var w := float(r["larg"])
		var h1 := float(r["pvala_m"])
		var h2 := float(r["pvala_j"])
		var sup := str(r["superficie"])
		pav[sup] = float(pav.get(sup, 0.0)) + w * l
		var en := str(r["esc"])
		escor[en] = float(escor.get(en, 0.0)) + 2.0 * (h1 + h2) / 2.0 * l
		var nseg := 20
		var dx := l / nseg
		for s in nseg:
			var h := lerpf(h1, h2, (s + 0.5) / nseg)
			for k in 4:
				vol[k] += w * dx * clampf(h - float(faixas[k]), 0.0, float(faixas[k + 1]) - float(faixas[k]))
		var escav := w * l * (h1 + h2) / 2.0
		var dm := float(r["d"]) / 1000.0
		var reat := maxf(escav - PI * dm * dm / 4.0 * l, 0.0)
		if bool(r["aterro"]):
			reat *= 1.30
		reaterro += reat
	var pvs := {}
	var pvs_ord: Array = []
	var queda_total := 0.0
	var aces := {}
	var plast := bool(p["rede_plastica"])
	var lig := Net.ligacoes(proj)
	for nid in res.get("nodes", {}).keys():
		var nr: Dictionary = res["nodes"][nid]
		var sig := str(nr["tipo"])
		if not pvs.has(sig):
			pvs[sig] = [0, 0.0]
			pvs_ord.append(sig)
		pvs[sig][0] += 1
		pvs[sig][1] += float(nr["prof"])
		if bool(nr["tq"]):
			queda_total += float(nr["queda"])
		var out_r = null
		for tid in lig["out"].get(nid, []):
			if rows.has(tid):
				out_r = rows[tid]
		if out_r == null:
			continue
		if bool(nr["tq"]):
			var d_tq := float(out_r["d"])
			for a in db.get("acessorios", []):
				if str(a.get("uso", "")) == "Tubo de queda" and absf(float(a.get("d", 0.0)) - d_tq) < 0.5:
					aces[str(a["nome"])] = int(aces.get(str(a["nome"]), 0)) + 1
		if not plast:
			continue
		if sig == "TL":
			for a in db["acessorios"]:
				if str(a["uso"]) == "Terminal de limpeza" and absf(float(a["d"]) - float(out_r["d"])) < 0.5:
					aces[str(a["nome"])] = int(aces.get(str(a["nome"]), 0)) + 1
	var linhas: Array = []
	var total := 0.0
	linhas.append({"tipo": "sec", "desc": "Tubulações — fornecimento e assentamento"})
	for chave in tubos_ord:
		var partes: PackedStringArray = str(chave).split("|")
		var tb := Db.tubo(db, partes[0], float(partes[1]))
		var c1 := float(tb.get("fornecimento", 0.0))
		var c2 := float(tb.get("assentamento", 0.0))
		var q := float(tubos[chave])
		var desc_tubo := "%s DN %s mm" % [partes[0], partes[1]]
		var tot_forn := q * c1
		total += tot_forn
		var desc_fornecimento := "Fornecimento de tubo - " + desc_tubo
		if str(tb.get("sinapi_fornecimento", tb.get("sinapi", ""))).is_empty() and c1 <= 0.0:
			desc_fornecimento += " (sem composição SINAPI equivalente; preço pendente)"
		linhas.append({"tipo": "item", "codigo": str(tb.get("sinapi_fornecimento", tb.get("sinapi", ""))),
			"desc": desc_fornecimento, "q": q, "un": "m", "unit": c1, "total": tot_forn})
		var tot_assent := q * c2
		total += tot_assent
		linhas.append({"tipo": "item", "codigo": str(tb.get("sinapi_assentamento", "")),
			"desc": "Assentamento de tubo - " + desc_tubo, "q": q, "un": "m", "unit": c2, "total": tot_assent})
	linhas.append({"tipo": "vazio"})
	linhas.append({"tipo": "sec", "desc": "Pocos de visita e estruturas"})
	pvs_ord.sort()
	for sig in pvs_ord:
		var pr := Db.pv(db, sig)
		var c2 := float(pr["custo"])
		var tot := c2 * float(pvs[sig][1])
		total += tot
		linhas.append({"tipo": "item", "desc": "%s (%s) - %d unidades" % [pr["nome"], pr["sigla_imp"], int(pvs[sig][0])],
			"q": float(pvs[sig][1]), "un": "m", "unidades": int(pvs[sig][0]), "c2": c2, "total": tot})
	if queda_total > 0.0:
		linhas.append({"tipo": "item", "desc": "Comprimento dos trechos de queda", "q": queda_total, "un": "m"})
	linhas.append({"tipo": "vazio"})
	linhas.append({"tipo": "sec", "desc": "Reconstituicao de pavimentos"})
	for sup in pav.keys():
		var pr := Db.linha(db, "pavimentos", sup)
		var c1 := float(pr.get("retirada", 0.0))
		var c2 := float(pr.get("colocacao", 0.0))
		var tot := float(pav[sup]) * (c1 + c2)
		total += tot
		linhas.append({"tipo": "item", "desc": sup, "q": float(pav[sup]), "un": "m²", "c1": c1, "c2": c2, "total": tot})
	linhas.append({"tipo": "vazio"})
	linhas.append({"tipo": "sec", "desc": "Escoramento de valas"})
	for en in escor.keys():
		var c2 := float(Db.linha(db, "escoramentos", en).get("custo", 0.0))
		var tot := float(escor[en]) * c2
		total += tot
		linhas.append({"tipo": "item", "desc": en, "q": float(escor[en]), "un": "m²", "c2": c2, "total": tot})
	if not aces.is_empty():
		linhas.append({"tipo": "vazio"})
		linhas.append({"tipo": "sec", "desc": "Acessorios e conexoes"})
		for an in aces.keys():
			var c2 := float(Db.linha(db, "acessorios", an).get("custo", 0.0))
			var tot := c2 * int(aces[an])
			total += tot
			var desc: String = an + (" (informar preço no banco de dados)" if c2 <= 0.0 else "")
			linhas.append({"tipo": "item", "desc": desc, "q": float(aces[an]), "un": "un", "c2": c2, "total": tot, "dec": 0})
	linhas.append({"tipo": "vazio"})
	linhas.append({"tipo": "total", "desc": "", "c2": "Total:", "total": total})
	linhas.append({"tipo": "vazio"})
	linhas.append({"tipo": "sec", "desc": "Resumo de quantitativos - volumes"})
	var rot := ["0 a 2 m", "2 a 4 m", "4 a 6 m", "Acima de 6 m"]
	var vt := 0.0
	for k in 4:
		vt += vol[k]
		linhas.append({"tipo": "item", "desc": rot[k], "q": vol[k], "un": "m³"})
	linhas.append({"tipo": "item", "desc": "Volume total", "q": vt, "un": "m³"})
	linhas.append({"tipo": "vazio"})
	linhas.append({"tipo": "item", "desc": "Volume de reaterro", "q": reaterro, "un": "m³"})
	var resumo: Array = []
	var secao := ""
	var subtotal := 0.0
	for linha in linhas:
		if str(linha.get("tipo", "")) == "sec":
			if not secao.is_empty() and subtotal > 0.0:
				resumo.append({"tipo": "item", "desc": secao, "total": subtotal, "percentual": subtotal / total * 100.0 if total > 0.0 else 0.0})
			secao = str(linha.get("desc", ""))
			subtotal = 0.0
		elif str(linha.get("tipo", "")) == "item":
			subtotal += float(linha.get("total", 0.0))
	if not secao.is_empty() and subtotal > 0.0:
		resumo.append({"tipo": "item", "desc": secao, "total": subtotal, "percentual": subtotal / total * 100.0 if total > 0.0 else 0.0})
	resumo.append({"tipo": "total", "desc": "VALOR TOTAL DO ORÇAMENTO", "total": total, "percentual": 100.0 if total > 0.0 else 0.0})
	return {"linhas": linhas, "resumo": resumo, "total": total, "escavacao": vt, "reaterro": reaterro}


static func _br(v: float, dec: int) -> String:
	return (("%." + str(dec) + "f") % v).replace(".", ",")
