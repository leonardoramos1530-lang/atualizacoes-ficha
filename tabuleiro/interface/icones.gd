class_name Icones
# Ícones próprios, em SVG 24x24, no peso dos ícones do Requintado. Brancos: a cor vem do tema.

const S := {
	"mesas": "<path d='M3 7a2 2 0 0 1 2-2h4l2 2.5h8a2 2 0 0 1 2 2V17a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z' F/>",
	"biblioteca": "<path d='M12 2.6 20.5 7v10L12 21.4 3.5 17V7z' L/><path d='M3.8 7.2 12 11.6l8.2-4.4M12 11.6V21' L/>",
	"token": "<circle cx='12' cy='6.2' r='3.4' F/><path d='M6.6 17.2c0-4.4 2.2-6.6 5.4-6.6s5.4 2.2 5.4 6.6z' F/><path d='M4 20.4h16' L/>",
	"mao": "<g G><path d='M7.6 12.6V6.4M10.7 11V4.2M13.8 11V4.8M16.8 12V7.2' stroke-width='2.6'/><path d='M4.4 12.4l2.8 3.4' stroke-width='2.6'/></g><path d='M6.3 11.4h11.8v4.2c0 3.2-2.3 5.6-5.6 5.6-2.6 0-4-.9-5.4-3.2z' F/>",
	"medir": "<path d='M15.6 2.8 21.2 8.4 8.4 21.2 2.8 15.6z' L/><path d='M12.6 5.8l2.2 2.2M9.4 9l3 3M6.2 12.2l2.2 2.2' L/>",
	"apontar": "<path d='M12 21.5c-4.4-4.8-6.6-8.200-6.600-11.300a6.600 6.600 0 0 1 13.200 0c0 3.100-2.200 6.500-6.600 11.300z' F/><circle cx='12' cy='10' r='2.500' fill='#000' fill-opacity='.75'/>",
	"desenhar": "<path d='M4 20l1.200-4.800L16.400 4a1.900 1.900 0 0 1 2.700 0l.9.9a1.900 1.900 0 0 1 0 2.700L8.800 18.800z' F/>",
	"borracha": "<path d='M9.500 19.500 3.800 13.800a1.600 1.600 0 0 1 0-2.300l7.700-7.700a1.600 1.600 0 0 1 2.300 0l6.400 6.400a1.600 1.600 0 0 1 0 2.300l-7 7z' L/><path d='M8 8l8 8M8 20.300h12' L/>",
	"area": "<circle cx='12' cy='12' r='8.500' L stroke-dasharray='3.600 3'/><circle cx='12' cy='12' r='2.600' F/>",
	"guia": "<path d='M12 2.400 20.400 7.200v9.600L12 21.600 3.600 16.800V7.200z' L/><path d='M12 7l4.800 8H7.200z' L/><path d='M12 2.600V7M3.800 7.300 12 7l8.200.3M7.200 15l-3.400 1.700M16.800 15l3.400 1.700M12 21.400 7.200 15h9.600z' L stroke-width='1.200'/>",
	"teclas": "<rect x='2.500' y='6' width='19' height='12' rx='2' L/><path d='M6.200 10h.01M9.900 10h.01M13.600 10h.01M17.500 10h.01M8 14.200h8' L/>",
	"liquido": "<path d='M12 2.800c3.600 4.700 6.200 7.900 6.200 11.400a6.200 6.200 0 0 1-12.400 0c0-3.500 2.600-6.700 6.200-11.400z' F/><path d='M3.500 21h17' L/>",
	"nevoa": "<path d='M7 14.500a4 4 0 0 1-.3-8 5.200 5.200 0 0 1 10-.5 4.300 4.300 0 0 1 .8 8.500z' F/><path d='M4 18h11M8 21.200h12' L/>", "pincel": "<path d='M20.500 3.500 11 13M20.500 3.500l-7 11-3-3z' L/><path d='M10 13.500c-3.500-.5-4 2.500-6.500 6 4.500.800 9 0 9-3.500z' F/>", "apoiar": "<path d='M12 3v11M7.500 10 12 14.500 16.500 10' L/><path d='M4 19.500h16' L stroke-width='3'/>",
	"tirar": "<path d='M12 3.500 7.500 11h9zM12 8 6 16h12zM12 16v4.500' L/><path d='M4 20.500 20 4' L stroke-width='2.400'/>", "raio": "<path d='M13.500 2.500 5 13.500h5.500L9.500 21.500 19 9.800h-6z' F/>", "ultra": "<path d='M12 2.500v19M2.500 12h19' L/><path d='M9.500 5 12 2.500 14.500 5M9.500 19l2.500 2.500 2.500-2.500M5 9.500 2.500 12 5 14.500M19 9.500l2.500 2.500-2.500 2.500' L/>",
	"bandeira": "<path d='M5.500 3v18.500' L stroke-width='2.400'/><path d='M6.500 4c4-2 7 2 12.500 0l-2.500 4.500L19 13c-5.500 2-8.500-2-12.500 0z' F/>", "casa": "<path d='M12 3 21.500 11.500H19V20h-5v-5.500h-4V20H5v-8.500H2.500z' F/>", "tela": "<path d='M4 9V4h5M15 4h5v5M20 15v5h-5M9 20H4v-5' L stroke-width='2.400'/>", "livro": "<path d='M12 6C9.500 4 6 3.800 3 4.500v14.500c3-.700 6.500-.500 9 1.500 2.500-2 6-2.200 9-1.500V4.500C18 3.800 14.500 4 12 6zM12 6v14.500' L/>", "gota": "<path d='M12 3c3.500 5 6 7.500 6 11a6 6 0 0 1-12 0c0-3.500 2.500-6 6-11z' F/>",
	"mapa": "<path d='M3.500 6.500 9 4l6 2.500L20.500 4v13.500L15 20l-6-2.500L3.500 20zM9 4v13.500M15 6.500V20' L/>", "construir": "<path d='M2.500 19.500 9 7.500l4 6.500 2.500-4 6 9.500z' F/><path d='M17.500 3v6M14.500 6h6' L/>", "castelo": "<path d='M4 20.500V6.500h3v2.500h3V6.500h4v2.500h3V6.500h3v14h-6v-4a2 2 0 0 0-4 0v4z' F/>", "pinheiro": "<path d='M12 2.500 6.500 10H9l-4.500 7H10.500v4h3v-4H19.500L15 10h2.500z' F/>", "agua": "<path d='M3 8c2-2 4-2 6 0s4 2 6 0 4-2 6 0M3 13c2-2 4-2 6 0s4 2 6 0 4-2 6 0M3 18c2-2 4-2 6 0s4 2 6 0 4-2 6 0' L/>", "fogo": "<path d='M12 2.500c.5 4 5.500 6 5.500 11.500a5.500 5.500 0 0 1-11 0c0-2.500 1.500-4 2.500-5.500.5 1.500 1 2 2 2.500-.5-3 0-6 1-8.500z' F/>", "pessoa": "<circle cx='12' cy='7.500' r='4' F/><path d='M4.500 20.500c0-5 3-7.500 7.500-7.500s7.500 2.500 7.500 7.500z' F/>",
	"som": "<path d='M4 9.500v5h3.200L12 18.800V5.200L7.200 9.500z' F/><path d='M15.200 9.200a4 4 0 0 1 0 5.600M17.800 6.600a7.600 7.600 0 0 1 0 10.800' L/>",
	"mudo": "<path d='M4 9.500v5h3.200L12 18.800V5.200L7.200 9.500z' F/><path d='M15.500 9.500l5 5M20.500 9.500l-5 5' L/>",
	"engrenagem": "<path d='M12 2.500v3.200M12 18.300v3.200M2.500 12h3.200M18.300 12h3.200M5.300 5.300l2.200 2.200M16.500 16.500l2.200 2.200M5.300 18.700l2.200-2.200M16.500 7.500l2.200-2.200' L stroke-width='3'/><circle cx='12' cy='12' r='5' L stroke-width='3.200'/>",
	"desfazer": "<path d='M8.500 4.500 4 9l4.500 4.500' L/><path d='M4.500 9h9a6 6 0 0 1 0 11.500H9' L/>",
	"refazer": "<path d='M15.500 4.500 20 9l-4.500 4.500' L/><path d='M19.500 9h-9a6 6 0 0 0 0 11.500H15' L/>",
	"salvar": "<path d='M4 5.500A1.500 1.500 0 0 1 5.500 4H16l4 4v10.500a1.500 1.500 0 0 1-1.500 1.500h-13A1.500 1.500 0 0 1 4 18.500z' L/><path d='M8 4.200v4.600h7V4.200M7.500 19.800v-6h9v6' L/>",
	"olho": "<path d='M2.500 12S6 5.800 12 5.800 21.500 12 21.500 12 18 18.200 12 18.200 2.500 12 2.500 12z' L/><circle cx='12' cy='12' r='2.800' F/>",
	"olho_nao": "<path d='M2.500 12S6 5.800 12 5.800 21.500 12 21.500 12 18 18.200 12 18.200 2.500 12 2.500 12z' L/><path d='M4.500 19.500l15-15' L/>",
	"cima": "<rect x='4' y='4' width='16' height='16' rx='1.500' L/><circle cx='12' cy='12' r='3' F/>",
	"isometrica": "<path d='M12 3 20 7.500v9L12 21l-8-4.500v-9z' L/><path d='M12 12v9M12 12l8-4.500M12 12 4 7.500' L/>",
	"livre": "<circle cx='12' cy='12' r='3' F/><path d='M20.500 12c0 2.200-3.800 4-8.500 4s-8.500-1.800-8.500-4S7.300 8 12 8' L/><path d='M12 5.200 15 8l-3 2.800' L/>",
	"acompanhar": "<circle cx='12' cy='12' r='6.500' L/><circle cx='12' cy='12' r='2' F/><path d='M12 2.500v4M12 17.500v4M2.500 12h4M17.500 12h4' L/>",
	"malha": "<path d='M4 4h16v16H4zM4 9.300h16M4 14.700h16M9.300 4v16M14.700 4v16' L/>",
	"estilingue": "<path d='M12 21v-7M12 14 6 8V4M12 14l6-6V4' L stroke-width='2.200'/><path d='M6 5c2 5 10 5 12 0' L/><circle cx='12' cy='9' r='1.800' F/>",
	"dado": "<path d='M12 2.500 20.500 7.300v9.400L12 21.500l-8.500-4.800V7.300z' L/><path d='M12 7.500 16.500 15h-9zM12 2.500v5M20.500 7.300 16.500 15M3.500 7.300 7.500 15M12 21.500 7.500 15M12 21.500l4.500-6.500' L/>",
	"ima": "<path d='M5 4h4v8a3 3 0 0 0 6 0V4h4v8a7 7 0 0 1-14 0z' L/><path d='M5 8h4M15 8h4' L/>",
	"mais": "<path d='M12 5v14M5 12h14' L stroke-width='2.600'/>", "menos": "<path d='M5 12h14' L stroke-width='2.600'/>",
	"importar": "<path d='M12 3.500v11M7.500 10.500 12 15l4.500-4.500' L/><path d='M4 16.500v2.500a1.500 1.500 0 0 0 1.500 1.500h13a1.500 1.500 0 0 0 1.500-1.500v-2.500' L/>",
	"procurar": "<circle cx='10.500' cy='10.500' r='6' L/><path d='M15 15l5.500 5.500' L stroke-width='2.600'/>",
	"estrela": "<path d='M12 3l2.700 5.700 6.300.8-4.600 4.300 1.200 6.200L12 17l-5.600 3 1.200-6.200L3 9.500l6.300-.8z' F/>",
	"lixo": "<path d='M4.500 6.500h15M9.500 6V4h5v2M6.500 6.500l.9 13h9.200l.9-13M10 10.500v5.500M14 10.500v5.500' L/>",
	"copiar": "<rect x='8.500' y='8.500' width='11.500' height='11.500' rx='1.800' L/><path d='M15.500 8.300V5.500A1.500 1.500 0 0 0 14 4H5.500A1.500 1.500 0 0 0 4 5.500V14a1.500 1.500 0 0 0 1.500 1.500h2.800' L/>",
	"duplicar": "<rect x='8.500' y='8.500' width='11.500' height='11.500' rx='1.800' F/><path d='M15.500 6V5.500A1.500 1.500 0 0 0 14 4H5.500A1.500 1.500 0 0 0 4 5.500V14a1.500 1.500 0 0 0 1.500 1.500H6' L/>",
	"recortar": "<circle cx='6.500' cy='6.500' r='2.700' L/><circle cx='6.500' cy='17.500' r='2.700' L/><path d='M8.800 8 20 17.500M8.800 16 20 6.500' L/>",
	"colar": "<rect x='5' y='5' width='14' height='16' rx='2' L/><rect x='8.500' y='3' width='7' height='4' rx='1' F/>",
	"trancar": "<rect x='5' y='10.500' width='14' height='10' rx='1.800' F/><path d='M8 10.500V7.500a4 4 0 0 1 8 0v3' L/>",
	"destrancar": "<rect x='5' y='10.500' width='14' height='10' rx='1.800' F/><path d='M8 10.500V7.500a4 4 0 0 1 7.700-1.600' L/>",
	"girar_esq": "<path d='M5 4.500V9h4.500' L/><path d='M5.300 9A7.500 7.500 0 1 1 4.500 13' L/>", "girar_dir": "<path d='M19 4.500V9h-4.500' L/><path d='M18.700 9A7.500 7.500 0 1 0 19.500 13' L/>",
	"virar": "<path d='M12 3v18' L stroke-dasharray='2.500 2.500'/><path d='M9 7v10H3.500zM15 7v10h5.500z' F/>",
	"escala": "<path d='M14 4h6v6M20 4l-7 7M10 20H4v-6M4 20l7-7' L/>",
	"link": "<path d='M10 14a4 4 0 0 0 5.700 0l3-3A4 4 0 0 0 13 5.300l-1 1M14 10a4 4 0 0 0-5.700 0l-3 3A4 4 0 0 0 11 18.700l1-1' L/>",
	"espada": "<path d='M20.500 3.500 9.800 14.200M20.500 3.500l-.8 4-8 8M20.500 3.500l-4 .8-8 8' L/><path d='M6 11.500l6.500 6.500M8 16l-4.500 4.500' L stroke-width='2.600'/>",
	"escudo": "<path d='M12 3l7.500 2.500v6c0 4.600-3 7.800-7.500 9.500-4.500-1.700-7.500-4.900-7.500-9.500v-6z' F/>",
	"coracao": "<path d='M12 20.500S3.500 15.300 3.500 9.300A4.500 4.500 0 0 1 12 7a4.500 4.500 0 0 1 8.500 2.300c0 6-8.500 11.200-8.500 11.200z' F/>",
	"passar": "<path d='M5 5l9 7-9 7z' F/><path d='M17.500 5v14' L stroke-width='2.800'/>", "voltar": "<path d='M14.500 5 7.500 12l7 7' L stroke-width='2.600'/>", "ir": "<path d='M7 4.500 18.500 12 7 19.500z' F/>",
	"acima": "<path d='M5 14.500 12 7.500l7 7' L stroke-width='2.600'/>", "abaixo": "<path d='M5 9.500l7 7 7-7' L stroke-width='2.600'/>",
	"fechar": "<path d='M6 6l12 12M18 6 6 18' L stroke-width='2.400'/>", "opcoes": "<circle cx='5.500' cy='12' r='2' F/><circle cx='12' cy='12' r='2' F/><circle cx='18.500' cy='12' r='2' F/>",
	"pasta": "<path d='M3 7a2 2 0 0 1 2-2h4l2 2.500h8a2 2 0 0 1 2 2V17a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z' L/>",
	"relogio": "<circle cx='12' cy='12' r='8.500' L/><path d='M12 7v5.300l3.500 2' L/>",
	"imagem": "<rect x='3.500' y='4.500' width='17' height='15' rx='1.800' L/><circle cx='8.700' cy='9.500' r='1.600' F/><path d='M4 17l5-4.500 3.500 3 3.500-3.500 4.500 4' L/>",
	"partes": "<path d='M12 3 21 8l-9 5-9-5z' F/><path d='M3.500 12.500 12 17.200l8.500-4.700M3.500 16.500 12 21.200l8.500-4.700' L/>",
	"cor": "<path d='M12 3s6.500 6.800 6.500 11.300a6.500 6.500 0 0 1-13 0C5.500 9.800 12 3 12 3z' F/>",
	"grupo": "<circle cx='8.500' cy='8' r='3' F/><circle cx='16' cy='9' r='2.500' F/><path d='M2.800 18.500c0-3.600 2.300-5.500 5.700-5.500s5.700 1.900 5.700 5.500z' F/><path d='M15.700 18.500h5.500c0-3.200-1.800-5-5-5-.6 0-1 .1-1.500.2.700 1.200 1 2.800 1 4.800z' F/>",
	"monitor": "<rect x='3' y='4.500' width='18' height='12' rx='1.800' L/><path d='M8.500 20h7M12 16.500V20' L/>",
	"camera": "<path d='M3 8.500A1.500 1.500 0 0 1 4.500 7H8l1.500-2.500h5L16 7h3.500A1.500 1.500 0 0 1 21 8.500v9a1.500 1.500 0 0 1-1.500 1.500h-15A1.500 1.500 0 0 1 3 17.500z' L/><circle cx='12' cy='12.700' r='3.400' L/>",
	"guardar": "<path d='M3.500 4.500h17v4.500h-17z' F/><path d='M5 9.500v10h14v-10M9.500 13h5' L/>",
	"nota": "<path d='M5 3.500h14v17H5zM8.500 8h7M8.500 12h7M8.500 16h4' L/>", "certo": "<path d='M5 12.500 10 17.500 19.500 7' L stroke-width='2.800'/>",
	"sol": "<circle cx='12' cy='12' r='4' F/><path d='M12 2.500v2.500M12 19v2.500M2.500 12H5M19 12h2.500M5.300 5.300l1.700 1.700M17 17l1.700 1.700M5.300 18.700 7 17M17 7l1.700-1.700' L/>",
	"cidade": "<path d='M2.500 20.500v-8l3.500-3.500 3.500 3.500v-6L13 2.500l3.500 4v5l2-1.800 3 2.800v8h-6.500v-4a2 2 0 0 0-4 0v4z' F/>", "masmorra": "<path d='M4 21V11a8 8 0 0 1 16 0v10z' F/><path d='M8 21V11M12 21V7.500M16 21V11M6.500 14.500h11' fill='none' stroke='#000' stroke-opacity='.6' stroke-width='1.600'/>", "redondo": "<circle cx='12' cy='12' r='8.500' L/><path d='M12 3.500v3.500M12 17v3.500M3.500 12H7M17 12h3.500' L/>", "quadrado": "<rect x='4' y='4' width='16' height='16' rx='1.500' L/><path d='M12 4v3M12 17v3M4 12h3M17 12h3' L/>",
	"mesa": "<path d='M2.500 8h19v3.500h-19z' F/><path d='M5.500 11.500V19M18.500 11.500V19' L stroke-width='2.600'/>", "subir": "<path d='M12 20V5M6 11l6-6 6 6' L/>", "descer": "<path d='M12 4v15M6 13l6 6 6-6' L/>"}
static var _g := {}
static func svg(n: String) -> String:
	return "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24'>" + S[n].replace(" L ", " fill='none' stroke='#fff' stroke-linecap='round' stroke-linejoin='round' SW ").replace(" L/>", " fill='none' stroke='#fff' stroke-linecap='round' stroke-linejoin='round' SW/>").replace(" F/>", " fill='#fff'/>").replace("<g G>", "<g fill='none' stroke='#fff' stroke-linecap='round'>") + "</svg>"
static func textura(n: String, tam := 18) -> Texture2D:
	var k := "%s%d" % [n, tam]
	if _g.has(k): return _g[k]
	var t := svg(n); var re := RegEx.create_from_string("SW( stroke-width='[0-9.]+')?")      # quem não diz a espessura usa 2
	var s := ""; var de := 0
	for m in re.search_all(t): s += t.substr(de, m.get_start() - de) + (m.get_string(1) if m.get_string(1) != "" else ("" if "stroke-width" in t.substr(m.get_end(), t.find(">", m.get_end()) - m.get_end()) else " stroke-width='2'")); de = m.get_end()
	s += t.substr(de); _g[k] = de_svg(s, tam * 2 / 24.0); return _g[k]
static func de_svg(s: String, escala: float) -> ImageTexture:
	var i := Image.new()
	if i.load_svg_from_string(s, escala) != OK: push_error("ícone com defeito: " + s.left(200)); return null
	i.fix_alpha_edges(); return ImageTexture.create_from_image(i)
