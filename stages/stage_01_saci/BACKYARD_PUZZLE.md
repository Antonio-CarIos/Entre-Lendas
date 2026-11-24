# Quintal: sete gorros, crina e fita — Task 2.14

O varal e o cavalo agora executam o roteiro completo destes pontos, com coleta e diário no estado de investigação (`scene_7_street_hub` / `incomplete_recovery`). A montagem manual, os TileMapLayers, seus sub-recursos/colisões, telhado/sombra, cercas, porteira, animais, porta e spawns foram preservados. Não foi criada saída através da porteira.

## Interação por teclado

| Local | Aproximação atual com os pés | Direção / ação |
| --- | --- | --- |
| Poste esquerdo do varal | (84,578) | Cima + E; primeira narração, depois menu. |
| Gorros 1–7, da esquerda para a direita | x = 104,136,168,200,232,264,296; y = 566 | Cima + E. |
| Cavalo | (688,600) | Direita + E. |
| Fita na porteira | (416,608) | Baixo + E; Sim/Não. |
| Porta para a cozinha | (140,320) | Cima + E; confirmação existente. |

O menu do varal oferece meias desencontradas, camisa invertida, vestido/bilhete, escrita no poste e conjunto dos gorros. As descrições são as do roteiro. O grupo dos gorros abre uma lista numerada por posição, com setas e E/Enter; também é possível examiná-los diretamente no mapa. O ScrollContainer existente acompanha o foco de teclado. Não há clique, salto, arrastar sprite nem exigência de acertar um pixel.

A primeira narração registra `intro_clothesline` somente ao terminar; revisitas abrem o menu. A observação do varal continua registrando `hub_observed_clothesline`, preservando a continuidade da Task 2.13. Esc permite encerrar a investigação sem conceder recompensas.

## Seis falsos e um verdadeiro

O mesmo PNG original `gorro_saci.png` é usado nos sete sprites, com escala 0,5 e pregador composto por nó. Os falsos balançam com fases diferentes; a área de interação fica parada. O quarto gorro permanece imóvel e apresenta calor/cheiro de fumo. E retorna o texto Frio/Mole/Hihihi nos seis falsos. Reduzir efeitos interrompe o balanço; as pistas textuais continuam distinguindo o verdadeiro.

Pegar/Deixar usa o catálogo de diálogo e a concessão única de Stage01State:

- Deixar/cancelar conserva o verdadeiro no varal e permite voltar.
- Pegar concede `gorro_saci` uma vez e desbloqueia `clue_gorro_vermelho` na mesma resposta, antes de seguir para o aviso e a página `journal.cap`.
- O verdadeiro desaparece e sai da lista de opções após a concessão. Os seis falsos permanecem. Consumir/devolver/remover o gorro do inventário não o recoloca no varal.
- A página é apresentada depois da coleta. Somente confirmar seu último trecho marca leitura. Esc, viagem ou recarga antes disso conservam a página NOVA no diário, sem desfazer a coleta. Tab → diário permite ler depois. Reler não aumenta a contagem.

`HatMicroWhirlwind` faz um pequeno redemoinho local por geometria nativa, durante um segundo, sem colisão ou bloqueio próprio. `hat_micro_whirlwind_started` impede repetição em sinais reentrantes/revisitas. A posição vem de `Clothesline/HatWhirlwindPoint`. O efeito respeita a redução de movimento e é limpo no reset/saída da cena.

O AudioManager existente observa a concessão e reserva `hat_audio_started`: três segundos de silêncio por relógio monotônico, seguidos de retorno com pitch 0,85. Não foi criado outro timer de áudio, player de BGM ou trava de movimento. O inventário e as viagens continuam funcionando durante esse efeito. Revisitar não reinicia nem estende o silêncio. Os arquivos sonoros continuam pendentes no catálogo; o controle foi validado, sem declarar mistura sonora final aprovada.

## Cavalo e fita

E no cavalo descreve crina trançada/cansaço e desbloqueia `clue_crina_cavalo` ao terminar a observação. Em seguida, Ler/Depois oferece a página sobre travessuras com animais. Depois/Esc não conta leitura; Ler e confirmar até o final registra uma única pista lida. `hub_observed_horse` continua no mesmo Stage01State. Cavalo comendo e as duas galinhas andando/comendo mantêm cenas, posições e animações anteriores. A crina adicional é um Line2D; seus vértices foram alinhados a pixels opacos dos cinco frames originais.

A fita usa o PNG limpo de ItemData, brilho somente no sprite do mapa e confirmação Sim/Não. `claim_fita_vermelha` passa por Stage01State.grant_quest_item. Recusar conserva a fita. Coletar esconde sua área; combinar com a peneira, consumir ou revisitar não a faz reaparecer. O resultado continua sendo o `peneira_cruz` da receita já implementada; não se alterou inventário/combinação nem se colocou outra peneira na história. O térreo permanece sem pickups de fita de teste.

## Estrutura e edição

`BackyardPuzzleScript.create()` duplica o catálogo-fonte e incorpora `backyard_puzzle_menus.tres`. Conecta descrições/menus/páginas e efeitos de desbloqueio sem modificar o Resource-fonte compartilhado. `BackyardPuzzlePoint` segue marcadores/offsets, faz o balanço somente em Art e valida visibilidade/interação pela fase e identidade do item. `BackyardInvestigation` coordena esses componentes e a apresentação do micro-redemoinho, preservando HouseLevel/SceneTransition/WorldState como os serviços existentes.

- `YSortRoot/BackyardPuzzle`: sete áreas de gorros e a fita, nenhuma com corpo World.
- `State_Organized/Clothesline/Cap01Point`…`Cap07Point`: posições editáveis de referência dos gorros.
- `State_Organized/Gate/RibbonPoint`: referência da fita; a porteira continua sólida.
- `BackyardPuzzleDetails`: meias, vestido/bilhete, número invertido, escrita no poste e crina em nós editáveis.
- A camisa nativa da Task 2.13 foi reduzida/reposicionada entre os gorros e invertida; a área anterior do varal passou ao poste esquerdo para não competir com os gorros.

Nenhum PNG foi gerado/alterado. Ícones originais de gorro/fita ficam puros na UI. Roupa, bilhete, crina e micro-redemoinho são composição nativa editável; os sheets dedicados do catálogo são substituições artísticas opcionais. O lençol é decorativo opcional, não um sexto requisito de exploração. Acabamento visual/sonoro nativo continua em 2.23; save em disco, em 2.22.

Antes do hub, as observações simples continuam disponíveis conforme a fase, mas os pontos de quest não concedem gorro/fita. F6 inativo não inicia a história nem oferece recompensas. Reset remove efeito, itens/pistas e apresentação de quest. Recarga/circuito quintal → cozinha → quintal preserva fase, spawn, coleta e leitura na sessão.

## Verificação

**319/319 testes**, 23 scripts, 11.512 asserts, Godot 4.7.2 / GUT 9.6.1 headless, sem erros ou warnings de execução. **16 testes novos** cobrem todos os falsos, verdadeiro parado, recusa, coleta/página, leitura interrompida/repetida, navegação de menus pelo teclado, cavalo, fita/combinação, consumo/revisita, micro-redemoinho, silêncio real de três segundos, efeitos reduzidos, fase/F6/reset, viagens e caminhos com os pés reais. Os 15 testes do hub continuam aprovados, com as expectativas atualizadas para os diálogos de investigação completos.

O catálogo local passou também em `--headless --check-only`. A comparação dos blocos das cenas confirmou que os únicos blocos anteriores ajustados no quintal foram a área do varal e os dois nós da camisa criada em 2.13. Todos os blocos de tiles/sub-recursos, móveis físicos, animais e spawns anteriores permaneceram iguais; Player, outros mapas e project.godot também.

Os metadados de leitura/tutorial/rastreabilidade ausentes novamente no início desta execução foram restaurados a partir das condições de pistas e da tabela de core/dialogue/stage_01/README.md. Não foram alteradas falas, escolhas ou UIDs; o teste de gravação/recarga do catálogo permanece exigindo esses campos. Não se atribuiu causa à perda sem evidência.

```bash
godot --headless --path . -s addons/gut/gut_cmdln.gd -gtest=res://tests/test_backyard_puzzle.gd -gexit
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

Logs desta execução: `/tmp/entre_lendas_task214/full.log` e `/tmp/entre_lendas_task214/puzzle_final.log`. Headless valida fluxo/geometria; não substitui revisão gráfica/auditiva no editor. Próxima: Task 2.15, cachimbo alternativo da praça.
