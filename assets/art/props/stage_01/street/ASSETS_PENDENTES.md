# Diferenças entre os assets e o concept_street

A cena ativa está descrita em [SANTA_TERESA.md](../../../../../stages/stage_01_saci/SANTA_TERESA.md). Banco, bonde, bambus, muro de tijolos, caixas de frutas, balcão e quitandeira já foram usados. Não é necessário recriar esses assets para testar o mapa e a conversa por E.

Situação atualizada em 23/11/2026. O muro e as pinturas foram integrados; a tabela distingue artes entregues de diferenças ainda presentes em relação a `concept_street.jpg`:

| Arte | Encaixe atual / diferença |
| --- | --- |
| Seis grafites do mural | `MuralWall/Panel01` a `Panel06`, centros de (644, 130) a (924, 130), com passos de 56 px. Reserva de 40 × 48 por quadro. Resolvido: artes 64×64 de [stage_01/mural](../mural/README.md) integradas por regiões/margens na Task 2.16. |
| Muro de tijolo aparente com capeamento | Resolvido: `muro_vazio.png` já substitui os quatro segmentos da cidade, com escala inteira e física preservada. |
| Telhas curvas de terracota | Os atlas existentes são verdes ou marrons. A cena aplica modulação quente ao marrom, preservando os detalhes originais; o desenho das telhas não é o mesmo do concept. |
| Árvores com copa arredondada | As árvores fornecidas têm copa irregular. Foram usadas na posição e escala aproximadas da praça de referência. |
| Bonde com o perfil e a antena da referência | O PNG amarelo enviado já está sobre os trilhos, mas sua carroceria difere da ilustração. |

Postes, calçada e meio-fio têm peças modulares em SVG na paleta do projeto; o toldo listrado é geometria editável da cena. Não foram extraídos pixels da imagem de inspiração nem gerados PNGs para substituir as artes acima.

A entrega da peneira está integrada em 2.18; subida e furacão continuam nas próximas tasks narrativas. Bonde e bambu já têm pistas integradas na Task 2.17. Os símbolos pintáveis do mural estão integrados como variantes completas do quadro; o epílogo permanece em 2.21. O grande furacão será verificado na task correspondente.
