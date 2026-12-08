extends Node

signal inventario_alterado

const CATALOGO := preload("res://sistemas/catalogo_itens.gd")
const DROP_MUNDO := preload("res://sistemas/drop_item_mundo.gd")
const QUANTIDADE_SLOTS_MOCHILA: int = 20
const SLOTS_EQUIPAMENTO: Array[String] = [
	"head", "torso", "feet", "jewel_1", "jewel_2", "hand_1", "hand_2", "back"
]

@export_range(0, 20, 1) var pocoes_iniciais: int = 2
@export var mochila_inicial: bool = true

var _jogador: Node2D
var _mochila: Array[Dictionary] = []
var _carga_media: Array[Dictionary] = []
var _carga_grande: Array[Dictionary] = []
var _equipamento: Dictionary = {}
var _favoritos: Array[String] = []


func _ready() -> void:
	_jogador = get_parent() as Node2D
	_mochila.resize(QUANTIDADE_SLOTS_MOCHILA)
	for indice: int in range(_mochila.size()):
		_mochila[indice] = {}
	for slot: String in SLOTS_EQUIPAMENTO:
		_equipamento[slot] = ""
	_favoritos.resize(6)
	for indice: int in range(_favoritos.size()):
		_favoritos[indice] = ""

	if mochila_inicial:
		_equipamento["back"] = "traveler_pack"
		_atualizar_cargas_extras()
	for indice: int in range(pocoes_iniciais):
		if not _guardar_um_item("health_potion", CATALOGO.obter_item("health_potion")):
			push_warning("Inventário: não foi possível colocar a poção inicial.")
			break
	_publicar_mudanca()


func obter_snapshot() -> Dictionary:
	return {
		"backpack": _duplicar_slots(_mochila),
		"medium": _duplicar_slots(_carga_media),
		"large": _duplicar_slots(_carga_grande),
		"equipment": _equipamento.duplicate(true),
		"favorites": _favoritos.duplicate(),
		"capacity": obter_capacidade_maxima(),
		"weight": obter_peso_total()
	}


func obter_slot_mochila(indice: int) -> Dictionary:
	if indice < 0 or indice >= _mochila.size():
		return {}
	return _mochila[indice].duplicate(true)


func obter_slot_carga(tipo: String, indice: int) -> Dictionary:
	var slots: Array[Dictionary] = []
	if tipo == "medium":
		slots = _carga_media
	elif tipo == "large":
		slots = _carga_grande
	if indice < 0 or indice >= slots.size():
		return {}
	return slots[indice].duplicate(true)


func obter_equipamento(slot: String) -> String:
	return str(_equipamento.get(slot, ""))


func esta_equipado(item_id: String) -> bool:
	return not item_id.is_empty() and _equipamento.values().has(item_id)


func obter_favorito(indice: int) -> String:
	if indice < 0 or indice >= _favoritos.size():
		return ""
	return _favoritos[indice]


func obter_dados_item(item_id: String) -> Dictionary:
	var item: Dictionary = CATALOGO.obter_item(item_id)
	if item.is_empty():
		return {}
	item["icon"] = CATALOGO.criar_icone(item_id)
	item["count"] = obter_quantidade(item_id)
	return item


func obter_quantidade(item_id: String) -> int:
	return _contar_item(_mochila, item_id) + _contar_item(_carga_media, item_id) + _contar_item(_carga_grande, item_id)


func obter_contagem_carga(tipo: String) -> int:
	if tipo == "medium":
		return _carga_media.size()
	if tipo == "large":
		return _carga_grande.size()
	return 0


func obter_peso_total() -> float:
	var peso: float = _peso_slots(_mochila) + _peso_slots(_carga_media) + _peso_slots(_carga_grande)
	for item_id: Variant in _equipamento.values():
		peso += _peso_item(str(item_id), 1)
	return peso


func obter_capacidade_maxima() -> float:
	var capacidade_base: float = 120.0
	if is_instance_valid(_jogador) and "capacidade_maxima" in _jogador:
		capacidade_base = float(_jogador.get("capacidade_maxima"))
	var mochila: Dictionary = CATALOGO.obter_item(str(_equipamento.get("back", "")))
	return maxf(1.0, capacidade_base + float(mochila.get("capacity_bonus", 0.0)))


func obter_razao_carga() -> float:
	return obter_peso_total() / obter_capacidade_maxima()


func tentar_adicionar_drop(nome_item: String) -> Dictionary:
	var item_id: String = CATALOGO.obter_id_por_nome(nome_item)
	if item_id.is_empty():
		push_warning("Drop desconhecido ignorado com segurança: " + nome_item)
		return {"ok": false, "reason": "Item não catalogado.", "item_id": ""}
	return adicionar_item(item_id, 1)


func adicionar_item(item_id: String, quantidade: int = 1) -> Dictionary:
	var item: Dictionary = CATALOGO.obter_item(item_id)
	if item.is_empty() or quantidade <= 0:
		push_warning("Inventário: item ou quantidade inválida ao adicionar.")
		return {"ok": false, "reason": "Item ou quantidade inválida.", "item_id": item_id}

	var adicionados: int = 0
	for _indice: int in range(quantidade):
		if not _guardar_um_item(item_id, item):
			for _rollback: int in range(adicionados):
				_remover_um_item(item_id, false)
			return {"ok": false, "reason": "Sem espaço nos slots disponíveis.", "item_id": item_id}
		adicionados += 1

	_limpar_favoritos_sem_carga()
	_publicar_mudanca()
	return {
		"ok": true,
		"reason": "",
		"item_id": item_id,
		"overloaded": obter_razao_carga() > 1.0
	}


func validar_acao_item(item_id: String, action_type: String) -> Dictionary:
	var item: Dictionary = CATALOGO.obter_item(item_id)
	if item.is_empty():
		return {"ok": false, "reason": "Item não encontrado no catálogo."}
	var tipo_acao: String = str(item.get("action_type", ""))
	if action_type == "discard":
		if _equipamento.get("back", "") == item_id:
			return {"ok": true, "reason": ""}
		if obter_quantidade(item_id) <= 0:
			return {"ok": false, "reason": "O item não está na mochila."}
		return {"ok": true, "reason": ""}
	if obter_quantidade(item_id) <= 0:
		return {"ok": false, "reason": "O item não está na mochila."}
	if action_type == "use_equip" or action_type == "use":
		action_type = tipo_acao
	if action_type != tipo_acao or tipo_acao.is_empty():
		return {"ok": false, "reason": "Este item não suporta essa ação."}

	if tipo_acao == "consume" and is_instance_valid(_jogador):
		if not ("vida_atual" in _jogador) or not ("vida_maxima" in _jogador):
			return {"ok": false, "reason": "O jogador não expõe os valores de vida necessários."}
		if int(_jogador.get("vida_atual")) >= int(_jogador.get("vida_maxima")):
			return {"ok": false, "reason": "Vida já está cheia."}
	return {"ok": true, "reason": ""}


func executar_acao_item(item_id: String, action_type: String) -> Dictionary:
	var validacao: Dictionary = validar_acao_item(item_id, action_type)
	if not bool(validacao.get("ok", false)):
		return validacao
	if action_type == "discard":
		return descartar_item(item_id)

	var item: Dictionary = CATALOGO.obter_item(item_id)
	var tipo_acao: String = str(item.get("action_type", ""))
	if action_type == "use_equip" or action_type == "use":
		action_type = tipo_acao
	if action_type == "equip":
		if not _equipar_item(item_id, item):
			return {"ok": false, "reason": "Não há espaço para guardar o equipamento substituído."}
		return {"ok": true, "reason": ""}
	if action_type == "consume":
		return _consumir_item(item_id, item)
	return {"ok": false, "reason": "Ação de item não implementada: " + action_type}


func descartar_item(item_id: String, posicao_mundo: Vector2 = Vector2.INF) -> Dictionary:
	var item: Dictionary = CATALOGO.obter_item(item_id)
	if item.is_empty():
		return {"ok": false, "reason": "O item não está na mochila."}
	var cena: Node = get_tree().current_scene
	if not is_instance_valid(cena) or cena.is_queued_for_deletion() or not cena.is_inside_tree():
		return {"ok": false, "reason": "Não há cena ativa para soltar o item."}
	if not is_instance_valid(_jogador) or _jogador.is_queued_for_deletion() or not _jogador.is_inside_tree():
		return {"ok": false, "reason": "Jogador indisponível para posicionar o drop."}
	var drop: Node2D = Node2D.new()
	drop.set_script(DROP_MUNDO)
	drop.call("configurar", item_id, 1)
	var descartar_mochila: bool = str(_equipamento.get("back", "")) == item_id
	if descartar_mochila:
		var conteudos: Array[Dictionary] = []
		for slot: Dictionary in _carga_media + _carga_grande:
			if not str(slot.get("id", "")).is_empty():
				conteudos.append(slot.duplicate(true))
		drop.call("configurar_conteudos", conteudos)
	elif not _remover_um_item(item_id, false):
		return {"ok": false, "reason": "O item não pôde ser removido da mochila."}

	cena.add_child(drop)
	drop.global_position = _jogador.global_position if posicao_mundo == Vector2.INF else posicao_mundo
	if descartar_mochila:
		_equipamento["back"] = ""
		_carga_media.clear()
		_carga_grande.clear()
	_limpar_favoritos_sem_carga()
	_publicar_mudanca()
	return {"ok": true, "reason": ""}


func mover_item_entre_slots(tipo_origem: String, indice_origem: int, tipo_destino: String, indice_destino: int) -> Dictionary:
	var slots_origem: Array[Dictionary] = _slots_por_tipo(tipo_origem)
	var slots_destino: Array[Dictionary] = _slots_por_tipo(tipo_destino)
	if slots_origem.is_empty() or slots_destino.is_empty():
		return {"ok": false, "reason": "Tipo de slot inválido."}
	if indice_origem < 0 or indice_origem >= slots_origem.size() or indice_destino < 0 or indice_destino >= slots_destino.size():
		return {"ok": false, "reason": "Índice de slot fora do inventário."}
	if tipo_origem == tipo_destino and indice_origem == indice_destino:
		return {"ok": true, "reason": ""}

	var origem: Dictionary = slots_origem[indice_origem].duplicate(true)
	var destino: Dictionary = slots_destino[indice_destino].duplicate(true)
	var item_id: String = str(origem.get("id", ""))
	var item: Dictionary = CATALOGO.obter_item(item_id)
	if item_id.is_empty() or item.is_empty():
		return {"ok": false, "reason": "O slot de origem está vazio ou inválido."}
	if not _item_cabe_no_tipo(item, tipo_destino):
		return {"ok": false, "reason": "O item não cabe nesse tipo de carga."}

	var destino_id: String = str(destino.get("id", ""))
	if destino_id.is_empty():
		slots_destino[indice_destino] = origem
		slots_origem[indice_origem] = {}
	elif destino_id == item_id and bool(item.get("stackable", false)):
		var quantidade_origem: int = int(origem.get("count", 1))
		var quantidade_destino: int = int(destino.get("count", 1))
		var limite_pilha: int = maxi(1, int(item.get("max_stack", 1)))
		var transferidos: int = mini(quantidade_origem, limite_pilha - quantidade_destino)
		if transferidos <= 0:
			return {"ok": false, "reason": "A pilha de destino já está cheia."}
		destino["count"] = quantidade_destino + transferidos
		slots_destino[indice_destino] = destino
		if transferidos == quantidade_origem:
			slots_origem[indice_origem] = {}
		else:
			origem["count"] = quantidade_origem - transferidos
			slots_origem[indice_origem] = origem
	else:
		var item_destino: Dictionary = CATALOGO.obter_item(destino_id)
		if item_destino.is_empty() or not _item_cabe_no_tipo(item_destino, tipo_origem):
			return {"ok": false, "reason": "Não é possível trocar esses itens entre os contêineres."}
		slots_origem[indice_origem] = destino
		slots_destino[indice_destino] = origem

	_atribuir_slots(tipo_origem, slots_origem)
	if tipo_destino != tipo_origem:
		_atribuir_slots(tipo_destino, slots_destino)
	_limpar_favoritos_sem_carga()
	_publicar_mudanca()
	return {"ok": true, "reason": ""}


func equipar_item_em_slot(item_id: String, slot_equipamento: String) -> Dictionary:
	var item: Dictionary = CATALOGO.obter_item(item_id)
	if item.is_empty() or str(item.get("equipment_slot", "")) != slot_equipamento:
		return {"ok": false, "reason": "Esse item não equipa nesse espaço."}
	if obter_quantidade(item_id) <= 0:
		return {"ok": false, "reason": "O item não está nos slots de carga."}
	if not _equipar_item(item_id, item):
		return {"ok": false, "reason": "Não há espaço para guardar o equipamento substituído."}
	return {"ok": true, "reason": ""}


func mover_equipamento_para_slot(slot_equipamento: String, tipo_destino: String, indice_destino: int) -> Dictionary:
	if not SLOTS_EQUIPAMENTO.has(slot_equipamento):
		return {"ok": false, "reason": "Espaço de equipamento inválido."}
	var item_id: String = str(_equipamento.get(slot_equipamento, ""))
	var item: Dictionary = CATALOGO.obter_item(item_id)
	var slots_destino: Array[Dictionary] = _slots_por_tipo(tipo_destino)
	if item.is_empty() or slots_destino.is_empty():
		return {"ok": false, "reason": "Equipamento ou destino inválido."}
	if indice_destino < 0 or indice_destino >= slots_destino.size():
		return {"ok": false, "reason": "Índice de destino fora do inventário."}
	if not str(slots_destino[indice_destino].get("id", "")).is_empty():
		return {"ok": false, "reason": "O slot de destino precisa estar vazio."}
	if not _item_cabe_no_tipo(item, tipo_destino):
		return {"ok": false, "reason": "O equipamento não cabe nesse tipo de carga."}
	if slot_equipamento == "back":
		for slot: Dictionary in _carga_media + _carga_grande:
			if not str(slot.get("id", "")).is_empty():
				return {"ok": false, "reason": "Esvazie a mochila antes de movê-la para outro slot."}

	slots_destino[indice_destino] = {"id": item_id, "count": 1}
	_atribuir_slots(tipo_destino, slots_destino)
	_equipamento[slot_equipamento] = ""
	if slot_equipamento == "back":
		_carga_media.clear()
		_carga_grande.clear()
	_limpar_favoritos_sem_carga()
	_publicar_mudanca()
	return {"ok": true, "reason": ""}


func descartar_slot(tipo: String, indice: int, posicao_mundo: Vector2 = Vector2.INF) -> Dictionary:
	var slots: Array[Dictionary] = _slots_por_tipo(tipo)
	if slots.is_empty() or indice < 0 or indice >= slots.size():
		return {"ok": false, "reason": "Slot de origem inválido."}
	var slot: Dictionary = slots[indice].duplicate(true)
	var item_id: String = str(slot.get("id", ""))
	var item: Dictionary = CATALOGO.obter_item(item_id)
	if item.is_empty():
		return {"ok": false, "reason": "O slot de origem está vazio ou inválido."}
	var cena: Node = get_tree().current_scene
	if not is_instance_valid(cena) or cena.is_queued_for_deletion() or not cena.is_inside_tree():
		return {"ok": false, "reason": "Não há cena ativa para soltar o item."}
	if not is_instance_valid(_jogador) or _jogador.is_queued_for_deletion() or not _jogador.is_inside_tree():
		return {"ok": false, "reason": "Jogador indisponível para posicionar o drop."}

	var drop: Node2D = Node2D.new()
	drop.set_script(DROP_MUNDO)
	drop.call("configurar", item_id, maxi(1, int(slot.get("count", 1))))
	cena.add_child(drop)
	drop.global_position = _jogador.global_position if posicao_mundo == Vector2.INF else posicao_mundo
	slots[indice] = {}
	_atribuir_slots(tipo, slots)
	_limpar_favoritos_sem_carga()
	_publicar_mudanca()
	return {"ok": true, "reason": ""}


func descartar_equipamento(slot_equipamento: String, posicao_mundo: Vector2 = Vector2.INF) -> Dictionary:
	if not SLOTS_EQUIPAMENTO.has(slot_equipamento):
		return {"ok": false, "reason": "Espaço de equipamento inválido."}
	var item_id: String = str(_equipamento.get(slot_equipamento, ""))
	if item_id.is_empty():
		return {"ok": false, "reason": "O espaço de equipamento está vazio."}
	if slot_equipamento == "back":
		return descartar_item(item_id, posicao_mundo)
	var item: Dictionary = CATALOGO.obter_item(item_id)
	var cena: Node = get_tree().current_scene
	if (
		item.is_empty()
		or not is_instance_valid(cena)
		or cena.is_queued_for_deletion()
		or not cena.is_inside_tree()
		or not is_instance_valid(_jogador)
		or _jogador.is_queued_for_deletion()
		or not _jogador.is_inside_tree()
	):
		return {"ok": false, "reason": "Não foi possível criar o drop do equipamento."}

	var drop: Node2D = Node2D.new()
	drop.set_script(DROP_MUNDO)
	drop.call("configurar", item_id, 1)
	cena.add_child(drop)
	drop.global_position = _jogador.global_position if posicao_mundo == Vector2.INF else posicao_mundo
	_equipamento[slot_equipamento] = ""
	_limpar_favoritos_sem_carga()
	_publicar_mudanca()
	return {"ok": true, "reason": ""}


func descartar_item_em_posicao(item_id: String, posicao_mundo: Vector2) -> Dictionary:
	return descartar_item(item_id, posicao_mundo)


func descartar_slot_em_posicao(tipo: String, indice: int, posicao_mundo: Vector2) -> Dictionary:
	return descartar_slot(tipo, indice, posicao_mundo)


func descartar_equipamento_em_posicao(slot_equipamento: String, posicao_mundo: Vector2) -> Dictionary:
	return descartar_equipamento(slot_equipamento, posicao_mundo)


func remover_item_sem_drop(item_id: String) -> bool:
	if not _remover_um_item(item_id, false):
		return false
	_limpar_favoritos_sem_carga()
	_publicar_mudanca()
	return true


func remover_slot_sem_drop(tipo: String, indice: int) -> Dictionary:
	var slots: Array[Dictionary] = _slots_por_tipo(tipo)
	if slots.is_empty() or indice < 0 or indice >= slots.size():
		return {"ok": false, "reason": "Slot inválido."}
	if str(slots[indice].get("id", "")).is_empty():
		return {"ok": false, "reason": "O slot está vazio."}
	slots[indice] = {}
	_atribuir_slots(tipo, slots)
	_limpar_favoritos_sem_carga()
	_publicar_mudanca()
	return {"ok": true, "reason": ""}


func remover_equipamento_sem_drop(slot_equipamento: String) -> Dictionary:
	if not SLOTS_EQUIPAMENTO.has(slot_equipamento):
		return {"ok": false, "reason": "Espaço de equipamento inválido."}
	if str(_equipamento.get(slot_equipamento, "")).is_empty():
		return {"ok": false, "reason": "O espaço está vazio."}
	_equipamento[slot_equipamento] = ""
	_limpar_favoritos_sem_carga()
	_publicar_mudanca()
	return {"ok": true, "reason": ""}


func definir_favorito(indice: int, item_id: String) -> bool:
	if indice < 0 or indice >= _favoritos.size():
		push_warning("Inventário: índice de favorito fora da faixa.")
		return false
	if not item_id.is_empty() and (CATALOGO.obter_item(item_id).is_empty() or obter_quantidade(item_id) <= 0):
		push_warning("Inventário: favoritos só podem apontar para itens carregados.")
		return false

	for outro_indice: int in range(_favoritos.size()):
		if outro_indice != indice and _favoritos[outro_indice] == item_id and not item_id.is_empty():
			_favoritos[outro_indice] = ""
	_favoritos[indice] = item_id
	_publicar_mudanca()
	return true


func alternar_favorito(item_id: String) -> bool:
	if item_id.is_empty() or obter_quantidade(item_id) <= 0:
		push_warning("Inventário: não é possível favoritar um item que não está na mochila.")
		return false
	for indice: int in range(_favoritos.size()):
		if _favoritos[indice] == item_id:
			return definir_favorito(indice, "")
	for indice: int in range(_favoritos.size()):
		if _favoritos[indice].is_empty():
			return definir_favorito(indice, item_id)
	push_warning("Inventário: os seis favoritos já estão ocupados.")
	return false


func _consumir_item(item_id: String, item: Dictionary) -> Dictionary:
	if not is_instance_valid(_jogador):
		return {"ok": false, "reason": "Jogador indisponível."}
	var vida_maxima: int = int(_jogador.get("vida_maxima"))
	var vida_atual: int = int(_jogador.get("vida_atual"))
	var cura: int = mini(vida_maxima - vida_atual, maxi(1, int(round(float(vida_maxima) * float(item.get("heal_ratio", 0.0))))))
	if cura <= 0:
		return {"ok": false, "reason": "Vida já está cheia."}

	_jogador.set("vida_atual", vida_atual + cura)
	if _jogador.has_method("_atualizar_barra_vida"):
		_jogador.call("_atualizar_barra_vida")
	if _jogador.has_method("_notificar_status_hud"):
		_jogador.call("_notificar_status_hud")
	if _jogador.has_signal("cura_realizada"):
		_jogador.emit_signal("cura_realizada", cura, str(item.get("name", "Item")))
	if _jogador.has_method("_criar_texto_flutuante"):
		_jogador.call("_criar_texto_flutuante", "+" + str(cura), Color(0.2, 1.0, 0.4))
	if item_id == "health_potion":
		if "som_pocao" in _jogador and _jogador.has_method("_tocar_sfx"):
			_jogador.call("_tocar_sfx", _jogador.get("som_pocao"), 1.05)
		if _jogador.has_method("_criar_particulas_pixel"):
			_jogador.call("_criar_particulas_pixel", _jogador.global_position + Vector2(0, -12), 14, Color(0.2, 1.0, 0.45), 1.0)
	if not _remover_um_item(item_id, false):
		push_warning("Inventário: efeito aplicado, mas a carga do consumível não foi localizada para remoção.")
		return {"ok": false, "reason": "O item não pôde ser consumido."}
	_limpar_favoritos_sem_carga()
	_publicar_mudanca()
	if item_id == "health_potion":
		var restantes: int = obter_quantidade(item_id)
		get_tree().call_group(
			"interface",
			"registrar_log",
			"Consumindo uma das %d poções restantes" % restantes,
			"sistema"
		)
	return {"ok": true, "reason": ""}


func _equipar_item(item_id: String, item: Dictionary) -> bool:
	var slot: String = str(item.get("equipment_slot", ""))
	if not SLOTS_EQUIPAMENTO.has(slot):
		return false
	var origem: Dictionary = _encontrar_slot(item_id)
	if origem.is_empty():
		return false

	var equipamento_atual: String = str(_equipamento.get(slot, ""))
	var medium_novo: int = int(item.get("extra_medium_slots", _carga_media.size())) if slot == "back" else _carga_media.size()
	var large_novo: int = int(item.get("extra_large_slots", _carga_grande.size())) if slot == "back" else _carga_grande.size()
	var overflow: int = _contar_overflow(_carga_media, medium_novo, "medium", origem) + _contar_overflow(_carga_grande, large_novo, "large", origem)
	var espacos_base: int = _contar_slots_vazios(_mochila)
	if origem.get("container") == "backpack":
		espacos_base += 1
	var espacos_necessarios: int = overflow + (1 if not equipamento_atual.is_empty() else 0)
	if espacos_base < espacos_necessarios:
		return false

	if not _remover_slot(origem):
		return false
	if not equipamento_atual.is_empty() and not _guardar_na_mochila(equipamento_atual):
		push_warning("Inventário: falha ao guardar o equipamento substituído após validação.")
		return false
	_mover_overflow_para_mochila(_carga_media, medium_novo)
	_mover_overflow_para_mochila(_carga_grande, large_novo)
	_carga_media.resize(maxi(0, medium_novo))
	_carga_grande.resize(maxi(0, large_novo))
	_equipamento[slot] = item_id
	_limpar_favoritos_sem_carga()
	_publicar_mudanca()
	return true


func _guardar_um_item(item_id: String, item: Dictionary) -> bool:
	var tamanho: String = str(item.get("size", "pequeno"))
	if bool(item.get("stackable", false)):
		for indice: int in range(_mochila.size()):
			if str(_mochila[indice].get("id", "")) == item_id:
				var contagem: int = int(_mochila[indice].get("count", 0))
				if contagem < int(item.get("max_stack", 1)):
					var slot: Dictionary = _mochila[indice]
					slot["count"] = contagem + 1
					_mochila[indice] = slot
					return true

	if _guardar_na_mochila(item_id):
		return true
	if tamanho == "medio":
		return _guardar_em_slot_vazio(_carga_media, item_id)
	if tamanho == "grande":
		return _guardar_em_slot_vazio(_carga_grande, item_id)
	return false


func _guardar_na_mochila(item_id: String) -> bool:
	return _guardar_em_slot_vazio(_mochila, item_id)


func _guardar_em_slot_vazio(slots: Array[Dictionary], item_id: String) -> bool:
	for indice: int in range(slots.size()):
		if str(slots[indice].get("id", "")).is_empty():
			slots[indice] = {"id": item_id, "count": 1}
			return true
	return false


func _encontrar_slot(item_id: String) -> Dictionary:
	for tipo: String in ["backpack", "medium", "large"]:
		var slots: Array[Dictionary] = _slots_por_tipo(tipo)
		for indice: int in range(slots.size()):
			if str(slots[indice].get("id", "")) == item_id:
				return {"container": tipo, "index": indice}
	return {}


func _slots_por_tipo(tipo: String) -> Array[Dictionary]:
	if tipo == "backpack":
		return _mochila
	if tipo == "medium":
		return _carga_media
	if tipo == "large":
		return _carga_grande
	return []


func _atribuir_slots(tipo: String, slots: Array[Dictionary]) -> void:
	match tipo:
		"backpack":
			_mochila = slots
		"medium":
			_carga_media = slots
		"large":
			_carga_grande = slots


func _item_cabe_no_tipo(item: Dictionary, tipo: String) -> bool:
	var tamanho: String = str(item.get("size", "pequeno"))
	match tipo:
		"backpack":
			return true
		"medium":
			return tamanho == "medio"
		"large":
			return tamanho == "grande"
	return false


func _remover_slot(origem: Dictionary) -> bool:
	var tipo: String = str(origem.get("container", ""))
	var indice: int = int(origem.get("index", -1))
	var slots: Array[Dictionary] = _slots_por_tipo(tipo)
	if indice < 0 or indice >= slots.size():
		return false
	slots[indice] = {}
	match tipo:
		"backpack":
			_mochila = slots
		"medium":
			_carga_media = slots
		"large":
			_carga_grande = slots
	return true


func _remover_um_item(item_id: String, publicar: bool) -> bool:
	var origem: Dictionary = _encontrar_slot(item_id)
	if origem.is_empty():
		return false
	var tipo: String = str(origem["container"])
	var indice: int = int(origem["index"])
	var slots: Array[Dictionary] = _slots_por_tipo(tipo)
	var slot: Dictionary = slots[indice]
	var contagem: int = int(slot.get("count", 1))
	if contagem > 1:
		slot["count"] = contagem - 1
		slots[indice] = slot
	else:
		slots[indice] = {}
	match tipo:
		"backpack":
			_mochila = slots
		"medium":
			_carga_media = slots
		"large":
			_carga_grande = slots
	if publicar:
		_limpar_favoritos_sem_carga()
		_publicar_mudanca()
	return true


func _contar_overflow(slots: Array[Dictionary], limite: int, tipo: String, origem: Dictionary) -> int:
	var overflow: int = 0
	for indice: int in range(maxi(0, limite), slots.size()):
		if str(slots[indice].get("id", "")).is_empty():
			continue
		if origem.get("container") == tipo and int(origem.get("index", -1)) == indice:
			continue
		overflow += 1
	return overflow


func _mover_overflow_para_mochila(slots: Array[Dictionary], limite: int) -> void:
	for indice: int in range(maxi(0, limite), slots.size()):
		if str(slots[indice].get("id", "")).is_empty():
			continue
		var livre: int = _indice_slot_vazio(_mochila)
		if livre < 0:
			push_warning("Inventário: overflow não previsto ao trocar mochila; item extra preservado.")
			continue
		_mochila[livre] = slots[indice]
		slots[indice] = {}


func _atualizar_cargas_extras() -> void:
	var mochila: Dictionary = CATALOGO.obter_item(str(_equipamento.get("back", "")))
	_carga_media.resize(maxi(0, int(mochila.get("extra_medium_slots", 0))))
	_carga_grande.resize(maxi(0, int(mochila.get("extra_large_slots", 0))))
	for indice: int in range(_carga_media.size()):
		if typeof(_carga_media[indice]) != TYPE_DICTIONARY:
			_carga_media[indice] = {}
	for indice: int in range(_carga_grande.size()):
		if typeof(_carga_grande[indice]) != TYPE_DICTIONARY:
			_carga_grande[indice] = {}


func _contar_slots_vazios(slots: Array[Dictionary]) -> int:
	var total: int = 0
	for slot: Dictionary in slots:
		if str(slot.get("id", "")).is_empty():
			total += 1
	return total


func _indice_slot_vazio(slots: Array[Dictionary]) -> int:
	for indice: int in range(slots.size()):
		if str(slots[indice].get("id", "")).is_empty():
			return indice
	return -1


func _contar_item(slots: Array[Dictionary], item_id: String) -> int:
	var total: int = 0
	for slot: Dictionary in slots:
		if str(slot.get("id", "")) == item_id:
			total += int(slot.get("count", 1))
	return total


func _peso_slots(slots: Array[Dictionary]) -> float:
	var peso: float = 0.0
	for slot: Dictionary in slots:
		peso += _peso_item(str(slot.get("id", "")), int(slot.get("count", 0)))
	return peso


func _peso_item(item_id: String, quantidade: int) -> float:
	if item_id.is_empty() or quantidade <= 0:
		return 0.0
	var item: Dictionary = CATALOGO.obter_item(item_id)
	return float(item.get("weight", 0.0)) * float(quantidade)


func _limpar_favoritos_sem_carga() -> void:
	for indice: int in range(_favoritos.size()):
		if not _favoritos[indice].is_empty() and obter_quantidade(_favoritos[indice]) <= 0:
			_favoritos[indice] = ""


func _publicar_mudanca() -> void:
	if is_instance_valid(_jogador) and "capacidade_atual" in _jogador:
		_jogador.set("capacidade_atual", obter_peso_total())
	inventario_alterado.emit()


func _duplicar_slots(slots: Array[Dictionary]) -> Array[Dictionary]:
	var copia: Array[Dictionary] = []
	for slot: Dictionary in slots:
		copia.append(slot.duplicate(true))
	return copia
