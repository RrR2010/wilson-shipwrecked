# Brief: Wilson (o protagonista)

Vale a seção 9 de [`MODELING_CONVENTIONS.md`](../MODELING_CONVENTIONS.md), com as exceções ditas aqui. Referência aprovada pelo operador: [`wilson_concept.webp`](../reference/wilson/wilson_concept.webp).

Este brief vai para dois modeladores, para comparar. Cada um entrega na própria pasta: Duet em `assets/_inbox/wilson_duet/` (branch `art/wilson-duet`), Muse em `assets/_inbox/wilson_muse/`.

## Quem é
Um náufrago que achava que era uma bola e acorda numa ilha. Está aprendendo sobre o mundo: curioso, estabanado, expressivo. A história para por aí, sem profissão nem passado fixos.

## Aparência
Como na referência: jovem magro, cabelo preto encaracolado e volumoso, sobrancelhas grossas, olhos grandes, mãos e pés grandes, camiseta listrada vermelha e creme de barra rasgada, lenço vermelho no pescoço, bermuda cáqui com bolsos, descalço.

- Altura 1,70 m até o alto da cabeça (o cabelo passa disso).
- Low-poly facetado, cores chapadas, **sem textura**: as listras são geometria.
- Até 9 materiais (exceção à regra de 4): pele, cabelo, vermelho, creme, cáqui, branco do olho, escuro, língua/boca, dente.
- Referência de 6 000 triângulos.

## Esqueleto
Malha com skin, pose T, olhando para +Z no GLB, até 4 influências por vértice. Ossos com os nomes do Mixamo, sem prefixo: `Hips`, `Spine`, `Spine1`, `Spine2`, `Neck`, `Head`, `LeftShoulder`, `LeftArm`, `LeftForeArm`, `LeftHand`, `LeftHandThumb1-3`, `LeftHandIndex1-3`, `LeftHandMiddle1-3` (os três dedos restantes juntos), `LeftUpLeg`, `LeftLeg`, `LeftFoot`, `LeftToeBase`, e os equivalentes `Right*`. O objetivo é reaproveitar animações do Mixamo por retargeting no Godot. Sem animação assada.

## Rosto
- Ossos filhos de `Head`: `LeftEye`, `RightEye`, `LeftLidUpper`, `RightLidUpper`, `LeftLidLower`, `RightLidLower`, `LeftBrow`, `RightBrow`, `Jaw`.
- Shape keys na boca: `mouth_open`, `mouth_smile`, `mouth_frown`, `mouth_o`.
- Precisa fazer as quatro caras da referência: alegre, assustado, enjoado, desconfiado. O tom esverdeado e as gotas são efeito da engine, não do modelo.

## Peças separadas
Cabelo, lenço, camiseta e bermuda são malhas próprias (mesmo esqueleto), para chapéu, roubo do lenço ou troca de roupa. O corpo sob elas fica fechado.

## Sockets (nós presos aos ossos)
`SOCKET_HAND_L`, `SOCKET_HAND_R`, `SOCKET_HEAD` (topo do cabelo), `SOCKET_MOUTH`.

## Entregas
GLB, `.blend`, o script e duas imagens: (1) frente, lado e costas em pose T ao lado das quatro expressões; (2) poses de teste feitas pelos ossos: andando, sentado no chão, agachado, braços para cima, bebendo. A segunda prova que a skin dobra bem em ombro, quadril, cotovelo e joelho. Relatório com o checklist: nomes dos ossos, triângulos, materiais, shape keys, sockets, o que não foi verificado.
