# Desfechos do Saci — Task 2.21

`Stage01EndingScript` seleciona textos do roteiro por resultado, ofertas reais, pistas lidas, empatia e símbolo pintado. O catálogo é uma cópia local; falas, rubricas e índices de origem são preservados. A leitura é obrigatória, por páginas, com recibo `ending_read:<id>` somente ao confirmar o último trecho. Recarregar o epílogo pula entradas já concluídas e conserva a última entrada incompleta.

`complete(state)` só avança de epílogo para `completed` quando todos os textos selecionados foram confirmados. Não chama `resolve_ending`, concede itens ou registra moral novamente. A resolução da batalha continua sendo o único ponto de consumo/resultado; `Stage01State` guarda `ending_pipe_offered` e `ending_hat_returned` junto dessa confirmação para não deduzir ofertas a partir de itens já consumidos.

## Apresentação

`saci_epilogue.tscn` herda a praça de `saci_climax.tscn`, conservando mapas/limites/física. `SaciEpilogue` mantém a protagonista parada, apresenta o diálogo inferior e abre conclusão/créditos. `EndingTableau` reutiliza a pose original do Saci e os ícones limpos de peneira/garrafa; rolha, fumaça e pétalas são nós nativos. As chamadas de Pop e risada/pétalas são registradas antes da reprodução, sem repetir ao recarregar a conclusão. Efeitos reduzidos mantêm as pétalas estáticas.

Todos os mapas `HouseLevel` recebem `StageEndingVisual`, apenas em runtime e sem proprietário serializado: CanvasLayer abaixo da HUD com saturação controlada no A e luz quente no B. A montagem organizada e suas colisões são reutilizadas. Cidade limpa roupas caóticas/pegadas; mural usa material desbotado no A. No B, flores nas bordas preservam a pintura escolhida; se o sexto quadro ficou em branco, recebe o PNG de flores fornecido pelo usuário, sem alterar a imagem original.

`AudioManager` silencia BGM/ambiente e recusa risada no A; no B usa contexto do epílogo e chamadas de pétalas/risada. **Os arquivos sonoros ainda ausentes no catálogo da Task 2.6 não são entregues por esta implementação.** Reprodução final, mixagem e revisão gráfica nativa continuam em 2.23.

## Recuperação C

C conserva inventário, pistas, pintura, identidades e moral indefinida. O contador da batalha registra a tentativa incompleta; a chegada à cidade apresenta `incomplete.clock` uma vez por tentativa. Apenas voltar voluntariamente da ladeira não dispara essa fala de final de batalha.

A casa usa a montagem organizada com relógio invertido e descrições próprias. A garrafa ainda não coletada e a pista da parede continuam disponíveis; a escada do quarto funciona sem a barreira caótica. O relógio da abertura também continua invertido, como diz o roteiro; A/B restauram seu sentido. Nenhum crédito/conclusão é apresentado no C. Os POIs da investigação permanecem acessíveis e permitem uma nova tentativa A ou B.

## Validação

`tests/test_stage_01_epilogues.gd` tem 24 casos: condições dos textos, recibos, leitura completa, reentrada, resultado/consumo únicos, créditos/menu/Novo Jogo por input real, mapas organizados, mural/flores/símbolos, efeitos reduzidos, geometria da conclusão, recuperação com garrafa/escada e C seguido por ambas as resoluções. A suíte anterior continua obrigatória.

Nesta entrega foram restaurados campos que já faltavam no roteiro antes das alterações: efeitos de leitura, tutorial de chegada e `source_paragraphs`. A tabela em `core/dialogue/stage_01/README.md` e as páginas do diário foram usadas como referência. A comparação confirmou os textos, escolhas e demais campos existentes intactos; não se atribuiu uma causa à perda sem evidência.

Controles e continuidade: [SACI_ENDINGS.md](../../stages/stage_01_saci/SACI_ENDINGS.md). Save em disco e pausa são a próxima Task 2.22.

**Validação completa da Task 2.21:** **477/477 testes**, 30 scripts e 17.743 asserts, sem erros ou warnings de execução. Godot 4.7.2 / GUT 9.6.1 headless.
