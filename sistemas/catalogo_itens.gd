extends RefCounted

const PASTA_ATLAS: String = "res://interface/atlas/"
const COLUNAS_ATLAS: int = 16
const ITENS: Dictionary = {
	"health_potion": {
		"id": "health_potion",
		"name": "Poção de Vida",
		"size": "pequeno",
		"stackable": true,
		"max_stack": 10,
		"weight": 0.2,
		"hud_icon_idx": 0,
		"world_icon_idx": 0,
		"cooldown_ticks": 2,
		"action_type": "consume",
		"heal_ratio": 0.35,
		"rarity": "Comum",
		"attributes": "Recupera 35% da vida máxima.",
		"requirements": "Nenhum",
		"description": "Poção de cura de uso rápido."
	},
	"cobalt_shell": {
		"id": "cobalt_shell",
		"name": "Carapaça de Cobalto",
		"size": "medio",
		"stackable": false,
		"max_stack": 1,
		"weight": 2.4,
		"hud_icon_idx": 1,
		"world_icon_idx": 1,
		"cooldown_ticks": 0,
		"action_type": "",
		"rarity": "Incomum",
		"attributes": "Material resistente.",
		"requirements": "Nenhum",
		"description": "Uma carapaça azulada retirada do caranguejo."
	},
	"blue_claw": {
		"id": "blue_claw",
		"name": "Pinça Azulada",
		"size": "medio",
		"stackable": false,
		"max_stack": 1,
		"weight": 1.8,
		"hud_icon_idx": 2,
		"world_icon_idx": 2,
		"cooldown_ticks": 0,
		"action_type": "",
		"rarity": "Incomum",
		"attributes": "Material de criação.",
		"requirements": "Nenhum",
		"description": "Uma pinça azulada, útil para futuras receitas."
	},
	"tide_crystal": {
		"id": "tide_crystal",
		"name": "Cristal de Maré",
		"size": "pequeno",
		"stackable": true,
		"max_stack": 20,
		"weight": 0.3,
		"hud_icon_idx": 3,
		"world_icon_idx": 3,
		"cooldown_ticks": 0,
		"action_type": "",
		"rarity": "Raro",
		"attributes": "Material mágico.",
		"requirements": "Nenhum",
		"description": "Um cristal que guarda a energia das marés."
	},
	"ancient_coins": {
		"id": "ancient_coins",
		"name": "Moedas Antigas",
		"size": "pequeno",
		"stackable": true,
		"max_stack": 99,
		"weight": 0.05,
		"hud_icon_idx": 4,
		"world_icon_idx": 4,
		"cooldown_ticks": 0,
		"action_type": "",
		"rarity": "Comum",
		"attributes": "Moeda antiga.",
		"requirements": "Nenhum",
		"description": "Moedas gastas pelo tempo."
	},
	"traveler_pack": {
		"id": "traveler_pack",
		"name": "Mochila de Explorador",
		"size": "grande",
		"stackable": false,
		"max_stack": 1,
		"weight": 2.0,
		"hud_icon_idx": 5,
		"world_icon_idx": 5,
		"cooldown_ticks": 0,
		"action_type": "equip",
		"equipment_slot": "back",
		"extra_medium_slots": 2,
		"extra_large_slots": 1,
		"capacity_bonus": 40.0,
		"rarity": "Comum",
		"attributes": "+2 cargas médias, +1 carga grande, +40 CAP.",
		"requirements": "Costas",
		"description": "Mochila inicial que libera carga extra."
	}
}


static func obter_item(item_id: String) -> Dictionary:
	var item: Variant = ITENS.get(item_id, null)
	if not item is Dictionary:
		return {}
	return (item as Dictionary).duplicate(true)


static func obter_id_por_nome(nome: String) -> String:
	var nome_normalizado: String = nome.strip_edges().to_lower()
	for item_id: String in ITENS:
		if str(ITENS[item_id].get("name", "")).to_lower() == nome_normalizado:
			return item_id
	return ""


static func criar_icone(item_id: String, mundo: bool = false) -> AtlasTexture:
	var item: Dictionary = obter_item(item_id)
	if item.is_empty():
		return null

	var tamanho_celula: int = 16 if mundo else 24
	var chave_indice: String = "world_icon_idx" if mundo else "hud_icon_idx"
	var caminho: String = PASTA_ATLAS + ("atlas_mundo_16x16_sheet.png" if mundo else "atlas_hud_24x24_sheet.png")
	var sheet: Texture2D = load(caminho) as Texture2D
	if sheet == null:
		push_warning("Catálogo de itens: sheet não encontrado: " + caminho)
		return null

	if sheet.get_width() < COLUNAS_ATLAS * tamanho_celula:
		push_warning("Catálogo de itens: o atlas precisa ter 16 colunas: " + caminho)
		return null

	var colunas: int = COLUNAS_ATLAS
	var linhas: int = floori(float(sheet.get_height()) / float(tamanho_celula))
	var indice: int = int(item.get(chave_indice, -1))
	if colunas <= 0 or linhas <= 0 or indice < 0 or indice >= colunas * linhas:
		push_warning("Catálogo de itens: índice de ícone inválido para " + item_id + ".")
		return null

	var coluna: int = indice % colunas
	var linha: int = floori(float(indice) / float(colunas))
	var icone := AtlasTexture.new()
	icone.atlas = sheet
	icone.region = Rect2(
		float(coluna * tamanho_celula),
		float(linha * tamanho_celula),
		float(tamanho_celula),
		float(tamanho_celula)
	)
	return icone
