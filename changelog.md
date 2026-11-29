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
