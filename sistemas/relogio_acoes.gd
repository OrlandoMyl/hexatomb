extends Node

signal action_state_changed(item_id: String, action_type: String, state: String, progress: float, message: String)

const CATALOGO := preload("res://sistemas/catalogo_itens.gd")

var _jogador: Node
var _inventario: Node
var _acoes_ativas: Dictionary = {}
var _cooldowns: Dictionary = {}
var _fila_combate: Array[Dictionary] = []
var _acoes_combate_ativas: Dictionary = {}
var _cooldowns_combate: Dictionary = {}


func _ready() -> void:
	_jogador = get_parent()
	if is_instance_valid(_jogador):
		_inventario = _jogador.get_node_or_null("InventarioJogador")
		if _jogador.has_signal("tick_de_combate"):
			_jogador.connect("tick_de_combate", Callable(self, "processar_tick_combate"))
		else:
			push_warning("Relógio de ações: o jogador não expõe o sinal tick_de_combate.")


func enfileirar_acao_combate(
	acao_id: String,
	alvo: Node2D,
	alcance_maximo: float,
	callback: Callable,
	cooldown_ticks: int = 0
) -> bool:
	if acao_id.strip_edges().is_empty() or not callback.is_valid() or not is_instance_valid(alvo):
		notificar_estado_combate(acao_id, "rejected", 0.0, "Ação de combate inválida ou sem alvo.")
		return false
	if alvo.is_queued_for_deletion() or not alvo.is_inside_tree() or not alvo.is_in_group("inimigos"):
		notificar_estado_combate(acao_id, "rejected", 0.0, "O alvo não está mais ativo.")
		return false
	if _acoes_combate_ativas.has(acao_id) or _cooldowns_combate.has(acao_id):
		notificar_estado_combate(acao_id, "rejected", 0.0, "Ação já armada ou em recarga.")
		return false

	_acoes_combate_ativas[acao_id] = true
	_fila_combate.append({
		"acao_id": acao_id,
		"alvo": alvo,
		"alcance_maximo": maxf(0.0, alcance_maximo),
		"callback": callback,
		"cooldown_ticks": maxi(0, cooldown_ticks),
	})
	notificar_estado_combate(acao_id, "armed", 0.0, "")
	return true


func notificar_estado_combate(acao_id: String, estado: String, progresso: float, mensagem: String) -> void:
	action_state_changed.emit(acao_id, "combat", estado, clampf(progresso, 0.0, 1.0), mensagem)


func processar_tick_combate() -> void:
	if not is_instance_valid(_jogador) or not (_jogador is Node2D):
		push_warning("Relógio de ações: não é possível processar o tick sem um jogador Node2D.")
		return

	for acao_id: String in _cooldowns_combate.keys():
		var recarga: Dictionary = _cooldowns_combate[acao_id]
		recarga["ticks_restantes"] = int(recarga.get("ticks_restantes", 0)) - 1
		var duracao_ticks: int = maxi(1, int(recarga.get("duracao_ticks", 1)))
		var ticks_restantes: int = int(recarga["ticks_restantes"])
		if ticks_restantes <= 0:
			_cooldowns_combate.erase(acao_id)
			notificar_estado_combate(acao_id, "ready", 0.0, "")
		else:
			_cooldowns_combate[acao_id] = recarga
			notificar_estado_combate(acao_id, "cooldown", float(ticks_restantes) / float(duracao_ticks), "")

	if _fila_combate.is_empty():
		return

	var acao: Dictionary = _fila_combate[0]
	var alvo: Variant = acao.get("alvo", null)
	if (
		not is_instance_valid(alvo)
		or not (alvo is Node2D)
		or alvo.is_queued_for_deletion()
		or not alvo.is_inside_tree()
		or not alvo.is_in_group("inimigos")
	):
		_finalizar_acao_combate(acao, false, "Ação cancelada: o alvo deixou de estar ativo.")
		return

	var jogador: Node2D = _jogador as Node2D
	if jogador.global_position.distance_to(alvo.global_position) > float(acao.get("alcance_maximo", 0.0)):
		return

	var callback: Callable = acao.get("callback", Callable())
	if not callback.is_valid():
		_finalizar_acao_combate(acao, false, "Ação cancelada: o callback expirou.")
		return

	var resultado: Variant = callback.call()
	_finalizar_acao_combate(acao, bool(resultado), "Não foi possível executar a habilidade.")


func _finalizar_acao_combate(acao: Dictionary, sucesso: bool, mensagem: String) -> void:
	var acao_id: String = str(acao.get("acao_id", ""))
	_acoes_combate_ativas.erase(acao_id)
	if not _fila_combate.is_empty() and _fila_combate[0].get("acao_id", "") == acao_id:
		_fila_combate.pop_front()

	if not sucesso:
		notificar_estado_combate(acao_id, "blocked", 0.0, mensagem)
		return

	var cooldown_ticks: int = int(acao.get("cooldown_ticks", 0))
	if cooldown_ticks > 0:
		_cooldowns_combate[acao_id] = {
			"ticks_restantes": cooldown_ticks,
			"duracao_ticks": cooldown_ticks,
		}
		notificar_estado_combate(acao_id, "cooldown", 1.0, "")
	else:
		notificar_estado_combate(acao_id, "ready", 0.0, "")



func agendar_acao_externa(acao_id: String, duracao: float, callback: Callable) -> bool:
	if acao_id.strip_edges().is_empty() or not callback.is_valid():
		push_warning("Relógio de ações: ação externa inválida ou sem callback.")
		return false
	if _acoes_ativas.has(acao_id):
		return false
	_acoes_ativas[acao_id] = {
		"item_id": acao_id,
		"action_type": "external",
		"remaining": maxf(0.05, duracao),
		"duration": maxf(0.05, duracao),
		"cooldown_ticks": 0,
		"callback": callback,
		"external": true,
		"progress_step": -1
	}
	action_state_changed.emit(acao_id, "external", "active", 0.0, "")
	return true


func enfileirar_acao_item(item_id: String, action_type: String) -> void:
	if not is_instance_valid(_inventario) or not _inventario.has_method("validar_acao_item"):
		_bloquear(item_id, action_type, "Componente de inventário indisponível.")
		return
	var validacao: Dictionary = _inventario.call("validar_acao_item", item_id, action_type)
	if not bool(validacao.get("ok", false)):
		_bloquear(item_id, action_type, str(validacao.get("reason", "Ação inválida.")))
		return

	if action_type == "discard":
		var descarte: Dictionary = _inventario.call("executar_acao_item", item_id, action_type)
		if bool(descarte.get("ok", false)):
			action_state_changed.emit(item_id, action_type, "complete", 1.0, "")
		else:
			_bloquear(item_id, action_type, str(descarte.get("reason", "Não foi possível descartar.")))
		return

	var cooldown_restante: float = float(_cooldowns.get(item_id, {}).get("remaining", 0.0))
	if cooldown_restante > 0.0:
		_bloquear(item_id, action_type, "Item em recarga.")
		return
	if _acoes_ativas.has(item_id):
		_bloquear(item_id, action_type, "Ação desse item já está na fila paralela.")
		return

	var item: Dictionary = CATALOGO.obter_item(item_id)
	if item.is_empty():
		_bloquear(item_id, action_type, "Item ausente do catálogo.")
		return
	var duracao: float = _obter_tick_do_jogador()
	_acoes_ativas[item_id] = {
		"item_id": item_id,
		"action_type": action_type,
		"remaining": duracao,
		"duration": duracao,
		"cooldown_ticks": maxi(0, int(item.get("cooldown_ticks", 0))),
		"callback": Callable(_inventario, "executar_acao_item").bind(item_id, action_type),
		"external": false,
		"progress_step": -1
	}
	action_state_changed.emit(item_id, action_type, "active", 0.0, "")


func obter_tempo_restante(item_id: String) -> float:
	if _acoes_ativas.has(item_id):
		return float(_acoes_ativas[item_id].get("remaining", 0.0))
	return float(_cooldowns.get(item_id, {}).get("remaining", 0.0))


func cancelar_acao_item(item_id: String) -> void:
	if item_id.is_empty():
		return
	var acao: Dictionary = _acoes_ativas.get(item_id, {})
	_acoes_ativas.erase(item_id)
	_cooldowns.erase(item_id)
	action_state_changed.emit(item_id, str(acao.get("action_type", "")), "complete", 1.0, "")


func cancelar_acoes_itens() -> void:
	var ids: Array[String] = []
	for item_id: Variant in _acoes_ativas.keys():
		ids.append(str(item_id))
	for item_id: String in ids:
		cancelar_acao_item(item_id)


func _process(delta: float) -> void:
	var concluidas: Array[String] = []
	for item_id: String in _acoes_ativas.keys():
		var acao: Dictionary = _acoes_ativas[item_id]
		acao["remaining"] = maxf(0.0, float(acao.get("remaining", 0.0)) - delta)
		var duracao: float = maxf(0.05, float(acao.get("duration", 0.05)))
		var progresso: float = clampf(1.0 - float(acao["remaining"]) / duracao, 0.0, 1.0)
		var passo_progresso: int = int(floor(progresso * 20.0))
		if passo_progresso != int(acao.get("progress_step", -1)):
			acao["progress_step"] = passo_progresso
			action_state_changed.emit(item_id, str(acao.get("action_type", "")), "active", progresso, "")
		_acoes_ativas[item_id] = acao
		if float(acao["remaining"]) <= 0.0:
			concluidas.append(item_id)

	for item_id: String in concluidas:
		_finalizar_acao(item_id)

	for item_id: String in _cooldowns.keys():
		var cooldown: Dictionary = _cooldowns[item_id]
		cooldown["remaining"] = maxf(0.0, float(cooldown.get("remaining", 0.0)) - delta)
		var duracao: float = maxf(0.05, float(cooldown.get("duration", 0.05)))
		var progresso: float = clampf(float(cooldown["remaining"]) / duracao, 0.0, 1.0)
		action_state_changed.emit(item_id, str(cooldown.get("action_type", "")), "cooldown", progresso, "")
		if float(cooldown["remaining"]) <= 0.0:
			_cooldowns.erase(item_id)
			action_state_changed.emit(item_id, str(cooldown.get("action_type", "")), "ready", 0.0, "")
		else:
			_cooldowns[item_id] = cooldown


func _finalizar_acao(item_id: String) -> void:
	if not _acoes_ativas.has(item_id):
		return
	var acao: Dictionary = _acoes_ativas[item_id]
	_acoes_ativas.erase(item_id)
	var callback: Callable = acao.get("callback", Callable())
	if not callback.is_valid():
		_bloquear(item_id, str(acao.get("action_type", "")), "Callback da ação expirou.")
		return

	var resultado: Variant = callback.call()
	var sucesso: bool = bool(acao.get("external", false))
	var mensagem: String = ""
	if not bool(acao.get("external", false)):
		if resultado is Dictionary:
			sucesso = bool((resultado as Dictionary).get("ok", false))
			mensagem = str((resultado as Dictionary).get("reason", ""))
		else:
			mensagem = "A ação do inventário não retornou um resultado válido."

	if not sucesso:
		_bloquear(item_id, str(acao.get("action_type", "")), mensagem)
		return

	var cooldown_ticks: int = int(acao.get("cooldown_ticks", 0))
	if cooldown_ticks > 0:
		var duracao_recarga: float = _obter_tick_do_jogador() * float(cooldown_ticks)
		_cooldowns[item_id] = {
			"remaining": duracao_recarga,
			"duration": duracao_recarga,
			"action_type": str(acao.get("action_type", ""))
		}
		action_state_changed.emit(item_id, str(acao.get("action_type", "")), "cooldown", 1.0, "")
	else:
		action_state_changed.emit(item_id, str(acao.get("action_type", "")), "complete", 1.0, "")


func _bloquear(item_id: String, action_type: String, mensagem: String) -> void:
	var mensagem_final: String = mensagem if not mensagem.is_empty() else "Ação bloqueada."
	push_warning("Ação paralela bloqueada (" + item_id + "): " + mensagem_final)
	action_state_changed.emit(item_id, action_type, "blocked", 0.0, mensagem_final)


func _obter_tick_do_jogador() -> float:
	if is_instance_valid(_jogador) and "tick_do_relogio" in _jogador:
		return maxf(0.05, float(_jogador.get("tick_do_relogio")))
	return 0.65
