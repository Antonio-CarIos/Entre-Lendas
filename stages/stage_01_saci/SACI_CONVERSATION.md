# Cena 4 — libertação e conversa com o Saci

A forma oficial aprovada pelo usuário é o **Saci com redemoinho** em `assets/art/characters/folklore/saci/`. Uma versão de perna única deixou de ser dependência. Os 24 PNGs originais, recortes, escala e pivôs foram preservados. Não foram gerados PNGs nem criados aliases de animações inexistentes.

## Fluxo integrado

Na casa organizada, aproxime-se da garrafa na estante e pressione **E**. Deixar preserva a interação anterior. Abrir derrete a cera, solta a rolha com Pop e produz fumaça pixelada nativa. A confirmação final do texto do Pop avança uma única vez para a Cena 4. Tanto a escolha quanto essa confirmação validam a arte e o marcador; falhas mantêm a garrafa fechada e permitem tentar novamente.

`Saci` é uma única instância editável sob `YSortRoot`. Aparece em `SpawnPoints/SaciBottleSpawn`, agora **(496,416)**, com base livre de colisões e piso válido. O marcador antigo (480,336) estava dentro de uma parede. Os spawns da protagonista, os tiles, os colisores e os móveis anteriores permanecem intactos. Só a garrafa/cera/fumaça são ocultadas; a estante continua visível.

`BottleReleaseEffect` faz cera, rolha e fumaça com Polygon2D/Tween. `SaciConversation` usa `CutsceneCoordinator`, a pose real `idle_down` do redemoinho e uma transição de visibilidade na aparição. A fala continua em idle porque o pacote fornecido contém idle/walk. A opção de redução de efeitos dispensa fumaça e transição cosmética. Os pedidos sonoros usam AudioManager; os arquivos sonoros ausentes continuam no catálogo de áudio.

`SaciConversationScript` copia o roteiro, adapta a aparição à forma aprovada e remove a rubrica `(risonho)` do texto visível. Preserva os três ramos iniciais (curioso/identidade/tempo preso), a parte comum, as duas respostas seguintes (história/planos) e a despedida. Somente a pergunta sobre o tempo preso registra empatia. A cópia termina antes de `whirlwind.departure`; o roteiro original permanece disponível para rastreabilidade.

Movimentação e inventário permanecem bloqueados durante leitura/decisões. Esc não pula escolhas obrigatórias. Recarregar a casa na Cena 4 retoma a conversa com um único ator, sem repetir Pop ou entregar garrafa vazia, e preserva a empatia. Reset e remoção de dependências limpam modais, fumaça, cera, apresentação e controles.

## Entrega à próxima task

A última confirmação da despedida avança uma vez para `scene_5_whirlwind`, registra `saci_conversation_completed` e emite `whirlwind_requested(actor)`. A HUD mantém o bloqueio entre as sequências. O controlador da Task 2.11 deve chamar `release_to_whirlwind()` e adquirir o próprio bloqueio na mesma chamada, sem aguardar um frame.

**A Task 2.11 agora recebe essa entrega e executa a saída/desmaio até devolver a exploração na Cena 6.** O bloqueio não fica pendente depois da despedida. Contrato: [SACI_DEPARTURE.md](SACI_DEPARTURE.md). Os itens do despertar continuam reservados à Task 2.12.

## Testes

`tests/test_saci_house_sequence.gd` usa o mapa e os PNGs reais: cobre os seis caminhos, redução de efeitos, arte/marker inválidos, revalidação ao concluir Pop, tentativa posterior, retomada, empatia persistente e limpeza após reset. `tests/test_saci_conversation.gd` conserva os testes do controlador, incluindo sua variante humana opcional com texturas sintéticas somente em memória. A entrega oficial usa os PNGs de redemoinho.

Os metadados de leitura/tutorial/rastreabilidade estavam novamente ausentes no roteiro já versionado; foram restaurados sem alterar falas, escolhas e UIDs. A suíte mantém a cobertura dessa regressão. A inspeção headless não substitui a revisão gráfica e sonora final no editor.

Validação atual: **261/261 testes**, 19 scripts e 10.450 asserts, sem erros ou warnings. Os 11 testes reais da sequência passaram. O patch de atualização da sprint está em `/tmp/concluir_tasks_2_9_2_10.patch`, pois `.agents` permanece protegida para gravação neste ambiente.
