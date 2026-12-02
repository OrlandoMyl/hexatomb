extends CharacterBody2D

signal acao_lootear_concluida(itens_coletados: Array[String], cadaver: Node2D)
signal status_alterado(hp_atual: int, hp_max: int, mana_atual: int, mana_max: int, xp_atual: int, xp_prox: int)
signal dano_causado(quantidade: int, alvo: Node2D, habilidade: String)
signal dano_recebido(quantidade: int, atacante: Node2D)
signal cura_realizada(quantidade: int, origem: String)
signal postura_alterada(postura: int)
signal panic_button_ativado

# ============================================================
# 1. CONSTANTES, ENUMS, CONFIGURAÇÕES DE ARMAS E ESTADOS
# ============================================================

const ESTADO_IDLE := "idle"
const ESTADO_MANUAL := "manual"
const ESTADO_MOVENDO := "movendo_ponto"
const ESTADO_PERSEGUINDO := "perseguindo"
const ESTADO_LOOTEANDO := "looteando"

const ACAO_MOVER := "mover"
const ACAO_ATACAR := "atacar"
const ACAO_LOOTEAR := "lootear"
const ACAO_CURAR := "curar"

enum PosturaCombate {
	PERSEGUIR,
	MANTER_POSICAO,
	MANTER_DISTANCIA
}

const DISTANCIA_ATAQUE := 40.0
const DISTANCIA_SEGURA_POSTURA: float = DISTANCIA_ATAQUE + 16.0
const DISTANCIA_LOOT := 38.0
const DISTANCIA_CLIQUE_ALVO := 32.0
const DISTANCIA_CLIQUE_PROPRIO := 24.0
const DISTANCIA_MAGIA_E := 120.0
const CUSTO_MAGIA_E := 25

# Meta de 6 níveis (~20 mobs com ~35 XP cada = ~700 XP total):
# Lv.1->2: 60 | Lv.2->3: 140 | Lv.3->4: 240 | Lv.4->5: 370 | Lv.5->6: 530
const TABELA_XP_PROXIMO_NIVEL: Dictionary = {
	1: 60,
	2: 140,
	3: 240,
	4: 370,
	5: 530
}

const CAMINHO_CORPO_BASE := "res://personagens/cadett/malecadett.png"
const PASTA_ARMAS := "res://personagens/Weapons/"
const ESTILO_ATAQUE_PADRAO := "atacando"
const ESTILOS_ATAQUE_VALIDOS: Array[String] = ["atacando", "slash", "strike", "pierce", "shoot", "cast"]

const CONFIG_ARMAS := {
	"": {
		"arquivo": "",
		"estilo": ESTILO_ATAQUE_PADRAO,
		"offset": Vector2.ZERO,
	},
	"_knife": {
		"arquivo": "weapons_knife.png",
		"estilo": "pierce",
		"offset": Vector2.ZERO,
	},
	"_axe": {
		"arquivo": "weapons_axe.png",
		"estilo": "slash",
		"offset": Vector2.ZERO,
	},
	"_hammer": {
		"arquivo": "weapons_hammer.png",
		"estilo": "strike",
		"offset": Vector2.ZERO,
	},
	"_tool": {
		"arquivo": "weapons_tool.png",
		"estilo": ESTILO_ATAQUE_PADRAO,
		"offset": Vector2.ZERO,
	},
}

static var _cache_grids: Dictionary = {}

# ============================================================
# 2. CONFIGURAÇÕES EXPORTADAS
# ============================================================

@export_category("Identidade, Vida, Mana e XP")
@export var nome_personagem: String = "Cadett"
@export var classe: String = "SpaceCadet"
@export var nivel: int = 1
@export var vida_maxima: int = 1000
@export var mana_maxima: int = 250
@export var xp_proximo: int = 60
@export var fonte_pixel: Font
@export_range(0.05, 0.8) var limiar_hp_critico_pocao: float = 0.35

@export_category("Atributos e Status do Personagem")
@export var forca: int = 10
@export var agilidade: int = 10
@export var inteligencia: int = 10
@export var ouro: int = 0
@export var capacidade_maxima: float = 120.0
@export var capacidade_atual: float = 0.0
@export_range(0.0, 100.0) var fome: float = 100.0

@export_category("Ajustes de Navegação")
@export var velocidade_de_movimento: float = 135.0
@export var tempo_limite_travado: float = 0.9
@export var tempo_recalculo_rota_base: float = 0.45
@export var navigation_region: Node

@export_category("Ajustes de Combate")
@export var postura_atual: PosturaCombate = PosturaCombate.PERSEGUIR
@export var tick_do_relogio: float = 0.65
@export var dano_base: int = 25

@export_category("Recuperação de Descanso")
@export_range(0, 1000, 1) var descanso_hp_por_tick: int = 12
@export_range(0, 1000, 1) var descanso_mana_por_tick: int = 6
# 0.25 recupera quatro vezes por tick normal, sem substituir o ritmo do personagem.
@export_range(0.05, 2.0, 0.05) var multiplicador_intervalo_descanso: float = 0.25

@export_category("Objetos e Áudio")
@export var _body: Sprite2D
@export var _animador: AnimationPlayer
@export var _weapon: Sprite2D
@export var som_ataque_normal: AudioStream
@export var som_ataque_especial: AudioStream
@export var som_pocao: AudioStream

# ============================================================
# 3. VARIÁVEIS INTERNAS
# ============================================================

var vida_atual: int
var mana_atual: int
var xp_atual: int = 0

var _estado: String = ESTADO_IDLE
var _caminho_pontos_pixels: Array[Vector2] = []

var _posicao_anterior: Vector2 = Vector2.ZERO
var _tempo_travado: float = 0.0
var _tempo_recalculo_rota: float = 0.0
var _timer_visao: float = 0.0
var _ultima_visao_ok: bool = true

var _linha_caminho: Line2D
var _tempo_acumulado: float = 0.0
var _alvo_atual: Node2D = null

# UI Flutuante de Loot ao se aproximar de 'dead creature'
var _cadaver_proximo_ativo: Node2D = null
var _container_loot_flutuante: VBoxContainer = null
var _botoes_loot_ativos: Array[Dictionary] = []
var _assinatura_loot_ativa: String = ""

var _contador_ataques: int = 0
var _proximo_ataque_especial: int = 4

var _fila_acoes: Array[Dictionary] = []
var _controle_virtual_direcao: Vector2 = Vector2.ZERO
var _controle_virtual_magnitude: float = 0.0
var _descanso_ativo: bool = false
var _tempo_descanso: float = 0.0
var _modulate_original_body: Color = Color.WHITE
var _tween_tint_descanso: Tween = null
var _tempo_pocao_paralela: float = 0.0
var _ultima_contagem_cura_decimos: int = -1
var _tempo_lightblow_paralela: float = 0.0
var _ultima_contagem_lightblow_decimos: int = -1

var _lista_de_armas: Array[String] = []
var _indice_arma_atual: int = 0
var _arma_atual: String = ""
var _path_arma_atual: String = ""
var _olhando_costas: bool = false
var _em_postura_batalha: bool = false

var _barra_vida: ProgressBar
var _estilo_preenchimento: StyleBoxFlat
var _label_nome: Label
var _player_sfx: AudioStreamPlayer2D

# ============================================================
# 4. INICIALIZAÇÃO E STATUS (HP / MANA / XP)
# ============================================================

func _ready() -> void:
	input_pickable = true
	vida_atual = vida_maxima
	mana_atual = mana_maxima
	xp_proximo = _obter_xp_necessario_para_nivel(nivel)
	xp_atual = clampi(xp_atual, 0, maxi(1, xp_proximo))
	add_to_group("player")

	_lista_de_armas.clear()
	for chave: Variant in CONFIG_ARMAS.keys():
		_lista_de_armas.append(str(chave))

	if not is_instance_valid(_body):
		_body = get_node_or_null("Textura") as Sprite2D
	if not is_instance_valid(_animador):
		_animador = get_node_or_null("Animador") as AnimationPlayer
	if not is_instance_valid(_weapon):
		_weapon = get_node_or_null("Weapon") as Sprite2D

	if is_instance_valid(_body):
		_body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_body.flip_h = false
		if _body.texture == null:
			_body.texture = load(CAMINHO_CORPO_BASE)
		_modulate_original_body = _body.modulate
	else:
		push_warning("⚠️ [CADETT] Nó 'Textura' (Sprite2D) não encontrado.")

	if is_instance_valid(_animador):
		_animador.animation_finished.connect(_ao_terminar_animacao)
	else:
		push_warning("⚠️ [CADETT] Nó 'Animador' (AnimationPlayer) não encontrado.")

	if is_instance_valid(_weapon):
		_weapon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_weapon.visible = false

	_proximo_ataque_especial = randi_range(4, 5)
	_arma_atual = _lista_de_armas[_indice_arma_atual] if not _lista_de_armas.is_empty() else ""
	_aplicar_textura_corpo_base()
	_atualizar_overlay_arma()
	_tratar_animacao_movimento(false)
	_posicao_anterior = global_position

	_player_sfx = AudioStreamPlayer2D.new()
	add_child(_player_sfx)

	_criar_interface_vida()
	_notificar_status_hud()
	get_tree().call_group("interface", "atualizar_indicador", _indice_arma_atual)

	_linha_caminho = Line2D.new()
	_linha_caminho.width = 2.0
	_linha_caminho.z_index = -1
	_linha_caminho.top_level = true

	var img: Image = Image.create(4, 4, false, Image.FORMAT_RGBA8)
	img.set_pixel(0, 0, Color(1, 1, 1, 0.6))
	_linha_caminho.texture = ImageTexture.create_from_image(img)
	_linha_caminho.texture_mode = Line2D.LINE_TEXTURE_TILE

	get_parent().call_deferred("add_child", _linha_caminho)


func _input_event(_viewport: Viewport, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		print("Esse é você")


func _obter_xp_necessario_para_nivel(lv: int) -> int:
	if TABELA_XP_PROXIMO_NIVEL.has(lv):
		return int(TABELA_XP_PROXIMO_NIVEL[lv])
	return int(round(530.0 * pow(1.22, float(maxi(0, lv - 5)))))


func definir_postura(nova_postura: int) -> void:
	var postura_limitada: int = clampi(nova_postura, 0, 2)
	if int(postura_atual) == postura_limitada:
		return
	match postura_limitada:
		PosturaCombate.PERSEGUIR:
			postura_atual = PosturaCombate.PERSEGUIR
		PosturaCombate.MANTER_POSICAO:
			postura_atual = PosturaCombate.MANTER_POSICAO
		PosturaCombate.MANTER_DISTANCIA:
			postura_atual = PosturaCombate.MANTER_DISTANCIA
	_caminho_pontos_pixels.clear()
	_tempo_recalculo_rota = 0.0
	if is_instance_valid(_linha_caminho):
		_linha_caminho.clear_points()
	postura_alterada.emit(postura_limitada)


func definir_controle_virtual(direcao: Vector2, magnitude: float) -> void:
	_controle_virtual_direcao = direcao.normalized() if direcao.length_squared() > 0.0 else Vector2.ZERO
	_controle_virtual_magnitude = clampf(magnitude, 0.0, 1.0)
	if _controle_virtual_magnitude <= 0.0:
		_controle_virtual_direcao = Vector2.ZERO


func limpar_controle_virtual() -> void:
	_controle_virtual_direcao = Vector2.ZERO
	_controle_virtual_magnitude = 0.0


func acionar_panic_button() -> void:
	_limpar_fila()
	_definir_descanso_ativo(false)
	get_tree().call_group("interface", "registrar_log", "Parou todas as ações", "sistema")
	panic_button_ativado.emit()


func ativar_descanso() -> void:
	_limpar_fila()
	limpar_controle_virtual()
	var deve_descansar: bool = vida_atual > 0 and (vida_atual < vida_maxima or mana_atual < mana_maxima)
	_definir_descanso_ativo(deve_descansar)
	_tempo_descanso = 0.0


func _definir_descanso_ativo(ativo: bool) -> void:
	if _descanso_ativo == ativo:
		return
	_descanso_ativo = ativo
	if is_instance_valid(_tween_tint_descanso) and _tween_tint_descanso.is_valid():
		_tween_tint_descanso.kill()
	_tween_tint_descanso = null
	if not is_instance_valid(_body):
		return
	if not ativo:
		_body.modulate = _modulate_original_body
		if is_instance_valid(_weapon):
			_weapon.modulate = _body.modulate
		return

	var tint_descanso: Color = Color(0.55, 1.0, 0.55, _modulate_original_body.a)
	_body.modulate = _modulate_original_body
	_tween_tint_descanso = create_tween().set_loops()
	_tween_tint_descanso.tween_property(_body, "modulate", tint_descanso, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween_tint_descanso.tween_property(_body, "modulate", _modulate_original_body, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _processar_recuperacao_descanso(delta: float) -> void:
	if not _descanso_ativo:
		return
	if vida_atual <= 0 or (vida_atual >= vida_maxima and mana_atual >= mana_maxima):
		_definir_descanso_ativo(false)
		_tempo_descanso = 0.0
		return
	var pode_recuperar_hp: bool = vida_atual < vida_maxima and descanso_hp_por_tick > 0
	var pode_recuperar_mana: bool = mana_atual < mana_maxima and descanso_mana_por_tick > 0
	if not pode_recuperar_hp and not pode_recuperar_mana:
		_definir_descanso_ativo(false)
		_tempo_descanso = 0.0
		return

	var intervalo: float = maxf(0.05, tick_do_relogio * multiplicador_intervalo_descanso)
	_tempo_descanso += delta
	while _tempo_descanso >= intervalo and _descanso_ativo:
		_tempo_descanso -= intervalo
		var vida_anterior: int = vida_atual
		var mana_anterior: int = mana_atual
		vida_atual = mini(vida_maxima, vida_atual + maxi(0, descanso_hp_por_tick))
		mana_atual = mini(mana_maxima, mana_atual + maxi(0, descanso_mana_por_tick))
		var vida_recuperada: int = vida_atual - vida_anterior
		if vida_recuperada > 0:
			cura_realizada.emit(vida_recuperada, "Descanso")
		if vida_atual != vida_anterior or mana_atual != mana_anterior:
			_atualizar_barra_vida()
			_notificar_status_hud()
		if vida_atual >= vida_maxima and mana_atual >= mana_maxima:
			_definir_descanso_ativo(false)
			_tempo_descanso = 0.0


func _notificar_status_hud() -> void:
	status_alterado.emit(vida_atual, vida_maxima, mana_atual, mana_maxima, xp_atual, xp_proximo)
	get_tree().call_group("interface", "atualizar_status_jogador", self)


func gastar_mana(custo: int) -> bool:
	var gasto: int = maxi(0, custo)
	if mana_atual < gasto:
		_criar_texto_flutuante("Sem Mana!", Color(0.45, 0.75, 1.0))
		return false
	mana_atual -= gasto
	_notificar_status_hud()
	return true


func restaurar_mana(quantidade: int) -> void:
	mana_atual = mini(mana_maxima, mana_atual + maxi(0, quantidade))
	_notificar_status_hud()


func ganhar_xp(quantidade: int) -> void:
	xp_atual += maxi(0, quantidade)
	var subiu_nivel: bool = false
	while xp_atual >= maxi(1, xp_proximo):
		xp_atual -= maxi(1, xp_proximo)
		nivel += 1
		xp_proximo = _obter_xp_necessario_para_nivel(nivel)
		subiu_nivel = true
	if subiu_nivel:
		_criar_texto_flutuante("LEVEL UP! Lv." + str(nivel), Color(1.0, 0.92, 0.25))
		_criar_particulas_pixel(global_position + Vector2(0, -14), 24, Color(1.0, 0.9, 0.25), 1.3)
		get_tree().call_group("interface", "registrar_log", "LEVEL UP! Lv." + str(nivel), "sistema")
	_notificar_status_hud()


func notificar_abate_inimigo(xp_recompensa: int = 35) -> void:
	ganhar_xp(xp_recompensa)


func _executar_lightblow() -> void:
	_limpar_contagem_lightblow()
	if not gastar_mana(CUSTO_MAGIA_E):
		get_tree().call_group(
			"interface",
			"registrar_log_atualizavel",
			"conjuracao_lightblow",
			"[color=#9aa5b4]LightBlow cancelada: mana insuficiente.[/color]",
			"sistema",
			true
		)
		return

	var dano_magico: int = int(round(float(dano_base) * 1.6)) + (inteligencia * 2)
	var atingiu_algo: bool = false
	var dano_aplicado: int = 0

	if is_instance_valid(_alvo_atual) and _alvo_atual.is_in_group("inimigos"):
		if global_position.distance_to(_alvo_atual.global_position) <= DISTANCIA_MAGIA_E:
			_olhar_para_ponto(_alvo_atual.global_position)
			if _alvo_atual.has_method("receber_dano"):
				_alvo_atual.receber_dano(dano_magico, self)
				dano_causado.emit(dano_magico, _alvo_atual, "LightBlow")
				dano_aplicado = dano_magico
			_criar_particulas_pixel(_alvo_atual.global_position + Vector2(0, -10), 22, Color(0.35, 0.8, 1.0), 1.35)
			atingiu_algo = dano_aplicado > 0

	if not atingiu_algo:
		for inimigo: Node in get_tree().get_nodes_in_group("inimigos"):
			if inimigo is Node2D and is_instance_valid(inimigo):
				var alvo_magia: Node2D = inimigo as Node2D
				if global_position.distance_to(alvo_magia.global_position) <= DISTANCIA_MAGIA_E:
					if alvo_magia.has_method("receber_dano"):
						alvo_magia.receber_dano(dano_magico, self)
						dano_causado.emit(dano_magico, alvo_magia, "LightBlow")
						dano_aplicado = dano_magico
					_criar_particulas_pixel(inimigo.global_position + Vector2(0, -10), 18, Color(0.35, 0.8, 1.0), 1.2)
					if dano_aplicado > 0:
						atingiu_algo = true
						break

	_efeito_tremer_sprite()
	_tocar_sfx(som_ataque_especial if som_ataque_especial else som_ataque_normal, 1.25)
	_criar_particulas_pixel(global_position + Vector2(0, -10), 16, Color(0.35, 0.85, 1.0), 1.15)
	_criar_texto_flutuante("LightBlow -" + str(CUSTO_MAGIA_E) + " MP", Color(0.45, 0.85, 1.0))
	var resultado: String = "LightBlow causou " + str(dano_aplicado) + " de dano."
	if not atingiu_algo:
		resultado = "LightBlow não atingiu nenhum alvo."
	get_tree().call_group(
		"interface",
		"registrar_log_atualizavel",
		"conjuracao_lightblow",
		"[color=#74d8ff]" + resultado + "[/color]",
		"combate",
		true
	)


func _armar_lightblow() -> void:
	if _tempo_lightblow_paralela > 0.0:
		return
	if tick_do_relogio <= 0.0:
		push_warning("LightBlow não armada: tick_do_relogio precisa ser maior que zero.")
		return
	if mana_atual < CUSTO_MAGIA_E:
		_criar_texto_flutuante("Sem Mana!", Color(0.45, 0.75, 1.0))
		return
	_definir_descanso_ativo(false)
	_tempo_descanso = 0.0
	_tempo_lightblow_paralela = tick_do_relogio
	_ultima_contagem_lightblow_decimos = -1
	get_tree().call_group(
		"interface",
		"registrar_log_atualizavel",
		"conjuracao_lightblow",
		"[color=#74d8ff]LightBlow em " + String.num(tick_do_relogio, 1) + "s[/color]",
		"sistema"
	)
	_atualizar_contagem_lightblow()


func _atualizar_contagem_lightblow() -> void:
	if _tempo_lightblow_paralela <= 0.0:
		return
	var decimos_restantes: int = maxi(0, int(ceil(_tempo_lightblow_paralela * 10.0)))
	if decimos_restantes == _ultima_contagem_lightblow_decimos:
		return
	_ultima_contagem_lightblow_decimos = decimos_restantes
	var segundos_restantes: float = float(decimos_restantes) / 10.0
	get_tree().call_group(
		"interface",
		"registrar_log_atualizavel",
		"conjuracao_lightblow",
		"[color=#74d8ff]LightBlow em " + String.num(segundos_restantes, 1) + "s[/color]",
		"sistema"
	)


func _limpar_contagem_lightblow() -> void:
	_ultima_contagem_lightblow_decimos = -1

# ============================================================
# 5. INPUT E FILA PRIORITÁRIA DE CURA (COM ANTECIPAÇÃO)
# ============================================================

func _input(event: InputEvent) -> void:
	if get_viewport().is_input_handled():
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			_armar_lightblow()
			get_viewport().set_input_as_handled()
			return

	if event is InputEventMouseButton and event.is_pressed():
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if not _mouse_sobre_popup_hud():
				_trocar_arma(1)
				get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			if not _mouse_sobre_popup_hud():
				_trocar_arma(-1)
				get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if _tentar_clicar_item_loot_flutuante(event):
				get_viewport().set_input_as_handled()
				return
			if _clique_sobre_hud(event.position):
				return
			_processar_clique_esquerdo(get_global_mouse_position())
			get_viewport().set_input_as_handled()

	if event.is_action_pressed("usar_pocao"):
		_enfileirar_pocao_prioritaria()
		get_viewport().set_input_as_handled()


func _enfileirar_pocao_prioritaria() -> void:
	if vida_atual >= vida_maxima:
		print("🧪 Vida já está cheia!")
		return

	if _tempo_pocao_paralela > 0.0:
		return
	_definir_descanso_ativo(false)
	_tempo_descanso = 0.0
	var esta_critico: bool = float(vida_atual) <= (float(vida_maxima) * limiar_hp_critico_pocao)
	_tempo_pocao_paralela = tick_do_relogio * (0.75 if esta_critico else 1.0)
	_ultima_contagem_cura_decimos = -1
	_atualizar_contagem_cura()


func _executar_cura_da_fila() -> void:
	if vida_atual >= vida_maxima:
		get_tree().call_group(
			"interface",
			"registrar_log_atualizavel",
			"acao_cura_pocao",
			"[color=#9aa5b4]Cura não foi necessária: HP já cheio.[/color]",
			"sistema",
			true
		)
		return

	var percentual_cura: float = randf_range(0.30, 0.40)
	var valor_planejado: int = int(round(float(vida_maxima) * percentual_cura))
	var vida_antes: int = vida_atual
	vida_atual = mini(vida_maxima, vida_atual + valor_planejado)
	var valor_curado: int = vida_atual - vida_antes
	_atualizar_barra_vida()
	_notificar_status_hud()
	cura_realizada.emit(valor_curado, "Poção")
	get_tree().call_group(
		"interface",
		"registrar_log_atualizavel",
		"acao_cura_pocao",
		"[color=#8fe8a0]Você recuperou " + str(valor_curado) + " HP.[/color]",
		"sistema",
		true
	)

	print("🧪 Poção aplicada na fila! Recuperou +", valor_curado, " HP (", int(percentual_cura * 100), "%)")

	_tocar_sfx(som_pocao, 1.05)
	_criar_texto_flutuante("+" + str(valor_curado), Color(0.2, 1.0, 0.4))
	_criar_particulas_pixel(global_position + Vector2(0, -12), 14, Color(0.2, 1.0, 0.45), 1.0)


func _atualizar_contagem_cura() -> void:
	if _tempo_pocao_paralela <= 0.0:
		return
	var decimos_restantes: int = maxi(0, int(ceil(_tempo_pocao_paralela * 10.0)))
	if decimos_restantes == _ultima_contagem_cura_decimos:
		return
	_ultima_contagem_cura_decimos = decimos_restantes
	get_tree().call_group(
		"interface",
		"registrar_log_atualizavel",
		"acao_cura_pocao",
		"[color=#8fe8a0]Curando em ..." + String.num(float(decimos_restantes) / 10.0, 1) + "s[/color]",
		"sistema"
	)


# ============================================================
# 6. FÍSICA, MOVIMENTO E PROXIMIDADE DE 'DEAD CREATURE'
# ============================================================

func _physics_process(delta: float) -> void:
	_timer_visao = maxf(0.0, _timer_visao - delta)
	if _tempo_pocao_paralela > 0.0:
		_tempo_pocao_paralela = maxf(0.0, _tempo_pocao_paralela - delta)
		if _tempo_pocao_paralela == 0.0:
			_executar_cura_da_fila()
		else:
			_atualizar_contagem_cura()
	if _tempo_lightblow_paralela > 0.0:
		_tempo_lightblow_paralela = maxf(0.0, _tempo_lightblow_paralela - delta)
		if _tempo_lightblow_paralela == 0.0:
			_executar_lightblow()
		else:
			_atualizar_contagem_lightblow()

	var direcao_input: Vector2 = Input.get_vector("mover_esquerda", "mover_direita", "mover_cima", "mover_baixo")
	if direcao_input == Vector2.ZERO and _controle_virtual_magnitude > 0.0:
		direcao_input = _controle_virtual_direcao * _controle_virtual_magnitude

	if direcao_input != Vector2.ZERO:
		_definir_descanso_ativo(false)
		_tempo_descanso = 0.0
		if not _fila_acoes.is_empty() or _alvo_atual != null:
			_limpar_fila()
			get_tree().call_group("interface", "registrar_log", "Parou todas as ações", "sistema")
		_em_postura_batalha = false
		_estado = ESTADO_MANUAL
		_tempo_travado = 0.0

		velocity = direcao_input * velocidade_de_movimento
		move_and_slide()
		_tratar_animacao_movimento(true)
		_atualizar_proximidade_cadaver()
		_sincronizar_weapon_com_corpo()
		_posicao_anterior = global_position
		return

	_processar_recuperacao_descanso(delta)

	if _estado == ESTADO_MANUAL:
		_estado = ESTADO_IDLE
		velocity = Vector2.ZERO
		move_and_slide()
		_tratar_animacao_movimento(false)

	var deve_verificar_travamento: bool = false
	if _estado == ESTADO_MOVENDO or _estado == ESTADO_LOOTEANDO:
		deve_verificar_travamento = true
	elif _estado == ESTADO_PERSEGUINDO and is_instance_valid(_alvo_atual):
		var distancia_alvo: float = global_position.distance_to(_alvo_atual.global_position)
		if postura_atual == PosturaCombate.MANTER_DISTANCIA:
			deve_verificar_travamento = distancia_alvo < DISTANCIA_SEGURA_POSTURA
		else:
			deve_verificar_travamento = distancia_alvo > DISTANCIA_ATAQUE

	if deve_verificar_travamento:
		var distancia_percorrida: float = global_position.distance_to(_posicao_anterior)
		if distancia_percorrida < 1.0:
			_tempo_travado += delta
			if _tempo_travado >= tempo_limite_travado:
				print("⚠️ [STUCK] Caminho bloqueado. Pulando ação.")
				_tempo_travado = 0.0
				_avancar_fila()
		else:
			_tempo_travado = 0.0
	else:
		_tempo_travado = 0.0

	_posicao_anterior = global_position

	match _estado:
		ESTADO_MOVENDO:
			_processar_navegacao()
		ESTADO_PERSEGUINDO:
			_processar_perseguicao(delta)
		ESTADO_LOOTEANDO:
			_processar_lootear(delta)
		ESTADO_IDLE:
			_processar_fila_idle(delta)

	_atualizar_proximidade_cadaver()
	_sincronizar_weapon_com_corpo()

# ============================================================
# 7. NAVEGAÇÃO SUAVE E AÇÃO LOOTEAR
# ============================================================

func _processar_navegacao() -> void:
	if _caminho_pontos_pixels.is_empty():
		_concluir_movimento()
		return

	if _linha_caminho:
		_linha_caminho.points = PackedVector2Array(_caminho_pontos_pixels)

	var proximo_ponto: Vector2 = _caminho_pontos_pixels[0]
	var distancia: float = global_position.distance_to(proximo_ponto)

	if distancia < 8.0:
		_caminho_pontos_pixels.pop_front()
		if _caminho_pontos_pixels.is_empty():
			_concluir_movimento()
		return

	var direcao: Vector2 = global_position.direction_to(proximo_ponto)
	velocity = direcao * velocidade_de_movimento
	move_and_slide()
	_tratar_animacao_movimento(true)


func _concluir_movimento() -> void:
	velocity = Vector2.ZERO
	move_and_slide()
	_tratar_animacao_movimento(false)
	_caminho_pontos_pixels.clear()
	if _linha_caminho:
		_linha_caminho.clear_points()
	_avancar_fila()


func _processar_lootear(delta: float) -> void:
	if not is_instance_valid(_alvo_atual) or not _alvo_atual.is_in_group("lootavel"):
		_avancar_fila()
		return

	if _alvo_atual.has_method("tem_loot_disponivel") and not _alvo_atual.tem_loot_disponivel():
		_avancar_fila()
		return

	var pos_corpo: Vector2 = _alvo_atual.global_position
	var dist: float = global_position.distance_to(pos_corpo)

	if dist <= DISTANCIA_LOOT:
		velocity = Vector2.ZERO
		move_and_slide()
		_tratar_animacao_movimento(false)
		_olhar_para_ponto(pos_corpo)

		if _alvo_atual.has_method("lootear_tudo"):
			var coletados: Array[String] = _alvo_atual.lootear_tudo(self)
			if not coletados.is_empty():
				_efeito_explosao_ouro(pos_corpo + Vector2(0, -10))
				_criar_texto_flutuante("Lootear +" + str(coletados.size()), Color(1.0, 0.85, 0.15))
				acao_lootear_concluida.emit(coletados, _alvo_atual)
		_fechar_lista_loot_flutuante()
		_avancar_fila()
	else:
		_mover_ate_posicao(delta, pos_corpo)


func _efeito_explosao_ouro(pos_mundo: Vector2) -> void:
	_criar_particulas_pixel(pos_mundo, 24, Color(1.0, 0.84, 0.15), 1.35)
	_criar_particulas_pixel(pos_mundo, 14, Color(1.0, 0.96, 0.55), 0.95)


func _atualizar_proximidade_cadaver() -> void:
	if _estado == ESTADO_LOOTEANDO:
		_fechar_lista_loot_flutuante()
		return

	var cadaver_perto: Node2D = _buscar_cadaver_proximo()
	if not is_instance_valid(cadaver_perto):
		_fechar_lista_loot_flutuante()
		return

	var itens_atuais: Array[String] = cadaver_perto.obter_itens_loot() if cadaver_perto.has_method("obter_itens_loot") else []
	var assinatura: String = str(cadaver_perto.get_instance_id()) + ":" + "|".join(itens_atuais)

	if cadaver_perto != _cadaver_proximo_ativo or not is_instance_valid(_container_loot_flutuante) or assinatura != _assinatura_loot_ativa:
		_abrir_lista_loot_flutuante(cadaver_perto, itens_atuais, assinatura)
	else:
		_posicionar_lista_loot_flutuante(cadaver_perto)


func _buscar_cadaver_proximo() -> Node2D:
	var raio_deteccao: float = DISTANCIA_LOOT + 14.0
	var mais_proximo: Node2D = null
	var menor_dist: float = raio_deteccao

	for corpo: Node in get_tree().get_nodes_in_group("lootavel"):
		if corpo is Node2D and is_instance_valid(corpo):
			if corpo.has_method("tem_loot_disponivel") and corpo.tem_loot_disponivel():
				var d: float = global_position.distance_to(corpo.global_position)
				if d <= menor_dist:
					menor_dist = d
					mais_proximo = corpo

	if is_instance_valid(mais_proximo):
		return mais_proximo

	for inimigo: Node in get_tree().get_nodes_in_group("inimigos"):
		if inimigo is Node2D and is_instance_valid(inimigo):
			if inimigo.has_method("eh_cadaver_ativo") and inimigo.eh_cadaver_ativo():
				var d: float = global_position.distance_to(inimigo.global_position)
				if d <= menor_dist:
					menor_dist = d
					mais_proximo = inimigo

	return mais_proximo


func _criar_estilo_botao_loot(cor_fundo: Color, cor_borda: Color) -> StyleBoxFlat:
	var estilo: StyleBoxFlat = StyleBoxFlat.new()
	estilo.bg_color = cor_fundo
	estilo.border_width_left = 1
	estilo.border_width_right = 1
	estilo.border_width_top = 1
	estilo.border_width_bottom = 1
	estilo.border_color = cor_borda
	estilo.content_margin_left = 4.0
	estilo.content_margin_right = 4.0
	estilo.content_margin_top = 1.0
	estilo.content_margin_bottom = 1.0
	return estilo


func _abrir_lista_loot_flutuante(cadaver: Node2D, itens: Array[String], assinatura: String) -> void:
	_fechar_lista_loot_flutuante()
	if not is_instance_valid(cadaver):
		return

	_cadaver_proximo_ativo = cadaver
	_assinatura_loot_ativa = assinatura
	_container_loot_flutuante = VBoxContainer.new()
	_container_loot_flutuante.z_index = 150
	_container_loot_flutuante.mouse_filter = Control.MOUSE_FILTER_STOP
	_container_loot_flutuante.add_theme_constant_override("separation", 2)

	var estilo_normal: StyleBoxFlat = _criar_estilo_botao_loot(Color(0.06, 0.06, 0.09, 0.72), Color(0.35, 0.28, 0.08, 0.85))
	var estilo_hover: StyleBoxFlat = _criar_estilo_botao_loot(Color(0.24, 0.18, 0.05, 0.92), Color(1.0, 0.85, 0.2, 1.0))

	if itens.is_empty():
		var lbl_vazio: Label = Label.new()
		lbl_vazio.text = "· Vazio"
		lbl_vazio.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl_vazio.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if fonte_pixel:
			lbl_vazio.add_theme_font_override("font", fonte_pixel)
		lbl_vazio.add_theme_font_size_override("font_size", 10)
		lbl_vazio.add_theme_color_override("font_color", Color(0.65, 0.65, 0.7))
		lbl_vazio.add_theme_color_override("font_outline_color", Color.BLACK)
		lbl_vazio.add_theme_constant_override("outline_size", 3)
		_container_loot_flutuante.add_child(lbl_vazio)
	else:
		for i: int in range(itens.size()):
			var nome_item: String = itens[i]
			var btn: Button = Button.new()
			btn.text = "[ " + nome_item + " ]"
			btn.flat = false
			btn.mouse_filter = Control.MOUSE_FILTER_STOP
			btn.focus_mode = Control.FOCUS_NONE
			btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			btn.add_theme_stylebox_override("normal", estilo_normal)
			btn.add_theme_stylebox_override("hover", estilo_hover)
			btn.add_theme_stylebox_override("pressed", estilo_hover)
			btn.add_theme_stylebox_override("focus", estilo_normal)
			if fonte_pixel:
				btn.add_theme_font_override("font", fonte_pixel)
			btn.add_theme_font_size_override("font_size", 11)
			btn.add_theme_color_override("font_color", Color(1.0, 0.9, 0.35))
			btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.88))
			btn.add_theme_color_override("font_outline_color", Color.BLACK)
			btn.add_theme_constant_override("outline_size", 3)

			btn.pressed.connect(func() -> void:
				_lootear_item_especifico(cadaver, nome_item)
			)

			_container_loot_flutuante.add_child(btn)
			_botoes_loot_ativos.append({
				"botao": btn,
				"item": nome_item,
				"cadaver": cadaver
			})

	get_parent().add_child(_container_loot_flutuante)
	_posicionar_lista_loot_flutuante(cadaver)


func _posicionar_lista_loot_flutuante(cadaver: Node2D) -> void:
	if not is_instance_valid(_container_loot_flutuante) or not is_instance_valid(cadaver):
		return
	var qtd_itens: int = maxi(1, _container_loot_flutuante.get_child_count())
	var altura_lista: float = float(qtd_itens) * 20.0
	_container_loot_flutuante.global_position = (cadaver.global_position + Vector2(-46.0, -46.0 - altura_lista)).round()


func _tentar_clicar_item_loot_flutuante(event: InputEventMouseButton) -> bool:
	if not is_instance_valid(_container_loot_flutuante) or _botoes_loot_ativos.is_empty():
		return false

	var mouse_mundo: Vector2 = get_global_mouse_position()
	var mouse_tela: Vector2 = event.global_position

	for entrada: Dictionary in _botoes_loot_ativos:
		var btn: Variant = entrada.get("botao", null)
		if btn is Button and is_instance_valid(btn) and btn.visible:
			var rect: Rect2 = btn.get_global_rect()
			var rect_expandido: Rect2 = rect.grow(3.0)
			if rect_expandido.has_point(mouse_tela) or rect_expandido.has_point(mouse_mundo):
				var cadaver_ref: Variant = entrada.get("cadaver", _cadaver_proximo_ativo)
				var item_nome: String = str(entrada.get("item", ""))
				if cadaver_ref is Node2D and is_instance_valid(cadaver_ref):
					_lootear_item_especifico(cadaver_ref, item_nome)
				return true

	return false


func _lootear_item_especifico(cadaver: Node2D, nome_item: String) -> void:
	if not is_instance_valid(cadaver) or not cadaver.has_method("obter_itens_loot"):
		_fechar_lista_loot_flutuante()
		return

	var itens_atuais: Array[String] = cadaver.obter_itens_loot()
	var idx: int = itens_atuais.find(nome_item)
	if idx == -1:
		_atualizar_proximidade_cadaver()
		return

	if cadaver.has_method("lootear_item"):
		var coletado: String = cadaver.lootear_item(idx, self)
		if coletado != "":
			_efeito_explosao_ouro(cadaver.global_position + Vector2(0, -10))
			_criar_texto_flutuante(coletado, Color(1.0, 0.85, 0.15))
			acao_lootear_concluida.emit([coletado], cadaver)

	var restantes: Array[String] = cadaver.obter_itens_loot() if cadaver.has_method("obter_itens_loot") else []
	var assinatura_nova: String = str(cadaver.get_instance_id()) + ":" + "|".join(restantes)
	_abrir_lista_loot_flutuante(cadaver, restantes, assinatura_nova)


func _fechar_lista_loot_flutuante() -> void:
	_cadaver_proximo_ativo = null
	_assinatura_loot_ativa = ""
	_botoes_loot_ativos.clear()
	if is_instance_valid(_container_loot_flutuante):
		_container_loot_flutuante.queue_free()
	_container_loot_flutuante = null

# ============================================================
# 8. PERSEGUIÇÃO INSISTENTE E COMBATE
# ============================================================

func _processar_perseguicao(delta: float) -> void:
	if not is_instance_valid(_alvo_atual) or not _alvo_atual.is_in_group("inimigos"):
		_em_postura_batalha = false
		_alvo_atual = null
		_caminho_pontos_pixels.clear()
		if _linha_caminho:
			_linha_caminho.clear_points()
		_avancar_fila()
		return

	var pos_alvo: Vector2 = _alvo_atual.global_position
	var distancia_alvo: float = global_position.distance_to(pos_alvo)

	if postura_atual == PosturaCombate.MANTER_DISTANCIA:
		_tempo_acumulado = 0.0
		if distancia_alvo < DISTANCIA_SEGURA_POSTURA:
			_em_postura_batalha = false
			var direcao_afastamento: Vector2 = global_position - pos_alvo
			if direcao_afastamento.length_squared() <= 0.001:
				direcao_afastamento = Vector2.RIGHT
			else:
				direcao_afastamento = direcao_afastamento.normalized()
			var destino_seguro: Vector2 = pos_alvo + direcao_afastamento * DISTANCIA_SEGURA_POSTURA
			_mover_ate_posicao(delta, destino_seguro)
		else:
			_em_postura_batalha = true
			_caminho_pontos_pixels.clear()
			if _linha_caminho:
				_linha_caminho.clear_points()
			velocity = Vector2.ZERO
			move_and_slide()
			_olhar_para_ponto(pos_alvo)
			_tratar_animacao_movimento(false, true)
		return

	if distancia_alvo <= DISTANCIA_ATAQUE:
		_em_postura_batalha = true
		_caminho_pontos_pixels.clear()
		if _linha_caminho:
			_linha_caminho.clear_points()

		var diferenca_y: float = abs(global_position.y - pos_alvo.y)
		if diferenca_y < 8.0:
			var direcao_desvio: float = -1.0 if global_position.y <= pos_alvo.y else 1.0
			velocity = Vector2(0.0, direcao_desvio * 45.0)
		else:
			velocity = Vector2.ZERO

		move_and_slide()

		_olhar_para_ponto(pos_alvo)
		_tratar_animacao_movimento(false, true)

		_tempo_acumulado += delta
		if _tempo_acumulado >= tick_do_relogio:
			_tempo_acumulado = 0.0
			_executar_ataque_visual()
		return

	_em_postura_batalha = false
	_tempo_acumulado = minf(_tempo_acumulado + delta, tick_do_relogio)

	if postura_atual == PosturaCombate.PERSEGUIR:
		_mover_ate_posicao(delta, pos_alvo)
	elif postura_atual == PosturaCombate.MANTER_POSICAO:
		velocity = Vector2.ZERO
		move_and_slide()
		_olhar_para_ponto(pos_alvo)
		_tratar_animacao_movimento(false, true)


func _checar_visao_com_cache(origem: Vector2, destino: Vector2) -> bool:
	if _timer_visao <= 0.0:
		_timer_visao = 0.12
		_ultima_visao_ok = _tem_linha_de_visao(origem, destino)
	return _ultima_visao_ok


func _mover_ate_posicao(delta: float, destino: Vector2) -> void:
	if _checar_visao_com_cache(global_position, destino):
		_caminho_pontos_pixels.clear()
		if _linha_caminho:
			_linha_caminho.clear_points()

		var direcao: Vector2 = global_position.direction_to(destino)
		velocity = direcao * velocidade_de_movimento
		move_and_slide()
		_tratar_animacao_movimento(true)
		return

	_tempo_recalculo_rota -= delta
	if _tempo_recalculo_rota <= 0.0 or _caminho_pontos_pixels.is_empty():
		_tempo_recalculo_rota = tempo_recalculo_rota_base
		_caminho_pontos_pixels = _calcular_caminho_astar(global_position, destino)

	if not _caminho_pontos_pixels.is_empty():
		var proximo_ponto: Vector2 = _caminho_pontos_pixels[0]
		if global_position.distance_to(proximo_ponto) < 8.0:
			_caminho_pontos_pixels.pop_front()
			if _caminho_pontos_pixels.is_empty():
				return
			proximo_ponto = _caminho_pontos_pixels[0]

		var direcao: Vector2 = global_position.direction_to(proximo_ponto)
		velocity = direcao * velocidade_de_movimento
		move_and_slide()
		_tratar_animacao_movimento(true)
	else:
		var direcao: Vector2 = global_position.direction_to(destino)
		velocity = direcao * velocidade_de_movimento
		move_and_slide()
		_tratar_animacao_movimento(true)

# ============================================================
# 9. EXECUÇÃO DA FILA EMPILHÁVEL
# ============================================================

func _processar_fila_idle(delta: float) -> void:
	velocity = Vector2.ZERO
	move_and_slide()
	_tratar_animacao_movimento(false)

	if _fila_acoes.is_empty():
		_tempo_acumulado = 0.0
		return

	_tempo_acumulado += delta
	if _tempo_acumulado >= tick_do_relogio:
		_tempo_acumulado = 0.0
		_executar_proximo_comando()


func _executar_proximo_comando() -> void:
	if _fila_acoes.is_empty():
		return
	var acao: Dictionary = _fila_acoes[0]

	match acao.get("tipo", ""):
		ACAO_ATACAR:
			var alvo_especifico: Node2D = acao.get("alvo", null)
			if is_instance_valid(alvo_especifico) and alvo_especifico.is_in_group("inimigos"):
				_alvo_atual = alvo_especifico
			else:
				_alvo_atual = _buscar_inimigo_mais_proximo()

			if is_instance_valid(_alvo_atual):
				_estado = ESTADO_PERSEGUINDO
				_tempo_acumulado = tick_do_relogio
				_criar_marcador_alvo(acao, Color(1.0, 0.15, 0.15, 0.6))
			else:
				_avancar_fila()
		ACAO_LOOTEAR:
			var corpo_alvo: Node2D = acao.get("alvo", null)
			if is_instance_valid(corpo_alvo) and corpo_alvo.is_in_group("lootavel"):
				_alvo_atual = corpo_alvo
				_estado = ESTADO_LOOTEANDO
				_criar_marcador_alvo(acao, Color(1.0, 0.85, 0.1, 0.7))
			else:
				_avancar_fila()
		ACAO_MOVER:
			var pos_destino: Vector2 = acao.get("pos", Vector2.ZERO)
			_caminho_pontos_pixels = _calcular_caminho_astar(global_position, pos_destino)
			if _caminho_pontos_pixels.size() > 0:
				_estado = ESTADO_MOVENDO
			else:
				_avancar_fila()
		_:
			_avancar_fila()

# ============================================================
# 10. COMBATE, ATAQUE ESPECIAL E RECEBIMENTO DE DANO
# ============================================================

func _executar_ataque_visual() -> void:
	if not is_instance_valid(_alvo_atual):
		return

	_olhar_para_ponto(_alvo_atual.global_position)
	_aplicar_textura_corpo_base()
	_atualizar_overlay_arma()

	if is_instance_valid(_animador):
		var anim_ataque: String = _obter_animacao_ataque()
		if _animador.has_animation(anim_ataque):
			_animador.play(anim_ataque)

	_sincronizar_weapon_com_corpo()

	_contador_ataques += 1
	var is_especial: bool = (_contador_ataques >= _proximo_ataque_especial)
	var dano_final: int = dano_base

	if is_especial:
		_contador_ataques = 0
		_proximo_ataque_especial = randi_range(4, 5)
		dano_final = int(round(float(dano_base) * 1.30))
		_efeito_tremer_sprite()
		_tocar_sfx(som_ataque_especial, randf_range(1.15, 1.30))
		_criar_particulas_pixel(_alvo_atual.global_position + Vector2(0, -10), 24, Color(1.0, 0.85, 0.15), 1.45)
	else:
		_tocar_sfx(som_ataque_normal, randf_range(0.95, 1.05))
		_criar_particulas_pixel(_alvo_atual.global_position + Vector2(0, -10), 8, Color.WHITE, 1.0)

	if _alvo_atual.has_method("receber_dano"):
		_alvo_atual.receber_dano(dano_final, self)
		dano_causado.emit(dano_final, _alvo_atual, "")


func receber_dano(quantidade: int, atacante: Node2D = null) -> void:
	_definir_descanso_ativo(false)
	_tempo_descanso = 0.0
	vida_atual = maxi(0, vida_atual - quantidade)
	_atualizar_barra_vida()
	_notificar_status_hud()
	dano_recebido.emit(quantidade, atacante)

	if _estado == ESTADO_IDLE and _fila_acoes.is_empty() and is_instance_valid(atacante):
		enfileirar_acao(ACAO_ATACAR, atacante)

	if is_instance_valid(_animador) and _animador.has_animation("damage_death"):
		var anim_atual: String = _animador.current_animation
		if not _animacao_eh_ataque(anim_atual):
			_animador.play("damage_death")

	if is_instance_valid(_body):
		var tween_escala: Tween = create_tween()
		tween_escala.tween_property(_body, "scale", Vector2(1.25, 0.75), 0.08)
		tween_escala.tween_property(_body, "scale", Vector2.ONE, 0.08)

		_body.modulate = Color.RED
		await get_tree().create_timer(0.1).timeout
		if is_instance_valid(_body):
			_body.modulate = _modulate_original_body

	_criar_texto_flutuante("-" + str(quantidade), Color(1.0, 0.25, 0.25))
	_criar_particulas_pixel(global_position + Vector2(0, -10), 10, Color(1.0, 0.3, 0.3), 1.0)

	if vida_atual <= 0:
		_morrer()


func _efeito_tremer_sprite() -> void:
	if not is_instance_valid(_body):
		return
	var pos_original: Vector2 = _body.position
	var tween: Tween = create_tween()
	for i: int in range(6):
		var offset: Vector2 = Vector2(randf_range(-4.0, 4.0), randf_range(-3.0, 3.0))
		tween.tween_property(_body, "position", pos_original + offset, 0.03)
	tween.tween_property(_body, "position", pos_original, 0.03)


func _ao_terminar_animacao(nome: String) -> void:
	if nome == "damage_death" and vida_atual > 0:
		_tratar_animacao_movimento(false, _em_postura_batalha)
		return

	if not _animacao_eh_ataque(nome):
		return
	if not is_instance_valid(_alvo_atual) or not _alvo_atual.is_in_group("inimigos"):
		_em_postura_batalha = false
		_alvo_atual = null
		_estado = ESTADO_IDLE
		_avancar_fila()
	else:
		_estado = ESTADO_PERSEGUINDO
		_olhar_para_ponto(_alvo_atual.global_position)
	_tratar_animacao_movimento(false, is_instance_valid(_alvo_atual))

# ============================================================
# 11. GERENCIAMENTO DA FILA EMPILHÁVEL
# ============================================================

func enfileirar_acao(tipo: String, alvo: Node2D = null) -> void:
	if tipo == ACAO_ATACAR or tipo == ACAO_LOOTEAR:
		if not is_instance_valid(alvo):
			return
		if not _fila_acoes.is_empty():
			var ultima: Dictionary = _fila_acoes.back()
			if ultima.get("tipo") == tipo and ultima.get("alvo") == alvo:
				return

		_definir_descanso_ativo(false)
		_tempo_descanso = 0.0
		var nova_acao: Dictionary = {"tipo": tipo, "alvo": alvo}
		_fila_acoes.append(nova_acao)

		var cor_marcador: Color = Color(1.0, 0.15, 0.15, 0.55) if tipo == ACAO_ATACAR else Color(1.0, 0.85, 0.1, 0.65)
		_criar_marcador_alvo(nova_acao, cor_marcador)

		if _estado == ESTADO_IDLE and _fila_acoes.size() == 1:
			_executar_proximo_comando()

	get_tree().call_group("interface", "atualizar_fila", _fila_acoes)


func _avancar_fila() -> void:
	if not _fila_acoes.is_empty():
		_remover_marcador(_fila_acoes[0])
		_fila_acoes.pop_front()

	_em_postura_batalha = false
	_estado = ESTADO_IDLE
	_alvo_atual = null
	_tempo_acumulado = 0.0
	_caminho_pontos_pixels.clear()
	_tempo_travado = 0.0
	if _linha_caminho:
		_linha_caminho.clear_points()
	get_tree().call_group("interface", "atualizar_fila", _fila_acoes)

	if not _fila_acoes.is_empty():
		_executar_proximo_comando()


func _limpar_fila() -> void:
	for acao: Dictionary in _fila_acoes:
		_remover_marcador(acao)
	_fila_acoes.clear()
	_definir_descanso_ativo(false)
	_em_postura_batalha = false
	_estado = ESTADO_IDLE
	_alvo_atual = null
	_tempo_acumulado = 0.0
	velocity = Vector2.ZERO
	_caminho_pontos_pixels.clear()
	_tempo_travado = 0.0
	if _linha_caminho:
		_linha_caminho.clear_points()
	get_tree().call_group("interface", "atualizar_fila", _fila_acoes)


func cancelar_fila_acoes() -> void:
	_limpar_fila()

# ============================================================
# 12. CLIQUES NO MAPA, ALVOS E 'DEAD CREATURE'
# ============================================================

func processar_clique_mapa_na_posicao(posicao_mundo: Vector2) -> void:
	_processar_clique_esquerdo(posicao_mundo)


func _processar_clique_esquerdo(posicao_mundo: Vector2) -> void:
	var mouse_pos: Vector2 = posicao_mundo
	_definir_descanso_ativo(false)
	_tempo_descanso = 0.0

	# 1. Prioridade: inimigo
	var inimigos: Array[Node] = get_tree().get_nodes_in_group("inimigos")
	for inimigo: Node in inimigos:
		if inimigo is Node2D and is_instance_valid(inimigo):
			if mouse_pos.distance_to(inimigo.global_position) < DISTANCIA_CLIQUE_ALVO:
				enfileirar_acao(ACAO_ATACAR, inimigo)
				return

	# 2. Prioridade: cadáver / loot
	var corpos: Array[Node] = get_tree().get_nodes_in_group("lootavel")
	for corpo: Node in corpos:
		if corpo is Node2D and is_instance_valid(corpo):
			if mouse_pos.distance_to(corpo.global_position) < DISTANCIA_CLIQUE_ALVO:
				enfileirar_acao(ACAO_LOOTEAR, corpo)
				return

	# 3. Prioridade: mover no mapa
	var posicao_partida: Vector2 = _obter_posicao_futura_da_fila()
	var caminho_suave: Array[Vector2] = _calcular_caminho_astar(posicao_partida, mouse_pos)
	if not caminho_suave.is_empty():
		var marcador: Sprite2D = Sprite2D.new()
		var img: Image = Image.create(12, 12, false, Image.FORMAT_RGBA8)
		img.fill(Color(1.0, 1.0, 0.2, 0.6))
		marcador.texture = ImageTexture.create_from_image(img)
		marcador.global_position = caminho_suave.back()
		get_parent().call_deferred("add_child", marcador)

		_fila_acoes.append({
			"tipo": ACAO_MOVER,
			"pos": caminho_suave.back(),
			"caminho": caminho_suave,
			"marcador": marcador
		})
		get_tree().call_group("interface", "atualizar_fila", _fila_acoes)

		if _estado == ESTADO_IDLE and _fila_acoes.size() == 1:
			_executar_proximo_comando()
		return

	# 4. Última prioridade: clique direto em si mesmo
	if mouse_pos.distance_to(global_position) <= minf(DISTANCIA_CLIQUE_PROPRIO, 14.0):
		print("Esse é você")


func _obter_posicao_futura_da_fila() -> Vector2:
	var pos_estimada: Vector2 = global_position
	for acao: Dictionary in _fila_acoes:
		var tipo: String = acao.get("tipo", "")
		if tipo == ACAO_MOVER:
			pos_estimada = acao.get("pos", pos_estimada)
		elif tipo == ACAO_ATACAR or tipo == ACAO_LOOTEAR:
			var alvo: Node2D = acao.get("alvo", null)
			if is_instance_valid(alvo):
				pos_estimada = alvo.global_position
	return pos_estimada

# ============================================================
# 13. EFEITOS VISUAIS PIXEL PERFECT, BARRA DE VIDA E SFX
# ============================================================

func _criar_interface_vida() -> void:
	var altura_cabeca: float = -24.0
	if is_instance_valid(_body) and _body.texture:
		var altura_frame: float = float(_body.texture.get_height()) / float(maxi(1, _body.vframes))
		if _body.centered:
			altura_cabeca = -(altura_frame * 0.5) + _body.offset.y
		else:
			altura_cabeca = _body.offset.y

	var largura_barra: float = 56.0
	var altura_barra: float = 6.0
	var pos_y_barra: float = round(altura_cabeca - altura_barra - 15.0)
	var pos_x_barra: float = round(-largura_barra * 0.5)

	_barra_vida = ProgressBar.new()
	_barra_vida.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_barra_vida.show_percentage = false
	_barra_vida.max_value = vida_maxima
	_barra_vida.value = vida_atual
	_barra_vida.size = Vector2(largura_barra, altura_barra)
	_barra_vida.position = Vector2(pos_x_barra, pos_y_barra)
	_barra_vida.z_index = 20

	var estilo_fundo: StyleBoxFlat = StyleBoxFlat.new()
	estilo_fundo.bg_color = Color(0.08, 0.08, 0.08, 0.85)
	estilo_fundo.border_width_left = 1
	estilo_fundo.border_width_right = 1
	estilo_fundo.border_width_top = 1
	estilo_fundo.border_width_bottom = 1
	estilo_fundo.border_color = Color.BLACK
	_barra_vida.add_theme_stylebox_override("background", estilo_fundo)

	_estilo_preenchimento = StyleBoxFlat.new()
	_estilo_preenchimento.bg_color = Color(0.1, 1.0, 0.2)
	_barra_vida.add_theme_stylebox_override("fill", _estilo_preenchimento)
	add_child(_barra_vida)

	_label_nome = Label.new()
	_label_nome.text = nome_personagem
	_label_nome.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_label_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if fonte_pixel:
		_label_nome.add_theme_font_override("font", fonte_pixel)
	_label_nome.add_theme_font_size_override("font_size", 10)
	_label_nome.add_theme_color_override("font_color", Color.WHITE)
	_label_nome.add_theme_color_override("font_outline_color", Color.BLACK)
	_label_nome.add_theme_constant_override("outline_size", 3)
	_label_nome.size = Vector2(120, 14)
	_label_nome.position = Vector2(-60.0, pos_y_barra - 13.0)
	_label_nome.z_index = 20
	add_child(_label_nome)


func _atualizar_barra_vida() -> void:
	if not _barra_vida:
		return
	_barra_vida.max_value = vida_maxima
	_barra_vida.value = vida_atual

	var pct: float = clampf(float(vida_atual) / float(vida_maxima), 0.0, 1.0)
	var verde_neon: Color = Color(0.1, 1.0, 0.2)
	var vermelho_sangue_escuro: Color = Color(0.45, 0.0, 0.04)
	_estilo_preenchimento.bg_color = vermelho_sangue_escuro.lerp(verde_neon, pct)


func _criar_texto_flutuante(texto: String, cor: Color) -> void:
	if not is_inside_tree() or not get_parent():
		return
	var label: Label = Label.new()
	label.text = texto
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if fonte_pixel:
		label.add_theme_font_override("font", fonte_pixel)
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", cor)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	label.z_index = 100
	label.global_position = (global_position + Vector2(-12, -36)).round()

	get_parent().add_child(label)

	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 32.0, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 1.2).set_delay(0.3)
	tween.chain().tween_callback(label.queue_free)


func _criar_particulas_pixel(pos_mundo: Vector2, quantidade: int, cor: Color, mult_velocidade: float = 1.0) -> void:
	if not is_inside_tree() or not get_parent():
		return
	var tamanhos: Array[int] = [1, 2]
	for tam: int in tamanhos:
		var particulas: CPUParticles2D = CPUParticles2D.new()
		particulas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		particulas.global_position = pos_mundo.round()
		particulas.emitting = true
		particulas.one_shot = true
		particulas.explosiveness = 1.0
		particulas.amount = maxi(1, int(float(quantidade) / 2.0))
		particulas.lifetime = 0.45 * mult_velocidade
		particulas.direction = Vector2(0, -1)
		particulas.spread = 180.0
		particulas.gravity = Vector2(0, 320)
		particulas.initial_velocity_min = 45.0 * mult_velocidade
		particulas.initial_velocity_max = 110.0 * mult_velocidade
		particulas.color = cor

		var img: Image = Image.create(tam, tam, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		particulas.texture = ImageTexture.create_from_image(img)

		get_parent().add_child(particulas)

		get_tree().create_timer(0.9).timeout.connect(func() -> void:
			if is_instance_valid(particulas):
				particulas.queue_free()
		)


func _tocar_sfx(stream: AudioStream, pitch: float = 1.0) -> void:
	if not stream or not _player_sfx:
		return
	_player_sfx.stream = stream
	_player_sfx.pitch_scale = pitch
	_player_sfx.play()


func _morrer() -> void:
	print("💀 ", nome_personagem, " foi derrotado!")
	_fechar_lista_loot_flutuante()
	_em_postura_batalha = false
	_limpar_fila()
	if is_instance_valid(_animador) and _animador.has_animation("damage_death"):
		_animador.play("damage_death")

# ============================================================
# 14. MARCADORES E PATHFINDING (A* + STRING PULLING + CACHE)
# ============================================================

func _criar_marcador_alvo(acao: Dictionary, cor: Color) -> void:
	_remover_marcador(acao)
	var alvo: Node2D = acao.get("alvo", null)
	if not is_instance_valid(alvo):
		return
	var marcador: Sprite2D = Sprite2D.new()
	var img: Image = Image.create(14, 14, false, Image.FORMAT_RGBA8)
	img.fill(cor)
	marcador.texture = ImageTexture.create_from_image(img)
	marcador.z_index = 10
	acao["marcador"] = marcador
	alvo.call_deferred("add_child", marcador)


func _remover_marcador(acao: Dictionary) -> void:
	if acao.has("marcador"):
		var marcador: Variant = acao["marcador"]
		if is_instance_valid(marcador):
			marcador.queue_free()
		acao.erase("marcador")


func _resolver_nav_region() -> Node:
	if is_instance_valid(navigation_region):
		return navigation_region
	if get_tree().current_scene:
		navigation_region = get_tree().current_scene.get_node_or_null("NavigationRegion2D")
	return navigation_region


func _obter_grid_cacheado(nav_region: Node) -> GridHelper:
	var chave: int = nav_region.get_instance_id()
	if _cache_grids.has(chave):
		var grid_existente: Variant = _cache_grids[chave]
		if grid_existente is GridHelper and is_instance_valid(grid_existente.mapa_referencia):
			return grid_existente

	var novo_grid: GridHelper = GridHelper.new(nav_region)
	_cache_grids[chave] = novo_grid
	return novo_grid


func _calcular_caminho_astar(origem: Vector2, destino: Vector2) -> Array[Vector2]:
	var nav_region: Node = _resolver_nav_region()
	if not is_instance_valid(nav_region):
		return []

	var grid: GridHelper = _obter_grid_cacheado(nav_region)
	var tilemap_ref: TileMapLayer = grid.mapa_referencia
	if not is_instance_valid(tilemap_ref):
		return []

	var mapa_nav: RID = get_world_2d().navigation_map
	var destino_seguro: Vector2 = NavigationServer2D.map_get_closest_point(mapa_nav, destino)

	var start_tile: Vector2i = tilemap_ref.local_to_map(tilemap_ref.to_local(origem))
	var end_tile: Vector2i = tilemap_ref.local_to_map(tilemap_ref.to_local(destino_seguro))
	end_tile = grid.get_closest_passable_tile(end_tile)

	var path_tiles: Array = PathfinderGrid.find_path_astar(start_tile, end_tile, grid)
	if path_tiles.is_empty():
		return []

	var pixel_path: Array[Vector2] = []
	for tile: Vector2i in path_tiles:
		pixel_path.append(tilemap_ref.to_global(tilemap_ref.map_to_local(tile)))

	return _suavizar_caminho(pixel_path)


func _suavizar_caminho(caminho_original: Array[Vector2]) -> Array[Vector2]:
	if caminho_original.size() <= 2:
		return caminho_original

	var caminho_suave: Array[Vector2] = []
	var index_atual: int = 0
	caminho_suave.append(caminho_original[0])

	while index_atual < caminho_original.size() - 1:
		var mais_longe_visivel: int = index_atual + 1

		for lookahead: int in range(index_atual + 2, caminho_original.size()):
			if _tem_linha_de_visao(caminho_original[index_atual], caminho_original[lookahead]):
				mais_longe_visivel = lookahead
			else:
				break

		caminho_suave.append(caminho_original[mais_longe_visivel])
		index_atual = mais_longe_visivel

	return caminho_suave


func _tem_linha_de_visao(from_pos: Vector2, to_pos: Vector2) -> bool:
	var space_state: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from_pos, to_pos, 1)
	var result: Dictionary = space_state.intersect_ray(query)
	return result.is_empty()

# ============================================================
# 15. ARMAS (OVERLAY), ESTILOS DE ATAQUE E ANIMAÇÕES
# ============================================================

func _trocar_arma(direcao: int) -> void:
	if _lista_de_armas.is_empty():
		return
	_indice_arma_atual = wrapi(_indice_arma_atual + direcao, 0, _lista_de_armas.size())
	_arma_atual = _lista_de_armas[_indice_arma_atual]
	get_tree().call_group("interface", "atualizar_indicador", _indice_arma_atual)
	_atualizar_overlay_arma()
	_sincronizar_weapon_com_corpo()


func _obter_config_arma_atual() -> Dictionary:
	return CONFIG_ARMAS.get(_arma_atual, {
		"arquivo": "",
		"estilo": ESTILO_ATAQUE_PADRAO,
		"offset": Vector2.ZERO,
	})


func _obter_animacao_ataque() -> String:
	var cfg: Dictionary = _obter_config_arma_atual()
	var estilo: String = str(cfg.get("estilo", ESTILO_ATAQUE_PADRAO))
	var sufixo_dir: String = "_costas" if _olhando_costas else "_frente"
	var anim_especifica: String = estilo + sufixo_dir
	var anim_fallback: String = ESTILO_ATAQUE_PADRAO + sufixo_dir

	if is_instance_valid(_animador) and _animador.has_animation(anim_especifica):
		return anim_especifica
	if is_instance_valid(_animador) and _animador.has_animation(anim_fallback):
		return anim_fallback
	return anim_especifica


func _animacao_eh_ataque(nome_anim: String) -> bool:
	if nome_anim.ends_with("_frente") or nome_anim.ends_with("_costas"):
		var base_nome: String = nome_anim.trim_suffix("_frente").trim_suffix("_costas")
		if base_nome in ESTILOS_ATAQUE_VALIDOS:
			return true
	return false


func _aplicar_textura_corpo_base() -> void:
	if not is_instance_valid(_body):
		return
	if _body.texture == null or _body.texture.resource_path != CAMINHO_CORPO_BASE:
		_body.texture = load(CAMINHO_CORPO_BASE)


func _atualizar_overlay_arma() -> void:
	if not is_instance_valid(_weapon):
		return

	var cfg: Dictionary = _obter_config_arma_atual()
	var nome_arquivo: String = str(cfg.get("arquivo", ""))

	if _arma_atual == "" or nome_arquivo == "":
		_path_arma_atual = ""
		_weapon.texture = null
		_weapon.visible = false
		return

	var caminho_arma: String = PASTA_ARMAS + nome_arquivo
	if caminho_arma != _path_arma_atual:
		if ResourceLoader.exists(caminho_arma):
			_weapon.texture = load(caminho_arma)
			_path_arma_atual = caminho_arma
			_weapon.visible = true
		else:
			push_warning("⚠️ [ARMA] Arquivo de overlay não encontrado: " + caminho_arma)
			_weapon.texture = null
			_weapon.visible = false
	else:
		_weapon.visible = (_weapon.texture != null)


func _sincronizar_weapon_com_corpo() -> void:
	if not is_instance_valid(_weapon) or not is_instance_valid(_body):
		return

	if _arma_atual == "" or _weapon.texture == null:
		_weapon.visible = false
		return

	var cfg: Dictionary = _obter_config_arma_atual()
	var offset_extra: Vector2 = cfg.get("offset", Vector2.ZERO)
	if _body.flip_h:
		offset_extra.x = -offset_extra.x

	_weapon.visible = _body.visible
	_weapon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_weapon.hframes = _body.hframes
	_weapon.vframes = _body.vframes
	_weapon.frame = _body.frame
	_weapon.flip_h = _body.flip_h
	_weapon.centered = _body.centered
	_weapon.offset = _body.offset + offset_extra
	_weapon.position = _body.position
	_weapon.scale = _body.scale
	_weapon.rotation = _body.rotation
	_weapon.modulate = _body.modulate
	_weapon.z_index = _body.z_index + 1


func _olhar_para_ponto(alvo_pos: Vector2) -> void:
	var diff_x: float = alvo_pos.x - global_position.x
	var diff_y: float = alvo_pos.y - global_position.y

	if abs(diff_x) > 2.0 and is_instance_valid(_body):
		_body.flip_h = (diff_x < 0.0)

	if diff_y < -6.0:
		_olhando_costas = true
	else:
		_olhando_costas = false


func _tratar_animacao_movimento(movendo: bool, ignorar_velocidade: bool = false) -> void:
	_aplicar_textura_corpo_base()

	if is_instance_valid(_animador):
		var anim_atual: String = _animador.current_animation
		if _animacao_eh_ataque(anim_atual) and _animador.is_playing():
			return

	if not ignorar_velocidade:
		if velocity.x > 1.0:
			if is_instance_valid(_body):
				_body.flip_h = false
		elif velocity.x < -1.0:
			if is_instance_valid(_body):
				_body.flip_h = true

		if velocity.y < -1.0:
			_olhando_costas = true
		elif velocity.y > 1.0:
			_olhando_costas = false

	if is_instance_valid(_animador):
		var sufixo: String = "_costas" if _olhando_costas else "_frente"
		var proxima_anim: String = ""
		if movendo:
			proxima_anim = "andando" + sufixo
		elif _em_postura_batalha and _animador.has_animation("battle" + sufixo):
			proxima_anim = "battle" + sufixo
		else:
			proxima_anim = "parado" + sufixo

		if _animador.current_animation != proxima_anim:
			_animador.play(proxima_anim)


func _buscar_inimigo_mais_proximo() -> Node2D:
	var inimigos: Array[Node] = get_tree().get_nodes_in_group("inimigos")
	var inimigo_mais_proximo: Node2D = null
	var menor_distancia: float = INF
	for inimigo: Node in inimigos:
		if inimigo is Node2D and is_instance_valid(inimigo):
			var distancia: float = global_position.distance_to(inimigo.global_position)
			if distancia < menor_distancia:
				menor_distancia = distancia
				inimigo_mais_proximo = inimigo
	return inimigo_mais_proximo


func _mouse_sobre_popup_hud() -> bool:
	var hud: Node = get_tree().get_first_node_in_group("interface")
	if is_instance_valid(hud) and hud.has_method("ponto_sobre_hud"):
		return bool(hud.call("ponto_sobre_hud", get_viewport().get_mouse_position()))
	if is_instance_valid(hud) and hud.has_method("ponto_sobre_popup_character"):
		return bool(hud.call("ponto_sobre_popup_character", get_viewport().get_mouse_position()))
	return false


func _clique_sobre_hud(pos_tela: Vector2) -> bool:
	var hud: Node = get_tree().get_first_node_in_group("interface")
	if is_instance_valid(hud) and hud.has_method("ponto_sobre_hud"):
		return bool(hud.call("ponto_sobre_hud", pos_tela))
	if is_instance_valid(hud) and hud.has_method("ponto_sobre_popup_character"):
		if bool(hud.call("ponto_sobre_popup_character", pos_tela)):
			return true
	return false
