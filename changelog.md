# Hexatomb — Changelog

## v0.0.0.4 — 29 de novembro de 2026

### Commit sugerido

```text
feat(combat-ui): add LightBlow tick countdown, crab back/5f anims, static death, shared XP and UI damage font
```

Descrição sugerida:

- Arma magia LightBlow (tecla `E`) no `tick_do_relogio`, com contagem regressiva em ms e log específico.
- Garante `BtnCancelarAcao` em destaque, sem clipping sobre a barra da fila.
- Corrige a morte estática dos Crabs, sem animação ou tint residual, e padroniza a entrega de XP.
- Configura animações de costas e ataques de 5 frames para o spritesheet do Crab.
- Aplica a fonte da interface aos textos de dano flutuante.

### Adicionado

- **LightBlow (`E`)** aguarda o próximo pulso de `tick_do_relogio` em paralelo à fila FIFO principal. A contagem aparece acima do personagem no formato `LightBlow em (x.x ms)`.
- O dano da magia emite evento explícito e aparece no log como `Você causou X de dano em Crab com LightBlow`.
- As animações de costas (*idle*, *walking* e *attacking*) usam as linhas correspondentes do spritesheet.

### Alterado

- As animações de ataque frontal e de costas foram ajustadas para usar **5 frames**.
- A quantidade de XP concedida foi padronizada entre os modelos de Crab.
- Os números e textos de dano flutuante usam a fonte da interface do jogo.
- O botão de cancelar mantém suas dimensões, posição e texturas do Inspector; o código preenche as texturas somente quando não estão atribuídas.

### Corrigido

- `BtnCancelarAcao` fica em primeiro plano em relação à barra da fila, com `MOUSE_FILTER_STOP` e sem clipping.
- Ao morrer, os Crabs param animações e tweens visuais, restauram a cor-base e ficam estáticos.
- Eventos de dano causado, dano recebido, cura e loot são registrados explicitamente, com agrupamento para reduzir mensagens repetidas.
- As mensagens do log usam formatos curtos e preservam as categorias de filtro.

### Histórico das interações recentes

- O trabalho começou com a espera do pulso do relógio para a magia `E` e a emissão de eventos explícitos para o log.
- Em seguida, as mensagens do log foram encurtadas e agrupadas; os placeholders da fila foram alinhados a `14x6 px`, com filtro nearest e tratamento de mouse apropriado.
- A magia de teste foi consolidada como **LightBlow**, com contagem regressiva em milissegundos; também foram ajustados o destaque do botão de cancelar, a morte dos Crabs, a experiência e a tipografia do dano.
- O spritesheet foi confirmado como tendo **5 colunas**. Assim, as cenas mantêm `hframes = 5`, e as animações de ataque foram alinhadas aos cinco frames disponíveis.

### Validação

- `git diff --check` e a verificação estática de funções duplicadas passaram.
- A cena não foi executada no Godot neste ambiente porque o executável não estava disponível no `PATH`; recomenda-se validar visualmente as animações e a interface no editor.

## v0.0.0.5 — HUD, controles, combate e log (30 de novembro a 1º de dezembro de 2026)

Esta entrada consolida as etapas de cluster de controles, pânico, descanso e log trabalhadas nesta colaboração, incluindo os ajustes desta rodada.

### Controles e postura

- Mantidos os nós visuais existentes do cluster inferior esquerdo. A HUD diferencia toque curto de arraste: taps na área livre seguem para o mapa; drags ativam o joystick dinâmico, controlam a intensidade do movimento e não geram clique no chão.
- Corrigidas conversões de coordenadas do cluster para evitar chamadas incompatíveis de `Control.to_global()` e o joystick aparecer em posição incorreta.
- Ao atingir metade do raio do joystick, a ação de pânico limpa a fila FIFO imediatamente. `Parou todas as ações` também é registrada pelo botão STOP e quando a movimentação manual interrompe ações ativas.
- O botão de postura inicia com o ícone de Perseguir visível. Em `Manter Distância`, o personagem recua para uma faixa segura de 56 px e aguarda fora do alcance de ataque; a verificação de travamento existente evita insistência sem progresso.
- Follow e pin continuam como placeholders com feedback no log.

### Descanso e recuperação

- O descanso continua limpando a fila e recuperando HP/Mana no ritmo derivado de `tick_do_relogio`; o personagem pulsa entre o modulate original e verde, restaurando a cor ao sair do estado.
- A posição local de `BtnDescanso` continua limitada e persistida para integração com Opções / Configurar Controles.
- Com HP e Mana completos, o botão registra `Estou pronto!`, mantém a limpeza das ações de descanso e entra em cooldown de 6 segundos para evitar repetição da mensagem.

### Log e feedback de combate

- `Placeholder2` cicla por Log Oculto, Log Compulsório sem moldura e Log com Moldura. O estado compulsório usa `btn_placeholder_pressed2.png`; o modo com moldura oculta o overlay, mantém filtros e oferece rolagem até 64 entradas.
- O overlay reutilizável obedece ao mesmo filtro do histórico, sobe com mensagens novas e reduz o alfa das linhas antigas. Atualizações de contagem substituem a linha existente e preservam a posição de rolagem.
- LightBlow e a poção prioritária exibem contagens regressivas no log e convertem a mesma linha no resultado ao concluir. Buffs/debuffs mantêm contagem e encerramento no log; Level Up também é registrado.
- Queimadura mostra `Queimando por x segundos...`, soma o dano efetivamente recebido por ticks e encerra a linha com `Queimou por x segundos e tomou x de dano`.
- Dano de ocorrência única aparece sem parênteses. Duas ou mais parcelas agrupadas da mesma origem/alvo/habilidade aparecem como total entre parênteses, com pulso temporário somente no número acumulado.
- A janela do dano causado pelo jogador acompanha o `tick_do_relogio` para agrupar golpes consecutivos; o intervalo é fixo a partir do primeiro golpe, evitando que uma sequência contínua atrase o log indefinidamente.
- Os tamanhos das texturas das partículas pixeladas foram reduzidos pela metade (2×2/4×4 para 1×1/2×2), sem alterar quantidade, velocidade ou duração.
- Corrigida a referência `paceholder` para `placeholder` e removida a tentativa de atribuir a propriedade inexistente `TextureButton.texture_hover_pressed`.

### Compatibilidade e validação

- A fila FIFO e o ritmo baseado em `tick_do_relogio` foram preservados; o projeto continua sem um nó `GameClock` dedicado identificado.
- `git diff --check` passou. A análise estática não apontou erros novos em `personagem_base.gd` nem `dummy_crab.gd`; permanecem diagnósticos de ternário incompatível já existentes em `hud_root.gd` e `crab_atirador.gd`.
- O executável Godot não estava disponível no `PATH`, portanto a execução da cena e a validação visual destas alterações permanecem pendentes no editor.
