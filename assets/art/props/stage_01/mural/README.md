# Assets do mural de Santa Teresa

Pacote recebido em 23/11/2026: onze PNGs originais de 64×64, com transparência ao redor de módulos de muro. Nenhum pixel dos arquivos recebidos foi alterado.

| Arquivo | Uso |
| --- | --- |
| `muro_vazio.png` | Muro de tijolos da cidade; já aplicado nos quatro segmentos de MuralWall. |
| `muro_quadro_1_menino_mata.png` | Quadro 1: menino da mata. |
| `muro_quadro_2_bambu.png` | Quadro 2: bambu. |
| `muro_quadro_3_capoeira.png` | Quadro 3: capoeira. |
| `muro_quadro_4_gorro.png` | Quadro 4: gorro. |
| `muro_quadro_5_redemoinho.png` | Quadro 5: redemoinho; imagem estática. |
| `muro_quadro_6_espaco_branco.png` | Quadro 6 antes da escolha. |
| `muro_quadro_6_gorro.png` | Quadro 6 pintado com gorro. |
| `muro_quadro_6_bambum.png` | Quadro 6 pintado com bambu; nome original preservado. |
| `muro_quadro_6_redemoinho.png` | Quadro 6 pintado com redemoinho. |
| `muro_quadro_6_flores.png` | Variante com flores disponível para o epílogo. |

## Aplicação do muro vazio

Os quatro Sprite2D existentes usam o recorte `Rect2(2, 13, 60, 39)`, dentro do PNG original, ampliado em escala inteira 2 com filtro nearest. Cada segmento mantém 120 pixels de largura; a base visível termina em y=160, junto à base do muro. O recorte elimina margens transparentes laterais sem esticar os pixels. Posições horizontais, corpo físico, forma de colisão e seis marcadores foram preservados.

## Integração narrativa — Task 2.16

Os seis quadros e as três variantes já estão associados em `core/dialogue/stage_01/mural_art.tres`. AtlasTexture usa `Rect2(12,25,40,24)` com margem `Rect2(0,12,0,24)`, mantendo o canvas 40×48 sem modificar os PNGs. As variantes completas substituem o sexto quadro; não são sobrepostas como paredes ou decalques transparentes.

O quadro 5 tem traços de vento Line2D em seis poses a 8 FPS, com pausa na leitura e alternativa estática para efeitos reduzidos. Nenhum frame PNG foi inventado ou duplicado. Flores ficam disponíveis para 2.21; a Task 2.18 já integra a quitandeira existente; a próxima é 2.19.

Contrato, controles e testes: [MURAL_INVESTIGATION.md](../../../../../stages/stage_01_saci/MURAL_INVESTIGATION.md).

**375/375 testes**, 26 scripts e 12.359 asserts, sem erros ou warnings de execução; **52/52 direcionados** de mural/bambu/cidade, incluindo 26/26 do mural.

**Task 2.21:** muro_quadro_6_flores.png integrado por AtlasTexture no epílogo de amizade quando o quadro ficou em branco; se houve pintura, a textura original do símbolo permanece e flores nativas ocupam suas bordas. No A, um material desbota os quadros sem alterar os PNGs nem apagar o símbolo do estado.
