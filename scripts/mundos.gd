class_name Mundos
## Lista dos mundos, na ordem em que aparecem. Um mundo novo entra aqui.

const LISTA: Array[Dictionary] = [
	{
		"nome": "World 1 - Begin",
		"fundo": Color(0, 0, 0),
		"plataforma": Color(1, 1, 1),
		"topo": Color(1, 1, 1),
		"placar": Color(0.16, 0.16, 0.17),
		"floresta": false,
		"objetos": {},
	},
	{
		"nome": "World 2 - Forest",
		"fundo": Color(0.03, 0.09, 0.07),
		"plataforma": Color(0.62, 0.42, 0.24),
		"topo": Color(0.5, 0.88, 0.36),
		"placar": Color(0.13, 0.27, 0.19),
		"floresta": true,
		# Chance de vir um evento; o resto é plataforma. Em "objetos", o peso de
		# cada evento entre eles.
		"evento": 0.35,
		"objetos": {"barril": 0.25, "cipo": 0.25, "cachoeira": 0.25, "aranha": 0.25},
		# Chance de cada plataforma ser areia movediça, fora do sorteio acima.
		"areia": 0.10,
	},
	{
		"nome": "World 3 - Circus",
		"fundo": Color(0.13, 0.03, 0.06),
		"plataforma": Color(0.93, 0.7, 0.24),
		"topo": Color(1.0, 0.93, 0.75),
		"placar": Color(0.45, 0.16, 0.14),
		"floresta": false,
		"circo": true, # Lona no fundo, e líquido roxo escorrendo das plataformas.
		# Chance de cada plataforma ser especial. O que falta para 1 é plataforma simples.
		"objetos": {"gelo_fino": 0.16, "escorrega": 0.16, "trampolim": 0.16, "bolha": 0.16, "anel": 0.16},
	},
	{
		"nome": "World 4 - Beach",
		"fundo": Color(0.1, 0.27, 0.42),
		"plataforma": Color(0.93, 0.8, 0.52),
		"topo": Color(1.0, 0.94, 0.74),
		"placar": Color(0.24, 0.44, 0.58),
		"floresta": false,
		"praia": true, # Céu, mar e areia no fundo.
		"objetos": {},
		# Chance de vir a plataforma que cai depois de uma comum, e depois de outra que cai.
		"cai": 0.35,
		"cai_repete": 0.7,
		# Chance de vir a nuvem depois de uma comum. Nunca duas seguidas.
		"nuvem": 0.25,
		# Chance de vir a plataforma que anda, com o alvo dela. Nunca duas seguidas.
		"anda": 0.2,
	},
	{
		"nome": "World 5 - Stars",
		"fundo": Color(0.13, 0.08, 0.3),
		"plataforma": Color(0.68, 0.62, 0.92),
		"topo": Color(0.95, 0.91, 0.82),
		"placar": Color(0.36, 0.29, 0.62),
		"floresta": false,
		"estrelas": true, # Céu estrelado no fundo.
		"objetos": {},
		# Primeiro sorteio: a chance de vir plataforma comum. O resto (30%) é
		# evento, com o peso de cada um abaixo. Buraco nunca vem duas vezes seguidas.
		"comum": 0.7,
		"bloco": 40,
		"portal": 40,
		"buraco": 20,
		# Se veio comum, a chance de ela virar um planetinha. Nunca dois seguidos.
		"planeta": 0.3,
		# Chance de cada plataforma ser destruída por um cometa antes da hora.
		"cometa": 0.1,
		# A chance acima sobe com a dificuldade até este teto, na dificuldade 70.
		"cometa_no_maximo": 0.3,
	},
]
