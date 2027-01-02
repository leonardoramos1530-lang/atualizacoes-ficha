class_name Estados
# Uma peça com várias aparências: lobisomem e homem, porta aberta e fechada, o herói e o urso. Cada estado guarda só o que muda na vista; vida, ficha e lugar continuam os mesmos.

const APAR := ["tipo", "item", "foto", "tamanho", "escala", "cor", "tinta", "base", "figura", "figura_y", "virar", "partes", "luz", "animacao", "opacidade", "corte", "moldura", "comprimento", "grade", "tampo", "molde", "pes", "grosso"]
const TROCAS := [["fogo", "Fogo"], ["trevas", "Trevas"], ["sagrado", "Luz"], ["arcano", "Arcano"], ["raio", "Raio"], ["gelo", "Gelo"], ["acido", "Ácido"], ["cura", "Natureza"], ["nada", "Só trocar"]]
static func guarda(q: Dictionary, nome := "") -> Dictionary:
	var e := {}; for k in APAR: e[k] = q[k].duplicate(true) if q[k] is Dictionary or q[k] is Array else q[k]
	e.n = nome if nome != "" else q.nome; return e
static func veste(q: Dictionary, e: Dictionary) -> void: for k in APAR: if e.has(k): q[k] = e[k].duplicate(true) if e[k] is Dictionary or e[k] is Array else e[k]
static func trocar(q: Dictionary, n: int) -> bool:
	if n < 0 or n >= q.estados.size() or n == int(q.estado): return false
	var l: Array = q.estados.duplicate(true); var a := clampi(int(q.estado), 0, l.size() - 1); l[a] = guarda(q, l[a].get("n", "")); veste(q, l[n]); q.estados = l; q.estado = n; return true
# A aparência nova entra na lista, e a de agora vira a primeira se ainda não havia nenhuma.
static func juntar(q: Dictionary, e: Dictionary) -> void:
	if q.estados.is_empty(): q.estados = [guarda(q)]; q.estado = 0
	q.estados = q.estados + [e]
static func tirar(q: Dictionary, n: int) -> void:
	if n < 0 or n >= q.estados.size(): return
	if n == int(q.estado): trocar(q, 0 if n > 0 else 1)
	var l: Array = q.estados.duplicate(true); l.remove_at(n); if int(q.estado) > n: q.estado -= 1
	q.estados = l if l.size() > 1 else []; if l.size() < 2: q.estado = 0
# Veio de fora: só passa o que esta versão conhece.
static func limpa(l: Array, modelo: Dictionary, casa: Callable) -> Array:
	var r := []
	for e in l.slice(0, 24):
		if not e is Dictionary: continue
		var m := {}; for k in APAR: m[k] = modelo[k]
		var x: Dictionary = casa.call(m, e); x.n = str(e.get("n", "")).left(40); if x.item != "" and not Pacote.item_ok(x.item): x.item = ""
		x.foto = x.foto if x.foto == "" or Pacote.foto_ok(x.foto) else ""; x.escala = clampf(x.escala, 0.001, 500.0); x.tamanho = clampf(x.tamanho, 0.01, 5000.0); if not x.tipo in ["modelo", "token", "ficha", "mapa"]: x.tipo = "ficha"
		r.append(x)
	return r
static func itens(q: Dictionary) -> Array: return q.get("estados", []).map(func(e): return e.get("item", "") if e is Dictionary else "").filter(func(i): return i != "")
