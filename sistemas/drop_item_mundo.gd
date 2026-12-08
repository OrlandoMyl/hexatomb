extends Node2D

const CATALOGO := preload("res://sistemas/catalogo_itens.gd")
const CAMINHO_BADGE_MOCHILA := "res://interface/assets/south_cluster/badge_backpack_alert.png"

var item_id: String = ""
var nome_criatura: String = "Item no chão"
var _quantidade: int = 0
var _itens_conteudo: Array[Dictionary] = []
var _sprite: Sprite2D


func configurar(novo_item_id: String, quantidade: int = 1) -> void:
	item_id = novo_item_id
	_quantidade = maxi(0, quantidade)
	var item: Dictionary = CATALOGO.obter_item(item_id)
	if not item.is_empty():
		nome_criatura = str(item.get("name", nome_criatura))
		name = "Drop_" + item_id


func configurar_conteudos(conteudos: Array[Dictionary]) -> void:
	_itens_conteudo.clear()
	for conteudo: Dictionary in conteudos:
		var id: String = str(conteudo.get("id", ""))
		var quantidade: int = maxi(0, int(conteudo.get("count", 1)))
		if CATALOGO.obter_item(id).is_empty():
			push_warning("Mochila dropada contém um item ausente do catálogo: " + id)
			continue
		for _indice: int in range(quantidade):
			_itens_conteudo.append({"id": id})


func _ready() -> void:
	if item_id.is_empty() or _quantidade <= 0 or CATALOGO.obter_item(item_id).is_empty():
		push_warning("Drop no mundo descartado: item ou quantidade inválida.")
		queue_free()
		return
	y_sort_enabled = true
	add_to_group("lootavel")
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.texture = CATALOGO.criar_icone(item_id, true)
	_sprite.z_index = 0
	_sprite.z_as_relative = true
	_sprite.y_sort_enabled = true
	add_child(_sprite)
	if not _itens_conteudo.is_empty():
		var textura_badge: Texture2D = load(CAMINHO_BADGE_MOCHILA) as Texture2D
		if textura_badge == null:
			push_error("Drop no mundo: não foi possível carregar " + CAMINHO_BADGE_MOCHILA)
		else:
			var badge := Sprite2D.new()
			badge.name = "BackpackAlertBadge"
			badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			badge.texture = textura_badge
			badge.position = Vector2(8.0, -8.0)
			badge.z_index = 31
			add_child(badge)


func obter_itens_loot() -> Array[String]:
	var itens: Array[String] = []
	var item: Dictionary = CATALOGO.obter_item(item_id)
	var nome: String = str(item.get("name", ""))
	for _indice: int in range(_quantidade):
		itens.append(nome)
	for conteudo: Dictionary in _itens_conteudo:
		var conteudo_data: Dictionary = CATALOGO.obter_item(str(conteudo.get("id", "")))
		itens.append(str(conteudo_data.get("name", "")))
	return itens


func tem_loot_disponivel() -> bool:
	return is_inside_tree() and not is_queued_for_deletion() and (_quantidade > 0 or not _itens_conteudo.is_empty())


func adicionar_item_dropado(novo_item_id: String, quantidade: int = 1) -> Dictionary:
	var item: Dictionary = CATALOGO.obter_item(novo_item_id)
	if item.is_empty() or quantidade <= 0:
		return {"ok": false, "reason": "Item inválido para o container."}
	for _indice: int in range(quantidade):
		_itens_conteudo.append({"id": novo_item_id, "count": 1})
	add_to_group("lootavel")
	return {"ok": true, "reason": ""}


func eh_cadaver_ativo() -> bool:
	return tem_loot_disponivel()


func lootear_item(indice: int, _jogador: Node2D = null) -> String:
	if not tem_loot_disponivel() or indice < 0 or indice >= _quantidade + _itens_conteudo.size():
		return ""
	var loot_id: String = item_id
	if indice < _quantidade:
		_quantidade -= 1
	else:
		var conteudo: Dictionary = _itens_conteudo.pop_at(indice - _quantidade)
		loot_id = str(conteudo.get("id", ""))
	var item: Dictionary = CATALOGO.obter_item(loot_id)
	if _quantidade <= 0:
		if _itens_conteudo.is_empty():
			remove_from_group("lootavel")
			queue_free()
	return str(item.get("name", ""))


func lootear_tudo(_jogador: Node2D = null) -> Array[String]:
	var itens: Array[String] = obter_itens_loot()
	if itens.is_empty():
		return itens
	_quantidade = 0
	_itens_conteudo.clear()
	remove_from_group("lootavel")
	queue_free()
	return itens
