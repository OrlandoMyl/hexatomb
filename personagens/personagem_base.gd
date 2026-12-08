extends CharacterBody2D

const CATALOGO_ITENS := preload("res://sistemas/catalogo_itens.gd")
const FONTE_PIXEL_NOKIA: Font = preload("res://Fonts/nokiafc22.ttf")

signal acao_lootear_concluida(itens_coletados: Array[String], cadaver: Node2D)
signal status_alterado(hp_atual: int, hp_max: int, mana_atual: int, mana_max: int, xp_atual: int, xp_prox: int)
signal dano_causado(quantidade: int, alvo: Node2D, habilidade: String)
signal dano_recebido(quantidade: int, atacante: Node2D)
signal cura_realizada(quantidade: int, origem: String)
signal postura_alterada(postura: int)
signal panic_button_ativado
signal combat_mode_changed(active: bool)
signal tick_de_combate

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
const ICONE_LIGHTBLOW: Texture2D = preload("res://interface/assets/combat_cluster/icon_magia_lightblow.png")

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
@export_range(0.1, 10.0, 0.1) var duracao_modo_combate: float = 3.0
@export_range(0, 20, 1) var lightblow_cooldown_ticks: int = 2
@export_range(0.5, 15.0, 0.5) var janela_prioridade_alvo_manual: float = 5.0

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
var modo_combate: bool = false
var _tempo_modo_combate: float = 0.0
@onready var _brilho_modo_combate: Sprite2D = get_node_or_null("CombatGlow")
var _tween_brilho_combate: Tween = null

var _estado: String = ESTADO_IDLE
var _caminho_pontos_pixels: Array[Vector2] = []

var _posicao_anterior: Vector2 = Vector2.ZERO
var _tempo_travado: float = 0.0
var _tempo_recalculo_rota: float = 0.0
var _timer_visao: float = 0.0
var _ultima_visao_ok: bool = true

var _linha_caminho: Line2D
var _tempo_acumulado: float = 0.0
var _tempo_tick_combate: float = 0.0
var _tempo_prioridade_alvo_manual: float = 0.0
var _alvo_prioridade_manual: Node2D = null
var _alvo_atual: Node2D = null
var _atalhos_habilidades: Dictionary = {
	&"slot_1": &"",
	&"slot_2": &"",
	&"slot_3": &"",
}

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
var _descanso_vida_recuperada: int = 0
var _descanso_mana_recuperada: int = 0
var _descanso_log_publicado: bool = false
var _modulate_original_body: Color = Color.WHITE
var _tween_tint_descanso: Tween = null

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
@onready var _inventario_jogador: Node = get_node_or_null("InventarioJogador")
@onready var _relogio_acoes: Node = get_node_or_null("RelogioAcoes")

# ============================================================
# 4. INICIALIZAÇÃO E STATUS (HP / MANA / XP)
# ============================================================

func _ready() -> void:
	input_pickable = true
	vida_atual = vida_maxima
	mana_atual = mana_maxima
	if fonte_pixel == null:
		fonte_pixel = FONTE_PIXEL_NOKIA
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
		_criar_brilho_modo_combate()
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

	call_deferred("_anexar_marcador_se_ativo", get_parent(), _linha_caminho)


func _exit_tree() -> void:
	_fechar_lista_loot_flutuante()
	if is_instance_valid(_tween_brilho_combate) and _tween_brilho_combate.is_valid():
		_tween_brilho_combate.kill()
	for acao: Dictionary in _fila_acoes:
		_remover_marcador(acao)
	_fila_acoes.clear()
	if is_instance_valid(_linha_caminho) and not _linha_caminho.is_queued_for_deletion():
		_linha_caminho.queue_free()
	_linha_caminho = null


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


func ativar_descanso() -> bool:
	if is_in_combat():
		return false
	_limpar_fila()
	limpar_controle_virtual()
	var deve_descansar: bool = vida_atual > 0 and (vida_atual < vida_maxima or mana_atual < mana_maxima)
	_definir_descanso_ativo(deve_descansar)
	_tempo_descanso = 0.0
	return deve_descansar


func is_in_combat() -> bool:
	return modo_combate


func _ativar_modo_combate() -> void:
	_tempo_modo_combate = maxf(0.1, duracao_modo_combate)
	if modo_combate:
		return
	modo_combate = true
	combat_mode_changed.emit(true)
	if is_instance_valid(_brilho_modo_combate):
		_brilho_modo_combate.visible = true
		if is_instance_valid(_tween_brilho_combate) and _tween_brilho_combate.is_valid():
			_tween_brilho_combate.kill()
		_tween_brilho_combate = create_tween().set_loops()
		_tween_brilho_combate.tween_property(_brilho_modo_combate, "modulate:a", 0.65, 0.35)
		_tween_brilho_combate.tween_property(_brilho_modo_combate, "modulate:a", 0.25, 0.35)


func _atualizar_modo_combate(delta: float) -> void:
	if not modo_combate:
		return
	_tempo_modo_combate = maxf(0.0, _tempo_modo_combate - delta)
	if _tempo_modo_combate > 0.0:
		return
	modo_combate = false
	combat_mode_changed.emit(false)
	if is_instance_valid(_tween_brilho_combate) and _tween_brilho_combate.is_valid():
		_tween_brilho_combate.kill()
	_tween_brilho_combate = null
	if is_instance_valid(_brilho_modo_combate):
		_brilho_modo_combate.visible = false


func _criar_brilho_modo_combate() -> void:
	if not is_instance_valid(_body):
		return
	if not is_instance_valid(_brilho_modo_combate):
		push_warning("CombatGlow não existe na cena PersonagemBase.")
		return
	if _brilho_modo_combate.texture == null:
		var imagem: Image = Image.create(24, 24, false, Image.FORMAT_RGBA8)
		for y: int in range(24):
			for x: int in range(24):
				var distancia: float = Vector2(x - 11.5, y - 11.5).length() / 11.5
				var alfa: float = clampf((1.0 - distancia) * 0.34, 0.0, 0.34)
				imagem.set_pixel(x, y, Color(1.0, 0.08, 0.04, alfa))
		_brilho_modo_combate.texture = ImageTexture.create_from_image(imagem)
	_brilho_modo_combate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_brilho_modo_combate.position = _body.position
	_brilho_modo_combate.scale = Vector2(2.4, 2.4)
	_brilho_modo_combate.z_index = -1
	_brilho_modo_combate.visible = false
	_brilho_modo_combate.modulate.a = 0.25


func _definir_descanso_ativo(ativo: bool) -> void:
	if _descanso_ativo == ativo:
		return
	var estava_descansando: bool = _descanso_ativo
	_descanso_ativo = ativo
	if ativo:
		_descanso_vida_recuperada = 0
		_descanso_mana_recuperada = 0
		_descanso_log_publicado = false
	elif estava_descansando:
		_atualizar_log_recuperacao_descanso(true)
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


func _atualizar_log_recuperacao_descanso(finalizar: bool = false) -> void:
	if not _descanso_log_publicado and (finalizar or (_descanso_vida_recuperada <= 0 and _descanso_mana_recuperada <= 0)):
		return
	var mensagem: String
	if finalizar:
		mensagem = "Descanso encerrado: recuperou %d de vida e %d de mana" % [_descanso_vida_recuperada, _descanso_mana_recuperada]
	else:
		mensagem = "Descansando, já recuperou %d de vida e %d de mana" % [_descanso_vida_recuperada, _descanso_mana_recuperada]
	var encontrou_interface: bool = false
	for interface_node: Node in get_tree().get_nodes_in_group("interface"):
		if not is_instance_valid(interface_node) or not interface_node.has_method("registrar_log_atualizavel"):
			continue
		interface_node.call("registrar_log_atualizavel", "descanso_recuperacao", mensagem, "sistema", finalizar)
		encontrou_interface = true
	_descanso_log_publicado = encontrou_interface and not finalizar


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
		var mana_recuperada: int = mana_atual - mana_anterior
		if vida_recuperada > 0:
			cura_realizada.emit(vida_recuperada, "Descanso")
		if vida_atual != vida_anterior or mana_atual != mana_anterior:
			_descanso_vida_recuperada += vida_recuperada
			_descanso_mana_recuperada += mana_recuperada
			_atualizar_barra_vida()
			_notificar_status_hud()
			_atualizar_log_recuperacao_descanso()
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


func _executar_lightblow(alvo_especifico: Node2D = null) -> bool:
	var alvo_magia: Node2D = alvo_especifico
	if not is_instance_valid(alvo_magia):
		alvo_magia = _alvo_atual if is_instance_valid(_alvo_atual) else _buscar_inimigo_mais_proximo()
	if not is_instance_valid(alvo_magia) or not alvo_magia.is_in_group("inimigos"):
		return false
	if global_position.distance_to(alvo_magia.global_position) > DISTANCIA_MAGIA_E:
		return false
	if not gastar_mana(CUSTO_MAGIA_E):
		get_tree().call_group(
			"interface",
			"registrar_log_atualizavel",
			"conjuracao_lightblow",
			"[color=#9aa5b4]LightBlow cancelada: mana insuficiente.[/color]",
			"sistema",
			true
		)
		return false
	_ativar_modo_combate()

	var dano_magico: int = int(round(float(dano_base) * 1.6)) + (inteligencia * 2)
	var atingiu_algo: bool = false
	var dano_aplicado: int = 0

	if is_instance_valid(alvo_magia):
		_olhar_para_ponto(alvo_magia.global_position)
		if alvo_magia.has_method("receber_dano"):
			alvo_magia.receber_dano(dano_magico, self)
			dano_causado.emit(dano_magico, alvo_magia, "LightBlow")
			dano_aplicado = dano_magico
			_criar_particulas_pixel(alvo_magia.global_position + Vector2(0, -10), 22, Color(0.35, 0.8, 1.0), 1.35)
			atingiu_algo = dano_aplicado > 0

	if not atingiu_algo:
		for inimigo: Node in get_tree().get_nodes_in_group("inimigos"):
			if inimigo is Node2D and is_instance_valid(inimigo):
				var alvo_secundario: Node2D = inimigo as Node2D
				if global_position.distance_to(alvo_secundario.global_position) <= DISTANCIA_MAGIA_E:
					if alvo_secundario.has_method("receber_dano"):
						alvo_secundario.receber_dano(dano_magico, self)
						dano_causado.emit(dano_magico, alvo_secundario, "LightBlow")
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
	return true


func _armar_lightblow() -> void:
	solicitar_habilidade_combate(&"lightblow")


func solicitar_ataque_basico() -> void:
	var alvo: Node2D = obter_alvo_manual_recente()
	var selecao_manual: bool = is_instance_valid(alvo) and not _alvo_ataque_ja_enfileirado(alvo)
	if not selecao_manual:
		alvo = _buscar_inimigo_mais_proximo(true)
	if not is_instance_valid(alvo):
		_reportar_acao_combate_bloqueada(&"ataque_basico", "Não há outro alvo disponível para enfileirar.")
		return
	enfileirar_acao(ACAO_ATACAR, alvo, selecao_manual)


func obter_habilidades_combate_disponiveis() -> Array[Dictionary]:
	return [
		{
			"id": &"lightblow",
			"nome": "LightBlow",
			"icone": ICONE_LIGHTBLOW,
			"alcance_maximo": DISTANCIA_MAGIA_E,
			"custo_mana": CUSTO_MAGIA_E,
			"cooldown_ticks": lightblow_cooldown_ticks,
			"callback": Callable(self, "_executar_lightblow"),
		},
	]


func obter_habilidade_slot(slot_id: StringName) -> StringName:
	return StringName(_atalhos_habilidades.get(slot_id, ""))


func atribuir_habilidade_slot(slot_id: StringName, ability_id: StringName) -> bool:
	if not _atalhos_habilidades.has(slot_id):
		push_warning("Slot de habilidade desconhecido: %s" % slot_id)
		return false
	if ability_id.is_empty():
		_atalhos_habilidades[slot_id] = &""
		return true
	for habilidade: Dictionary in obter_habilidades_combate_disponiveis():
		if StringName(habilidade.get("id", "")) == ability_id:
			_atalhos_habilidades[slot_id] = ability_id
			return true
	return false


func solicitar_habilidade_combate(acao_id: StringName) -> void:
	var habilidade: Dictionary = _obter_habilidade_combate(acao_id)
	if habilidade.is_empty():
		_reportar_acao_combate_bloqueada(acao_id, "Esta habilidade não está disponível para a classe.")
		return
	if not is_instance_valid(_relogio_acoes) or not _relogio_acoes.has_method("enfileirar_acao_combate"):
		push_warning("Habilidade não armada: RelogioAcoes não está conectado.")
		return
	var custo_mana: int = int(habilidade.get("custo_mana", 0))
	if mana_atual < custo_mana:
		_reportar_acao_combate_bloqueada(acao_id, "Mana insuficiente para " + str(habilidade.get("nome", acao_id)) + ".")
		return

	var alvo: Node2D = obter_alvo_manual_recente()
	if not is_instance_valid(alvo):
		alvo = _buscar_inimigo_mais_proximo()
	if not is_instance_valid(alvo):
		_reportar_acao_combate_bloqueada(acao_id, str(habilidade.get("nome", acao_id)) + " precisa de um alvo ativo.")
		return

	_definir_descanso_ativo(false)
	_tempo_descanso = 0.0
	var callback: Callable = habilidade.get("callback", Callable())
	_relogio_acoes.call(
		"enfileirar_acao_combate",
		String(acao_id),
		alvo,
		float(habilidade.get("alcance_maximo", 0.0)),
		callback.bind(alvo),
		int(habilidade.get("cooldown_ticks", 0))
	)


func _obter_habilidade_combate(ability_id: StringName) -> Dictionary:
	for habilidade: Dictionary in obter_habilidades_combate_disponiveis():
		if StringName(habilidade.get("id", "")) == ability_id:
			return habilidade
	return {}


func obter_alvo_manual_recente() -> Node2D:
	if (
		_tempo_prioridade_alvo_manual <= 0.0
		or not is_instance_valid(_alvo_prioridade_manual)
		or _alvo_prioridade_manual.is_queued_for_deletion()
		or not _alvo_prioridade_manual.is_inside_tree()
		or not _alvo_prioridade_manual.is_in_group("inimigos")
	):
		_alvo_prioridade_manual = null
		return null
	return _alvo_prioridade_manual


func _reportar_acao_combate_bloqueada(acao_id: StringName, mensagem: String) -> void:
	if is_instance_valid(_relogio_acoes) and _relogio_acoes.has_method("notificar_estado_combate"):
		_relogio_acoes.call("notificar_estado_combate", String(acao_id), "rejected", 0.0, mensagem)
	get_tree().call_group("interface", "registrar_log", mensagem, "combate")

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

	if event.is_action_pressed("usar_pocao"):
		_enfileirar_pocao_prioritaria()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if get_viewport().is_input_handled():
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
			if _clique_sobre_hud(event.position):
				get_viewport().set_input_as_handled()
				return
			if _tentar_clicar_item_loot_flutuante(event):
				get_viewport().set_input_as_handled()
				return
			_processar_clique_esquerdo(get_global_mouse_position())
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and event.pressed:
		if _clique_sobre_hud(event.position):
			get_viewport().set_input_as_handled()
			return
		var posicao_mundo: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * event.position
		_processar_clique_esquerdo(posicao_mundo)
		get_viewport().set_input_as_handled()


func _enfileirar_pocao_prioritaria() -> void:
	if vida_atual >= vida_maxima:
		print("🧪 Vida já está cheia!")
		return

	if not is_instance_valid(_relogio_acoes) or not _relogio_acoes.has_method("enfileirar_acao_item"):
		push_warning("Poção não enfileirada: RelogioAcoes não está conectado.")
		return
	_definir_descanso_ativo(false)
	_tempo_descanso = 0.0
	_relogio_acoes.call("enfileirar_acao_item", "health_potion", "consume")


# ============================================================
# 6. FÍSICA, MOVIMENTO E PROXIMIDADE DE 'DEAD CREATURE'
# ============================================================

func _physics_process(delta: float) -> void:
	_atualizar_modo_combate(delta)
	_timer_visao = maxf(0.0, _timer_visao - delta)
	_tempo_prioridade_alvo_manual = maxf(0.0, _tempo_prioridade_alvo_manual - delta)
	var pulsos_combate: int = _avancar_relogio_combate(delta)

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
			_processar_perseguicao(delta, pulsos_combate)
		ESTADO_LOOTEANDO:
			_processar_lootear(delta)
		ESTADO_IDLE:
			_processar_fila_idle(pulsos_combate)

	_atualizar_proximidade_cadaver()
	_sincronizar_weapon_com_corpo()


func _avancar_relogio_combate(delta: float) -> int:
	var intervalo: float = maxf(0.05, tick_do_relogio)
	_tempo_tick_combate += delta
	var pulsos: int = 0
	while _tempo_tick_combate >= intervalo:
		_tempo_tick_combate -= intervalo
		pulsos += 1
		tick_de_combate.emit()
	return pulsos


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
	if not is_instance_valid(_alvo_atual) or _alvo_atual.is_queued_for_deletion() or not _alvo_atual.is_inside_tree() or not _alvo_atual.is_in_group("lootavel"):
		_avancar_fila()
		return

	if not _alvo_atual.has_method("obter_itens_loot") or not _alvo_atual.has_method("lootear_item"):
		push_warning("Alvo lootável sem obter_itens_loot() ou lootear_item(); ação cancelada com segurança.")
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

		var cadaver_coletado: Node2D = _alvo_atual
		var itens_disponiveis: Array[String] = cadaver_coletado.call("obter_itens_loot")
		var coletados: Array[String] = []
		for nome_item: String in itens_disponiveis:
			if not is_instance_valid(cadaver_coletado) or cadaver_coletado.is_queued_for_deletion() or not cadaver_coletado.is_inside_tree():
				break
			var resultado_adicao: Dictionary = _tentar_adicionar_loot(nome_item)
			if not bool(resultado_adicao.get("ok", false)):
				continue
			var itens_restantes: Array[String] = cadaver_coletado.call("obter_itens_loot")
			var indice_item: int = itens_restantes.find(nome_item)
			if indice_item < 0:
				_reverter_adicao_loot(str(resultado_adicao.get("item_id", "")), "Loot mudou durante a coleta.")
				continue
			var coletado: String = cadaver_coletado.call("lootear_item", indice_item, self)
			if coletado.is_empty():
				_reverter_adicao_loot(str(resultado_adicao.get("item_id", "")), "O container rejeitou a coleta.")
				continue
			coletados.append(coletado)

		if not coletados.is_empty():
			_efeito_explosao_ouro(pos_corpo + Vector2(0, -10))
			_criar_texto_flutuante("Lootear +" + str(coletados.size()), Color(1.0, 0.85, 0.15))
			if is_instance_valid(cadaver_coletado):
				acao_lootear_concluida.emit(coletados, cadaver_coletado)
		_fechar_lista_loot_flutuante()
		_avancar_fila()
	else:
		_mover_ate_posicao(delta, pos_corpo)


func _tentar_adicionar_loot(nome_item: String) -> Dictionary:
	if not is_instance_valid(_inventario_jogador) or not _inventario_jogador.has_method("tentar_adicionar_drop"):
		push_warning("Loot não coletado: InventarioJogador não está conectado.")
		return {"ok": false, "item_id": ""}
	var resultado: Dictionary = _inventario_jogador.call("tentar_adicionar_drop", nome_item)
	if bool(resultado.get("ok", false)):
		if bool(resultado.get("overloaded", false)):
			get_tree().call_group("interface", "registrar_log", "Carga acima da CAP: movimentos mais lentos.", "sistema")
		return resultado

	var item_id: String = str(resultado.get("item_id", ""))
	var motivo: String = str(resultado.get("reason", ""))
	if not item_id.is_empty() and motivo.contains("Sem espaço"):
		_notificar_mochila_cheia(item_id)
	return resultado


func _reverter_adicao_loot(item_id: String, motivo: String) -> void:
	if not is_instance_valid(_inventario_jogador) or not _inventario_jogador.has_method("remover_item_sem_drop"):
		push_error(motivo + " InventarioJogador indisponível para reverter a tentativa.")
		return
	if not bool(_inventario_jogador.call("remover_item_sem_drop", item_id)):
		push_error(motivo + " Não foi possível remover do inventário o item ainda presente no container.")
		return
	push_warning(motivo + " Adição ao inventário revertida; o container pode precisar de inspeção.")


func _notificar_mochila_cheia(item_id: String) -> void:
	var item_data: Dictionary = CATALOGO_ITENS.obter_item(item_id)
	if item_data.is_empty():
		push_warning("Não foi possível notificar mochila cheia: item ausente do catálogo.")
		return
	item_data["icon"] = CATALOGO_ITENS.criar_icone(item_id, true)
	var encontrou_hud: bool = false
	for interface: Node in get_tree().get_nodes_in_group("interface"):
		if is_instance_valid(interface) and not interface.is_queued_for_deletion() and interface.is_inside_tree() and interface.has_method("notify_full_backpack_dropped"):
			interface.call("notify_full_backpack_dropped", item_data)
			encontrou_hud = true
	if not encontrou_hud:
		push_warning("Mochila sem espaço para " + str(item_data.get("name", item_id)) + "; nenhum HUD recebeu o alerta.")


func _efeito_explosao_ouro(pos_mundo: Vector2) -> void:
	_criar_particulas_pixel(pos_mundo, 24, Color(1.0, 0.84, 0.15), 1.35)
	_criar_particulas_pixel(pos_mundo, 14, Color(1.0, 0.96, 0.55), 0.95)


func _atualizar_proximidade_cadaver() -> void:
	if _estado == ESTADO_LOOTEANDO:
		_fechar_lista_loot_flutuante()
		return

	var cadaver_perto: Node2D = _buscar_cadaver_proximo()
	if not is_instance_valid(cadaver_perto) or cadaver_perto.is_queued_for_deletion() or not cadaver_perto.is_inside_tree():
		_fechar_lista_loot_flutuante()
		return

	if not cadaver_perto.has_method("obter_itens_loot"):
		push_warning("Cadáver lootável sem obter_itens_loot(); lista flutuante não será criada.")
		_fechar_lista_loot_flutuante()
		return
	var itens_atuais: Array[String] = cadaver_perto.obter_itens_loot()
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
		if corpo is Node2D and is_instance_valid(corpo) and not corpo.is_queued_for_deletion() and corpo.is_inside_tree():
			if corpo.has_method("tem_loot_disponivel") and corpo.tem_loot_disponivel():
				var d: float = global_position.distance_to(corpo.global_position)
				if d <= menor_dist:
					menor_dist = d
					mais_proximo = corpo

	if is_instance_valid(mais_proximo):
		return mais_proximo

	for inimigo: Node in get_tree().get_nodes_in_group("inimigos"):
		if inimigo is Node2D and is_instance_valid(inimigo) and not inimigo.is_queued_for_deletion() and inimigo.is_inside_tree():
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
	if not is_instance_valid(cadaver) or cadaver.is_queued_for_deletion() or not cadaver.is_inside_tree():
		return
	if itens.is_empty():
		return
	var pai_ui: Node = get_parent()
	if not is_instance_valid(pai_ui) or pai_ui.is_queued_for_deletion() or not pai_ui.is_inside_tree():
		push_warning("Loot flutuante não criado: o nó pai do jogador não está ativo na árvore.")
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
		lbl_vazio.add_theme_font_size_override("font_size", 8)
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
			btn.add_theme_font_size_override("font_size", 8)
			btn.add_theme_color_override("font_color", Color(1.0, 0.9, 0.35))
			btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.88))
			btn.add_theme_color_override("font_outline_color", Color.BLACK)
			btn.add_theme_constant_override("outline_size", 3)

			btn.pressed.connect(_on_loot_button_pressed.bind(cadaver, nome_item))

			_container_loot_flutuante.add_child(btn)
			_botoes_loot_ativos.append({
				"botao": btn,
				"item": nome_item,
				"cadaver": cadaver
			})

	pai_ui.add_child(_container_loot_flutuante)
	_posicionar_lista_loot_flutuante(cadaver)


func _posicionar_lista_loot_flutuante(cadaver: Node2D) -> void:
	if not is_instance_valid(_container_loot_flutuante) or _container_loot_flutuante.is_queued_for_deletion() or not _container_loot_flutuante.is_inside_tree():
		return
	if not is_instance_valid(cadaver) or cadaver.is_queued_for_deletion() or not cadaver.is_inside_tree():
		return
	var qtd_itens: int = maxi(1, _container_loot_flutuante.get_child_count())
	var altura_lista: float = float(qtd_itens) * 20.0
	_container_loot_flutuante.global_position = (cadaver.global_position + Vector2(-46.0, -46.0 - altura_lista)).round()


func _on_loot_button_pressed(cadaver: Node2D, nome_item: String) -> void:
	if not is_instance_valid(cadaver) or cadaver.is_queued_for_deletion() or not cadaver.is_inside_tree():
		_fechar_lista_loot_flutuante()
		return
	Callable(self, "_lootear_item_especifico").call_deferred(cadaver, nome_item)


func _tentar_clicar_item_loot_flutuante(event: InputEventMouseButton) -> bool:
	if not is_instance_valid(_container_loot_flutuante) or _botoes_loot_ativos.is_empty():
		return false

	var mouse_mundo: Vector2 = get_global_mouse_position()
	var mouse_tela: Vector2 = event.global_position

	for entrada: Dictionary in _botoes_loot_ativos:
		var btn: Variant = entrada.get("botao", null)
		if is_instance_valid(btn) and btn is Button and not btn.is_queued_for_deletion() and btn.is_inside_tree() and btn.visible:
			var rect: Rect2 = btn.get_global_rect()
			var rect_expandido: Rect2 = rect.grow(3.0)
			if rect_expandido.has_point(mouse_tela) or rect_expandido.has_point(mouse_mundo):
				var cadaver_ref: Variant = entrada.get("cadaver", _cadaver_proximo_ativo)
				var item_nome: String = str(entrada.get("item", ""))
				if is_instance_valid(cadaver_ref) and cadaver_ref is Node2D and not cadaver_ref.is_queued_for_deletion() and cadaver_ref.is_inside_tree():
					Callable(self, "_lootear_item_especifico").call_deferred(cadaver_ref, item_nome)
				return true

	return false


func _lootear_item_especifico(cadaver: Node2D, nome_item: String) -> void:
	if not is_instance_valid(cadaver) or cadaver.is_queued_for_deletion() or not cadaver.is_inside_tree():
		_fechar_lista_loot_flutuante()
		return
	if global_position.distance_to(cadaver.global_position) > DISTANCIA_LOOT + 14.0:
		_atualizar_proximidade_cadaver()
		return
	if not cadaver.has_method("obter_itens_loot") or not cadaver.has_method("lootear_item"):
		push_warning("Drop ignorado: cadáver sem obter_itens_loot() ou lootear_item().")
		_fechar_lista_loot_flutuante()
		return

	var itens_atuais: Array[String] = cadaver.obter_itens_loot()
	var idx: int = itens_atuais.find(nome_item)
	if idx == -1:
		_atualizar_proximidade_cadaver()
		return

	var resultado_adicao: Dictionary = _tentar_adicionar_loot(nome_item)
	if not bool(resultado_adicao.get("ok", false)):
		return

	var pos_cadaver: Vector2 = cadaver.global_position
	var coletado: String = cadaver.lootear_item(idx, self)
	if coletado.is_empty():
		_reverter_adicao_loot(str(resultado_adicao.get("item_id", "")), "O container rejeitou a coleta.")
		return
	if coletado != "":
		_efeito_explosao_ouro(pos_cadaver + Vector2(0, -10))
		_criar_texto_flutuante(coletado, Color(1.0, 0.85, 0.15))
		if is_instance_valid(cadaver):
			acao_lootear_concluida.emit([coletado], cadaver)

	if not is_instance_valid(cadaver) or cadaver.is_queued_for_deletion() or not cadaver.is_inside_tree():
		_fechar_lista_loot_flutuante()
		return
	var restantes: Array[String] = cadaver.obter_itens_loot()
	if restantes.is_empty():
		_fechar_lista_loot_flutuante()
		return
	var assinatura_nova: String = str(cadaver.get_instance_id()) + ":" + "|".join(restantes)
	_abrir_lista_loot_flutuante(cadaver, restantes, assinatura_nova)


func _fechar_lista_loot_flutuante() -> void:
	_cadaver_proximo_ativo = null
	_assinatura_loot_ativa = ""
	_botoes_loot_ativos.clear()
	var container: VBoxContainer = _container_loot_flutuante
	_container_loot_flutuante = null
	if not is_instance_valid(container) or container.is_queued_for_deletion():
		return
	container.visible = false
	container.queue_free()

# ============================================================
# 8. PERSEGUIÇÃO INSISTENTE E COMBATE
# ============================================================

func _processar_perseguicao(delta: float, pulsos_combate: int) -> void:
	if not is_instance_valid(_alvo_atual) or _alvo_atual.is_queued_for_deletion() or not _alvo_atual.is_inside_tree() or not _alvo_atual.is_in_group("inimigos"):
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

		if pulsos_combate > 0:
			_tempo_acumulado = 0.0
			for _pulso: int in range(pulsos_combate):
				_executar_ataque_visual()
		return

	_em_postura_batalha = false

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

func _processar_fila_idle(pulsos_combate: int) -> void:
	velocity = Vector2.ZERO
	move_and_slide()
	_tratar_animacao_movimento(false)

	if _fila_acoes.is_empty():
		_tempo_acumulado = 0.0
		return
	if pulsos_combate <= 0:
		return

	_tempo_acumulado += maxf(0.05, tick_do_relogio) * float(pulsos_combate)
	var tipo_proxima_acao: String = str(_fila_acoes[0].get("tipo", ""))
	if _tempo_acumulado >= _obter_intervalo_tick(tipo_proxima_acao):
		_tempo_acumulado = 0.0
		_executar_proximo_comando()


func _obter_intervalo_tick(tipo_acao: String) -> float:
	var intervalo: float = maxf(0.05, tick_do_relogio)
	if tipo_acao != ACAO_MOVER or not is_instance_valid(_inventario_jogador) or not _inventario_jogador.has_method("obter_razao_carga"):
		return intervalo
	var razao_carga: float = float(_inventario_jogador.call("obter_razao_carga"))
	if razao_carga <= 1.0:
		return intervalo
	return intervalo * minf(1.75, 1.0 + (razao_carga - 1.0) * 0.5)


func _executar_proximo_comando() -> void:
	if _fila_acoes.is_empty():
		return
	var acao: Dictionary = _fila_acoes[0]

	match acao.get("tipo", ""):
		ACAO_ATACAR:
			var alvo_especifico: Variant = acao.get("alvo", null)
			if is_instance_valid(alvo_especifico) and not (alvo_especifico as Node).is_queued_for_deletion() and (alvo_especifico as Node).is_inside_tree() and (alvo_especifico as Node).is_in_group("inimigos"):
				_alvo_atual = alvo_especifico as Node2D
			else:
				_alvo_atual = _buscar_inimigo_mais_proximo(true)
				if is_instance_valid(_alvo_atual):
					acao["alvo"] = _alvo_atual
					_atualizar_marcadores_fila()

			if is_instance_valid(_alvo_atual):
				_estado = ESTADO_PERSEGUINDO
				_tempo_acumulado = 0.0
			else:
				_avancar_fila()
		ACAO_LOOTEAR:
			var corpo_alvo: Variant = acao.get("alvo", null)
			if is_instance_valid(corpo_alvo) and not (corpo_alvo as Node).is_queued_for_deletion() and (corpo_alvo as Node).is_inside_tree() and (corpo_alvo as Node).is_in_group("lootavel"):
				_alvo_atual = corpo_alvo as Node2D
				_estado = ESTADO_LOOTEANDO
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
	_ativar_modo_combate()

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
	if quantidade <= 0:
		return
	_ativar_modo_combate()
	_definir_descanso_ativo(false)
	_tempo_descanso = 0.0
	vida_atual = maxi(0, vida_atual - quantidade)
	_atualizar_barra_vida()
	_notificar_status_hud()
	dano_recebido.emit(quantidade, atacante)

	if _estado == ESTADO_IDLE and _fila_acoes.is_empty() and is_instance_valid(atacante):
		enfileirar_acao(ACAO_ATACAR, atacante, false)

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

func enfileirar_acao(tipo: String, alvo: Node2D = null, selecao_manual: bool = true) -> void:
	if tipo == ACAO_ATACAR or tipo == ACAO_LOOTEAR:
		if not is_instance_valid(alvo):
			return
		if tipo == ACAO_ATACAR and selecao_manual:
			_alvo_prioridade_manual = alvo
			_tempo_prioridade_alvo_manual = janela_prioridade_alvo_manual
		if not _fila_acoes.is_empty():
			var ultima: Dictionary = _fila_acoes.back()
			if ultima.get("tipo") == tipo and ultima.get("alvo") == alvo:
				return

		_definir_descanso_ativo(false)
		_tempo_descanso = 0.0
		var nova_acao: Dictionary = {"tipo": tipo, "alvo": alvo}
		_fila_acoes.append(nova_acao)
		_atualizar_marcadores_fila()

		if _estado == ESTADO_IDLE and _fila_acoes.size() == 1:
			_executar_proximo_comando()

	get_tree().call_group("interface", "atualizar_fila", _fila_acoes)


func _avancar_fila() -> void:
	if not _fila_acoes.is_empty():
		_remover_marcador(_fila_acoes[0])
		_fila_acoes.pop_front()

	for indice: int in range(_fila_acoes.size() - 1, -1, -1):
		var acao_pendente: Dictionary = _fila_acoes[indice]
		var tipo_pendente: String = str(acao_pendente.get("tipo", ""))
		if tipo_pendente in [ACAO_ATACAR, ACAO_LOOTEAR]:
			var alvo_pendente: Variant = acao_pendente.get("alvo", null)
			if not is_instance_valid(alvo_pendente):
				_remover_marcador(acao_pendente)
				_fila_acoes.remove_at(indice)
				continue
			var alvo_no: Node = alvo_pendente as Node
			if alvo_no.is_queued_for_deletion() or not alvo_no.is_inside_tree():
				_remover_marcador(acao_pendente)
				_fila_acoes.remove_at(indice)
	_atualizar_marcadores_fila()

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
		var proxima_acao: String = str(_fila_acoes[0].get("tipo", ""))
		if proxima_acao == ACAO_MOVER and _obter_intervalo_tick(proxima_acao) > maxf(0.05, tick_do_relogio):
			return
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
		if is_instance_valid(inimigo) and inimigo is Node2D and not inimigo.is_queued_for_deletion() and inimigo.is_inside_tree():
			if mouse_pos.distance_to(inimigo.global_position) < DISTANCIA_CLIQUE_ALVO:
				enfileirar_acao(ACAO_ATACAR, inimigo)
				return

	# 2. Prioridade: cadáver / loot
	var corpos: Array[Node] = get_tree().get_nodes_in_group("lootavel")
	for corpo: Node in corpos:
		if is_instance_valid(corpo) and corpo is Node2D and not corpo.is_queued_for_deletion() and corpo.is_inside_tree():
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

		_fila_acoes.append({
			"tipo": ACAO_MOVER,
			"pos": caminho_suave.back(),
			"caminho": caminho_suave,
			"marcador": marcador
		})
		call_deferred("_anexar_marcador_se_ativo", get_parent(), marcador)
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
	_label_nome.add_theme_font_size_override("font_size", 8)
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
	label.add_theme_font_size_override("font_size", 16)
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

func _atualizar_marcadores_fila() -> void:
	var numero_alvo: int = 0
	for acao: Dictionary in _fila_acoes:
		match str(acao.get("tipo", "")):
			ACAO_ATACAR:
				numero_alvo += 1
				_criar_marcador_alvo(acao, Color(1.0, 0.15, 0.15, 0.85), numero_alvo)
			ACAO_LOOTEAR:
				_criar_marcador_alvo(acao, Color(1.0, 0.85, 0.1, 0.7))


func _criar_marcador_alvo(acao: Dictionary, cor: Color, numero: int = 0) -> void:
	_remover_marcador(acao)
	var alvo_ref: Variant = acao.get("alvo", null)
	if not is_instance_valid(alvo_ref) or not (alvo_ref is Node2D) or alvo_ref.is_queued_for_deletion() or not alvo_ref.is_inside_tree():
		return
	var alvo: Node2D = alvo_ref as Node2D
	var pai_marcador: Node2D = alvo
	var posicao_marcador: Vector2 = Vector2.ZERO
	var sprite_alvo: Sprite2D = _obter_sprite_marcador(alvo)
	if is_instance_valid(sprite_alvo):
		pai_marcador = sprite_alvo
		posicao_marcador = sprite_alvo.get_rect().get_center()
	var marcador: Node2D = Node2D.new()
	marcador.position = posicao_marcador
	marcador.z_index = 10
	var fundo: Sprite2D = Sprite2D.new()
	var img: Image = Image.create(14, 14, false, Image.FORMAT_RGBA8)
	img.fill(cor)
	fundo.texture = ImageTexture.create_from_image(img)
	fundo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	marcador.add_child(fundo)
	if numero > 0:
		var rotulo: Label = Label.new()
		rotulo.text = str(numero)
		rotulo.position = Vector2(-7.0, -7.0)
		rotulo.size = Vector2(14.0, 14.0)
		rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rotulo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rotulo.add_theme_font_override("font", FONTE_PIXEL_NOKIA)
		rotulo.add_theme_font_size_override("font_size", 8)
		rotulo.add_theme_color_override("font_color", Color.WHITE)
		rotulo.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.1, 1.0))
		rotulo.add_theme_constant_override("outline_size", 2)
		marcador.add_child(rotulo)
	acao["marcador"] = marcador
	call_deferred("_anexar_marcador_se_ativo", pai_marcador, marcador)


func _obter_sprite_marcador(alvo: Node) -> Sprite2D:
	var sprite_direto: Sprite2D = alvo.get_node_or_null("Sprite2D") as Sprite2D
	if is_instance_valid(sprite_direto) and sprite_direto.visible and sprite_direto.texture != null:
		return sprite_direto
	for filho: Node in alvo.get_children():
		if filho is Sprite2D:
			var sprite: Sprite2D = filho as Sprite2D
			if sprite.visible and sprite.texture != null:
				return sprite
		var sprite_descendente: Sprite2D = _obter_sprite_marcador(filho)
		if is_instance_valid(sprite_descendente):
			return sprite_descendente
	return null


func _anexar_marcador_se_ativo(pai: Node, marcador: Node2D) -> void:
	if not is_instance_valid(marcador) or marcador.is_queued_for_deletion():
		return
	if not is_inside_tree() or is_queued_for_deletion() or not is_instance_valid(pai) or pai.is_queued_for_deletion() or not pai.is_inside_tree():
		marcador.queue_free()
		return
	pai.add_child(marcador)


func _remover_marcador(acao: Dictionary) -> void:
	if acao.has("marcador"):
		var marcador: Variant = acao["marcador"]
		if is_instance_valid(marcador) and not marcador.is_queued_for_deletion():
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


func resolver_posicao_soltura(destino: Vector2) -> Dictionary:
	if not is_inside_tree():
		return {"ok": false, "position": global_position}
	var destino_seguro: Vector2 = destino
	var nav_region: Node = _resolver_nav_region()
	if is_instance_valid(nav_region):
		var mapa_nav: RID = get_world_2d().navigation_map
		destino_seguro = NavigationServer2D.map_get_closest_point(mapa_nav, destino)

	if _tem_linha_de_visao(global_position, destino_seguro):
		var caminho: Array[Vector2] = _calcular_caminho_astar(global_position, destino_seguro)
		if not caminho.is_empty():
			return {"ok": true, "position": destino_seguro}

	for passo: int in range(40, 0, -1):
		var fator: float = float(passo) / 40.0
		var candidato: Vector2 = global_position.lerp(destino_seguro, fator)
		if not _tem_linha_de_visao(global_position, candidato):
			continue
		var caminho_candidato: Array[Vector2] = _calcular_caminho_astar(global_position, candidato)
		if not caminho_candidato.is_empty():
			return {"ok": true, "position": candidato}
	return {"ok": false, "position": global_position}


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


func _alvo_ataque_ja_enfileirado(alvo: Node2D) -> bool:
	if is_instance_valid(_alvo_atual) and _alvo_atual == alvo:
		return true
	for acao: Dictionary in _fila_acoes:
		if acao.get("tipo", "") == ACAO_ATACAR and acao.get("alvo", null) == alvo:
			return true
	return false


func _buscar_inimigo_mais_proximo(excluir_enfileirados: bool = false) -> Node2D:
	var inimigos: Array[Node] = get_tree().get_nodes_in_group("inimigos")
	var inimigo_mais_proximo: Node2D = null
	var menor_distancia: float = INF
	var menor_prioridade: int = 2147483647
	for inimigo: Node in inimigos:
		if (
			inimigo is Node2D
			and is_instance_valid(inimigo)
			and not inimigo.is_queued_for_deletion()
			and inimigo.is_inside_tree()
			and (not excluir_enfileirados or not _alvo_ataque_ja_enfileirado(inimigo as Node2D))
		):
			var prioridade: int = int(inimigo.get("prioridade_combate")) if "prioridade_combate" in inimigo else 100
			var distancia: float = global_position.distance_to(inimigo.global_position)
			if prioridade < menor_prioridade or (prioridade == menor_prioridade and distancia < menor_distancia):
				menor_prioridade = prioridade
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
