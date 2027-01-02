class_name Rolagem
# Lê "1d20+5", "2d6+1d4-1", "d%", "4d6m3" (fica com os 3 maiores), "1d20 vantagem", e sorteia. Quem sorteia é o PC do Mestre.
const LADOS := [4, 6, 8, 10, 12, 20, 100]
static var _ale: RandomNumberGenerator
# {ok, txt, d: [[quantos, lados, sinal, fica, maior?]], b}
static func ler(t: String) -> Dictionary:
	var s := t.to_lower().strip_edges().replace("−", "-").replace("–", "-"); var v := 0
	for x in ["desvantagem", "desv", "des"]: if x in s: v = -1; s = s.replace(x, ""); break
	if v == 0: for x in ["vantagem", "vant", "van"]: if x in s: v = 1; s = s.replace(x, ""); break
	s = s.replace(" ", "").replace("com", "").replace("d%", "d100"); if s == "" and v != 0: s = "1d20"
	var re := RegEx.create_from_string("([+-]?)(?:(\\d{0,3})d(\\d{1,4})(?:(m|k|kh|n|kl)(\\d{1,2}))?|(\\d{1,5}))"); var i := 0; var d := []; var b := 0; var tot := 0
	for m in re.search_all(s):
		if m.get_start() != i or i > 0 and m.get_string(1) == "": return {"ok": false}
		i = m.get_end(); var g := -1 if m.get_string(1) == "-" else 1
		if m.get_string(6) != "": b += g * int(m.get_string(6)); continue
		var n := int(m.get_string(2)) if m.get_string(2) != "" else 1; var l := int(m.get_string(3)); if n < 1 or l < 2 or l > 1000: return {"ok": false}
		var k := int(m.get_string(5)) if m.get_string(4) != "" else n; var mai := not m.get_string(4) in ["n", "kl"]
		if v != 0 and l == 20 and n == 1: n = 2; k = 1; mai = v > 0; v = 0
		tot += n; d.append([n, l, g, clampi(k, 1, n), mai])
	if i != s.length() or d.is_empty() or tot > 40: return {"ok": false}
	return {"ok": true, "txt": escrito(d, b), "d": d, "b": b}
static func escrito(d: Array, b: int) -> String:
	var r := ""
	for x in d: r += (" - " if x[2] < 0 else " + " if r != "" else "") + "%dd%d" % [x[0], x[1]] + ((" com vantagem" if x[4] else " com desvantagem") if x[0] == 2 and x[3] == 1 and x[1] == 20 else (" (%d %s)" % [x[3], "maiores" if x[4] else "menores"]) if x[3] < x[0] else "")
	return r.strip_edges() + (" + %d" % b if b > 0 else " - %d" % -b if b < 0 else "")
# {txt, d: [[lados, valor, conta?, sinal]], b, s}
static func sortear(x: Dictionary) -> Dictionary:
	if _ale == null: _ale = RandomNumberGenerator.new(); _ale.randomize()
	var l := []; var s: int = x.b
	for q in x.d:
		var v := []; for k in q[0]: v.append(_ale.randi_range(1, q[1]))
		var o := range(v.size()); o.sort_custom(func(a, b): return v[a] > v[b] if q[4] else v[a] < v[b]); var fica: Array = o.slice(0, q[3])
		for k in v.size(): l.append([q[1], v[k], k in fica, q[2]]); if k in fica: s += q[2] * v[k]
	return {"txt": x.txt, "d": l, "b": x.b, "s": s}
# O que vem da rede pode estar torto.
static func limpa(r) -> Dictionary:
	if not r is Dictionary or not r.get("d") is Array or r.d.is_empty() or r.d.size() > 40: return {}
	var l := []; var s := int(r.get("b", 0)); for x in r.d:
		if not x is Array or x.size() != 4: return {}
		var n := clampi(int(x[0]), 2, 1000); var v := clampi(int(x[1]), 1, n); var g := -1 if int(x[3]) < 0 else 1; l.append([n, v, x[2] == true, g]); if x[2] == true: s += g * v
	return {"txt": str(r.get("txt", "")).left(60), "d": l, "b": int(r.get("b", 0)), "s": s}
# "maximo", "minimo" ou "": o 20 e o 1 naturais do d20.
static func natural(r: Dictionary) -> String:
	for x in r.d: if x[0] == 20 and x[2]: return "maximo" if x[1] == 20 else "minimo" if x[1] == 1 else ""
	return ""
