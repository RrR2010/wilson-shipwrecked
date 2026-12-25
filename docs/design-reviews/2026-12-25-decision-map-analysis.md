Status: OPEN

# Mapa de decisões: primeira análise

**Amostra pequena, para testar o fluxo:** 15.435 pontos (21 cenários, 380 variações aleatórias por cenário), cerca de 6 min de mapa. Os efeitos grandes abaixo são claros; diferenças de poucos pontos percentuais não são conclusivas. As variações aleatórias sorteiam emoções de 0 a 1 por igual, então as porcentagens **não são frequências de jogo**.

Configuração: `tools/decision_map/analysis_map.json` (rodar com `--config=res://tools/decision_map/analysis_map.json --samples=380`). Cenários novos: `shelter_started` (abrigo com 1 poste), `shelter_nearly` (2 postes, falta o teto), `scarce` (7 coisas) e `abundant` (12 coisas, quase só comida e água). Os dois primeiros exigiram um pequeno acréscimo em `map_state.gd` (obra já começada).

## Principais achados

**1. Ele "esquece" a comida que está ao lado.** Com fome ≥ 0,82 e sem emoção, a chance de comer é 0,63 (ilha completa) e 0,41 (abrigo quase pronto), contra 0,90 no mundo pequeno. Em uma das quatro janelas de decisão medidas nenhuma comida é sequer considerada.
*Causa:* `MAX_SUBJECTS := 12` (`experience_candidate_source.gd`): de 47 coisas, só 12 por decisão, em rodízio por ordem, sem olhar a necessidade.
*Testado (mudança local, não commitada, 48 no lugar de 12):* comer 0,63 → 0,89; com abrigo quase pronto 0,41 → 0,89. Efeito colateral: beber 0,89 → 0,83 e descansar 0,94 → 0,86 (mais opções disputando).

**2. Os três perfis são quase o mesmo personagem.** Distância média entre as escolhas no mesmo estado (0 = igual, 1 = sem nada em comum): explorador × cauteloso 0,05; cauteloso × teimoso 0,006.
*Causa:* a curiosidade por algo já tentado 3 vezes vale 0,35 × curiosidade × 0,25 = 0,074 (explorador) ou 0,053 (cauteloso). Os dois ficam **abaixo do piso de "não fazer nada"** (`IDLE_FLOOR = 0.12`, `decision_rules.gd`), então o traço deixa de contar. `risk_tolerance` só pesa onde há dano (um cogumelo); `independence` só na sugestão; `presence_belief` e `presence_growth` não mudam nada na decisão.
Onde ainda aparece diferença: recém-chegado (explorador tem em média 5,9 opções abertas contra 3,9) e corpo fraco (vitalidade 0,2: cauteloso e teimoso parados 51%, explorador 23%).

**3. Emoção sequestra a escolha.** Raiva do Gerald: 0% de perseguir/gritar abaixo de 0,35, 74% em 0,35 e 98% em 0,6. Raiva "do invisível": 76% gritando para o céu já em 0,35. Alegria ≥ 0,4: salto para 71% em beber/dançar na nascente. Com sede muito alta e raiva forte, beber cai para 0,70.
*Causa:* a emoção vale até 0,75 (`TERM_MAX`, `decision_rules.gd`), vira rotina, e o peso ao cubo (`WEIGHT_EXPONENT = 3`) mais o piso relativo (metade da melhor) eliminam o resto. Limiares em `emotions` de `study_island.json`.

**4. Com calma, a obra domina.** Sem necessidade corporal nem emoção forte: fundar o abrigo 80% (experiente); colocar o teto 75%; colocar o segundo poste 61%. Isso vale igual para os três perfis. Sem obra possível, ele fica parado (mundo pequeno: 85%; recém-chegado: 27%).
*Causa:* a obra vale cerca de 0,30 (`PROJECT_INTEREST_VALUE`), bem acima de qualquer curiosidade gasta (achado 2).

**5. Clima e noite não mudam nenhuma escolha** (efeito exatamente zero). Nem a chuva faz o abrigo valer mais. É comportamento que falta, não peso.

**6. Fonte fraca quase não atrai.** No cenário escasso (só a folha de orvalho), com sede ≥ 0,82 a chance de beber é cerca de 0,49 sem emoção. *Causa:* o motivo é proporcional à parte do déficit que o gole resolve (0,12 é pouco).

## Ajustes propostos, em ordem

**Peso e dados**
1. Janela de coisas consideradas: aumentar `MAX_SUBJECTS` ou, melhor, garantir vaga para o que atende a necessidade urgente. Efeito medido acima; custa desempenho (não medido no jogo).
2. Curiosidade sobre o conhecido acima do piso para o explorador (subir o teto 0,35 ou impor um mínimo à "novidade restante"). Esperado: perfis se separam e menos ociosidade. Não testado.
3. Emoção: teto 0,75 → cerca de 0,45. Esperado: ainda lidera, sem apagar a sede. Não testado.
4. Obra: modular o valor pelo perfil, ou baixar de 0,30. Não testado; mexer só depois do item 2.
5. Mais coisas perigosas nos dados, para o risco aparecer.

**Comportamento que falta no sistema**
- Teimoso insistir: a margem para largar o que faz (`SWITCH_MARGIN`) é igual para todos.
- Traços de presença e independência influenciando a decisão fora da sugestão.
- Clima e noite como motivo (abrigo na chuva, dormir à noite).

## O que o mapa não consegue julgar

Ele é uma foto, sem tempo passando. Não julga: repetir o mesmo ciclo; terminar ou abandonar projetos; teimoso insistir; culpar a presença (a suspeita não é modelada, a raiva do invisível é injetada igual para todos); necessidade dominando o dia; um fato contável por hora de jogo; caprichos por hora; ideias de projeto (não entram no mapa). Isso pede o simulador com tempo. Também vale lembrar: a cena do jogo ainda usa o roteador antigo, não este núcleo.

## Cenários

**Cobrem:** ilha completa em uma só praia; chegada, experiência, contratempo; abrigo começado e quase pronto; escassez e fartura.
**Nunca cobrem** (`coverage.csv`): amarrar, pendurar e colocar vasilha em obras (`knot_*`, `hang_*`, `lay_first`, `set_down`, `set_in` nunca são oferecidos); coletor, cama, varal, espantalho e enfeite em andamento; ideias de projeto; hábitos; mãos ocupadas; vontades pendentes; distância ou outro lugar; peça roubada de obra. No mundo `scarce` e `abundant` várias ações somem (esperado).

**Método proposto:**
1. **Por lacuna:** cada ação ou motivo que `coverage.csv` mostra ausente ganha um cenário mínimo.
2. **À mão:** poucos cenários que são "histórias" que você quer ver diferentes por perfil.
3. **Gerados e filtrados:** sortear muitos mundos de 8 a 15 coisas, medir a divisão de escolhas de cada um e guardar os mais diferentes dos que já temos.
4. **Extraídos do jogo** (sua ideia): ao ver uma cena estranha, salvar o estado e abri-lo no mapa. Já existe decodificação de estado salvo (`simulation_snapshot_bootstrap_decoder.gd`); falta o mapa aceitar essa entrada. Só vale para corridas que usem o núcleo de decisão.

**Próximos cenários, para você escolher**

| Cenário | Pergunta | Precisa de ferramenta nova? |
|---|---|---|
| coletor sem a vasilha | ele termina a obra quando tem sede? | não |
| varal começado | alcança `hang_*` | não |
| duas obras paradas | volta a qual? | pouco (dois registros) |
| peça do abrigo roubada pelo Gerald | raiva ou conserto? | pouco |
| só cogumelo vermelho para comer, com fome | o risco separa os perfis? | não |
| machucado e com fome | cauteloso × explorador | não |
| tudo conhecido, tudo calmo | tédio: o que sobra? | não |
| tempestade com abrigo pela metade | linha de base do achado 5 | não |
| mãos ocupadas | o que ele faz com o que segura? | sim |
| com uma ideia de enfeite | ele arrisca? | sim |
| com hábito formado | repete demais? | sim |

## Perguntas em aberto

1. Devemos corrigir a janela de 12 antes de qualquer calibração de peso?
2. O perfil deve aparecer já no mundo conhecido (curiosidade) ou principalmente por comportamentos novos (insistir, culpar, evitar)?
3. Emoção forte deve poder interromper sede urgente?
