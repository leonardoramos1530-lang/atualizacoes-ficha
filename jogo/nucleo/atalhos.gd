class_name Atalhos
const PADRAO := {
	"nova": ["Nova mesa", "Ctrl+N"], "abrir": ["Minhas mesas", "Ctrl+O"], "salvar": ["Salvar", "Ctrl+S"], "salvar_como": ["Salvar como", "Ctrl+Shift+S"],
	"desfazer": ["Desfazer", "Ctrl+Z"], "refazer": ["Refazer", "Ctrl+Y"], "copiar": ["Copiar", "Ctrl+C"], "recortar": ["Recortar", "Ctrl+X"], "colar": ["Colar", "Ctrl+V"], "duplicar": ["Duplicar", "Ctrl+D"],
	"excluir": ["Excluir", "Delete"], "tudo": ["Selecionar tudo", "Ctrl+A"], "agrupar": ["Ligar num só objeto", "Ctrl+G"], "desagrupar": ["Desligar", "Ctrl+Shift+G"], "estilingue": ["Estilingue", "Shift+E"], "dados": ["Rolar dados", "T"], "escreve_dado": ["Escrever uma rolagem", "Shift+T"], "liquido": ["Pintar lava, gelo e outros", "Shift+B"], "voar": ["Voar ou pousar", "Shift+V"], "andar_mais": ["Subir um andar", "Shift+PageUp"], "andar_menos": ["Descer um andar", "Shift+PageDown"], "em_pe": ["Pôr em pé", "Shift+P"],
	"girar_esq": ["Girar para a esquerda", "Q"], "girar_dir": ["Girar para a direita", "E"], "levantar": ["Levantar ou deitar", "V"], "maior": ["Aumentar", "Equal"], "menor": ["Diminuir", "Minus"], "subir": ["Subir", "PageUp"], "descer": ["Descer", "PageDown"],
	"bloquear": ["Bloquear ou soltar", "L"], "ocultar": ["Ocultar ou mostrar", "H"], "mao": ["Mão", "X"], "medir": ["Medir distância", "M"], "apontar": ["Apontar", "P"], "desenhar": ["Desenhar", "B"], "biblioteca": ["Objetos", "I"], "token": ["Criar token", "Ctrl+T"], "tirar": ["Tirar do chão", "R"], "raio": ["Cair um raio", "Shift+R"], "mapa": ["Abrir o mapa", "K"], "nevoa": ["Pincel da névoa", "N"], "jogadores": ["Ver como os jogadores", "Shift+N"], "apoiar": ["Pôr em cima do chão", "Ctrl+Up"], "malha": ["Mostrar a malha", "G"], "encaixe": ["Encaixar na malha", "J"],
	"focar": ["Focar na peça", "F"], "enquadrar": ["Ver a mesa inteira", "Space"], "cima": ["Câmera de cima", "1"], "isometrica": ["Câmera isométrica", "2"], "livre": ["Câmera livre", "3"], "ultra": ["Câmera ultralivre", "5"], "acompanhar": ["Acompanhar a peça", "4"], "paineis": ["Esconder ou mostrar tudo", "Tab"],
	"grafico_menos": ["Gráficos mais leves", "F9"], "grafico_mais": ["Gráficos mais bonitos", "F10"]}
# O menu do botão direito nas caixas de texto vem do motor, em inglês.
const MOTOR := {"Cut": "Recortar", "Copy": "Copiar", "Paste": "Colar", "Select All": "Selecionar tudo", "Clear": "Limpar", "Undo": "Desfazer", "Redo": "Refazer", "Delete": "Apagar", "Emoji & Symbols": "Símbolos", "Text Writing Direction": "Direção do texto", "Display Control Characters": "Mostrar marcas", "Insert Control Character": "Pôr marca", "Same as Layout Direction": "Igual à tela", "Auto-Detect Direction": "Automática", "Left-to-Right": "Da esquerda para a direita", "Right-to-Left": "Da direita para a esquerda"}
static func em_portugues() -> void:
	var t := Translation.new(); t.locale = "pt"; for k in MOTOR: t.add_message(k, MOTOR[k])
	TranslationServer.add_translation(t); TranslationServer.set_locale("pt_BR")
static func tecla(a: String) -> String: return Dados.cfg.atalhos.get(a, PADRAO[a][1])
static func acao(t: String) -> String:
	for a in PADRAO:
		if tecla(a) == t: return a
	return ""
static func texto(t: String) -> String:
	for p in [["Delete", "Del"], ["Equal", "="], ["Minus", "-"], ["PageUp", "Página acima"], ["PageDown", "Página abaixo"], ["Home", "Início"], ["Space", "Espaço"], ["Ctrl+Up", "Ctrl+Seta para cima"]]: t = t.replace(p[0], p[1])
	return t.replace("+", " + ")
