# Fase 1 — O Saci-Pererê: design e contrato de implementação

> Revisão de 20/11/2026, incluindo a Task 2.17 funcional. A Task 2.16 permanece pendente de arte. Fonte narrativa: `Fase 1 - Saci.odt`, adaptado para RPG top-down inspirado em Undertale, EarthBound, Mother 3 e Omori. A ordem das entregas está em `.agents/tasks/sprint_02_stage_01.md`. Orientações mais recentes do usuário prevalecem.

## 1. Escopo e situação atual

A fase começa no menu do jogo, passa pela introdução do livro da colega, pela exploração de Santa Teresa e da casa, pela investigação das travessuras e pelo confronto narrativo com o Saci. Captura e amizade encerram o capítulo com epílogo e créditos; o desfecho incompleto permite investigar e tentar novamente.

Já implementados: menu/Novo Jogo (Task 2.1), fundação de estado narrativo e catálogo completo de textos (Task 2.2), sistema reutilizável de diálogos e coordenação de cutscenes (Task 2.3), introdução do livro por teclado ligada à cidade (Task 2.4), diário por teclado e pistas únicas (Task 2.5), controle de áudio/acessibilidade (Task 2.6, arquivos sonoros e mistura final pendentes), chegada narrativa e primeira entrada na casa (Task 2.7), Player, inventário/combinação, mapas conectados e fade. O catálogo não executa diálogos sozinho: o HUD abre uma DialogueSession e um DialogueContext valida condições/efeitos; CutsceneCoordinator coordena apresentação, sem Player obrigatório. Distribuição narrativa dos itens e desbloqueios nos POIs, encenação de cada cena, puzzles, batalha e epílogos serão ligados ao jogo nas próximas tasks. A introdução usa os textos `book.open → book.saci → book.light`, preserva a composição recebida e chega à cidade por E/Enter ou skip por Esc. `SceneTransition.open_map()` registra `book_finished`, aplica `scene_2_sunset` e posiciona no `PlayerEntrySpawn` sob preto, antes de liberar movimento. Cinco imagens de páginas ainda faltam; a alternativa textual não conclui a arte final da Task 2.23. Auditoria e limites gráficos em `stages/stage_01_saci/BOOK_INTRO.md`. A prévia isolada `ui/dialogue_preview.tscn` permite testar por F6 sem alterar o estado real.

As mecânicas de primeira pessoa, parkour, pulo/plataformas, barra de Aproximação, esquiva obrigatória na exploração, captura por timing/força e arrastar garrafa foram descartadas. O confronto será por turnos, com escolhas e itens. Não criar uma segunda versão de inventário, Player ou WorldState.

## 2. Cenas e mapas que devem ser preservados

| Cena | Papel |
| --- | --- |
| `ui/main_menu.tscn` | Entrada por F5, capa original `assets/art/menu/menu_cover.jpeg`, Novo Jogo, Opções, Créditos e Sair. |
| `stages/stage_01_saci/scene_01_book_intro.tscn` | Livro da colega: teclado, leitura e saída funcional na Task 2.4; composição preservada e cinco páginas de arte ainda pendentes. |
| `stages/stage_01_saci/santa_teresa_map.tscn` | Bairro atual baseado em concept_street, **1024 × 576 px (32 × 18 tiles de 32 px)**. Cena 2 e hub da Cena 7. |
| `stages/stage_01_saci/house_interior.tscn` | Térreo com sala, cozinha e escada; Cenas 3–6 e retorno dos epílogos. |
| `stages/stage_01_saci/house_bedroom.tscn` | Quarto separado, conectado pela escada. |
| `stages/stage_01_saci/house_backyard.tscn` | Quintal separado, acessado pela cozinha: varal, cavalo, galinhas e porteira. |
| `stages/stage_01_saci/saci_climax.tscn` | **Implementada em 2.19:** ladeira/terraço 1024×1280, estados limpo/caótico e saída norte conectada. |
| `stages/stage_01_saci/saci_turn_combat.tscn` | **Implementada em 2.20:** batalha por turnos, quadrado vermelho substituível, captura/amizade/recuperação. |

A planta anterior de 1920 × 2240 e suas coordenadas não são mais instruções de montagem. Não reconstruir o bairro para recuperá-las. Usar os TileMapLayers, grupos, colisões e marcadores reais dos mapas; ajustar interações ao desenho manual. O portão/muretas removidos diante da casa na cidade não devem ser recriados. O placeholder `scene_02_santa_teresa_placeholder.tscn` é um nó vazio recebido, sem participação no fluxo de Novo Jogo.

`HouseLevel` em `house_level.gd` coordena portas/escadas existentes. O serviço persistente `WorldState.scene_transition` oferece `travel_to()` para mapas com Player/spawn, `open_scene()` para telas sem Player e `open_map()` para entrar em mapa a partir de Control, com fase/evento/spawn explícitos sob fade. Não inventar um `house_interior.gd` já existente nem duplicar o serviço de fade.

## 3. Estado da sessão e API real

`WorldState.stage01` é uma instância única de `Stage01State` (`core/stages/stage_01_state.gd`, `RefCounted`). O inventário continua em `WorldState.inventory`; o registro moral continua em `WorldStateLogic`.

- `WorldState.start_new_game()`: limpa sessão e ativa `book_intro`; chamado pelo menu sob o fade.
- `WorldState.reset()`: limpa tudo e deixa o roteiro inativo, preservando o uso dos mapas por F6 para edição/testes.
- `stage01.advance_to(next_phase)`: avança somente pela transição narrativa válida. Carregar um mapa ou atravessar uma porta não avança nem regride a história.
- `stage01.changed` e `phase_changed`: notificam os consumidores; mapas reaplicam a aparência sem alterar a fase global.
- `stage01.resolve_ending(...)`: valida clímax/preparação, registra o resultado uma vez e emite `ending_resolved`; WorldState chama o registro moral existente.
- A API moral correta é `WorldState.register_entity_outcome(&"saci", WorldStateLogic.Outcome.CAPTURE/FRIENDSHIP)`. **Não existe `WorldState.Choice`.** Para resolver a Fase 1, usar `stage01.resolve_ending()` e evitar registros paralelos divergentes.

Fases válidas:

```text
book_intro → scene_2_sunset → scene_3_house_clean → scene_4_dialogue
→ scene_5_whirlwind → scene_6_house_chaos → scene_7_street_hub → scene_8_climax

scene_8_climax → incomplete_recovery → scene_7_street_hub → nova tentativa
scene_8_climax → epilogue_capture OU epilogue_friendship → completed
```

Epílogos só são acessíveis pela resolução validada, não por `advance_to()` diretamente. Saltos, regressões, repetição da fase e IDs desconhecidos retornam false. `climax_attempts` conta entradas reais no clímax.

Consultas de progresso: `phase`, `active`, `objective`, `saci_empatico`, `muro_pintado`, `muro_simbolo_escolhido`, `viu_muro_ou_bonde`, `peneira_entregue`, `gorro_obtido`, `cachimbo_memoria`, `garrafa_aberta`, `pistas_saci_lidas` e `final_outcome`. Alterar por métodos, não atribuir flags por fora.

- `mark_empathy()` registra a escolha da Cena 4 uma única vez.
- `paint_mural(gorro/bambu/redemoinho)` preserva a primeira pintura no hub.
- `record_event(id)` registra narrações vistas e efeitos únicos; `has_event(id)` consulta. `pipe_memory` identifica a memória do cachimbo; `bottle_opened` é reservado à passagem para a Cena 4.
- `mark_tram_seen()` e `read_mural_panel(1…6)` registram a investigação apropriada no hub.
- Coleções retornadas pelos getters são cópias; não manter um contador de pistas paralelo.

A persistência da Task 2.2 é entre mapas da **mesma sessão**. Save/load em disco pertence à Task 2.22. Novo Jogo não apaga preferências de áudio.

## 4. Aparência derivada por mapa

`get_map_visual_state(map_id)` é consulta pura para `house_interior`, `house_bedroom`, `house_backyard` e `santa_teresa_map`.

- Antes do caos: casa/quarto/quintal recebem `house_clean`; cidade recebe `scene_2_sunset`.
- Cenas 6–8: interiores/quintal recebem `house_chaos`; cidade recebe `scene_7_street_hub`.
- Recuperação incompleta: `incomplete_recovery`, preservando investigação, leitura, itens e possibilidade de concluir.
- Após resolução A/B, inclusive em `completed`: `epilogue_capture` ou `epilogue_friendship` permanece associado ao resultado.

`HouseLevel.applied_story_state` e `story_state_applied` expõem essa aplicação em cada carregamento/mudança. A cidade já respeita entardecer `#ffdfb3` e hub `#9eaab8` quando a sessão está ativa; F6 conserva a aparência de edição.

Os grupos caóticos atuais ainda não contêm toda a arte. **Não esconder os móveis desenhados para exibir um grupo vazio.** `story_variants_ready` fica false até a Task 2.12 completar as variantes; ao habilitá-la, visibilidade e presença física devem mudar juntas. As colisões das saídas precisam continuar alcançáveis em todos os estados. O bloqueio por crina jamais pode aprisionar quem já está no quarto.

## 5. Roteiro completo em Resources

`core/dialogue/stage_01/stage_01_script.tres` contém **130 entradas e 37 escolhas**: oito cenas, todos os ramos principais, sete POIs, diário e três desfechos. `DialogueEntry`, `DialogueChoiceData` e `Stage01Narrative` são Resources de dados. DialogueContext avalia condições de flags/itens/pistas e executa efeitos explícitos; carregar o catálogo não os executa. DialogueSession separa revelar, avançar e decidir, com efeitos únicos por fala/resposta/etapa. Viagens e eventos específicos (`enter_house`, `open_bottle`, `enter_climax`) exigem callbacks registrados pelo controlador da respectiva cena; IDs desconhecidos falham sem simular sucesso. API e contrato do coordenador: `core/dialogue/README.md`.

`text` é fala/narração exibível. `stage_direction` contém rubricas de câmera, animação e adaptação, separadas para não aparecerem como texto do jogo. `source_paragraphs` referencia os parágrafos do ODT, incluindo títulos/tabelas, a partir de 1. A cobertura e as adaptações estão em `core/dialogue/stage_01/README.md`.

| Cena | Conteúdo que deve ser encenado |
| --- | --- |
| 1 — Livro | Leitura de Lendas do Brasil, últimas páginas sobre Saci, brilho, letras caindo e transporte. Cutscene da colega reutilizada, leitura por teclado e skip até a cidade implementados; completar arte/revisão gráfica na Task 2.23. |
| 2 — Rua | Implementada na Task 2.7: chegada/tutorial únicos após o fade, objetivo no HUD, bonde com banco quente, placa do atlas existente, janela com movimento opcional e descrição da risadinha. Porta entreaberta Sim/Ainda não; concluir texto de fumo/madeira entra na casa organizada sob fade. Gravação da risadinha ainda pendente. |
| 3 — Casa organizada | Narração de entrada, sofá/poeira, relógio ao contrário, leite azedo/data atual, cama/crina no quarto. Memória completa do cachimbo: bambu, sete anos, 77 anos, cogumelo, Saci-Cererê. Guardar/Colocar de volta. Garrafa: Abrir/Deixar, suspense sem loop automático que prenda o jogador. |
| 4 — Saci | Aparição da fumaça e do Saci com redemoinho, conforme a arte oficial confirmada pelo usuário. Primeira escolha: curioso / quem é você / ficou preso muito tempo (empatia). Parte comum sobre ouvir o mundo mudar e o livro contar errado. Segunda escolha: sua versão / planos. Despedida e pista do vento que faz curva. |
| 5 — Redemoinho | Giro, saída pela porta, vento crescente, tremor opcional, vinheta e desmaio. Aplicar caos sob tela preta e revelar a protagonista em spawn seguro. |
| 6 — Despertar | Almofada no lustre, relógio caótico, leite/carinha, quarto bloqueado por crina, bilhete na estante, garrafa vazia caída e grafite Quem perde o gorro perde o rumo. Saída e objetivo Descobrir o que aconteceu. |
| 7 — Investigação | Rua caótica, pegadas e sete POIs em ordem livre, com retorno à casa/quintal sem repetir efeitos. |
| 8 — Clímax | Aviso de preparação, subida, terraço/furacão, diálogo e encontro por turnos. A/B concluem o capítulo; C devolve à investigação. |

Preservar humor, suspense e falas longas. As influências culturais são apresentadas como versões e interpretações da lenda, sem reduzir a origem a uma única explicação. Corrigir o título antigo de “três quadrinhos” para seis quadros e remover o ramo duplicado da quitandeira. A enumeração do varal contém cinco grupos, embora anuncie seis; não inventar um requisito extra.

## 6. Itens narrativos e prevenção de duplicação

Os seis `.tres` existentes continuam em `core/inventory/items/stage_01/`. Não refazer a combinação implementada.

| ID | Origem final e regra |
| --- | --- |
| `cachimbo_fumo` | Casa organizada OU banco no hub. Uma única identidade, mesmo após oferecer/consumir; memória, coleta e leitura são registros distintos. |
| `garrafa_vazia` | Chão perto da estante, somente depois de abrir a garrafa e despertar. |
| `fita_vermelha` | Porteira do quintal durante investigação. Não abre saída para um mapa inexistente. |
| `gorro_saci` | Puzzle do varal; um verdadeiro parado, morno e com cheiro de fumo, seis falsos balançando. |
| `peneira` | Entrega única da quitandeira depois de ver mural OU bonde. Não entregar de novo após combinar. |
| `peneira_cruz` | Somente pela combinação de peneira + fita vermelha no inventário. |

`can_grant_quest_item()`/`grant_quest_item()` validam fase, condição e identidade já recebida. Inventário não deve publicar um estado que permita uma segunda entrega reentrante. Itens de teste ainda posicionados na casa serão retirados do fluxo narrativo na Task 2.8; não ativá-los como distribuição final.

Manter inventário inicial vazio, sem limite de slots que descarte recursos essenciais; ícones limpos na UI e brilho apenas no mapa. Preservar navegação por teclado, fundo full-screen, opções Examinar/Ler/Combinar e confirmação da receita. Não usar “item [nome]” de modo redundante.

## 7. Diário: desbloquear não é ler

| ID da pista-base | Fonte |
| --- | --- |
| `clue_origem_saci` | Memória do cachimbo, na casa ou praça. |
| `clue_poder_gorro_parede` | Grafite da casa caótica. |
| `clue_gorro_vermelho` | Puzzle do varal no quintal. |
| `clue_mural_origens` | Leitura dos cinco quadros informativos; conta uma pista, não cinco. |
| `clue_inquerito_1917` | Jornais no bonde. |
| `clue_crina_cavalo` | Cavalo no quintal. |
| `clue_bambu_rachado` | Gomo rachado no bambuzal. |

`unlock_clue(id)` só disponibiliza a página. `mark_clue_read(id)` registra o término da apresentação/leitura da entrada, sem repetir contagem. `pistas_saci_lidas` é derivado dos IDs únicos lidos; descrições genéricas e páginas de teste não geram pistas extras.

Ler as sete pistas-base desbloqueia `clue_dia_do_saci_bonus` (Dia do Saci, 31 de outubro). Ler essa página não eleva o contador para oito. Não desbloqueá-la diretamente antes das sete. A Task 2.5 integrou `WorldState.journal` e oito Resources em `core/journal/` ao inventário existente. Tab abre a mochila; J alterna o diário, também acessível por ↑ no topo, ←/→ e E/Enter. NOVA/LIDA e o contador usam o mesmo Stage01State. Examinar não conta leitura; E/Enter após o último trecho medido com a fonte confirma o texto integral. Esc/Tab/troca de seção interrompem sem marcar. Os oito `journal.*` correspondentes têm condição de desbloqueio e efeito ao concluir; `mural.panel_1`…`mural.panel_6` registram somente textos terminados, com uma pista agregada após 1–5. Trocar de cena/HUD preserva a sessão, Novo Jogo limpa; save em disco permanece em 2.22. As próximas tasks ainda ligarão os POIs aos desbloqueios, sem antecipar recompensas. Contratos e 16 testes específicos: `core/journal/README.md`.

## 8. Sete pontos de interesse

1. **Varal/quintal:** roupas pingando sem vento; meias desencontradas, camisa invertida, vestido/bilhete, poste e sete gorros. Pegar/Deixar o verdadeiro, micro-redemoinho e silêncio de três segundos com retorno musical mais grave. Deixar permite voltar.
2. **Praça/banco:** cachimbo e fumo como segunda oportunidade; não repetir memória nem recompensar outro cachimbo se já recebeu na casa.
3. **Mural:** quadro 1 menino da mata; 2 bambu/sete anos; 3 capoeira/influências africanas em versões da lenda; 4 gorro/influências europeias; 5 vento/travessuras; 6 espaço aberto e pincel. Qualquer quadro visto dá confiança à quitandeira; a pista agregada exige ler 1–5. Pintar/Deixar em branco; Gorro/Bambu/Redemoinho preservado e comentado no final. Sincronizar brilho do quadro 2 e bambuzal.
4. **Bonde:** jornais do inquérito de 1917 e página sobre relatos enviados a Monteiro Lobato; também libera confiança da quitandeira sem exigir o mural.
5. **Cavalo/porteira:** crina trançada e cansaço, página sobre travessuras e fita vermelha. Preservar cavalo comendo e duas galinhas caminhando/comendo.
6. **Quitanda:** NPC parada em idle_down atrás do balcão, interação por E, ramos sobre ter visto o Saci e como pará-lo; receita da avó e peneira única após a condição. Antes da condição, orientar investigação. Repetir conversa não dá outra peneira.
7. **Bambuzal:** gomo rachado, mãozinha, vento/risadinha e página de nascimento; passagem acessível entre as moitas existentes.

## 9. Clímax e batalha por turnos

A saída norte está ligada a saci_climax.tscn desde a Task 2.19: 1024 × 1280, praça do concept com dois lances de escada, patamar, jardins, casas e muretas. Visita limpa antes do caos; pegadas/vento/furacão durante investigação e recuperação. O marcador legado fora do bairro continua sem uso. Não há desafio de sobrevivência para chegar ao Saci.

Preparação de captura: `is_capture_prepared(inventory)` exige peneira com cruz + garrafa vazia. Preparação pacífica: `is_friendship_prepared(inventory, pipe_offered)` exige cachimbo possuído/já oferecido + três pistas-base lidas. Se nenhuma estiver satisfeita, perguntar **“O vento diz que ainda tem coisa para ver. Subir assim mesmo?”**, Subir/Voltar. Insistir é permitido.

Na borda do furacão, E inicia a transição para batalha. A máquina de estados implementada na Task 2.20 faz abertura → turno da protagonista → resposta do Saci → resolução, com menus por teclado:

- **Interagir/Brincar:** piada/adivinha +25; brincar +25; contar origem +35 com três pistas lidas; elogiar +15 ou +25 se pintou. Ganho único por ação no encontro, sem repetir para acumular infinitamente.
- **Item:** cachimbo oferecido +40 de calma; devolver gorro leva a 100, mas não substitui preparação pacífica. Itens de captura respeitam a sequência abaixo.
- **Confrontar:** com peneira contendo o Saci, muda para Segurar Peneira. Sem recurso apropriado, resposta narrativa sem avanço ou consumo inválido.
- **Amizade/Poupar:** disponível para resolver com calma ≥100 e preparação pacífica válida.

Captura: peneira com cruz 0→1; segurar peneira OU mostrar gorro 1→2; garrafa 2→3. O gorro é facilitador opcional. O controlador de combate valida a etapa final e chama `resolve_ending()`; a fundação de estado não simula a batalha.

Reservar recursos durante o encontro e consumi-los somente ao confirmar A/B. Retorno C/falha recuperável libera reservas sem duplicar/perder itens. Mudar para amizade desfaz a contenção temporária e libera a reserva da captura. Respostas do Saci podem embaralhar opções por um turno ou alterar visual do texto, mantendo seleção pelo ID, legibilidade e opção de reduzir efeitos.

**Diretriz do usuário:** usar um **quadrado vermelho como representação provisória do Saci em batalha**, com ponto de substituição pelo asset final. Essa exceção não exige gerar sprites de combate agora e não substitui a arte de exploração existente.

## 10. Finais e recuperação

- **A/Captura:** o controlador conclui os três estágios, valida os recursos e resolve CAPTURE. Falas da peneira/rolha, garrafa pesada, casa/rua organizadas, desenhos desbotados, paleta saturada e silêncio. Com quatro pistas-base lidas, mostrar “Você sabia o que ele era. Foi assim mesmo?”. Moral -1 para Saci, uma única vez.
- **B/Amizade:** calma 100 e preparação pacífica; o controlador resolve FRIENDSHIP. Falas condicionais de cachimbo, gorro, empatia e símbolo pintado; promessa de arrumar e brincar amanhã, pétalas, flores no muro e risada alegre. Moral +1 para Saci, uma única vez.
- **C/Incompleto:** após três turnos improdutivos com ambas as preparações ausentes, Saci se entedia. Voltar a uma chegada segura, casa quase organizada/relógio invertido, mantendo investigação, itens, leitura e flags. Não registrar moral nem concluir o capítulo; permitir nova tentativa. O contador de turnos pertence ao SaciCombatController; o estado aceita a transição de recuperação, integrada ao contador de turnos da Task 2.20.

A/B preservam o resultado em `completed`, seguem para conclusão/créditos e permitem voltar ao menu/Novo Jogo, sem depender de uma Fase 2 inexistente. Registro moral e consumo não podem se repetir ao carregar o epílogo.

## 11. Referências de posição atuais

| Referência no bairro | Posição atual |
| --- | --- |
| `SpawnPoints/PlayerEntrySpawn` | (512, 448), olhando para cima. |
| `SpawnPoints/FromHouseInterior` | (856, 368), olhando para baixo, fora do gatilho. |
| `Transitions/EnterHouse` | Centro (856, 340), área 40 × 16; fachada/porta em (856, 336). |
| Banco / bonde | (512, 384) / ponto de interesse (176, 304). |
| Muro / marcadores dos quadros | Ponto de interesse (800, 160); usar Panel01…Panel06 existentes. |
| Quitanda / quitandeira | Balcão (144, 536), NPC (144, 528), aproximação frontal (144, 560). |
| Passagem do bambuzal | (880, 544). |
| Saída norte / ladeira | Gatilho (512,56), subir; FromClimax (512,144), para baixo. |

Consultar `stages/stage_01_saci/SANTA_TERESA.md` e o README dos mapas para portas, spawns e detalhes de edição. Se o usuário mover um objeto, prevalece o desenho atual: reposicionar seu componente e marcador sem refazer o cenário.

## 12. Validação e referências técnicas

`tests/test_stage_01_state_and_items.gd` cobre a fundação, o catálogo e a ida/volta real entre mapas. Os testes de navegação, câmera, inventário, Player e menu continuam obrigatórios. A correção das sobrescritas editáveis da cidade inclui teste de reempacotamento para não perder limites de câmera e área da porta ao salvar novamente.

```bash
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

Detalhes da API: `core/stages/README.md`. Rastreabilidade do ODT: `core/dialogue/stage_01/README.md`. O encerramento da Task 2.2 não significa que as próximas sequências já estejam encenadas; implementar uma Task por pedido, com validação a cada entrega.

## 13. Áudio e acessibilidade — controle funcional da Task 2.6

`AudioManager` é o único serviço de áudio; `default_bus_layout.tres` define Master/Music/SFX. `AudioDirector` é a lógica pura de uma BGM com fade, sem sobrepor músicas. Menu, livro, mapas e fases selecionam contexto; SFX e áudio posicional usam SFX. `MenuPreferences` compartilha volumes/mudos, velocidade do texto 15–120 caracteres/s e redução de tremor/flashes, persistidos fora do progresso. Opções rolam por foco de teclado. Livro e CutsceneStep.intense_effect preservam texto/duração/lógica ao omitir apresentação intensa.

Concessão narrativa única do gorro dispara silêncio de 3.000.000 µs, usando tempo monotônico e processamento mesmo com mapa pausado. Trocar de mapa durante o efeito atualiza a faixa de retorno; fim usa pitch 0.85 e conserva volumes/mudos atuais. Reset/Novo Jogo/menu cancelam o efeito. O puzzle e suas pistas textuais serão ligados na Task 2.14.

Validação funcional: 12/12 testes específicos, 196/196 no projeto, sem erros ou warnings. **Áudio final pendente:** pasta sem gravações, catálogo com 24 streams ausentes e origem/licença ainda não fornecidas; mistura e revisão gráfica nativa não aprovadas. Não contar infraestrutura como trilha entregue. Inventário de faltas: `assets/audio/README.md`; API e testes: `core/audio/README.md`.

## 14. Chegada e primeira entrada — Task 2.7

`SantaTeresaMap` coordena a Cena 2 sem reconstruir o mapa. Só na cena atual e após concluir o fade, `city.arrival` apresenta narração/tutorial, sem permitir que Esc/Tab abram outro modal por baixo. `intro_city` é registrado depois do último trecho; revisitas não repetem a chegada. HUD mostra objetivo na exploração. `NarrativeInteractions` acrescenta áreas de bonde, placa e janela; permanecem independentes dos desbloqueios investigativos e são desativadas após o caos. Quitandeira inicial orienta para a casa, sem entregar peneira. A Task 2.19 acrescenta visita limpa, sem avanço nem encontro, e acesso investigativo ao clímax.

SceneDoor aceita roteiro opcional. `city.door` oferece Sim/Ainda não; recusar mostra hesitação e restaura controle. `enter_house` é consulta transitória em DialogueContext.transient_effects, revalidada em cada tentativa. Só concluir `city.enter` pede SceneTransition.open_map para house_interior/FromCity, avança scene_3_house_clean e registra house_entered sob preto. Destino/spawn inválidos não avançam e permitem nova tentativa; interrupção do fade restaura movimento anterior. Retorno pela porta habitual mantém inventário, leitura e fase, usa FromHouseInterior seguro e não repete introdução.

12/12 testes específicos e 208/208 no projeto, sem erros ou warnings. Comparação confirmou os 332 blocos de nós/48 sub-recursos anteriores da cidade preservados; mapas da casa e project.godot intactos. A placa usa madeira do atlas de produção e fonte pixel; nenhuma arte nova foi gerada. Risadinha posicional tem integração/texto, mas a gravação e a revisão gráfica/sonora final continuam pendentes. API, posições e aceite funcional: `stages/stage_01_saci/CITY_ARRIVAL.md`. Próxima Task: 2.8.

## 15. Casa organizada e memória — Task 2.8

HouseInvestigation estende HouseLevel no térreo/quarto sem refazer mapas. Narração única só após o fade; sofá/relógio invertido/leite azedo/cama com crina por E. NarrativePipe usa a mesma identidade narrativa para casa e banco: memória, desbloqueio, leitura e concessão separados. Recusa permite coleta posterior; coleta/oferta/consumo impede reaparecer. HouseInvestigationScript duplica o catálogo para mostrar Origem do Saci antes da pergunta sem alterar o Resource global.

Garrafa fechada é prop/diálogo, sem ItemData de garrafa vazia. Deixar apresenta Tec/vibração/piscar/risada e devolve controle até outra interação; redução de efeitos conserva texto e lógica. Abrir entrega scene_4_dialogue uma vez ao concluir Pop e emite bottle_opening_completed, integração para 2.10, sem antecipar a conversa. Nenhuma garrafa vazia/fita/peneira é distribuída no térreo organizado. Os quatro pickups antigos estão em tests/fixtures/inventory_mechanics_lab.tscn, preservando testes de coleta/combinação/UI.

14/14 testes específicos e 222/222 no projeto, 9.475 asserts, sem erros ou warnings, aprovam fluxo, página interrompida, recusa/revisita, duas localizações, consumo, garrafa e escada. Caminhos usam os pés reais. Todos os blocos anteriores dos mapas permanecem; cidade/quintal/configurações intactos. PlayerWakeUpSpawn antigo (320, 384) está dentro de parede, reservado à correção no despertar em 2.12; SaciBottleSpawn deve ser validado na aparição em 2.10. Gravações e revisão gráfica/sonora final continuam pendentes. Detalhes, posições e suíte completa: stages/stage_01_saci/HOUSE_INVESTIGATION.md. Próxima Task: 2.9.

## 16. Auditoria parcial do Saci — Task 2.9

SaciActor e SaciVisuals em entities/folklore/saci separam one_leg/whirlwind. Somente o redemoinho possui arte local: 24 PNGs em tamanhos nativos 80×80, 64×80 e 96×96, normalizados por AtlasTexture/margens para 64×80 lógico, sem reamostragem nem cortes visíveis. Idle estático e walk de cinco frames nas quatro direções a 8 FPS. O ator começa oculto e sem colisão, permite base física opcional e informa visual_unavailable em vez de substituir arte ausente. Prévia isolada saci_visual_preview.tscn por F6, E alterna poses/caminhada; nenhum avanço de história.

A forma de uma perna e suas ações não existem; character_base/body também está ausente. A consulta PixelLab só encontrou arte de batalha distinta, não integrada. A Task 2.9 permanece parcial e 2.10 não foi antecipada. Catálogo de arquivos faltantes por Task, medidas/frames e briefings para navegador: stages/stage_01_saci/ART_REQUIREMENTS.md. Não gerar nova anatomia sem restaurar/inspecionar a base exigida pela skill e não usar conceitos/capa como sprites. Mapas, Player, PNGs e configurações preservados. Foi necessário restaurar metadados de leitura/tutorial/rastreabilidade que já faltavam no roteiro; falas/escolhas/UIDs preservados e gravação/recarga coberta por teste. Validação: 11/11 testes específicos e 234/234 no projeto, 9.935 asserts, sem erros ou warnings. A aprovação não inclui os assets ausentes.

## Diretriz atual da entidade e Cena 4 integrada — Tasks 2.9–2.10

O usuário confirmou que os assets de characters/folklore/saci/ representam o Saci com furacão substituindo a perna. Essa é a forma oficial para conversa/exploração; ela substitui o requisito antigo de perna única nos blocos históricos acima. Não solicitar nova anatomia para continuar. Os 24 PNGs originais são preservados em escala nativa; idle real acompanha as falas e a aparição usa visibilidade/fumaça nativas.

A casa agora encena cera/rolha/Pop, fumaça e conversa com três respostas iniciais e duas seguintes, empatia exclusiva da pergunta sobre prisão, despedida obrigatória e entrega única à Cena 5. Marcador SaciBottleSpawn corrigido para (496,416); revalidação impede abertura em local bloqueado ou com recursos inválidos. A recarga da Cena 4 preserva empatia e retoma um único ator. A estante permanece; garrafa vazia só aparece na etapa posterior. O despertar ainda usa marcador reservado a validar em 2.12. O fluxo atual termina bloqueado aguardando a saída/desmaio de 2.11.

261/261 testes (19 scripts, 10.450 asserts) aprovados sem erros ou warnings; 11 novos testes reais da sequência. Mapas anteriores, colisões, props, spawns ativos, Player, PNGs e project.godot preservados; apenas o marcador reservado foi movido e três nós adicionados. Contrato: stages/stage_01_saci/SACI_CONVERSATION.md.

## Cena 5 implementada — Task 2.11

A despedida inicia automaticamente a saída do redemoinho oficial, com idle/walk reais, corpo não sólido e percurso por marcadores até a porta frontal existente. Vento/vinheta são efeitos nativos temporários; o tremor opcional usa pixels inteiros. A opção de efeitos reduzidos preserva fades/progresso. A ambiência cresce com ganho próprio e é restaurada ao terminar/cancelar; gravações sonoras continuam pendentes no catálogo.

Com SceneTransition em alpha 1, a fase muda para scene_6_house_chaos, a casa troca para a fundação caótica editável e a protagonista chega a PlayerWakeUpSpawn=(320,440), agora validado. Uma espera física obrigatória e nova verificação dos pés precedem o checkpoint whirlwind_departed e a revelação. A câmera é restaurada antes do fade de retorno; depois a protagonista volta a se mover. Skip/cancel/reset/recarga não repetem libertação, não revelam o estado organizado na Cena 6 e não deixam overlay/áudio/controle presos.

276/276 testes do projeto aprovados (20 scripts, 10.700 asserts); 14/14 testes específicos finais. Todos os blocos anteriores do mapa foram preservados, exceto propriedades do root/State_Chaotic/marcador reservado de despertar; 50 blocos foram adicionados, incluindo 47 cópias editáveis de props existentes. PNGs, Player, outros mapas e project.godot intactos. A Task 2.12 ainda implementará narração, itens, crina, bilhete, grafite/pista e progressão da saída. Revisão visual/sonora final e save em disco continuam nas tasks respectivas. Contrato: stages/stage_01_saci/SACI_DEPARTURE.md.

## Cena 6 implementada — Task 2.12

O despertar apresenta chaos.arrival após a saída/desmaio liberar o fade, com confirmação obrigatória e evento intro_house_chaos único. State_Chaotic mantém montagem editável: almofada no lustre, relógio girando, jarra tombada/leite com três carinhas, estante sem garrafa e bilhete, grafite de gorro/redemoinho com a frase Quem perde o gorro perde o rumo e porta torta com vento. Leite/crina/grafite são composição nativa editável, sem PNG novo gerado; sprites dedicados podem substituir esses nós no acabamento.

Garrafa caída em (587,385), E a partir de (587,417), confirmação Sim/Não, identidade única mesmo após remoção do inventário e brilho só no mapa. Grafite acessível de (608,388) desbloqueia clue_poder_gorro_parede após terminar a descrição; leitura posterior do diário é separada. Crina em (496,564) bloqueia a subida e descreve cama/travesseiro por E; FromBedroom=(496,608) e a descida do quarto permanecem seguros ao reaplicar estado. Porta da cozinha e quintal mantêm os destinos existentes.

A saída inferior narra a porta torta e confirma a viagem; apenas a primeira saída para a cidade avança scene_6_house_chaos → scene_7_street_hub, sob preto. Recusa/falha/revisita não reiniciam nem avançam indevidamente. Objetivo: Descobrir o que aconteceu. Tiles, props organizados, Player, spawns, outros mapas e configurações foram preservados byte a byte nesta entrega. **288/288 testes**, 21 scripts, 10.856 asserts, sem erros ou warnings; 12/12 específicos finais. Revisão visual/sonora em 2.23 e save em 2.22 permanecem pendentes. Próxima: Task 2.13. Contrato: stages/stage_01_saci/HOUSE_CHAOS.md.

## Rua caótica e investigação livre — Task 2.13

Ao chegar à cidade na scene_7_street_hub, hub.arrival é apresentada depois do fade com confirmação obrigatória; intro_street_hub só é registrado após terminar. Interrupção retoma, revisita não repete. A cidade mantém luz #9eaab8, também aplicada ao quintal. As áreas de bonde/placa/janela agora substituem suas variantes iniciais por observações do hub; a quitandeira continua idle_down atrás do balcão, com E.

Sete observações livres: praça, mural, bonde, quitanda e bambuzal na cidade; varal e cavalo/porteira no quintal. Marcadores/offsets guiam as áreas. Aproximações fisicamente validadas: bonde (176,336), mural (800,184), praça (512,416), quitandeira (144,560), bambuzal (880,552), varal (212,562) e cavalo (688,600), este olhando à direita; demais olhando para cima. As aproximações antigas do bonde/mural colidiam com as construções e foram ajustadas sem mover seus corpos.

StreetChaos acrescenta camisas nos postes, vaso/caixa flutuantes e almofada; HubChaos no quintal reutiliza a roupa. São decoração sem colisão, composta por nós editáveis e PNGs atuais. Footprints usa saci_footprints.png original, sempre um único pé, por seis percursos de marcadores que ramificam para os POIs e norte. A geometria dos trajetos foi verificada contra os pés reais. HUD mostra orientação sem soluções, oculta nos modais.

Observação concluída registra hub_observed_* uma vez; cancelar não marca. Isso não libera receitas, confiança da quitandeira, itens ou leitura automática: puzzles/textos completos/recompensas continuam em 2.14–2.18. A rede de viagens preserva fase/inventário/observações, sem recolocar garrafa nem repetir introduções. Recarregar incomplete_recovery mantém o hub disponível e visual coerente; resolução/epílogo continuam nas tasks futuras. Reset/Novo Jogo restauram prévia/áreas inativas.

**303/303 testes**, 22 scripts, 11.220 asserts, sem erros ou warnings; 15/15 específicos. TileMapLayers, recursos/colisões, props, animais e spawns anteriores preservados; Player, térreo/quarto e project.godot intactos. Revisão visual/sonora final em 2.23, save em 2.22. Nenhum PNG novo gerado; grafites próprios permanecem em 2.16. Contrato: stages/stage_01_saci/STREET_HUB.md. Próxima: Task 2.14.

## Quintal investigativo completo — Task 2.14

Varal permanece no desenho atual do quintal. E no poste esquerdo, a partir de (84,578) olhando para cima, apresenta narração única e menu: meias desencontradas, camisa invertida, vestido/bilhete, escrita Quem tem o gorro manda no Saci e conjunto de gorros. Sete instâncias do PNG original têm pregadores nativos, seis balançam e retornam Frio/Mole/Hihihi; o verdadeiro fica parado, quente e com cheiro de fumo. Aproximações olhando para cima: x=104,136,168,200,232,264,296; y=566. Também há lista numerada por teclado, sem clique/salto/pixel preciso.

Pegar/Deixar mantém recusa/revisita. Concessão única do gorro desbloqueia clue_gorro_vermelho e apresenta journal.cap; cancelar a página não desfaz coleta nem marca leitura. O verdadeiro desaparece inclusive após consumo/devolução; falsos continuam, sem recompensas. Micro-redemoinho local nativo dura um segundo e não se repete em sinais/revisita. AudioManager existente aplica silêncio de três segundos e retorno pitch 0,85 sem bloquear inventário/viagem. Efeitos reduzidos mantêm distinção textual e lógica.

Cavalo em idle/eating preservado, interação de (688,600) à direita descreve crina/cansaço, desbloqueia clue_crina_cavalo ao concluir e oferece Ler/Depois. Leitura é separada e única. Duas galinhas, física e posições preservadas. Fita em marcador da porteira, E de (416,608) para baixo, Sim/Não; coleta única permanece ausente após combinar com peneira. Porteira continua sólida, sem saída para mapa inexistente; não há fita duplicada no térreo. Retorno à cozinha mantém (140,320), E para cima.

**319/319 testes**, 23 scripts, 11.512 asserts, sem erros ou warnings; 16/16 específicos finais. Caminhos reais até gorros, cavalo, porteira e cozinha validados com os pés do Player. Tiles, sub-recursos/colisões, props, animais e spawns anteriores preservados; Player, outros mapas e configurações intactos. As três alterações em blocos anteriores foram somente na área do varal e na camisa nativa da Task 2.13. Arte composta por nós/PNGs originais, sem gerar sheets novos; revisão gráfica/auditiva em 2.23 e save em 2.22 permanecem pendentes. Contrato: stages/stage_01_saci/BACKYARD_PUZZLE.md. Próxima: Task 2.15.

## Praça e cachimbo compartilhado — Task 2.15

E no banco a partir de (512,416), olhando para cima, conserva a observação da sombra/rastros e apresenta o cachimbo/fumo somente se ainda não guardado na casa. A memória completa e a página Origem do Saci precedem Guardar/Deixar. Checkpoint pipe_memory_bamboo após terminar o primeiro trecho evita repeti-lo ao interromper o segundo, inclusive da casa para a praça; pipe_memory registra o término da memória, desbloqueia a página e não marca leitura. A confirmação do último trecho da página registra a leitura única. Inspeções seguintes retomam a página pendente ou a escolha, sem duplicar flashback/pista.

Coleta usa a identidade única cachimbo_fumo, que permanece recebida após consumo/oferta. Cachimbo/fumaça somem imediatamente e o banco passa à descrição vazia, sem oferecer outro objeto. Recusa mantém a oportunidade. Retornar à casa preserva o caos e não recoloca o cachimbo; ida/volta real e incomplete_recovery mantêm memória, leitura e quantidade. Reset/Novo Jogo desativam a investigação. Fumaça pixelada nativa e tonalidade moderada têm alternativa com efeitos reduzidos; ícone original permanece puro na mochila.

**333/333 testes**, 24 scripts e 11.746 asserts, sem erros ou warnings; 14/14 novos e 43/43 direcionados. 441 blocos anteriores da cidade preservados; só o script da área do banco foi substituído, mantendo posição/forma/camadas. Dois nós visuais e um ShaderMaterial adicionados; nenhum tile, prop físico, NPC, Player, câmera, porta ou spawn alterado. Térreo/quarto/quintal e project.godot idênticos ao snapshot. Revisão gráfica/sonora final em 2.23, save em 2.22. Contrato: stages/stage_01_saci/PLAZA_PIPE.md. Próxima: Task 2.16.

## Seis quadros e pintura do mural — Task 2.16 concluída

As seis áreas seguem os Marker2D reais, sem alterar cenas/colisões. E olhando para cima a partir de y=184, x=644,700,756,812,868,924. A observação geral conserva hub.mural e abre menu por teclado. Tinta fresca/assinatura têm narração única após confirmação. Textos integrais/parágrafos culturais contam somente após a última confirmação; qualquer quadro dá confiança, e quadros 1–5 formam uma pista única.

As pinturas recebidas 64×64 usam AtlasTexture com região 40×24 e margem para 40×48, sem alterar os onze PNGs. Quadro 6 tem frase/pincel, Pintar/Deixar e três escolhas; aplica a variante completa escolhida e oculta o pincel. Primeira pintura permanece em revisitas, cidade/casa/cidade, recuperação e epílogo; condições friendship.paint_* usam o mesmo Stage01State. Cancelar/recusar permite voltar, e confirmação revalida arte/fase. Novo Jogo restaura quadro em branco e limpa modais/progresso.

Quadro 2 e gomo rachado usam mesmo relógio/resonância. Quadro 5 anima três traços de vento nativo em seis poses a 8 FPS, sem deformar PNG ou inventar frames; congela na leitura/transição e desaparece fora da investigação/com efeitos reduzidos. Essa opção também remove brilho. Flores recebidas estão disponíveis para 2.21. Não há pendência dos 14 PNGs do briefing anterior.

**375/375 testes**, 26 scripts e 12.359 asserts, sem erros ou warnings de execução; **52/52 direcionados** de mural/bambu/cidade, incluindo 26/26 do mural. Testes com artes reais, regiões, round-trip do Resource, leitura em qualquer ordem, pista única, três escolhas, cancelamento, imagens removidas durante modal, viagem real, recuperação/epílogo e reset. Todas as cenas, project.godot, roteiro-fonte e onze PNGs idênticos ao snapshot. Contrato: stages/stage_01_saci/MURAL_INVESTIGATION.md. Próxima pendente 2.21; save em 2.22 e revisão gráfica/sonora em 2.23.

## Jornais de 1917 e bambu rachado — Task 2.17 funcional

As áreas existentes de bonde/bambuzal usam StreetClueObservation e catálogo local StreetCluesScript/street_clue_menus.tres. E em (176,336), para cima, conserva a observação inicial e oferece jornais amarelados com inquérito de 1917/relatos do Brasil inteiro; concluir a descrição registra tram_inquiry_seen, libera clue_inquerito_1917 e confiança da quitandeira sem exigir mural/leitura da página. A página identifica Monteiro Lobato e seu inquérito. E em (880,552), para cima, apresenta gomo rachado/marca de mãozinha e vento/risadinha; concluir libera somente clue_bambu_rachado. A página descreve nascimento no bambu/sete anos.

Ler/Depois mantém desbloqueio separado da confirmação final da leitura. Cancelar a página deixa NOVA; revisitas indicam pendência ou oferecem Reler, sem duplicar pistas/itens. Duas ordens e viagem real cidade/casa/cidade conservam duas páginas únicas. mark_tram_seen aceita incomplete_recovery; bonde continua sendo caminho independente de confiança, cuja entrega única da peneira está integrada em 2.18. Novo Jogo durante leitura restaura controle e limpa páginas/sopro/confiança. Chegada inicial/F6 não antecipam objetos ou recompensas.

Jornais são folhas nativas sobre os vidros; gomo e marca de mãozinha são polígonos/linhas com paleta dos assets/template inspecionados, sem editar/gerar PNGs nem copiar concepts. Gomo em (872,548), seguindo marcador antigo + (24,4), não tem corpo e preserva abertura física em (880,528–552). Quadro 2 e gomo consultam o mesmo relógio/pulso e tonalidade; sincronismo foi testado com textura de quadro somente em memória. As pinturas reais de 2.16 foram integradas depois da entrega original de 2.17, conforme seção anterior. Sopro nativo e risadinha via AudioManager existente, com alternativa textual e efeitos reduzidos; gravações/revisão sonora ainda pendentes.

**368/368 testes**, 26 scripts, 12.223 asserts, sem erros ou warnings de execução; 16/16 novos e 31/31 direcionados. 450 blocos anteriores da cidade preservados; só scripts das duas áreas especializados, sem mudar física/posições, mais duas instâncias visuais e três referências. Demais cenas, configuração e roteiro-fonte idênticos ao snapshot. Task 2.17 tinha dependências independentes já atendidas; não se encerrou 2.16 nem se antecipou 2.18. Contrato: stages/stage_01_saci/STREET_CLUES.md. Save em disco em 2.22, revisão gráfica/sonora final em 2.23.

## Quitandeira completa e peneira única — Task 2.18

E em (144,560), olhando para cima; NPC mantém idle_down e posição atrás do balcão. A observação registra o POI e leva a Psiu! Ele foi embora?, duas perguntas, história completa do fubá/pão e receita da avó sem duplicação do ODT. Antes de confiança, orientar muro/bonde; depois, Pedir/Voltar. Basta terminar um quadro ou o conteúdo dos jornais, sem exigir a pista agregada ou leitura da página de 1917.

A entrega só ocorre ao confirmar a última fala; Esc antes disso permite tentar de novo. Condição/efeito transientes revalidam fase/confiança/NPC/identidade/inventário e usam grant_quest_item. Lembretes distinguem peneira guardada/combinada/consumida e se atualizam por inventory_changed. Receita/UI existentes preservadas: cinza com um ingrediente, confirmação com ambos, remoção das duas peças e uma peneira com cruz. Identidade persiste após consumo e viagens, sem outra recompensa.

Recuperação mantém pendências acessíveis. Novo Jogo/saída de investigação cancela modal e limpa recompensa pendente; prévia F6/chegada inicial continuam sem itens narrativos antecipados. **393/393 testes**, 27 scripts e 12.663 asserts, sem erros ou warnings de execução; **18/18 novos e 88/88 direcionados**. Todas as cenas/configuração/roteiro-fonte/PNGs do snapshot intactos. Contrato: stages/stage_01_saci/VENDOR_INVESTIGATION.md. Próxima: 2.21; save/revisão final em 2.22/2.23.

## Ladeira/terraço e encontro — Task 2.19 funcional

**Conclusão funcional (23/11/2026):** saci_climax.tscn editável de 1024 × 1280 conectado à rua norte em (512,56); FromClimax (512,144). Concept da praça inspecionado, com dois lances de escada, patamar/banco, jardins elevados, muretas, casas, árvores, flores e postes usando recursos da cidade/templates. Todos os 497 blocos anteriores da cidade preservados; somente gatilho/forma/referência e marcador adicionados. Demais mapas, project.godot e roteiro-fonte idênticos ao snapshot. Sem PNG novo ou modificado.

Visita limpa antes do caos sem avançar história; investigação/recuperação ativa pegadas, vento crescente e furacão com Saci original em escala nativa, cone/anéis/objetos nativos a 8 FPS. Efeitos reduzidos estáticos, sem corpo ofensivo ou sobrevivência. Advertência por falta de preparação aceita Subir/Voltar; ambas as preparações, recusa/insistência e reentrada cobertas. Fase só avança por viagem válida, nunca F6; recuperação usa recuperação → investigação sob preto → clímax após chegada confirmada. Narração do topo em y ≤ 480, textos completos confirmados uma vez e forma oficial de redemoinho. Saída sul por E retorna à investigação, preservando recursos, pistas, pintura e identidade.

E no furacão abre a cena Control real saci_turn_combat.tscn com prólogo, quadrado vermelho e retorno seguro em FromBattle (512,464), usando as APIs existentes open_scene/open_map. **Turnos, calma, captura e resoluções foram integrados na Task 2.20 abaixo**; nenhum menu fictício ou consumo antecipado. Assets atuais suficientes; sheet dedicado do furacão é substituição artística opcional. As 24 gravações pendentes não foram entregues.

**412/412 testes**, 28 scripts e 17.030 asserts, sem erros ou warnings de execução; 19/19 novos testes, incluindo física real dos pés, câmera sem vazio, regiões de atlas, inputs, cancelamentos, destinos indisponíveis, recuperação, reset e ida/volta de Control. Sintaxe da fábrica pura também aprovada por --headless --check-only. Prévias CPU limpo/caótico inspecionadas; revisão gráfica/sonora nativa continua em 2.23 e save em 2.22. Contrato: stages/stage_01_saci/CLIMAX_ACCESS.md. Logs: /tmp/entre_lendas_task219/. **Próxima: Task 2.21.**

## Batalha narrativa — Task 2.20 funcional

**Conclusão funcional (23/11/2026):** SaciCombatController puro e tipado (RefCounted), SaciEncounterData/.tres e SaciBattleEntry separam regras/dados/apresentação. Abertura → turno → texto de ação → resposta → resolução/retorno; inputs repetidos/eco e ações fora de fase recusados. Quatro menus por teclado, retorno nos submenus, motivo de indisponibilidade, calma 0–100 e ganhos únicos. Captura peneira → segurar ou mostrar gorro → garrafa; gorro opcional. Amizade exige 100, cachimbo possuído/oferecido e três pistas-base lidas; gorro sozinho não dispensa preparação. Trocar para amizade desfaz contenção e libera reservas da captura.

Itens reservados ficam na mochila. Só confirmar A/B consome peneira/garrafa ou cachimbo/gorro efetivamente oferecidos; captura não consome gorro mostrado nem ofertas da intenção anterior. Stage01State.resolve_ending aceita lote opcional e InventorySystem.consume_items remove tudo antes de notificar; reentrada/reset não publica moral antiga nem duplica consumo. Registro moral continua no WorldState existente, uma vez. Cancelar resultado, recuar, abortar ou C preserva recursos. Três turnos sem avanço, com ambas as preparações ausentes, abrem recuperação C; avanço real reinicia contador e qualquer preparação evita C forçado.

Respostas completas do roteiro via cópia local SaciBattleScript, conservando source_paragraphs. Travessura embaralha por um turno com foco por ID, texto esverdeado/tremor opcionais; nenhuma esquiva, HP ou Game Over obrigatório. HUD de batalha mantém inimigo visível acima do texto inferior paginado; Tab não abre mochila por baixo. Quadrado vermelho mantido; SaciBattleArt aceita fundo/SpriteFrames com clips por evento e fallback idle. O usuário produzirá a arte detalhada depois; briefing 128×128 e fundo 640×360 em assets/art/characters/folklore/saci/BATTLE_ART_BRIEF.md. Nenhuma arte/gravação gerada ou marcada entregue.

**453/453 testes**, 29 scripts e 17.529 asserts, sem erros ou warnings de execução; **41/41 específicos e 135/135 direcionados**, com três rotas reais por teclado, preparação, repetição, limites, estágios, troca de intenção, lote atômico, reentrada, reset, confirmação/cancelamento, seleção embaralhada, arte substituível e paginação/geometria. Sintaxe pura também aprovada por --headless --check-only. Todas as cenas de exploração/introdução, project.godot e roteiro-fonte idênticos ao snapshot; só saci_turn_combat.tscn foi atualizada. Prévia F6 sem progresso oferece retorno seguro. Logs: /tmp/entre_lendas_task220/. Contratos: core/combat/README.md e stages/stage_01_saci/SACI_TURN_COMBAT.md.

**Próxima Task: 2.21**, epílogos completos, créditos e conclusão. A/B já publicam resultado/fase e retornam à praça; não encenam ainda os epílogos nem concluem completed. C já retorna à investigação. Save em 2.22 e revisão gráfica/sonora nativa final em 2.23 continuam abertos.

## Epílogos A/B e recuperação C — Task 2.21 funcional

**Conclusão funcional (23/11/2026):** saci_epilogue.tscn herda a praça/ladeira existente sem copiar ou alterar tiles, física, props, Player ou câmera. A/B na batalha agora oferecem Ver desfecho. Sequência guiada por teclado, com peneira/garrafa/rolha/fumaça nativas no A e Saci original/redemoinho em pétalas no B. Quadrado de batalha permanece, e apresentação final detalhada continua substituível por Resource.

Stage01EndingScript cria catálogo local a partir dos textos completos do ODT. A inclui garrafa/Pop e rua/casa em ordem; remorso só com quatro pistas-base lidas. B considera cachimbo/gorro realmente oferecidos, empatia e símbolo pintado, promessa e transformação. Stage01State grava fatos das ofertas na confirmação já existente; não há novo consumo nem registro moral no epílogo. Recibos por trecho só após confirmar todas as páginas permitem retomar sem repetir trechos concluídos. Concluir todos os textos avança uma vez a completed e abre Fase do Saci concluída, créditos da equipe/colaboração da introdução/assets, Voltar ao menu e Novo Jogo, sem Fase 2 inexistente.

StageEndingVisual aplica saturação controlada no A e luz quente no B, abaixo da HUD e sem modificar PNGs. Cidade/casa retornam à montagem organizada; roupas caóticas/pegadas somem. Mural desbota no A; no B flores nativas contornam quadros e preservam símbolo, usando o PNG de flores recebido no quadro 6 se ficou em branco. Captura pede silêncio de BGM/ambiente e bloqueia risada; B liga pétalas/risada via serviço existente, sem repetir efeitos ao recarregar conclusão. **Gravações continuam ausentes na Task 2.6/2.23; não foram entregues nem auditadas por escuta.**

C mantém recuperação investigativa, casa quase em ordem e relógio invertido; a garrafa pendente e pistas seguem acessíveis. A escada do quarto não é bloqueada pela crina na recuperação. O relógio da abertura conserva o movimento invertido do roteiro; somente A/B o restauram. Chegada C usa texto incomplete.clock uma vez por tentativa; voltar voluntariamente da ladeira não se confunde com o final da batalha. C não registra moral, abre créditos ou conclui fase, e pode ser seguido por A/B com recursos preservados.

**477/477 testes**, 30 scripts e 17.743 asserts, sem erros ou warnings de execução; **24/24 específicos finais e 145/145 direcionados**. Cobertura de três desfechos, condições, retomada, moral/consumo únicos, Novo Jogo/menu/créditos reais por teclado, mapas/colisão, garrafa e escada em C, símbolo/flores, paleta/silêncio, efeitos reduzidos e geometria da conclusão. Sintaxe pura aprovada por --headless --check-only. Todos os mapas/cenas existentes e project.godot idênticos ao snapshot. Testes de base detectaram perda anterior dos metadados do roteiro (referências de fonte, efeitos de leitura/tutorial); somente esses campos foram restaurados com a tabela de rastreabilidade e páginas do diário. Textos/escolhas/UIDs preservados; causa da perda não atribuída sem evidência.

Contratos: core/endings/README.md e stages/stage_01_saci/SACI_ENDINGS.md. Logs: /tmp/entre_lendas_task221/. Próxima: **Task 2.22 (pausa/checkpoints/save)**. Revisão gráfica/sonora nativa e conteúdo final continuam em 2.23; teste headless não substitui esse aceite.


## Revisão de apresentação e ações da batalha — 24/11/2026

SaciBattleArt referencia PNGs reais idle/attack/hurt/laugh a 8 FPS, em canvas virtual 160×160 por margens simétricas, sem alterar fontes. Attack nas respostas/travessuras; hurt nas tentativas de captura; laugh em ações amigáveis, usando os nove frames recebidos em battle/laughing. Reações pontuais voltam a idle; a pose padrão tem loop. O GIF 640×360, 30 quadros de 100 ms, foi convertido sem perda em atlas e SpriteFrames, tocado por AnimatedSprite2D atrás da UI. Efeitos reduzidos congelam só o fundo; nenhuma regra muda.

Menus Agir / Item / Confrontar: Agir agrupa piada, brincadeira, origem, elogio, ofertas possuídas e Propor amizade. Não há Poupar independente; a proposta pode ser tentada a qualquer momento e recebe resposta narrativa sem resolver antes dos requisitos. Calma, turnos e contenção são internos, sem Status/medidores ou mensagens numéricas. Foco por ID, recursos, investigação e finais permanecem. Nenhum Autoload, inventário ou save novo.

**Validação:** integração inicial com 485/485 testes do projeto, 30 scripts e 18.014 asserts; após receber a risada, 74/74 direcionados (50 combate e 24 epílogos), 1.059 asserts, sem erros ou warnings de execução. Godot 4.7.2 / GUT 9.6.1 headless. Sintaxe pura aprovada; pixels do GIF e preservação de mapas/configuração/fontes verificados. Logs: /tmp/entre_lendas_battle_art/.

Rastreabilidade/efeitos de leitura/tutorial ausentes no catálogo foram restaurados a partir dos contratos existentes; falas/escolhas/UIDs preservados. Mapas de exploração e project.godot intactos. Revisão nativa/sonora de 2.23 continua aberta; o ambiente não dispõe de acesso ao display gráfico. Detalhes: core/combat/README.md e stages/stage_01_saci/SACI_TURN_COMBAT.md. Task 2.22 permanece a próxima.
