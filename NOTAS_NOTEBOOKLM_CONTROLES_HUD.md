# Nota técnica para NotebookLM — Cluster de controles da HUD

**Projeto:** HexaTomb  
**Engine:** Godot 4  
**Data:** 2026-11-30  
**Escopo:** lógica, sinais, entrada, movimento, postura de combate, descanso e persistência do cluster inferior esquerdo da HUD.

## Resumo executivo

O cluster de controles da HUD é composto por botões de postura, follow, pin e descanso, além de um joystick virtual dinâmico. A cena conserva os controles visuais existentes; a lógica fica principalmente em `interface/hud_root.gd`, enquanto os efeitos sobre movimento, combate, fila de ações e recuperação pertencem a `personagens/personagem_base.gd`.

O joystick começa invisível e só aparece quando um toque ou clique iniciado numa área livre do cluster se desloca pelo menos 6 px. A direção e a intensidade do arraste são convertidas em movimento analógico. Um tap abaixo do limiar é encaminhado ao processamento normal de clique do personagem na posição inicial; um drag é consumido pela HUD e não clica no mapa. Ao alcançar metade do raio, a HUD emite o sinal de pânico e o personagem limpa a fila de ações imediatamente. Ao soltar, o controle virtual é zerado e o joystick desaparece.

Não existe um nó ou autoload `GameClock` dedicado no estado atual do projeto. O ritmo de ações usa `tick_do_relogio` do personagem; a solicitação de pânico tem sinais públicos para integração com um relógio futuro.

O descanso aplica temporariamente um pulso de modulate branco/verde ao sprite do personagem. Entrada e saída do estado de descanso passam por uma função central que interrompe o tween e restaura o `modulate` capturado na inicialização.

Cada chamada de `registrar_log()` também atualiza uma sobreposição na posição geométrica do painel do log. A sobreposição permanece visível quando o texto/painel do histórico está recolhido e reutiliza um pool limitado de linhas, que sobem e perdem opacidade a cada mensagem nova.

## Arquivos e responsabilidades

| Arquivo | Responsabilidade |
|---|---|
| `interface/hud_root.tscn` | Define os nós visuais do cluster e os assets usados pelo joystick e botões. |
| `interface/hud_root.gd` | Conecta sinais, processa mouse/touch, atualiza os ícones, publica feedback e salva a posição do botão de descanso. |
| `personagens/personagem_base.gd` | Aplica movimento analógico, altera postura, limpa a fila e processa recuperação de HP/Mana. |

Assets do cluster ficam em `interface/assets/controls_cluster/`. Entre eles estão `joystick_base.png`, `joystick_knob.png`, `btn_postura_seguir.png`, `btn_postura_wait.png` e `btn_postura_distancia.png`.

## Estrutura visual da cena

```text
HudRoot (CanvasLayer)
└── ControlsCluster (Control)
    └── ClusterButtonsArea (Control)
        ├── BtnPosturaCombate (TextureButton)
        ├── BtnFollow (TextureButton)
        ├── BtnMarcarPin (TextureButton)
        ├── BtnDescanso (TextureButton)
        └── VirtualJoystick (Control, ocultado pela lógica no _ready)
            ├── JoystickBase (TextureRect)
            └── JoystickKnob (TextureRect)
```

Na cena atual, `ControlsCluster` mede 140 × 110 px e está ancorado no canto inferior esquerdo. `ClusterButtonsArea` ocupa a área do cluster. O joystick é composto por uma base de 40 × 40 px e um knob de 16 × 16 px. Essas medidas e dimensões descrevem o arquivo atual da cena; se a composição visual mudar no editor, as coordenadas são relativas à área de controles.

O script obtém os nós por caminhos defensivos com `get_node_or_null`. Os botões mantêm `MOUSE_FILTER_STOP`; o joystick visual usa `MOUSE_FILTER_IGNORE`, para que sua imagem não bloqueie a entrada.

## Inicialização e conexão

No `_ready()` da HUD, `_configurar_cluster_controles()` prepara o cluster antes da conexão dos botões:

1. Carrega as três texturas de postura da pasta de assets.
2. Deixa `VirtualJoystick` invisível.
3. Define filtros de mouse como `IGNORE` nos elementos visuais do joystick.
4. Define os tamanhos da base e do knob.
5. Carrega a posição persistida de `BtnDescanso`, quando houver configuração.

Depois, `_conectar_botoes_ui()` conecta `pressed` dos quatro botões e garante `MOUSE_FILTER_STOP`. `_conectar_sinais_mundo()` procura o personagem no grupo `player`, armazena a referência em `_player_conectado` e conecta sinais de status, postura, cura, dano e loot.

## Joystick virtual e conversão de coordenadas

### Entrada aceita

O `_input(event)` da HUD aceita:

- Mouse esquerdo: `InputEventMouseButton` para início/soltura e `InputEventMouseMotion` durante o arraste.
- Touch: `InputEventScreenTouch` para início/soltura e `InputEventScreenDrag` durante o arraste.

O mouse e o touch compartilham um único estado de arraste por vez. O início só é aceito dentro dos limites de `ClusterButtonsArea` e fora dos retângulos dos quatro botões.

### Coordenadas

`_posicao_local_evento(event)` extrai a posição de viewport do evento e aplica a inversa de `ClusterButtonsArea.get_global_transform_with_canvas()`. O resultado é uma posição local da área, usada para:

- Validar os limites por `_ponto_dentro_cluster()`.
- Evitar que um botão inicie o joystick por `_posicao_sobre_botao_cluster()`.
- Guardar a origem do polegar e calcular o deslocamento.

A conversão é feita no fluxo de `_input`, não novamente no tratamento de GUI. Essa distinção evita aplicar a transformação mais de uma vez e deslocar o joystick para fora do cluster, como ocorreu na simulação de touch com mouse. A HUD guarda também a posição original em coordenadas da viewport para encaminhar taps ao personagem através do método `processar_clique_mapa_na_posicao()`, convertendo-a para mundo com a transformação inversa do canvas.

O pressionamento em uma área livre é temporariamente marcado como tratado para evitar que o `_input()` do personagem registre um clique antes de saber se o gesto será tap ou drag. No release:

- A posição final do evento também é medida antes da decisão, garantindo que o último deslocamento (mesmo sem um evento de movimento intermediário) possa ultrapassar o limiar.
- Se o joystick não cruzou o limiar, o personagem executa o fluxo normal de clique em chão/alvo na posição inicial.
- Se o limiar foi cruzado, o release apenas limpa o controle virtual e oculta o joystick.

Toques sobre os botões não iniciam estado de joystick. Os botões mantêm `MOUSE_FILTER_STOP` e são excluídos pela verificação de retângulo.

### Ativação, direção e intensidade

Parâmetros definidos em `hud_root.gd`:

| Constante | Valor | Uso |
|---|---:|---|
| `DISTANCIA_MINIMA_DRAG_JOYSTICK` | 6 px | Separa um tap curto de um arraste intencional. |
| `RAIO_MAXIMO_DRAG_JOYSTICK` | 20 px | Limite de deslocamento do knob e referência de intensidade. |
| `TAMANHO_BASE_JOYSTICK` | 40 × 40 px | Dimensão da base visual. |
| `TAMANHO_KNOB_JOYSTICK` | 16 × 16 px | Dimensão do knob visual. |

`_iniciar_arraste_joystick()` guarda o tipo de ponteiro, índice touch e posição inicial, mas não mostra o joystick. `_atualizar_arraste_joystick()` só o torna visível quando o deslocamento atinge 6 px. A base é posicionada centrada no ponto inicial do arraste.

O cálculo analógico é:

- `direcao`: deslocamento normalizado.
- `magnitude`: distância do arraste dividida pelo raio máximo, limitada ao intervalo `[0.0, 1.0]`.
- knob: deslocamento limitado ao raio de 20 px.

O HUD chama `definir_controle_virtual(direcao, magnitude)` no personagem. No `_physics_process()`, os comandos de teclado têm precedência; quando não há direção de teclado, o vetor virtual é multiplicado pela magnitude e usado no movimento. Assim, a velocidade varia com a distância do arraste.

Ao soltar, `_encerrar_arraste_joystick()` chama `limpar_controle_virtual()`, oculta o joystick e reinicia o estado do ponteiro e do pânico. Eventos subsequentes continuam sendo acompanhados pelo `_input` mesmo se o ponteiro sair visualmente da área.

Quando mouse e touch são simultaneamente emulados pelo dispositivo, a HUD ignora os eventos duplicados do outro tipo de ponteiro enquanto um gesto já está ativo. Isso evita um tap duplicado no mapa.

## Pânico e fila de ações

Quando a magnitude alcança `0.5`, `_atualizar_arraste_joystick()` dispara o pânico uma única vez por arraste:

1. Emite `panic_button_solicitado` na HUD.
2. Chama `acionar_panic_button()` no personagem.
3. O personagem chama `_limpar_fila()` imediatamente e emite `panic_button_ativado`.

`_limpar_fila()` remove marcadores, esvazia a fila FIFO, limpa alvo e caminho ativo, zera velocidade e atualiza a fila exibida pela interface. O movimento manual segue o caminho já existente do personagem; como no teclado, a entrada manual também cancela ações enfileiradas quando passa a mover o personagem.

### Integração com GameClock

O projeto não contém um `GameClock` dedicado identificado. Portanto, o comportamento imediato atualmente implementado é a limpeza da fila no personagem. `panic_button_solicitado` é o ponto de integração da HUD para que um relógio futuro possa reagir à solicitação; `panic_button_ativado` informa que o personagem executou a limpeza. Não há chamada direta a um nó inexistente.

## Postura de combate

`BtnPosturaCombate` e o botão de postura do painel Battle chamam `_ciclar_postura_player()`. O método lê `postura_atual`, avança ciclicamente entre os três valores e prefere chamar `definir_postura()` no personagem.

| Valor | Enum do personagem | Estado visual do cluster |
|---:|---|---|
| 0 | `PERSEGUIR` | Seguir — `btn_postura_seguir.png` |
| 1 | `MANTER_POSICAO` | Aguardar — `btn_postura_wait.png` |
| 2 | `MANTER_DISTANCIA` | Manter distância — `btn_postura_distancia.png` |

Após o terceiro estado, o ciclo retorna ao primeiro. `_atualizar_visual_postura()` atualiza `texture_normal` e `texture_pressed` do botão do cluster, além do texto/ícone do botão Battle legado, se estiver presente.

O personagem emite `postura_alterada(postura)` quando `definir_postura()` efetivamente muda a postura. A HUD escuta esse sinal para manter o visual sincronizado. A própria HUD também emite `postura_combate_alterada(postura)` após a ação de ciclo, para observadores externos.

## Follow e pin

Os botões são placeholders funcionais com feedback imediato no log existente:

- `BtnFollow`: registra `Ainda não há ninguém para seguir`.
- `BtnMarcarPin`: registra `Ande com suas próprias pernas`.

Ambos usam `registrar_log(..., "sistema")`; não dependem de montaria, mapa aberto ou novo sistema de notificações.

## Descanso e recuperação

`BtnDescanso` chama `ativar_descanso()` no personagem. Esse método:

1. Limpa a FIFO com `_limpar_fila()`.
2. Zera o controle virtual ativo.
3. Ativa descanso apenas se o personagem estiver vivo e HP ou Mana não estiverem completos.
4. Reinicia o temporizador de descanso.

O botão registra também a mensagem `Preciso mesmo descansar.` no log. O log central encaminha a mesma mensagem à sobreposição flutuante.

`_processar_recuperacao_descanso(delta)` é executado no fluxo de física do personagem. O intervalo usa `tick_do_relogio * multiplicador_intervalo_descanso`, com piso de 0,05 s. O multiplicador padrão é `0.25`, ou seja, quatro pulsos por tick normal. Por pulso, os valores exportados são:

- `descanso_hp_por_tick`: 12 HP.
- `descanso_mana_por_tick`: 6 Mana.
- `multiplicador_intervalo_descanso`: 0.25.

A recuperação termina quando HP e Mana estão completos, o personagem morre ou não existe recurso recuperável com os valores configurados. HP recuperado emite `cura_realizada(..., "Descanso")`; mudanças de HP/Mana atualizam a HUD pelo sinal de status. Não há atributo de stamina no personagem atual.

### Tint visual de descanso

`_definir_descanso_ativo(ativo)` centraliza a alteração de estado visual. Ao entrar em descanso, cria um tween em loop entre o modulate original do sprite e um verde claro (`Color(0.55, 1.0, 0.55, alpha_original)`), com transições suaves de 0,45 s. Ao sair, mata o tween e restaura o modulate original imediatamente; também sincroniza o modulate da arma quando aplicável.

O estado é encerrado por movimento manual, clique/ação, dano, pânico, limpeza/cancelamento da fila, recuperação completa ou morte. O sprite sentado pode substituir o tween nesta função central, sem alterar a lógica da recuperação. O efeito de flash de dano também restaura o modulate originalmente capturado, em vez de assumir sempre branco.

## Posição persistente de BtnDescanso

A posição é guardada em `user://opcoes_controles.cfg`, na seção `controles`, usando as chaves `descanso_x` e `descanso_y`. `_carregar_posicao_btn_descanso()` restaura esses valores durante a configuração do cluster.

API exposta pela HUD:

- `obter_posicao_btn_descanso() -> Vector2`: retorna a posição local do botão em relação a `ControlsCluster`.
- `definir_posicao_btn_descanso(posicao_local, salvar = true) -> Vector2`: limita a posição para que o botão permaneça dentro do cluster, move o controle, salva quando solicitado e emite `btn_descanso_posicao_alterada(posicao)`.

O menu futuro de Opções / Configurar Controles pode chamar esses métodos. Exemplo conceitual:

```gdscript
var hud: Node = get_tree().get_first_node_in_group("interface")
var posicao_aplicada: Vector2 = hud.call(
	"definir_posicao_btn_descanso",
	Vector2(56.0, 72.0),
	true
)
```

As coordenadas passadas são locais ao cluster, não coordenadas absolutas da tela. O clamp considera o tamanho do cluster e o tamanho atual do botão. Erros de leitura/salvamento são reportados por `push_warning()` ou `push_error()`.

## Propagação de input e relação com a fila visual

Há duas proteções complementares para que um toque no cluster não vire clique no mapa:

1. `ponto_sobre_hud(pos_tela)` considera o retângulo de `ControlsCluster`. O `_input()` do personagem consulta essa verificação antes de processar seu clique de mouse.
2. O `_input()` da HUD diferencia tap e drag: consome o press inicial para adiar a decisão, encaminha um tap curto ao método público `processar_clique_mapa_na_posicao()` e mantém o drag capturado até soltar. O método público compartilha as mesmas prioridades de alvo/loot/movimento do clique normal.
3. Os botões continuam com `MOUSE_FILTER_STOP`; elementos visuais do joystick ficam com `MOUSE_FILTER_IGNORE`.

A UI da fila continua recebendo suas ações e atualizações pelos mecanismos existentes, como `atualizar_fila()` e `cancelar_fila_acoes()`. O cluster não substitui nem modifica o algoritmo FIFO; descanso e pânico chamam a limpeza explícita já disponível no personagem.

## Sobreposição de mensagens na região do log

`registrar_log(mensagem, categoria)` continua sendo o ponto único que armazena a mensagem no histórico. `_adicionar_linha_log()` mantém texto, categoria, ID atualizável e ID interno sincronizados, respeitando o limite configurado, que nunca ultrapassa 64 linhas.

O método `_configurar_overlay_log()` cria, de forma preguiçosa, um único `Control` separado do painel colapsável. Seu ponto de origem e tamanho são atualizados a partir da transformação e dimensões de `_texture_log`. A sobreposição usa `MOUSE_FILTER_IGNORE`, nearest filtering e tema/fonte do log; por isso não captura cliques nem se transforma em balão sobre o personagem. Ela só fica visível no modo de log compulsório sem moldura.

As linhas são `RichTextLabel` simples num pool limitado à quantidade que cabe na altura do log. O pool não cresce por mensagem. A sincronização seleciona apenas entradas que passam pelo mesmo `_filtro_log` do histórico moldurado. Uma linha atualizável (por exemplo, uma contagem) muda de texto sem criar uma nova entrada nem deslocar as demais. Entradas novas fazem a pilha subir 12 px, reduzem gradualmente o alfa e reutilizam labels; a última posição antiga chega a alfa zero. Os tweens por label são cancelados antes de retarget/reuso para evitar animações concorrentes.

Follow, pin, descanso e demais chamadas a `registrar_log()` passam automaticamente pelo mesmo caminho de histórico + overlay. `registrar_log_atualizavel()` atualiza uma linha existente sem inserir uma nova; portanto a alteração de texto não cria uma entrada flutuante adicional.

## Estados do botão Placeholder2 e mensagens de combate

`Placeholder2` cicla por três estados, iniciando em oculto:

1. **Oculto:** mantém apenas a fila compacta; não mostra painel histórico nem overlay compulsório. Textura `btn_placeholder_normal.png`.
2. **Compulsório:** mantém a moldura histórica escondida e mostra a sobreposição na região do log. Textura `btn_placeholder_pressed2.png`.
3. **Moldura:** abre o histórico com filtros e rolagem da `RichTextLabel`, oculta o overlay imediatamente para impedir duplicação e usa `btn_placeholder_pressed.png`.

Os três slots visuais do botão recebem a textura do estado atual. A referência incorreta `btn_paceholder` foi removida; o carregamento usa os nomes `btn_placeholder_*`.

As contagens atualizáveis compartilham o mesmo armazenamento e filtragem do log:

- **LightBlow:** substitui o antigo `Label` flutuante no personagem por uma linha `LightBlow em 0.4s`, atualizada em décimos. Ao concluir, a própria linha muda para o resultado de dano ou para a mensagem de alvo não atingido. O sinal de dano dessa magia não cria uma segunda linha.
- **Buffs/debuffs:** `aplicar_condicao()` cria uma entrada de sistema atualizável; o tempo restante atualiza essa linha e o término finaliza a mesma entrada.
- **Level up:** `ganhar_xp()` registra `LEVEL UP! Lv.N` no canal de sistema, além do efeito visual existente.
- **Dano acumulado:** a agregação existente combina parcelas por tipo, origem, alvo e habilidade dentro da janela configurada. O total aparece entre parênteses. Só quando houve mais de uma parcela o número recebe `[pulse]`; a classe `EfeitoPulsoDano`, definida em `interface/hud_root.gd`, anima apenas o número e remove a tag após um pulso curto. Um dano isolado permanece sem efeito especial.

## Roteiro de teste manual

1. **Tap em área vazia do cluster:** o joystick não deve aparecer; o clique deve selecionar o alvo ou criar o movimento normal no mapa.
2. **Arraste curto abaixo de 6 px:** o joystick permanece oculto.
3. **Arraste intencional acima de 6 px:** não deve criar clique no mapa; a base aparece na origem do arraste, o knob acompanha o dedo/mouse até o raio máximo e a velocidade aumenta proporcionalmente.
4. **Soltar o ponteiro:** o joystick some e o personagem deixa de receber direção virtual.
5. **Arraste até metade do raio:** `panic_button_solicitado` deve emitir uma vez e a fila FIFO deve limpar imediatamente.
6. **Arrastar sobre cada botão:** nenhum arraste de joystick deve começar por cima de um botão; cada botão deve executar sua ação.
7. **Postura:** pressionar repetidamente deve alternar Seguir → Aguardar → Manter distância → Seguir e atualizar o ícone.
8. **Follow e pin:** verificar as mensagens no histórico e a sobreposição na região geométrica do log.
9. **Descanso:** reduzir HP/Mana, pressionar o botão e verificar a mensagem, limpeza da fila, pulso branco/verde e recuperação até o máximo; verificar restauração do modulate ao concluir, receber dano e iniciar movimento.
10. **Estados do log:** clicar em `Placeholder2` deve ciclar oculto → compulsório → moldura → oculto; conferir a textura em cada estado, que o modo moldura esconda o overlay, e que o painel ofereça scroll até o limite de 64 entradas.
11. **Filtros e overlay:** no modo compulsório, selecionar cada filtro no modo moldura e retornar ao overlay; somente categorias aceitas pelo filtro atual devem permanecer visíveis. Mensagens atualizáveis devem trocar texto sem duplicar linha.
12. **Contagens e dano:** armar LightBlow, observar a contagem regressiva no log e confirmar que a linha vira o resultado ao executar; aplicar uma condição e observar a contagem/término; conceder XP suficiente para level up; causar vários hits agrupados e conferir soma em parênteses com pulso apenas no total acumulado. Um hit único não deve pulsar.
13. **Posição do descanso:** chamar `definir_posicao_btn_descanso()` com posições dentro e fora dos limites; o botão deve permanecer dentro do cluster e a posição válida deve persistir após reiniciar a cena.
14. **Mapa e fila:** um tap no cluster deve encaminhar uma ação normal; um drag não deve clicar no mapa; cliques fora do cluster e a FIFO devem preservar o comportamento preexistente.

## Sinais e métodos importantes

### HUD (`interface/hud_root.gd`)

- Sinais: `postura_combate_alterada`, `panic_button_solicitado`, `btn_descanso_posicao_alterada`.
- Entrada e joystick: `_input`, `_posicao_local_evento`, `_ponto_dentro_cluster`, `_posicao_sobre_botao_cluster`, `_iniciar_arraste_joystick`, `_atualizar_arraste_joystick`, `_encerrar_arraste_joystick`.
- Postura: `_ciclar_postura_player`, `_atualizar_visual_postura`, `_on_player_postura_alterada`.
- Botões: `_on_btn_follow_pressionado`, `_on_btn_marcar_pin_pressionado`, `_on_btn_descanso_pressionado`.
- Posição do descanso: `_carregar_posicao_btn_descanso`, `obter_posicao_btn_descanso`, `definir_posicao_btn_descanso`.

### Personagem (`personagens/personagem_base.gd`)

- Sinais: `postura_alterada`, `panic_button_ativado`, além dos sinais de status e cura já existentes.
- Controle/postura: `definir_controle_virtual`, `limpar_controle_virtual`, `definir_postura`.
- Emergência/descanso: `acionar_panic_button`, `ativar_descanso`, `_processar_recuperacao_descanso`.
- FIFO existente: `_limpar_fila`, `cancelar_fila_acoes`.

## Limites e decisões de implementação

- O sistema de relógio disponível é `tick_do_relogio` no personagem, não um nó `GameClock`.
- Os únicos recursos atuais recuperados pelo descanso são HP e Mana; não foi criado stamina.
- O botão Follow permanece placeholder e só apresenta feedback.
- O botão de pin permanece placeholder e não cria marcador de mapa.
- A configuração salva a posição do botão de descanso; os demais controles mantêm as posições definidas na cena.
- O processamento do joystick foi centralizado em `_input` para converter coordenadas da viewport para o espaço local do cluster uma única vez e acompanhar drags fora de seus limites.

## Ajustes finos de combate e feedback — 1º de dezembro de 2026

- **Dano no log:** uma ocorrência mostra o valor sem parênteses; duas ou mais parcelas agrupadas pelo tipo, origem, alvo e habilidade mostram `(total)`. O efeito `[pulse]` anima apenas o número somado e é retirado após um pulso curto; dano isolado não recebe efeito visual.
- **Agrupamento de dano causado pelo jogador:** a janela considera o `tick_do_relogio` do personagem, com pequena margem, pois a janela padrão de 0,35s expirava antes do próximo ataque (normalmente a cada 0,65s). O intervalo é fixo desde o primeiro golpe do grupo: ataques consecutivos podem somar, mas não adiam indefinidamente a exibição. Um golpe isolado continua sem parênteses.
- **Antecipação de cura:** a poção prioritária registra `Curando em ...0.4s`, atualiza a mesma entrada em décimos e troca-a pelo HP recuperado quando conclui. A rolagem manual do histórico é preservada durante essas atualizações.
- **Queimadura:** `fire` mostra `Queimando por x segundos...`; os ticks enviam ao HUD o dano realmente perdido pelo personagem. No fim ou remoção, a linha é finalizada como `Queimou por x segundos e tomou x de dano`.
- **Manter Distância:** durante uma ação de perseguição, a postura recua quando o alvo entra na faixa de 56 px e mantém posição quando a faixa segura foi alcançada. O tempo de travamento só é verificado enquanto há recuo pendente, evitando descartar uma ação enquanto o personagem está parado intencionalmente.
- **Partículas:** os helpers pixelados do personagem, Dummy Crab e Crab Atirador agora geram texturas de 1×1 e 2×2 px, metade das dimensões anteriores.
- **Pânico e descanso:** STOP registra `Parou todas as ações`; a mesma mensagem é emitida quando a direção manual interrompe ações ativas. Descanso com HP e Mana cheios registra `Estou pronto!`, mantém a limpeza da fila e bloqueia o botão por 6 segundos.

Para validar, testar especialmente: dano único contra hits agrupados; uso e término da poção; aplicação e fim da queimadura; postura `Manter Distância` com o alvo próximo e sobreposto; STOP e joystick ultrapassando metade do raio; tamanho comparativo das partículas; e spam do descanso com HP/Mana cheios.
