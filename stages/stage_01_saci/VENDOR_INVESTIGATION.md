# Quitandeira e entrega da peneira — Task 2.18

**Implementação funcional concluída em 23/11/2026.** A próxima tarefa pendente é 2.19, ladeira/terraço e acesso ao clímax. Nenhum asset adicional foi necessário para a quitandeira.

## Conversa e acesso

A NPC existente em `YSortRoot/SharedProps/Quitanda/Quitandeira` permanece atrás do balcão, parada em `idle_down`. Aproxime o Player de (144,560), olhe para cima e pressione E. A breve observação do POI continua registrando `hub_observed_vendor` após confirmação; em seguida a quitandeira pergunta “Psiu! Ele foi embora?”. Direcionais e E/Enter escolhem “Como faço para pará-lo?” ou “Você viu o Saci?”. Esc cancela e restaura movimento.

A história do fubá/pegada no pão e a receita da avó usam integralmente os textos revisados do roteiro-fonte, com proveniência dos parágrafos 283/287/290/291 do ODT. A repetição editorial do parágrafo 294 não é outra entrada ou uma resposta duplicada. O ramo sobre ter visto o Saci retorna ao menu de perguntas somente após terminar a fala; não há repetição automática da história.

Antes de concluir o conteúdo de um quadro do mural ou dos jornais do bonde, a receita oferece investigar mais ou voltar; a resposta de desconfiança indica muro/bonde. A observação genérica do POI e a inspeção do gomo de bambu não liberam a entrega. Um único quadro é suficiente para confiança; não é obrigatório completar cinco quadros ou ler a página de 1917.

## Entrega e identidade

`VendorInvestigationScript.create()` compõe uma cópia do roteiro e da observação. `SantaTeresaMap` registra `vendor.can_take_sieve` e `vendor.give_sieve` no DialogueContext já existente. O catálogo original continua intacto, inclusive para os testes da API genérica.

Na cena de produção, escolher Pedir a peneira abre a fala de entrega; o efeito só ocorre ao confirmar sua última página. Cancelar antes disso não concede nem registra a peneira. A confirmação revalida NPC presente, fase, confiança, inventário e identidade antes de chamar `Stage01State.grant_quest_item`. A identidade é registrada antes do sinal de inventário, impedindo entrega duplicada por reentrada.

Depois de receber, a pergunta Como faço para pará-lo? leva ao lembrete, preservando o outro ramo. O texto distingue peneira guardada, já combinada com fita e já consumida. `inventory_changed` atualiza o catálogo sem exigir uma mudança de fase. Mesmo após combinar/usar o resultado, não há outra peneira; um resultado de combinação já presente também não dá direito a outra entrega.

A combinação usa a receita existente: Tab, selecionar peneira/fita, E e opção Combinar. Com apenas um ingrediente, a opção fica cinza; com ambos, exige confirmação (Não inicial). Confirmar remove uma unidade de cada e produz uma peneira com cruz, com aviso central e ícone original sem shader. Nenhum item de teste foi colocado na casa/quintal/cidade.

## Estado e cancelamento

Na chegada inicial à cidade, a NPC conserva a orientação para a casa, sem entregar peneira. F6 sem sessão narrativa mantém o aviso simples; para a conversa investigativa, avance pela história até a Cena 7. A recuperação incompleta permite obter a peneira pendente. Viagem cidade/casa/cidade preserva inventário e identidade, sem reiniciar a história.

Novo Jogo ou saída da investigação encerra o modal antes de qualquer recompensa pendente e libera controles. Remover a área da NPC durante a fala também impede a entrega. Nenhum Autoload, flag de identidade concorrente, inventário ou sistema de save foi criado. Save em disco segue em 2.22; revisão gráfica/sonora final em 2.23.

## Validação e preservação

**393/393 testes**, 27 scripts e 12.663 asserts, sem erros ou warnings de execução; **18/18 novos e 88/88 direcionados**.

A nova suíte cobre os dois ramos, textos/proveniência, confiança por POIs reais nas duas rotas, NPC primeiro, recusa/cancelamento/revisitas, entrega após última confirmação, combinação real por teclado, consumo, reentrada, remoção da NPC, viagem real, recuperação, reset e fases iniciais. Sintaxe da fábrica pura também verificada com --headless --check-only.

Todas as cenas do snapshot, incluindo NPC, cidade, térreo, quarto e quintal, permanecem byte a byte iguais. project.godot, roteiro-fonte e onze PNGs do mural também foram preservados. A integração altera apenas o controlador da cidade e adiciona a fábrica de narrativa/testes, sem mover tiles, colisões, props, Player, câmera ou spawns.

```bash
godot --headless --path . -s addons/gut/gut_cmdln.gd -gtest=res://tests/test_vendor_investigation.gd,res://tests/test_street_hub.gd,res://tests/test_dialogue_system.gd,res://tests/test_inventory_system.gd -gexit
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

Logs/snapshot: `/tmp/entre_lendas_task218/`. A importação registra os UIDs sem erro de parser; o socket TCP do editor é bloqueado pelo ambiente, sem afetar os testes de execução.
