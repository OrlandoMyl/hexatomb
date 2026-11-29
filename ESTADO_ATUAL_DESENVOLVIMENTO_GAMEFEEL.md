# Hexatomb — estado atual de desenvolvimento e análise de game feel

**Data do registro:** 28 de novembro de 2026  
**Uso previsto:** fonte de contexto para o Gemini NotebookLM  
**Escopo:** resumo do protótipo e experimentos de game feel sugeridos. Este documento não é o GDD.

## Como ler esta nota

As seções de implementação descrevem o que foi encontrado nos arquivos do projeto na data acima. As melhorias e os critérios de sucesso são propostas para experimentação; não foram implementados nem validados em jogo. Valores de referência são mantidos como estão no projeto para que futuras comparações tenham uma linha de base.

## Estado do projeto

- Projeto Godot identificado como **Hex-PathfinderTest**, configurado para Godot 4.7 e renderização Compatibility/GL.
- Cena principal configurada em `niveis/nivel_0.tscn`, com viewport-base de 640 × 360 e stretch em `canvas_items`.
- A cena de protótipo contém o personagem Cadett, um caranguejo de combate próximo, dois caranguejos atiradores, terreno navegável e a HUD.
- No momento do registro, o Git está na branch `main`, um commit à frente de `origin/main`. `interface/hud_root.gd` e `interface/hud_root.tscn` aparecem modificados localmente.
- Não foram encontrados `AGENTS.md` nem GDD nos diretórios do projeto e ancestrais verificados. A intenção de design e as metas de experiência ainda precisam ser confirmadas com o responsável pelo jogo.

## Loop e sistemas já implementados

### Movimento e comandos

- Movimento direto pelo teclado (WASD e setas), com velocidade exportada de 135 px/s.
- Movimento por clique com cálculo de rota A* sobre a grade de navegação. A rota pode ser mostrada durante a navegação; um marcador amarelo indica o destino.
- Cliques em inimigos, criaturas com loot e no terreno geram ações de atacar, saquear ou mover. Essas ações entram em uma fila; movimento manual pode interromper a fila.
- A rota é recalculada quando necessário; o intervalo-base configurado para recalcular é 0,45 s.

### Combate do jogador

- Ao se aproximar de um inimigo, o personagem entra em postura de batalha e executa ataques no intervalo-base de 0,65 s.
- O código inicia a animação de ataque e aplica dano ao alvo na mesma chamada. Ataques especiais ocorrem após uma sequência aleatória de quatro ou cinco ataques e causam 30% a mais de dano, com tremor do sprite e partículas douradas.
- Um ataque normal produz partículas claras. O ataque também pode tocar sons por campos `AudioStream` exportados.
- Ao receber dano, o personagem atualiza a HUD, toca a animação `damage_death` quando disponível, comprime e estica o sprite, pisca em vermelho e mostra dano flutuante e partículas.

### Inimigos e sinais de perigo

- O caranguejo próximo patrulha em pequenos deslocamentos, persegue o jogador e ataca ao alcançar distância curta.
- Os caranguejos atiradores mantêm distância e alternam entre projétil regular, rajada de seis projéteis e tiro especial.
- O tiro especial marca uma área de 32 × 32 px por 0,85 s. O marcador ciano tem borda forte e pulsa antes do projétil atingir a posição marcada. Isso já oferece uma janela de reação e comunica risco de forma espacial.
- Os inimigos têm barra de vida; ao receber dano, usam squash, flash e número flutuante. Há efeitos especiais e estados críticos, como fuga ou aumento de agressividade.

### Loot e HUD

- Criaturas podem deixar loot; quando o jogador se aproxima, aparece uma lista interativa dos itens. Coletar itens produz partículas douradas e texto flutuante.
- A HUD mostra HP, mana, XP, ouro, atributos, condições e uma fila de ações; também contém menus de personagem, missões e social.
- A HUD foi recentemente ajustada para exibir valores de personagem em linhas separadas, com cores dinâmicas nos valores de vida, mana e ouro. Os menus de missões e social receberam regras de contorno, quebra de linha e recorte para o texto.
- O clique sobre a barra de personagem é ignorado pelo comando de movimento do jogador, permitindo que o botão da HUD receba o evento.

## Leitura de game feel

A skill Sakurai resume o game feel como uma combinação de resposta legível, impacto visual/sonoro e relação clara entre risco e recompensa. A referência enfatiza que o quadro do impacto, a pose e o efeito devem comunicar juntos o resultado da ação. Também recomenda sinais visuais nítidos para que o efeito possa ser lido sem encobrir o personagem. Esses princípios são usados aqui como heurísticas, não como regras universais.

**Pontos fortes observáveis:** há resposta em vários canais — animação, mudança de escala e cor, partículas, números, marcadores e barras. O tiro especial do atirador apresenta um aviso antes do dano, então o jogador pode reagir. A fila de ações e os marcadores ajudam a mostrar que um comando foi aceito.

**Principal ponto a validar:** o dano do ataque do jogador é aplicado logo após iniciar a animação, sem sincronização explícita com o quadro de contato. Se o efeito visual chega antes ou depois da pose de impacto, o golpe pode parecer desconectado do dano, mesmo com partículas e números.

**Áudio:** há campos exportados para som de ataque e poção no script do jogador, mas a busca nos arquivos atuais não encontrou arquivos de áudio comuns nem atribuições desses campos na cena Cadett. Confirmar no Inspetor do Godot antes de concluir que o protótipo não tem áudio por outros meios.

## Experimentos recomendados

Realizar um experimento por vez. Comparar sempre com a implementação atual e manter cópia ou gravação do estado-base. Não alterar números de dano, velocidade ou intervalos junto com o experimento, pois isso dificultaria identificar a causa de qualquer diferença.

### 1. Sincronizar a confirmação do ataque com o contato

**Hipótese:** o ataque parecerá mais forte e compreensível se o dano, as partículas e o número flutuante surgirem no quadro de contato da animação, em vez de no início dela.

**Experimento:** escolher uma animação de ataque e comparar a versão atual com uma versão de teste que dispara a aplicação de dano e seus efeitos no quadro de contato. Não alterar dano nem intervalo de ataque.

**Critério de sucesso:** em gravação a 60 fps, pelo menos 9 de 10 ataques têm o dano e o efeito visual dentro de um quadro do contato aparente.

### 2. Adicionar uma confirmação sonora de acerto

**Hipótese:** um som curto tocado somente quando o dano é realmente aplicado pode tornar o acerto reconhecível sem depender de olhar a barra de vida.

**Experimento:** comparar a versão atual a uma versão com um som de impacto discreto nos acertos confirmados. Para o ataque especial, testar uma variação reconhecível sem aumentar excessivamente o volume. Evitar tocar confirmação quando não houve dano.

**Critério de sucesso:** em uma rodada de teste sem olhar para a HUD, participantes identificam pelo som pelo menos 8 em cada 10 acertos; numa sequência de ataques, os sons permanecem distinguíveis e não ficam incômodos.

### 3. Tornar o destino do clique mais fácil de reconhecer

**Hipótese:** um marcador de destino com formato distinto dos marcadores de ataque e loot deixará mais claro que o clique de movimento foi aceito.

**Experimento:** comparar o quadrado amarelo atual com um anel simples que pulsa brevemente ao aparecer. Manter o mesmo ponto, duração da ordem, caminho e velocidade.

**Critério de sucesso:** em 20 cliques de movimento, o marcador aparece até o próximo quadro renderizado; pelo menos 4 de 5 pessoas que não conhecem o protótipo distinguem o destino de movimento dos indicadores de alvo e loot.

## Protocolo curto de avaliação

1. Gravar a versão-base e a versão experimental na mesma resolução e taxa de quadros.
2. Repetir a mesma situação: ataque contra o caranguejo próximo, esquiva do tiro marcado e clique de movimento em terreno aberto e bloqueado.
3. Para cada teste, mudar só o aspecto descrito no experimento.
4. Registrar acertos/erros, clareza percebida e qualquer efeito colateral (por exemplo, som excessivo ou marcador confundido com loot).
5. Manter a mudança somente se o critério correspondente melhorar sem prejudicar os outros sinais.

## Referências consultadas

- Implementação: `project.godot`, `niveis/nivel_0.tscn`, `personagens/personagem_base.gd`, `criaturas/dummy_crab.gd`, `criaturas/crab_atirador.gd`, `interface/hud_root.gd` e `interface/hud_root.tscn`.
- Skill de referência: [kociden/sakurai-skill](https://github.com/kociden/sakurai-skill). É uma compilação não oficial, feita por fãs a partir de resumos de legendas; não representa declaração oficial de Masahiro Sakurai.
- Referências temáticas usadas: [gameplay](https://github.com/kociden/sakurai-skill/blob/main/skills/sakurai/references/gameplay.md), [motion](https://github.com/kociden/sakurai-skill/blob/main/skills/sakurai/references/motion.md), [effects](https://github.com/kociden/sakurai-skill/blob/main/skills/sakurai/references/effects.md) e [sound](https://github.com/kociden/sakurai-skill/blob/main/skills/sakurai/references/sound.md).
