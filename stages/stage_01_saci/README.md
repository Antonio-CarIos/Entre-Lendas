# Casa e cidade: térreo, quarto, quintal e Santa Teresa

A saída central inferior do térreo agora leva à cidade, com confirmação ao caminhar e retorno pela fachada da casa. A montagem de `santa_teresa_map.tscn`, os controles, os pontos narrativos e os assets ainda necessários estão documentados em [SANTA_TERESA.md](SANTA_TERESA.md).

**Entrada por Novo Jogo:** a Task 2.4 liga o menu à introdução da colega e depois à cidade. Leitura por E/Enter, Esc para pular, spawn/estado sob fade e arte pendente estão em [BOOK_INTRO.md](BOOK_INTRO.md). A introdução também pode ser executada isoladamente com F6.

`house_interior.tscn` mantém o mapa, os TileMapLayers, os móveis e as colisões desenhados no editor. O script coordenador conecta as escadas e as portas. A porta existente da cozinha tem uma área de interação filha; os coletáveis mantêm seus identificadores persistentes.

## Câmera do térreo

A câmera ativa é `YSortRoot/Player/Camera2D`; a câmera antiga na raiz está desativada. Ela acompanha o Player e para nas bordas do piso: atualmente, de **(-32, 224) a (672, 672)**. O componente `components/camera/room_camera.gd` recalcula esses limites a partir do `FloorLayer` ao iniciar a cena, acompanhando futuras alterações do tamanho do mapa.

Na resolução base de 640 × 360, o zoom é 1:1, com enquadramento 16 px acima dos pés e sem atraso de suavização. Se a área visível da janela superar o tamanho do cômodo, o zoom aumenta uniformemente em passos inteiros para manter a tela dentro dos limites, preservando as proporções da pixel art. Ao voltar à resolução base, a escala 1:1 é restaurada. O inventário e os diálogos continuam independentes da câmera.

`OutsideDarkness`, atrás dos tiles, cobre os espaços transparentes do contorno irregular com o mesmo tom escuro do quarto, evitando o fundo cinza do renderizador. Nenhum tile, móvel, colisão ou ponto de chegada foi reposicionado para ajustar o enquadramento. Os limites e o zoom são atualizados antes de revelar a chegada após o fade.

`house_bedroom.tscn` é um mapa editável de **20 × 15 tiles de 32 px (640 × 480 px)**. Usa o mesmo piso e as mesmas paredes de `assets/art/tilesets/stage_01/house/house_interior_structure.png`, com móveis recortados de `house_furniture_atlas.png`:

- `FloorLayer`: piso de madeira.
- `FloorDetailsLayer`: tapete, sem colisão.
- `WallsAndStairsLayer`: paredes, limites do cômodo e escada. O centro da escada é transitável; as laterais têm colisão.
- `YSortRoot/State_Organized`: cama, criado-mudo, armário, espelho, escrivaninha, cadeira, estante, plantas, janela e decoração. Os móveis físicos têm `Sprite2D` e `CollisionShape2D`, Layer 1 e Mask 2. A base dos sprites coincide com a origem dos móveis para Y-Sort.
- `SpawnPoints`, `Transitions` e `GameplayHUD`: chegada, saída e inventário.

## Escadas e fade

| Origem | Gatilho | Direção | Destino / chegada |
| --- | --- | --- | --- |
| Térreo | `Transitions/StairsToBedroom` em `(496, 532)` | Subir | Quarto / `SpawnPoints/FromHouseInterior` em `(496, 328)`, olhando para cima |
| Quarto | `Transitions/StairsToHouseInterior` em `(496, 409)` | Descer | Térreo / `SpawnPoints/FromBedroom` em `(496, 608)`, olhando para baixo |

Não é necessário pressionar E. O Player precisa caminhar na direção da escada e entrar no gatilho. O gatilho do térreo fica antes da colisão existente no topo. Ambos os pontos de chegada ficam fora dos gatilhos, permitindo explorar antes de voltar.

`components/transitions/stair_transition.tscn` detecta apenas o corpo do Player (Mask 2) e emite um sinal para `house_level.gd`. O serviço `core/navigation/scene_transition.gd`, filho persistente de `WorldState`, escurece a tela por 0,28 s, troca a cena sob a tela preta e revela o destino por 0,28 s. A movimentação e a UI ficam bloqueadas durante a travessia; a câmera acompanha o ponto de chegada. Não foi necessário modificar os Autoloads ou as configurações de `project.godot`.

O inventário e o estado moral permanecem em `WorldState`. Cada coletável do térreo tem um `persistent_id`, para continuar removido do mapa ao retornar, inclusive quando foi consumido em uma combinação. Essa persistência é da sessão atual; `WorldState.reset()` inicia um novo jogo e limpa esses registros.

As narrativas da cama, a versão caótica do quarto e o bloqueio por crina descritos no design da fase continuam reservados para as próximas tasks; a ligação atual entre os andares fica disponível para construir e testar os mapas.

## Quintal e porta da cozinha

`house_backyard.tscn` tem uma área jogável de **26 × 21 tiles (832 × 672 px)**, com grama, caminhos de terra, fachada e telhado da casa, barris, árvore, varal, animais, cerca e porteira. A pintura manual dos cinco TileMapLayers permanece intacta.

Todos os recortes de 32 × 32 px dos atlas já usados pelas quatro camadas do quintal estão cadastrados e selecionáveis no editor, inclusive os recortes transparentes. `FloorLayer`, `FloorDetailsLayer` e `GroundEdgesLayer` disponibilizam os 462 recortes do terreno; `WallsAndFenceLayer`, os 620 recortes da estrutura. Essa liberação preserva o desenho do mapa e os polígonos de colisão existentes; novos tiles não recebem colisões automaticamente.

- `FloorLayer`: grama contínua.
- `FloorDetailsLayer`: terra dos caminhos/canteiro e pedras da varanda.
- `GroundEdgesLayer`: recortes nativos de grama que suavizam as bordas da terra.
- `WallsAndFenceLayer`: fachada física da casa.
- `RoofLayer`: telhado e detalhes visuais. Os beirais são elementos acima dos personagens: `z_index = 1`, sem polígonos de colisão nas telhas. O Player pode passar sob as bordas, sendo encoberto por elas. Seu TileSet mantém `Physics Layer 0` habilitada na camada World (Layer 1, Mask Player) para edição, mas as bordas devem permanecer sem colisão; o bloqueio físico corresponde às paredes e à estrutura da casa. `State_Organized/HouseStructure` bloqueia a parte da construção acima da fachada, impedindo atravessar a casa por baixo do telhado.
- `YSortRoot/State_Organized`: props editáveis com nomes próprios, sprites e colisões dos obstáculos. Os postes do varal têm colisão; o espaço entre eles fica livre. A cerca permanece fechada.
- `YSortRoot/SharedProps/WorldBounds`: limites físicos do mapa.

Na cozinha, aproxime-se da porta e pressione **E**, olhando para ela. Aparece **“Deseja sair e ir para o quintal?”**, com **Sim** e **Não**, selecionáveis por teclado. **Sim** realiza o fade e a troca de cena; **Não** ou **Esc** cancelam e restauram a movimentação. **Tab** cancela a pergunta e abre o inventário. No quintal, a porta da fachada pergunta **“Deseja entrar na casa?”** e permite voltar pelo mesmo fluxo.

| Origem | Área de interação | Destino / chegada |
| --- | --- | --- |
| Cozinha | `YSortRoot/State_Organized/Door/BackyardDoor`, centro em `(36, 344)` | Quintal / `SpawnPoints/FromHouseInterior`, `(140, 320)`, olhando para cima, diante da porta |
| Quintal | `YSortRoot/State_Organized/KitchenDoor/ReturnToHouse`, centro em `(140, 284)` | Térreo / `SpawnPoints/FromBackyard`, `(36, 392)`, olhando para baixo |

Ao iniciar o quintal com **F6**, `house_level.gd` usa o marcador indicado em `initial_spawn_path`: `SpawnPoints/PlayerEntrySpawn`, também em `(140, 320)`, olhando para cima. A chegada fica livre de colisões e já ao alcance da porta com **E**; não ocorre troca automática de cena. O spawn de entrada pela casa é `FromHouseInterior`. Ao mover a porta, ajuste os dois marcadores e seu metadado `facing_direction`; a posição inicial usada em F6 vem do marcador, mesmo se o nó Player não tiver sido reposicionado no editor.

A origem de `State_Organized/KitchenDoor` está na soleira, em `(140, 288)`, e seu sprite, colisor e área de interação ficam alinhados. Os postes do varal estão em `(84, 542)` e `(340, 542)`, com colisores na base; a área sob a corda permanece transitável. `Tree` tem colisão somente no tronco, permitindo passar sob a copa. `WoodenBarrel` e `WoodenBarrelV2` ficam em `State_Organized`, com pivôs e colisores na base. Esses ajustes mantêm as posições visuais dos sprites e retiram os bloqueios que antes ficaram em áreas vazias.

`components/interactables/scene_door.tscn` usa a mesma camada dos coletáveis (valor de bits **4**, detectado pela Mask 4 do Player). É uma área sem colisão física. `GameplayHUD` emite o pedido de viagem após a confirmação, e `house_level.gd` aciona o serviço de fade existente. O inventário e os registros de coleta permanecem durante a ida e a volta.

Os puzzles do varal e da porteira, suas falas e a coleta narrativa pertencem às próximas tasks da Sprint 02.

### Animais e profundidade do quintal

`YSortRoot/Horse` instancia `entities/npcs/animals/horse.tscn` em `(744, 600)`, no canto inferior direito, com cinco frames de alimentação em loop a 8 FPS. O cavalo permanece parado; `SpawnPoints/HorseSpawn` marca sua posição, já ocupada pelo animal.

`YSortRoot/Chicken` e `Chicken2` instanciam `entities/npcs/animals/chicken.tscn` em `(408, 492)` e `(480, 552)`. Cada galinha caminha de 8 a 16 px por vez a 9 px/s, sempre a até 24 px da posição inicial, e para para comer antes de voltar a caminhar. Os ritmos são diferentes. Os parâmetros ficam expostos no Inspector de cada instância; mover uma galinha no editor muda o centro do seu passeio. A caminhada usa as animações `walk_down`, `walk_up`, `walk_left` e `walk_right`, com oito frames por direção em loop a 8 FPS. Os frames de 36 × 36 e 40 × 40 são recortados por `AtlasTexture` para 32 × 32, alinhados aos pés, sem alterar os PNGs; o balanço provisório foi removido. Os sete frames de alimentação norte/sul usam recortes de 32 × 32, alinhados às poses paradas sem modificar os PNGs.

Os animais têm colisores somente nos pés e usam as camadas World e NPCs (bits `5`), permitindo colisão com a máscara World já usada pelo Player. As galinhas também detectam o Player e os obstáculos e param para comer quando encontram uma colisão.

As camadas de chão têm `z_index = -2`; as cercas e a porteira, `-1`; a fachada, a árvore e os personagens permanecem em `0`; o telhado usa `1`, acima dos personagens. Os tiles de sombra do atlas (`4:7` e `5:7`) têm `z_index = 1` adicional, resultando em profundidade `2`: a sombra é desenhada sobre o Player e conserva a transparência original do PNG, sem colisão. Assim, casa e árvore cobrem as cercas, e os objetos em `YSortRoot` continuam ordenados pelos pés. A origem de `State_Organized/Tree` fica na base do tronco; seus sprites mantêm exatamente as posições visuais anteriores. A pintura dos cinco TileMapLayers e seus atlas foram preservados; os colisores foram alinhados à montagem atual.

Os tiles e props usados estão nas pastas de produção `house/`, `street/` e `forest/`, conforme `assets/art/README.md`. Para editar ou testar o quintal diretamente, abra sua cena no Godot e pressione **F6**. Ao reposicionar uma porta, ajuste também seu ponto de chegada no mapa correspondente.

## Validação

A forma oficial aprovada do Saci é o redemoinho já fornecido. A prévia F6 em `saci_visual_preview.tscn` mostra os frames reais e não altera o progresso. Arte e pendências futuras: [ART_REQUIREMENTS.md](ART_REQUIREMENTS.md).

A abertura da garrafa e a conversa da Cena 4 estão integradas à casa, com seis caminhos, empatia, retomada e validação do marcador. Contratos e testes: [SACI_CONVERSATION.md](SACI_CONVERSATION.md). A entrega à Cena 5 inicia a saída/desmaio e o despertar jogável da Task 2.11; detalhes em [SACI_DEPARTURE.md](SACI_DEPARTURE.md).

A Cena 3 usa `HouseInvestigation` no térreo/quarto. Os pickups mecânicos antigos continuam em `tests/fixtures/inventory_mechanics_lab.tscn`. O marcador de despertar foi validado e corrigido para (320,440) na Task 2.11. A Task 2.12 completou as interações da casa caótica editável: despertar, garrafa, pista, crina e saída para a cidade. Controles, física, testes e limites gráficos em [HOUSE_CHAOS.md](HOUSE_CHAOS.md).

```bash
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

`tests/test_house_navigation.gd` verifica os recortes do atlas, os materiais compartilhados, o padrão dos móveis, os limites do mapa e os caminhos até os móveis usando a colisão real dos pés do Player. Também executa a ida e a volta pelo gatilho de física, conferindo a tela preta na troca, o bloqueio da movimentação/UI, os pontos de chegada, a ausência de transições repetidas e a persistência dos coletáveis já combinados.

`tests/test_backyard_navigation.gd` verifica os recortes e as camadas do quintal, a circulação até os pontos principais com o tamanho real dos pés do Player, o alcance da porta da cozinha e os fluxos Sim/Não/Esc/Tab. Também executa a ida e a volta por input real e verifica a persistência do inventário e dos coletáveis.

`tests/test_backyard_animals.gd` verifica a profundidade das cercas, a posição e o loop do cavalo, os frames das duas galinhas, a alternância de atividades, o raio dos passeios e a colisão com obstáculos.

`tests/test_house_camera.gd` verifica a câmera ativa, os limites calculados pelo piso, o enquadramento real nas bordas e nos pontos de chegada, o fundo escuro e o redimensionamento em formatos horizontal, ultrawide e vertical.

**Task 2.13:** cidade/quintal com luz do pós-redemoinho, narração da rua única, sete observações por E em ordem livre, rastros físicos validados e orientação sem soluções. Montagem manual, física, animais e spawns preservados. Recompensas e puzzles de cada POI continuam nas tasks seguintes. Contrato e controles: [STREET_HUB.md](STREET_HUB.md).

**Task 2.14:** varal completo com sete gorros, roupas/menus, coleta única e diário, cavalo/crina e fita na porteira, preservando as rotas e os animais. A aproximação do varal passou ao poste esquerdo em (84,578), olhando para cima; os gorros também aceitam E individualmente. Controles, posições e validação: [BACKYARD_PUZZLE.md](BACKYARD_PUZZLE.md).

**Task 2.15:** banco oferece cachimbo/fumo somente se a mesma unidade não foi guardada na casa. Memória/página retomam sem repetir trechos concluídos; Guardar/Deixar, fumaça nativa e banco vazio após coleta/consumo. Aproximação por E em (512,416), para cima. Montagem e física preservadas. Contrato e testes: [PLAZA_PIPE.md](PLAZA_PIPE.md).

**Task 2.16 funcional (23/11/2026):** Seis quadros reais e três pinturas recebidas integrados por AtlasTexture, com textos completos, pista única, escolhas por teclado e persistência. Quadro 2 sincronizado ao bambu; quadro 5 usa vento nativo em seis poses a 8 FPS, congelado na leitura e oculto com efeitos reduzidos. Não há frames PNG fictícios, ícones usados como grafites ou alterações nas imagens originais. **375/375 testes**, 26 scripts e 12.359 asserts, sem erros ou warnings de execução; **52/52 direcionados** de mural/bambu/cidade, incluindo 26/26 do mural. Contrato: [MURAL_INVESTIGATION.md](MURAL_INVESTIGATION.md). Próxima pendente: 2.22.

**Task 2.17:** jornais de 1917 e gomo rachado com marca de mãozinha integrados por E, Ler/Depois e duas páginas únicas, em qualquer ordem. O conteúdo do bonde libera a confiança da quitandeira; o bambu usa o mesmo pulso do quadro 2. Composição nativa editável sem física/PNGs novos, preservando passagem e mapas. Contrato: [STREET_CLUES.md](STREET_CLUES.md). O mural foi integrado em 2.16; a entrega da peneira é 2.18.

**Task 2.18 funcional (23/11/2026):** Quitandeira existente em idle_down, atrás do balcão, com E em (144,560) olhando para cima. Psiu! Ele foi embora?, dois ramos, história do fubá/pão e receita completa da avó. Confiança por muro OU bonde libera uma única peneira após confirmar toda a fala de entrega; cancelar permite voltar. Combinar continua na UI existente, sem nova receita ou inventário. **393/393 testes**, 27 scripts e 12.663 asserts, sem erros ou warnings de execução; **18/18 novos e 88/88 direcionados**. Mapas, física, NPC, Player, configuração e roteiro-fonte preservados. Contrato: [VENDOR_INVESTIGATION.md](VENDOR_INVESTIGATION.md). Próxima: Task 2.22.

**Task 2.19 (23/11/2026):** Ladeira/terraço editável de 1024 × 1280 ligado à rua norte, com escadarias, patamar, jardins, casas e praça. Visita limpa antes do caos; pegadas, vento crescente e Saci/furacão durante a investigação. Advertência aceita captura OU amizade, permite insistir/voltar e preserva recursos. E no Saci abre a cena Control do encontro, com prólogo, quadrado vermelho e retorno seguro. A Task 2.20 integrou turnos e resolução, conforme seção abaixo. Todos os 497 blocos anteriores da cidade preservados; demais mapas/configuração/roteiro-fonte intactos. Assets existentes suficientes; detalhes e edição em [CLIMAX_ACCESS.md](CLIMAX_ACCESS.md).

**Validação da Task 2.19:** **412/412 testes**, 28 scripts e 17.030 asserts, sem erros ou warnings de execução; 19/19 novos testes. Godot 4.7.2 / GUT 9.6.1 headless, 195,245 s. Fábrica pura aprovada também em `--check-only`.

**Task 2.20 funcional (23/11/2026):** batalha narrativa por teclado com calma/ganhos únicos, captura em três etapas, amizade condicionada, travessuras por turno e recuperação C. Itens reservados só são consumidos na confirmação A/B, em lote atômico; recuar preserva recursos. Quadrado vermelho mantido e Resource de apresentação pronto para fundo/SpriteFrames definitivos. Mapas, project.godot e roteiro-fonte preservados. **41 testes específicos** e 135/135 direcionados passaram. Epílogos integrados na Task 2.21 abaixo; próxima: 2.22. Controles e mecânicas: [SACI_TURN_COMBAT.md](SACI_TURN_COMBAT.md).

**Validação completa da Task 2.20:** **453/453 testes**, 29 scripts e 17.529 asserts, sem erros ou warnings de execução. Godot 4.7.2 / GUT 9.6.1 headless.

**Task 2.21 funcional (23/11/2026):** epílogos A/B com textos completos e condicionais, leitura retomável por trechos, garrafa/rolha ou pétalas, estados organizados dos mapas, mural desbotado/flores e conclusão/créditos por teclado. C conserva investigação, garrafa pendente e escada do quarto; somente A/B concluem a fase. Consumo e moral não se repetem. Todos os mapas/cenas existentes e project.godot preservados; metadados do roteiro restaurados sem mudar falas/escolhas. 24/24 testes específicos finais e 145/145 direcionados. Áudio final/revisão gráfica nativa seguem em 2.6/2.23; pausa/save são a próxima 2.22. Contrato: [SACI_ENDINGS.md](SACI_ENDINGS.md).

**Validação completa da Task 2.21:** **477/477 testes**, 30 scripts e 17.743 asserts, sem erros ou warnings de execução. Godot 4.7.2 / GUT 9.6.1 headless.


**Revisão da batalha (24/11/2026):** sprites frontais idle/attack/hurt/laugh e GIF animado integrados, com PNGs originais intactos. A risada usa os nove frames recebidos em battle/laughing, sem loop e com retorno a idle. Agir reúne ações de amizade, ofertas e Propor amizade; sem Poupar separado ou contadores visíveis. O progresso é comunicado pelos diálogos, mantendo requisitos narrativos e consumo único. Detalhes: [SACI_TURN_COMBAT.md](SACI_TURN_COMBAT.md). Tasks 2.22/2.23 continuam pendentes.
