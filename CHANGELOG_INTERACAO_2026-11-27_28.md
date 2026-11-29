# Hexatomb: registro de desenvolvimento — 27 e 28 de novembro de 2026

Este é um changelog do trabalho realizado durante a atual colaboração no protótipo Godot **Hexatomb**. O texto foi escrito para publicação no Medium: pode ser copiado integralmente, editado como uma atualização de desenvolvimento ou usado como base para uma postagem mais ampla.

---

## Visão geral

O foco deste período foi tornar a interface mais confiável e legível, especialmente no menu de personagem. Em paralelo, organizamos o fluxo de versionamento com Git e registramos uma análise inicial de game feel do protótipo.

O resultado mais perceptível é que o botão do menu de personagem voltou a responder ao clique sem enviar, ao mesmo tempo, um comando de movimento para o mundo.

---

## 27 de novembro de 2026 — Git, HUD e interação

### Diagnóstico do repositório

Foi confirmado que a pasta aberta é um projeto Godot válido, identificado pelo arquivo `project.godot`. Também foi verificado que o Git for Windows já estava instalado no computador.

Naquele momento, o repositório local ainda não tinha commits nem um remoto configurado. Foi explicado o fluxo para publicar o projeto em um repositório privado no GitHub usando GitHub Desktop: revisar arquivos, criar o commit inicial e enviar o projeto para a nuvem.

Como orientação de manutenção, foi destacado que pastas geradas pelo editor e pelo sistema, como `Library`, `Temp`, `Logs` e `UserSettings`, precisam de uma revisão antes de entrarem no repositório.

### Correção do clique no menu de personagem

O botão `%BtnToggleCharacter` estava conectado corretamente, mas o clique falhava porque nós sobrepostos na barra da HUD interceptavam o mouse. A primeira correção forçou filtros de mouse por código no carregamento da HUD:

- `ConteudoBar`, `AvatarIcon` e `HpMpXp` passaram a ignorar o mouse.
- `CharacterBar` e `BtnToggleCharacter` passaram a parar o mouse.
- Todas as buscas foram feitas com `get_node_or_null()`, evitando erro caso a hierarquia mude.

Durante o teste, surgiu um segundo problema: ao clicar no botão, o clique também era interpretado como uma ordem para o personagem andar. A causa era o fluxo global de input do personagem, que só considerava o popup aberto como área de interface.

A nova checagem `ponto_sobre_hud()` passou a reconhecer também a área de `CharacterBar`. O controle do personagem agora deixa de processar movimento quando o clique acontece sobre a HUD, sem consumir o evento antes que o botão possa recebê-lo.

**Resultado validado em jogo:** o popup de personagem abre pelo botão e o personagem não se move como efeito colateral.

---

## 27 de novembro de 2026 — Tipografia e contenção das abas

### Tema compartilhado entre as abas

As abas `%CharacterMenuTab`, `%QuestlogMenu` e `%SocialMenu` foram alinhadas para usar o mesmo tema-base, incluindo a fonte pixelada do projeto.

### Contorno e quebra de linha em Questlog e Social

Aplicar apenas o tema não era suficiente: a aba de personagem também possuía regras próprias de apresentação. Os rótulos de Questlog e Social receberam as mesmas propriedades essenciais de leitura:

- contorno preto de 3 px;
- quebra automática de linha;
- largura horizontal expansível;
- recorte do conteúdo que excede a área disponível.

Essas regras ajudam a manter textos longos dentro da aba e preservam a aparência de texto branco com contorno escuro usada no restante da HUD.

---

## 27 de novembro de 2026 — Leitura do painel de personagem

O bloco `%LblCharIdentidade` foi reorganizado para separar informações em linhas individuais. A intenção foi reduzir a densidade visual e tornar o estado do personagem fácil de percorrer com os olhos.

O painel passou a usar a seguinte ordem conceitual:

```text
Cadett | SpaceCadet
Lvl 1. XP: 0/60 (100% to lvl 2)
Health: 1000/1000
Mana: 250/250
Ouro: 0g
Conquistas: 0 (Iniciante)
Capacidade: ...
Movement Speed: ...
Hunger: ...
```

Os rótulos `Health:`, `Mana:` e `Ouro:` permanecem na cor padrão clara, com contorno preto. Somente os valores numéricos usam cores dinâmicas. Assim, o brilho de atualização de vida, mana e ouro chama atenção para a mudança sem colorir o texto inteiro e prejudicar a leitura.

---

## 28 de novembro de 2026 — Documento de estado e game feel

Foi localizado e consultado o repositório público [sakurai-skill](https://github.com/kociden/sakurai-skill), uma compilação não oficial de princípios de design de jogos inspirados nos vídeos de Masahiro Sakurai. A referência foi tratada como uma ferramenta de análise, e não como documentação oficial.

Em seguida, foi produzido o documento [`ESTADO_ATUAL_DESENVOLVIMENTO_GAMEFEEL.md`](ESTADO_ATUAL_DESENVOLVIMENTO_GAMEFEEL.md), voltado para uso como fonte no Gemini NotebookLM. Ele registra:

- a estrutura atual do protótipo;
- movimento por teclado e clique com pathfinding;
- fila de ações;
- combate corpo a corpo e ataques especiais;
- inimigos atiradores com área marcada antes do tiro especial;
- loot, HUD e feedbacks existentes;
- três experimentos pequenos de game feel, cada um com hipótese e critério de sucesso.

Os experimentos propostos não foram aplicados ao projeto. Eles existem para orientar testes controlados, sem misturar mudanças de dano, velocidade e feedback na mesma rodada.

---

## Estado de validação

| Item | Estado |
| --- | --- |
| Botão do menu de personagem | Validado em jogo: abre sem mover o personagem. |
| Tema, contorno e recorte de Questlog/Social | Alterados no arquivo de cena; aparência final ainda requer revisão visual no editor/jogo. |
| Reorganização de `%LblCharIdentidade` | Alterada no script; aparência final ainda requer revisão visual no editor/jogo. |
| Documento de game feel | Criado e pronto para ser enviado ao NotebookLM. |
| Experimentos de game feel | Documentados, ainda não implementados. |

---

## Arquivos envolvidos nesta colaboração

- `interface/hud_root.gd`
- `interface/hud_root.tscn`
- `personagens/personagem_base.gd`
- `ESTADO_ATUAL_DESENVOLVIMENTO_GAMEFEEL.md`

---

## Próxima etapa sugerida

A próxima etapa é uma revisão visual dentro do Godot das abas Questlog, Social e Character. Depois disso, vale escolher apenas um dos experimentos de game feel — de preferência sincronizar dano e efeito no quadro de impacto — e compará-lo com uma gravação da versão atual.
