# Fundo da batalha do Saci

Fonte recebida: `bg_battle_saci.gif`, 640×360, 30 quadros completos de 100 ms (10 FPS; ciclo de 3 s). O GIF original foi preservado. `bg_battle_saci_atlas.png` é apenas uma conversão de formato sem perda: grade de 5 colunas × 6 linhas, sem margens, interpolação ou nova arte. Todos os quadros foram comparados byte a byte em RGBA com os quadros compostos do GIF. SHA-256 da fonte e de cada quadro decodificado em `bg_battle_saci_manifest.json`.

Recurso: `core/combat/saci_background_frames.tres`; cada região mede 640×360 e tem duração relativa 1 a 10 FPS. O nó AnimatedSprite2D cobre o viewport com proporção preservada, atrás do Saci e da HUD. Efeitos reduzidos pausam no primeiro quadro; desativar essa preferência retoma o loop. Não usar o GIF como textura estática nem alterar seus tempos.

Para reconstruir com ImageMagick (fora do runtime):

```bash
mkdir -p /tmp/entre_lendas_saci_background
magick assets/art/backgrounds/stage_01/bg_battle_saci.gif -coalesce +profile '*' /tmp/entre_lendas_saci_background/frame_%03d.png
magick montage /tmp/entre_lendas_saci_background/frame_*.png -tile 5x6 -geometry 640x360+0+0 -background none assets/art/backgrounds/stage_01/bg_battle_saci_atlas.png
```

Não recortar, reordenar, reduzir a paleta ou reamostrar os quadros. A importação é lossless, sem mipmaps e com filtro Nearest herdado da cena. A origem/autoria da imagem continua a do arquivo fornecido pelo projeto; a conversão não representa criação de arte.
