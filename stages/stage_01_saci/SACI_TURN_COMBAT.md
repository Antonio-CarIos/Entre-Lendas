# Batalha narrativa do Saci — Task 2.20

Pela rua norte, suba a ladeira até a narração do furacão. Avance mais um pouco e escolha **Sim, enfrentar**. O encontro usa `saci_turn_combat.tscn`, com os sprites frontais fornecidos e o fundo animado. Ao abrir a cena isolada com F6, é possível voltar à praça se a história ainda não chegou ao clímax.

## Teclado

- **Setas:** navegar, com foco visível; ↑/↓ percorrem linhas da grade.
- **E ou Enter:** revelar/avançar texto ou confirmar a opção focada. A mesma confirmação não executa duas ações.
- **Esc:** volta do submenu ou abre a pausa no menu principal.
- **Recuar:** opção no menu principal, ao lado de Agir, Item e Confrontar. A confirmação começa em **Continuar encontro**.
- **Tab:** não abre a mochila de exploração durante a batalha. Os objetos disponíveis aparecem em **Item**.

A pose idle do Saci já aparece na entrada da cena. O painel inferior pagina as falas com a fonte pixel existente. Opções sem requisito ficam cinza; acioná-las dá uma resposta narrativa sem consumir objeto nem avançar contenção. Agir e Item têm retorno. Agir reúne piada, brincadeira, origem, elogio e ofertas possuídas de cachimbo/gorro. Propor amizade fica em Agir, disponível para tentar desde o início; a resposta comunica se o Saci ainda não está pronto. Não há Poupar separado. Calma, contenção e turnos não aparecem na tela; avanço e prontidão são narrados. Recusar a resolução A/B permite reconsiderar.

## Mecânicas

| Ação | Efeito único por encontro |
| --- | --- |
| Piada/adivinha | +25 calma |
| Entrar na brincadeira | +25 |
| Contar a origem | +35; exige três pistas-base lidas |
| Elogiar travessuras | +15, ou +25 com mural pintado |
| Oferecer cachimbo | +40; reserva uma unidade |
| Devolver gorro | Calma 100; reserva uma unidade, sem dispensar os requisitos da amizade |

A resolução de **Agir → Propor amizade** exige calma 100, cachimbo possuído ou oferecido e três pistas-base lidas. Só cachimbo/gorro efetivamente oferecidos são consumidos ao confirmar amizade; os instrumentos de captura permanecem na mochila.

**Captura:** usar peneira com cruz → Segurar peneira **ou** Mostrar gorro → usar garrafa vazia. Os dois instrumentos só são consumidos ao confirmar o resultado. O gorro mostrado não é consumido. Conversar/oferecer algo abandona a contenção e libera a reserva da captura sem duplicar objetos.

O Saci responde com as três falas do roteiro e pode embaralhar o menu por um turno. A seleção acompanha o ID, não a posição, e a interface avisa a travessura. O texto esverdeado e a animação do fundo podem ser removidos em Opções/Efeitos reduzidos. O fundo fica estático; as reações do Saci continuam identificando as ações.

Sem preparação de captura nem amizade, três turnos sem avanço oferecem retorno investigativo C. Ganho real reinicia esse contador. Com qualquer rota preparada, é possível demorar ou recuar sem C forçado. Não há HP, Game Over obrigatório ou desafio de reflexo.

## Resultado e continuidade

A/B confirmam uma única vez a fase de epílogo e o resultado moral no serviço existente, com consumo atômico. Após confirmar, **Ver desfecho** abre a sequência guiada da Task 2.21, com epílogos, créditos e conclusão, sem repetir o consumo/resultado. Ver [SACI_ENDINGS.md](SACI_ENDINGS.md). C usa `incomplete_recovery` e retorna à cidade em `FromClimax`, conservando investigação e itens. Recuar voluntariamente usa `FromBattle` na praça, permitindo descer pela saída sul.

O Resource `core/combat/saci_battle_art.tres` integra idle (8 frames, loop), ataque (13), hurt (9) e risada (9), a 8 FPS, com reações pontuais e retorno a idle. Reações amigáveis usam `laugh`, com os PNGs reais de `battle/laughing/`: brincadeiras, origem, elogio, cachimbo, gorro e amizade aceita. A risada toca uma vez e retorna a idle. Os PNGs originais permanecem intactos, alinhados em canvas virtual 160×160. O GIF de 30 frames toca em loop a 10 FPS por atlas sem perda, cobrindo a tela. Briefing: [BATTLE_ART_BRIEF.md](../../assets/art/characters/folklore/saci/BATTLE_ART_BRIEF.md). APIs e garantias transacionais: [core/combat/README.md](../../core/combat/README.md).

## Validação

```bash
godot --headless --path . -s addons/gut/gut_cmdln.gd -gtest=res://tests/test_stage_01_saci_combat_and_endings.gd -gexit
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

50 testes específicos cobrem regras e fluxo real por teclado. A validação inclui texto medido contra a caixa real, inimigo acima do diálogo, botões no viewport, foco por ID, PNGs reais, animações pontuais, timing do fundo, efeitos reduzidos, Agir e fallback de clipes ausentes. Os mapas de exploração e `project.godot` permanecem idênticos ao snapshot. A regressão existente dos metadados do roteiro foi restaurada a partir da tabela de rastreabilidade e Resources do diário, preservando falas/escolhas. Revisão visual nativa/sonora final permanece em 2.23; nenhuma arte original ou gravação foi gerada; o atlas apenas converte o GIF recebido.

**Validação histórica da Task 2.20:** **453/453 testes**, 29 scripts e 17.529 asserts, sem erros ou warnings de execução. Godot 4.7.2 / GUT 9.6.1 headless.


**Validação da revisão:** 485/485 testes do projeto, 30 scripts e 18.014 asserts, sem erros ou warnings de execução; 49/49 do combate e 92/92 direcionados (combate/diálogo/acesso). Godot 4.7.2 / GUT 9.6.1 headless. Sintaxe pura aprovada; pixels do GIF e preservação de mapas/configuração/fontes verificados. Logs: /tmp/entre_lendas_battle_art/.

A prévia gráfica não pôde ser executada: o ambiente não tem acesso ao display X11/Wayland. O aceite visual/sonoro nativo da Task 2.23 permanece aberto.


**Integração da risada:** nove PNGs de battle/laughing ligados ao clipe laugh a 8 FPS, sem loop, com retorno a idle. Validação: 74/74 testes direcionados (50 combate e 24 epílogos), 1.059 asserts, sem erros ou warnings de execução. Cobertura de todas as ações amigáveis, repetição, aceitação/celebração da amizade e retorno à pose padrão. Logs: /tmp/entre_lendas_saci_laughing/.
