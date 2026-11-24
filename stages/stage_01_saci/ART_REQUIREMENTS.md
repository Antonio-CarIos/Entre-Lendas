# Arte da Fase 1 — auditoria da Task 2.9

**Diretriz atual do usuário:** o Saci com redemoinho desta pasta é a forma oficial. A perna única deixou de ser requisito. A entidade e a conversa estão integradas usando os PNGs fornecidos, idle real e encenação nativa de aparição/fumaça. As propostas anteriores de perna única abaixo são opcionais e não bloqueiam a progressão. A revisão de 24/11/2026 integra os sprites frontais idle/attack/hurt e o GIF fornecido. Os nove frames recebidos em battle/laughing estão ligados ao clipe laugh nas reações amigáveis; o quadrado só aparece se não houver arte válida. As pendências históricas abaixo devem ser interpretadas segundo essa atualização.

## O que foi encontrado

| Recurso | Evidência / uso |
| --- | --- |
| Saci de exploração com redemoinho | 24 PNGs em `assets/art/characters/folklore/saci/`: quatro poses idle e cinco frames walk por direção. Todos mostram vento no lugar das pernas. |
| Tamanhos nativos | Idle 80×80; walk_down 64×80; walk_up/left/right 96×96. O desenho visível chega a 41 px de largura e 69 px de altura; forçar recorte 32×64 apagaria pixels. |
| Saci com uma perna | Variante opcional, não solicitada na diretriz atual. O Saci oficial tem redemoinho substituindo as pernas. |
| Base humana obrigatória | Não existe no caminho do projeto `assets/art/_templates/character_base/body/`. Foi localizado o pacote original em Downloads, `Assets/World Build - Character Pack - 0.2/Character/Body_A/`, com Head/Chest/Legs/Arm_L/Arm_R e Idle/Walk/Run. Não foi copiado para produção; antes de gerar, inspecionar seu grid real (pranchas Idle Down de Head/Legs medem 384×128) e seus termos. |
| Templates de cenário | Presentes em `_templates/tileset_base/`; atlas Light_Woody/Props inspecionado. Escala 32×32, madeira quente, laranja, contorno escuro e sombras simples. |
| Inventário | Oito ícones limpos 32×32 já existem em `assets/art/items/stage_01/`. Gorro e páginas são candidatos relacionados a props estáticos; não precisam de nova geração só para aparecer na UI. Não aplicar brilho de mapa às texturas da UI. |
| Objetos e espaços existentes | Sofá/almofada/leite e móveis no atlas da casa; relógio nativo e fio de crina da Task 2.8; pegadas em `tilesets/stage_01/forest/saci_footprints.png`; banco/bonde/quitanda/cavalo/galinhas/bambuzal já disponíveis. Preservar todos. |
| Mural | Seis Marker2D `Panel01…Panel06`, com reserva individual de **40×48**, separados por 56 px. Muro vazio, seis desenhos e três pinturas foram recebidos/integrados em 2.16 por regiões de textura; flores disponíveis para 2.21. |
| PixelLab conectado | A listagem completa também localizou `6a3eca75-75a1-4254-929c-ba2b30a2462b`, chamado “dark-skinned boy wearing a red”, com quatro direções e redemoinho, correspondente aos PNGs locais. A busca apenas por “Saci” omitia esse personagem. O Saci de batalha 96×96 com duas direções (`43129601-5ea4-4163-bc44-c7aab7ab4179`) também tem vento. As imagens antigas inspecionadas na galeria igualmente mostram redemoinho. Nenhum foi usado como substituto da perna única ou do quadrado vermelho de combate. |

Nenhum PNG foi gerado, redesenhado, reamostrado ou sobrescrito nesta Task. O catálogo de origem/licença dos PNGs do Saci recebidos ainda precisa de confirmação do autor; não atribuir esses arquivos automaticamente a uma geração efetuada nesta sessão. O pacote de cenário tem os termos de Anokolisa já guardados em `_templates/tileset_base/_source/world_build/Terms.txt`.

## Entidade e alinhamento

`entities/folklore/saci/saci.tscn` tem `CharacterBody2D` em FLOATING, Nearest, Y-Sort, AnimatedSprite2D e colisor 20×12 nos pés. Começa oculta e sem colisão; o controlador narrativo deve validar a disponibilidade antes de mostrá-la. `SaciVisuals` guarda separadamente `one_leg` (ausente) e `whirlwind` (disponível). `SaciActor.show_form()` e `play_action()` retornam bool; uma solicitação sem arte oculta o ator e emite `visual_unavailable(form, action, direction)`. Não há aliases de talk/spin/appear/depart para idle/walk.

Os 24 frames reais estão em `whirlwind_frames.tres`, oito clipes a 8 FPS: `idle_down/up/left/right` e `walk_down/up/left/right`. Idle é uma pose estática por direção, não uma animação de respiração inventada. Existem arquivos distintos de esquerda/direita; não espelhamos outra direção.

O canvas lógico do redemoinho é **64×80**, com offset `(0,-40)`. Isso é uma adaptação explícita dos arquivos recebidos, não uma alegação de que a arte cumpre o alvo 32×64. AtlasTexture recorta só transparência e usa margens para acomodar o desenho no canvas, com escala 1:1. Cada clipe compartilha um único recorte e deslocamento; o movimento original entre seus cinco frames permanece. O eixo X usa a mediana do centro das duas últimas linhas opacas; Y usa o ponto mais baixo do clipe. Não se recentraliza cada frame de caminhada independentemente, evitando anular a oscilação original. Nenhum gorro, mão, cachimbo ou vento visível é cortado.

`ART_AUDIT.json` ao lado dos PNGs contém os caminhos, tamanhos nativos, caixas opacas, hashes da inspeção, recortes, margens e âncoras dos oito clipes. Ao substituir fontes, atualizar os Resources e esse relatório; os testes verificam conteúdo/recortes e não congelam hashes de futuras revisões do usuário.

Colisão física é opcional: `set_body_solid(true)` usa World + NPCs (5) / Mask World + Player (3), compatível com o Player atual cuja máscara é World. O padrão é false para a coreografia não prender o ator nos móveis. Ocultar desativa também sua presença física. Não muda configurações globais, câmera, inputs, inventário ou fase. Não foi colocado um Saci prematuro nos mapas.

## Pacote prioritário para continuar a Cena 4

Os caminhos abaixo são **destinos propostos**, não arquivos existentes nem referências obrigatórias de carregamento. Frames separados `frame_000.png`, `frame_001.png` etc. são preferidos; se vier sheet, informar colunas/linhas, ordem, tamanho de cada célula e FPS. Não misturar escalas e não redimensionar pixel art para encaixar. Os números de frames são um briefing proposto: confirmar o layout do template humano restaurado antes de gerar.

| Prioridade / Task | Destino relativo a `assets/art/` | Canvas por frame / quantidade proposta | Conteúdo e pivô |
| --- | --- | --- | --- |
| Opcional — variante humana | `characters/folklore/saci/one_leg/idle/{down,up,left,right}/` | 32×64; 4 frames por direção; 8 FPS, loop | Mesmo menino, pele brasileira natural, gorro vermelho cônico, shorts rasgados, **uma única perna centralizada**; base dos pés no centro inferior. |
| Opcional — variante humana | `characters/folklore/saci/one_leg/appear/down/` | 32×64; 8 frames; 8 FPS, sem loop | Gorro, olhos, sorriso e uma perna que pousa; fundo transparente. A fumaça é efeito separado. |
| Opcional — variante humana | `characters/folklore/saci/one_leg/talk/down/` | 32×64; 4 frames; 8 FPS, loop | Boca/expressão/pequenos gestos, mesma roupa e silhueta, pé fixo. |
| Opcional — variante humana | `characters/folklore/saci/one_leg/spin/down/` | 32×64; 8 frames; 8 FPS, sem loop | Giro sobre uma perna; manter o apoio e não desenhar segunda perna. |
| Opcional — variante humana | `characters/folklore/saci/one_leg/depart/down/` | 32×64; 8 frames; 8 FPS, sem loop | Transição coerente para vento, final transparente. Não apenas repetir walk. |
| Exploração futura | `characters/folklore/saci/one_leg/walk/{down,up,left,right}/` | 32×64; 8 frames por direção; 8 FPS, loop | Deslocamento em pequenos pulos da perna única, sem mecânica de plataforma. Side pode ser espelhado **se** esse for o layout fornecido; adaptar explicitamente o mapeamento. |
| Opcional — substituição da fumaça nativa | `effects/stage_01/saci/bottle_smoke/` | 64×96; 8 frames; 8 FPS, sem loop | Fumaça creme/cinza quente subindo da garrafa; origem centro inferior, não tapar todo o texto. |
| Opcional — acabamento 2.23 | `effects/stage_01/saci/whirlwind_large/` | Proposta 128×192; 8 frames; 8 FPS, loop | Substituição artística do cone/anéis/objetos nativos de ClimaxWhirlwind, já funcionais em 2.19 junto ao Saci original em escala nativa. Não ampliar o Saci pequeno como se fosse esse asset. |

A forma de redemoinho é a versão oficial para a conversa/exploração/saída. O furacão grande do clímax permanece um efeito separado. Se o objetivo for também substituir sua arte por frames estritos 32×64, criar uma variante coerente sobre a mesma base/identidade, preservando os PNGs legados até validar o novo conjunto. O slot `whirlwind_canvas` aceita o tamanho real do novo Resource, sem alterar a protagonista.

## Demais pendências por Task

| Task | Destino proposto relativo a `assets/art/` | Medidas / frames propostos | Uso e reaproveitamento |
| --- | --- | --- | --- |
| 2.12 | `props/stage_01/house/spilled_milk.png` | 32×32; 2 frames | Substituição artística opcional: poça e três carinhas já compostas por nós editáveis em house_chaos_details.tscn; jarra real reutilizada. |
| 2.12 | `props/stage_01/house/horsehair_barrier.png` | 96×32; 1 frame | Substituição artística opcional: barreira de crina já composta por Line2D com colisão World independente; fio da cama preservado. |
| 2.12 | `props/stage_01/house/gorro_graffiti.png` | 64×48; 1 frame | Substituição artística opcional: gorro/redemoinho a carvão composto por Line2D; frase em Label pixel e diálogo. |
| 2.12 | Sem PNG novo obrigatório | Recortes existentes | Almofada no lustre, móveis deslocados, relógio caótico, bilhete Obrigado pela rolha e estante sem garrafa podem usar atlas/nós atuais. Variante caótica editável montada e testada na Task 2.12; detalhes em HOUSE_CHAOS.md. |
| 2.13 | `props/stage_01/street/hanging_clothes/` | 32×48; 4 frames por peça | Substituição artística opcional: hanging_shirt.tscn já compõe roupa/pregador por nós editáveis, reutilizados no quintal; balanço nativo opcional. Pegadas originais inspecionadas e percursos físicos validados em 2.13. |
| 2.14 | `props/stage_01/house/clothesline/mismatched_socks.png` | 32×32; 4 frames | Substituição artística opcional: meias sem par já compostas por Polygon2D em BackyardPuzzleDetails; narração dos pingos ligada. |
| 2.14 | `props/stage_01/house/clothesline/shirt.png` | 32×48; 4 frames | Substituição artística opcional: camisa nativa existente invertida, com número em Line2D; descrição completa pelo teclado. |
| 2.14 | `props/stage_01/house/clothesline/dress_note.png` | 32×48; 4 frames | Substituição artística opcional: vestido/bilhete já compostos por Polygon2D, com texto completo no diálogo. |
| 2.14 | `props/stage_01/house/clothesline/fake_cap.png` | 32×32; 6 frames de balanço | Substituição artística opcional: seis cópias do PNG original com balanço nativo em fases diferentes; verdadeiro parado e distinguível pelo texto/temperatura/cheiro. |
| 2.14 | Reusar `items/stage_01/gorro_saci.png` como candidato | 32×32; 1 frame existente | PNG original integrado ao puzzle com pregadores/apoio em nós, sem alterar ícone da UI. Fluxo validado na Task 2.14; revisão gráfica nativa final em 2.23. |
| 2.14 | `effects/stage_01/saci/micro_whirlwind/` | 32×32; 6 frames; sem loop | Substituição artística opcional: HatMicroWhirlwind compõe o pulso local por geometria nativa; silêncio de 3 segundos integrado ao AudioManager em 2.14. |
| 2.14 | Opcional `props/stage_01/house/clothesline/sheet.png` | 64×32; 4 frames | Lençol decorativo; não vira sexto requisito de investigação. |
| 2.15 | `effects/stage_01/saci/pipe_smoke/` | 32×32; 6 frames; loop | Substituição artística opcional: BenchPipeVisual já desenha fumaça pixelada nativa sobre o PNG original do cachimbo, só enquanto a unidade estiver disponível. Não há nova textura gerada; efeitos reduzidos mantêm os fragmentos imóveis. |
| 2.16 | `props/stage_01/mural/muro_quadro_{1…6}_*.png` | Originais 64×64; região 40×24, canvas 40×48 | Seis quadros recebidos/integrados por AtlasTexture, sem modificar PNGs. Quadro 2 sincronizado ao bambu real. |
| 2.16 | `props/stage_01/mural/muro_quadro_6_{gorro,bambum,redemoinho}.png` | Originais 64×64; mesmo recorte e margem | Variantes completas persistentes, sem necessidade de decalques separados. Nome bambum original preservado. |
| 2.16 | Vento do quadro 5 | Seis poses nativas a 8 FPS | Line2D sobre a pintura original, pausa na leitura/transição e oculto com efeitos reduzidos. Não exige PNGs animados adicionais. |
| 2.17 | Opcional `props/stage_01/street/cracked_bamboo.png` | Proposta 32×48; 1 base, brilho nativo | Gomo/marca de mãozinha já compostos por nós em cracked_bamboo.tscn, corpo horizontal 32×12, com pulso compartilhado do quadro 2. PNG dedicado seria substituição artística opcional. |
| 2.17 | Opcional `props/stage_01/street/newspapers_1917.png` | Proposta 32×32; 1 frame | Jornais já compostos por Polygon2D/Line2D sobre os vidros do bonde; leitura de 1917 na HUD/diário, sem exigir texto legível em miniatura. |
| 2.19 | Usar tiles atuais de estrutura, pedra e escada | Tiles de 32×32 existentes | Ladeira/terraço montados e editáveis em saci_climax.tscn. Recortes atuais suficientes; furacão grande composto por nós nativos e arte original. Sheet exclusivo é opcional no acabamento. |
| 2.20 | Nenhuma geração agora | Quadrado vermelho autorizado | Manter ponto para futura arte de batalha. O asset remoto encontrado não substitui automaticamente a decisão do usuário. |
| 2.21 | `effects/stage_01/saci/petals/` | 32×32; 6 frames; sem loop | Pétalas na amizade, luz quente, cores que não confundam com dano. |
| 2.21 | `props/stage_01/mural/muro_quadro_6_flores.png` | Original recebido 64×64 | Disponível para integrar no epílogo; não recriar flowers.png. |
| 2.21 | Reusar garrafa e quadros com efeitos de paleta | Sem PNG novo obrigatório | Captura: garrafa cheia/pesada, quadros desbotados e retorno à ordem. Não apagar pintura/progresso; encenar e validar em 2.21. |
| 2.23 | Cinco páginas da introdução e áudio | Ver `BOOK_INTRO.md` / `assets/audio/README.md` | Pendências anteriores continuam abertas; não são supridas pela entidade de exploração. |

As quantidades de PNGs/sheets dependem do formato de exportação escolhido; cada célula deve permanecer no tamanho indicado. Propostas de novos efeitos têm pivô central inferior, transparência real e nenhuma colisão ofensiva de exploração. Preparar metadados de autoria/licença e nome/ID da geração quando houver.

## Briefings para PixelLab no navegador

**Personagem, após restaurar/inspecionar a base:** usar a composição do manequim em 32×64 como referência de pose, proporção, linha e sombra; customizar com pele brasileira natural, shorts vermelhos rasgados, gorro vermelho cônico clássico e uma única perna centralizada. Perspectiva RPG top-down 3/4. Manter rosto, gorro, escala e apoio em todos os frames/direções. O concept é só inspiração semântica; não fornecer recorte dele como sprite. Gerar uma ação por vez, revisar anatomia e depois animar a mesma identidade. **Não iniciar nova geração humana enquanto a base obrigatória estiver ausente.**

**Fumaça/vento:** usar o Saci de produção já inspecionado e os templates de cenário como referência de paleta/traço. Poeira cinza/creme e marrom quente, contorno seletivo, aglomerados de pixels limpos, nenhuma luz 3D ou borrão. Canvas transparente, crescimento a partir do centro inferior, frames separados. Fumaça da garrafa e furacão grande são efeitos diferentes.

**Mural:** usar atlas colonial de produção/template White/Props para paleta e espessura de contorno, com textura de pintura sobre muro. Seis artes originais 40×48, personagens consistentes e conteúdo da tabela; o sexto mantém espaço para símbolo. O brilho e textos longos devem ser nós/efeitos separados. Não recortar `concept_street.jpg` nem a capa do menu.

**Roupas/caos/pistas:** mesma vista top-down 3/4 e iluminação dos atlas. Contornos escuros de um pixel, sombras simples, transparência fora do objeto. Preservar a leitura visual do objeto em tamanho nativo; não pintar fundo junto do sprite nem incluir textos que só se leem ampliados.

## Validação e próximos passos

Abra `stages/stage_01_saci/saci_visual_preview.tscn` e pressione **F6** para inspecionar as quatro direções. E/Enter/Espaço alternam as poses idle e os cinco frames walk a 8 FPS. A prévia deixa explícita a ausência da forma de uma perna e não usa Player, HUD, inventário nem avanço narrativo. F5 continua começando pelo menu existente.

`tests/test_saci_actor.gd` verifica fontes reais, recortes, margens/pivôs, direções, validação de clipes, recusa explícita da arte ausente, isolamento entre Resources, desligamento da colisão e teclado da prévia. A textura sintética usada num teste fica apenas em memória e não é arte de produção. Teste headless não aprova acabamento gráfico nem transforma um slot vazio em asset entregue.

A suíte revelou ainda uma regressão já presente no roteiro antes desta Task: as listas de efeitos de leitura, as páginas do tutorial de chegada e os índices `source_paragraphs` estavam ausentes do `.tres`. Foram repostos apenas esses metadados, usando as condições de pista e a tabela de rastreabilidade existentes, sem remover/alterar falas, escolhas ou UIDs. `test_catalog_roundtrip_preserves_reading_effects_tutorial_and_source_indices` grava e recarrega o Resource para proteger esse conteúdo. Não foi atribuída uma causa à perda dos campos sem evidência.

```bash
godot --headless --path . -s addons/gut/gut_cmdln.gd -gtest=res://tests/test_saci_actor.gd -gexit
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

A Task 2.9 foi ajustada à confirmação do usuário sobre a forma oficial. A conversa está integrada ao mapa; detalhes em [SACI_CONVERSATION.md](SACI_CONVERSATION.md). A Task 2.11 implementou a saída/desmaio com o redemoinho oficial e efeitos nativos, e validou o marcador de despertar em (320,440). A Task 2.12 completou a variante caótica e suas interações com composição nativa editável; não foram gerados PNGs novos.

**Validação de 19/11/2026:** 11/11 testes específicos do Saci e **234/234 testes do projeto**, 9.935 asserts, via Godot 4.7.2/GUT 9.6.1 headless, sem erros ou warnings. Os três scripts novos passaram em `--check-only`; a prévia iniciou com `--quit-after 3` sem erros. Comparação de hashes confirmou todos os mapas, Player, PNGs/imports originais, templates disponíveis e project.godot intactos. Inspeção de recortes por CPU não substitui a revisão gráfica nativa final. Esses resultados aprovam a infraestrutura e o material existente, não os assets ainda ausentes.

Validação atual: **261/261 testes**, 19 scripts e 10.450 asserts, sem erros ou warnings. Os 11 testes reais da sequência passaram. O patch de atualização da sprint está em `/tmp/concluir_tasks_2_9_2_10.patch`, pois `.agents` permanece protegida para gravação neste ambiente.

**Task 2.11:** vento/vinheta são efeitos nativos temporários; nenhuma geração de PNG foi necessária. A fundação caótica editável usa props já existentes. Furacão grande do clímax, gravações sonoras e props específicos do despertar continuam nas tasks futuras. Ver [SACI_DEPARTURE.md](SACI_DEPARTURE.md).

**Task 2.12:** despertar e pistas integrados; leite/crina/grafite usam geometria nativa com a fonte pixel existente, almofada/jarra usam o atlas original. Esses nós são conteúdo editável funcional; não são novos PNGs. Sprites dedicados podem substituir a composição no acabamento. **288/288 testes** passaram, sem erros ou warnings. Rotas e montagem organizada preservadas; revisão gráfica/sonora final continua em 2.23. Contrato: [HOUSE_CHAOS.md](HOUSE_CHAOS.md).

**Task 2.13:** roupa é composição nativa editável, sem sheet/frames PNG novos; vaso, caixa e almofada reutilizam PNGs de produção. Rastros usam o PNG original de um único pé com marcadores editáveis, sem alterar tiles ou colisões. Os seis grafites dedicados continuam pendentes para 2.16; esta task não os substitui por ícones ou marcadores. Revisão gráfica/sonora final continua em 2.23. Ver [STREET_HUB.md](STREET_HUB.md).

**Task 2.14:** puzzle funcional entregue com PNGs originais de gorro/fita, composição nativa de roupas/crina e micro-redemoinho. Nenhum sheet/PNG novo foi gerado ou declarado entregue. 319/319 testes aprovados; revisão visual/sonora final continua em 2.23. Controles, medidas e limites em [BACKYARD_PUZZLE.md](BACKYARD_PUZZLE.md).

**Task 2.16 funcional (23/11/2026):** seis quadros e três variantes de pintura recebidos em props/stage_01/mural/ e integrados por AtlasTexture, sem modificar os originais 64×64. Recorte 40×24 e margem para 40×48; brilho sincronizado ao gomo real e vento nativo em seis poses a 8 FPS. Não é necessário gerar o pacote de 14 PNGs do briefing anterior. Flores disponíveis para o epílogo. 375/375 testes aprovados; contrato: [MURAL_INVESTIGATION.md](MURAL_INVESTIGATION.md).

**Task 2.19:** ladeira/terraço e estados limpo/caótico montados com os tiles/props existentes, sem novos PNGs. Furacão nativo com Saci oficial, vento e objetos orbitando; efeitos reduzidos estáticos. Não há novo asset obrigatório para continuar 2.20. O quadrado vermelho permanece na abertura de combate. Contrato e limites da revisão visual: [CLIMAX_ACCESS.md](CLIMAX_ACCESS.md).

**Task 2.20 — arte de batalha:** programação/mecânica prontas com quadrado vermelho. SaciBattleArt aceita fundo e SpriteFrames sem alterar regras. Solicitação para produção pelo usuário, com canvas sugerido 128×128, clipes, fundo 640×360, pivôs e destinos: [BATTLE_ART_BRIEF.md](../../assets/art/characters/folklore/saci/BATTLE_ART_BRIEF.md). Nenhum arquivo final de batalha foi inventado ou marcado entregue. Epílogos e acabamento continuam em 2.21/2.23.

**Task 2.21:** epílogo usa Saci original em escala nativa, ícones limpos de peneira/garrafa, rolha/fumaça/pétalas nativas. Flores recebidas aplicadas ao quadro 6 em branco; flores nas bordas preservam símbolos pintados. Nenhum PNG foi gerado/editado. Assets detalhados da batalha e gravações continuam pendentes para o acabamento; lógica/efeitos funcionais não aprovam a revisão gráfica/sonora final. Contrato: [SACI_ENDINGS.md](SACI_ENDINGS.md).


**Pacote de batalha recebido (24/11/2026):** idle 8 frames, attack 13, hurt 9, laughing 9; PNGs originais preservados e alinhados com margens de Resource a 8 FPS. GIF 640×360, 30 frames a 10 FPS convertido em atlas sem perda, com efeitos reduzidos. Nenhuma nova arte foi gerada. A risada recebida já está integrada nas reações amigáveis, sem loop e com retorno a idle. Contrato atualizado: [BATTLE_ART_BRIEF.md](../../assets/art/characters/folklore/saci/BATTLE_ART_BRIEF.md). Revisão nativa/sonora final de 2.23 continua aberta.
