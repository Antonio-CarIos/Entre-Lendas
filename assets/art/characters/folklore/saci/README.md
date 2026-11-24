# Saci — fontes de exploração

Estes 24 PNGs recebidos mostram o Saci **com redemoinho**, forma oficial aprovada pelo usuário para a conversa e exploração. A variante de uma perna é opcional. Idle: 80×80; walk_down: 64×80; walk_up/left/right: 96×96. Há uma pose idle e cinco frames walk em cada uma das quatro direções.

`ART_AUDIT.json` registra medidas, área opaca, hash da inspeção e mapeamento dos frames em `entities/folklore/saci/whirlwind_frames.tres`. Os PNGs/imports originais foram preservados; o Resource usa recortes de transparência e margens, sem reamostragem. O desenho ocupa até 41×69, portanto não cabe num recorte estrito de 32×64 sem perda de pixels.

Faltas e destinos propostos da forma de uma perna, animações e efeitos: [ART_REQUIREMENTS.md](../../../../../stages/stage_01_saci/ART_REQUIREMENTS.md). Não sobrescrever estas fontes ao receber uma nova variante; usar `one_leg/` para manter as duas identidades visuais separadas. Autoria/licença das fontes ainda precisam de confirmação.


## Pacote frontal de batalha — 24/11/2026

Os PNGs recebidos de battle/idle (8), attack (13), hurt (9) e laughing (9) já estão integrados via core/combat/saci_battle_art.tres, a 8 FPS. Margens simétricas alinham os canvas diferentes sem modificar os arquivos. O GIF fornecido toca em loop a 10 FPS. Os nove frames de laughing estão ligados ao clipe laugh para reações amigáveis, sem loop e com retorno a idle. Não confundir com as animações top-down auditadas acima. [Contrato](BATTLE_ART_BRIEF.md).
