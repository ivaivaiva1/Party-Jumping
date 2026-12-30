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
		"nome": "World 3 - Ice",
		"fundo": Color(0.05, 0.09, 0.18),
		"plataforma": Color(0.55, 0.68, 0.82),
		"topo": Color(0.95, 0.98, 1.0),
		"placar": Color(0.14, 0.23, 0.38),
		"floresta": false,
		"gelo": true, # Montanhas e neve no fundo.
		# Chance de cada plataforma ser especial. O que falta para 1 é plataforma simples.
		"objetos": {"gelo_fino": 0.16, "escorrega": 0.16, "trampolim": 0.16, "bolha": 0.16, "anel": 0.16},
	},
]
