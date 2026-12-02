# Sprint 02 — Fase 1 completa: O Saci-Pererê

> Revisão de 19/11/2026. Escopo: entregar a **fase do Saci jogável do menu aos epílogos e créditos**, aproveitando a introdução da colega e os mapas existentes. As Fases 2–4 continuam no backlog geral; esta sprint não implementa a antologia inteira.
>
> Fonte narrativa: `Fase 1 - Saci.odt`, lido integralmente. Referências complementares: `.agents/context/07_stage_01_saci_design.md`, `stages/stage_01_saci/README.md` e `stages/stage_01_saci/SANTA_TERESA.md`. As decisões desta revisão resolvem as divergências indicadas abaixo; orientações mais recentes do usuário prevalecem.

## Como executar esta sprint

- Execute **uma Task por pedido**, respeitando as dependências. Um pedido para revisar o planejamento não autoriza começar todas as implementações.
- Antes de implementar, leia `.agents/AGENTS.md`, `02_architecture.md`, `03_physics_and_layers.md`, `04_engine_guidelines.md`, `07_stage_01_saci_design.md` e as skills pertinentes ao trabalho. Para arte, consulte `05_art_direction.md` e a skill de assets; para combate, `build_turn_based_combat.md`; para testes, `write_tests.md`.
- Preserve a pintura manual, colisões válidas, props, pivôs, Y-Sort, spawns, UIDs e transições existentes. Não reconstrua os mapas para executar tarefas narrativas. Compare o estado antes/depois; o Git contém trabalho local ainda não consolidado.
- Mantenha GDScript 2.0 explicitamente tipado, `TileMapLayer`, lógica pura testável e conteúdo narrativo em Resources. Reutilize `WorldState.inventory`, `SceneTransition`, Player, HUD e componentes existentes; não crie gerenciadores concorrentes.
- Marque `[x]` somente o que foi implementado e validado. A existência de uma cena, sprite ou método não comprova a conclusão narrativa de uma Task. Registre pendências de arte/áudio com caminho e requisito, sem declarar a entrega final concluída com placeholders.
- IDs anteriores foram redistribuídos: antiga 2.1 → 2.2/2.5/2.18; 2.2 → 2.4; 2.3 → 2.8–2.12; 2.4 → 2.7/2.13–2.19; 2.5 → 2.19–2.21. Use os novos títulos ao solicitar trabalho.

## Auditoria da base existente

| Já existe e deve ser aproveitado | Lacuna real |
| --- | --- |
| Player top-down, inventário por teclado, Examinar/Ler/Combinar, receita fita + peneira, seis itens narrativos e duas páginas genéricas `.tres` | Diário de investigação, flags da fase, condições narrativas e entrega correta dos itens ainda precisam de integração. |
| Térreo, quarto, quintal, cidade, portas/escadas com fade e persistência de coleta na sessão | Estados organizado/caótico completos, roteiro e epílogos ainda não estão implementados. Existem grupos de estado vazios e coletáveis de teste. |
| Cidade atual de 1024 × 576, marcadores dos POIs, luz de fim de tarde e luz dessaturada | Ladeira/terraço integrados em saci_climax.tscn na Task 2.19, com visita limpa e investigação caótica; regras de turnos e finais continuam em 2.20–2.21. |
| Quitandeira em `idle_down` com conversa por E; varal, cavalo e galinhas no quintal | A conversa atual não entrega a peneira por condição; os puzzles e pistas ainda não estão ligados ao diário. |
| `scene_01_book_intro.tscn/.gd`, shaders e arte em `assets/art/ui/stage_01/book_intro/` | A sequência atual aceita clique, contém só uma imagem de livro configurada e não configura `proxima_cena`; pode terminar em tela preta. |
| `scene_02_santa_teresa_placeholder.tscn` | É um Node2D vazio, não uma segunda cutscene pronta. Não usar como destino final nem inventar cenas da colega inexistentes. |
| `assets/art/menu/menu_cover.jpeg` | Ainda não existe menu principal; `project.godot` inicia no quarto para edição. |
| Testes GUT de estado, Player, inventário, navegação, câmera e animais | Faltam testes da progressão completa, diálogos, diário, batalha, finais e retomada. |

Nos commits `Atualizando projeto` e `Cena 1`, o conteúdo de introdução foi integrado e organizado em `stage_01_saci` e `ui/stage_01/book_intro`. Preserve essa arte, os shaders e a composição; complete a sequência existente. Os nomes procurados pelo script (`livro - abrindo.png`, `livro - aberto completo.png`, `livro - virando.png`, `livro - virando 2.png`, `livro - desmanche.png`) não correspondem a PNGs presentes nessa pasta nesta auditoria. Arquivos `.import` não substituem imagens originais.

## Decisões de adaptação e continuidade

1. **RPG narrativo top-down:** movimento em quatro direções, interação por E, menus e escolhas pelo teclado, combate por turnos. Descartar primeira pessoa/raycast como controle principal, parkour, salto/plataformas, barra de Aproximação, esquiva obrigatória de projéteis na exploração, captura por timing/força e arrastar garrafa com mouse. A tensão virá do diálogo, som, investigação e decisões.
2. **Fluxo de abertura:** Menu → Novo Jogo → introdução do livro da colega → Santa Teresa ao entardecer → casa organizada → libertação/conversa → redemoinho/desmaio → casa caótica → investigação livre → ladeira/terraço → batalha → epílogo → créditos/menu. Não começar diretamente no quarto nem no placeholder.
3. **Mapas atuais prevalecem:** o ODT e o design antigo descrevem outra planta, incluindo coordenadas 1920 × 2240. Use os marcadores reais da cidade 1024 × 576 e os mapas de térreo/quarto/quintal já editados. Varal e cavalo ficam no quintal; a mureta e o portão removidos diante da casa na cidade não devem voltar. Adapte o texto que menciona esse portão.
4. **Clímax separado:** conectar a saída norte da cidade a uma nova cena de ladeira/terraço, preservando o mapa compacto. O marcador `WhirlwindBossSpawn` fora da área atual é só uma reserva, não uma arena funcional.
5. **Mural:** são seis quadros, apesar do título antigo dizer três. Deduplicar a fala repetida da quitandeira. O varal enumera cinco grupos, apesar de anunciar seis: usar meias, camisa, vestido, bilhete e conjunto dos sete gorros; lençol pode completar a decoração com descrição, sem inventar um sexto requisito de progresso.
6. **Itens e ordem:** inventário inicial vazio; retirar os coletáveis de teste da distribuição final. Garrafa vazia só após abrir a garrafa; fita na porteira do quintal; peneira somente da quitandeira; gorro somente no puzzle. Cachimbo na casa OU no banco, com identidade lógica única, sem duplicação. Sem limite rígido de 3–5 slots que descarte itens essenciais.
7. **Diário:** distinguir pista desbloqueada de pista lida. Contar apenas IDs únicos lidos; abrir/reler não aumenta o contador. As sete pistas-base e a página bônus estão definidas na Task 2.5. Descrições genéricas de itens não contam como novas pistas.
8. **Preparação e finais:** Captura exige `peneira_cruz` + `garrafa_vazia`; amizade exige `cachimbo_fumo` + três pistas-base lidas. A advertência da ladeira não bloqueia quem insiste em subir despreparado. O gorro facilita ações, sem virar requisito obrigatório nem substituir sozinho a investigação.
9. **Modelo de amizade:** usar `calm_progress` 0–100, conforme a revisão por turnos já existente. O antigo sistema alternativo de “dois pontos de confiança em três” fica substituído pelo medidor. Poupar exige calma 100 e preparação pacífica válida; cachimbo já oferecido no encontro continua atendendo ao requisito. Evitar completar amizade repetindo infinitamente a mesma piada ou ignorando as pistas.
10. **Final C recuperável:** nesta entrega ele faz parte do escopo, mesmo sendo opcional no ODT. Após três turnos improdutivos quando faltam as duas preparações, Saci se entedia e devolve o jogador à investigação. Não registra CAPTURE/FRIENDSHIP, não encerra definitivamente a fase e não remove os recursos necessários para tentar outra vez.
11. **Tom e folclore:** preservar suspense, humor, falas e consequências morais do ODT. Tratar explicações sobre a origem como versões da lenda; revisar simplificações culturais, especialmente a perna/capoeira, sem apresentar uma origem única e incontestável. Nenhum texto final deve conservar instruções editoriais do documento como fala do jogo.
12. **Fechamento da fase:** A/B encerram o capítulo e registram o resultado moral uma única vez. Incluir epílogo, tela de conclusão e créditos da fase; a futura Fase 2 não precisa existir para esta entrega terminar corretamente.

## Task 2.1 — Menu principal e início de Novo Jogo

**Depende de:** base da Sprint 01. **Entrega:** `ui/main_menu.tscn/.gd` e entrada executável do jogo.

- [x] Usar `res://assets/art/menu/menu_cover.jpeg` como capa de tela inteira, preservando proporção, título e personagens; escolher enquadramento responsivo sem distorcer a imagem. Não redesenhar a capa.
- [x] Criar `Novo Jogo`, `Opções`, `Créditos` e `Sair`, com fonte pixel, contraste legível, foco inicial em Novo Jogo, direcionais, E/Enter para confirmar e Esc para voltar. Não exibir botão Continuar sem carregamento funcional.
- [x] Fazer Novo Jogo limpar a sessão atual por uma única rotina e abrir a introdução existente. Impedir duplo acionamento e cliques/teclas atravessando o fade. Preparar a confirmação antes de substituir progresso salvo quando a Task 2.22 existir.
- [x] Alterar somente a cena inicial necessária em `project.godot`; preservar resolução, renderizador, inputs e demais configurações corretas. Os mapas continuam acessíveis com F6 para edição.
- [x] Entregar opções básicas de volume/mudo e créditos iniciais funcionais, com pontos de integração para 2.6 e 2.21. Não deixar botões sem ação.
- [x] **Aceite/testes:** F5 abre o menu; Novo Jogo chega à cutscene da colega com inventário vazio e sem vestígios da sessão anterior; foco e retorno dos submenus funcionam. `tests/test_main_menu.gd` cobre início único e reset. A conclusão da introdução será entregue em 2.4.

## Task 2.2 — Estado da fase, roteiro completo e progressão persistente

**Depende de:** 2.1. **Entrega:** estado puro da fase, dados narrativos e integração com WorldState.

- [x] Implementar `Stage01State` em `core/`, acoplado ao WorldState existente, com fases `book_intro`, `scene_2_sunset`, `scene_3_house_clean`, `scene_4_dialogue`, `scene_5_whirlwind`, `scene_6_house_chaos`, `scene_7_street_hub`, `scene_8_climax`, `epilogue_capture`, `epilogue_friendship`, `incomplete_recovery` e `completed`.
- [x] Guardar `saci_empatico`, `muro_pintado`, símbolo escolhido, quadros lidos, `viu_muro_ou_bonde`, entrega da peneira, puzzle do gorro, memória do cachimbo, pistas desbloqueadas/lidas, introduções vistas, objetivo atual, tentativas do clímax e resultado final. Usar IDs estáveis e reset completo de Novo Jogo.
- [x] Separar a fase global dos estados visuais derivados por mapa: atravessar uma porta não pode regredir a história nem voltar a organizar a casa antes do epílogo. Reaplicar estado ao carregar cada mapa.
- [x] Transcrever/revisar todo o roteiro útil do ODT em Resources de diálogo: oito cenas, narrações de chegada, cada interação ambiental, escolhas e respostas, memórias, sete POIs e epílogos. Registrar a cobertura por cena e preservar as falas longas, não apenas resumos do design técnico.
- [x] Validar transições de história, eventos de uma vez e ações repetíveis. Coleta, entrega e leitura não podem executar efeitos duplicados após revisitar a cena.
- [x] Conciliar o `07_stage_01_saci_design.md` com as decisões desta sprint ao implementar: planta atual, menu, entrada/saída do clímax, nomes reais da API e regras de diário/finais. Não replicar os erros `WorldState.Choice` ou APIs inexistentes.
- [x] **Aceite/testes:** `tests/test_stage_01_state_and_items.gd` cobre reset, progressão válida/inválida, flags únicas, manutenção entre mapas e os predicados de preparação. Não refazer a combinação de itens já implementada e testada.

## Task 2.3 — Diálogos ramificados e coordenação de cutscenes

**Depende de:** 2.2. **Entrega:** `core/dialogue/` e evolução compatível do HUD existente.

- [x] Implementar Resources de nós/falas/escolhas com condições de flags, itens e pistas, efeitos explícitos e sinais de início/fim. Reutilizar as confirmações, avisos e o componente de interação existentes.
- [x] Suportar narrador/personagem, múltiplas páginas, opções com mais de duas respostas e texto com acentos. E/Enter avança/confirma, direcionais escolhem e Esc retorna quando permitido. O mesmo evento não revela texto e confirma uma escolha crítica.
- [x] Controlar prioridade entre diálogo, cutscene, inventário, pausa e viagem; movimentação bloqueada enquanto necessário e restaurada em cancelamento, conclusão ou falha. Nenhuma tela pode depender do mouse.
- [x] Criar coordenador de sequências para animação, espera, câmera, som, fade e alteração de estado. Reutilizar SceneTransition, ampliando sua API quando não houver Player em cenas Control; não acoplar o menu ao caminho `YSortRoot/Player`.
- [x] Permitir pular efeitos/reproduções longas sem descartar decisões obrigatórias; preservar efeitos lógicos de uma cutscene concluída e evitar saltos que dupliquem itens.
- [x] **Aceite/testes:** `tests/test_dialogue_system.gd` cobre ramos, condições, avanço único, cancelamento e desbloqueio de movimento; falas simples da quitandeira e confirmações atuais continuam funcionando.

**Validação da Task 2.3 (19/11/2026):** 23/23 testes específicos e 154/154 testes do projeto aprovados via CLI headless, sem erros ou warnings. Prévia isolada em `ui/dialogue_preview.tscn` (F6); API em `core/dialogue/README.md`. Mapas e configuração inicial preservados. A Task 2.4 permanece pendente.

## Task 2.4 — Completar a introdução do livro da colega (Cena 1)

**Depende de:** 2.1–2.3. **Entrega:** completar `scene_01_book_intro.tscn/.gd`, preservando o material recebido.

- [x] Auditar a ordem real de cenas/imagens recebidas; reaproveitar `inicio.jpg`, `livro_aberto.png`, `rasgo_1.webp`, a composição e os shaders existentes. Listar os PNGs de páginas ausentes; não usar `.import` como arte nem recriar diretórios antigos `background/`, `scene/` e `scripts/`.
- [x] Mostrar o livro Lendas do Brasil e o tutorial por teclado. Completar conteúdo e virada de páginas; nas últimas, apresentar Saci, brilho e dissolução/letras caindo. Clique pode continuar como alternativa da introdução, sem ser necessário.
- [x] Configurar explicitamente a sequência final para `santa_teresa_map.tscn`, fase `scene_2_sunset`, spawn `PlayerEntrySpawn`; remover a dependência do placeholder vazio. Não terminar em tela preta aguardando um caminho ausente.
- [x] Bloquear avanço simultâneo durante tween/fade, assegurar reapresentação correta ao começar outro Novo Jogo e permitir pular a apresentação preservando a chegada/estado.
- [x] **Aceite/testes:** `tests/test_book_intro.gd` percorre todas as etapas e a saída real até a cidade por teclado, inclusive avanço rápido e ausência controlada de arte. Conferir visualmente a composição original. Arte provisória não fecha o aceite final de 2.23.

**Validação funcional da Task 2.4 (19/11/2026):** 14/14 testes específicos e 168/168 testes do projeto aprovados via CLI headless, sem erros ou warnings. Livro por E/Enter, skip por Esc e chegada real em Santa Teresa, fase `scene_2_sunset`, spawn `PlayerEntrySpawn`. Composição inspecionada via texturas/geometria real e prévia CPU. As cinco imagens de páginas continuam ausentes e os efeitos GPU precisam de revisão gráfica no editor; isso permanece no acabamento da Task 2.23, sem declarar arte final concluída. Auditoria e controles: `stages/stage_01_saci/BOOK_INTRO.md`. A Task 2.5 permanece pendente.

## Task 2.5 — Diário do livro e integração do inventário

**Depende de:** 2.2–2.3. **Entrega:** páginas de investigação em `core/` e UI de leitura ligada ao livro inicial.

- [x] Criar `JournalEntry` e Resources de páginas com título, texto completo, ilustração quando disponível, origem e ID. Integrar ao inventário/HUD atual, com navegação por teclado e indicação de páginas novas/lidas.
- [x] Cadastrar sete pistas-base: `clue_origem_saci` (cachimbo), `clue_poder_gorro_parede` (casa caótica), `clue_gorro_vermelho` (varal), `clue_mural_origens` (quadros 1–5), `clue_inquerito_1917` (bonde), `clue_crina_cavalo` (quintal), `clue_bambu_rachado` (bambuzal).
- [x] Desbloquear `clue_dia_do_saci_bonus` após ler as sete pistas-base: Dia do Saci em 31 de outubro. A página bônus não conta como uma oitava pista para facilitar requisitos. Os quadros podem ter subregistros, mas a pista agregada do mural conta só uma vez.
- [x] Definir leitura concluída ao terminar de apresentar o texto da entrada, no diálogo ou no diário. Reabrir, receber um ícone ou apenas desbloquear sem ler não soma pistas. `pistas_saci_lidas` deve ser derivado dos IDs únicos lidos.
- [x] Preservar inventário full-screen com `ui_inventory_background`, slots à esquerda sem painel atrás, opções no alto à direita, descrição apenas ao Examinar e `ui_scrollbar.png`. Manter Examinar/Ler e Combinar cinza quando falta ingrediente; ícones sem shader na UI.
- [x] Preservar textos sem “item [nome]” redundante, escala pequena dos coletáveis no mapa, insights e confirmação da peneira com cruz. As páginas genéricas de teste não substituem as pistas narrativas.
- [x] **Aceite/testes:** `tests/test_journal_system.gd` cobre leitura única, agregação do mural, bônus e persistência; ampliar os testes existentes do inventário apenas para as integrações novas.

**Validação da Task 2.5 (19/11/2026):** diário integrado ao inventário por teclado, oito Resources, sete pistas-base únicas e bônus; leitura incompleta não conta. 16/16 testes específicos e 184/184 testes do projeto aprovados via CLI headless, sem erros ou warnings. Geometria em quatro formatos e prévias CPU inspecionadas; revisão gráfica nativa continua em 2.23. Progresso persiste entre mapas na sessão, com reset em Novo Jogo; save em disco permanece em 2.22. A ligação narrativa dos POIs será executada nas tasks correspondentes. Documentação: `core/journal/README.md`. Próxima entrega: Task 2.6.

## Task 2.6 — Áudio, apresentação e opções acessíveis

**Depende de:** 2.1–2.3. **Entrega:** gerenciamento de áudio e opções compartilhadas.

- [x] Inventariar áudio disponível e pendências: menu, livro/páginas, ambiente/vento, casa, capoeira/berimbau, investigação, clímax, risada, rolha, portas, UI e epílogos. Registrar origem/licença e evitar múltiplas BGMs simultâneas.
- [x] Implementar buses Master/Music/SFX, volume e mudo persistentes, transições suaves por estado e áudio posicional quando útil. Usar no máximo o AudioManager previsto na arquitetura.
- [x] Oferecer ajuste de velocidade do texto e redução de tremor/flashes; efeitos devem transmitir informação também por texto/animação, sem depender exclusivamente de som ou cor.
- [x] Implementar silêncio de três segundos após coletar o gorro e retorno mais grave sem alterar a duração da pausa; restaurar a música correta se houver viagem/pausa durante o efeito.
- [ ] **Aceite/testes:** estado de áudio, restauração de volume e cancelamento de efeitos testáveis sem dispositivo de áudio; revisão manual da mistura, legibilidade e opções. Não declarar áudio final entregue quando faltarem arquivos.

**Validação funcional da Task 2.6 (19/11/2026):** 12/12 testes específicos e 196/196 testes do projeto, 9.138 asserts, aprovados via CLI headless sem erros ou warnings. AudioManager único, Master/Music/SFX, preferências persistentes, uma BGM com fade, áudio posicional, velocidade de texto, redução de tremor/flashes e silêncio de 3.000.000 µs do gorro com restauração após pausa/viagem. Sintaxe da lógica pura e abertura por CLI validadas. **O aceite sonoro/manual permanece pendente:** `assets/audio/` não tinha gravações; os 24 streams e suas origens/licenças ainda devem ser fornecidos e a mistura precisa de revisão auditiva. Por isso o checkbox de aceite completo continua aberto; não se declara áudio final entregue. Catálogo, pendências e contratos: `assets/audio/README.md` e `core/audio/README.md`. A próxima implementação narrativa é a Task 2.7; acabamento sonoro também é acompanhado na Task 2.23.

## Task 2.7 — Primeira chegada a Santa Teresa (Cena 2)

**Depende de:** 2.2–2.6. **Entrega:** primeira exploração narrativa na cidade existente.

- [x] Aplicar entardecer `#ffdfb3`, narração de chegada do ODT (letras nos dedos, ladeira, silêncio e vento) uma vez e tutorial breve de movimento/E/Tab. Objetivo: Entrar na casa.
- [x] Implementar bonde vazio com banco quente, placa Rua do Saci e janela balançando com risadinha. Criar a placa se faltar, usando os assets corretos; manter caminhos físicos acessíveis.
- [x] Adaptar a descrição da porta entreaberta ao cenário atual, sem mencionar portão removido; oferecer Sim/Ainda não, resposta de hesitação e entrada com cheiro de fumo e madeira.
- [x] Manter porta funcional na cidade, retorno seguro e visitas coerentes; investigação/entrega da peneira e subida do clímax só ficam disponíveis na fase narrativa apropriada. A Task 2.19 permite visita limpa na Cena 2 sem antecipar encontro, pegadas ou avanço narrativo.
- [x] **Aceite/testes:** `tests/test_stage_01_progression.gd` cobre chegada única, interações iniciais, recusa, entrada e objetivo. Preservar testes de navegação e câmera da cidade.

**Validação funcional da Task 2.7 (19/11/2026):** 12/12 testes de progressão e 208/208 testes do projeto, 9.320 asserts, aprovados via CLI headless sem erros ou warnings. Narração/tutorial únicos após o fade, objetivo no HUD, bonde/placa/janela por E, Sim/Ainda não, entrada na casa organizada com fase/spawn sob preto e retorno preservando progresso. Pré-validação de destino reavaliada por tentativa e restauração da movimentação quando a viagem é interrompida durante o fade. Comparação: 332 blocos de nós e 48 sub-recursos antigos da cidade preservados; térreo/quarto/quintal e project.godot intactos. **Áudio final não entregue:** a chamada posicional e a descrição textual da risadinha estão prontas, mas sua gravação continua ausente no catálogo da Task 2.6; escuta/revisão gráfica nativa permanecem em 2.23. Detalhes: `stages/stage_01_saci/CITY_ARRIVAL.md`. Próxima implementação: Task 2.8.

## Task 2.8 — Casa organizada e memória do cachimbo (Cena 3)

**Depende de:** 2.2–2.7. **Entrega:** roteiro da casa organizada nos mapas existentes.

- [x] Aplicar estado organizado e narração de entrada. Configurar sofá/almofada, relógio com ponteiros para trás, leite azedo com data de hoje e cama do quarto com fio de crina trançado. Quarto permanece cena própria acessível pela escada.
- [x] Cachimbo: descrição, voz do Saci, memória completa sobre bambu/sete anos/77 anos/cogumelo/Saci-Cererê, efeito visual moderado e página Origem do Saci; depois Sim/Colocar de volta.
- [x] Separar ver a memória de guardar o cachimbo: recusar mantém a possibilidade de coleta posterior. Casa e banco representam a mesma unidade lógica; não reaparecer caso já coletado/oferecido.
- [x] Criar a garrafa fechada como interação narrativa separada da garrafa vazia. Abrir/Deixar: Deixar toca vibração, piscar, Tec e risada, e permite retomar a escolha sem prender o jogo em loop automático de modal.
- [x] Tirar fita, peneira e garrafa vazia de teste do fluxo final da casa organizada; preservar o que for necessário em cenas de teste separadas. Atualizar testes antigos que pressupunham essa distribuição provisória, mantendo cobertura de coleta/combinação.
- [x] **Aceite/testes:** variantes de interação, recusa/revisita, cachimbo único em duas localizações, escadas e impossibilidade de pegar a garrafa vazia antes do evento.

**Validação funcional da Task 2.8 (19/11/2026):** 14/14 testes específicos e 222/222 testes do projeto (9.475 asserts) via CLI headless sem erros ou warnings, incluindo caminhos com a colisão real dos pés, registrados em `stages/stage_01_saci/HOUSE_INVESTIGATION.md`. Chegada única; sofá/relógio/leite/cama por E; memória completa; página Origem do Saci com leitura separada; Sim/Colocar de volta; identidade única casa/banco após consumo; Abrir/Deixar sem loop; garrafa vazia indisponível antes do despertar. Os quatro pickups mecânicos antigos ficaram em `tests/fixtures/inventory_mechanics_lab.tscn`, mantendo coleta, brilho, UI e combinação testados. Todos os blocos anteriores de tiles/sub-recursos/móveis/colisões/portas/câmeras/marcadores foram preservados; cidade, quintal e project.godot intactos. Gravações continuam ausentes conforme Task 2.6; revisão gráfica/sonora final permanece em 2.23. A abertura entrega scene_4_dialogue e o sinal bottle_opening_completed; aparição/conversa não foram antecipadas. Próxima Task: 2.9.

## Task 2.9 — Saci e efeitos visuais necessários ao roteiro

**Depende de:** 2.2. **Entrega concluída conforme a diretriz atual do usuário:** o Saci oficial tem um redemoinho substituindo as pernas e usa os PNGs existentes em `assets/art/characters/folklore/saci/`. A variante humana deixou de ser requisito; não gerar outra anatomia.

- [x] Inspecionar os 24 PNGs e montar a entidade reutilizável com os oito clipes reais, pivô na base e escala 1:1. Canvas lógico 64×80 preserva o desenho original sem reamostrar ou cortar.
- [x] Usar idle real na conversa e aparição com transição de visibilidade/fumaça nativas. Walk e quatro direções permanecem disponíveis para a saída, a ser encenada em 2.11. Não criar aliases de clipes de fala/giro/despedida inexistentes.
- [x] Consolidar catálogo das faltas das tasks futuras, separando-as da entidade oficial já fornecida. A fumaça da garrafa agora usa geometria pixelada nativa.
- [x] Reutilizar a arte original, sem nova geração e sem copiar conceitos ou alterar templates.
- [x] Validar recortes, frames, pivôs, colisão opcional, prévia e isolamento do progresso. As pendências futuras de arte/áudio continuam no catálogo.

Diretriz explícita do usuário substitui o bloqueio anterior por perna única. A variante `one_leg` continua como extensão opcional, sem afetar o uso oficial. Detalhes: `stages/stage_01_saci/ART_REQUIREMENTS.md` e `entities/folklore/saci/README.md`.

## Task 2.10 — Libertação e conversa com Saci (Cena 4)

**Depende de:** 2.3, 2.8–2.9. **Entrega concluída:** sequência da garrafa até a despedida, integrada à casa usando o redemoinho oficial.

- [x] Abrir garrafa: cera, rolha/Pop, fumaça e aparição gradual do Saci com redemoinho. Marcador validado em (496,416), com piso e pés livres. Validar recursos/marcador antes da escolha e ao concluir Pop; falhas não abrem a garrafa.
- [x] Preservar os três primeiros ramos; somente a pergunta sobre o tempo preso registra `saci_empatico`.
- [x] Preservar a parte comum sobre ouvir o mundo mudar/livro e as respostas próprias de história ou planos.
- [x] Confirmar a despedida para avançar uma única vez à Cena 5 e emitir `whirlwind_requested(actor)`, sem um frame de deslocamento entre sequências.
- [x] Validar os seis caminhos com o mapa e PNGs reais, decisões por teclado, empatia, recarga, tentativa posterior, ator único e limpeza após reset/remoção de dependências.

**Integração atual:** a entrega da Cena 4 inicia automaticamente a saída/desmaio da Task 2.11 e devolve a exploração na Cena 6. Não executar caos, desmaio ou concessão da garrafa vazia antecipadamente. A estante permanece visível; apenas a garrafa/cera/fumaça somem. Tiles, colisores, props anteriores e spawns ativos preservados; só o marcador reservado do Saci foi corrigido.

**Validação:** 261/261 testes, 19 scripts, 10.450 asserts, via Godot 4.7.2/GUT 9.6.1 headless, sem erros ou warnings. Inclui 11/11 novos testes reais de integração. Catálogo puro aprovado em `--check-only`; comparação de blocos/hashes confirmou preservação do mapa e dos PNGs/Player/configurações. Metadados de leitura/tutorial/rastreabilidade novamente ausentes no roteiro versionado foram restaurados sem alterar falas/escolhas/UIDs. Pedidos de áudio estão integrados; gravações e revisão gráfica/sonora final continuam no catálogo. Contrato: `stages/stage_01_saci/SACI_CONVERSATION.md`. Próxima Task: 2.11.

## Task 2.11 — Redemoinho, saída e desmaio (Cena 5)

**Depende de:** 2.6, 2.9–2.10. **Entrega funcional concluída:** saída in-engine do Saci oficial e mudança de estado sob tela preta.

- [x] Girar usando as quatro poses reais do redemoinho aprovado pelo usuário e sair por marcadores até a porta frontal. O ator fica não sólido; não gerar perna única nem inventar clipes.
- [x] Coordenar vento/vinheta nativos, crescendo de ambiência separado das preferências, tremor opcional em pixels inteiros, fade e tela preta. Efeitos reduzidos omitem tremor/partículas sem alterar lógica. Nenhuma textura foi reamostrada ou alterada.
- [x] Sob alpha 1, avançar uma vez à Cena 6, preservar garrafa aberta, aplicar variante/luz caóticas, reposicionar a protagonista em marcador livre e restaurar câmera antes da revelação. Esperar a física atualizar colisões; buscar ponto próximo se surgir obstáculo na variante de destino.
- [x] Skip/cancel/reset/saída de dependências limpam câmera, controles, ganho de ambiência, vozes, callbacks e overlay. Recarregar na Cena 5 retoma a saída; na Cena 6 não repete libertação nem revela o estado organizado. O checkpoint lógico é estável; o save em disco será implementado em 2.22.
- [x] Validar fluxo completo garrafa/conversa/saída/despertar, evento único, protagonista imóvel durante a sequência, commit sob preto, cancelamento antes/depois da troca, dependências removidas e circulação na fundação caótica.

**Validação:** 276/276 testes do projeto (20 scripts, 10.700 asserts), sem erros, warnings ou Nodes órfãos. Verificação específica final: 14/14 testes, 202 asserts; efeito visual aprovado em `--check-only`. Os 50 blocos novos da casa incluem 47 blocos de props reutilizados/editáveis e três nós de controle/marcadores. Nenhum bloco anterior foi removido; somente root/State_Chaotic/marcador reservado de despertar mudaram. Tiles, colisores/props organizados, spawns ativos, Player, PNGs, outros mapas e project.godot preservados.

**Limites:** gravações sonoras e revisão gráfica/sonora final continuam nas tasks de conteúdo. A fundação caótica é editável e jogável, mas os itens, pistas e interações narrativas do despertar ainda serão implementados em 2.12. Metadados de leitura/tutorial/rastreabilidade ausentes no roteiro foram novamente restaurados, sem alterar falas/escolhas/UIDs; investigar a perda recorrente sem atribuir causa não comprovada. Contratos: `stages/stage_01_saci/SACI_DEPARTURE.md`. Próxima Task: 2.12.

## Task 2.12 — Despertar na casa caótica (Cena 6)

> Fundação da Task 2.11: `PlayerWakeUpSpawn` foi corrigido para (320, 440) e validado com os pés reais. `State_Chaotic` já tem uma fundação editável e troca conjunta de visibilidade/colisões. Refinar os detalhes narrativos abaixo e revalidar as rotas; preservar `FromCity`, `FromBedroom`, `FromBackyard` e o spawn de edição.

**Depende de:** 2.5, 2.8, 2.11. **Entrega:** cenário e interações pós-redemoinho.

- [x] Preencher variantes caóticas de modo editável, preservando a montagem organizada. Alternar visibilidade e colisões juntas; props invisíveis não bloqueiam o Player e o caminho às saídas fica transitável.
- [x] Implementar almofada no lustre, relógio desordenado, leite derramado com carinhas, estante sem garrafa e bilhete Obrigado pela rolha, além do grafite Quem perde o gorro perde o rumo.
- [x] Ativar garrafa vazia caída perto da estante, com confirmação e persistência. O grafite apresenta e desbloqueia a pista do poder do gorro.
- [x] Implementar laço de crina bloqueando o acesso ao quarto por estado, com descrição da cama/travesseiro. Nunca bloquear o retorno de quem já esteja no quarto ao reaplicar um estado; manter rota segura por portas e escada.
- [x] Saída: porta torta, vento e objetivo Descobrir o que aconteceu. Ao sair pela primeira vez, aplicar `scene_7_street_hub`; visitas posteriores preservam o progresso.
- [x] **Aceite/testes:** caminhos na variante caótica, garrafa única, pista, bloqueio e retomada das transições para cidade/quintal.

**Validação funcional da Task 2.12 (19/11/2026):** despertar com confirmação única, composição caótica nativa editável, garrafa vazia persistente, pista do grafite sem leitura automática, crina bloqueando somente a subida e saída para a cidade com avanço sob fade. Retornos do quarto/quintal/cidade preservam progresso. **288/288 testes**, 21 scripts, 10.856 asserts, sem erros ou warnings; 12/12 testes específicos finais. TileMapLayers, montagem organizada, Player, spawns, outros mapas e project.godot preservados. Leite/crina/grafite são nós editáveis funcionais, não novos PNGs; revisão gráfica/sonora final continua em 2.23. Persistência em disco continua em 2.22. Contrato: `stages/stage_01_saci/HOUSE_CHAOS.md`. Próxima: Task 2.13.

## Task 2.13 — Rua caótica e investigação livre (Cena 7)

**Depende de:** 2.7, 2.12. **Entrega:** aplicação persistente do caos urbano.

- [x] Aplicar luz dessaturada `#9eaab8`, narração da rua bagunçada e ativação das interações investigativas. Revisitar não repete a narração de abertura.
- [x] Adicionar roupas nos postes, objetos deslocados/flutuantes e pegadas de uma perna só conectando os pontos de interesse e indicando a subida. Os rastros conduzem sem substituir a exploração por uma ordem obrigatória.
- [x] Usar os sete POIs distribuídos entre cidade e quintal, preservando praça, quitanda, casas e bambuzal já montados. Usar marcadores, não coordenadas do mapa antigo.
- [x] Exibir objetivo/pistas de próximo passo sem revelar soluções. Permitir entrar/sair da casa e do quintal sem reiniciar cenas nem recolocar itens.
- [x] **Aceite/testes:** interações de Cena 2 mudam para suas variantes investigativas; POIs funcionam em ordens diferentes, sem bloqueios de circulação.

**Validação funcional da Task 2.13 (19/11/2026):** narração hub.arrival única e confirmada até o fim, luz #9eaab8 na cidade/quintal, sete observações por E em ordens diferentes, roupa/objetos editáveis, rastros de um único pé usando o PNG original e percursos por marcadores validados com os pés reais. Orientação contextual sem receitas/soluções. Circuito cidade–casa–quintal–casa–cidade mantém fase, observações e inventário; recarga da recuperação e reset/F6 cobertos. **303/303 testes**, 22 scripts, 11.220 asserts, sem erros ou warnings; 15/15 específicos. Tiles, recursos, colisões, props e spawns anteriores preservados. Camisas são composição nativa editável; não foram gerados PNGs nem antecipados os puzzles/recompensas de 2.14–2.18. Revisão gráfica/sonora final continua em 2.23. Contrato: `stages/stage_01_saci/STREET_HUB.md`. Próxima: Task 2.14.

## Task 2.14 — Quintal: puzzle dos gorros, cavalo e fita (POIs 1 e 5)

**Depende de:** 2.5–2.6, 2.12–2.13. **Entrega:** investigação no quintal existente.

- [x] Varal: narração das roupas pingando sem vento e descrições de meias desencontradas, camisa invertida, vestido/bilhete e poste com Quem tem o gorro manda no Saci. Não mover o varal de volta para a rua.
- [x] Exibir sete gorros acessíveis por interação top-down: seis falsos balançam e retornam Frio/Mole/Hihihi; verdadeiro fica parado, morno e cheira a fumo. Não exigir salto, clique em sprite ou memorização de um pixel.
- [x] Verdadeiro: Pegar/Deixar, item e página do gorro uma vez; micro-redemoinho e pausa de áudio de três segundos ao pegar. Deixar permite voltar.
- [x] Cavalo: interação descreve crina trançada/cansaço e apresenta pista de travessuras com animais; preservar animação de comer e as duas galinhas caminhando/comendo.
- [x] Fita na porteira: coletar uma vez sem abrir uma saída para mapa inexistente; garantir que ela não permaneça duplicada na casa.
- [x] **Aceite/testes:** seis falsos, verdadeiro único, recusa/revisita, leitura e coleta separadas, fita única e retorno para a cozinha; física e profundidade atuais do quintal preservadas.

**Validação funcional da Task 2.14 (19/11/2026):** varal com narração/roupas, menu por teclado e sete gorros acessíveis por E; seis falsos balançam, verdadeiro parado com calor/fumo. Pegar/Deixar, concessão única e página do gorro com leitura separada, micro-redemoinho nativo e silêncio de três segundos pelo AudioManager existente. Cavalo libera pista de crina e oferece Ler/Depois; fita na porteira não reaparece após combinar/consumir. Porteira continua sólida e sem saída extra. **319/319 testes**, 23 scripts, 11.512 asserts, sem erros ou warnings; 16/16 específicos finais. Tiles, sub-recursos, props físicos, animais, spawns, outros mapas, Player e project.godot preservados. Únicos blocos anteriores ajustados no quintal: área do varal ao poste esquerdo e dois nós da camisa nativa de 2.13. PNGs originais puros; roupa/crina/micro-redemoinho em nós editáveis, sem sheets novos gerados. Revisão gráfica/sonora final continua em 2.23 e save em disco em 2.22. Contrato: `stages/stage_01_saci/BACKYARD_PUZZLE.md`. Próxima: Task 2.15.

## Task 2.15 — Praça e cachimbo alternativo (POI 2)

**Depende de:** 2.8, 2.13. **Entrega:** banco como segunda oportunidade de obter cachimbo/fumo.

- [x] Exibir cachimbo/fumo e fumaça no banco apenas se ainda não guardados na casa. Examinar apresenta a memória e a página Origem do Saci caso ainda não tenham sido vistas.
- [x] Permitir guardar ou deixar; usar o mesmo registro lógico de item e memória da casa. Não duplicar a pista, o flashback nem a quantidade ao alternar entre casa e praça.
- [x] Se já coletado/oferecido, usar descrição coerente do banco sem prometer um objeto inexistente.
- [x] **Aceite/testes:** caminhos casa-primeiro e praça-primeiro, recusa, nova visita e retomada mantêm uma única unidade narrativa.

**Validação funcional da Task 2.15 (19/11/2026):** banco com cachimbo/fumo e fumaça nativa somente se a unidade compartilhada com a casa não foi guardada. E em (512,416), para cima; observação da praça preservada, memória completa/página Origem do Saci e Guardar/Deixar. Checkpoint pipe_memory_bamboo só após confirmar o primeiro trecho; memória, desbloqueio, leitura e coleta separados. Recusa, página interrompida, troca de mapas e recuperação retomam sem repetir trechos concluídos nem duplicar pista/quantidade. Após coleta/consumo, banco vazio e sem promessa de objeto. **333/333 testes**, 24 scripts, 11.746 asserts, sem erros ou warnings; 14/14 novos e 43/43 direcionados. Preservados 441 blocos anteriores da cidade; único bloco ajustado é o script da área do banco, sem mudar sua física. Dois nós visuais e um material acrescentados; térreo/quarto/quintal e project.godot idênticos byte a byte ao snapshot. PNG original puro na UI; fumaça/tom de memória respeitam efeitos reduzidos. Revisão gráfica/sonora nativa permanece em 2.23 e save em 2.22. Contrato: `stages/stage_01_saci/PLAZA_PIPE.md`. Próxima: Task 2.16.

## Task 2.16 — Seis quadros e pintura do mural (POI 3)

**Depende de:** 2.5, 2.9, 2.13. **Entrega:** seis interações nos marcadores reais de MuralWall.

- [x] Inserir a arte própria dos seis quadros; não marcar concluído com marcadores vazios. Apresentar a narração da tinta fresca e a assinatura do gorro.
- [x] Quadros 1–5: menino da mata/Saci-Cererê, bambu/sete anos, capoeira/influências africanas, gorro/influências europeias, redemoinho/travessuras. Usar os textos completos revisados do ODT e registrar cada quadro lido.
- [x] Qualquer quadro visto pode dar confiança à quitandeira (`viu_muro_ou_bonde`); só a leitura dos cinco quadros informativos completa `clue_mural_origens`. Não contar cinco pistas-base diferentes.
- [x] Sincronizar o brilho do quadro 2 com o bambu por tempo/estado compartilhado, inclusive após trocar de mapa; animar as travessuras do quadro 5 sem prejudicar leitura.
- [x] Quadro 6: frase Cada um conta o Saci do seu jeito, pincel e escolha Pintar/Deixar em branco. Pintar abre Gorro/Bambu/Redemoinho, salva símbolo e aplica decalque; deixar permite voltar depois. Preservar a arte escolhida nas revisitas e no epílogo.
- [x] **Aceite/testes:** leitura em qualquer ordem, condição de página completa, pintura/cancelamento, símbolo persistente e comentário futuro do Saci.

**Conclusão funcional (23/11/2026):** Seis quadros reais e três pinturas recebidas integrados por AtlasTexture, com textos completos, pista única, escolhas por teclado e persistência. Quadro 2 sincronizado ao bambu; quadro 5 usa vento nativo em seis poses a 8 FPS, congelado na leitura e oculto com efeitos reduzidos. Não há frames PNG fictícios, ícones usados como grafites ou alterações nas imagens originais.

Os nove recortes 40×24 mantêm canvas lógico 40×48 por margem, sem reamostrar os originais 64×64. As pinturas completas do sexto quadro substituem sua base, com suporte opcional aos decalques antigos. A escolha revalida arte/fase, preserva a primeira confirmação em viagens/recuperação/epílogo e restaura branco em Novo Jogo. O gomo da Task 2.17 já existe e usa o mesmo relógio/brilho. Não são necessários os 14 PNGs do briefing anterior; flores recebidas ficam para 2.21.

**375/375 testes**, 26 scripts e 12.359 asserts, sem erros ou warnings de execução; **52/52 direcionados** de mural/bambu/cidade, incluindo 26/26 do mural. Catálogo também validado por --headless --check-only. Testes incluem imagens reais, regiões e round-trip do .tres, ordem livre, cancelamento, variante removida durante escolha, três pinturas persistentes, condições do Saci, viagem real, recuperação e reset. Todas as cenas/mapas, project.godot, roteiro-fonte e onze PNGs idênticos ao snapshot desta integração; só a cena reutilizável ganhou vento visual sem física. Contrato: stages/stage_01_saci/MURAL_INVESTIGATION.md. Logs: /tmp/entre_lendas_task216_assets/. Save em disco em 2.22 e revisão gráfica/sonora final em 2.23. **Próxima pendente: Task 2.22.**

## Task 2.17 — Bonde de 1917 e bambu rachado (POIs 4 e 7)

**Depende de:** 2.5, 2.9, 2.13. **Entrega:** duas pistas independentes acessíveis na cidade.

- [x] Bonde: jornais amarelados, inquérito de 1917, relatos enviados a Monteiro Lobato e página correspondente. Definir `viu_muro_ou_bonde` ao examinar o conteúdo, sem exigir o mural.
- [x] Bambuzal: inserir gomo rachado com mãozinha, vento/risadinha e texto sobre nascimento no bambu/sete anos, com página própria. Garantir acesso pela abertura atual entre as moitas.
- [x] Manter sincronismo visual com o quadro 2 e textos coerentes antes/depois da leitura; repetir interação não entrega novos itens nem soma pistas novamente.
- [x] **Aceite/testes:** bonde e bambu em qualquer ordem; confiança da quitandeira liberada pelo bonde; registro de duas páginas únicas.

**Validação funcional da Task 2.17 (20/11/2026):** E no bonde em (176,336), para cima, apresenta jornais amarelados de 1917; só concluir o conteúdo libera confiança da quitandeira e clue_inquerito_1917. E no bambuzal em (880,552), para cima, apresenta gomo rachado/marca de mãozinha e libera clue_bambu_rachado, sem confiança. Ler/Depois separa desbloqueio/leitura; revisita distingue página pendente e oferece Reler após leitura. As duas ordens, cancelamento, recuperação e circuito real cidade/casa/cidade preservam duas pistas únicas sem itens ou contador paralelo. mark_tram_seen agora aceita recuperação.

Jornais e gomo são composição nativa editável em Polygon2D/Line2D, com base nas paletas dos assets/template inspecionados; nenhum PNG foi gerado ou alterado. Gomo em (872,548), por offset (24,4) do marcador antigo, mantém abertura física livre. Pulso do gomo e quadro 2 usa o mesmo relógio/tonalidade, validado com textura de quadro só em memória. Sopro nativo curto e chamada posicional da risadinha; efeitos reduzidos preservam texto e removem movimento/brilho. Gravações continuam pendentes na Task 2.6/2.23. A entrega da peneira não foi antecipada.

**368/368 testes**, 26 scripts e 12.223 asserts, sem erros ou warnings de execução; 16/16 novos e 31/31 direcionados. 450 blocos anteriores da cidade preservados; apenas scripts das duas áreas especializados, sem alterar posição/forma/camadas/offsets. Duas instâncias visuais e três referências acrescentadas; demais cenas/project.godot/roteiro-fonte idênticos ao snapshot. F6/chegada inicial sem recompensas; Novo Jogo durante leitura encerra modal e limpa efeitos/progresso. Contrato: `stages/stage_01_saci/STREET_CLUES.md`. Dependências de 2.17 já estavam atendidas, por isso ela pôde ser executada enquanto a arte de 2.16 segue pendente. Na entrega original de 2.17, a Task 2.16 continuava aberta; a integração com os assets recebidos foi concluída em 23/11/2026, conforme seção 2.16. Revisão gráfica/sonora final e save permanecem em 2.23/2.22.

## Task 2.18 — Quitandeira e obtenção narrativa da peneira (POI 6)

**Depende de:** 2.3, 2.5, 2.13, 2.16–2.17. **Entrega:** diálogo completo na NPC existente.

- [x] Manter quitandeira parada em `idle_down`, atrás do balcão e alcançável por E. Abertura Psiu! Ele foi embora?, com Como faço para pará-lo? / Você viu o Saci?
- [x] Incluir a história do fubá/pegada no pão e a receita da avó: peneira, fita em cruz, redemoinho e garrafa tampada. Remover a repetição acidental do ramo Você viu o Saci no ODT.
- [x] Antes de ver mural OU bonde, usar resposta de desconfiança que oriente a investigação; depois, permitir a entrega da peneira uma única vez, independente da ordem dos POIs.
- [x] Integrar à receita já existente e à UI: Combinar indisponível com um ingrediente, confirmação com ambos, remoção dos dois e resultado peneira com cruz. Não entregar outra peneira após combinar ou usar a primeira.
- [x] **Aceite/testes:** antes/depois da condição, mural versus bonde, todos os ramos, visitas repetidas, item já combinado e coleta sem peneira de teste na casa.

**Conclusão funcional (23/11/2026):** Quitandeira existente em idle_down, atrás do balcão, com E em (144,560) olhando para cima. Psiu! Ele foi embora?, dois ramos, história do fubá/pão e receita completa da avó. Confiança por muro OU bonde libera uma única peneira após confirmar toda a fala de entrega; cancelar permite voltar. Combinar continua na UI existente, sem nova receita ou inventário.

VendorInvestigationScript copia o roteiro-fonte e a observação do POI; história/receita integrais e uma única versão do ramo Você viu o Saci. O mapa registra validação/efeito transientes, e o efeito de entrega ocorre ao terminar a fala, sem alterar o catálogo genérico. Confirmação revalida fase/confiança/NPC/identidade/inventário; reentrada não duplica. Lembretes distinguem guardada/combinada/consumida e acompanham inventory_changed. Esc/recusa preservam oportunidade; Novo Jogo e saída da investigação fecham modal sem recompensa ou bloqueio residual. Recuperação/viagem real preservam identidade. Nenhuma peneira de teste no fluxo principal.

**393/393 testes**, 27 scripts e 12.663 asserts, sem erros ou warnings de execução; **18/18 novos e 88/88 direcionados**. Todas as cenas, inclusive NPC/cidade/térreo/quarto/quintal, project.godot, roteiro-fonte e onze PNGs idênticos ao snapshot. Controlador/fábrica tipados; sintaxe pura validada também por --headless --check-only. Contrato: stages/stage_01_saci/VENDOR_INVESTIGATION.md. Logs: /tmp/entre_lendas_task218/. Save/revisão gráfica e sonora continuam em 2.22/2.23. **Próxima pendente: Task 2.22.**

## Task 2.19 — Ladeira, terraço e chegada ao clímax (Cena 8, abertura)

**Depende de:** 2.13–2.18. **Entrega:** nova cena de exploração `stages/stage_01_saci/saci_climax.tscn` ligada à saída norte.

- [x] Criar ladeira e terraço top-down com piso, detalhes, limites, obstáculos coerentes, Y-Sort, câmera limitada e marcadores de ida/volta; preservar integralmente o bairro existente.
- [x] Na subida, testar preparação de captura OU amizade. Se faltar, mostrar O vento diz que ainda tem coisa para ver. Subir assim mesmo? com Subir/Voltar. Cancelar restaura movimento sem repetir a pergunta enquanto o Player permanecer na área.
- [x] Incluir trilha de pegadas, vento crescente e narrações da subida/topo. Furacão grande com objetos como efeito visual, sem colisão ofensiva ou barra de sobrevivência.
- [x] Permitir interagir por E com o furacão e iniciar batalha com transição, estado e inventário preservados; oferecer retorno para investigar antes do confronto.
- [x] **Aceite/testes:** ambas as preparações, despreparado/recusa/insistência, chegada sem colisão e retorno; usar APIs de transição compatíveis com cenas de combate Control.

**Conclusão funcional (23/11/2026):** saci_climax.tscn editável de 1024 × 1280 conectado à rua norte em (512,56); FromClimax (512,144). Concept da praça inspecionado, com dois lances de escada, patamar/banco, jardins elevados, muretas, casas, árvores, flores e postes usando recursos da cidade/templates. Todos os 497 blocos anteriores da cidade preservados; somente gatilho/forma/referência e marcador adicionados. Demais mapas, project.godot e roteiro-fonte idênticos ao snapshot. Sem PNG novo ou modificado.

Visita limpa antes do caos sem avançar história; investigação/recuperação ativa pegadas, vento crescente e furacão com Saci original em escala nativa, cone/anéis/objetos nativos a 8 FPS. Efeitos reduzidos estáticos, sem corpo ofensivo ou sobrevivência. Advertência por falta de preparação aceita Subir/Voltar; ambas as preparações, recusa/insistência e reentrada cobertas. Fase só avança por viagem válida, nunca F6; recuperação usa recuperação → investigação sob preto → clímax após chegada confirmada. Narração do topo em y ≤ 480, textos completos confirmados uma vez e forma oficial de redemoinho. Saída sul por E retorna à investigação, preservando recursos, pistas, pintura e identidade.

E no furacão abre a cena Control real saci_turn_combat.tscn com prólogo, quadrado vermelho e retorno seguro em FromBattle (512,464), usando as APIs existentes open_scene/open_map. **Turnos, calma, captura e resoluções foram integrados na Task 2.20 abaixo**; nenhum menu fictício ou consumo antecipado. Assets atuais suficientes; sheet dedicado do furacão é substituição artística opcional. As 24 gravações pendentes não foram entregues.

**412/412 testes**, 28 scripts e 17.030 asserts, sem erros ou warnings de execução; 19/19 novos testes, incluindo física real dos pés, câmera sem vazio, regiões de atlas, inputs, cancelamentos, destinos indisponíveis, recuperação, reset e ida/volta de Control. Sintaxe da fábrica pura também aprovada por --headless --check-only. Prévias CPU limpo/caótico inspecionadas; revisão gráfica/sonora nativa continua em 2.23 e save em 2.22. Contrato: stages/stage_01_saci/CLIMAX_ACCESS.md. Logs: /tmp/entre_lendas_task219/. **Próxima: Task 2.22.**

## Task 2.20 — Batalha narrativa por turnos contra Saci

> Diretriz do usuário: usar um quadrado vermelho como representação provisória do Saci em batalha enquanto os assets definitivos são preparados; manter um ponto de substituição pela arte final.

**Depende de:** 2.3, 2.5–2.6, 2.9, 2.19. **Entrega:** `core/combat/`, `SaciCombatController` puro e `saci_turn_combat.tscn`.

A cena Control de 2.19 agora inclui a mecânica completa de turnos desta Task; os epílogos completos/encerramento permanecem em 2.21.

- [x] Implementar estados abertura → turno da protagonista → resposta do Saci → resolução. Bloquear inputs duplicados, validar ações antes de gastar itens e separar regras, dados e animação.
- [x] Menu pelo teclado revisado em 24/11/2026: Agir, Item e Confrontar. Agir reúne piada/adivinha, brincar, origem, elogio, ofertas possuídas de cachimbo/gorro e Propor amizade. Não há Poupar separado ou contadores visíveis. Submenus têm retorno; tentativas indisponíveis recebem resposta narrativa. Sem reflexo, timing, força ou arraste.
- [x] Calma 0–100: piada/adivinha +25, brincar +25, falar da origem +35 com três pistas lidas, elogiar +15 ou +25 se pintou, oferecer cachimbo +40 e devolver gorro leva a 100. Ganhos de cada ação são únicos por encontro; repetição gera fala sem ganho infinito. Valores ficam nos dados do encontro para ajuste.
- [x] Agir → Propor amizade pode ser tentado desde o início, sem bloqueio visual. Só resolve com calma interna 100 e preparação pacífica (cachimbo possuído ou oferecido + três pistas-base lidas). Hesitação, confiança e prontidão são descritas em diálogo, sem revelar números. Devolver gorro não salta a investigação.
- [x] Captura: peneira com cruz avança 0→1, Segurar Peneira ou mostrar o gorro avança 1→2, garrafa avança 2→3. Fora de ordem/faltando recurso, usar resposta narrativa sem consumir, travar menu ou avançar estágio. Gorro não é obrigatório.
- [x] Reservar recursos usados no encontro e confirmar consumo somente na resolução A/B; saída por Final C/falha recuperável devolve as reservas. Peneira com cruz e garrafa são comprometidas na captura; cachimbo/gorro oferecidos, na amizade. Não perder itens essenciais em tentativas incompletas nem duplicá-los na volta.
- [x] Respostas do Saci usam falas do ODT, brincadeiras de embaralhar opções por um turno e texto esverdeado/tremor opcional. Alterar ordem visual não pode fazer a confirmação executar outra ação; manter seleção pelo ID e sinalizar a travessura.
- [x] Sem HP a zerar ou Game Over obrigatório. Com ambas as preparações ausentes, três turnos sem avanço real levam ao Final C; avanço real reinicia o contador. Com rota disponível, permitir resolver ou recuar de forma recuperável. Definir efeito de trocar intenção: iniciar amizade desfaz contenção temporária, reinicia estágio de captura e libera sua reserva sem duplicar recursos.
- [x] **Aceite/testes:** `tests/test_stage_01_saci_combat_and_endings.gd` cobre todos os pré-requisitos, limites, repetição, três estágios, troca de intenção, recursos, recuperação C e opções embaralhadas. Testar a cena por input real além da lógica pura.

**Conclusão funcional (23/11/2026):** SaciCombatController puro e tipado (RefCounted), SaciEncounterData/.tres e SaciBattleEntry separam regras/dados/apresentação. Abertura → turno → texto de ação → resposta → resolução/retorno; inputs repetidos/eco e ações fora de fase recusados. Quatro menus por teclado, retorno nos submenus, motivo de indisponibilidade, calma 0–100 e ganhos únicos. Captura peneira → segurar ou mostrar gorro → garrafa; gorro opcional. Amizade exige 100, cachimbo possuído/oferecido e três pistas-base lidas; gorro sozinho não dispensa preparação. Trocar para amizade desfaz contenção e libera reservas da captura.

Itens reservados ficam na mochila. Só confirmar A/B consome peneira/garrafa ou cachimbo/gorro efetivamente oferecidos; captura não consome gorro mostrado nem ofertas da intenção anterior. Stage01State.resolve_ending aceita lote opcional e InventorySystem.consume_items remove tudo antes de notificar; reentrada/reset não publica moral antiga nem duplica consumo. Registro moral continua no WorldState existente, uma vez. Cancelar resultado, recuar, abortar ou C preserva recursos. Três turnos sem avanço, com ambas as preparações ausentes, abrem recuperação C; avanço real reinicia contador e qualquer preparação evita C forçado.

Respostas completas do roteiro via cópia local SaciBattleScript, conservando source_paragraphs. Travessura embaralha por um turno com foco por ID, texto esverdeado/tremor opcionais; nenhuma esquiva, HP ou Game Over obrigatório. HUD de batalha mantém inimigo visível acima do texto inferior paginado; Tab não abre mochila por baixo. Quadrado vermelho mantido; SaciBattleArt aceita fundo/SpriteFrames com clips por evento e fallback idle. O usuário produzirá a arte detalhada depois; briefing 128×128 e fundo 640×360 em assets/art/characters/folklore/saci/BATTLE_ART_BRIEF.md. Nenhuma arte/gravação gerada ou marcada entregue.

**453/453 testes**, 29 scripts e 17.529 asserts, sem erros ou warnings de execução; **41/41 específicos e 135/135 direcionados**, com três rotas reais por teclado, preparação, repetição, limites, estágios, troca de intenção, lote atômico, reentrada, reset, confirmação/cancelamento, seleção embaralhada, arte substituível e paginação/geometria. Sintaxe pura também aprovada por --headless --check-only. Todas as cenas de exploração/introdução, project.godot e roteiro-fonte idênticos ao snapshot; só saci_turn_combat.tscn foi atualizada. Prévia F6 sem progresso oferece retorno seguro. Logs: /tmp/entre_lendas_task220/. Contratos: core/combat/README.md e stages/stage_01_saci/SACI_TURN_COMBAT.md.

**Próxima Task: 2.21**, epílogos completos, créditos e conclusão. A/B já publicam resultado/fase e retornam à praça; não encenam ainda os epílogos nem concluem completed. C já retorna à investigação. Save em 2.22 e revisão gráfica/sonora nativa final em 2.23 continuam abertos.

## Task 2.21 — Epílogos A/B, recuperação C e encerramento da fase

**Depende de:** 2.2–2.6, 2.12–2.13, 2.20. **Entrega:** três desfechos completos e conclusão jogável.

- [x] A/Captura: apresentar peneira, luta do Saci, rolha/Pop, garrafa tampada e texto completo do ODT; arrumar casa/rua, desbotar desenhos e saturar cores de modo controlado, sem risada. Com quatro ou mais pistas lidas, incluir Você sabia o que ele era. Foi assim mesmo?
- [x] B/Amizade: reproduzir falas conforme cachimbo oferecido, gorro devolvido, empatia e mural pintado; comentário considera o símbolo escolhido. Saci promete arrumar e brincar amanhã; redemoinho vira pétalas, roupas voltam, grafites florescem e há risada alegre.
- [x] A/B: registrar exatamente uma vez `WorldState.register_entity_outcome(&"saci", WorldStateLogic.Outcome.CAPTURE/FRIENDSHIP)` e conclusão. Evitar reaplicar consumo, recompensa ou mudança moral ao carregar/reentrar no epílogo.
- [x] C/Incompleto: bocejo/Que tédio, casa quase organizada com relógio invertido; retornar a spawn seguro, preservar leitura, itens e flags. Manter POIs pendentes acessíveis, inclusive a escada do quarto quando apropriado. Não disparar créditos de conclusão nem registrar resultado moral definitivo.
- [x] Entregar epílogo explorável breve ou sequência guiada, objetivo final e tela Fase do Saci concluída para A/B; créditos da equipe/colega/assets e opções Voltar ao menu/Novo Jogo. Sem porta ou botão apontando a uma Fase 2 inexistente.
- [x] **Aceite/testes:** três desfechos, comentários condicionais, estados de cada mapa, registro único e C seguido por nova investigação e resolução A ou B.

**Conclusão funcional (23/11/2026):** saci_epilogue.tscn herda a praça/ladeira existente sem copiar ou alterar tiles, física, props, Player ou câmera. A/B na batalha agora oferecem Ver desfecho. Sequência guiada por teclado, com peneira/garrafa/rolha/fumaça nativas no A e Saci original/redemoinho em pétalas no B. Quadrado de batalha permanece, e apresentação final detalhada continua substituível por Resource.

Stage01EndingScript cria catálogo local a partir dos textos completos do ODT. A inclui garrafa/Pop e rua/casa em ordem; remorso só com quatro pistas-base lidas. B considera cachimbo/gorro realmente oferecidos, empatia e símbolo pintado, promessa e transformação. Stage01State grava fatos das ofertas na confirmação já existente; não há novo consumo nem registro moral no epílogo. Recibos por trecho só após confirmar todas as páginas permitem retomar sem repetir trechos concluídos. Concluir todos os textos avança uma vez a completed e abre Fase do Saci concluída, créditos da equipe/colaboração da introdução/assets, Voltar ao menu e Novo Jogo, sem Fase 2 inexistente.

StageEndingVisual aplica saturação controlada no A e luz quente no B, abaixo da HUD e sem modificar PNGs. Cidade/casa retornam à montagem organizada; roupas caóticas/pegadas somem. Mural desbota no A; no B flores nativas contornam quadros e preservam símbolo, usando o PNG de flores recebido no quadro 6 se ficou em branco. Captura pede silêncio de BGM/ambiente e bloqueia risada; B liga pétalas/risada via serviço existente, sem repetir efeitos ao recarregar conclusão. **Gravações continuam ausentes na Task 2.6/2.23; não foram entregues nem auditadas por escuta.**

C mantém recuperação investigativa, casa quase em ordem e relógio invertido; a garrafa pendente e pistas seguem acessíveis. A escada do quarto não é bloqueada pela crina na recuperação. O relógio da abertura conserva o movimento invertido do roteiro; somente A/B o restauram. Chegada C usa texto incomplete.clock uma vez por tentativa; voltar voluntariamente da ladeira não se confunde com o final da batalha. C não registra moral, abre créditos ou conclui fase, e pode ser seguido por A/B com recursos preservados.

**477/477 testes**, 30 scripts e 17.743 asserts, sem erros ou warnings de execução; **24/24 específicos finais e 145/145 direcionados**. Cobertura de três desfechos, condições, retomada, moral/consumo únicos, Novo Jogo/menu/créditos reais por teclado, mapas/colisão, garrafa e escada em C, símbolo/flores, paleta/silêncio, efeitos reduzidos e geometria da conclusão. Sintaxe pura aprovada por --headless --check-only. Todos os mapas/cenas existentes e project.godot idênticos ao snapshot. Testes de base detectaram perda anterior dos metadados do roteiro (referências de fonte, efeitos de leitura/tutorial); somente esses campos foram restaurados com a tabela de rastreabilidade e páginas do diário. Textos/escolhas/UIDs preservados; causa da perda não atribuída sem evidência.

Contratos: core/endings/README.md e stages/stage_01_saci/SACI_ENDINGS.md. Logs: /tmp/entre_lendas_task221/. Próxima: **Task 2.22 (pausa/checkpoints/save)**. Revisão gráfica/sonora nativa e conteúdo final continuam em 2.23; teste headless não substitui esse aceite.

## Revisão solicitada da batalha — 24/11/2026

Os sprites frontais recebidos foram integrados: idle (8 frames, loop), attack (13), hurt (9) e laugh (9), a 8 FPS. Margens simétricas de AtlasTexture alinham canvas em 160×160 sem alterar PNGs. Reações pontuais retornam a idle; ações amigáveis solicitam laugh, respostas/travessuras usam attack e captura usa hurt. Os nove frames de risada recebidos em battle/laughing estão ligados ao clipe laugh: brincadeiras, origem, elogio, ofertas e amizade aceita; sem loop e com retorno a idle.

O GIF 640×360 recebido tem 30 frames de 100 ms. Atlas e SpriteFrames preservam todos os pixels, ordem e ritmo (10 FPS, loop de 3 s); fundo cobre viewport e congela com efeitos reduzidos. Quadros comparados em RGBA, manifesto de hashes junto à fonte. O quadrado fica oculto na produção com arte válida.

Agir substitui Interagir/Brincar e contém toda aproximação amigável, inclusive ofertas e Propor amizade. Esta ação não fica cinza no início: o Saci responde narrativamente quando ainda não está pronto. Calma, estágio de captura e turnos continuam internos; Status e explicações numéricas saíram da UI. Ganhos únicos, investigação, três etapas de captura, reservas, consumo atômico e epílogos permanecem. Menus mantêm foco por ID quando embaralhados.

**Validação:** integração inicial com 485/485 testes do projeto, 30 scripts e 18.014 asserts; após receber a risada, 74/74 direcionados (50 combate e 24 epílogos), 1.059 asserts, sem erros ou warnings de execução. Godot 4.7.2 / GUT 9.6.1 headless. Sintaxe pura aprovada; pixels do GIF e preservação de mapas/configuração/fontes verificados. Logs: /tmp/entre_lendas_battle_art/.

Metadados de fonte/leitura/tutorial estavam ausentes do roteiro no início desta revisão; foram restaurados com a tabela de rastreabilidade e páginas existentes, preservando falas, escolhas e UIDs. Mapas de exploração, configuração principal e PNGs/GIF originais idênticos ao snapshot. Revisão gráfica nativa indisponível no ambiente sem acesso ao display; não aprova o aceite final de 2.23. Contratos: core/combat/README.md, stages/stage_01_saci/SACI_TURN_COMBAT.md e assets/art/characters/folklore/saci/BATTLE_ART_BRIEF.md. Próxima Task continua 2.22; não foi executada nesta revisão.

## Task 2.22 — Pausa, checkpoints e retomada da fase

**Depende de:** 2.2–2.5, 2.20–2.21. **Entrega:** pausa e save/load de pontos narrativos estáveis.

- [x] Adicionar pausa por Esc quando não houver modal prioritário: Retomar, Opções e Voltar ao menu com confirmação. Fechar diálogo/inventário primeiro; não disparar pausa por baixo deles.
- [x] Salvar em `user://` uma versão de dados: fase, mapa/spawn seguro, inventário/quantidades, registros de coleta, diário, puzzles, empatia, pintura, resultado e checkpoint de conclusão. Não serializar Nodes ou recursos arbitrários como estado de sessão.
- [x] Criar checkpoints depois da chegada à cidade, do despertar, de marcos de investigação e da resolução. Não salvar em meio a tween, troca de cena, animação crítica ou reserva de item de batalha; ao interromper combate, retomar de estado estável sem perda/duplicação.
- [x] Mostrar Continuar somente com save válido; validar versão, IDs e caminhos antes de carregar. Arquivo ausente/corrompido falha com mensagem e menu utilizável, sem quebrar Novo Jogo. Gravar de modo seguro e preservar opções de áudio separadas do progresso.
- [x] Novo Jogo pede confirmação se substituir uma partida salva; a confirmação pertence ao jogador no menu, não a uma aprovação da implementação. Reset limpa todos os flags e não herda final anterior.
- [x] **Aceite/testes:** `tests/test_stage_01_save.gd` cobre round-trip, reset, save inválido, checkpoint antes do combate, retomada de epílogo sem repetir moral e retorno de C com recursos íntegros.

**Validação da Task 2.22:** pausa, gravação JSON com versão, Continuar e Novo Jogo testados por CLI headless. Os 11 testes específicos cobrem primeira chegada, prioridade de Esc, round-trip, arquivo inválido, reset, reservas de batalha, epílogo e recuperação C. Contrato de retomada e controles em `stages/stage_01_saci/CHECKPOINTS.md`. Próxima: Task 2.23.

## Task 2.23 — Acabamento de arte, áudio, texto e experiência

**Depende de:** 2.4–2.22; inventário de faltas pode avançar antes. **Entrega:** conteúdo final da fase sem placeholders críticos.

- [ ] Consolidar lista de assets por caminho, tamanho, animação, uso e origem/licença: páginas ausentes do livro, Saci/redemoinho, seis grafites/símbolos, objetos caóticos, roupas/gorros, pistas, terraço, efeitos de pétalas e áudio. Separar falta funcional de diferença estética opcional em relação ao concept.
- [ ] Integrar os arquivos finais fornecidos/gerados pelo fluxo autorizado; preservar templates e inspirações, organizar por domínio e atualizar referências sem quebrar imports/UIDs. Não gerar arte com ferramenta diferente da solicitada pelo usuário.
- [ ] Revisar todos os textos do ODT adaptados, pontuação/acentos, consistência do nome da protagonista, pronomes e nomes dos itens, sem comentários editoriais, repetições ou promessa de ação ausente.
- [ ] Revisar tela inteira do menu, inventário, diário, diálogo e combate em 640 × 360 e formatos de janela distintos. Foco de teclado sempre visível, texto sem corte, ícones limpos e indicação de voltar/confirmar.
- [ ] Revisar todos os mapas/estados visualmente no Godot: caminhos, profundidade, telhados/sombras acima da protagonista, colisões nos pés, nenhuma zona cinza visível pela câmera e spawn livre. Não alterar a composição manual por conveniência do roteiro.
- [ ] **Aceite:** checklist visual/sonoro realizado; nenhuma pendência essencial marcada concluída só porque lógica headless passou. Assets cosméticos opcionais restantes devem ser explicitamente listados.

## Task 2.24 — Validação do início ao fim e build da Fase 1

**Depende de:** todas as anteriores. **Entrega:** fase concluída e pacote executável verificável.

- [ ] Executar toda a suíte GUT existente e nova, com 100% de aprovação, sem erros, warnings de scripts ou Nodes órfãos. Atualizar expectativas antigas somente quando o comportamento de produto mudou; não apagar testes para ocultar regressão.
- [ ] Criar `tests/test_stage_01_full_flow.gd` exercitando menu → introdução → cidade → casa → conversa → desmaio → investigação → clímax → A/B; cobrir também C → recuperar → concluir, usando inputs/eventos de produto em marcos reais.
- [ ] Cobrir combinações: empático/não empático; mural pintado/não pintado; cachimbo da casa/praça; gorro pego/deixado; quitandeira antes/depois do muro OU bonde; POIs em ordens diferentes; save/Continuar; segundo Novo Jogo após um final.
- [ ] Jogar manualmente A, B e C sem comandos de debug, mouse obrigatório ou desbloqueio artificial; conferir som, leitura, ritmo de cenas, créditos e retorno ao menu. Automação não substitui essa revisão visual.
- [ ] Criar preset de export para a plataforma de entrega, verificar templates de export e empacotar somente assets de produção. Se faltarem templates, registrar dependência real e não marcar a build pronta.
- [ ] Testar o executável fora do editor: abrir no menu, iniciar, salvar/retomar, concluir e sair. Documentar controles, versão/plataforma, build, testes executados e pendências opcionais no README da fase.
- [ ] **Aceite final:** a fase do Saci inteira pode ser terminada a partir de Novo Jogo e reproduzida a partir de um estado limpo. A conclusão não depende de fases futuras, sprites de teste ou acesso ao editor.

## Matriz de cobertura do documento original

| Trecho/necessidade | Tasks responsáveis |
| --- | --- |
| Menu com capa e Novo Jogo, ausente no ODT | 2.1, 2.22 |
| Cena 1: livro, tutorial, brilho e transporte | 2.3–2.4 |
| Cena 2: chegada, bonde, placa, janela e entrar/recusar | 2.7 |
| Cena 3: sofá, relógio, leite, quarto, cachimbo e garrafa | 2.8 |
| Cena 4: três respostas iniciais, dois ramos seguintes e empatia | 2.9–2.10 |
| Cena 5: redemoinho e desmaio | 2.11 |
| Cena 6: cenário caótico, bilhete, crina, grafite e garrafa vazia | 2.12 |
| Cena 7: narração, rua caótica, pegadas e exploração livre | 2.13 |
| POI 1 varal e POI 5 cavalo/porteira | 2.14 |
| POI 2 praça/cachimbo | 2.15 |
| POI 3 mural completo e pintura | 2.16 |
| POIs 4 e 7 bonde/bambuzal | 2.17 |
| POI 6 quitandeira e receita | 2.18 |
| Diário e página bônus Dia do Saci | 2.5 |
| Cena 8: ladeira, encontro e escolha adaptada a turnos | 2.19–2.20 |
| Captura, amizade, falas condicionais e recuperação incompleta | 2.21 |
| Áudio, opções, pausa, save, acabamento, créditos e build | 2.6, 2.21–2.24 |

## Validação técnica durante as implementações

Validar sintaxe dos scripts alterados e executar os testes pertinentes a cada entrega; ampliar para toda a suíte nos marcos de integração e no aceite final. Scripts que dependem de Autoloads devem ser compilados no contexto real do projeto/GUT; um `--check-only` isolado que não inicializa WorldState não substitui esse teste.

```bash
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

Em ambiente CLI com diretórios de usuário restritos, apontar `XDG_DATA_HOME` e `XDG_CONFIG_HOME` para diretórios temporários graváveis, sem alterar `project.godot`. Registrar comando, resultado e limitações reais. Esta revisão de planejamento não marca nenhuma implementação nova como concluída.
