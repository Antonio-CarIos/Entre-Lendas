# Pausa e checkpoints da fase do Saci

Esc fecha primeiro a interface que está em uso. Na exploração ou no turno livre
da batalha, Esc abre a pausa. Use as setas e E/Enter para retomar, abrir as
mesmas opções do menu principal ou confirmar o retorno ao menu.

O livro de jornadas oferece três slots. O slot 1 usa
`user://stage_01_checkpoint.json` e reconhece o save anterior à atualização.
Os slots 2 e 3 usam `stage_01_checkpoint_slot_2.json` e
`stage_01_checkpoint_slot_3.json` no mesmo diretório. Novo Jogo grava um
ponto de retorno no início da introdução. Continuar abre o último checkpoint
do slot escolhido. Durante a partida, só esse slot recebe checkpoints. O
tempo mostrado no livro acompanha a duração gravada na jornada. O jogo grava novamente em pontos estáveis, como
a chegada à casa, o despertar, a conclusão de interações da investigação e
a resolução da fase. Retomar usa o marcador seguro do mapa, em vez da
posição exata onde a protagonista estava. O relógio visual da investigação
recomeça ao carregar. Abrir um mapa isolado por F6 não grava progresso.

Durante o combate, o checkpoint permanece no terraço, com os itens anteriores
ao encontro. Após a confirmação de A ou B, Continuar abre o epílogo. Cada trecho
confirmado do epílogo fica salvo, junto com o resultado moral já consolidado.
Após C, o ponto de retomada fica na cidade com as pistas e os itens preservados.
A fase concluída pode ser reaberta na tela de conclusão e créditos.

O save JSON contém versão, fase, mapa e marcador permitidos, inventário e
quantidades, registros de coleta, diário, mural, empatia e resultado. A gravação
usa um temporário no mesmo diretório e só substitui o checkpoint após escrever
todos os dados. As preferências de áudio e acessibilidade continuam no arquivo
de preferências. Novo Jogo pede confirmação antes de substituir um save válido,
inclusive a partir da tela de conclusão.

Validação específica por CLI:

```sh
godot --headless --path . -s addons/gut/gut_cmdln.gd -gtest=res://tests/test_stage_01_save.gd -gexit
```
