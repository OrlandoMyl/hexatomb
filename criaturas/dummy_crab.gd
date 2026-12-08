extends CharacterBody2D

const FONTE_PIXEL_NOKIA: Font = preload("res://Fonts/nokiafc22.ttf")

# ============================================================
# 1. CONFIGURAÇÕES EXPORTADAS (AJUSTÁVEIS POR MOB NO INSPETOR)
# ============================================================

@export_category("Identidade, Vida e XP")
@export var nome_criatura: String = "Dummy Crabey"
@export_range(0, 100, 1) var prioridade_combate: int = 0
@export var vida_maxima: int = 30000
@export var xp_recompensa: int = 35
@export var fonte_pixel: Font

@export_category("Respawn")
@export var pode_respawnar: bool = true
@export var tempo_respawn: float = 3.0
@export var renascer_na_origem: bool = true
@export var frame_morto_estatico: int = 0

@export_category("Movimento e IA")
@export var velocidade_base: float = 110.0
@export var distancia_ataque: float = 40.0
@export var tempo_desistir_perseguicao: float = 6.0
@export var tamanho_sqm: float = 32.0
@export_range(0.1, 1.0) var multiplicador_vel_idle: float = 0.65

@export_category("Combate, Mana e Condições")
@export var dano_base: int = 15
@export var dreno_mana_ataque: int = 8
@export var dreno_mana_especial: int = 18
@export var intervalo_ataque_base: float = 1.2
@export var multiplicador_ataque_especial: float = 1.15
@export_range(0.05, 0.9) var limiar_hp_critico: float = 0.25
@export var duracao_queimadura_min: float = 4.0
@export var duracao_queimadura_max: float = 6.0
@export var dano_queimadura_tick: int = 2

# ============================================================
# 2. ESTADOS E VARIÁVEIS INTERNAS
# ============================================================

enum Estado { IDLE, PERSEGUINDO, FUGINDO, MORTO }
enum FaseCritica { NENHUMA, FUGA_DESESPERADA, FURIA_VELOCIDADE, FURIA_FORCA }

var _estado_atual: Estado = Estado.IDLE
var _fase_critica: FaseCritica = FaseCritica.NENHUMA

var vida_atual: int
var _alvo: Node2D = null
var _posicao_spawn: Vector2 = Vector2.ZERO
var _tempo_desistir_original: float = 6.0

# Controle de Idle (Patrulha)
var _timer_idle: float = 0.0
var _andando_no_idle: bool = false
var _destino_idle: Vector2 = Vector2.ZERO

# Controle de Combate e Perseguição
var _tempo_sem_alcance: float = 0.0
var _timer_ataque: float = 0.0
var _contador_ataques: int = 0
var _proximo_ataque_especial: int = 4
var _timer_dot_queimadura: float = 0.0
var _tempo_queimadura_restante: float = 0.0
var _olhando_costas: bool = false
var _modulate_sprite_base: Color = Color.WHITE
var _escala_sprite_base: Vector2 = Vector2.ONE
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
# 3. INICIALIZAÇÃO
# ============================================================

func _ready() -> void:
	_posicao_spawn = global_position
	_tempo_desistir_original = tempo_desistir_perseguicao
	vida_atual = vida_maxima
	add_to_group("inimigos")

	if _sprite:
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_modulate_sprite_base = _sprite.modulate
		_escala_sprite_base = _sprite.scale
		_posicao_sprite_base = _sprite.position
		_flip_h_sprite_base = _sprite.flip_h
	if fonte_pixel == null:
		fonte_pixel = FONTE_PIXEL_NOKIA

	_proximo_ataque_especial = randi_range(4, 5)
	_criar_interface_vida()
	_iniciar_ciclo_idle()

# ============================================================
# 4. LOOP DE FÍSICA E MÁQUINA DE ESTADOS
# ============================================================

func _physics_process(delta: float) -> void:
	_processar_queimadura_no_alvo(delta)

	if _estado_atual == Estado.MORTO:
		return

	match _estado_atual:
		Estado.IDLE:
			_processar_idle(delta)
		Estado.PERSEGUINDO:
			_processar_perseguicao(delta)
		Estado.FUGINDO:
			_processar_fuga(delta)

	_atualizar_direcao_visual(velocity)


func _processar_queimadura_no_alvo(delta: float) -> void:
	if _tempo_queimadura_restante <= 0.0:
		return

	_tempo_queimadura_restante = maxf(0.0, _tempo_queimadura_restante - delta)
	_timer_dot_queimadura += delta

	if _timer_dot_queimadura >= 1.0:
		_timer_dot_queimadura -= 1.0
		var jogador: Node = get_tree().get_first_node_in_group("player")
		if is_instance_valid(jogador) and dano_queimadura_tick > 0 and jogador.has_method("receber_dano"):
			var vida_antes: int = int(jogador.get("vida_atual")) if "vida_atual" in jogador else -1
			jogador.receber_dano(dano_queimadura_tick, self)
			var dano_aplicado: int = dano_queimadura_tick
			if vida_antes >= 0 and "vida_atual" in jogador:
				dano_aplicado = maxi(0, vida_antes - int(jogador.get("vida_atual")))
			var hud: Node = get_tree().get_first_node_in_group("interface")
			if dano_aplicado > 0 and is_instance_valid(hud) and hud.has_method("registrar_dano_queimadura"):
				hud.call("registrar_dano_queimadura", dano_aplicado)

# --- ESTADO: IDLE ---
func _iniciar_ciclo_idle() -> void:
	_estado_atual = Estado.IDLE
	_andando_no_idle = false
	_timer_idle = randf_range(3.0, 4.0)
	velocity = Vector2.ZERO
func _congelar_em_frame_morto() -> void:
	if is_instance_valid(_animador):
		_animador.stop(true)
	if is_instance_valid(_sprite):
		if is_instance_valid(_tween_tremer_sprite) and _tween_tremer_sprite.is_running():
			_tween_tremer_sprite.kill()
		if is_instance_valid(_tween_escala_dano) and _tween_escala_dano.is_running():
			_tween_escala_dano.kill()
		_sprite.modulate = _modulate_sprite_base
		_sprite.scale = _escala_sprite_base
		_sprite.position = _posicao_sprite_base
		_sprite.rotation = 0.0
		_sprite.frame = clampi(frame_morto_estatico, 0, maxi(0, (_sprite.hframes * _sprite.vframes) - 1))
	
	
func _processar_idle(delta: float) -> void:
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
			_atualizar_direcao_visual(dir)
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

# --- ESTADO: PERSEGUINDO E ATACANDO ---
func _processar_perseguicao(delta: float) -> void:
	if not is_instance_valid(_alvo):
		_alvo = null
		_iniciar_ciclo_idle()
		return

	var dist: float = global_position.distance_to(_alvo.global_position)

	if dist <= distancia_ataque:
		_tempo_sem_alcance = 0.0
		velocity = Vector2.ZERO
		move_and_slide()

		_atualizar_direcao_visual(_alvo.global_position - global_position)

		_timer_ataque -= delta * _mult_vel_ataque
		if _timer_ataque <= 0.0:
			_timer_ataque = intervalo_ataque_base
			_executar_ataque()
	else:
		_tempo_sem_alcance += delta
		if _tempo_sem_alcance >= tempo_desistir_perseguicao:
			print("🦀 ", nome_criatura, " desistiu da perseguição.")
			_alvo = null
			_iniciar_ciclo_idle()
			return

		var dir: Vector2 = global_position.direction_to(_alvo.global_position)
		_atualizar_direcao_visual(dir)
		velocity = dir * (velocidade_base * _mult_velocidade)
		move_and_slide()
		_tocar_animacao("andando")

# --- ESTADO: FUGINDO EM DESESPERO ---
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
# 5. COMBATE, DRENO DE MANA, QUEIMADURA E ATAQUE ESPECIAL
# ============================================================

func _aplicar_queimadura_hud() -> void:
	var duracao: float = randf_range(
		minf(duracao_queimadura_min, duracao_queimadura_max),
		maxf(duracao_queimadura_min, duracao_queimadura_max)
	)
	_tempo_queimadura_restante = maxf(_tempo_queimadura_restante, duracao)
	_timer_dot_queimadura = 0.0

	var hud: Node = get_tree().get_first_node_in_group("interface")
	if is_instance_valid(hud) and hud.has_method("aplicar_condicao"):
		hud.aplicar_condicao("fire", duracao)


func _drenar_mana_do_alvo(alvo_node: Node2D, quantidade: int) -> void:
	if quantidade <= 0 or not is_instance_valid(alvo_node):
		return
	if alvo_node.has_method("restaurar_mana"):
		alvo_node.restaurar_mana(-quantidade)
		_criar_particulas_pixel(alvo_node.global_position + Vector2(0, -12), 10, Color(0.35, 0.75, 1.0))


func _executar_ataque() -> void:
	if not is_instance_valid(_alvo) or _estado_atual == Estado.MORTO:
		return

	_atualizar_direcao_visual(_alvo.global_position - global_position)
	_tocar_animacao("atacando")
	_contador_ataques += 1

	var is_especial: bool = (_contador_ataques >= _proximo_ataque_especial)
	var dano_final: int = int(round(float(dano_base) * _mult_dano_causado))
	var dreno_mp: int = dreno_mana_ataque

	if is_especial:
		_contador_ataques = 0
		_proximo_ataque_especial = randi_range(4, 5)
		dano_final = int(round(float(dano_final) * multiplicador_ataque_especial))
		dreno_mp = dreno_mana_especial
		_efeito_tremer_sprite()

	if _alvo.has_method("receber_dano"):
		_alvo.receber_dano(dano_final, self)
		if is_especial:
			_criar_particulas_pixel(_alvo.global_position, 22, Color(1.0, 0.85, 0.2))

	if _alvo.is_in_group("player"):
		_drenar_mana_do_alvo(_alvo, dreno_mp)
		_aplicar_queimadura_hud()

func _efeito_tremer_sprite() -> void:
	if not _sprite:
		return
	if is_instance_valid(_tween_tremer_sprite) and _tween_tremer_sprite.is_running():
		_tween_tremer_sprite.kill()
	var pos_original: Vector2 = _sprite.position
	_tween_tremer_sprite = create_tween()
	for i: int in range(6):
		var offset: Vector2 = Vector2(randf_range(-4.0, 4.0), randf_range(-3.0, 3.0))
		_tween_tremer_sprite.tween_property(_sprite, "position", pos_original + offset, 0.03)
	_tween_tremer_sprite.tween_property(_sprite, "position", pos_original, 0.03)

# ============================================================
# 6. RECEBIMENTO DE DANO E GATILHO DE HP CRÍTICO
# ============================================================

func receber_dano(quantidade: int, atacante: Node2D = null) -> void:
	if _estado_atual == Estado.MORTO:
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
			_estado_atual = Estado.PERSEGUINDO
			_tempo_sem_alcance = 0.0
			_timer_ataque = 0.2

	if _fase_critica == FaseCritica.NENHUMA and vida_atual > 0 and float(vida_atual) <= (float(vida_maxima) * limiar_hp_critico):
		_ativar_comportamento_critico()

	if _sprite and vida_atual > 0:
		var cor_base: Color = _sprite.modulate
		if is_instance_valid(_tween_escala_dano) and _tween_escala_dano.is_running():
			_tween_escala_dano.kill()
		_tween_escala_dano = create_tween()
		_tween_escala_dano.tween_property(_sprite, "scale", _escala_sprite_base * Vector2(1.3, 0.7), 0.1)
		_tween_escala_dano.tween_property(_sprite, "scale", _escala_sprite_base, 0.1)

		_sprite.modulate = Color.RED
		await get_tree().create_timer(0.1).timeout
		if is_instance_valid(_sprite) and _estado_atual != Estado.MORTO:
			_sprite.modulate = cor_base

	_criar_dano_flutuante(dano_sofrido)
	_criar_particulas_pixel(global_position + Vector2(0, -10), 10, Color.WHITE)

	if vida_atual <= 0 and _estado_atual != Estado.MORTO:
		_morrer()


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
			_estado_atual = Estado.PERSEGUINDO
			_mult_vel_ataque = 1.45
			tempo_desistir_perseguicao = 9999.0
			if _sprite:
				_sprite.modulate = Color(1.0, 0.5, 0.5)
			print("🔥 ", nome_criatura, " entrou em fúria frenética!")
		2:
			_fase_critica = FaseCritica.FURIA_FORCA
			_estado_atual = Estado.PERSEGUINDO
			_mult_dano_causado = 1.40
			_mult_dano_recebido = 1.30
			tempo_desistir_perseguicao = 9999.0
			if _sprite:
				_sprite.modulate = Color(1.0, 0.35, 0.35)
			print("💢 ", nome_criatura, " entrou em fúria brutal!")

# ============================================================
# 7. EFEITOS PIXEL PERFECT (DANO FLUTUANTE E PARTÍCULAS)
# ============================================================

func _criar_dano_flutuante(dano: int) -> void:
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
# 8. BARRA DE VIDA DINÂMICA (2PX ACIMA DA CABEÇA)
# ============================================================

func _criar_interface_vida() -> void:
	var altura_cabeca: float = -24.0
	if _sprite and _sprite.texture:
		var altura_frame: float = float(_sprite.texture.get_height()) / float(maxi(1, _sprite.vframes))
		if _sprite.centered:
			altura_cabeca = -(altura_frame * 0.5) + _sprite.offset.y
		else:
			altura_cabeca = _sprite.offset.y

	var largura_barra: float = 56.0
	var altura_barra: float = 6.0
	var pos_y_barra: float = round(altura_cabeca - altura_barra - 2.0)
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

# ============================================================
# 9. ANIMAÇÕES, MORTE E RESPAWN
# ============================================================

func _atualizar_direcao_visual(direcao: Vector2) -> void:
	if not is_instance_valid(_sprite):
		return
	if absf(direcao.x) > 0.1:
		_sprite.flip_h = direcao.x < 0.0
	if absf(direcao.y) > 0.1:
		_olhando_costas = direcao.y < 0.0


func _tocar_animacao(nome: String) -> void:
	if _estado_atual == Estado.MORTO or not is_instance_valid(_animador):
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


func _conceder_xp_ao_jogador() -> void:
	if xp_recompensa <= 0:
		return
	var alvo_xp: Node = _alvo
	if not is_instance_valid(alvo_xp) or not alvo_xp.is_in_group("player"):
		alvo_xp = get_tree().get_first_node_in_group("player")
	if is_instance_valid(alvo_xp) and alvo_xp.has_method("notificar_abate_inimigo"):
		alvo_xp.notificar_abate_inimigo(xp_recompensa)


func _morrer() -> void:
	print("💀 ", nome_criatura, " morreu!")
	_estado_atual = Estado.MORTO
	velocity = Vector2.ZERO
	_congelar_em_frame_morto()
	_conceder_xp_ao_jogador()
	_alvo = null
	_tempo_queimadura_restante = 0.0

	remove_from_group("inimigos")
	add_to_group("lootavel")

	if not pode_respawnar:
		queue_free()
		return

	visible = false
	if _colisor:
		_colisor.set_deferred("disabled", true)

	await get_tree().create_timer(tempo_respawn).timeout
	if is_instance_valid(self):
		_respawnar()


func _respawnar() -> void:
	print("✨ ", nome_criatura, " respawnou!")
	remove_from_group("lootavel")
	add_to_group("inimigos")

	if renascer_na_origem:
		global_position = _posicao_spawn

	vida_atual = vida_maxima
	_fase_critica = FaseCritica.NENHUMA
	_mult_velocidade = 1.0
	_mult_vel_ataque = 1.0
	_mult_dano_causado = 1.0
	_mult_dano_recebido = 1.0
	tempo_desistir_perseguicao = _tempo_desistir_original
	_contador_ataques = 0
	_proximo_ataque_especial = randi_range(4, 5)
	_tempo_sem_alcance = 0.0
	_timer_ataque = 0.0
	_tempo_queimadura_restante = 0.0

	if _sprite:
		_sprite.modulate = _modulate_sprite_base
		_sprite.scale = _escala_sprite_base
		_sprite.position = _posicao_sprite_base
		_sprite.flip_h = _flip_h_sprite_base
	_olhando_costas = false

	_atualizar_barra_vida()

	visible = true
	if _colisor:
		_colisor.set_deferred("disabled", false)

	_criar_particulas_pixel(global_position + Vector2(0, -10), 14, Color(0.4, 1.0, 0.8))
	_iniciar_ciclo_idle()


func coletar_loot(_jogador: Node2D) -> void:
	remove_from_group("lootavel")
	print("💰 Loot coletado de ", nome_criatura)
