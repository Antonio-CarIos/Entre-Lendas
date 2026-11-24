# Praça e cachimbo alternativo — Task 2.15

O banco da cidade oferece a mesma unidade de cachimbo/fumo da casa organizada. Na investigação (`scene_7_street_hub` ou `incomplete_recovery`), aproxime a protagonista de **(512,416), olhando para cima**, e pressione **E**. A observação da sombra/rastros continua registrando `hub_observed_plaza`; em seguida, se a unidade ainda estiver disponível, aparece a descrição do cachimbo/fumo.

A memória conserva integralmente a voz do Saci: bambu, sete anos, setenta e sete anos, cogumelo e Saci-Cererê. Depois apresenta a página **Origem do Saci** e a escolha **Guardar/Deixar**, por direcionais e E/Enter. Esc interrompe e devolve o movimento. Deixar mantém a coleta disponível. A mochila continua em Tab, com o ícone limpo original; não se criou outro inventário nem outra unidade de recompensa.

## Estado compartilhado e retomada

`PlazaBenchInvestigation` especializa a área `HubObservation` que já existia no banco. Compõe uma cópia de `HouseInvestigationScript` com a observação da praça; os Resources-fonte e seus textos/labels permanecem intactos. A praça usa os mesmos IDs `pipe.*`, a mesma página `journal.origin`, os mesmos efeitos e o mesmo `Stage01State` da casa.

- `pipe_memory_bamboo`: checkpoint após confirmar o primeiro trecho completo. Interromper o segundo trecho permite retomá-lo sem repetir o primeiro, inclusive entre casa e praça. Apenas revelar o texto não grava esse checkpoint.
- `pipe_memory`: conclusão da memória; libera `clue_origem_saci`, sem marcar leitura.
- `read_clue:clue_origem_saci`: exige confirmar o último trecho da página. Cancelar mantém a página pendente; a próxima inspeção retoma a página, sem repetir a memória.
- `claim_cachimbo_fumo`: registra a identidade permanente antes de emitir a alteração de inventário. Guardar oculta cachimbo/fumaça imediatamente. Consumir/oferecer a unidade não permite outra coleta. O teste de consumo exercita a remoção do inventário, sem antecipar o sistema de batalha.

`NarrativePipe.is_available()` e `next_memory_entry()` são consultas compartilhadas entre casa, área do banco e apresentação. Depois de lida a página, novas inspeções pulam diretamente da descrição à escolha. A memória e a pista contam uma única vez. O banco continua interagível após coleta, com descrição de banco vazio/sombra/rastros, sem anunciar fumaça ou um objeto para pegar.

A casa permanece caótica nas revisitas da Cena 7; a implementação não força uma regressão à casa organizada para oferecer o cachimbo novamente. O circuito praça → casa → cidade conserva fase, quantidade, memória e leitura. Recuperação incompleta também preserva tudo; reset/Novo Jogo limpa a sessão. Save em disco permanece na Task 2.22.

## Apresentação e edição

`YSortRoot/SharedProps/PlazaBench/BenchPipe` contém o PNG original `cachimbo_fumo.png` a 0,75× e o material de brilho somente do mapa. É filho visual do banco, desenhado sobre o assento e antes da protagonista quando ela está à frente. Não há corpo ou segunda área de interação. `BenchPipeVisual` desenha três pequenos fragmentos de fumaça em pixels inteiros, sem PNGs novos ou uso de imagens conceituais. Reduzir efeitos mantém a fumaça estática.

A apresentação e a área acompanham `PointsOfInterest/PlazaBench`, com offsets editáveis (-10,-18) e (0,12). Ao mover o banco físico no editor, ajuste esse marcador como nos demais POIs. A memória aplica a mesma tonalidade moderada da casa; cancelamento, saída da cena, reset e alteração das preferências restauram a luz. Não há tremor nem flash obrigatório, e o conteúdo permanece textual.

Comparação com snapshot do início desta Task: **441 blocos anteriores de nós/sub-recursos da cidade preservados**. O único bloco anterior alterado foi o script da área do banco; sua posição, forma e camadas continuam iguais. Foram acrescentados dois nós visuais e um ShaderMaterial, além das referências externas. TileMapLayers, TileSets, colisões, casas, praça, NPC, Player, câmera, portas e spawns não mudaram. Térreo, quarto, quintal e `project.godot` permanecem idênticos byte a byte ao snapshot. PNGs não foram alterados.

## Validação

`tests/test_plaza_pipe.gd` cobre memória completa, desbloqueio/leitura/coleta separados, Guardar/Deixar, interrupção antes/depois do primeiro trecho, página cancelada, casa primeiro com coleta/recusa/página pendente/memória parcial, praça primeiro com ida/volta real, consumo sem reaparecimento, recuperação, reset/F6, marcador editado, efeitos reduzidos e restauração da luz. Usa E e direcionais nas cenas de produção, com colisão real dos pés.

Os testes anteriores de observação do hub continuam confirmando `hub.plaza` e interrompem voluntariamente a investigação opcional em `bench.pipe`, antes de desbloquear uma pista. A suíte nova cobre a continuação completa. A suíte da casa mantém a cobertura anterior.

```bash
godot --headless --path . -s addons/gut/gut_cmdln.gd -gtest=res://tests/test_plaza_pipe.gd,res://tests/test_house_investigation.gd,res://tests/test_street_hub.gd -gexit
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

Validação direcionada: **43/43 testes**, incluindo **14/14 novos**, 742 asserts. Suíte completa: **333/333 testes**, 24 scripts e 11.746 asserts, Godot 4.7.2 / GUT 9.6.1, sem erros ou warnings de execução. Sintaxe do catálogo validada também por `--headless --check-only`; os scripts de cena foram compilados/exercitados pela suíte. Logs em `/tmp/entre_lendas_task215/targeted.log` e `full.log`; comparação da montagem em `preservation.json` no mesmo diretório. A importação do editor registrou as classes/UIDs sem erros de parser; o ambiente bloqueou apenas o socket TCP do editor (`ERR_CANT_CREATE`), sem afetar a execução dos testes.

A revisão gráfica/sonora nativa permanece na Task 2.23; as gravações ausentes continuam no catálogo de áudio. Não se anteciparam mural, entrega da peneira ou batalha.
