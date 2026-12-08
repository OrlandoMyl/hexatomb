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

**HexaTomb** é um RPG tático com fila de ações, atmosfera sombria minimalista e estética *pixel art* / *dark sci-fi*[cite: 2]. O projeto funciona como um recorte enxuto e repetível (ambientado na cripta hexadecimal) dentro do universo maior **Hecatomb**[cite: 2].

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
* **Ilusão 2.5D e Navegação:** viewport `640×360`, filtro `Nearest`, ordenação espacial por pés (`Y-Sort`) e movimentação via `NavigationAgent2D` / `A*
