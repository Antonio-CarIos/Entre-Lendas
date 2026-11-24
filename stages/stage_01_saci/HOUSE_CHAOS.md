# Despertar na casa caótica — Task 2.12

O fluxo real agora é garrafa → conversa → redemoinho/desmaio → despertar com narração → exploração da casa → confirmação de saída para a cidade. A Task 2.13 implementará a investigação urbana. F5 começa no menu; F6 na casa continua sendo edição/teste livre, sem conceder itens ou avançar a história quando a sessão está inativa.

## Estado, interações e recompensas

`HouseInvestigation` reutiliza o catálogo Resource através de `HouseInvestigationScript.create()`. A cópia local conecta `chaos.exit` ao suplemento `core/dialogue/stage_01/house_chaos_additions.tres`; o roteiro original, suas referências ao ODT e os Resources de diário não são modificados.

A narração `chaos.arrival` começa depois de liberar o fade/sequência, com movimento bloqueado até a última confirmação. O evento `intro_house_chaos` só é registrado ao terminar; recarregar antes retoma, revisitar depois não repete. Nenhum item é concedido pelo despertar.

| Objeto / aproximação com pés | Efeito |
| --- | --- |
| Sofá: (416,416), cima | Almofada no lustre e risadinha no teto. |
| Relógio: (496,400), cima | Ponteiros errados; a variante caótica gira continuamente. |
| Leite: (192,544), esquerda | Jarra tombada e poça com três carinhas. |
| Estante: (560,394), cima | Sem a garrafa; bilhete “Obrigado pela rolha. Hihihi!”. |
| Garrafa caída: (587,417), cima | Sim/Não; Sim usa `claim_garrafa_vazia` / `Stage01State.grant_quest_item()`. |
| Grafite: (608,388), cima | Texto completo libera `clue_poder_gorro_parede`; não marca leitura do diário. |
| Laço da escada: (496,614), cima | Descreve cama desfeita, travesseiro e passagem bloqueada por crina. |
| Porta inferior: (320,624), baixo | Descrição da porta torta/vento e confirmação de saída para a cidade. |
| Porta da cozinha: (36,392), cima | Mantém confirmação E para o quintal e retorno existente. |

A garrafa usa o PNG original com brilho somente no Sprite2D do mapa, escala 0,5 e confirmação pelo sistema de diálogo. Sua área fica invisível/não detectável após a concessão. A identidade de quest impede reaparecimento ou segunda unidade mesmo depois de consumir/remover do inventário. O ícone de `ItemData` permanece limpo. Recusar/fechar o diálogo conserva a garrafa no chão.

## Montagem editável e colisões

Todos os TileMapLayers, blocos anteriores de `State_Organized`, Player, spawns e mapas de quarto/quintal/cidade foram preservados byte a byte nesta entrega. As alterações visuais ficam na variante `State_Chaotic` e em componentes novos:

- Almofada do atlas movida para um lustre composto de nós; jarra existente tombada.
- `components/props/house_chaos_details.tscn`: poça/carinhas, bilhete, grafite de gorro/redemoinho e laço de crina, construídos com Polygon2D, Line2D e a fonte pixel existente. É composição nativa editável; nenhum PNG final foi gerado ou declarado entregue.
- `CrookedExit`: moldura inclinada e linha de vento, sem bloqueio físico. Reduzir efeitos interrompe o deslocamento da linha.
- `YSortRoot/ChaoticInteractions`: apenas três novas áreas de interação, incluindo a garrafa; áreas anteriores continuam nas coordenadas manuais e trocam a entrada limpa/caótica.

Para editar a composição nativa, abra `house_chaos_details.tscn` ou habilite filhos editáveis na instância. Os desenhos dedicados de leite/crina/grafite continuam como substituições artísticas opcionais; o fluxo não depende deles. Revisão gráfica nativa e áudio final pertencem ao acabamento da Task 2.23. As gravações ainda ausentes constam em `assets/audio/README.md`.

A crina é um StaticBody2D World com retângulo de 64×10 em (496,564), antes do gatilho de subida. A área para E fica do lado acessível. A entrada `FromBedroom` em (496,608) fica abaixo da barreira; o quarto mantém sua escada de descida intacta, inclusive se o estado for reaplicado quando o Player já estiver lá. Uma tentativa de travessia programática pelo controlador da casa também apresenta a descrição em vez de subir. Não há bloqueio da descida no quarto.

`HouseLevel` conserva a troca conjunta de processo/visibilidade/física entre variantes; reset desativa também o novo laço. Rotas foram verificadas por busca em grade com o CollisionShape2D real dos pés, sem atravessar corpos invisíveis nem reduzir o Player.

## Saída e retomada

A escolha Sim revalida cena/spawn via callback transitório `leave_chaotic_house`. A última confirmação de `chaos.leave` solicita `SceneTransition.open_map()`. A primeira saída aplica `scene_7_street_hub` e `chaotic_house_exited` sob o preto; recusa, cancelamento ou destino inválido não avançam. Revisitas mantêm a fase e não repetem despertar nem recompensas. Ir ao quintal não antecipa a fase da rua.

Não há novo Autoload, sistema de inventário ou armazenamento concorrente. A persistência continua sendo a sessão de WorldState; save em disco é a Task 2.22.

## Validação

**288/288 testes**, 21 scripts, 10.856 asserts, Godot 4.7.2 / GUT 9.6.1 headless, sem erros ou warnings de execução. Os 12 testes específicos cobrem narração, recusa/coleta/consumo/revisita, brilho, pista sem leitura automática, cinco descrições, giro do relógio, crina, subida bloqueada/descida segura, caminhos físicos, confirmação/fade da cidade e ida/volta pelo quintal. Os testes da sequência anterior agora confirmam a narração do despertar antes de verificar controle livre.

```bash
godot --headless --path . -s addons/gut/gut_cmdln.gd -gtest=res://tests/test_house_chaos.gd -gexit
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

Logs desta execução: `/tmp/entre_lendas_task212/full.log` e `/tmp/entre_lendas_task212/chaos_final.log`. Os testes validam o fluxo e a geometria; não substituem revisão visual/sonora no editor.
