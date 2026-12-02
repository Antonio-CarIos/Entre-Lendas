# Áudio da fase do Saci

O catálogo [stage_01_audio.tres](../../core/audio/stage_01_audio.tres) usa os
MP3 e OGG fornecidos diretamente. Os ajustes de mixagem ficam no Godot.

## Música

| Arquivo em `bgm/` | Uso | Original | Ganho no Godot | Nível previsto com música a 80% |
| --- | --- | --- | ---: | ---: |
| `bgm_stage_01_exploration.mp3` | Santa Teresa, da chegada à investigação e ao retorno após C | −13,6 LUFS / +0,2 dBTP | −8 dB | −23,5 LUFS |
| `bgm_stage_01_saci_battle.mp3` | Tela da batalha do Saci | −15,4 LUFS / +0,4 dBTP | −4 dB | −21,3 LUFS |

Medição dos originais com FFmpeg, EBU R128 e true peak. Os valores previstos
são para reprodução no ganho estável com Master a 100%. A diferença de cerca
de 2 dB dá presença à batalha sem um salto brusco de volume. As faixas têm
loop e conservam o final gravado. Alterações narrativas na cidade mantêm a
mesma reprodução em andamento. A troca de faixa usa o fade do AudioManager.

Os metadados dos MP3 identificam *Curious Walk* e *Berimbau Boss Battle*,
geradas no Suno. A permissão de distribuição dessas duas faixas ainda
precisa ser confirmada para o lançamento.
[Informações oficiais de uso do Suno](https://help.suno.com/en/articles/2416769).

## Efeitos usados

| Uso | Arquivo em `sfx/` | Ganho |
| --- | --- | ---: |
| Navegação de foco | `interface-sounds/click_001.ogg` | −12 dB |
| Confirmar seleção | `interface-sounds/select_008.ogg` | −11 dB |
| Voltar | `interface-sounds/back_001.ogg` | −12 dB |
| Abrir inventário ou pausa | `interface-sounds/open_001.ogg` | −17 dB |
| Fechar inventário ou pausa | `interface-sounds/close_001.ogg` | −18 dB |
| Interagir ou avançar diálogo | `interface-sounds/tick_002.ogg` | −11 dB |
| Obter ou combinar itens | `interface-sounds/confirmation_001.ogg` | −18 dB |
| Abrir o livro | `rpg-audio/bookOpen.ogg` | −3 dB |
| Virar páginas | `rpg-audio/bookFlip3.ogg` | −7 dB |
| Abrir uma porta da casa | `rpg-audio/doorOpen_1.ogg` | −18 dB |
| Pop da rolha | `interface-sounds/pluck_001.ogg` | −18 dB |
| Estalo da pista | `rpg-audio/creak3.ogg` | −15 dB |
| Objetos deslocados pelo vento | `rpg-audio/creak2.ogg` | −12 dB |

Os packs originais são do Kenney, sob CC0. [Interface Sounds](https://kenney.nl/assets/interface-sounds)
e [RPG Audio](https://kenney.nl/assets/rpg-audio). Os arquivos de passos do
pack ficam disponíveis para edição e estão fora do catálogo do jogo.

Os cliques mais frequentes têm intervalos mínimos para evitar acúmulo quando
uma tecla é mantida. Os efeitos passam por um filtro de subgraves em 65 Hz.
O Master tem um limitador com teto em −1 dBFS. Durante a pausa, a música recua
4 dB para dar espaço à interface e recupera o volume ao retomar. Cada
controle de volume e mudo mantém a preferência do jogador.

A gravação da saída Master no Godot, com porta, coleta, clique, confirmação e
rangido sobrepostos, mediu picos de −8,0 dBTP na cidade e −7,4 dBTP na batalha
com os volumes padrão. A revisão auditiva em caixas e fones segue como parte
do acabamento da fase.

## Gravações pendentes

Ainda faltam músicas próprias de menu, livro, casa, conversa com o Saci,
redemoinho, ladeira, amizade e momentos internos da investigação/recuperação.
Os ambientes de vento e casa, e sons específicos de risada, chapéu e pétalas,
também continuam pendentes. O fim de captura mantém o silêncio previsto.
O estado completo de cada cue está no catálogo. Ver também
[serviço de áudio e validação](../../core/audio/README.md).
