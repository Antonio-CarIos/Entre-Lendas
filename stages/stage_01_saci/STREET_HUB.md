# Rua caótica e investigação livre — Task 2.13

Após confirmar a saída da casa na Cena 6, a primeira chegada à cidade apresenta `hub.arrival`, do roteiro original. A HUD mantém o Player parado até a última confirmação e registra `intro_street_hub` somente ao terminar. Esc/Tab não pulam essa confirmação. Interromper/recarregar antes do fim retoma a narração; visitas posteriores não a repetem.

Cidade e quintal usam luz dessaturada `#9eaab8`. A música/ambiência seguem o AudioManager existente. Os sete pontos podem ser observados em qualquer ordem, sem inventário obrigatório, contagem de pistas ou concessão antecipada de recompensas. A Task 2.14 completou varal/cavalo/fita, descritos em [BACKYARD_PUZZLE.md](BACKYARD_PUZZLE.md). Os outros puzzles e textos completos continuam em 2.15–2.18.

## Pontos de interesse e controles

Caminhe até a aproximação indicada, olhe na direção correspondente e pressione **E**. Setas/WASD movimentam; **Tab** abre o inventário. Objetivo e orientação ficam visíveis somente durante exploração, desaparecendo em diálogo/inventário/fade. A orientação menciona a rua, as pessoas, o quintal e a subida, sem revelar receitas ou soluções.

| Ponto | Marcador de referência | Aproximação atual | Direção |
| --- | --- | --- | --- |
| Praça/banco | Cidade: `PointsOfInterest/PlazaBench` | (512,416) | Cima |
| Mural | Cidade: `PointsOfInterest/Mural` | (800,184) | Cima |
| Bonde | Cidade: `PointsOfInterest/Tram` | (176,336) | Cima |
| Quitandeira | Área da NPC existente, atrás do balcão | (144,560) | Cima |
| Bambuzal | Cidade: `PointsOfInterest/BambooGrove` | (880,552) | Cima |
| Varal | Quintal: `Clothesline/ClotheslinePoint` | (84,578) | Cima |
| Cavalo/porteira | Quintal: `Horse/HorsePoint` | (688,600) | Direita |

Placa e janela também passam às variantes `hub.sign` e `hub.window`. O ponto norte permite observar a continuação dos rastros por E em (512,80), olhando para cima; a ligação física com a ladeira é a Task 2.19. A descida para mapa inexistente não foi habilitada.

As aproximações antigas em (176,352) e (800,208) interceptavam as colisões da quitanda e da fachada. As novas posições foram verificadas com os pés reais do Player, sem mover essas construções nem alterar seus corpos. A área do bonde segue o marcador com offset (0,18); a do mural, (0,8). Foram atualizadas as expectativas do teste de chegada para o bonde e para a substituição das variantes iniciais pelas investigativas, mantendo as verificações de input/colisão/recompensas.

## Composição e edição

Os TileMapLayers, TileSets/sub-recursos anteriores, casas, praça, quitanda, mural, bambuzal, postes e colisões foram preservados. Player, spawns, mapas do térreo/quarto e `project.godot` continuam idênticos ao início desta entrega. Nenhuma imagem original foi alterada.

A decoração nova é separada da física:

- Cidade: `YSortRoot/StreetChaos` contém três camisas nos postes, vaso/caixa flutuantes e almofada fora do lugar. Não possui CollisionObject2D. Os recortes do vaso/almofada e a caixa reutilizam os PNGs de produção.
- `components/environment/hanging_shirt.tscn` compõe uma camisa com polígonos/linhas alinhados a pixels, usando a paleta dos templates/atlas. É um nó editável com pregador, dobra e barra, sem PNG novo gerado. O quintal reutiliza a mesma peça.
- `HubChaosVisual` ancora os detalhes nos props/marcadores, com movimento em pixels inteiros. Reduzir efeitos mantém os objetos imóveis na posição base. Escala/rotação das construções e NPCs não são alteradas.
- `Footprints` contém seis percursos ramificados, usando exclusivamente `assets/art/tilesets/stage_01/forest/saci_footprints.png`, sempre o mesmo pé e sem alternância/espelhamento. `TrailMarkers` guarda as curvas como marcadores editáveis, validados na montagem física atual. A rede liga casa, praça, bonde, quitanda, mural, bambuzal e continuação norte, sem exigir uma ordem de visita.
- `FootprintTrail2D` tem prévia `@tool`; para ver os rastros no editor, habilite a visibilidade do grupo `Footprints`. Mova os marcadores para ajustar o desenho. O runtime não reconstrói TileMapLayers nem calcula/impõe um caminho ao jogador.

Ao mover um prop, ajuste seu marcador de interesse; as áreas `HubObservation` acompanham o marcador/offset. Ao alterar circulação, revise também `TrailMarkers` e execute os testes. Os seis grafites próprios, sete gorros e demais assets dedicados continuam nas tasks correspondentes de `ART_REQUIREMENTS.md`. Nenhum marcador vazio foi declarado mural/puzzle concluído.

## Estado e persistência

`HubObservation` estende DialogueInteractable e oferece entradas iniciais/investigativas conforme Stage01State. `HubInvestigationScript` cria uma cópia do Resource de observações e das entradas de chegada existentes; o catálogo-fonte não é adaptado em runtime. Os eventos `hub_observed_{plaza,mural,tram,vendor,bamboo,clothesline,horse}` registram apenas observação concluída. Cancelar não marca; reler não duplica. Não substituem desbloqueio/leitura do diário nem `viu_muro_ou_bonde`.

A quitandeira continua em idle_down atrás do balcão, com E na mesma área; a peneira não é entregue por essa observação. A Task 2.14 substituiu as observações de varal/cavalo pelos diálogos completos, menus, pistas e recompensas; a aproximação do varal foi movida ao poste esquerdo para não sobrepor os gorros. A Task 2.15 ligou a observação do banco à memória/página e à coleta única do cachimbo compartilhado com a casa; a observação pode ser interrompida antes de investigar o objeto. Detalhes: [PLAZA_PIPE.md](PLAZA_PIPE.md). A infraestrutura do mural está preparada em 2.16, mas ainda aguarda as seis pinturas/decalques/animação: enquanto faltarem, a observação genérica permanece e os slots não concedem pistas. Ver [MURAL_INVESTIGATION.md](MURAL_INVESTIGATION.md). Jornais/bambu continuam em 2.17 e diálogo completo da quitandeira em 2.18.

`BackyardInvestigation` especializa HouseLevel somente para luz/orientação/visibilidade da nova peça. Cavalo comendo, duas galinhas andando/comendo, porta da cozinha, telhado, sombras, cercas e colisões anteriores permanecem. Não se habilitou troca para State_Chaotic vazio no quintal.

As viagens reutilizam SceneTransition e WorldState. O circuito cidade → casa → quintal → casa → cidade preserva fase, observações, leituras e itens; não recoloca a garrafa nem repete introduções. Recarregar `incomplete_recovery` mantém o hub disponível e sua luz/decoração, sem disparar outro despertar. A resolução do final C e o acabamento desse retorno continuam nas tasks futuras. Reset/Novo Jogo desativam investigação/decoração; F6 inativo preserva a prévia original, sem recompensas.

Não há novo Autoload, inventário ou save concorrente. Persistência em disco continua na Task 2.22.

## Validação

A suíte cobre chegada, interrupção/retomada, os cinco pontos da cidade em duas ordens, os dois do quintal em ambas as ordens, variante da placa/janela/bonde, observação cancelada/repetida, circulação e cada impressão do rastro com a colisão real dos pés, circuito completo de mapas, animais, marcadores editados, efeitos reduzidos, orientação/modal, reset/F6 e recarga da recuperação. A fonte das pegadas é o PNG existente inspecionado. A classe de rastro passou também em `--headless --check-only`.

**303/303 testes aprovados**, 22 scripts e 11.220 asserts, Godot 4.7.2 / GUT 9.6.1, sem erros ou warnings de execução; **15/15 testes específicos**. O resultado inclui a recarga da recuperação.

O roteiro compartilhado voltou a estar sem os metadados de leitura/tutorial/rastreabilidade no início desta execução. Foram restaurados somente os campos ausentes, a partir das condições de pistas e da tabela de `core/dialogue/stage_01/README.md`; falas, escolhas e UIDs foram preservados. O teste de gravação/recarga do catálogo continua exigindo esses campos. A causa da perda não foi atribuída sem evidência.

```bash
godot --headless --path . -s addons/gut/gut_cmdln.gd -gtest=res://tests/test_street_hub.gd -gexit
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

Logs: `/tmp/entre_lendas_task213/full_final.log`. Headless valida fluxo e geometria; a revisão gráfica/sonora nativa continua em 2.23, assim como as gravações ausentes do catálogo de áudio.

**Atualização da Task 2.18:** a observação da quitanda agora leva à conversa completa e à entrega única condicionada à investigação real do muro/bonde. Mero registro do POI não concede confiança ou peneira. As sete observações e seus percursos continuam disponíveis. Contrato: [VENDOR_INVESTIGATION.md](VENDOR_INVESTIGATION.md).
