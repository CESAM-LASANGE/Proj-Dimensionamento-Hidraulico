extends RefCounted

const Net = preload("res://net.gd")
const Calc = preload("res://calc.gd")
const Db = preload("res://db.gd")



static func preparar(proj: Dictionary, acao: String, ids: Array, nos: Array, campos := {}) -> Dictionary:
	var sim := proj.duplicate()
	for chave in ["nodes", "trechos", "ligacoes", "bacias"]:
		sim[chave] = proj.get(chave, []).duplicate(true)
	var tm := Net.trecho_map(sim)
	var ts := []
	for id in ids:
		if not tm.has(id):
			return {"erro": "Seleção desatualizada."}
		ts.append(tm[id])
	var msg := ""
	match acao:
		"lote":
			if ts.is_empty() or campos.is_empty():
				return {"erro": "Marque os trechos e pelo menos uma propriedade."}
			var total := 0
			for t in ts:
				var anterior: Dictionary = t.duplicate()
				t.merge(campos, true)
				if t == anterior:
					continue
				if int(proj.params.get("ajuste_rug", 0)) == 4 and campos.has("material") and not Db.material_pvc(str(t.material)):
					return {"erro": "O trecho %s exige PVC no perfil NBR 14486." % t.nome}
				total += 1
			if total == 0:
				return {"erro": "Os trechos já possuem os valores indicados."}
			msg = "1 trecho alterado." if total == 1 else "%d trechos alterados." % total
		"inverter":
			if ts.is_empty():
				return {"erro": "Marque os trechos a inverter."}
			var nm := Net.node_map(sim)
			var conversoes := []
			for t in ts:
				if t.fixa_cotas:
					return {"erro": "Libere as cotas fixas de %s antes de inverter." % t.nome}
				var ini := int(t.ni)
				t.ni = t.nf
				t.nf = ini
				var cc := float(t.cc_m)
				t.cc_m = t.cc_j
				t.cc_j = cc
				if nm[ini].tipo in ["TP", "TL"]:
					conversoes.append(str(nm[ini].nome))
					Net.definir_tipo_no(nm[ini], "PV")
			var lig := Net.ligacoes(sim)
			for n in nm.keys():
				if lig.inc[n].size() > 3 or (lig.inc[n].size() > 1 and lig.out[n].is_empty()):
					return {"erro": "A inversão criaria uma confluência sem saída ou mais de três entradas no nó %s." % nm[n].nome}
			var erros := Calc.validar_rede(sim)
			if not erros.is_empty():
				return {"erro": str(erros[0])}
			msg = "Inverter o sentido de %d trecho%s." % [ts.size(), "" if ts.size() == 1 else "s"]
			if not conversoes.is_empty():
				msg += "\nConverter em PV os nós que passarão a receber fluxo: " + ", ".join(conversoes)
		"unir":
			if ts.size() != 2:
				return {"erro": "Marque dois trechos consecutivos."}
			if ts[1].nf == ts[0].ni:
				ts.reverse()
			var a: Dictionary = ts[0]
			var b: Dictionary = ts[1]
			var nm := Net.node_map(sim)
			var lig := Net.ligacoes(sim)
			if a.nf != b.ni or a.ni == b.nf or lig.inc[a.nf].size() != 1 or lig.out[a.nf].size() != 1:
				return {"erro": "Selecione uma sequência contínua sem ramificação no nó intermediário."}
			var n: Dictionary = nm[a.nf]
			if n.qp_i != 0 or n.qp_f != 0 or n.tipo not in ["PV", "TP", "TR", "TIL"]:
				return {"erro": "O nó intermediário possui contribuição ou dispositivo especial."}
			if a.fixa_cotas or b.fixa_cotas or (a.fixa_d and a.d != b.d):
				return {"erro": "Confira os diâmetros e as cotas fixadas antes de unir."}
			for chave in ["coletor", "material", "situacao", "superficie", "escoramento", "aterro", "recob", "pmax", "crit", "fixa_d"]:
				if a.get(chave) != b.get(chave):
					return {"erro": "Propriedade incompatível: " + chave}
			var soma := Net.comprimento(nm, a) + Net.comprimento(nm, b)
			if a.ext_fix > 0 or b.ext_fix > 0:
				a.ext_fix = soma
			a.nf = b.nf
			a.cc_j = b.cc_j
			var nova := Net.comprimento(nm, a)
			if nova <= 0:
				return {"erro": "Os extremos coincidem."}
			for reg in sim.ligacoes:
				if int(reg.get("trecho", -1)) == int(b.id):
					reg.trecho = a.id
					reg.trecho_nome = a.nome
			for bac in sim.bacias:
				if str(bac.get("trecho_saida", "")) == str(b.nome):
					bac.trecho_saida = a.nome
			sim.nodes.erase(n)
			sim.trechos.erase(b)
			msg = "Unir %s e %s em %s e remover o nó %s.\nExtensão anterior %.3f m • nova %.3f m." % [a.nome, b.nome, a.nome, n.nome, soma, nova]
		"alinhar":
			var cadeia := _cadeia(sim, ts, nos)
			if cadeia.size() < 3:
				return {"erro": "Marque pelo menos três nós consecutivos ou dois trechos de uma sequência sem ramificações."}
			var a: Dictionary = cadeia.front()
			var b: Dictionary = cadeia.back()
			var dx := float(b.e) - float(a.e)
			var dy := float(b.n) - float(a.n)
			var l2 := dx * dx + dy * dy
			if l2 < 0.0001:
				return {"erro": "Extremos coincidentes."}
			var ultimo := 0.0
			var mudancas := 0
			for n in cadeia.slice(1, -1):
				var f: float = ((float(n.e) - a.e) * dx + (float(n.n) - a.n) * dy) / l2
				if f <= ultimo or f >= 1.0:
					return {"erro": "A projeção sobre o eixo inverteria ou sobreporia nós."}
				ultimo = f
				var x := float(a.e) + f * dx
				var y := float(a.n) + f * dy
				if absf(x - n.e) + absf(y - n.n) > 1e-5:
					n.e = x
					n.n = y
					n.ct_ok = false
					mudancas += 1
			if mudancas == 0:
				return {"erro": "Os nós já estão alinhados."}
			msg = "Projetar %d nó(s) no eixo entre %s e %s. Confira as cotas dos nós movidos antes de recalcular." % [mudancas, a.nome, b.nome]
		_:
			return {"erro": "Edição desconhecida."}
	return {"dados": sim, "mensagem": msg}


static func _cadeia(sim: Dictionary, ts: Array, nos: Array) -> Array:
	if ts.is_empty():
		for t in sim.trechos:
			if t.ni in nos and t.nf in nos:
				ts.append(t)
		if ts.size() + 1 != nos.size():
			return []
	var prox := {}
	var chegada := {}
	for t in ts:
		if prox.has(t.ni) or chegada.has(t.nf):
			return []
		prox[t.ni] = t.nf
		chegada[t.nf] = true
	var nm := Net.node_map(sim)
	var lig := Net.ligacoes(sim)
	for inicio in prox:
		if chegada.has(inicio):
			continue
		var cadeia := [nm[inicio]]
		var atual := int(inicio)
		while prox.has(atual):
			atual = prox[atual]
			if prox.has(atual) and (lig.inc[atual].size() != 1 or lig.out[atual].size() != 1):
				return []
			cadeia.append(nm[atual])
		return cadeia if cadeia.size() == ts.size() + 1 else []
	return []
