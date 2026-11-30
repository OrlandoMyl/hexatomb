---
layout: null
title: "HexaTomb — Daily struggling of Hexatomb's Dev"
description: "HexaTomb — RPG tático com fila de ações, em desenvolvimento na Godot. Devlog aberto por Orlando Myl / Orlando Berserker."
---

<!DOCTYPE html>
<html lang="pt-BR">
<head>
<meta charset="UTF-8" />
<meta name="viewport" content="width=device-width, initial-scale=1" />
<title>HexaTomb — Daily struggling of Hexatomb's Dev</title>
<meta name="description" content="HexaTomb — RPG tático com fila de ações, em desenvolvimento na Godot. Devlog aberto por Orlando Myl / Orlando Berserker." />
<meta name="theme-color" content="#0a0b0d" />

<!-- Open Graph -->
<meta property="og:title" content="HexaTomb — Daily struggling of Hexatomb's Dev" />
<meta property="og:description" content="RPG tático & fila de ações em desenvolvimento na Godot. Bastidores reais, sem maquiagem." />
<meta property="og:type" content="website" />

<style>
  /* ============================================================
     Tokens
     ============================================================ */
  :root {
    --bg:            #0a0b0d;
    --bg-elev:       #101318;
    --surface:       #131720;
    --border:        #242a34;
    --border-soft:   #1a1f27;

    --text:          #e7e4dc;
    --text-dim:      #9b9ba4;
    --text-muted:    #6b6c75;

    --accent:        #c9b48a;
    --accent-bright: #e6d3a8;
    --accent-ink:    #14110a;

    --font-sans: ui-sans-serif, system-ui, -apple-system, "Segoe UI", Roboto,
                 "Helvetica Neue", Arial, sans-serif;
    --font-mono: ui-monospace, "SFMono-Regular", "JetBrains Mono", Menlo,
                 Consolas, monospace;
    --font-display: "Iowan Old Style", "Palatino Linotype", Palatino,
                    "Book Antiqua", Georgia, "Times New Roman", serif;

    --wrap: 1080px;
    --radius: 12px;
  }

  /* ============================================================
     Base
     ============================================================ */
  *, *::before, *::after { box-sizing: border-box; }

  html { scroll-behavior: smooth; }

  body {
    margin: 0;
    background: var(--bg);
    color: var(--text);
    font-family: var(--font-sans);
    line-height: 1.65;
    -webkit-font-smoothing: antialiased;
    text-rendering: optimizeLegibility;
    overflow-x: hidden;
  }

  /* Vinheta atmosférica global */
  body::before {
    content: "";
    position: fixed;
    inset: 0;
    background: radial-gradient(1100px 700px at 50% -12%,
                rgba(201, 180, 138, 0.055), transparent 62%);
    pointer-events: none;
    z-index: -1;
  }

  a { color: inherit; }

  img, svg { display: block; max-width: 100%; }

  .wrap {
    width: 100%;
    max-width: var(--wrap);
    margin-inline: auto;
    padding-inline: clamp(1.1rem, 4vw, 2rem);
  }

  .section { padding-block: clamp(3rem, 7vw, 5.5rem); }

  /* Título de seção */
  .section-head { margin-bottom: clamp(1.4rem, 3vw, 2.2rem); }

  .eyebrow {
    display: inline-block;
    font-family: var(--font-mono);
    font-size: 0.7rem;
    letter-spacing: 0.22em;
    text-transform: uppercase;
    color: var(--accent);
    margin-bottom: 0.7rem;
  }

  .section-head h2 {
    font-family: var(--font-display);
    font-weight: 400;
    font-size: clamp(1.5rem, 3.6vw, 2.1rem);
    letter-spacing: 0.015em;
    margin: 0 0 0.45rem;
  }

  .section-head p {
    margin: 0;
    color: var(--text-dim);
    font-size: 0.95rem;
    max-width: 52ch;
  }

  /* ============================================================
     Header
     ============================================================ */
  .site-header {
    position: sticky;
    top: 0;
    z-index: 50;
    background: rgba(10, 11, 13, 0.72);
    backdrop-filter: blur(14px);
    -webkit-backdrop-filter: blur(14px);
    border-bottom: 1px solid var(--border-soft);
  }

  .header-inner {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 1rem;
    height: 62px;
  }

  .brand {
    font-family: var(--font-mono);
    font-size: 0.9rem;
    letter-spacing: 0.28em;
    text-transform: uppercase;
    text-decoration: none;
    color: var(--text);
    white-space: nowrap;
  }
  .brand span { color: var(--accent); }

  .nav {
    display: flex;
    align-items: center;
    gap: 1.6rem;
  }

  .nav a {
    font-family: var(--font-mono);
    font-size: 0.76rem;
    letter-spacing: 0.12em;
    text-transform: uppercase;
    text-decoration: none;
    color: var(--text-dim);
    transition: color 0.18s ease;
  }
  .nav a:hover { color: var(--accent-bright); }

  .lang {
    display: inline-flex;
    gap: 2px;
    padding: 3px;
    border: 1px solid var(--border-soft);
    border-radius: 9px;
    background: rgba(255, 255, 255, 0.015);
  }

  .lang button {
    appearance: none;
    border: 0;
    background: none;
    cursor: pointer;
    padding: 0.32rem 0.6rem;
    border-radius: 6px;
    color: var(--text-muted);
    font-family: var(--font-mono);
    font-size: 0.72rem;
    letter-spacing: 0.06em;
    transition: background 0.18s ease, color 0.18s ease;
  }
  .lang button:hover { color: var(--text); }
  .lang button.is-active {
    background: var(--accent);
    color: var(--accent-ink);
    font-weight: 600;
  }

  @media (max-width: 720px) {
    .nav { display: none; }
  }

  /* ============================================================
     Hero
     ============================================================ */
  .hero { padding-top: clamp(1.6rem, 4vw, 2.6rem); }

  .banner {
    position: relative;
    isolation: isolate;
    display: grid;
    place-items: center;
    aspect-ratio: 4 / 1;
    min-height: 250px;
    border: 1px solid var(--border);
    border-radius: 16px;
    overflow: hidden;
    text-align: center;
    background:
      radial-gradient(95% 170% at 50% -35%, rgba(201, 180, 138, 0.14), transparent 58%),
      radial-gradient(70% 110% at 50% 130%, rgba(70, 100, 130, 0.07), transparent 60%),
      linear-gradient(180deg, #0e1015 0%, #0a0b0d 100%);
  }

  /* Grão sutil */
  .banner::before {
    content: "";
    position: absolute;
    inset: 0;
    z-index: -1;
    opacity: 0.035;
    background-image: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='140' height='140'%3E%3Cfilter id='n'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='0.85' numOctaves='2' stitchTiles='stitch'/%3E%3C/filter%3E%3Crect width='100%25' height='100%25' filter='url(%23n)'/%3E%3C/svg%3E");
  }

  /* Vinheta interna */
  .banner::after {
    content: "";
    position: absolute;
    inset: 0;
    z-index: -1;
    background: radial-gradient(120% 120% at 50% 50%,
                transparent 55%, rgba(0, 0, 0, 0.55) 100%);
  }

  .banner-hex {
    position: absolute;
    z-index: -1;
    width: min(72%, 420px);
    color: var(--accent);
    opacity: 0.09;
    pointer-events: none;
  }

  .banner-content { padding: 1.5rem; }

  .banner .eyebrow {
    margin-bottom: 1rem;
    opacity: 0.85;
  }

  .title {
    margin: 0;
    font-family: var(--font-display);
    font-weight: 400;
    font-size: clamp(2.2rem, 8vw, 4.4rem);
    line-height: 1;
    letter-spacing: 0.07em;
    text-transform: uppercase;
    text-shadow: 0 0 48px rgba(201, 180, 138, 0.28);
  }

  .tagline {
    margin: 0.85rem 0 0;
    font-family: var(--font-mono);
    font-size: clamp(0.66rem, 1.5vw, 0.8rem);
    letter-spacing: 0.2em;
    text-transform: uppercase;
    color: var(--text-dim);
  }

  @media (max-width: 640px) {
    .banner { aspect-ratio: 16 / 10; min-height: 210px; }
  }

  /* Resumo + CTAs */
  .lede {
    max-width: 62ch;
    margin: clamp(1.6rem, 3.5vw, 2.2rem) auto 0;
    text-align: center;
    color: var(--text-dim);
    font-size: clamp(0.95rem, 1.6vw, 1.05rem);
  }

  .cta-row {
    display: flex;
    flex-wrap: wrap;
    justify-content: center;
    gap: 0.75rem;
    margin-top: 1.7rem;
  }

  .btn {
    display: inline-flex;
    align-items: center;
    gap: 0.6em;
    padding: 0.78em 1.45em;
    border-radius: 10px;
    border: 1px solid var(--border);
    background: var(--surface);
    color: var(--text);
    text-decoration: none;
    font-family: var(--font-mono);
    font-size: 0.78rem;
    letter-spacing: 0.1em;
    text-transform: uppercase;
    transition: background 0.2s ease, border-color 0.2s ease, color 0.2s ease,
                transform 0.2s ease;
  }

  .btn:hover {
    border-color: var(--accent);
    color: var(--accent-bright);
    background: #171b23;
    transform: translateY(-1px);
  }

  .btn .arrow { transition: transform 0.2s ease; }
  .btn:hover .arrow { transform: translateX(3px); }

  .btn-primary {
    background: var(--accent);
    border-color: var(--accent);
    color: var(--accent-ink);
    font-weight: 600;
  }
  .btn-primary:hover {
    background: var(--accent-bright);
    border-color: var(--accent-bright);
    color: var(--accent-ink);
  }

  /* ============================================================
     Cards (Sobre / Loop)
     ============================================================ */
  .cards {
    display: grid;
    gap: 0.9rem;
    grid-template-columns: repeat(auto-fit, minmax(240px, 1fr));
  }

  .card {
    padding: 1.4rem 1.3rem;
    border: 1px solid var(--border-soft);
    border-radius: var(--radius);
    background: linear-gradient(180deg, var(--surface), #10131a);
    transition: border-color 0.2s ease, transform 0.2s ease;
  }
  .card:hover {
    border-color: var(--border);
    transform: translateY(-2px);
  }

  .card h3 {
    margin: 0 0 0.55rem;
    font-family: var(--font-mono);
    font-size: 0.76rem;
    font-weight: 600;
    letter-spacing: 0.14em;
    text-transform: uppercase;
    color: var(--accent);
  }

  .card p {
    margin: 0;
    color: var(--text-dim);
    font-size: 0.93rem;
  }

  /* ============================================================
     Devlog / Marcos
     ============================================================ */
  .milestones {
    list-style: none;
    margin: 0;
    padding: 0;
    display: grid;
    gap: 0.6rem;
  }

  .milestone {
    display: flex;
    align-items: center;
    gap: 1rem;
    padding: 1rem 1.15rem;
    border: 1px solid var(--border-soft);
    border-radius: 10px;
    background: var(--surface);
    text-decoration: none;
    color: var(--text);
    transition: border-color 0.2s ease, background 0.2s ease;
  }
  .milestone:hover {
    border-color: var(--border);
    background: #151922;
  }

  .milestone .ver {
    font-family: var(--font-mono);
    font-size: 0.78rem;
    color: var(--accent);
    white-space: nowrap;
  }

  .milestone .desc {
    flex: 1;
    font-size: 0.93rem;
    color: var(--text-dim);
  }

  .milestone .arrow {
    color: var(--text-muted);
    transition: transform 0.2s ease, color 0.2s ease;
  }
  .milestone:hover .arrow {
    transform: translateX(3px);
    color: var(--accent);
  }

  .all-notes {
    display: inline-flex;
    align-items: center;
    gap: 0.5em;
    margin-top: 1.4rem;
    font-family: var(--font-mono);
    font-size: 0.78rem;
    letter-spacing: 0.1em;
    text-transform: uppercase;
    text-decoration: none;
    color: var(--text-dim);
    transition: color 0.2s ease;
  }
  .all-notes:hover { color: var(--accent-bright); }

  /* ============================================================
     Criador & Canais
     ============================================================ */
  .creator-name {
    font-family: var(--font-display);
    font-size: clamp(1.25rem, 3vw, 1.6rem);
    margin: 0 0 0.3rem;
    letter-spacing: 0.01em;
  }

  .creator-role {
    margin: 0 0 1.6rem;
    color: var(--text-dim);
    font-size: 0.95rem;
  }

  .links {
    display: grid;
    gap: 0.6rem;
    grid-template-columns: repeat(auto-fit, minmax(180px, 1fr));
  }

  .link {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 0.8rem;
    padding: 0.8rem 1rem;
    border: 1px solid var(--border-soft);
    border-radius: 10px;
    text-decoration: none;
    color: var(--text-dim);
    font-family: var(--font-mono);
    font-size: 0.78rem;
    letter-spacing: 0.05em;
    transition: border-color 0.2s ease, color 0.2s ease, background 0.2s ease;
  }
  .link:hover {
    border-color: var(--accent);
    color: var(--accent-bright);
    background: rgba(201, 180, 138, 0.04);
  }
  .link .ext { opacity: 0.55; }

  /* ============================================================
     Footer
     ============================================================ */
  .site-footer {
    border-top: 1px solid var(--border-soft);
    padding-block: 2rem;
    margin-top: clamp(2rem, 5vw, 4rem);
  }

  .footer-inner {
    display: flex;
    flex-wrap: wrap;
    align-items: center;
    justify-content: space-between;
    gap: 0.6rem;
    font-family: var(--font-mono);
    font-size: 0.72rem;
    letter-spacing: 0.08em;
    text-transform: uppercase;
    color: var(--text-muted);
  }
  .footer-inner .dot { color: var(--accent); }

  /* Foco acessível */
  :focus-visible {
    outline: 2px solid var(--accent);
    outline-offset: 3px;
    border-radius: 4px;
  }

  /* Respeita preferência por menos movimento */
  @media (prefers-reduced-motion: reduce) {
    *, *::before, *::after {
      animation: none !important;
      transition: none !important;
      scroll-behavior: auto !important;
    }
  }
</style>
</head>

<body>
  <!-- ======================= HEADER ======================= -->
  <header class="site-header">
    <div class="wrap header-inner">
      <a class="brand" href="#top">Hexa<span>Tomb</span></a>

      <nav class="nav" aria-label="Navegação principal">
        <a href="#top" data-i18n="nav.home">Início</a>
        <a href="#devlog" data-i18n="nav.devlog">Devlog</a>
        <a href="#about" data-i18n="nav.about">Sobre</a>
        <a href="https://github.com/OrlandoMyl/hexatomb" target="_blank" rel="noopener">GitHub</a>
      </nav>

      <div class="lang" role="group" aria-label="Idioma / Language">
        <button type="button" data-lang="pt" aria-pressed="true">PT</button>
        <button type="button" data-lang="en" aria-pressed="false">EN</button>
      </div>
    </div>
  </header>

  <!-- ======================= HERO ======================= -->
  <main id="top">
    <section class="hero wrap">
      <div class="banner">
        <svg class="banner-hex" viewBox="0 0 100 100" aria-hidden="true">
          <polygon points="50,4 91,27 91,73 50,96 9,73 9,27"
                   fill="none" stroke="currentColor" stroke-width="0.6" />
          <polygon points="50,20 75,34 75,62 50,76 25,62 25,34"
                   fill="none" stroke="currentColor" stroke-width="0.4" />
        </svg>

        <div class="banner-content">
          <span class="eyebrow" data-i18n="hero.eyebrow">Em desenvolvimento · Godot</span>
          <h1 class="title">HexaTomb</h1>
          <p class="tagline">Daily struggling of Hexatomb's Dev</p>
        </div>
      </div>

      <p class="lede" data-i18n="hero.summary">
        RPG tático com fila de ações, em desenvolvimento na Godot. Bastidores reais,
        protótipos e evolução contínua — sem maquiagem.
      </p>

      <div class="cta-row">
        <a class="btn btn-primary"
           href="/hexatomb/blog/">
          <span data-i18n="cta.devlog">Ler o Devlog</span>
          <span class="arrow" aria-hidden="true">→</span>
        </a>
        <a class="btn" href="https://github.com/OrlandoMyl/hexatomb"
           target="_blank" rel="noopener">
          <span data-i18n="cta.github">Ver no GitHub</span>
          <span class="arrow" aria-hidden="true">↗</span>
        </a>
      </div>
    </section>

    <!-- ======================= SOBRE / LOOP ======================= -->
    <section class="section wrap" id="about">
      <div class="section-head">
        <span class="eyebrow" data-i18n="about.eyebrow">Sobre o projeto</span>
        <h2 data-i18n="about.heading">O que está sendo construído</h2>
        <p data-i18n="about.sub">Um registro honesto do jogo e do processo.</p>
      </div>

      <div class="cards">
        <article class="card">
          <h3 data-i18n="about.c1.title">O jogo</h3>
          <p data-i18n="about.c1.text">
            RPG tático com fila de ações, atmosfera sombria minimalista e
            estética pixel-art / dark sci-fi.
          </p>
        </article>

        <article class="card">
          <h3 data-i18n="about.c2.title">O loop</h3>
          <p data-i18n="about.c2.text">
            Planejamento tático, decisão e execução em turnos — cada escolha
            entra na fila e é posta à prova.
          </p>
        </article>

        <article class="card">
          <h3 data-i18n="about.c3.title">Em construção</h3>
          <p data-i18n="about.c3.text">
            MVP em desenvolvimento na Godot Engine. HUD, fila de ações e
            iteração constante no código e na interface.
          </p>
        </article>
      </div>
    </section>

    <!-- ======================= DEVLOG ======================= -->
    <section class="section wrap" id="devlog">
      <div class="section-head">
        <span class="eyebrow" data-i18n="devlog.eyebrow">Devlog</span>
        <h2 data-i18n="devlog.heading">Últimos marcos</h2>
        <p data-i18n="devlog.sub">Notas abertas do desenvolvimento.</p>
      </div>

      <ol class="milestones">
        <li>
          <a class="milestone"
             href="/hexatomb/blog/">
            <span class="ver">v0.0.0.4</span>
            <span class="desc" data-i18n="devlog.m1">
              Ajustes de HUD, fila de ações e polimento técnico
            </span>
            <span class="arrow" aria-hidden="true">→</span>
          </a>
        </li>
        <li>
          <a class="milestone"
             href="/hexatomb/blog/">
            <span class="ver">v0.0</span>
            <span class="desc" data-i18n="devlog.m2">Abertura do Devlog</span>
            <span class="arrow" aria-hidden="true">→</span>
          </a>
        </li>
      </ol>

      <a class="all-notes" href="/hexatomb/blog/">
        <span data-i18n="devlog.all">Ver todas as notas</span>
        <span aria-hidden="true">→</span>
      </a>
    </section>

    <!-- ======================= CRIADOR & LINKS ======================= -->
    <section class="section wrap" id="creator">
      <div class="section-head">
        <span class="eyebrow" data-i18n="creator.eyebrow">Criador &amp; Canais</span>
        <h2 class="creator-name">Orlando Myl · Orlando Berserker</h2>
        <p class="creator-role" data-i18n="creator.role">
          Autor, artista e desenvolvedor por trás do HexaTomb.
        </p>
      </div>

      <div class="links">
        <a class="link" href="/hexatomb/blog/">
          <span data-i18n="link.devlog">Devlog</span>
          <span class="ext" aria-hidden="true">↗</span>
        </a>
        <a class="link" href="https://github.com/OrlandoMyl/hexatomb"
           target="_blank" rel="noopener">
          <span>GitHub</span>
          <span class="ext" aria-hidden="true">↗</span>
        </a>
        <a class="link" href="https://www.youtube.com/@orlandomyl"
           target="_blank" rel="noopener">
          <span>YouTube</span>
          <span class="ext" aria-hidden="true">↗</span>
        </a>
        <a class="link" href="https://www.instagram.com/orlando.berserker"
           target="_blank" rel="noopener">
          <span>Instagram</span>
          <span class="ext" aria-hidden="true">↗</span>
        </a>
        <a class="link" href="https://twitter.com/mylhause"
           target="_blank" rel="noopener">
          <span>Twitter / X</span>
          <span class="ext" aria-hidden="true">↗</span>
        </a>
        <a class="link" href="https://discord.com/users/mylhause"
           target="_blank" rel="noopener">
          <span>Discord · mylhause</span>
          <span class="ext" aria-hidden="true">↗</span>
        </a>
        <a class="link" href="https://wa.me/5574988545868"
           target="_blank" rel="noopener">
          <span>WhatsApp</span>
          <span class="ext" aria-hidden="true">↗</span>
        </a>
      </div>
    </section>
  </main>

  <!-- ======================= FOOTER ======================= -->
  <footer class="site-footer">
    <div class="wrap footer-inner">
      <span>© <span id="year">2026</span> HexaTomb</span>
      <span><span class="dot">◆</span> <span data-i18n="footer.note">Feito com Godot. Em constante iteração.</span></span>
    </div>
  </footer>

  <!-- ======================= i18n ======================= -->
  <script>
    const translations = {
      pt: {
        "nav.home": "Início",
        "nav.devlog": "Devlog",
        "nav.about": "Sobre",

        "hero.eyebrow": "Em desenvolvimento · Godot",
        "hero.summary":
          "RPG tático com fila de ações, em desenvolvimento na Godot. Bastidores reais, protótipos e evolução contínua — sem maquiagem.",

        "cta.devlog": "Ler o Devlog",
        "cta.github": "Ver no GitHub",

        "about.eyebrow": "Sobre o projeto",
        "about.heading": "O que está sendo construído",
        "about.sub": "Um registro honesto do jogo e do processo.",
        "about.c1.title": "O jogo",
        "about.c1.text":
          "RPG tático com fila de ações, atmosfera sombria minimalista e estética pixel-art / dark sci-fi.",
        "about.c2.title": "O loop",
        "about.c2.text":
          "Planejamento tático, decisão e execução em turnos — cada escolha entra na fila e é posta à prova.",
        "about.c3.title": "Em construção",
        "about.c3.text":
          "MVP em desenvolvimento na Godot Engine. HUD, fila de ações e iteração constante no código e na interface.",

        "devlog.eyebrow": "Devlog",
        "devlog.heading": "Últimos marcos",
        "devlog.sub": "Notas abertas do desenvolvimento.",
        "devlog.m1": "Ajustes de HUD, fila de ações e polimento técnico",
        "devlog.m2": "Abertura do Devlog",
        "devlog.all": "Ver todas as notas",

        "creator.eyebrow": "Criador & Canais",
        "creator.role": "Autor, artista e desenvolvedor por trás do HexaTomb.",
        "link.devlog": "Devlog",

        "footer.note": "Feito com Godot. Em constante iteração."
      },

      en: {
        "nav.home": "Home",
        "nav.devlog": "Devlog",
        "nav.about": "About",

        "hero.eyebrow": "In development · Godot",
        "hero.summary":
          "A tactical RPG with an action queue, in development on Godot. Real behind-the-scenes, prototypes and continuous evolution — no makeup.",

        "cta.devlog": "Read the Devlog",
        "cta.github": "View on GitHub",

        "about.eyebrow": "About the project",
        "about.heading": "What is being built",
        "about.sub": "An honest record of the game and the process.",
        "about.c1.title": "The game",
        "about.c1.text":
          "A tactical RPG with an action queue, dark minimalist atmosphere and pixel-art / dark sci-fi aesthetics.",
        "about.c2.title": "The loop",
        "about.c2.text":
          "Tactical planning, decision and turn-based execution — every choice enters the queue and is put to the test.",
        "about.c3.title": "In the works",
        "about.c3.text":
          "MVP in development on Godot Engine. HUD, action queue and constant iteration in code and UI.",

        "devlog.eyebrow": "Devlog",
        "devlog.heading": "Latest milestones",
        "devlog.sub": "Open development notes.",
        "devlog.m1": "HUD adjustments, action queue and technical polish",
        "devlog.m2": "Devlog opening",
        "devlog.all": "See all notes",

        "creator.eyebrow": "Creator & Channels",
        "creator.role": "Author, artist and developer behind HexaTomb.",
        "link.devlog": "Devlog",

        "footer.note": "Made with Godot. Constantly iterating."
      }
    };

    (function () {
      const STORAGE_KEY = "hexatomb-lang";
      const buttons = document.querySelectorAll("[data-lang]");

      function applyLang(lang) {
        const dict = translations[lang] || translations.pt;

        document.documentElement.lang = lang === "pt" ? "pt-BR" : "en";

        document.querySelectorAll("[data-i18n]").forEach((el) => {
          const key = el.getAttribute("data-i18n");
          if (dict[key]) el.textContent = dict[key];
        });

        buttons.forEach((btn) => {
          const active = btn.dataset.lang === lang;
          btn.classList.toggle("is-active", active);
          btn.setAttribute("aria-pressed", String(active));
        });

        try { localStorage.setItem(STORAGE_KEY, lang); } catch (e) { /* noop */ }
      }

      buttons.forEach((btn) => {
        btn.addEventListener("click", () => applyLang(btn.dataset.lang));
      });

      let initial = "pt";
      try {
        const saved = localStorage.getItem(STORAGE_KEY);
        if (saved) {
          initial = saved;
        } else if (navigator.language && navigator.language.toLowerCase().startsWith("en")) {
          initial = "en";
        }
      } catch (e) { /* noop */ }

      applyLang(initial);

      const yearEl = document.getElementById("year");
      if (yearEl) yearEl.textContent = new Date().getFullYear();
    })();
  </script>
</body>
</html>