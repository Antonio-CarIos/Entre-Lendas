# Encontro com o Saci — Task 2.20

`SaciCombatController` é `RefCounted`: recebe `Stage01State`, `InventorySystem` e `SaciEncounterData`, sem acessar árvore, input ou Autoloads. A cena `saci_turn_combat.tscn` apresenta os resultados por `SaciBattleEntry`, usando a HUD de diálogo existente.

## Contrato

- `acknowledge_opening()` libera o primeiro turno.
- `submit_action(id)` aceita uma ação por turno, publica o bloqueio antes de mutar os valores e expõe `text_ids`, `message` e `cue`.
- `acknowledge_action()` entrega à resposta do Saci ou à confirmação de resolução.
- `acknowledge_response()` atualiza turnos improdutivos e volta ao jogador, ou oferece recuperação C.
- `confirm_resolution()` revalida preparação e recursos, confirma A/B uma vez ou muda para recuperação C. `cancel_resolution()` permite reconsiderar A/B.
- `retreat()`/`abort()` limpam reservas sem recolocar cópias na mochila: os objetos reservados nunca foram retirados.

Calma e ganhos únicos ficam no controlador; valores ajustáveis estão em `saci_encounter.tres`. Os textos vêm do roteiro-fonte, copiados por `SaciBattleScript` somente com os trechos que as regras selecionaram, sem efeitos/condições de navegação repetidos. `source_paragraphs` é preservado. A fonte não é modificada.

Captura: `sieve` → `confront` ou `show_hat` → `bottle`. O gorro não é obrigatório. Ações de amizade válidas abandonam a contenção e liberam a reserva da peneira/garrafa; a captura precisa começar novamente. Oferecer cachimbo dá 40 de calma e reserva uma unidade; devolver gorro leva a 100, mas só `spare` (Agir → Propor amizade), com cachimbo possuído/oferecido e três pistas-base lidas, resolve amizade. Repetições não dão novos ganhos.

Reservas são IDs/quantidades locais ao encontro, sem inventário concorrente. Na confirmação, `Stage01State.resolve_ending` aceita o lote opcional de consumo: valida tudo, publica fase/resultado, remove o lote antes dos sinais e só então emite o resultado moral. `InventorySystem.consume_items` valida todas as quantidades antes de alterar qualquer uma. Observadores nunca veem metade do lote; confirmação reentrante é bloqueada. Novo Jogo durante notificações cancela a publicação restante do encontro antigo. O registro moral continua exclusivamente no caminho existente `Stage01State.ending_resolved → WorldState`.

O Final C só ocorre após três turnos sem avanço quando ambas as preparações estão ausentes; avanço real reinicia o contador. Com captura OU amizade disponível, a luta não força C por demora. C preserva objetos/pistas e abre retorno à cidade; recuar voluntariamente volta à praça para continuar investigando.

## Apresentação e arte

A revisão de 24/11/2026 usa **Agir**, **Item** e **Confrontar**, por teclado e ID, com foco visível. Agir reúne piada, brincadeira, origem, elogio, ofertas possuídas de cachimbo/gorro e **Propor amizade**. Esta última pode ser tentada desde o início, sem bloqueio visual: se ainda não houver confiança/preparação, o Saci responde por texto. As regras de investigação e consumo permanecem. Item reúne instrumentos de captura. A grade de Agir usa três colunas, incluindo Voltar, sem ultrapassar 640×360.

Calma, contenção, turnos e requisitos numéricos são internos; não há painel de depuração ou medidor. As falas explicam aproximação, repetição, hesitação e prontidão para amizade. A travessura altera a ordem visual por um turno, conservando a ação selecionada. Falas esverdeadas são opcionais e respeitam efeitos reduzidos; o antigo tremor geométrico do quadrado foi removido. Não há HP, Game Over, timing, arraste ou esquiva obrigatória. A mochila de exploração não abre por baixo do encontro.

`SaciBattleArt` carrega os PNGs fornecidos em `battle/`: idle (8), attack (13), hurt (9) e laugh (9, pasta laughing), a 8 FPS. `saci_battle_frames.tres` usa os arquivos em ordem numérica com margens de AtlasTexture para um canvas comum 160×160, sem recortar ou reamostrar. Idle tem loop; as reações tocam uma vez e retornam a idle. As ações amigáveis emitem `laugh`, ligado aos nove PNGs de `battle/laughing/`: piada, brincadeira, origem, elogio, ofertas de cachimbo/gorro, repetições e aceitação da amizade. A risada toca uma vez e retorna a idle. Respostas/travessuras emitem attack; captura emite hurt. O quadrado fica oculto com arte válida e permanece apenas como fallback técnico.

O GIF fornecido foi convertido sem perda em atlas: 30 quadros 640×360, 100 ms por quadro, loop de 3 s. `saci_background_frames.tres` alimenta AnimatedSprite2D; o fundo cobre o viewport preservando proporção. Efeitos reduzidos congelam o fundo no primeiro quadro, sem alterar regras ou reações. [Origem, conversão e integridade](../../assets/art/backgrounds/stage_01/README.md).

A Task 2.21 integrou os epílogos: A/B oferecem Ver desfecho e abrem saci_epilogue.tscn; C permite retomar investigação. O controlador só resolve uma vez; a leitura/encerramento não reaplicam consumo ou moral. Contrato: [core/endings/README.md](../endings/README.md). Save/pausa e revisão gráfica/sonora nativa continuam em 2.22/2.23.

Teste específico: `tests/test_stage_01_saci_combat_and_endings.gd` (50 casos), incluindo as três rotas por teclado, receitas/ganhos/consumo, mudanças de intenção, confirmação, cancelamento, reentrada, Novo Jogo, seleção embaralhada, arte substituível e geometria/paginação da UI. Detalhes para jogar: [SACI_TURN_COMBAT.md](../../stages/stage_01_saci/SACI_TURN_COMBAT.md).

**Validação histórica da Task 2.20:** **453/453 testes**, 29 scripts e 17.529 asserts, sem erros ou warnings de execução. Godot 4.7.2 / GUT 9.6.1 headless.


**Validação da revisão:** 485/485 testes do projeto, 30 scripts e 18.014 asserts, sem erros ou warnings de execução; 49/49 do combate e 92/92 direcionados (combate/diálogo/acesso). Godot 4.7.2 / GUT 9.6.1 headless. Sintaxe pura aprovada; pixels do GIF e preservação de mapas/configuração/fontes verificados. Logs: /tmp/entre_lendas_battle_art/.

A prévia gráfica não pôde ser executada: o ambiente não tem acesso ao display X11/Wayland. O aceite visual/sonoro nativo da Task 2.23 permanece aberto.


**Integração da risada:** nove PNGs de battle/laughing ligados ao clipe laugh a 8 FPS, sem loop, com retorno a idle. Validação: 74/74 testes direcionados (50 combate e 24 epílogos), 1.059 asserts, sem erros ou warnings de execução. Cobertura de todas as ações amigáveis, repetição, aceitação/celebração da amizade e retorno à pose padrão. Logs: /tmp/entre_lendas_saci_laughing/.
