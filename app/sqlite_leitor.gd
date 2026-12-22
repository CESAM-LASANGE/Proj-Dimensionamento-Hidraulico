extends RefCounted




var erro := ""
var dados := PackedByteArray()
var pagina := 0
var util := 0
var quantidade := 0


func abrir(path: String) -> bool:
	erro = ""
	for sufixo in ["-wal", "-journal"]:
		if FileAccess.file_exists(path + sufixo):
			var pendente := FileAccess.open(path + sufixo, FileAccess.READ)
			if pendente != null and pendente.get_length() > 0:
				erro = "O GeoPackage tem uma transação pendente. Feche o arquivo no QGIS ou outro programa e tente novamente."
				return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		erro = "Não foi possível ler o arquivo (%s)." % error_string(FileAccess.get_open_error())
		return false
	dados = f.get_buffer(f.get_length())
	f.close()
	if dados.size() < 100 or dados.slice(0, 15) != "SQLite format 3".to_ascii_buffer() or dados[15] != 0:
		erro = "O arquivo não é um banco SQLite/GeoPackage válido."
		return false
	pagina = _be(dados, 16, 2)
	if pagina == 1:
		pagina = 65536
	if pagina < 512 or pagina > 65536 or (pagina & (pagina - 1)) != 0 or dados.size() % pagina != 0:
		erro = "GeoPackage incompleto ou com tamanho de página inválido."
		return false
	util = pagina - int(dados[20])
	@warning_ignore("integer_division")
	quantidade = dados.size() / pagina
	if util < 480 or _be(dados, 56, 4) != 1:
		erro = "A codificação ou o formato deste GeoPackage não é suportado (necessário UTF-8)."
		return false
	return true


static func _be(b: PackedByteArray, pos: int, n: int) -> int:
	var v := 0
	for i in n:
		v = (v << 8) | int(b[pos + i])
	return v


func _varint(b: PackedByteArray, pos: int, limite: int) -> Array:
	var v := 0
	for i in 9:
		if pos >= limite:
			erro = "GeoPackage incompleto: inteiro truncado."
			return [0, pos]
		var c := int(b[pos])
		pos += 1
		if i == 8:
			return [(v << 8) | c, pos]
		v = (v << 7) | (c & 127)
		if c < 128:
			return [v, pos]
	return [v, pos]


func _registro(b: PackedByteArray) -> Array:
	var h := _varint(b, 0, b.size())
	var fim := int(h[0])
	var pos := int(h[1])
	if erro != "" or fim < pos or fim > b.size():
		erro = "Registro inválido no GeoPackage."
		return []
	var corpo := fim
	var out: Array = []
	while pos < fim:
		var t := _varint(b, pos, fim)
		pos = int(t[1])
		var tipo := int(t[0])
		if erro != "" or tipo < 0 or tipo in [10, 11]:
			erro = "Tipo de campo inválido no GeoPackage."
			return []
		var n := 0
		if tipo <= 9:
			n = int([0, 1, 2, 3, 4, 6, 8, 8, 0, 0][tipo])
		else:
			@warning_ignore("integer_division")
			n = (tipo - 12) / 2
		if n > b.size() - corpo:
			erro = "Registro truncado no GeoPackage."
			return []
		var v = null
		if tipo in [8, 9]:
			v = tipo - 8
		elif tipo >= 1 and tipo <= 6:
			v = _be(b, corpo, n)
			if n < 8 and b[corpo] >= 128:
				v -= 1 << (n * 8)
		elif tipo == 7:
			var num := b.slice(corpo, corpo + 8)
			num.reverse()
			v = num.decode_double(0)
		elif tipo >= 12:
			var valor := b.slice(corpo, corpo + n)
			v = valor.get_string_from_utf8() if tipo % 2 == 1 else valor
		out.append(v)
		corpo += n
	return out


func _payload(pos: int, tamanho: int, fim: int) -> PackedByteArray:
	if tamanho < 0 or tamanho > dados.size():
		erro = "Tamanho de registro inválido no GeoPackage."
		return PackedByteArray()
	var local := tamanho
	if tamanho > util - 35:
		@warning_ignore("integer_division")
		var minimo := ((util - 12) * 32 / 255) - 23
		var k := minimo + ((tamanho - minimo) % (util - 4))
		local = k if k <= util - 35 else minimo
	if pos + local + (4 if local < tamanho else 0) > fim:
		erro = "Célula truncada no GeoPackage."
		return PackedByteArray()
	var out := dados.slice(pos, pos + local)
	if local == tamanho:
		return out
	var prox := _be(dados, pos + local, 4)
	var visitadas := {}
	while out.size() < tamanho:
		if prox < 1 or prox > quantidade or visitadas.has(prox):
			erro = "Páginas de transbordo inválidas no GeoPackage."
			return PackedByteArray()
		visitadas[prox] = true
		var inicio := (prox - 1) * pagina
		var n := mini(tamanho - out.size(), util - 4)
		out.append_array(dados.slice(inicio + 4, inicio + 4 + n))
		prox = _be(dados, inicio, 4)
	return out



func tabela(raiz: int) -> Array:
	var out: Array = []
	var pendentes: Array = [raiz]
	var visitadas := {}
	while not pendentes.is_empty() and erro == "":
		var pg := int(pendentes.pop_back())
		if pg < 1 or pg > quantidade or visitadas.has(pg):
			erro = "Árvore de tabelas inválida no GeoPackage."
			break
		visitadas[pg] = true
		var base := (pg - 1) * pagina
		var inicio := base + (100 if pg == 1 else 0)
		var fim := base + util
		var tipo := int(dados[inicio])
		var hdr := 12 if tipo == 5 else 8
		var n := _be(dados, inicio + 3, 2)
		if not tipo in [5, 13] or inicio + hdr + n * 2 > fim:
			erro = "Página de tabela inválida no GeoPackage."
			break
		var filhos: Array = []
		for i in n:
			var pos := base + _be(dados, inicio + hdr + i * 2, 2)
			if pos < inicio + hdr + n * 2 or pos >= fim:
				erro = "Ponteiro de célula inválido no GeoPackage."
				break
			if tipo == 5:
				if pos + 4 > fim:
					erro = "Ponteiro de página truncado no GeoPackage."
					break
				filhos.append(_be(dados, pos, 4))
			else:
				var tamanho := _varint(dados, pos, fim)
				var chave := _varint(dados, int(tamanho[1]), fim)
				if erro != "":
					break
				var payload := _payload(int(chave[1]), int(tamanho[0]), fim)
				if erro != "":
					break
				var valores := _registro(payload)
				if erro != "":
					break
				out.append([int(chave[0]), valores])
		if tipo == 5 and erro == "":
			filhos.append(_be(dados, inicio + 8, 4))
			filhos.reverse()
			pendentes.append_array(filhos)
	return out if erro == "" else []
