extends RefCounted



const SqliteLeitor = preload("res://sqlite_leitor.gd")

static func listar(path: String) -> Dictionary:
	if path.get_extension().to_lower() == "shp":
		var r := _shp(path)
		return {"ok": bool(r.ok), "erro": str(r.get("erro", "")), "layers": [path.get_basename().get_file()] if r.ok else [], "contagem": {path.get_basename().get_file(): int(r.get("features", []).size())}}
	if path.get_extension().to_lower() == "gpkg":
		var db := SqliteLeitor.new()
		if not db.abrir(path):
			return {"ok": false, "erro": db.erro, "layers": [], "contagem": {}}
		var roots := {}
		for row in db.tabela(1):
			var c: Array = row[1]
			if c.size() >= 5 and c[0] == "table": roots[str(c[1])] = {"root": int(c[3]), "sql": str(c[4])}
		if db.erro != "": return {"ok": false, "erro": db.erro, "layers": [], "contagem": {}}
		if not roots.has("gpkg_contents"): return {"ok": false, "erro": "O arquivo não contém gpkg_contents.", "layers": [], "contagem": {}}
		var layers: Array = []
		var contagem := {}
		for row in db.tabela(int(roots["gpkg_contents"].root)):
			var c: Array = row[1]
			if c.size() >= 3 and str(c[1]) == "features" and roots.has(str(c[0])):
				var name := str(c[0])
				layers.append(name)
				contagem[name] = maxi(0, db.tabela(int(roots[name].root)).size())
		return {"ok": true, "erro": "", "layers": layers, "contagem": contagem}
	return {"ok": false, "erro": "Formato vetorial não suportado. Selecione SHP ou GPKG.", "layers": [], "contagem": {}}


static func ler(path: String, layer := "") -> Dictionary:
	if path.get_extension().to_lower() == "shp":
		return _shp(path)
	if path.get_extension().to_lower() != "gpkg":
		return {"ok": false, "erro": "Selecione um arquivo SHP ou GPKG."}
	var db := SqliteLeitor.new()
	if not db.abrir(path): return {"ok": false, "erro": db.erro}
	var roots := {}
	for row in db.tabela(1):
		var c: Array = row[1]
		if c.size() >= 5 and c[0] == "table": roots[str(c[1])] = {"root": int(c[3]), "sql": str(c[4])}
	if not roots.has("gpkg_contents") or not roots.has("gpkg_geometry_columns"):
		return {"ok": false, "erro": "GeoPackage sem metadados de camadas vetoriais."}
	var geom_table := ""
	var crs := ""
	for row in db.tabela(int(roots["gpkg_geometry_columns"].root)):
		var c: Array = row[1]
		if c.size() >= 4 and (layer == "" or str(c[0]) == layer):
			geom_table = str(c[0])
			if int(c[3]) > 0: crs = "EPSG:%d" % int(c[3])
			break
	if geom_table == "" or not roots.has(geom_table): return {"ok": false, "erro": "Camada vetorial não encontrada no GeoPackage."}
	var cols := _column_names(str(roots[geom_table].sql))
	var geom_col := "geom"
	for row in db.tabela(int(roots["gpkg_geometry_columns"].root)):
		var c: Array = row[1]
		if c.size() >= 2 and str(c[0]) == geom_table: geom_col = str(c[1]); break
	var gi := cols.find(geom_col)
	if gi < 0: return {"ok": false, "erro": "Coluna geométrica inválida no GeoPackage."}
	var features: Array = []
	for row in db.tabela(int(roots[geom_table].root)):
		var vals: Array = row[1]
		if gi >= vals.size() or not vals[gi] is PackedByteArray: continue
		var geom := _gpkg_geom(vals[gi])
		if not geom.is_empty():
			var props := {}
			for i in mini(cols.size(), vals.size()):
				if i != gi: props[cols[i]] = vals[i]
			features.append({"type": "Feature", "geometry": geom, "properties": props})
	return {"ok": true, "name": geom_table, "layers": [geom_table], "features": features, "crs": crs}


static func _column_names(sql: String) -> Array:
	var out: Array = []
	var a := sql.find("("); var b := sql.rfind(")")
	if a < 0 or b <= a: return out
	for part in sql.substr(a + 1, b - a - 1).split(","):
		var s := str(part).strip_edges()
		if s == "" or s.to_upper().begins_with("CONSTRAINT") or s.to_upper().begins_with("PRIMARY") or s.to_upper().begins_with("UNIQUE") or s.to_upper().begins_with("FOREIGN"):
			continue
		var token := s.split(" ")[0].trim_prefix("\"").trim_suffix("\"").trim_prefix("`").trim_suffix("`")
		out.append(token)
	return out


static func _gpkg_geom(b: PackedByteArray) -> Dictionary:
	if b.size() < 8 or b[0] != 71 or b[1] != 80: return {}
	var flags := int(b[3]); var env := (flags >> 1) & 7
	var pos: int = 8 + [0, 32, 48, 48, 64][mini(env, 4)]
	if pos >= b.size(): return {}
	var cursor := [pos]
	return _read_wkb(b, cursor, 0)


static func _read_wkb(b: PackedByteArray, cur: Array, depth: int) -> Dictionary:
	if depth > 8 or int(cur[0]) + 5 > b.size(): return {}
	var pos := int(cur[0]); var le := b[pos] == 1; pos += 1
	var typ := _u32(b, pos, le); pos += 4
	var has_z := (typ & 2147483648) != 0 or (typ >= 1000 and typ < 2000)
	typ = typ & 255
	if typ >= 1000: typ = typ % 1000
	match typ:
		1:
			var p := _coord(b, pos, le, has_z); cur[0] = p[1]; return {"type": "Point", "coordinates": p[0]}
		2:
			var n := _u32(b, pos, le); pos += 4; var pts := []
			for i in mini(n, 1000000):
				var p := _coord(b, pos, le, has_z); pts.append(p[0]); pos = p[1]
			cur[0] = pos; return {"type": "LineString", "coordinates": pts}
		3:
			var nr := _u32(b, pos, le); pos += 4; var rings := []
			for i in mini(nr, 100000):
				var n := _u32(b, pos, le); pos += 4; var ring := []
				for j in mini(n, 1000000):
					var p := _coord(b, pos, le, has_z); ring.append(p[0]); pos = p[1]
				rings.append(ring)
			cur[0] = pos; return {"type": "Polygon", "coordinates": rings}
		4, 5, 6, 7:
			var n := _u32(b, pos, le); pos += 4; var items := []
			for i in mini(n, 100000):
				var sub_pos := [pos]
				var g := _read_wkb(b, sub_pos, depth + 1); if g.is_empty(): return {}
				pos = int(sub_pos[0]); items.append(g)
			cur[0] = pos
			var names := {4: "MultiPoint", 5: "MultiLineString", 6: "MultiPolygon", 7: "GeometryCollection"}
			var coords := []; for g in items: coords.append(g.get("coordinates", []))
			return {"type": names[typ], "coordinates": coords}
	return {}


static func _coord(b: PackedByteArray, pos: int, le: bool, z: bool) -> Array:
	var x := _f64(b, pos, le); var y := _f64(b, pos + 8, le); pos += 16
	var out := [x, y]
	if z: out.append(_f64(b, pos, le)); pos += 8
	return [out, pos]

static func _u32(b: PackedByteArray, p: int, le: bool) -> int:
	var v := 0
	for i in 4: v |= int(b[p + i]) << (8 * i if le else 8 * (3 - i))
	return v

static func _f64(b: PackedByteArray, p: int, le: bool) -> float:
	var a := b.slice(p, p + 8)
	if le != (OS.get_name() == "Windows"): a.reverse()
	return a.decode_double(0)


static func _shp(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null: return {"ok": false, "erro": "Não foi possível abrir o Shapefile."}
	var b := f.get_buffer(f.get_length()); f.close()
	if b.size() < 100 or _u32(b, 0, false) != 9994: return {"ok": false, "erro": "Cabeçalho SHP inválido."}
	var features: Array = []; var p := 100
	while p + 8 <= b.size():
		var nbytes := _u32(b, p + 4, false) * 2; p += 8
		if nbytes < 4 or p + nbytes > b.size(): return {"ok": false, "erro": "Registro SHP truncado."}
		var shape := _u32(b, p, true); var g := _shape_geom(b, p, shape, nbytes); p += nbytes
		if not g.is_empty(): features.append({"type": "Feature", "geometry": g, "properties": {}})
	var dbf_path := path.get_basename() + ".dbf"
	if FileAccess.file_exists(dbf_path): _read_dbf(dbf_path, features)
	var crs := ""
	var prj_path := path.get_basename() + ".prj"
	if FileAccess.file_exists(prj_path):
		var prj := FileAccess.get_file_as_string(prj_path)
		var re := RegEx.create_from_string("(?i)AUTHORITY\\s*\\[\\s*\"EPSG\"\\s*,\\s*\"?(\\d{4,6})")
		var m := re.search(prj)
		if m != null: crs = "EPSG:" + m.get_string(1)
	return {"ok": true, "name": path.get_basename().get_file(), "layers": [path.get_basename().get_file()], "features": features, "crs": crs}

static func _shape_geom(b: PackedByteArray, p: int, shape: int, size: int) -> Dictionary:
	if shape == 0: return {}
	var z := shape in [11, 13, 15, 18, 21, 23, 25, 28]
	var base := shape % 10
	if base == 1:
		var pt := [_f64(b, p + 4, true), _f64(b, p + 12, true)]
		if z and size >= 28: pt.append(_f64(b, p + 20, true))
		return {"type": "Point", "coordinates": pt}
	if base not in [3, 5, 8]: return {}
	if base == 8:
		var n := _u32(b, p + 36, true); var pts := []
		for i in mini(n, 1000000): pts.append([_f64(b, p + 40 + i * 16, true), _f64(b, p + 48 + i * 16, true)])
		if z:
			var za := p + 40 + n * 16 + 16
			for i in mini(n, pts.size()): pts[i].append(_f64(b, za + i * 8, true))
		return {"type": "MultiPoint", "coordinates": pts}
	var np := _u32(b, p + 36, true); var nv := _u32(b, p + 40, true)
	var starts := []; for i in np: starts.append(_u32(b, p + 44 + i * 4, true))
	var xy := p + 44 + np * 4; var parts := []
	for part in np:
		var first := int(starts[part]); var last := int(starts[part + 1]) if part + 1 < np else nv; var pts := []
		for j in range(first, last): pts.append([_f64(b, xy + j * 16, true), _f64(b, xy + j * 16 + 8, true)])
		parts.append(pts)
	if z:
		var za := xy + nv * 16 + 16
		for part in np:
			var first := int(starts[part]); var last := int(starts[part + 1]) if part + 1 < np else nv
			for j in range(first, last): parts[part][j - first].append(_f64(b, za + j * 8, true))
	if base == 3: return {"type": "MultiLineString", "coordinates": parts}
	return {"type": "Polygon", "coordinates": parts}

static func _read_dbf(path: String, features: Array) -> void:
	var f := FileAccess.open(path, FileAccess.READ); if f == null: return
	var b := f.get_buffer(f.get_length()); f.close()
	if b.size() < 33: return
	var nr := _u32(b, 4, true); var hlen := int(b[8]) | (int(b[9]) << 8); var rlen := int(b[10]) | (int(b[11]) << 8)
	var fields := []; var q := 32
	while q + 32 <= hlen and b[q] != 13:
		var name := b.slice(q, q + 11).get_string_from_ascii().trim_suffix(""); fields.append([name, int(b[q + 16])]); q += 32
	for i in mini(nr, features.size()):
		var pos := hlen + i * rlen + 1; var props := {}
		for fld in fields:
			var nm := str(fld[0]); var sz := int(fld[1]); if pos + sz > b.size(): break
			var val := b.slice(pos, pos + sz).get_string_from_ascii().strip_edges(); pos += sz
			if val.is_valid_float(): props[nm] = float(val)
			elif val.is_valid_int(): props[nm] = int(val)
			else: props[nm] = val
		features[i]["properties"] = props
