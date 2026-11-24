# Cena 5 — saída do Saci e desmaio

A despedida da Cena 4 inicia automaticamente `SaciDeparture`, sem liberar um frame de movimento entre os donos da HUD. O controlador usa o redemoinho oficial e seus PNGs reais. O giro alterna as quatro poses idle; a saída usa walk e marcadores, com o corpo não sólido. Não foram criados aliases de animação nem PNGs de perna única.

## Encenação

O Saci gira, ganha trilhas de vento e passa por `SaciDepartureTurn` (400,480), `FromCity` (320,624) e `SaciDepartureExit` (320,704). A porta frontal e sua barreira física original permanecem; o ator de cutscene atravessa o limite ao sair. A câmera permanece limitada ao cômodo. Tremor usa deslocamentos inteiros de até dois pixels; o offset original é restaurado. A opção de efeitos reduzidos omite tremor e partículas, preservando fade e progresso.

`WhirlwindPresentation` desenha vento/fragmentos em posições inteiras e aplica uma vinheta temporária por shader. O efeito não reamostra a textura do Saci, não altera os sprites da protagonista e não contém colisão ofensiva. A ambiência `bamboo_wind` cresce com ganho próprio, separado das preferências de volume/mudo. BGM e pedidos de SFX usam AudioManager. As gravações ausentes continuam em `assets/audio/README.md`; esta entrega implementa a coordenação, sem afirmar revisão sonora final.

`CutsceneCoordinator` executa giro → movimento → fade para preto → troca de estado → espera física obrigatória → checkpoint → fade de retorno. Pular omite apenas durações visuais; os efeitos lógicos e a espera para remover colisões inativas são preservados.

## Troca sob preto e despertar

A troca só ocorre com a cortina de SceneTransition em alpha 1. A fase passa uma vez para `scene_6_house_chaos`; a garrafa permanece irreversivelmente aberta. A protagonista é reposicionada em `PlayerWakeUpSpawn`, corrigido de (320,384), dentro de parede, para **(320,440)**. Piso e a forma real dos pés são verificados antes de iniciar e novamente após a física aplicar a variante caótica. Um obstáculo novo nessa variante aciona busca de uma posição livre próxima ainda sob preto.

A fundação editável de `State_Chaotic` reaproveita os props existentes, com cadeiras deslocadas, almofada suspensa, relógio desordenado e estante sem garrafa. Os blocos de pintura, colisões e props organizados originais foram preservados. A ativação troca visibilidade e processamento juntos. Props que conservavam corpos ativos ao desativar recebem temporariamente DISABLE_MODE_REMOVE; a política original é restaurada quando a variante volta a ficar ativa.

A luz caótica `#9eaab8`, a câmera restaurada, a posição segura e a variante ativa são aplicadas antes de revelar a cena. O evento `whirlwind_departed` e `checkpoint_committed` ocorrem uma vez sob preto após a espera física. Depois do fade, o Saci está oculto, a cortina/vinheta foram removidas e a exploração volta ao estado anterior de controle. Um bloqueio prévio de movimento continua bloqueado.

## Interrupção e retomada

Cancelamento antes da troca conserva a Cena 5 para retomar ao recarregar, sem refazer conversa ou abrir outra garrafa. Cancelamento após a troca conserva o checkpoint da Cena 6. Reset, saída da cena ou remoção de dependências limpam movimento cosmético, câmera, ambiência, vozes temporárias, callbacks e overlay. A nova notificação `CutsceneCoordinator.finishing` permite estabilizar o checkpoint antes de o serviço retirar a tela preta.

Carregar a casa na Cena 5 retoma uma única saída. Carregar/revisitar na Cena 6 aplica imediatamente a variante caótica e não mostra o Saci nem a montagem organizada por um frame. O futuro sistema de save da Task 2.22 deve serializar o checkpoint lógico estável após a sequência, nunca Tweens, Nodes ou progresso intermediário de animação. Nenhum sistema de save paralelo foi criado.

## Limite da Task 2.11

A protagonista já pode se mover na fundação caótica. **A Task 2.12 ainda implementará a narração e as interações do despertar, garrafa vazia, grafite/pista, barreira de crina, bilhete e a progressão da saída para a investigação.** O quarto, quintal e cidade não foram redesenhados. O catálogo de arte/áudio e a revisão gráfica final continuam nas tasks respectivas.

## Verificação

A suíte completa passou: **276/276 testes**, 20 scripts e 10.700 asserts, sem erros, warnings ou Nodes órfãos. `tests/test_saci_departure.gd` cobre giro/saída normal, skip, efeitos reduzidos, commit sob preto, cancelamento antes/depois da troca, reset, dependências removidas, recarga, posição alternativa, controle prévio e rotas até as chegadas ativas. `tests/test_saci_house_sequence.gd` percorre também garrafa → conversa → saída → despertar jogável. A inspeção headless não substitui a revisão visual/sonora final.

Verificação específica final: **14/14 testes**, 202 asserts. `.agents` está protegida para gravação neste ambiente; a atualização da sprint/contexto está em `/tmp/concluir_task_2_11.patch`, validado com `git apply --check`.

**Integração posterior (Task 2.12):** depois de a saída liberar o fade e seus bloqueios, HouseInvestigation apresenta chaos.arrival. O movimento permanece bloqueado pela HUD somente até a confirmação da narração, que registra intro_house_chaos uma vez. A variante caótica agora tem recompensas e pistas; ver [HOUSE_CHAOS.md](HOUSE_CHAOS.md).
