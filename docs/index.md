---
layout: default
title: "HexaTomb Devlog"
description: "Daily struggling of Hexatomb's Dev — PT-BR / EN"
---

# HexaTomb Devlog

*Daily struggling of Hexatomb's Dev — Bastidores, sistemas e evolução do projeto (PT-BR / EN).*

## Postagens recentes / Recent Posts

<ul>
  {% for post in site.posts %}
    <li>
      <strong>{{ post.date | date: "%Y-%m-%d" }}</strong> —
      <a href="{{ post.url | relative_url }}">{{ post.title }}</a>
      {% if post.excerpt and post.excerpt != "" %}
        <div>{{ post.excerpt }}</div>
      {% endif %}
    </li>
  {% endfor %}
</ul>