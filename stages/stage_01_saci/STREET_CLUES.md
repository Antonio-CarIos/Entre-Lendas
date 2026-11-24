# Jornais de 1917 e bambu rachado — Task 2.17

O bonde e o bambuzal agora oferecem duas pistas independentes durante `scene_7_street_hub` e `incomplete_recovery`. A Task 2.17 depende de 2.5/2.9/2.13, já implementadas; foi executada antes da entrega da arte do mural. A integração dos PNGs recebidos foi concluída depois, na Task 2.16; ver [MURAL_INVESTIGATION.md](MURAL_INVESTIGATION.md).

## Controles e narrativa

| Ponto | Aproximação por E, olhando para cima | Conteúdo |
| --- | --- | --- |
| Bonde | (176,336) | Observação da rua → jornais amarelados de 1917 → Ler/Depois → página do inquérito. |
| Bambuzal | (880,552) | Observação das folhas → gomo rachado e marca de mãozinha, vento/risadinha → Ler/Depois → página do nascimento no bambu. |

As áreas existentes foram especializadas por `StreetClueObservation`; seus marcadores, offsets, tamanhos e camadas permanecem. A observação inicial ainda registra `hub_observed_tram/bamboo`, mas **não** libera a pista ou confiança. Cancelar nesse ponto ou no meio da descrição devolve o movimento sem registrar conteúdo não terminado.

`StreetCluesScript` compõe uma cópia do catálogo-fonte com `street_clue_menus.tres`. Mantém os textos completos revisados do ODT: parágrafos 273–275 e 296–298. Ao terminar a descrição dos jornais, registra `tram_inquiry_seen`, libera `clue_inquerito_1917` e `viu_muro_ou_bonde`. A página explica o inquérito enviado por Monteiro Lobato em 1917 e os relatos recebidos. Não exige ler o mural, coletar um objeto ou terminar a página para ganhar confiança.

Terminar a descrição do gomo libera somente `clue_bambu_rachado`, sem dar confiança à quitandeira. A página descreve o nascimento no bambu/sete anos. As duas pistas podem ser obtidas/lidas em qualquer ordem. A entrega efetiva da peneira e o diálogo completo da quitandeira continuam na Task 2.18; esta entrega só habilita a condição do estado.

## Diário e revisitas

Desbloquear uma página não a marca como lida. Ler exige escolher Ler e confirmar o último trecho na HUD; Esc interrompe sem contar. Depois fecha a conversa e deixa a página NOVA para consultar posteriormente por Tab/J ou pela mesma interação no mapa. A descrição de revisita distingue página ainda por ler e história já registrada; após leitura a escolha passa a Reler.

As páginas já existentes em `core/journal/pages/stage_01/` são as mesmas da UI. Cada uma conta uma pista-base única; repetir leitura ou trocar de mapa não aumenta a contagem e não concede itens no inventário. Não há páginas/contador/inventário paralelos. `DialogueContext` acrescenta o efeito idempotente `mark_tram_seen`; `Stage01State.mark_tram_seen()` também aceita recuperação incompleta.

Viagem real cidade → casa → cidade mantém páginas, leituras, confiança e fase. Novo Jogo/reset durante uma conversa encerra o modal, restaura o movimento e limpa as páginas/efeitos visuais. F6 inativo preserva a prévia sem disponibilizar recompensas. Antes da investigação, o bonde conserva o texto inicial do banco quente; jornais/gomo novos ficam ocultos. Save em disco continua na Task 2.22.

## Objetos e direção visual

Foram inspecionados os PNGs reais de bonde/bambuzal e o template `Environment/Props/Props_Forest.png`. Os objetos novos são composição nativa editável, sem geração/edição de PNGs ou recortes de concepts:

- `YSortRoot/SharedProps/Tram/Newspapers`: duas folhas amareladas com borda, dobra e linhas de impressão em Polygon2D/Line2D, sobre os vidros do bonde. Segue `PointsOfInterest/Tram` + (0,-39), centro atual (176,265). Não contém texto minúsculo obrigatório; o conteúdo integral está na HUD.
- `YSortRoot/CrackedBamboo`: duas metades verdes e miolo claro, fratura e marca de mãozinha escura, em polígonos/linhas alinhados a pixels. O corpo mede 32×12 px; é detalhe de chão, sem corpo World. Segue `SharedProps/BambooGrove/CrackedBambooSpawn` + (24,4), posição atual (872,548). O offset tira o detalhe de cima da base da moita sem mover o marcador original. A abertura (880,528–552) continua livre com os pés reais do Player.
- O gomo usa a mesma consulta `Stage01State.get_bamboo_resonance()` e a mesma tonalidade do quadro 2, a partir do relógio persistente da sessão. Não reinicia ao trocar de mapa. O teste de sincronismo agora usa a textura real do quadro 2 recebida/integrada na Task 2.16.
- E no bambuzal apresenta um sopro curto em Line2D, sem travar movimento adicional ou criar colisões. A risadinha usa `AudioManager.play_positional()` no canal existente. A gravação continua ausente no catálogo de áudio; descrição e movimento transmitem a informação. Efeitos reduzidos removem sopro/pulsação, preservando os textos e escolhas.

`tram_newspapers.tscn` e `cracked_bamboo.tscn` são reutilizáveis. `StreetClueVisual` segue os marcadores e aplica visibilidade, sopro e tonalidade compartilhada. O pai conecta sinais de interação e chama a apresentação; filhos não chamam métodos do pai. Uma futura arte dedicada pode substituir os polígonos, mantendo os mesmos pontos/contratos. Isso é acabamento opcional, não um PNG novo declarado entregue.

## Preservação e validação

Snapshot desta execução: **450 blocos anteriores da cidade preservados integralmente**. Só os dois scripts das áreas de bonde/bambuzal foram especializados, com `at_bamboo` na segunda; propriedades de posição/forma/camadas/offsets permanecem. Duas instâncias visuais e três referências externas foram acrescentadas. Nenhum tile, TileSet, corpo físico, moita, trilho, construção, prop anterior, câmera, Player, porta ou spawn foi movido/alterado. Demais cenas, `project.godot` e roteiro-fonte continuam byte a byte idênticos ao snapshot.

`tests/test_street_clues.gd` cobre os textos/rotas e imutabilidade do catálogo, conteúdo por E, confirmação separada, recusa/cancelamento de página, ambas as ordens de investigação, pista única em revisitas, confiança exclusiva do bonde, recuperação, ida/volta real, marcadores editados, apresentação sem corpo, passagem com os pés reais, pulso compartilhado com quadro 2, efeitos reduzidos, chegada inicial/F6 e Novo Jogo durante a leitura. A suíte anterior de hub para na descrição opcional, mantendo sua cobertura de observações sem pistas automáticas; a suíte nova verifica a continuação completa.

```bash
godot --headless --path . -s addons/gut/gut_cmdln.gd -gtest=res://tests/test_street_clues.gd,res://tests/test_street_hub.gd -gexit
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

Validação direcionada: **31/31 testes**, incluindo **16/16 novos**, 571 asserts, sem erros ou warnings de execução. Logs e relatório de preservação: `/tmp/entre_lendas_task217/`. Headless valida fluxo/física/estado; a revisão gráfica e sonora nativa permanece na Task 2.23.

**Suíte completa de 20/11/2026:** **368/368 testes**, 26 scripts e 12.223 asserts, Godot 4.7.2 / GUT 9.6.1, sem erros ou warnings de execução. StreetCluesScript e Stage01State passaram também em `--headless --check-only`; scripts de cena/efeitos foram compilados e exercitados por GUT. A importação registrou as classes/UIDs sem erros de parser; o socket TCP do editor foi bloqueado pelo ambiente (`ERR_CANT_CREATE`), sem afetar runtime/testes. Logs finais: `full.log`, `targeted.log`, `check_script.log`, `check_state.log`; comparação em `preservation.json`.
