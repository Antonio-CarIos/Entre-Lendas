# Epílogos e conclusão — Task 2.21

Depois de confirmar captura ou amizade, escolha **Ver desfecho** na batalha. O fade leva a `saci_epilogue.tscn`, uma cena herdada da praça/ladeira atual. Nenhum mapa foi redesenhado.

- **A/Captura:** peneira, garrafa preenchida/rolha, texto de Pop e garrafa pesada; rua/casa em ordem, desenhos desbotados, paleta com saturação controlada e silêncio. A frase “Você sabia o que ele era. Foi assim mesmo?” aparece com quatro ou mais pistas-base lidas.
- **B/Amizade:** falas conforme cachimbo oferecido, gorro devolvido, empatia e Gorro/Bambu/Redemoinho pintado. Promessa de arrumar, Saci/redemoinho virando pétalas e flores no mural; a pintura central permanece. As chamadas sonoras usam o serviço existente, com arquivos finais ainda pendentes no catálogo.
- **C/Incompleto:** retorno à investigação, casa quase organizada e relógio invertido. Itens/pistas e pendências permanecem; garrafa não coletada e escada do quarto continuam acessíveis. Não abre créditos nem registra resultado moral definitivo.

**E/Enter** revela ou avança cada página. A protagonista fica parada durante a sequência. Depois de confirmar todo o texto, aparece **Fase do Saci concluída**, com **Voltar ao menu**, **Novo Jogo** e **Créditos**, navegáveis pelas setas. Nos créditos, ↑/↓ rolam e E/Esc retornam. Tab não abre inventário por trás da conclusão. Não há botão para uma Fase 2 inexistente.

Sair/recarregar durante o epílogo retoma o último trecho incompleto; não repete consumo de objetos ou mudança moral. Voltar ao menu preserva o resultado da sessão; Novo Jogo usa a introdução original e limpa a partida anterior sob o fade. Ao executar esta cena com F6 sem um desfecho válido, ela oferece retorno à cidade/menu e não inventa um final.

As representações detalhadas da batalha continuam aguardando os assets descritos em [BATTLE_ART_BRIEF.md](../../assets/art/characters/folklore/saci/BATTLE_ART_BRIEF.md). A cena de epílogo usa a arte original de exploração e composições nativas, sem gerar/alterar PNGs. Revisão gráfica e sonora final permanece na Task 2.23.

```bash
godot --headless --path . -s addons/gut/gut_cmdln.gd -gtest=res://tests/test_stage_01_epilogues.gd -gexit
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

A validação inclui 24 testes novos e preservação por hashes de todos os mapas/cenas existentes e `project.godot`. Metadados ausentes do roteiro foram restaurados sem modificar falas/escolhas. Arquitetura e limitações: [core/endings/README.md](../../core/endings/README.md). Próxima: **Task 2.22 — pausa, checkpoints e save/load**.

**Validação completa da Task 2.21:** **477/477 testes**, 30 scripts e 17.743 asserts, sem erros ou warnings de execução. Godot 4.7.2 / GUT 9.6.1 headless.
