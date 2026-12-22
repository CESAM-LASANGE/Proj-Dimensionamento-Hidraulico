extends RefCounted




var largura := 0
var altura := 0
var geotransform := []
var nodata := NAN
var preview: ImageTexture
var _dados := PackedByteArray()
var _little := true
var _bits := 0
var _sample_format := 1
var _compression := 1
var _predictor := 1
var _rows_strip := 0
var _tiled := false
var _tile_width := 0
var _tile_height := 0
var _offsets: Array = []
var _counts: Array = []
var _cache: Dictionary = {}


func abrir(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null: return {"ok": false, "erro": "Não foi possível abrir o GeoTIFF."}
	_dados = f.get_buffer(f.get_length()); f.close()
	if _dados.size() < 8: return {"ok": false, "erro": "GeoTIFF truncado."}
	_little = _dados[0] == 73 and _dados[1] == 73
	if not _little and not (_dados[0] == 77 and _dados[1] == 77): return {"ok": false, "erro": "Marca de endianness TIFF inválida."}
	if _u16(2) != 42: return {"ok": false, "erro": "GeoTIFF BigTIFF não é suportado; salve como TIFF clássico."}
	var ifd := _u32(4)
	if ifd + 2 > _dados.size(): return {"ok": false, "erro": "Diretório TIFF inválido."}
	var n := _u16(ifd); var tags := {}
	for i in mini(n, 4096):
		var p := ifd + 2 + i * 12
		if p + 12 > _dados.size(): break
		var id := _u16(p); var typ := _u16(p + 2); var count := _u32(p + 4); var off := _u32(p + 8)
		var bytes := count * _type_size(typ)
		var start := p + 8 if bytes <= 4 else off
		if bytes > 0 and start + bytes <= _dados.size(): tags[id] = _tag_vals(start, typ, count)
	largura = int(_first(tags, 256, 0)); altura = int(_first(tags, 257, 0))
	_bits = int(_first(tags, 258, 0)); _compression = int(_first(tags, 259, 1))
	_predictor = int(_first(tags, 317, 1))
	var samples := int(_first(tags, 277, 1)); var planar := int(_first(tags, 284, 1))
	_sample_format = int(_first(tags, 339, 1)); _rows_strip = int(_first(tags, 278, altura))
	_offsets = tags.get(273, []); _counts = tags.get(279, [])
	if tags.has(324) and tags.has(325):
		_tiled = true
		_tile_width = int(_first(tags, 322, 0)); _tile_height = int(_first(tags, 323, 0))
		if _tile_width < 1 or _tile_height < 1: return {"ok": false, "erro": "Dimensões de tile inválidas no GeoTIFF."}
		_rows_strip = _tile_height
		_offsets = tags[324]; _counts = tags[325]
	if largura < 1 or altura < 1 or largura * altura > 1000000000: return {"ok": false, "erro": "Dimensões do raster inválidas."}
	if samples != 1 or planar != 1: return {"ok": false, "erro": "GeoTIFF precisa ter uma banda de elevação, com armazenamento intercalado."}
	if not (_bits in [8, 16, 32] or (_bits == 64 and _sample_format == 3)) or not _sample_format in [1, 2, 3]: return {"ok": false, "erro": "Tipo de pixel não suportado (use inteiro 8/16/32-bit ou ponto flutuante 32/64-bit)."}
	if _compression not in [1, 5, 8, 32946]: return {"ok": false, "erro": "Compressão GeoTIFF não suportada. Exporte como TIFF sem compressão, LZW ou DEFLATE."}
	if _predictor not in [1, 2] or (_predictor == 2 and _sample_format == 3): return {"ok": false, "erro": "Preditor GeoTIFF não suportado para esse tipo de pixel."}
	if _offsets.is_empty() or _counts.size() != _offsets.size(): return {"ok": false, "erro": "GeoTIFF sem strips ou tiles de imagem reconhecíveis."}
	var scale: Array = tags.get(33550, []); var tie: Array = tags.get(33922, [])
	if scale.size() < 2 or tie.size() < 6: return {"ok": false, "erro": "GeoTIFF sem georreferenciamento PixelScale/Tiepoint. Confira o CRS e exporte o raster georreferenciado."}
	var sx := float(scale[0]); var sy := float(scale[1]); var i0 := float(tie[0]); var j0 := float(tie[1]); var x0 := float(tie[3]); var y0 := float(tie[4])
	if sx == 0.0 or sy == 0.0: return {"ok": false, "erro": "Resolução de pixel inválida."}
	geotransform = [x0 - i0 * sx, sx, y0 + j0 * sy, sy]
	var nd = tags.get(42113, [])
	if not nd.is_empty():
		var ntext := str(nd[0]).strip_edges().trim_suffix("")
		if ntext.is_valid_float(): nodata = float(ntext)
	preview = _criar_previa()
	return {"ok": true, "largura": largura, "altura": altura, "geotransform": geotransform,
		"nodata": nodata, "crs_epsg": _epsg_geokeys(tags.get(34735, []))}


func cota(p: Vector2) -> Dictionary:
	if geotransform.size() < 4: return {"ok": false, "z": NAN}
	var col := floori((p.x - float(geotransform[0])) / float(geotransform[1]))
	var row := floori((float(geotransform[2]) - p.y) / float(geotransform[3]))
	if col < 0 or col >= largura or row < 0 or row >= altura: return {"ok": false, "z": NAN}
	var tile_x := int(col / _tile_width) if _tiled else 0
	var si := int(row / _rows_strip) * int(ceil(float(largura) / float(_tile_width))) + tile_x if _tiled else int(row / _rows_strip)
	var block: PackedByteArray = _cache.get(si, PackedByteArray())
	if block.is_empty():
		var off := int(_offsets[si]); var count := int(_counts[si])
		if off < 0 or count < 1 or off + count > _dados.size(): return {"ok": false, "z": NAN}
		var packed := _dados.slice(off, off + count)
		var expected := _tile_width * _tile_height * int(_bits / 8) if _tiled else mini(_rows_strip, altura - si * _rows_strip) * largura * int(_bits / 8)
		if _compression == 1: block = packed
		elif _compression in [8, 32946]: block = packed.decompress_dynamic(expected, FileAccess.COMPRESSION_DEFLATE)
		else: block = _descompactar_lzw(packed)
		if block.size() < expected: return {"ok": false, "z": NAN}
		if _predictor == 2:
			var row_width := _tile_width if _tiled else largura
			var row_count := _tile_height if _tiled else mini(_rows_strip, altura - si * _rows_strip)
			block = _desfazer_preditor(block, row_width, row_count)
		_cache[si] = block
		if _cache.size() > 6:
			var keys := _cache.keys(); _cache.erase(keys[0])
	var local_row := row % _rows_strip
	var local_col := col % _tile_width if _tiled else col
	var row_width := _tile_width if _tiled else largura
	var index := (local_row * row_width + local_col) * int(_bits / 8)
	var value := _pixel(block, index)
	if is_nan(value) or (not is_nan(nodata) and is_equal_approx(value, nodata)): return {"ok": false, "z": NAN}
	return {"ok": true, "z": value, "col": col, "row": row}


func _criar_previa() -> ImageTexture:
	var w := mini(largura, 512); var h := mini(altura, 512)
	var vals := PackedFloat32Array(); vals.resize(w * h)
	var mn := INF; var mx := -INF
	for y in h:
		var row := mini(altura - 1, int((float(y) + 0.5) * altura / h))
		for x in w:
			var col := mini(largura - 1, int((float(x) + 0.5) * largura / w))
			var p := Vector2(float(geotransform[0]) + (col + 0.5) * float(geotransform[1]),
				float(geotransform[2]) - (row + 0.5) * float(geotransform[3]))
			var s := cota(p); var v := float(s.get("z", NAN)); vals[y * w + x] = v
			if bool(s.get("ok", false)): mn = minf(mn, v); mx = maxf(mx, v)
	if mn == INF: return null
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var v := float(vals[y * w + x])
			if is_nan(v): img.set_pixel(x, y, Color(0, 0, 0, 0)); continue
			var t := clampf((v - mn) / maxf(mx - mn, 0.001), 0.0, 1.0)
			var col := Color(0.16, 0.3, 0.46).lerp(Color(0.55, 0.68, 0.4), t)
			img.set_pixel(x, y, Color(col.r, col.g, col.b, 0.66))
	return ImageTexture.create_from_image(img)


func _pixel(b: PackedByteArray, p: int) -> float:
	var n := int(_bits / 8)
	var a := b.slice(p, p + n)
	if _bits == 8:
		if _sample_format == 3: return NAN
		return float(int(a[0]) - (256 if _sample_format == 2 and a[0] >= 128 else 0))
	if _bits == 16:
		var u := int(a[0]) | (int(a[1]) << 8) if _little else (int(a[0]) << 8) | int(a[1])
		if _sample_format == 3: a.reverse(); return a.decode_half(0)
		if _sample_format == 2 and u >= 32768: u -= 65536
		return float(u)
	if _bits == 32:
		if _sample_format == 3:
			if _little != (OS.get_name() == "Windows"): a.reverse()
			return a.decode_float(0)
		var u := 0
		for i in 4: u |= int(a[i]) << (8 * i if _little else 8 * (3 - i))
		if _sample_format == 2 and u >= 2147483648: u -= 4294967296
		return float(u)
	if _bits == 64 and _sample_format == 3:
		if _little != (OS.get_name() == "Windows"): a.reverse()
		return a.decode_double(0)
	return NAN


func _descompactar_lzw(src: PackedByteArray) -> PackedByteArray:
	var table: Array = []; table.resize(4096)
	for i in 256: table[i] = PackedByteArray([i])
	var out := PackedByteArray(); var bitpos := 0; var code_size := 9; var next_code := 258
	var prev := PackedByteArray()
	while bitpos + code_size <= src.size() * 8:
		var code := 0
		for i in code_size:
			var bp := bitpos + i
			code = (code << 1) | ((int(src[int(bp / 8)]) >> (7 - bp % 8)) & 1)
		bitpos += code_size
		if code == 256:
			for i in range(258, 4096): table[i] = null
			code_size = 9; next_code = 258; prev = PackedByteArray(); continue
		if code == 257: break
		var entry: PackedByteArray
		if code >= 0 and code < next_code and table[code] is PackedByteArray:
			entry = table[code]
		elif code == next_code and not prev.is_empty():
			entry = prev.duplicate(); entry.append(prev[0])
		else:
			return PackedByteArray()
		out.append_array(entry)
		if not prev.is_empty() and next_code < 4096:
			var next := prev.duplicate(); next.append(entry[0]); table[next_code] = next; next_code += 1
			if code_size < 12 and next_code == (1 << code_size) - 1: code_size += 1
		prev = entry
	return out


func _desfazer_preditor(b: PackedByteArray, row_width: int, row_count: int) -> PackedByteArray:
	var step := int(_bits / 8)
	for y in row_count:
		var row := y * row_width * step
		for x in range(1, row_width):
			var p := row + x * step; var prev := p - step; var v := 0; var pv := 0
			for k in step:
				var shift := 8 * k if _little else 8 * (step - 1 - k)
				v |= int(b[p + k]) << shift; pv |= int(b[prev + k]) << shift
			v = (v + pv) & ((1 << _bits) - 1)
			for k in step:
				var shift := 8 * k if _little else 8 * (step - 1 - k)
				b[p + k] = (v >> shift) & 255
	return b


func _tag_vals(p: int, typ: int, count: int) -> Array:
	var out: Array = []; var sz := _type_size(typ)
	if typ == 2: return [_dados.slice(p, p + count).get_string_from_ascii()]
	for i in mini(count, 100000):
		var q := p + i * sz; var val = 0
		match typ:
			1: val = int(_dados[q])
			3: val = _u16(q)
			4: val = _u32(q)
			5:
				var den := _u32(q + 4); val = float(_u32(q)) / float(den) if den != 0 else 0.0
			6: val = int(_dados[q]) - (256 if _dados[q] >= 128 else 0)
			8:
				var u := _u16(q); val = u - 65536 if u >= 32768 else u
			11:
				var a := _dados.slice(q, q + 4)
				if _little != (OS.get_name() == "Windows"): a.reverse()
				val = a.decode_float(0)
			12:
				var a := _dados.slice(q, q + 8)
				if _little != (OS.get_name() == "Windows"): a.reverse()
				val = a.decode_double(0)
		out.append(val)
	return out


func _type_size(t: int) -> int:
	return {1: 1, 2: 1, 3: 2, 4: 4, 5: 8, 6: 1, 8: 2, 9: 4, 10: 8, 11: 4, 12: 8}.get(t, 0)

func _u16(p: int) -> int:
	return int(_dados[p]) | (int(_dados[p + 1]) << 8) if _little else (int(_dados[p]) << 8) | int(_dados[p + 1])

func _u32(p: int) -> int:
	var n := 0
	for i in 4: n |= int(_dados[p + i]) << (8 * i if _little else 8 * (3 - i))
	return n

func _first(tags: Dictionary, key: int, fallback):
	var a: Array = tags.get(key, [])
	return a[0] if not a.is_empty() else fallback

func _epsg_geokeys(keys: Array) -> int:
	if keys.size() < 4: return -1
	var n := int(keys[3]);
	for i in n:
		var p := 4 + i * 4
		if p + 3 >= keys.size(): break
		if int(keys[p]) in [2048, 3072] and int(keys[p + 1]) == 0: return int(keys[p + 3])
	return -1
