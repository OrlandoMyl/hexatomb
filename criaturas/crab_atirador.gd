extends CharacterBody2D

const FONTE_PIXEL_NOKIA: Font = preload("res://Fonts/nokiafc22.ttf")

signal loot_item_coletado(item_nome: String, cadaver: Node2D)
signal loot_tudo_coletado(itens_coletados: Array[String], cadaver: Node2D)
signal loot_esgotado(cadaver: Node2D)

# ============================================================
# 1. CONFIGURAÇÕES EXPORTADAS (AJUSTÁVEIS NO INSPETOR)
# ============================================================

@export_category("Identidade e Aparência")
@export var nome_criatura: String = "Azure Crab"
@export_range(0, 100, 1) var prioridade_combate: int = 0
@export var vida_maxima: int = 450
@export var xp_recompensa: int = 35
@export var fonte_pixel: Font
@export var cor_visual: Color = Color(0.35, 0.72, 1.0, 1.0)
@export var escala_visual: Vector2 = Vector2(1.25, 1.25)

@export_category("Respawn e Cadáver (Loot)")
@export var pode_respawnar: bool = true
@export var tempo_cadaver: float = 25.0
@export var tempo_antes_respawn_apos_cadaver: float = 10.0
@export var renascer_na_origem: bool = true
@export var tabela_loot_possivel: Array[String] = [
	"Carapaça de Cobalto",
	"Pinça Azulada",
	"Cristal de Maré",
	"Moedas Antigas"
]

@export_category("Movimento e IA (Kiting)")
@export var velocidade_base: float = 132.0
@export var tamanho_sqm: float = 32.0
@export var distancia_minima_sqm: float = 1.5
@export var distancia_maxima_sqm: float = 4.0
@export var tempo_desistir_perseguicao: float = 7.0
@export_range(0.1, 1.0) var multiplicador_vel_idle: float = 0.65

@export_category("Combate à Distância e Condições (Placeholder)")
@export var dano_minimo: int = 20
@export var dano_maximo: int = 35
@export var velocidade_projetil: float = 290.0
@export var intervalo_ataque_base: float = 1.4
@export var tempo_phasing_super_tiro: float = 0.85
@export_range(0.05, 0.9) var limiar_hp_critico: float = 0.25
@export var duracao_sono_min: float = 5.0
@export var duracao_sono_max: float = 6.0

# ============================================================
# 2. ESTADOS E VARIÁVEIS INTERNAS
# ============================================================

enum Estado { IDLE, COMBATE_DISTANCIA, FUGINDO, CADAVER, MORTO }
enum FaseCritica { NENHUMA, FUGA_DESESPERADA, FURIA_VELOCIDADE, FURIA_FORCA }

var _estado_atual: Estado = Estado.IDLE
var _fase_critica: FaseCritica = FaseCritica.NENHUMA

var vida_atual: int
var _alvo: Node2D = null
var _posicao_spawn: Vector2 = Vector2.ZERO
var _tempo_desistir_original: float = 7.0

# Loot, Cadáver e Timers Rastreados
var _itens_loot_disponiveis: Array[String] = []
var _icone_lootbag: Sprite2D = null
var _tween_lootbag: Tween = null
var _token_ciclo_morte: int = 0
var _processando_morte: bool = false
var _timer_cadaver: SceneTreeTimer = null
var _cb_timer_cadaver: Callable = Callable()
var _timer_respawn: SceneTreeTimer = null
var _cb_timer_respawn: Callable = Callable()

# Controle de Idle (Patrulha)
var _timer_idle: float = 0.0
var _andando_no_idle: bool = false
var _destino_idle: Vector2 = Vector2.ZERO

# Controle de Combate e Phasing
var _tempo_sem_alcance: float = 0.0
var _timer_ataque: float = 0.0
var _carregando_super_tiro: bool = false
var _marcador_sqm_atual: Node2D = null
var _olhando_costas: bool = false
var _posicao_sprite_base: Vector2 = Vector2.ZERO
var _flip_h_sprite_base: bool = false
var _tween_tremer_sprite: Tween = null
var _tween_escala_dano: Tween = null

# Multiplicadores de Fúria / Desespero
var _mult_velocidade: float = 1.0
var _mult_vel_ataque: float = 1.0
var _mult_dano_causado: float = 1.0
var _mult_dano_recebido: float = 1.0

# Referências de Nós
@onready var _sprite: Sprite2D = get_node_or_null("Sprite2D")
@onready var _animador: AnimationPlayer = get_node_or_null("AnimationPlayer")
@onready var _colisor: CollisionShape2D = get_node_or_null("CollisionShape2D")

# Barra de Vida Procedural
var _barra_vida: ProgressBar
var _estilo_preenchimento: StyleBoxFlat
var _label_nome: Label

# ============================================================
# 3. INICIALIZAÇÃO E LIMPEZA
# ============================================================

func _ready() -> void:
	_posicao_spawn = global_position
	_tempo_desistir_original = tempo_desistir_perseguicao
	vida_atual = vida_maxima
	add_to_group("inimigos")

	if _sprite:
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.modulate = cor_visual
		_sprite.scale = escala_visual
		_posicao_sprite_base = _sprite.position
		_flip_h_sprite_base = _sprite.flip_h
	if fonte_pixel == null:
		fonte_pixel = FONTE_PIXEL_NOKIA

	_criar_interface_vida()
	_iniciar_ciclo_idle()

func _exit_tree() -> void:
	_desconectar_timers_ciclo()
	if is_instance_valid(_tween_lootbag) and _tween_lootbag.is_valid():
		_tween_lootbag.kill()
	_tween_lootbag = null
	_icone_lootbag = null

# ============================================================
# 4. LOOP DE FÍSICA E MÁQUINA DE ESTADOS
# ============================================================

func _physics_process(delta: float) -> void:
	if _estado_atual == Estado.MORTO or _estado_atual == Estado.CADAVER:
		return

	if _carregando_super_tiro:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	match _estado_atual:
		Estado.IDLE:
			_processar_idle(delta)
		Estado.COMBATE_DISTANCIA:
			_processar_combate_distancia(delta)
		Estado.FUGINDO:
			_processar_fuga(delta)

	_atualizar_direcao_visual(velocity)

func _iniciar_ciclo_idle() -> void:
	_estado_atual = Estado.IDLE
	_andando_no_idle = false
	_timer_idle = randf_range(3.0, 4.0)
	velocity = Vector2.ZERO
	_tocar_animacao("parado")

func _processar_idle(delta: float) -> void:
	var jogador: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if is_instance_valid(jogador):
		var dist_min_px: float = distancia_minima_sqm * tamanho_sqm
		if global_position.distance_to(jogador.global_position) <= dist_min_px:
			_alvo = jogador
			_estado_atual = Estado.COMBATE_DISTANCIA
			_tempo_sem_alcance = 0.0
			_timer_ataque = 0.15
			return

	_timer_idle -= delta

	if _andando_no_idle:
		var dist: float = global_position.distance_to(_destino_idle)
		if dist < 4.0 or _timer_idle <= 0.0:
			_andando_no_idle = false
			_timer_idle = randf_range(3.0, 4.0)
			velocity = Vector2.ZERO
			move_and_slide()
			_tocar_animacao("parado")
		else:
			var dir: Vector2 = global_position.direction_to(_destino_idle)
			velocity = dir * (velocidade_base * multiplicador_vel_idle)
			move_and_slide()
			_tocar_animacao("andando")
	else:
		velocity = Vector2.ZERO
		if _timer_idle <= 0.0:
			_andando_no_idle = true
			_timer_idle = randf_range(3.0, 4.0)
			var angulo: float = randf() * TAU
			var qtd_sqms: float = randf_range(1.0, 3.0)
			_destino_idle = global_position + Vector2.from_angle(angulo) * (qtd_sqms * tamanho_sqm)

func _processar_combate_distancia(delta: float) -> void:
	if not is_instance_valid(_alvo):
		_alvo = null
		_iniciar_ciclo_idle()
		return

	var dist: float = global_position.distance_to(_alvo.global_position)
	var dist_min_px: float = distancia_minima_sqm * tamanho_sqm
	var dist_max_px: float = distancia_maxima_sqm * tamanho_sqm

	if dist < dist_min_px:
		var dir_recuo: Vector2 = _alvo.global_position.direction_to(global_position)
		_atualizar_direcao_visual(dir_recuo)
		velocity = dir_recuo * (velocidade_base * _mult_velocidade)
		move_and_slide()
		_tocar_animacao("andando")
		_tempo_sem_alcance = 0.0
	elif dist > dist_max_px:
		_tempo_sem_alcance += delta
		if _tempo_sem_alcance >= tempo_desistir_perseguicao:
			print("🦀 ", nome_criatura, " desistiu da perseguição.")
			_alvo = null
			_iniciar_ciclo_idle()
			return

		var dir_aprox: Vector2 = global_position.direction_to(_alvo.global_position)
		_atualizar_direcao_visual(dir_aprox)
		velocity = dir_aprox * (velocidade_base * _mult_velocidade)
		move_and_slide()
		_tocar_animacao("andando")
	else:
		_tempo_sem_alcance = 0.0
		velocity = Vector2.ZERO
		move_and_slide()
		_atualizar_direcao_visual(_alvo.global_position - global_position)
		_tocar_animacao("parado")

	if dist <= dist_max_px and not _carregando_super_tiro:
		if velocity == Vector2.ZERO:
			_atualizar_direcao_visual(_alvo.global_position - global_position)

		_timer_ataque -= delta * _mult_vel_ataque
		if _timer_ataque <= 0.0:
			_timer_ataque = intervalo_ataque_base
			_escolher_e_executar_ataque()

func _processar_fuga(_delta: float) -> void:
	if not is_instance_valid(_alvo):
		_iniciar_ciclo_idle()
		return

	var dir_fuga: Vector2 = _alvo.global_position.direction_to(global_position)
	_atualizar_direcao_visual(dir_fuga)
	velocity = dir_fuga * (velocidade_base * _mult_velocidade)
	move_and_slide()
	_tocar_animacao("andando")

# ============================================================
# 5. OS 3 TIPOS DE ATAQUE À DISTÂNCIA E CONDIÇÃO SONO
# ============================================================

func _aplicar_sono_hud(entidade_atingida: Node2D) -> void:
	if not is_instance_valid(entidade_atingida) or not entidade_atingida.is_in_group("player"):
		return
	var duracao: float = randf_range(
		minf(duracao_sono_min, duracao_sono_max),
		maxf(duracao_sono_min, duracao_sono_max)
	)
	var hud: Node = get_tree().get_first_node_in_group("interface")
	if is_instance_valid(hud) and hud.has_method("aplicar_condicao"):
		hud.aplicar_condicao("sleep", duracao)

func _escolher_e_executar_ataque() -> void:
	if not is_instance_valid(_alvo) or _estado_atual != Estado.COMBATE_DISTANCIA:
		return

	_atualizar_direcao_visual(_alvo.global_position - global_position)

	var rolagem: float = randf()
	if rolagem < 0.55:
		_executar_ataque_regular()
	elif rolagem < 0.80:
		_executar_rajada_seis_tiros()
	else:
		_executar_super_tiro_phasing()

func _executar_ataque_regular() -> void:
	_tocar_animacao("atacando")
	var dano_sorteado: int = randi_range(dano_minimo, dano_maximo)
	var dano_final: int = int(round(float(dano_sorteado) * _mult_dano_causado))
	_disparar_projetil_alvo(_alvo, dano_final, 6, Color(0.25, 0.85, 1.0))

func _executar_rajada_seis_tiros() -> void:
	_tocar_animacao("atacando")
	var alvo_rajada: Node2D = _alvo

	for i: int in range(6):
		if not is_instance_valid(alvo_rajada) or _estado_atual != Estado.COMBATE_DISTANCIA:
			return

		_atualizar_direcao_visual(alvo_rajada.global_position - global_position)

		var dano_base_tiro: int = randi_range(dano_minimo, dano_maximo)
		var dano_fracionado: int = maxi(1, int(round((float(dano_base_tiro) / 5.0) * _mult_dano_causado)))

		var dispersao: Vector2 = Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0))
		_disparar_projetil_alvo(alvo_rajada, dano_fracionado, 4, Color(0.45, 0.92, 1.0), dispersao, velocidade_projetil * 1.25)

		await get_tree().create_timer(0.09).timeout

func _executar_super_tiro_phasing() -> void:
	if not is_instance_valid(_alvo):
		return

	_carregando_super_tiro = true
	_tocar_animacao("parado")

	var pos_sqm_alvo: Vector2 = _obter_centro_sqm(_alvo.global_position)
	_marcador_sqm_atual = _criar_marcador_sqm(pos_sqm_alvo)

	if _sprite:
		_sprite.modulate = Color(0.7, 1.0, 1.0)
	_efeito_tremer_sprite(tempo_phasing_super_tiro)
	_criar_particulas_pixel(global_position + Vector2(0, -10), 16, Color(0.3, 0.95, 1.0))

	await get_tree().create_timer(tempo_phasing_super_tiro).timeout

	if is_instance_valid(_marcador_sqm_atual):
		_marcador_sqm_atual.queue_free()
		_marcador_sqm_atual = null

	if _estado_atual != Estado.COMBATE_DISTANCIA:
		_carregando_super_tiro = false
		return

	if _sprite:
		_sprite.modulate = _obter_cor_estado()
		_atualizar_direcao_visual(pos_sqm_alvo - global_position)

	_tocar_animacao("atacando")

	var dano_base_super: int = randi_range(dano_minimo, dano_maximo)
	var dano_super: int = int(round(float(dano_base_super) * 1.75 * _mult_dano_causado))

	_disparar_super_projetil_ponto(pos_sqm_alvo, dano_super)
	_carregando_super_tiro = false
	_timer_ataque = intervalo_ataque_base

# ============================================================
# 6. PROJÉTEIS PROCEDURAIS E MARCADOR DE SQM
# ============================================================

func _disparar_projetil_alvo(alvo_destino: Node2D, dano: int, tamanho_px: int, cor: Color, offset_destino: Vector2 = Vector2.ZERO, vel_custom: float = -1.0) -> void:
	if not is_instance_valid(alvo_destino):
		return

	var projetil: Sprite2D = _criar_sprite_projetil(tamanho_px, cor)
	projetil.global_position = global_position + Vector2(0, -8)
	get_parent().add_child(projetil)

	var vel: float = vel_custom if vel_custom > 0.0 else velocidade_projetil
	var pos_final: Vector2 = alvo_destino.global_position + Vector2(0, -8) + offset_destino
	var distancia: float = projetil.global_position.distance_to(pos_final)
	var duracao: float = maxf(0.06, distancia / vel)

	var tween: Tween = projetil.create_tween()
	tween.tween_property(projetil, "global_position", pos_final, duracao)
	tween.tween_callback(func() -> void:
		if is_instance_valid(alvo_destino) and alvo_destino.has_method("receber_dano"):
			alvo_destino.receber_dano(dano, self)
			_aplicar_sono_hud(alvo_destino)
			_criar_particulas_pixel(pos_final, 8, cor)
		if is_instance_valid(projetil):
			projetil.queue_free()
	)

func _disparar_super_projetil_ponto(pos_sqm: Vector2, dano: int) -> void:
	var projetil: Sprite2D = _criar_sprite_projetil(12, Color(0.85, 0.98, 1.0))
	projetil.global_position = global_position + Vector2(0, -8)
	get_parent().add_child(projetil)

	var vel_super: float = velocidade_projetil * 1.65
	var distancia: float = projetil.global_position.distance_to(pos_sqm)
	var duracao: float = maxf(0.06, distancia / vel_super)

	var tween: Tween = projetil.create_tween()
	tween.tween_property(projetil, "global_position", pos_sqm, duracao)
	tween.tween_callback(func() -> void:
		_criar_particulas_pixel(pos_sqm, 28, Color(0.35, 0.95, 1.0))
		var jogador: Node2D = get_tree().get_first_node_in_group("player") as Node2D
		if is_instance_valid(jogador) and jogador.global_position.distance_to(pos_sqm) <= 22.0:
			if jogador.has_method("receber_dano"):
				jogador.receber_dano(dano, self)
			_aplicar_sono_hud(jogador)
		if is_instance_valid(projetil):
			projetil.queue_free()
	)

func _criar_sprite_projetil(tam: int, cor: Color) -> Sprite2D:
	var projetil: Sprite2D = Sprite2D.new()
	projetil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	projetil.z_index = 50

	var img: Image = Image.create(tam, tam, false, Image.FORMAT_RGBA8)
	img.fill(cor)
	for x: int in range(tam):
		img.set_pixel(x, 0, Color(0.05, 0.15, 0.35))
		img.set_pixel(x, tam - 1, Color(0.05, 0.15, 0.35))
	for y: int in range(tam):
		img.set_pixel(0, y, Color(0.05, 0.15, 0.35))
		img.set_pixel(tam - 1, y, Color(0.05, 0.15, 0.35))

	projetil.texture = ImageTexture.create_from_image(img)
	return projetil

func _obter_centro_sqm(pos_mundo: Vector2) -> Vector2:
	var tile_x: float = floor(pos_mundo.x / tamanho_sqm) * tamanho_sqm + (tamanho_sqm * 0.5)
	var tile_y: float = floor(pos_mundo.y / tamanho_sqm) * tamanho_sqm + (tamanho_sqm * 0.5)
	return Vector2(tile_x, tile_y)

func _criar_marcador_sqm(pos_centro: Vector2) -> Sprite2D:
	var tam: int = int(tamanho_sqm)
	var img: Image = Image.create(tam, tam, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.2, 0.85, 1.0, 0.25))

	for x: int in range(tam):
		for b: int in range(2):
			img.set_pixel(x, b, Color(0.6, 0.98, 1.0, 0.9))
			img.set_pixel(x, tam - 1 - b, Color(0.6, 0.98, 1.0, 0.9))
	for y: int in range(tam):
		for b: int in range(2):
			img.set_pixel(b, y, Color(0.6, 0.98, 1.0, 0.9))
			img.set_pixel(tam - 1 - b, y, Color(0.6, 0.98, 1.0, 0.9))

	var marcador: Sprite2D = Sprite2D.new()
	marcador.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	marcador.texture = ImageTexture.create_from_image(img)
	marcador.global_position = pos_centro
	marcador.z_index = 5
	get_parent().add_child(marcador)

	var tween: Tween = marcador.create_tween().set_loops()
	tween.tween_property(marcador, "modulate:a", 0.4, 0.15)
	tween.tween_property(marcador, "modulate:a", 1.0, 0.15)

	return marcador

func _efeito_tremer_sprite(duracao_total: float = 0.2) -> void:
	if not _sprite:
		return
	if is_instance_valid(_tween_tremer_sprite) and _tween_tremer_sprite.is_running():
		_tween_tremer_sprite.kill()
	var pos_original: Vector2 = _sprite.position
	var passos: int = maxi(4, int(duracao_total / 0.03))
	_tween_tremer_sprite = create_tween()
	for i: int in range(passos):
		var offset: Vector2 = Vector2(randf_range(-3.0, 3.0), randf_range(-2.0, 2.0))
		_tween_tremer_sprite.tween_property(_sprite, "position", pos_original + offset, 0.03)
	_tween_tremer_sprite.tween_property(_sprite, "position", pos_original, 0.03)

# ============================================================
# 7. RECEBIMENTO DE DANO E GATILHO DE HP CRÍTICO
# ============================================================

func receber_dano(quantidade: int, atacante: Node2D = null) -> void:
	if _estado_atual == Estado.MORTO or _estado_atual == Estado.CADAVER or _processando_morte:
		return

	var dano_sofrido: int = int(round(float(quantidade) * _mult_dano_recebido))
	vida_atual = maxi(0, vida_atual - dano_sofrido)
	_atualizar_barra_vida()

	if is_instance_valid(atacante):
		_alvo = atacante
	elif not is_instance_valid(_alvo):
		_alvo = get_tree().get_first_node_in_group("player")

	if _fase_critica != FaseCritica.FUGA_DESESPERADA and is_instance_valid(_alvo):
		if _estado_atual == Estado.IDLE:
			_estado_atual = Estado.COMBATE_DISTANCIA
			_tempo_sem_alcance = 0.0
			_timer_ataque = 0.2

	if _fase_critica == FaseCritica.NENHUMA and vida_atual > 0 and float(vida_atual) <= (float(vida_maxima) * limiar_hp_critico):
		_ativar_comportamento_critico()

	if _sprite and vida_atual > 0:
		var cor_atual: Color = _sprite.modulate
		if is_instance_valid(_tween_escala_dano) and _tween_escala_dano.is_running():
			_tween_escala_dano.kill()
		_tween_escala_dano = create_tween()
		_tween_escala_dano.tween_property(_sprite, "scale", escala_visual * Vector2(1.25, 0.75), 0.1)
		_tween_escala_dano.tween_property(_sprite, "scale", escala_visual, 0.1)

		_sprite.modulate = Color(1.0, 0.25, 0.25)
		await get_tree().create_timer(0.1).timeout
		if is_instance_valid(_sprite) and _estado_atual != Estado.MORTO and _estado_atual != Estado.CADAVER:
			_sprite.modulate = cor_atual

	_criar_dano_flutuante(dano_sofrido)
	_criar_particulas_pixel(global_position + Vector2(0, -10), 10, Color(0.5, 0.85, 1.0))

	if vida_atual <= 0 and _estado_atual != Estado.MORTO and _estado_atual != Estado.CADAVER and not _processando_morte:
		_morrer()

func _obter_cor_estado() -> Color:
	match _fase_critica:
		FaseCritica.FURIA_VELOCIDADE:
			return Color(0.5, 0.4, 1.0)
		FaseCritica.FURIA_FORCA:
			return Color(0.75, 0.3, 0.9)
		_:
			return cor_visual

func _ativar_comportamento_critico() -> void:
	var sorteio: int = randi() % 3
	match sorteio:
		0:
			_fase_critica = FaseCritica.FUGA_DESESPERADA
			_estado_atual = Estado.FUGINDO
			_mult_velocidade = 1.25
			print("🦀 ", nome_criatura, " entrou em pânico e está fugindo!")
		1:
			_fase_critica = FaseCritica.FURIA_VELOCIDADE
			_estado_atual = Estado.COMBATE_DISTANCIA
			_mult_vel_ataque = 1.45
			tempo_desistir_perseguicao = 9999.0
			if _sprite:
				_sprite.modulate = _obter_cor_estado()
			print("🔥 ", nome_criatura, " entrou em fúria de disparos!")
		2:
			_fase_critica = FaseCritica.FURIA_FORCA
			_estado_atual = Estado.COMBATE_DISTANCIA
			_mult_dano_causado = 1.40
			_mult_dano_recebido = 1.30
			tempo_desistir_perseguicao = 9999.0
			if _sprite:
				_sprite.modulate = _obter_cor_estado()
			print("💢 ", nome_criatura, " entrou em sobrecarga arcana!")

# ============================================================
# 8. EFEITOS PIXEL PERFECT (DANO FLUTUANTE E PARTÍCULAS)
# ============================================================

func _criar_dano_flutuante(dano: int) -> void:
	if not is_inside_tree() or not get_parent():
		return
	var label: Label = Label.new()
	label.text = "-" + str(dano)
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	if fonte_pixel:
		label.add_theme_font_override("font", fonte_pixel)

	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color(1.0, 0.25, 0.25))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)

	label.z_index = 100
	label.global_position = (global_position + Vector2(-12, -36)).round()

	get_parent().add_child(label)

	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 32.0, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 1.2).set_delay(0.3)
	tween.chain().tween_callback(label.queue_free)

func _criar_particulas_pixel(pos_mundo: Vector2, quantidade: int, cor: Color) -> void:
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
		particulas.lifetime = 0.45
		particulas.direction = Vector2(0, -1)
		particulas.spread = 180.0
		particulas.gravity = Vector2(0, 320)
		particulas.initial_velocity_min = 45.0
		particulas.initial_velocity_max = 110.0
		particulas.color = cor

		var img: Image = Image.create(tam, tam, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		particulas.texture = ImageTexture.create_from_image(img)

		get_parent().add_child(particulas)

		get_tree().create_timer(0.8).timeout.connect(func() -> void:
			if is_instance_valid(particulas):
				particulas.queue_free()
		)

# ============================================================
# 9. BARRA DE VIDA DINÂMICA (AJUSTADA À ESCALA)
# ============================================================

func _criar_interface_vida() -> void:
	var altura_cabeca: float = -24.0 * escala_visual.y
	if _sprite and _sprite.texture:
		var altura_frame: float = (float(_sprite.texture.get_height()) / float(maxi(1, _sprite.vframes))) * escala_visual.y
		if _sprite.centered:
			altura_cabeca = -(altura_frame * 0.5) + (_sprite.offset.y * escala_visual.y)
		else:
			altura_cabeca = _sprite.offset.y * escala_visual.y

	var largura_barra: float = 56.0
	var altura_barra: float = 6.0
	var pos_y_barra: float = round(altura_cabeca - altura_barra - 4.0)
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
	_label_nome.text = nome_criatura
	_label_nome.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_label_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if fonte_pixel:
		_label_nome.add_theme_font_override("font", fonte_pixel)
	_label_nome.add_theme_font_size_override("font_size", 8)
	_label_nome.add_theme_color_override("font_color", Color(0.65, 0.9, 1.0))
	_label_nome.add_theme_color_override("font_outline_color", Color.BLACK)
	_label_nome.add_theme_constant_override("outline_size", 3)
	_label_nome.size = Vector2(120, 14)
	_label_nome.position = Vector2(-60.0, pos_y_barra - 13.0)
	_label_nome.z_index = 20
	add_child(_label_nome)

func _atualizar_barra_vida() -> void:
	if not is_instance_valid(_barra_vida):
		return
	_barra_vida.max_value = vida_maxima
	_barra_vida.value = vida_atual

	var pct: float = clampf(float(vida_atual) / float(vida_maxima), 0.0, 1.0)
	var verde_neon: Color = Color(0.1, 1.0, 0.2)
	var vermelho_sangue_escuro: Color = Color(0.45, 0.0, 0.04)

	_estilo_preenchimento.bg_color = vermelho_sangue_escuro.lerp(verde_neon, pct)

# ============================================================
# 10. ANIMAÇÕES, CADÁVER (DEAD CREATURE), LOOT E RESPAWN
# ============================================================

func _tocar_animacao(nome: String) -> void:
	if _estado_atual == Estado.MORTO or _estado_atual == Estado.CADAVER or not is_instance_valid(_animador):
		return
	var animacao: String = nome + "_costas" if _olhando_costas else nome
	if not _animador.has_animation(animacao):
		animacao = nome
	if not _animador.has_animation(animacao):
		return
	var ataque_atual: bool = _animador.current_animation in ["atacando", "atacando_costas"]
	var novo_ataque: bool = animacao in ["atacando", "atacando_costas"]
	if ataque_atual and _animador.is_playing() and not novo_ataque:
		return
	if _animador.current_animation != animacao or not _animador.is_playing():
		_animador.play(animacao)


func _atualizar_direcao_visual(direcao: Vector2) -> void:
	if not is_instance_valid(_sprite):
		return
	if absf(direcao.x) > 0.1:
		_sprite.flip_h = direcao.x < 0.0
	if absf(direcao.y) > 0.1:
		_olhando_costas = direcao.y < 0.0


func _conceder_xp_ao_jogador() -> void:
	if xp_recompensa <= 0:
		return
	var alvo_xp: Node = _alvo
	if not is_instance_valid(alvo_xp) or not alvo_xp.is_in_group("player"):
		alvo_xp = get_tree().get_first_node_in_group("player")
	if is_instance_valid(alvo_xp) and alvo_xp.has_method("notificar_abate_inimigo"):
		alvo_xp.notificar_abate_inimigo(xp_recompensa)


func _congelar_em_frame_morto() -> void:
	if is_instance_valid(_animador):
		_animador.stop(true)
	if is_instance_valid(_sprite):
		if is_instance_valid(_tween_tremer_sprite) and _tween_tremer_sprite.is_running():
			_tween_tremer_sprite.kill()
		if is_instance_valid(_tween_escala_dano) and _tween_escala_dano.is_running():
			_tween_escala_dano.kill()
		_sprite.modulate = cor_visual
		_sprite.scale = escala_visual
		_sprite.position = _posicao_sprite_base

func _desconectar_timers_ciclo() -> void:
	if is_instance_valid(_timer_cadaver) and _cb_timer_cadaver.is_valid():
		if _timer_cadaver.timeout.is_connected(_cb_timer_cadaver):
			_timer_cadaver.timeout.disconnect(_cb_timer_cadaver)
	_timer_cadaver = null
	_cb_timer_cadaver = Callable()

	if is_instance_valid(_timer_respawn) and _cb_timer_respawn.is_valid():
		if _timer_respawn.timeout.is_connected(_cb_timer_respawn):
			_timer_respawn.timeout.disconnect(_cb_timer_respawn)
	_timer_respawn = null
	_cb_timer_respawn = Callable()

func _sortear_loot() -> Array[String]:
	var resultado: Array[String] = []
	var copia: Array[String] = []
	for item: String in tabela_loot_possivel:
		var item_validado: String = item.strip_edges()
		if item_validado.is_empty():
			push_warning("Loot ignorado em " + nome_criatura + ": tabela_loot_possivel contém um item vazio.")
			continue
		copia.append(item_validado)
	if copia.is_empty():
		return resultado
	copia.shuffle()
	var qtd: int = mini(copia.size(), randi_range(1, 3))
	for i: int in range(qtd):
		resultado.append(copia[i])
	return resultado

func _criar_icone_lootbag() -> void:
	_destruir_icone_lootbag()
	if _itens_loot_disponiveis.is_empty() or not is_inside_tree() or is_queued_for_deletion():
		return

	var img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	for y: int in range(2, 11):
		for x: int in range(5, 11):
			img.set_pixel(x, y, Color(0.9, 0.12, 0.12))
	for y: int in range(11, 15):
		for x: int in range(5, 11):
			img.set_pixel(x, y, Color(0.9, 0.12, 0.12))
	for y: int in range(3, 9):
		for x: int in range(7, 9):
			img.set_pixel(x, y, Color.WHITE)
	for y: int in range(12, 14):
		for x: int in range(7, 9):
			img.set_pixel(x, y, Color.WHITE)

	_icone_lootbag = Sprite2D.new()
	_icone_lootbag.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icone_lootbag.texture = ImageTexture.create_from_image(img)
	_icone_lootbag.position = Vector2(0, -28)
	_icone_lootbag.z_index = 35
	add_child(_icone_lootbag)

	_tween_lootbag = create_tween().set_loops()
	_tween_lootbag.tween_property(_icone_lootbag, "position:y", -33.0, 0.55).set_trans(Tween.TRANS_SINE)
	_tween_lootbag.tween_property(_icone_lootbag, "position:y", -28.0, 0.55).set_trans(Tween.TRANS_SINE)

func _destruir_icone_lootbag() -> void:
	if is_instance_valid(_tween_lootbag) and _tween_lootbag.is_valid():
		_tween_lootbag.kill()
	_tween_lootbag = null

	var icone: Sprite2D = _icone_lootbag
	_icone_lootbag = null
	if not is_instance_valid(icone) or icone.is_queued_for_deletion():
		return
	icone.visible = false
	icone.queue_free()

func obter_itens_loot() -> Array[String]:
	if _estado_atual != Estado.CADAVER:
		return []
	return _itens_loot_disponiveis.duplicate()

func tem_loot_disponivel() -> bool:
	return _estado_atual == Estado.CADAVER and not _itens_loot_disponiveis.is_empty()

func eh_cadaver_ativo() -> bool:
	return _estado_atual == Estado.CADAVER

func lootear_item(indice: int, jogador: Node2D = null) -> String:
	if _estado_atual != Estado.CADAVER or not is_inside_tree() or is_queued_for_deletion():
		return ""
	if indice < 0 or indice >= _itens_loot_disponiveis.size():
		return ""

	var item_coletado: String = _itens_loot_disponiveis[indice]
	_itens_loot_disponiveis.remove_at(indice)
	var loot_esgotado_agora: bool = _itens_loot_disponiveis.is_empty()
	if loot_esgotado_agora:
		_destruir_icone_lootbag()
		if is_inside_tree() and is_in_group("lootavel"):
			remove_from_group("lootavel")

	var quem: String = str(jogador.name) if is_instance_valid(jogador) else "Player"
	print("🎒 [LOOTEAR] ", quem, " coletou o loot: ", item_coletado, " (de ", nome_criatura, ")")
	loot_item_coletado.emit(item_coletado, self)

	if loot_esgotado_agora:
		loot_esgotado.emit(self)

	return item_coletado

func lootear_tudo(jogador: Node2D = null) -> Array[String]:
	var coletados: Array[String] = []
	if _estado_atual != Estado.CADAVER or _itens_loot_disponiveis.is_empty() or not is_inside_tree() or is_queued_for_deletion():
		return coletados

	coletados = _itens_loot_disponiveis.duplicate()
	_itens_loot_disponiveis.clear()
	_destruir_icone_lootbag()
	if is_inside_tree() and is_in_group("lootavel"):
		remove_from_group("lootavel")

	var quem: String = str(jogador.name) if is_instance_valid(jogador) else "Player"
	for item: String in coletados:
		print("🎒 [LOOTEAR] ", quem, " coletou o loot: ", item, " (de ", nome_criatura, ")")
		loot_item_coletado.emit(item, self)

	loot_tudo_coletado.emit(coletados, self)
	loot_esgotado.emit(self)
	return coletados

func _morrer() -> void:
	if _processando_morte or _estado_atual == Estado.MORTO or _estado_atual == Estado.CADAVER:
		return
	if not is_instance_valid(self) or is_queued_for_deletion() or not is_inside_tree():
		return

	_processando_morte = true
	_desconectar_timers_ciclo()
	_token_ciclo_morte += 1
	var token_atual: int = _token_ciclo_morte

	print("💀 ", nome_criatura, " morreu e virou 'dead creature' por ", tempo_cadaver, "s!")
	_estado_atual = Estado.CADAVER
	_carregando_super_tiro = false
	velocity = Vector2.ZERO
	_conceder_xp_ao_jogador()
	_alvo = null

	if is_instance_valid(_marcador_sqm_atual):
		_marcador_sqm_atual.queue_free()
		_marcador_sqm_atual = null

	if is_inside_tree() and is_in_group("inimigos"):
		remove_from_group("inimigos")

	if is_instance_valid(_barra_vida):
		_barra_vida.visible = false
	if is_instance_valid(_label_nome):
		_label_nome.visible = false
	if is_instance_valid(_colisor):
		_colisor.set_deferred("disabled", true)

	if is_instance_valid(_sprite):
		_sprite.visible = true
		_congelar_em_frame_morto()
		_sprite.rotation_degrees = 90.0

	_itens_loot_disponiveis = _sortear_loot()
	if not _itens_loot_disponiveis.is_empty():
		if is_inside_tree() and not is_in_group("lootavel"):
			add_to_group("lootavel")
		_criar_icone_lootbag()

	_processando_morte = false

	var duracao_cadaver: float = maxf(1.0, tempo_cadaver)
	_cb_timer_cadaver = func() -> void:
		_on_timer_cadaver_expirado(token_atual)
	_timer_cadaver = get_tree().create_timer(duracao_cadaver)
	_timer_cadaver.timeout.connect(_cb_timer_cadaver, CONNECT_ONE_SHOT)

func _on_timer_cadaver_expirado(token_esperado: int) -> void:
	if not is_instance_valid(self) or is_queued_for_deletion() or not is_inside_tree():
		return
	if _token_ciclo_morte != token_esperado or _estado_atual != Estado.CADAVER:
		return

	var tinha_loot: bool = not _itens_loot_disponiveis.is_empty()
	print("⏳ Cadáver de ", nome_criatura, " expirou após ", tempo_cadaver, "s.")
	_itens_loot_disponiveis.clear()
	_destruir_icone_lootbag()
	if is_inside_tree() and is_in_group("lootavel"):
		remove_from_group("lootavel")
	if tinha_loot:
		loot_esgotado.emit(self)

	if is_instance_valid(_sprite):
		_sprite.visible = false
		_sprite.rotation_degrees = 0.0
	_estado_atual = Estado.MORTO

	if not pode_respawnar:
		queue_free()
		return

	var espera_respawn: float = maxf(1.0, tempo_antes_respawn_apos_cadaver)
	_cb_timer_respawn = func() -> void:
		_on_timer_respawn_concluido(token_esperado)
	_timer_respawn = get_tree().create_timer(espera_respawn)
	_timer_respawn.timeout.connect(_cb_timer_respawn, CONNECT_ONE_SHOT)

func _on_timer_respawn_concluido(token_esperado: int) -> void:
	if not is_instance_valid(self) or is_queued_for_deletion() or not is_inside_tree():
		return
	if _token_ciclo_morte != token_esperado or _estado_atual != Estado.MORTO:
		return

	_respawnar()

func _respawnar() -> void:
	if not is_instance_valid(self) or is_queued_for_deletion() or not is_inside_tree():
		return

	print("✨ ", nome_criatura, " respawnou!")
	_desconectar_timers_ciclo()
	_processando_morte = false
	_itens_loot_disponiveis.clear()
	_destruir_icone_lootbag()

	if is_inside_tree() and is_in_group("lootavel"):
		remove_from_group("lootavel")
	if is_inside_tree() and not is_in_group("inimigos"):
		add_to_group("inimigos")

	if renascer_na_origem:
		global_position = _posicao_spawn

	vida_atual = vida_maxima
	_fase_critica = FaseCritica.NENHUMA
	_carregando_super_tiro = false
	_mult_velocidade = 1.0
	_mult_vel_ataque = 1.0
	_mult_dano_causado = 1.0
	_mult_dano_recebido = 1.0
	tempo_desistir_perseguicao = _tempo_desistir_original
	_tempo_sem_alcance = 0.0
	_timer_ataque = 0.0

	if is_instance_valid(_sprite):
		_sprite.visible = true
		_sprite.rotation_degrees = 0.0
		_sprite.modulate = cor_visual
		_sprite.scale = escala_visual
		_sprite.position = _posicao_sprite_base
		_sprite.flip_h = _flip_h_sprite_base
	_olhando_costas = false

	if is_instance_valid(_barra_vida):
		_barra_vida.visible = true
	if is_instance_valid(_label_nome):
		_label_nome.visible = true

	_atualizar_barra_vida()

	if is_instance_valid(_colisor):
		_colisor.set_deferred("disabled", false)

	_criar_particulas_pixel(global_position + Vector2(0, -10), 14, Color(0.4, 0.85, 1.0))
	_iniciar_ciclo_idle()
