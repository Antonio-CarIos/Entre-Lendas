# Ladeira e terraço — Task 2.19

`saci_climax.tscn` é o mapa editável de exploração ao norte de Santa Teresa: **32 × 40 tiles de 32 px (1024 × 1280)**. Abra a cena e pressione **F6** para editar/testar sem avançar a história. No Inspector da raiz, `preview_state` alterna `clean`/`chaotic` quando não há partida ativa. F5 continua iniciando pelo menu.

## Composição

O concept `assets/art/_inspirations/concepts_folklore/concept_stage_01_scene_08_climax_plaza.png.jpg` foi localizado e inspecionado. A praça retangular de pedra, os dois bancos ao norte e a aproximação central seguem essa referência; dois lances de escada, patamar intermediário com banco, muretas, jardins elevados, casas, árvores, flores e postes prolongam a subida. O caminho central usa o mesmo pavimento da cidade; a calçada, as casas e os postes reutilizam seus recursos de produção. A imagem de inspiração não é textura do mapa.

- `FloorLayer`: calçada contínua e limites da câmera.
- `FloorDetailsLayer`: pavimento da praça, patamar e caminho.
- `GardenDetailsLayer`: grama dos jardins elevados.
- `WallsAndStairsLayer`: degraus, sem colisão no percurso central. O TileSet oferece todos os 620 recortes originais da estrutura; uma segunda fonte guarda o recorte interno de degrau sem editar o PNG.
- `YSortRoot/SharedProps/*Parapet` e `*Garden`: faces e capeamento das muretas, editáveis como nós nativos.
- `YSortRoot/SharedProps`: decoração e obstáculos, com colisores World nas bases. Os jardins elevados bloqueiam passagem; a praça, as escadas e o patamar permanecem livres.
- `YSortRoot/State_Organized`, `State_Chaotic` e `Footprints`: apresentação derivada do estado narrativo, sem conceder itens ao carregar.

A câmera do Player usa `RoomCamera`, zoom inteiro e limites derivados do piso. Sua posição local `(0,-96)` enquadra mais da subida sem deslocar a imagem para fora dos limites. Os testes conferem o retângulo visível junto às extremidades e à chegada do combate.

## Acesso e estados

Na cidade, caminhar para cima em **(512,56)** aciona `Transitions/ClimbGate`. O caminho de observação por E na saída norte também chega ao mesmo controle. `SpawnPoints/FromClimax`, em **(512,144)**, fica fora do gatilho.

Antes do caos, a visita é limpa e preserva a fase atual. Na subida para o clímax, aparecem rastros de um único pé e rajadas. O Saci e o furacão no terraço ficam ativos durante o encontro. Preparação aceita **peneira com cruz + garrafa vazia OU cachimbo + três pistas-base lidas**. Sem preparação, a advertência na cidade oferece Subir/Voltar. Recusar ou apertar Esc devolve o movimento. Sair do gatilho e voltar permite tentar novamente.

A narrativa da subida usa cópia local do roteiro completo, adaptando a forma oficial do Saci com redemoinho. `intro_climb` e `intro_climax` só são registrados ao confirmar seus textos. A narração do topo começa ao chegar a **y ≤ 480**, não na base da escadaria.

O avanço para `scene_8_climax` pertence à viagem válida, nunca à simples carga/F6. Na recuperação, a viagem usa as duas arestas legais existentes: `incomplete_recovery → scene_7_street_hub` sob preto e `scene_7_street_hub → scene_8_climax` após a chegada confirmada. Reentrar preserva inventário, leituras, pintura e identidades dos objetos.

| Referência | Posição / uso |
| --- | --- |
| `SpawnPoints/FromCity` | (512,1200), olhando para cima; fora da saída manual. |
| `Interactions/ReturnCity` | Centro (512,1248); E a partir de (512,1208), olhando para baixo. Pergunta antes de descer. |
| `YSortRoot/State_Chaotic/Furacao` | (512,352). A decisão aparece ao chegar a y ≤ 432. |
| `SummitBarrier` | Faixa de colisão na largura do mapa em y = 400, ativa enquanto o Saci está presente. |
| `SpawnPoints/FromBattle` | (512,464), olhando para baixo; livre de colisão e da área do encontro. |

Descer durante o clímax leva à recuperação investigativa, sem resultado moral ou perda de recursos. Antes do encontro e após captura ou amizade, o topo fica livre e a viagem entre cidade e ladeira conserva a fase atual.

## Furacão e abertura da batalha

`ClimaxWhirlwind` combina o **Saci original em escala nativa** com cone, anéis de vento e quatro objetos orbitando (banco, página, gorro, sapato). As poses variam a 8 FPS; efeitos reduzidos deixam a composição estática e removem as rajadas da subida. O efeito não tem corpo ofensivo, dano, sobrevivência ou minigame de reflexo. A intensidade de ambiência cresce conforme a subida e é restaurada ao sair; gravações continuam pendentes no catálogo de áudio da Task 2.6.

Caminhar além do ponto de narração abre a pergunta **Deseja enfrentar o Saci?**. A resposta **Sim, enfrentar** segue a fala de abertura e o fade para **`saci_turn_combat.tscn`**. A resposta **Não, voltar** ou Esc faz o jogador caminhar 36 pixels para o sul. Manter o comando de subida pressionado durante o recuo não reabre a pergunta. Recuar na batalha volta à praça, e a recuperação C leva à cidade. Consulte [SACI_ENDINGS.md](SACI_ENDINGS.md) para os epílogos e [SACI_TURN_COMBAT.md](SACI_TURN_COMBAT.md) para as regras do combate.

Os assets atuais foram suficientes para esta montagem. Um sheet exclusivo para o furacão grande pode substituir a composição nativa no acabamento, mas não é dependência funcional para continuar. Nenhum PNG original foi modificado ou gerado.

## Validação e preservação

`tests/test_climax_access.gd` cobre o mapa e as regiões reais de atlas, caminhos com a colisão dos pés, câmera, viagens, preparação por ambas as rotas, cancelamento, insistência, fases, recuperação, narração no topo, interação por input, transição para `Control`, retorno seguro, destino indisponível, Novo Jogo e efeitos reduzidos. O roteiro-fonte permanece imutável.

```bash
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

Comparação com o snapshot desta entrega: **497 blocos anteriores da cidade preservados integralmente**; apenas cinco novos blocos (script, forma, área/filha e marcador). Térreo, quarto, quintal, introdução, prévia do Saci, placeholder antigo, `project.godot` e roteiro-fonte idênticos ao snapshot. A revisão visual nativa e sonora final permanece na Task 2.23; as prévias CPU inspecionadas e os testes headless verificam composição e funcionalidade, sem substituir essa revisão.

**Validação da Task 2.19:** **412/412 testes**, 28 scripts e 17.030 asserts, sem erros ou warnings de execução; 19/19 novos testes. Godot 4.7.2 / GUT 9.6.1 headless, 195,245 s. Fábrica pura aprovada também em `--check-only`.
