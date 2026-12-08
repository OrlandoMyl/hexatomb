# [HexaTomb](https://orlandomyl.github.io/hexatomb/)

> **Daily struggling of Hexatomb's Dev** — RPG tático com fila de ações e relógio interno, em desenvolvimento solo na **Godot 4** por **Orlando Myl / Orlando Berserker**[cite: 2, 3].

[![itch.io](https://img.shields.io/badge/itch.io-Acompanhar%20o%20Jogo-fa5c5c?style=flat&logo=itch.io&logoColor=white)](https://mylhause.itch.io/hexatomb)
[![GitHub Pages](https://img.shields.io/badge/Devlog-Notas%20T%C3%A9cnicas-c9b48a?style=flat)](https://orlandomyl.github.io/hexatomb/)
[![Engine](https://img.shields.io/badge/Engine-Godot%204-478cbf?style=flat&logo=godot-engine&logoColor=white)](https://godotengine.org/)

![HexaTomb Banner](./docs/assets/hexatomb-banner.png)

## Sumário
- [Sobre o Projeto](#sobre-o-projeto)
- [Divisão de Canais](#divisão-de-canais)
- [Estado Atual (MVP)](#estado-atual-mvp)
- [Arquitetura e Padrões (Godot 4)](#arquitetura-e-padrões-godot-4)
- [Estrutura do Repositório](#estrutura-do-repositório)
- [Devlog e GitHub Pages](#devlog-e-github-pages)
- [Como Publicar Atualizações](#como-publicar-atualizações)
- [Créditos](#créditos)

---

## Sobre o Projeto

**HexaTomb** é um RPG tático com fila de ações, atmosfera sombria minimalista e estética *pixel art* / *dark sci-fi*. O projeto funciona como um recorte enxuto e repetível (ambientado na cripta hexadecimal) dentro do universo maior **Hecatomb**[cite: 2].

O foco atual é a construção de um **MVP jogável** com início, meio e fim, pensado em abordagem *mobile-first* (resolução base `640×360` com filtro `Nearest`), ritmo guiado por pulso de relógio interno (`GameClock`) e prioridade absoluta para controle direto do jogador[cite: 2, 3, 4].

---

## Divisão de Canais

Para manter o desenvolvimento organizado sem duplicar trabalho diário:

| Canal | Link | Papel |
| :--- | :--- | :--- |
| **itch.io** | [mylhause.itch.io/hexatomb](https://mylhause.itch.io/hexatomb) | Vitrine principal, relação com a comunidade, *builds* jogáveis e devlogs abertos[cite: 2]. |
| **GitHub Pages** | [orlandomyl.github.io/hexatomb](https://orlandomyl.github.io/hexatomb/) | Landing page bilíngue (`PT-BR` / `EN`) e índice de **Notas Técnicas** (`./blog/`). |
| **Repositório** | [github.com/OrlandoMyl/hexatomb](https://github.com/OrlandoMyl/hexatomb) | Código-fonte em GDScript, cenas `.tscn`, atlas de interface e histórico técnico[cite: 3, 4]. |

---

## Estado Atual (MVP)

### O que já está estruturado
* **Ritmo e Fila de Comandos:** execução guiada por *ticks* (`GameClock`) combinada a uma fila sequencial de ações (mover, atacar, coletar loot) e ações ativas em paralelo[cite: 2, 4].
* **Ilusão 2.5D e Navegação:** viewport `640×360`, filtro `Nearest`, ordenação espacial por pés (`Y-Sort`) e movimentação via `NavigationAgent2D` / `A*`[cite: 3, 4].
* **Prioridade de Clique no Mundo:**
  1. Inimigos (`inimigos`)
  2. Loot / Corpos (`lootavel`)
  3. Movimento (`A*`)
  4. Próprio personagem (`"Esse é você"`)[cite: 4]
* **HUD Modular (`hud_root.gd` / `hud_root.tscn`):**
  * `CharacterBar` com retrato, nível, barras vitais (`HealthBar`, `ManaBar`, `ExperienceBar`), bandeja de status (`StatusTray`) e alternância do menu[cite: 4].
  * `CharacterPopup` deslizante/rolável com abas `Char` (com animação de brilho por tipo de evento), `Quests` e `Social`[cite: 4].
  * Arquitetura de inventário em três colunas (Equipamentos, Mochila Base `4×5` e Carga Extra) com orbes vitais nos cantos e alertas visuais para mochila cheia dropada no chão[cite: 3].

### Em andamento / Próximos marcos
* Estabilização final da troca responsiva entre as abas do `CharacterPopup`[cite: 4].
* Integração dinâmica de Ouro, Capacidade (`CAP`), atributos e taxas[cite: 4].
* Expansão do *trackpad* de skills/magias e refinamento de navegação[cite: 2, 3].

---

## Arquitetura e Padrões (Godot 4)

As convenções técnicas adotadas no código do repositório seguem regras estritas para evitar regressões:

* **Indentação e Tipagem:** uso obrigatório de **tabs** em `.gd` e tipagem explícita alinhada aos nós reais da cena `.tscn` (`Label`, `RichTextLabel`, `BaseButton`, `Control`)[cite: 4].
* **Isolamento entre HUD e Mundo:**
  * Elementos de interface vivem dentro de `CanvasLayer` sem tratar a camada como `CollisionObject2D`[cite: 4].
  * `get_viewport().set_input_as_handled()` é chamado exclusivamente em handlers de evento (`_input`, `_unhandled_input`, `_gui_input`), nunca dentro de callbacks de sinal `pressed`[cite: 4].
  * `mouse_filter` configurado como `STOP` em botões interativos e `IGNORE`/`PASS` em camadas decorativas[cite: 4].
* **Pixel Art e Atlas:** sprites organizados com `AtlasTexture` (`Rect2` + filtro `Nearest`) para nitidez sem borrões[cite: 3].

---

## Estrutura do Repositório

```text
HexaTomb/
├── docs/                     # Site estático publicado no GitHub Pages (branch docs)
│   ├── _layouts/             # Layouts customizados em tema escuro (dark.html, post.html, page.html)
│   ├── _posts/               # Notas técnicas em Markdown (AAAA-MM-DD-titulo.md)
│   ├── assets/               # Banners, ícones e imagens do devlog
│   ├── blog/                 # Listagem das notas técnicas (/hexatomb/blog/)
│   └── index.html            # Landing page bilíngue (PT-BR / EN)
└── [arquivos Godot 4]        # Cenas (.tscn), scripts (.gd) e recursos do projeto
