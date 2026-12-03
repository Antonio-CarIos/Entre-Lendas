# Menu principal — Sprint 02, Task 2.1

**Task 2.7:** o HUD exibe o objetivo da fase durante a exploração e o oculta nos modais. A chegada a Santa Teresa apresenta narração/tutorial antes de liberar movimento; portas podem usar roteiro opcional para Sim/Ainda não. Detalhes da primeira entrada e retorno: [CITY_ARRIVAL.md](../stages/stage_01_saci/CITY_ARRIVAL.md).

Pressione **F5** para iniciar em `ui/main_menu.tscn`. A capa original fica inteira acima dos botões; uma segunda camada da mesma imagem, escurecida e com proporção preservada, preenche o fundo. O layout foi verificado em 640 × 360, 360 × 640, 960 × 360 e 320 × 240.

- **Direcionais:** escolher opções; esquerda/direita ajustam o volume quando o slider está selecionado.
- **E/Enter:** confirmar. **Esc:** retornar; na tela principal, abre a confirmação de saída.
- **Novo Jogo:** usa o serviço `WorldState.scene_transition`, bloqueia input durante o fade, limpa inventário/decisões/coletas e abre a introdução existente da colega.
- **Opções:** volumes e mudo de Master/Music/SFX, velocidade do texto e redução de tremor/flashes, persistidos em `user://preferences.cfg`. ↑/↓ percorrem a lista com rolagem automática, ←/→ ajustam sliders, E/Enter alternam opções. Controle e integração da Task 2.6 estão documentados em [core/audio/README.md](../core/audio/README.md); os arquivos de áudio e a mistura final continuam pendentes.
- **Créditos:** equipe, colaboração na introdução, Anokolisa/World Build e fonte do projeto. Direcionais para cima/baixo permitem rolar o texto em janelas pequenas.
- **Sair:** confirmação com Não selecionado inicialmente; Sim fecha o executável.

Não existe botão Continuar antes da implementação da Task 2.22. A propriedade `new_game_confirmation_required` prepara a integração com salvamento: quando habilitada, Novo Jogo pergunta antes de substituir o progresso. Nesta entrega, não há detecção fictícia de saves.

## Integração e limites desta entrega

Somente a cena inicial foi alterada em `project.godot`. Os mapas, a composição/arte/shaders da introdução e as transições de exploração permanecem preservados. F6 continua executando o mapa aberto para edição.

`SceneTransition.open_scene()` atende telas sem Player e conserva o fade persistente; `travel_to()` continua cuidando de portas e escadas. Destino ausente é recusado antes do reset, e o menu continua utilizável. Os controles da cena de destino ficam suspensos até terminar o fade.

A entrega original da Task 2.1 terminava ao entrar na cutscene existente. A **Task 2.4** completou leitura por teclado, efeitos e saída até a cidade; a arte de páginas ainda pendente está documentada em [BOOK_INTRO.md](../stages/stage_01_saci/BOOK_INTRO.md).

Para a futura **Task 2.20**, o usuário pediu um **quadrado vermelho como representação provisória do Saci em batalha**, enquanto prepara os assets. Essa exceção autoriza o placeholder de combate, sem alterar a arte de exploração existente.

## Validação

```bash
godot --headless --path . -s addons/gut/gut_cmdln.gd -gtest=res://tests/test_main_menu.gd -gexit
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

Os testes usam arquivo de preferências próprio e restauram áudio, janela, cena e estado global. A suíte do menu inclui chegada real à introdução, proteção contra duplo acionamento/input no fade, cancelamento da confirmação de nova partida, falha de destino sem perda de progresso, persistência/validação das opções e geometria dos painéis em diferentes proporções.

Validação da Task 2.1: **8/8 testes do menu e 110/110 testes do projeto aprovados** na entrega original, sem erros ou warnings na suíte completa. A abertura da cena principal também foi executada por CLI. Seu checklist já foi aplicado à Sprint 02. A fundação narrativa da Task 2.2 está documentada em [core/stages/README.md](../core/stages/README.md); as próximas entregas continuam seguindo a ordem da sprint, uma por pedido.

## Diálogos e cutscenes — Task 2.3

`GameplayHUD.start_dialogue(catalog, entry_id)` apresenta narrador/personagem, páginas e respostas por E/Enter, direcionais e Esc quando permitido. O primeiro acionamento revela o texto; outro confirma a resposta. O inventário não substitui um diálogo ou uma sequência ativa. As confirmações de coleta/portas e a fala simples da quitandeira continuam funcionando.

Para testar sem avançar a história real, abra **`ui/dialogue_preview.tscn` e pressione F6**. A prévia usa estado isolado e a conversa de três respostas do Saci. Por F5, Novo Jogo agora passa pelo livro e chega à cidade; veja [BOOK_INTRO.md](../stages/stage_01_saci/BOOK_INTRO.md).

O novo `DialogueView` usa o tema e a fonte pixel existentes, mede o texto para paginar e acompanha o foco ao rolar respostas. O layout foi verificado em 640×360, 360×640, 960×360 e 320×240. A documentação de Resources, condições, efeitos e sequências está em [core/dialogue/README.md](../core/dialogue/README.md).

## Diário — Task 2.5

Tab abre o inventário; J alterna Mochila/Diário. As seções também são acessíveis com ↑ na primeira linha, ←/→ e E/Enter. No diário, ↑/↓ escolhem páginas NOVA/LIDA; E abre opções, ←/→ escolhem Examinar/Ler. A última confirmação da leitura registra a pista, sem contar novamente nas releituras. Esc retorna; Tab/I fecha e restaura movimento. São sete pistas-base e uma página bônus de 31 de outubro, liberada pelas sete leituras. A distribuição das pistas nos POIs continua nas próximas tasks. Contratos, Resources e testes: [core/journal/README.md](../core/journal/README.md).

**Orientação de exploração (Task 2.13):** GameplayHUD.set_exploration_hint(texto) mostra uma linha curta abaixo do objetivo, com fonte pixel/contorno e quebra responsiva. A orientação aparece somente no modo NONE com sessão ativa; diálogos, inventário, fades e reset a ocultam. Cidade/quintal fornecem o texto a partir do progresso de observação, sem receitas nem leitura automática de pistas.

**Task 2.20:** SaciBattleEntry apresenta grade por teclado, foco estável por ID mesmo durante travessura, descrição de opções indisponíveis e submenus com retorno. SaciBattleHUD reutiliza diálogo paginado na metade inferior, mantendo inimigo visível e impedindo mochila/objetivo de exploração por baixo. DialogueView expõe panel_height_ratio/reserved_height com os valores antigos como padrão, preservando demais telas. Regras em [core/combat/README.md](../core/combat/README.md); arte final substitui o quadrado via Resource.

**Task 2.21:** SaciEpilogue reutiliza diálogo inferior e oferece conclusão/créditos por teclado após leitura completa. Novo Jogo retorna à introdução original e limpa o estado sob fade; menu preserva resultado. SaciEpilogueHUD dá prioridade à tela de conclusão, sem inventário por trás. Contrato: [SACI_ENDINGS.md](../stages/stage_01_saci/SACI_ENDINGS.md).


**Revisão da batalha (24/11/2026):** sprites frontais idle/attack/hurt/laugh e GIF animado integrados, com PNGs originais intactos. A risada usa os nove frames recebidos em battle/laughing, sem loop e com retorno a idle. Agir reúne ações de amizade, ofertas e Propor amizade; sem Poupar separado ou contadores visíveis. O progresso é comunicado pelos diálogos, mantendo requisitos narrativos e consumo único. Detalhes: [SACI_TURN_COMBAT.md](../stages/stage_01_saci/SACI_TURN_COMBAT.md). Tasks 2.22/2.23 continuam pendentes.

## Escrivaninha e livro de jornadas

O menu usa a arte da escrivaninha com os 24 quadros do abajur e a interface de
640 × 360. Em **Novo Jogo** e **Continuar**, o fade revela o livro com três
marcadores. Setas escolhem o slot, E ou Enter confirma e Esc volta. O mouse
também permite escolher. Um slot ocupado pede confirmação antes de iniciar
outra jornada. Em Continuar, slots vazios ou inválidos ficam indisponíveis.
Opções, Créditos e Sair continuam disponíveis na escrivaninha.

O atlas `abajur_atlas.png` reúne os 24 PNGs em quatro colunas, na ordem
original. Cada quadro tem 640 × 360. Os arquivos de conceito e as prévias
em vídeo servem como referência visual.
