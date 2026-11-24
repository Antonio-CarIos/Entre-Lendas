# 02_architecture.md — Arquitetura de Software (Godot 4 Top-Down RPG)

## 1. Estrutura de Diretórios (`res://`)
Mantenha a organização modular por domínio e separe claramente templates/inspirações de assets de produção:
```text
res://
├── addons/
│   └── gut/                        # Framework de testes unitários via CLI
├── assets/
│   ├── art/
│   │   ├── _templates/             # [FONTE DA VERDADE] Templates base imutáveis
│   │   │   ├── character_base/     # Manequim "pelado" 32x64 e animações base
│   │   │   └── tileset_base/       # Tileset padrão 32x32 de referência de estilo
│   │   ├── _inspirations/          # [CONCEITO] Moodboards (contém .gdignore)
│   │   │   ├── .gdignore
│   │   │   ├── concepts_folklore/
│   │   │   └── moodboards_scenarios/
│   │   ├── characters/             # Spritesheets 32x64 customizadas prontas para uso
│   │   ├── tilesets/               # Tilesets 32x32 de produção
│   │   ├── props/                  # Objetos interagíveis e decoração de cenário
│   │   ├── items/                  # Ícones 32x32 para inventário e diário
│   │   └── ui/                     # Elementos de interface
│   ├── audio/                      # BGM e SFX separados por fase
│   └── fonts/                      # Fontes pixel art
├── core/
│   ├── autoloads/                  # Singletons globais (EventBus, WorldState, etc.)
│   ├── combat/                     # Sistema de batalha por turnos (Undertale/Omori style)
│   ├── dialogue/                   # Parser de diálogos ramificados e escolhas
│   ├── inventory/                  # Lógica de inventário e classes Resource de Itens
│   └── state_machine/              # Classes base de FSM (StateMachine, State)
├── entities/
│   ├── player/                     # Cena e scripts do Jogador (32x64)
│   ├── folklore/                   # Saci, Mula, Curupira, Caipora, Boitatá, Cuca
│   └── npcs/                       # Moradores, Caçadores, Animais
├── components/                     # Hitbox, Hurtbox, InteractionArea, StealthDetector
├── stages/                         # As 4 fases da antologia
│   ├── stage_01_saci/
│   ├── stage_02_mula/
│   ├── stage_03_guardians/
│   └── stage_04_cuca/
├── ui/                             # HUD, Menu de Inventário, Diário (Journal), Caixa de Diálogo
└── tests/                          # Testes GUT (unitários de lógica pura)
```

## 2. Autoloads (Singletons Globais)

**Estado implementado na Task 2.6:** três Autoloads — `EventBus`, `WorldState` e `AudioManager`. Inventário, diário e transição continuam nas instâncias de `WorldState`; não criar um InventoryManager concorrente. Áudio fica em `core/autoloads/audio_manager.gd`, com lógica pura/Resources em `core/audio/` e buses em `default_bus_layout.tres`. Os 24 arquivos sonoros ainda são pendências documentadas em `assets/audio/README.md`. A lista abaixo descreve o limite e a intenção arquitetural original.

Minimize o estado global, restringindo-o a 4 Autoloads essenciais:
1. **`EventBus` (`event_bus.gd`):** Barramento de sinais globais para desacoplar UI, Diálogo e Mundo (ex: `signal item_collected(item: ItemData)`, `signal affinity_changed(new_score: int)`).
2. **`WorldState` (`world_state.gd`):** Armazena a matriz de escolhas morais (`CAPTURE` vs `FRIENDSHIP` para cada lenda), o índice de equilíbrio da natureza (`nature_balance: int`) e flags de investigação do diário.
3. **`InventoryManager` (`inventory_manager.gd`):** Instancia e gerencia os itens usáveis e os registros do Diário de Consulta.
4. **`AudioManager` (`audio_manager.gd`):** Gerencia crossfades de BGM (ex: transição Dia -> Noite na Fase 2) e canais de SFX.

## 3. Padrões de Projeto Obrigatórios
- **"Signals Up, Call Down":** Nós pais chamam métodos dos filhos diretamente. Nós filhos NUNCA usam `get_parent().metodo()`; eles emitem sinais (`signal`) que o pai escuta.
- **Data-Driven com `Resource`:** Itens (`ItemData`), entradas de diário (`JournalEntry`), árvores de diálogo (`DialogueNode`) e status de combate (`CombatStats`) devem herdar de `Resource` (`class_name ... extends Resource`) e ser salvos como arquivos `.tres`.
- **Composição de Nós:** Para adicionar interatividade a qualquer objeto do mapa (uma pista no chão, um NPC, uma gaiola de animal), adicione um componente filho `InteractableComponent` (`Area2D`) em vez de duplicar código de detecção.
- **Reuso de `SpriteFrames` / Layout de Animação:** Como todos os personagens humanoides derivam de `res://assets/art/_templates/character_base/`, suas spritesheets finais em `res://assets/art/characters/` mantêm a mesma grade de colunas/linhas, permitindo duplicar ou instanciar o `SpriteFrames` base trocando apenas a textura atlas.

## 4. Integração da investigação da casa — Task 2.8

`HouseInvestigation` especializa `HouseLevel` apenas no térreo/quarto, preservando serviço de viagens, Player, HUD e estado global. `HouseInvestigationScript.create()` fornece uma cópia do catálogo Resource para encenação local sem modificar o catálogo ou diário compartilhados. `NarrativePipe` é componente reutilizável casa/banco com identidade persistente em Stage01State; não criar inventário ou flag local concorrente. Garrafa fechada é diálogo, não CollectibleItem. Protótipos de coleta/combinação ficam em tests/fixtures/inventory_mechanics_lab.tscn. A transição para a Cena 4 é sinalizada por bottle_opening_completed; a Task 2.10 conectará a aparição/conversa. Contratos e validação em stages/stage_01_saci/HOUSE_INVESTIGATION.md.

## 5. Libertação e conversa integradas — Task 2.10

A forma oficial do Saci, confirmada pelo usuário, é o redemoinho fornecido. `HouseInvestigation` valida arte/piso/colisão do marcador antes da abertura irreversível e inicia `SaciConversation` após Pop. `SaciActor` é uma única instância sob YSortRoot; `BottleReleaseEffect` faz cera/rolha/fumaça em geometria nativa. `SaciConversationScript` adapta uma cópia do roteiro à forma aprovada e encerra na despedida, preservando o original. A recarga da Cena 4 retoma uma conversa sem duplicar ator/Pop/itens. A HUD continua bloqueada na entrega à Cena 5; `release_to_whirlwind()` permite a aquisição imediata pelo futuro controlador da Task 2.11. Os PNGs têm idle/walk reais; não há clipes falsos ou aliases de fala/aparição. Variante humana opcional não é dependência. Contratos e testes: stages/stage_01_saci/SACI_CONVERSATION.md.

## 6. Saída/desmaio — Task 2.11

`SaciDeparture` recebe imediatamente a entrega de SaciConversation e reutiliza CutsceneCoordinator/SceneTransition para giro, saída, fade, commit sob preto e retorno. `WhirlwindPresentation` faz vento/vinheta temporários; AudioManager oferece set_ambience_gain sem alterar preferências. A notificação CutsceneCoordinator.finishing permite estabilizar o checkpoint antes de retirar overlay/modal em cancelamentos.

O térreo habilita story_variants_ready e possui State_Chaotic editável com props reutilizados. HouseLevel remove temporariamente os corpos das variantes inativas, inclusive props cuja política manual conservaria o corpo, e restaura a política original ao reativar. PlayerWakeUpSpawn=(320,440), validado com piso/pés e novamente após a troca física. O evento whirlwind_departed é único. Nenhum gerenciador/save concorrente foi criado; 2.22 salvará apenas pontos estáveis. Itens/pistas/interações de despertar seguem na Task 2.12. Contrato: stages/stage_01_saci/SACI_DEPARTURE.md.

## 7. Despertar e investigação da casa caótica — Task 2.12

HouseInvestigation alterna as entradas locais de sofá/relógio/leite/estante/cama conforme o estado, liga três áreas novas sob YSortRoot e apresenta chaos.arrival depois de liberar o controlador de saída/fade. HouseInvestigationScript copia o Resource-fonte e incorpora house_chaos_additions.tres para a confirmação da saída; não modifica diário ou roteiro compartilhados.

Garrafa caída usa o PNG original e brilho só no mapa, com claim_garrafa_vazia validado por Stage01State; a identidade persiste mesmo após consumo. Grafite libera clue_poder_gorro_parede no término do texto, sem marcar leitura. house_chaos_details.tscn compõe leite/crina/bilhete/grafite com nós editáveis; a barreira pertence à variante física e mantém FromBedroom livre. A primeira saída usa SceneTransition.open_map para aplicar scene_7_street_hub sob preto; quintal/revisitas não antecipam nem reiniciam progresso. Nenhum novo Autoload/save/inventário. Contrato e 12 testes: stages/stage_01_saci/HOUSE_CHAOS.md.

## 8. Hub investigativo e apresentação urbana — Task 2.13

HubObservation estende DialogueInteractable e segue marcador/offset editáveis; seleciona variantes de chegada ou investigação a partir de Stage01State. HubInvestigationScript copia Resources de observações/chegada, registrando apenas hub_observed_* ao terminar cada texto. Isso não concede itens, lê/desbloqueia pistas ou substitui as condições dos POIs de 2.14–2.18.

SantaTeresaMap apresenta hub.arrival uma vez após o fade e troca a NPC/placa/janela/bonde às observações investigativas. BackyardInvestigation especializa HouseLevel para luz/orientação/decoração, preservando animais/portas/física e sem habilitar variantes vazias. GameplayHUD.set_exploration_hint apresenta orientação só na exploração. FootprintTrail2D (@tool) desenha o PNG existente de um único pé por marcadores de percurso; HubChaosVisual ancora a decoração visual sem criar colisões e respeita efeitos reduzidos. Roupas são composição nativa editável em hanging_shirt.tscn, não sheets gerados. Persistência permanece em WorldState/SceneTransition; nenhum novo Autoload. Contratos/15 testes: stages/stage_01_saci/STREET_HUB.md.

## 9. Puzzle do quintal — Task 2.14

BackyardPuzzleScript cria cópia do roteiro e incorpora backyard_puzzle_menus.tres: roupas, sete opções de gorro, confirmação/página e escolha Ler/Depois no cavalo. HubObservation existente segue no varal/cavalo, agora com entradas completas na fase de investigação; os eventos hub_observed_* permanecem. BackyardPuzzlePoint segue marcadores, separa hitbox estável de balanço da arte e oculta recompensas pela fase/identidade Stage01State.

A resposta Pegar concede gorro via claim_gorro_saci e desbloqueia clue_gorro_vermelho antes de apresentar journal.cap; ler exige última confirmação. Fita usa claim_fita_vermelha e desaparece definitivamente mesmo depois da receita existente. Nenhum inventário/Autoload paralelo. HatMicroWhirlwind faz efeito local nativo sem travar movimento; evento único previne reentrada/revisita. O silêncio usa exclusivamente AudioManager/hat_audio_started, já implementado em 2.6. Crina/roupas são nós editáveis e PNGs originais de itens permanecem puros. Contrato e 16 testes: stages/stage_01_saci/BACKYARD_PUZZLE.md.

## 10. Cachimbo alternativo da praça — Task 2.15

PlazaBenchInvestigation especializa a HubObservation existente, compondo uma cópia de HouseInvestigationScript com hub.plaza; os Resources-fonte permanecem imutáveis. NarrativePipe.is_available/next_memory_entry centralizam a disponibilidade e a retomada casa/praça. O checkpoint pipe_memory_bamboo é gravado só ao confirmar o primeiro trecho; pipe_memory, desbloqueio, leitura e claim_cachimbo_fumo continuam independentes no Stage01State único.

BenchPipeVisual é filho visual do banco com PNG original, brilho de mapa e fumaça pixelada nativa sem física/segunda Area2D. Segue o marcador do POI e desaparece pela identidade permanente, inclusive após consumo. A área continua ativa com descrição de banco vazio. SantaTeresaMap restaura a luz de memória ao cancelar, trocar preferências/resetar/sair; efeitos reduzidos mantêm texto e fumaça estática. Nenhum novo Autoload, inventário, save ou mapa reconstruído. Contrato, preservação e 14 testes específicos: stages/stage_01_saci/PLAZA_PIPE.md.

## 11. Mural integrado — Task 2.16

MuralArtCatalog/mural_art.tres usam os nove PNGs recebidos de pinturas/variantes por AtlasTexture: região 40×24, margem para canvas 40×48, sem reamostragem. painted_panel_textures substitui completamente o quadro 6; get_symbol continua suportando decalques alternativos. MuralInvestigation/MuralPanel reutilizam HUD/DialogueContext/Stage01State, revalidam arte/fase e preservam a primeira pintura em viagens/recuperação/epílogo. Novo Jogo restaura branco. Fonte de diálogo, cenas do mapa, física e PNGs permanecem intactos.

Três Line2D animam vento no quadro 5 em seis poses a 8 FPS; pausam durante leitura/transição e ficam ocultos com efeitos reduzidos ou fora da investigação. A pintura não é deformada e não há frames falsos. Quadro 2 e gomo da Task 2.17 consultam get_bamboo_resonance no relógio único. Nenhum Autoload/inventário/save paralelo. **375/375 testes**, 26 scripts e 12.359 asserts, sem erros ou warnings de execução; **52/52 direcionados** de mural/bambu/cidade, incluindo 26/26 do mural. Contrato: stages/stage_01_saci/MURAL_INVESTIGATION.md. Próxima: 2.21; save/revisão final em 2.22/2.23.

## 12. Jornais e bambu integrados — Task 2.17

StreetClueObservation especializa as duas HubObservation existentes, conservando texto inicial/observações e posição/camadas. StreetCluesScript copia o roteiro completo e incorpora street_clue_menus.tres: só concluir jornais aplica mark_tram_seen + clue_inquerito_1917; concluir gomo libera clue_bambu_rachado. Ler/Depois e leitura final usam o JournalSystem/Stage01State existentes, com textos de revisita/Reler e identidades únicas. DialogueContext expõe mark_tram_seen idempotente; a API pura também aceita incomplete_recovery.

StreetClueVisual segue marcadores e apresenta jornais/gomo/marca de mãozinha por nós editáveis sem corpo ou PNG novo. Gomo usa get_bamboo_resonance e o mesmo tom do quadro 2, preservando sincronismo entre mapas; sopro e risadinha posicional têm alternativa textual/efeitos reduzidos. O pai coordena apresentação e limpa sessão ativa ao sair da fase/resetar; filhos emitem interação. Nenhum Autoload, inventário, Player, save ou contador paralelo. 368/368 testes aprovados na entrega original de 2.17; os assets do mural foram posteriormente integrados em 2.16. Contrato: stages/stage_01_saci/STREET_CLUES.md.

## 13. Quitandeira e identidade da peneira — Task 2.18

VendorInvestigationScript cria cópia local do roteiro/observação, sem modificar Resources-fonte. SantaTeresaMap registra vendor.can_take_sieve/vendor.give_sieve no DialogueContext e captura a sessão da NPC para cancelamento ao sair da investigação. Pedir abre a fala; só confirmar seu último trecho chama Stage01State.grant_quest_item. Fase/confiança/NPC/identidade/inventário são revalidados; marcação antes dos sinais impede reentrada. inventory_changed atualiza o lembrete após combinar/consumir, sem outro inventário/Autoload/flag/save. Todas as cenas, física e configuração preservadas. **393/393 testes**, 27 scripts e 12.663 asserts, sem erros ou warnings de execução; **18/18 novos e 88/88 direcionados**. Contrato: stages/stage_01_saci/VENDOR_INVESTIGATION.md. Próxima: 2.21.


## 14. Ladeira e acesso ao encontro — Task 2.19

ClimaxGate emite uma tentativa por entrada física para SantaTeresaMap. ClimaxInvestigationScript copia roteiro e menus locais; preparação usa as APIs existentes de captura/amizade. A escolha não aplica enter_climax antecipadamente: a fase muda apenas em SceneTransition.open_map validado. Recuperação usa as arestas existentes recuperação → investigação sob preto e investigação → clímax após chegada confirmada; carregar F6 não avança.

SaciClimax estende HouseLevel com mapa estático editável, FloorLayer como limite da câmera, organização/caos derivados de Stage01State e narração no topo. ClimaxWhirlwind é somente apresentação nativa com arte original, sem PhysicsBody ofensivo; efeitos reduzidos congelam composição. AudioManager reutiliza contexto/ganho de ambiência, sem novo serviço ou arquivos sonoros. Nenhum inventário, Autoload ou persistência paralelo.

Aproximar por E usa open_scene para saci_turn_combat.tscn (Control), com abertura e quadrado vermelho; o retorno usa open_map/FromBattle sem supor Player na cena de origem. A Task 2.19 entregou prólogo/retorno; a Task 2.20 abaixo integra controlador puro e turnos. **412/412 testes**, 28 scripts e 17.030 asserts, sem erros ou warnings de execução, 19/19 novos testes. 497 blocos anteriores da cidade preservados; outros mapas/configuração/roteiro-fonte intactos. Contrato: stages/stage_01_saci/CLIMAX_ACCESS.md.


## 15. Batalha narrativa — Task 2.20

SaciCombatController é RefCounted e recebe Stage01State/InventorySystem/SaciEncounterData, sem árvore ou Autoload. A UI coordena input e texto; o controlador bloqueia ações por fase, valida requisitos, armazena ganhos únicos/reservas e confirma resultado. SaciEncounterData mantém valores e referência imutável ao roteiro. SaciBattleScript cria cadeias locais de trechos selecionados, preservando rastreabilidade sem repetir efeitos/condições de navegação.

A confirmação chama Stage01State.resolve_ending com lote opcional de consumo. InventorySystem.consume_items valida todas as quantidades e altera o lote antes dos sinais; fase/resultado já estão publicados para observadores. Reentrada/reset são bloqueados/revalidados. WorldState mantém o registro moral único existente. Nenhum inventário, Autoload ou save paralelo; reservas não retiram itens antecipadamente. C preserva recursos e volta à cidade; recuo voluntário volta ao terraço.

SaciBattleEntry/ SaciBattleHUD fornecem menus por ID e texto inferior sem cobrir o inimigo, foco estável mesmo com travessura e efeitos reduzidos. DialogueView expõe altura/reserva de paginação, mantendo os padrões anteriores fora da batalha. SaciBattleArt Resource contém fundo e SpriteFrames opcionais; quadrado vermelho é a representação atual, clipes por evento e idle de fallback. Briefing: assets/art/characters/folklore/saci/BATTLE_ART_BRIEF.md. **453/453 testes**, 29 scripts e 17.529 asserts, sem erros ou warnings de execução; 41/41 novos e 135/135 direcionados. Contrato: core/combat/README.md. Epílogos/encerramento são 2.21.

## 16. Epílogos e conclusão — Task 2.21

Stage01EndingScript usa Stage01State/DialogueSession para selecionar e registrar textos por recibo, sem repetir consumo/moral. Ofertas reais ficam em eventos da resolução. SaciEpilogue herda saci_climax.tscn e coordena EndingTableau, HUD inferior e conclusão/créditos por teclado; não reconstrói mapas. StageEndingVisual atua apenas na apresentação, com shader abaixo da HUD. Mural conserva pintura e acrescenta flores; C usa variante organizada, garrafa pendente e escada disponíveis. Áudio via AudioManager único, gravações ainda pendentes. **477/477 testes**, 30 scripts e 17.743 asserts, sem erros ou warnings de execução. Contrato: core/endings/README.md. Próxima: 2.22.


## Revisão de apresentação e ações da batalha — 24/11/2026

SaciBattleArt referencia PNGs reais idle/attack/hurt/laugh a 8 FPS, em canvas virtual 160×160 por margens simétricas, sem alterar fontes. Attack nas respostas/travessuras; hurt nas tentativas de captura; laugh em ações amigáveis, usando os nove frames recebidos em battle/laughing. Reações pontuais voltam a idle; a pose padrão tem loop. O GIF 640×360, 30 quadros de 100 ms, foi convertido sem perda em atlas e SpriteFrames, tocado por AnimatedSprite2D atrás da UI. Efeitos reduzidos congelam só o fundo; nenhuma regra muda.

Menus Agir / Item / Confrontar: Agir agrupa piada, brincadeira, origem, elogio, ofertas possuídas e Propor amizade. Não há Poupar independente; a proposta pode ser tentada a qualquer momento e recebe resposta narrativa sem resolver antes dos requisitos. Calma, turnos e contenção são internos, sem Status/medidores ou mensagens numéricas. Foco por ID, recursos, investigação e finais permanecem. Nenhum Autoload, inventário ou save novo.

**Validação:** integração inicial com 485/485 testes do projeto, 30 scripts e 18.014 asserts; após receber a risada, 74/74 direcionados (50 combate e 24 epílogos), 1.059 asserts, sem erros ou warnings de execução. Godot 4.7.2 / GUT 9.6.1 headless. Sintaxe pura aprovada; pixels do GIF e preservação de mapas/configuração/fontes verificados. Logs: /tmp/entre_lendas_battle_art/.

Rastreabilidade/efeitos de leitura/tutorial ausentes no catálogo foram restaurados a partir dos contratos existentes; falas/escolhas/UIDs preservados. Mapas de exploração e project.godot intactos. Revisão nativa/sonora de 2.23 continua aberta; o ambiente não dispõe de acesso ao display gráfico. Detalhes: core/combat/README.md e stages/stage_01_saci/SACI_TURN_COMBAT.md. Task 2.22 permanece a próxima.
