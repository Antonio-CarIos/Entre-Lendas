# Arte de batalha do Saci

## Pacote recebido e integrado — 24/11/2026

A cena usa `core/combat/saci_battle_art.tres`, separando apresentação e regras. A forma oficial continua sendo o menino com gorro vermelho e redemoinho. Os PNGs top-down não foram alterados ou usados para simular uma vista frontal.

| Pasta / clipe | Arquivos reais | Canvas original | Reprodução |
| --- | --- | --- | --- |
| `battle/idle/` | frame_000.png a frame_007.png | 156×156 | 8 FPS, loop, padrão |
| `battle/attack/` | frame_000.png a frame_012.png | 132×160 | 8 FPS, uma vez; resposta/travessura do Saci |
| `battle/hurt/` | frame_000.png a frame_008.png | 128×156 | 8 FPS, uma vez; tentativa de captura/confronto |
| `battle/laughing/` → `laugh` | frame_000.png a frame_008.png | 128×160 | 8 FPS, uma vez; reação amigável |

Os FPS de personagem usam a cadência padrão do projeto; o pacote não trouxe um manifesto de tempo diferente. `saci_battle_frames.tres` referencia cada PNG na ordem numérica. AtlasTexture acrescenta somente margem transparente simétrica para canvas virtual 160×160, alinhando as três animações sem modificar, recortar ou reamostrar os arquivos originais. A escala é nativa. Ao terminar uma reação, o sprite volta a idle; ao abrir o menu também volta a idle.

As ações amigáveis e suas repetições solicitam `laugh`, agora ligado aos nove PNGs recebidos de `battle/laughing/`. Piada, brincadeira, origem, elogio, oferta de cachimbo e devolução do gorro usam a risada, assim como a proposta aceita e a confirmação da amizade. Uma proposta ainda sem requisitos mantém a reação neutra e a explicação narrativa. A risada toca uma vez a 8 FPS e retorna a idle. Margem horizontal de 16 px em AtlasTexture alinha o canvas virtual 160×160 sem alterar os PNGs. O quadrado vermelho fica oculto na produção e permanece apenas como fallback se o Resource estiver sem arte válida.

## Fundo recebido

`assets/art/backgrounds/stage_01/bg_battle_saci.gif`, 640×360, 30 quadros, 10 FPS. Todos os quadros foram convertidos em atlas sem perda, preservando ritmo e ordem. Loop de 3 segundos atrás dos personagens e painéis; cobre o viewport preservando proporção. Efeitos reduzidos congelam o fundo no primeiro quadro. Origem, hashes e reconstrução: [README do fundo](../../../backgrounds/stage_01/README.md).

## Interface e manutenção

A batalha apresenta Agir / Item / Confrontar. Piada, brincadeira, origem, elogio, cachimbo, gorro e Propor amizade pertencem a Agir, com ofertas exibidas quando o objeto está na mochila. Não há Poupar independente nem contadores de calma, contenção ou turnos. As falas comunicam confiança, hesitação e avanço; os requisitos narrativos permanecem internos. O modo de captura preserva peneira → segurar/mostrar gorro → garrafa, com consumo só na confirmação.

Clipes novos devem preservar o estilo e o alinhamento dos frames recebidos. Não embutir fundo, botões ou texto nos PNGs. Propostas antigas de clipes adicionais (lembrança/bocejo/transformação) não são dependências desta integração. O acabamento visual/sonoro e a autoria/licença continuam sujeitos à revisão final da Task 2.23; integração e testes headless não substituem esse aceite.
