# Mural de Santa Teresa — Task 2.16

**Integração funcional concluída em 23/11/2026.** Os seis quadros e as três variantes de pintura usam os PNGs recebidos em `assets/art/props/stage_01/mural/`. Não foi necessário gerar arte adicional. A Task 2.18, da quitandeira, já está integrada; flores e encenação dos desfechos permanecem em 2.21.

## Arte e posição

`mural_art.tres` associa nove AtlasTexture aos originais 64×64. Cada região `Rect2(12,25,40,24)` extrai a pintura, com margem `Rect2(0,12,0,24)` para manter o canvas lógico 40×48 e seu centro. Não há reamostragem, parede inteira sobreposta a outro quadro ou recorte fora do PNG. O filtro nearest e os seis marcadores existentes são preservados. `AtlasTexture.get_image()` retorna a região 40×24; a margem é aplicada pelo desenho da textura.

E olhando para cima, a partir de y=184 e x=644,700,756,812,868,924, interage com cada quadro. A área geral em (800,184) conserva a observação e abre o menu dos quadros disponíveis. Na edição por F6, as pinturas estão visíveis, mas as recompensas continuam condicionadas à investigação narrativa da Cena 7/recuperação. F5 percorre o fluxo da história.

## Leitura e pintura

MuralInvestigation/MuralPanel reutilizam HUD e DialogueContext; MuralInvestigationScript compõe uma cópia do roteiro, sem modificar o catálogo-fonte. A tinta fresca/assinatura têm apresentação única após confirmação. Os textos completos, incluindo parágrafos culturais adicionais, precisam terminar antes de registrar o quadro. Qualquer quadro concluído concede confiança; somente 1–5 juntos completam a única pista `clue_mural_origens`. O sexto não substitui um deles e não entrega itens.

No quadro 6, Pintar/Deixar em branco e Gorro/Bambu/Redemoinho funcionam por direcionais e E/Enter, com Esc para cancelar. A confirmação aplica a variante completa correspondente de `painted_panel_textures`, oculta o pincel e salva a primeira escolha em Stage01State. `muro_quadro_6_bambum.png` mantém o nome original recebido. Os decalques transparentes 32×32 continuam suportados para catálogos alternativos; não são necessários para este pacote. Confirmações revalidam arte/fase e não pintam se a variante desapareceu.

Revisitas, viagem real cidade/casa/cidade, recuperação e estado de epílogo preservam a imagem escolhida. Condições `painted_*`/falas futuras continuam usando Stage01State. Novo Jogo restaura o quadro em branco e limpa progresso/efeitos. Save em disco será entregue em 2.22.

## Movimento e acessibilidade

Quadro 2 e gomo do bambuzal consultam o mesmo `get_bamboo_resonance()`/relógio de investigação, preservado entre mapas. Três traços Line2D animam o vento sobre o quadro 5 em seis poses nativas a 8 FPS, dentro da pintura. O PNG fica intacto. O vento congela ao ler o mural e durante transições, e desaparece fora da investigação ou com efeitos reduzidos. Catálogos com seis frames reais continuam suportados; produção não usa aliases da mesma textura como animação.

Efeitos reduzidos também removem o brilho do bambu, mantendo textos e escolhas. Não há colisão nova, necessidade de mouse ou áudio obrigatório para compreender a pista. Revisão gráfica/sonora final permanece em 2.23.

## Preservação e validação

Todas as cenas do snapshot, incluindo a cidade, térreo, quarto e quintal, permaneceram byte a byte iguais nesta integração. Também foram preservados project.godot, roteiro-fonte e os onze PNGs recebidos. Apenas a cena reutilizável MuralPanel ganhou traços visuais, sem alterar sua Area2D, forma ou camadas. A troca anterior do muro vazio continua aplicada.

**375/375 testes**, 26 scripts e 12.359 asserts, sem erros ou warnings de execução; **52/52 direcionados** de mural/bambu/cidade, incluindo 26/26 do mural.

Os testes cobrem os PNGs reais, regiões/margens, round-trip do catálogo em .tres, seis aproximações físicas, narração, ordens de leitura, confiança/pista única, três escolhas reais, cancelamento, arte removida durante decisão, recuperação/epílogo, viagem real, reset, animação nativa e sincronismo com o bambu real. Texturas sintéticas existem somente em memória para falhas/compatibilidade.

```bash
godot --headless --path . -s addons/gut/gut_cmdln.gd -gtest=res://tests/test_mural_investigation.gd,res://tests/test_street_clues.gd,res://tests/test_city_navigation.gd -gexit
godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit
```

Sintaxe do catálogo também validada por `--headless --check-only`; os scripts de nós foram compilados/executados pelo GUT. Logs e snapshot: `/tmp/entre_lendas_task216_assets/`. O socket TCP do editor é bloqueado pelo ambiente durante importação, sem erro de parser e sem afetar a suíte de execução.
