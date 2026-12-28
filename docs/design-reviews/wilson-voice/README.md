# Wilson: falas de pensamento, língua inventada e custo

Status: **proposta, nada foi gerado**. Nenhum áudio e nenhum crédito gasto. Fonte: `lexico.txt`, `falas.txt`, `intencoes.txt`; este arquivo sai de `build.py`.

Cada linha tem o pensamento em português (vai ao lado do avatar), a fala que o Wilson diz e a intenção. A "tradução" é de sentido, não palavra por palavra.

## A língua

- **De onde vem:** parte das falas já gravadas e do plano de som (`mabo`, `tikela`, `noma`, `ti lu`, `ka nu`, `pelata`), então o áudio existente continua valendo.
- **Sons:** vogais a, e, i, o, u; consoantes principais p, b, t, k, m, n, l, r; s, d, w, h, y e G só em poucas palavras, nomes e interjeições.
- **Sílabas:** abertas (consoante + vogal). Nada de encontros consonantais, fora interjeições (`brr`, `arrgh`, `bleh`).
- **Tônica:** na penúltima sílaba (ti-KE-la, MA-bo).
- **Por que soa bem:** muita vogal, muito m/n/l, palavras de 1 a 3 sílabas e repetição.
- **Sufixos:** `-lu` pequeno ou querido (`mabolu`, `bibilu`); `-ta` grande ou forte (`mabota`).
- **Repetir** intensifica (`lomi lomi`, `mo mo`). `ka` antes nega. `ke` no fim pergunta. `nu` no fim dá ênfase. `ru` liga duas ideias.
- **Ordem:** quem, o quê, ação (`Mi ti mabo kopa`), com folga: a melodia vale mais que a gramática.
- **Para o ElevenLabs:** a voz pode puxar para o inglês (`me`, `no`, `to`). Teste 10 falas antes do lote; se sair torto, escreva a sílaba com hífen.

## Mini dicionário (85 palavras)

Origem: ✔ já está nas falas aprovadas, + nova.

| palavra | sentido | origem |
|---|---|---|
| `mabo` | coisa, isso aí | ✔ |
| `mabolu` | coisinha (mabo + -lu) | ✔ |
| `noma` | então, mas | ✔ |
| `nomaru` | e aí, depois | ✔ |
| `ru` | e, de (ligação) | ✔ |
| `ti` | isso, aqui | ✔ |
| `lu` | pequeno, querido; "ti lu" = deixa eu ver | ✔ |
| `tikela` | deu certo, que bom, achei | ✔ |
| `tikanu` | que estranho | ✔ |
| `tipa` | pronto, resolvido ("ru tipa" = e pronto) | ✔ |
| `ka` | não | ✔ |
| `nu` | mesmo, nem (ênfase); "ka nu" = nem pensar | ✔ |
| `pelata` | droga, porcaria | ✔ |
| `pelu` | quebrou, caiu, perdi | ✔ |
| `lomi` | calma, gostoso, tá bom | ✔ |
| `ketiba` | como assim? por quê? | ✔ |
| `ke` | o quê? (pergunta, no fim da frase) | ✔ |
| `baru` | viva!, grande | ✔ |
| `baruke` | que é isso tudo?! | ✔ |
| `peru` | talvez, será | ✔ |
| `mi` | eu, meu | + |
| `ni` | você, teu | + |
| `sa` | aquilo, lá | + |
| `mo` | mais; "mo mo" = muito | + |
| `mopo` | de novo | + |
| `na` | agora, já | + |
| `aya` | sim | + |
| `mika` | um pouco, quase | + |
| `kopa` | pegar, segurar | + |
| `muni` | comer, comida | + |
| `wami` | água | + |
| `lupa` | beber | + |
| `nana` | dormir, descansar | + |
| `moa` | cansado | + |
| `pako` | bater, golpear | + |
| `tumi` | sacudir, chacoalhar | + |
| `miru` | ver, olhar | + |
| `bini` | abrir | + |
| `boto` | dentro | + |
| `sumo` | cheirar | + |
| `lami` | lamber | + |
| `toka` | jogar, chutar | + |
| `mako` | fazer, construir | + |
| `tela` | guardar | + |
| `pari` | procurar | + |
| `wapa` | ir, andar | + |
| `rapi` | correr | + |
| `kanta` | cantar | + |
| `muri` | pensar | + |
| `lena` | lembrar | + |
| `nira` | querer | + |
| `pima` | gostar | + |
| `buru` | medo | + |
| `raka` | raiva | + |
| `tiki` | feliz | + |
| `umu` | triste | + |
| `lili` | bonito | + |
| `popi` | novo, surpresa | + |
| `sonu` | sozinho | + |
| `rolo` | longe | + |
| `nene` | perto | + |
| `bubu` | barriga | + |
| `kapi` | cabeça | + |
| `mani` | mão | + |
| `paki` | pé | + |
| `bibi` | amigo | + |
| `momo` | mar | + |
| `tiri` | chuva | + |
| `rana` | sol | + |
| `muna` | noite | + |
| `sia` | dia | + |
| `nulu` | céu | + |
| `ramu` | árvore, palmeira | + |
| `koko` | coco | + |
| `piku` | peixe | + |
| `rako` | caranguejo | + |
| `kiki` | pássaro, gaivota | + |
| `tomo` | pedra | + |
| `boko` | madeira | + |
| `lira` | corda, cipó | + |
| `hopo` | casa, abrigo | + |
| `nabu` | navio | + |
| `ilu` | ilha | + |
| `piro` | fogo | + |
| `Geru` | Gerald (nome) | + |

## Falas por emoção (as 45 caras)

### Neutro · `neutral` · tag `[calm]`

| intenção | pensamento | fala |
|---|---|---|
| olhar em volta | O que tem de novo hoje? | Ke popi na sia ti? |
| rotina | Mais um dia na ilha. | Mo mi sia ti ilu. |
| plano | Primeiro eu vejo, depois eu faço. | Mi miru na, nomaru mi mako. |
| mar | O mar está calmo hoje. | Momo lomi na sia. |
| vazio | Hum... nada por aqui. | Hmm... ka mabo ti. |
| ideia | Talvez eu vá por ali. | Peru mi wapa sa. |
| lembrança | Onde eu deixei aquilo? | Mi tela sa mabo ke? |
| amigo | O Geru anda sumido. | Geru ka nene na. |

### Contente · `happy` · tag `[cheerful]`

| intenção | pensamento | fala |
|---|---|---|
| bom dia | Bom dia, ilha! | Tiki sia, ilu! |
| andar | Que dia bonito pra andar. | Lili sia, noma mi wapa. |
| cantar | Vou cantar um pouquinho. | Mi kanta mikalu. |
| amigo | Oi, amiguinho! | Oh, bibilu! |
| gratidão | Até que aqui não é ruim. | Noma ti ilu ka pelata. |
| plano | Hoje eu consigo! | Na sia mi tikela! |
| sol | Que sol gostoso. | Lomi rana lomi. |

### Desanimado · `low` · tag `[downcast]`

| intenção | pensamento | fala |
|---|---|---|
| peso | Hoje não tô pra nada. | Na sia ka, ka nu. |
| corpo | As pernas estão pesadas. | Mi paki mo mo moa. |
| resignação | Tá... vamos indo. | Lomi... mi wapa. |
| dúvida | Pra quê, mesmo? | Ketiba ru ke? |
| solidão | Ninguém pra conversar. | Ka bibi, mi sonu. |
| consolo | Amanhã melhora. | Nomaru tikela, peru. |

### Alegria · `joy` · tag `[excited]`

| intenção | pensamento | fala |
|---|---|---|
| conquista | Consegui! Consegui! | Tikela! Tikela! |
| achado | Olha o que eu achei! | Miru, mi kopa mabo! |
| comemorar | Eu sou um gênio! | Mi baru ru kapi! |
| partilhar | Gerald, você viu isso?! | Geru, ni miru ti ke?! |
| antecipar | Hoje vai ter festa! | Na muna baru kanta! |
| sorte | A maré me trouxe um presente! | Momo ru toka mi popi mabo! |
| comida | Coco! Muito coco! | Koko! Mo mo koko! |
| dançar | Ninguém me segura! | Ka mabo kopa mi! |

### Alegria leve · `joy_soft` · tag `[happily]`

| intenção | pensamento | fala |
|---|---|---|
| pequeno sucesso | Olha, deu certo. | Noma, ti tikela. |
| agrado | Gostei disso. | Mi pima ti. |
| companhia | Bom te ver, amiguinho. | Tiki miru ni, bibilu. |
| memória | Lembrei de uma coisa boa. | Mi lena tiki mabolu. |

### Alegria máxima · `joy_strong` · tag `[ecstatic, laughing]`

| intenção | pensamento | fala |
|---|---|---|
| explosão | Consegui! Eu consegui mesmo! | Tikela! Mi tikela, tikela nu! |
| grito | Uhuuu! Melhor dia da ilha! | Wee hoo! Baru sia ti ilu! |
| incrédulo | Não acredito! Funcionou! | Ka nu muri! Ti tikela! |
| dança | Olha meus pés dançando! | Miru mi paki ru kanta! |

### Surpresa · `surprise` · tag `[surprised]`

| intenção | pensamento | fala |
|---|---|---|
| susto bom | Opa! De onde veio isso? | Oh! Ti mabo wapa ke? |
| barulho | Que barulho foi esse? | Ketiba pako sa ke? |
| mudança | Isso não estava aqui! | Ti mabo ka ti nu! |
| sumiço | Ué, cadê a coisa? | Ha? Mabo na ke? |
| visita | Uma gaivota! Agora? | Kiki, kiki! Na nu ke? |
| reação | Essa eu não esperava. | Ti mi ka muri nu. |

### Surpresa leve · `surprise_soft` · tag `[mildly surprised]`

| intenção | pensamento | fala |
|---|---|---|
| notar | Ué, que é isso? | Ha, ti mabo ke? |
| olhar | Olha só... | Miru nu... |
| curioso | Isso é novo. | Ti mabo popi. |

### Surpresa forte · `surprise_strong` · tag `[shocked, gasps]`

| intenção | pensamento | fala |
|---|---|---|
| choque | Pelas barbas do coqueiro! | Baruke ru ramu koko! |
| queda | Caiu do céu?! Do céu! | Nulu toka?! Nulu nu! |
| navio | Um navio?! Um navio! | Nabu?! Ti nabu nu! |
| grito | Não pode ser! Não pode! | Ka nu baru! Ka nu nu! |

### Encanto · `wonder` · tag `[amazed]`

| intenção | pensamento | fala |
|---|---|---|
| descoberta | Então é assim que funciona! | Noma ti mako tikela! |
| beleza | Que coisa mais linda. | Ti mabo mo lili. |
| céu | Olha quantas estrelas. | Miru nulu mo mo lu. |
| mistério | O que será que isso guarda? | Ti mabo boto tela ke? |
| brilho | Tá brilhando pra mim. | Rana lu boto mi. |
| mar | O mar não acaba nunca. | Momo rolo, ka tipa. |
| pequeno | Que bichinho esperto. | Lili rako lu tikela. |

### Calma · `serenity` · tag `[softly, content]`

| intenção | pensamento | fala |
|---|---|---|
| descanso | Aqui tá tão bom. | Ti lomi, lomi nu. |
| mar | Só eu e as ondas. | Mi ru momo lomi. |
| noite | A noite está quietinha. | Muna lomi mikalu. |
| sombra | Sombra, brisa e nada mais. | Ramu lomi ru ka mo mabo. |
| gratidão | Dá pra viver assim. | Mi nana ti, tikela. |
| fogo | O fogo faz companhia. | Piro lu bibi mi. |

### Medo · `fear` · tag `[scared]`

| intenção | pensamento | fala |
|---|---|---|
| alerta | Tem alguma coisa ali... | Ti mabo nene sa... |
| fuga | Melhor sair daqui! | Mi rapi na rolo! |
| noite | Tá escuro demais. | Muna mo mo pelata. |
| trovão | Não gostei desse trovão. | Mi ka pima tiri pako. |
| pedido | Fica longe de mim! | Ni wapa rolo mi! |
| coragem | Calma, Wilson. Calma. | Lomi, Wilson. Lomi. |

### Receio · `fear_soft` · tag `[nervous]`

| intenção | pensamento | fala |
|---|---|---|
| dúvida | Será que é seguro? | Peru ti lomi ke? |
| hesitar | Vai você primeiro, Gerald. | Ni wapa na nu, Geru. |
| ouvir | Ouviu isso? | Ni miru ti ke? |

### Pavor · `fear_strong` · tag `[terrified, screaming]`

| intenção | pensamento | fala |
|---|---|---|
| pânico | Socorro! Socorro! | Ka nu! Ka nu! |
| correr | Corre, Wilson, corre! | Rapi, Wilson, rapi! |
| tempestade | O céu vai cair na minha cabeça! | Nulu baru pelu mi kapi! |
| esconder | Não me viu! Não me viu! | Ka miru mi! Ka miru! |

### Raiva · `anger` · tag `[angry]`

| intenção | pensamento | fala |
|---|---|---|
| roubo | Ei! Isso é meu! | Ha! Ti mabo mi! |
| bronca | Larga já, seu caranguejo! | Toka na, ni rako pelata! |
| injustiça | De novo não! | Mopo ka nu! |
| ameaça | Você me paga, gaivota! | Mi pako ni, kiki raka! |
| objeto | Coisa teimosa! | Mabo pelata nu! |
| chega | Agora chega! | Na tipa nu! |

### Irritação · `anger_soft` · tag `[annoyed]`

| intenção | pensamento | fala |
|---|---|---|
| resmungo | Ah, para com isso. | Ha, ka ti mopo. |
| pedra | Pedra no caminho de novo. | Tomo ti paki mopo. |
| barulho | Dá pra fazer silêncio? | Ni lomi mika ke? |

### Fúria · `anger_strong` · tag `[furious, shouting]`

| intenção | pensamento | fala |
|---|---|---|
| explosão | Chega dessa porcaria toda! | Tipa nu ti pelata baru! |
| céu | Qual é a sua, céu?! | Ketiba ni ke, nulu?! |
| quebrar | Eu vou jogar tudo no mar! | Mi toka mabo mo momo! |
| grito | Aaargh! Não! Não! Não! | Arrgh! Ka nu! Ka nu! Ka nu! |

### Frustração · `frustration` · tag `[frustrated, groans]`

| intenção | pensamento | fala |
|---|---|---|
| falha | Quase! Foi quase! | Mika! Ti mika! |
| repetir | Três vezes e nada. | Mopo, mopo, ka mabo. |
| desabar | Desmontou tudo outra vez. | Mi mako mabo pelu mopo. |
| ferramenta | Não dá com a mão. | Ka tikela ru mani. |
| desistir | Deixa pra lá. | Lomi... toka ti. |
| pensar | Tem que ter outro jeito. | Peru popi mako nira. |
| nó | Esse nó não fica! | Ti lira ka tela nu! |

### Tristeza · `sadness` · tag `[sad, sighs]`

| intenção | pensamento | fala |
|---|---|---|
| perda | Quebrou... eu gostava dele. | Pelu... mi pima ti lu. |
| solidão | Ninguém vem me buscar. | Ka nabu wapa mi. |
| chuva | Até o céu tá triste. | Nulu lu umu na. |
| amigo | Cadê você, amiguinho? | Ni na ke, bibilu? |
| cansaço | Não sei se eu aguento. | Mi ka muri, peru. |
| quietude | Só quero ficar quieto. | Mi nira nana lomi. |

### Melancolia · `sadness_soft` · tag `[wistful, quiet]`

| intenção | pensamento | fala |
|---|---|---|
| suspiro | Que pena... | Umu lu... |
| objeto | Ele era tão bonitinho. | Ti mabo lili mika. |
| tarde | O dia já vai embora. | Sia na wapa rolo. |

### Choro · `sadness_strong` · tag `[crying]`

| intenção | pensamento | fala |
|---|---|---|
| desabafo | Eu quero ir pra casa! | Mi nira wapa hopo! |
| perda | Tudo que eu fiz se foi! | Mi mako mabo ti pelu! |
| só | Não me deixa sozinho! | Ka toka mi sonu! |

### Saudade · `longing` · tag `[wistful, sighs]`

| intenção | pensamento | fala |
|---|---|---|
| casa | Lá em casa tinha café. | Mi hopo sa lupa lomi. |
| gente | Saudade de gente falando. | Mi lena bibi ru kanta. |
| horizonte | Um dia passa um navio. | Sia nomaru nabu wapa. |
| comida | Que saudade de pão quentinho. | Mi nira muni piro lu lomi. |
| música | Como era aquela música? | Sa kanta lena ketiba? |
| mar | Será que alguém me procura? | Peru bibi pari mi ke? |

### Gosto · `delight` · tag `[delighted]`

| intenção | pensamento | fala |
|---|---|---|
| comida | Que delícia! | Lomi muni! |
| água | Água fresquinha! | Wami mo lomi! |
| cheiro | Que cheiro bom! | Lomi sumo! |
| textura | Macio que só. | Lomi, lomi lu. |
| repetir | Quero mais um. | Mi nira mo lu. |

### Orgulho · `pride` · tag `[proud]`

| intenção | pensamento | fala |
|---|---|---|
| obra | Olha o que eu fiz! | Miru, mi mako ti! |
| abrigo | Isso sim é uma casa. | Ti nu ru baru hopo. |
| exibir | Pode olhar, Gerald. | Miru nu, miru, Geru. |
| habilidade | Sou bom nisso, né? | Tikela mi, ke? |
| troféu | Vai ficar na minha coleção. | Ti mabo tela mi hopo. |
| melhoria | Ficou melhor que o outro. | Ti mo lili ru sa mabo. |

### Dor · `pain` · tag `[in pain]`

| intenção | pensamento | fala |
|---|---|---|
| pancada | Ai! Minha cabeça! | Au! Mi kapi! |
| dedo | Meu dedinho do pé! | Au! Mi paki lu! |
| pinça | Larga, larga, caranguejo! | Toka, toka, rako pelata! |
| queda | Essa doeu de verdade. | Ti pako baru pelata nu. |
| fogo | Quente! Quente! | Piro! Piro! |

### Enjoo · `sickness` · tag `[nauseous, groaning]`

| intenção | pensamento | fala |
|---|---|---|
| comeu mal | Isso não caiu bem. | Ti muni ka tikela. |
| barriga | Minha barriga está virando. | Mi bubu tumi mo mo. |
| arrependimento | Nunca mais como isso. | Ka nu muni ti mopo. |
| pedido | Preciso deitar um pouco. | Mi nira nana mika lu. |

### Nojo · `disgust` · tag `[disgusted]`

| intenção | pensamento | fala |
|---|---|---|
| gosto | Eca! Que gosto é esse? | Bleh! Ti muni ketiba? |
| cheiro | Isso aqui fede. | Ti sumo pelata. |
| podre | Tá podre, podre. | Pelata, pelata nu. |
| recusa | Nem pensar em comer isso. | Ka nu, ka muni ti pelata. |
| gosma | Grudou na minha mão! | Ti mabo tela mi mani! |

### Graça · `amusement` · tag `[chuckling]`

| intenção | pensamento | fala |
|---|---|---|
| bicho | Olha o jeito dele andar! | Miru ti rako ru wapa! |
| piada | Essa foi boa, Gerald. | Ti tikela nu, Geru. |
| ironia | Claro, caiu em mim. | Aya, pelu mi kapi. |
| próprio | Eu pareço um bobo. | Mi mako mi lu kiki. |
| riso | Ha! De novo, de novo! | Ha! Mopo, mopo nu! |

### Alívio · `relief` · tag `[relieved, exhales]`

| intenção | pensamento | fala |
|---|---|---|
| susto | Era só um coco. | Haa... koko lu nu. |
| achado | Ufa, tá aqui. | Haa, ti ti nu. |
| chuva | A chuva parou, enfim. | Tiri tipa, rana mopo. |
| obra | Aguentou firme. | Mi hopo tela. |
| corpo | Agora sim, melhorei. | Na nu, mi lomi mopo. |

### Vergonha · `embarrassment` · tag `[embarrassed]`

| intenção | pensamento | fala |
|---|---|---|
| queda | Ninguém viu, né? | Ka bibi miru, ke? |
| erro | Era pra ser assim mesmo. | Mi nira mako ti nu, aya. |
| flagra | Para de me olhar, Gerald. | Ka miru mi mo, Geru. |
| bobagem | Eu falando com um coco... | Mi kanta ru koko lu... |

### Confusão · `confused` · tag `[confused]`

| intenção | pensamento | fala |
|---|---|---|
| não entender | Ué, não entendi nada. | Ha? Mi ka muri mabo. |
| duas vias | Isso entra onde? | Ti boto wapa ke? |
| mapa | Esse mapa tá de cabeça pra baixo? | Ti mabo kapi paki paki ke? |
| memória | O que eu ia fazer mesmo? | Mi nira mako ke nu? |

### Pensando · `thinking` · tag `[thoughtful, mumbling]`

| intenção | pensamento | fala |
|---|---|---|
| hipótese | Se eu juntar isso com aquilo... | Peru mi kopa ti ru sa... |
| avaliar | Hmm, será que aguenta? | Hmm, peru tela ke? |
| lembrar | Já vi isso em algum lugar. | Mi miru ti mabo sa. |
| plano | Primeiro a madeira, depois a corda. | Na boko ru, nomaru lira. |
| contar | Um, dois... quantos faltam? | Mabo, mabo... mo mabo ke? |

### Concentrado · `focused` · tag `[focused, whispering]`

| intenção | pensamento | fala |
|---|---|---|
| cuidado | Devagar... devagarinho... | Lomi... lomi lomi lu... |
| nó | Passa por baixo e puxa. | Lira wapa boto, kopa. |
| equilíbrio | Não mexe, não mexe... | Ka tumi, ka tumi... |
| quase | Mais um pouquinho só. | Mo mika mika lu. |

### Desconfiado · `suspicious` · tag `[suspicious, low voice]`

| intenção | pensamento | fala |
|---|---|---|
| acusar | Foi você, não foi? | Ti ni nu, aya ke? |
| sumiço | Alguém andou mexendo aqui. | Bibi ka bibi kopa ti. |
| gaivota | Tô de olho em você, gaivota. | Mi miru ni nu, kiki. |
| cheiro | Isso tá me cheirando mal. | Ti sumo ka tikela. |

### Travessura · `mischief` · tag `[mischievous]`

| intenção | pensamento | fala |
|---|---|---|
| esconder | Ele nem vai perceber. | Geru ka muri miru. |
| pegar | Só vou pegar emprestado. | Mi kopa lu, nomaru tela. |
| susto | Vou assustar aquele bicho. | Mi mako buru sa rako. |
| riso | Hehe... boa ideia. | Hehe... tikela muri. |

### Piscadela · `wink` · tag `[playful, winking]`

| intenção | pensamento | fala |
|---|---|---|
| cumplicidade | Fica entre nós. | Mi ru ni, lomi. |
| exibir | Viu? Fácil. | Miru? Tikela. |
| charme | De nada, viu? | Aya, bibilu. |

### Brincalhão · `playful` · tag `[playful, laughing]`

| intenção | pensamento | fala |
|---|---|---|
| convite | Quer brincar comigo? | Ni nira toka ru mi? |
| desafio | Duvido você me pegar! | Ni ka kopa mi paki! |
| bola | Lá vai, pega! | Mi toka, kopa! |
| chapéu | Olha meu chapéu novo! | Miru mi popi kapi! |

### Esforço · `effort` · tag `[straining, grunting]`

| intenção | pensamento | fala |
|---|---|---|
| peso | Que coisa pesada! | Mabota pelata! |
| puxar | Vem... vem... vem! | Wapa... wapa... hup! |
| golpe | Abre, sua teimosa! | Bini, ni mabo raka! |
| empurrar | Só mais um empurrão! | Mo mabo pako lu! |

### Decidido · `determined` · tag `[determined]`

| intenção | pensamento | fala |
|---|---|---|
| tentar | Dessa vez vai. | Na mopo tikela. |
| desafio | Você não me vence, coco. | Ni ka pako mi, koko. |
| obra | Vou terminar isso hoje. | Mi mako tipa na sia. |
| persistir | Não saio daqui sem abrir. | Mi ka wapa ka bini ti. |

### Entediado · `bored` · tag `[bored, flat]`

| intenção | pensamento | fala |
|---|---|---|
| nada | Não tem nada pra fazer. | Ka mabo mako, ka nu. |
| contar | Já contei todas as pedras. | Mi muri tomo mo mo lu. |
| chamar | Gerald, faz alguma coisa. | Geru, ni mako mabo lu. |
| suspiro | Que tédio... | Moa mabo... |

### Cansado · `tired` · tag `[tired, sighs]`

| intenção | pensamento | fala |
|---|---|---|
| corpo | Minhas costas não aguentam. | Mi moa, moa mo mo moa. |
| parar | Chega por hoje. | Tipa na sia. |
| sentar | Só um minutinho sentado. | Mi nana mika mikalu. |
| carregar | Cada tronco pesa mais. | Boko mo mabota mopo. |

### Bocejo · `yawn` · tag `[yawns]`

| intenção | pensamento | fala |
|---|---|---|
| sono | Que sono... que sono... | Haa... nana... nana... |
| noite | Já escureceu? | Na muna ke? |
| cama | Cadê minha cama? | Mi hopo lu ke? |

### Dormindo · `asleep` · tag `[sleepy mumbling]`

| intenção | pensamento | fala |
|---|---|---|
| sonho bom | Mais um pedaço de bolo... | Mo muni lomi lu... |
| sonho bicho | Sai, caranguejo... é meu... | Wapa, rako... ti mi... |
| sonho navio | Ei, navio... me espera... | Nabu... ni kopa mi... |
| ronco | Zzz... coco... zzz... | Mm... koko... mm... |

### Mastigando · `chewing` · tag `[mouth full, chewing]`

| intenção | pensamento | fala |
|---|---|---|
| aprovar | Hum, tá bom isso. | Mm, ti muni lomi. |
| oferecer | Quer um pedaço? | Ni nira muni ke? |
| julgar | Um pouco duro. | Mika tomo lu. |
| repetir | Nham, mais um. | Mm, mm, mo lu. |

### Tímido · `shy` · tag `[shy, soft]`

| intenção | pensamento | fala |
|---|---|---|
| elogio | Ah, para, não foi nada. | Ha, ka, ka mabo nu. |
| apresentar | Oi... eu sou o Wilson. | Oh... mi nu Wilson. |
| presente | Isso é... pra você. | Ti mabo... ru ni. |

## Falas de intenção e interação

### Descobrir o que é · `discover` · tag `[curious]`

| ícone | intenção | pensamento | fala |
|---|---|---|---|
| <img src="../../../assets/icons/thought/find_out.svg" width="28" alt="find_out"> | ver de longe | O que é aquilo? | Sa mabo ke? |
| <img src="../../../assets/icons/thought/look.svg" width="28" alt="look"> | chegar perto | Vou olhar de perto. | Mi miru nene nu. |
| <img src="../../../assets/icons/thought/talk.svg" width="28" alt="talk"> | primeiro contato | E você, quem é? | Noma ni, ni ke? |
| <img src="../../../assets/icons/thought/sea.svg" width="28" alt="sea"> | origem | De onde isso veio? | Ti mabo wapa ke? |
| <img src="../../../assets/icons/thought/unknown.svg" width="28" alt="unknown"> | função | Pra que será que serve? | Peru ti mako ke? |
| <img src="../../../assets/icons/thought/similar.svg" width="28" alt="similar"> | comparar | Parece aquela outra coisa. | Ti mabo nu sa mabo. |
| <img src="../../../assets/icons/thought/doubt.svg" width="28" alt="doubt"> | perigo | Será que morde? | Peru muni mi ke? |
| <img src="../../../assets/icons/thought/sea.svg" width="28" alt="sea"> | achado na praia | A maré deixou um presente. | Momo tela popi mabolu. |

### Sacudir · `shake` · tag `[curious]`

| ícone | intenção | pensamento | fala |
|---|---|---|---|
| <img src="../../../assets/icons/thought/tap.svg" width="28" alt="tap"> | hipótese | E se chacoalhar? | Noma mi tumi ke? |
| <img src="../../../assets/icons/thought/wonder.svg" width="28" alt="wonder"> | escutar | Tem barulho aí dentro. | Ti boto pako lu. |
| <img src="../../../assets/icons/thought/tap.svg" width="28" alt="tap"> | mais forte | Vou sacudir com força. | Mi tumi mo mo nu. |
| <img src="../../../assets/icons/thought/empty.svg" width="28" alt="empty"> | nada | Não faz barulho nenhum. | Ka pako, ka mabo nu. |

### Olhar dentro · `inside` · tag `[curious]`

| ícone | intenção | pensamento | fala |
|---|---|---|---|
| <img src="../../../assets/icons/thought/look_round.svg" width="28" alt="look_round"> | pergunta | O que tem dentro? | Boto mabo ke? |
| <img src="../../../assets/icons/thought/open.svg" width="28" alt="open"> | abrir | Como é que abre isso? | Ketiba bini ti ke? |
| <img src="../../../assets/icons/thought/open.svg" width="28" alt="open"> | tentar | Vou tentar abrir. | Mi peru bini ti. |
| <img src="../../../assets/icons/thought/empty.svg" width="28" alt="empty"> | vazio | Ah, está vazio. | Ha, boto ka mabo. |
| <img src="../../../assets/icons/thought/wonder.svg" width="28" alt="wonder"> | prêmio | Tem coisa boa aqui! | Boto tikela mabo! |

### Bater, golpear · `strike` · tag `[determined]`

| ícone | intenção | pensamento | fala |
|---|---|---|---|
| <img src="../../../assets/icons/thought/tap.svg" width="28" alt="tap"> | leve | Toc, toc... tem alguém? | Toc, toc... bibi ke? |
| <img src="../../../assets/icons/thought/break.svg" width="28" alt="break"> | pedra | Com uma pedra deve ir. | Ru tomo, peru tikela. |
| <img src="../../../assets/icons/thought/break.svg" width="28" alt="break"> | forte | Toma essa! | Kopa ti pako! |
| <img src="../../../assets/icons/thought/broken.svg" width="28" alt="broken"> | rachou | Rachou! Rachou! | Pelu! Bini, bini! |
| <img src="../../../assets/icons/thought/doubt.svg" width="28" alt="doubt"> | errou | Passou longe... | Pako rolo... |

### Cheirar e provar · `smell` · tag `[curious, sniffing]`

| ícone | intenção | pensamento | fala |
|---|---|---|---|
| <img src="../../../assets/icons/thought/find_out.svg" width="28" alt="find_out"> | cheirar | Que cheiro é esse? | Ti sumo ke nu? |
| <img src="../../../assets/icons/thought/eat.svg" width="28" alt="eat"> | lamber | Só uma lambidinha. | Mika lami lu nu. |
| <img src="../../../assets/icons/thought/sea.svg" width="28" alt="sea"> | salgado | Salgado... muito salgado. | Momo... mo mo momo. |
| <img src="../../../assets/icons/thought/food.svg" width="28" alt="food"> | aprovar | Pode comer, eu acho. | Peru muni, mi muri. |
| <img src="../../../assets/icons/thought/doubt.svg" width="28" alt="doubt"> | recusar | Melhor não arriscar. | Ka lami, lomi nu. |

### Fome e comida · `food` · tag `[hopeful]`

| ícone | intenção | pensamento | fala |
|---|---|---|---|
| <img src="../../../assets/icons/thought/hunger.svg" width="28" alt="hunger"> | fome | Minha barriga roncou. | Mi bubu kanta baru. |
| <img src="../../../assets/icons/thought/search.svg" width="28" alt="search"> | procurar | Cadê o coco maduro? | Tikela koko na ke? |
| <img src="../../../assets/icons/thought/sky.svg" width="28" alt="sky"> | alto | Tá lá em cima... | Ti nulu ramu... |
| <img src="../../../assets/icons/thought/food.svg" width="28" alt="food"> | derrubar | Cai, coquinho, cai! | Pelu, kokolu, pelu! |
| <img src="../../../assets/icons/thought/eat.svg" width="28" alt="eat"> | comer | Agora eu como. | Na mi muni nu. |
| <img src="../../../assets/icons/thought/store.svg" width="28" alt="store"> | guardar | Esse fica pra depois. | Ti mabo tela nomaru. |

### Sede e água · `drink` · tag `[thirsty]`

| ícone | intenção | pensamento | fala |
|---|---|---|---|
| <img src="../../../assets/icons/thought/thirst.svg" width="28" alt="thirst"> | sede | Que sede danada. | Mi nira mo wami. |
| <img src="../../../assets/icons/thought/find_out.svg" width="28" alt="find_out"> | nascente | Tem água ali! | Wami sa nu! |
| <img src="../../../assets/icons/thought/drink.svg" width="28" alt="drink"> | beber | Um golinho só. | Lupa mika lu. |
| <img src="../../../assets/icons/thought/store.svg" width="28" alt="store"> | chuva | Vou guardar a chuva. | Mi tela tiri wami. |

### Pegar e levar · `carry` · tag `[effort]`

| ícone | intenção | pensamento | fala |
|---|---|---|---|
| <img src="../../../assets/icons/thought/take.svg" width="28" alt="take"> | pegar | Vou levar isso. | Mi kopa ti mabo. |
| <img src="../../../assets/icons/thought/take.svg" width="28" alt="take"> | peso | Pesa mais do que parece. | Ti mabota, mi ka muri. |
| <img src="../../../assets/icons/thought/store.svg" width="28" alt="store"> | destino | Isso vai pra casa. | Ti wapa mi hopo. |
| <img src="../../../assets/icons/thought/put_down.svg" width="28" alt="put_down"> | largar | Fica aí um pouco. | Ni nana ti mika. |
| <img src="../../../assets/icons/thought/broken.svg" width="28" alt="broken"> | derrubar | Ops, escorregou! | Ha, ti pelu mani! |

### Construir · `build` · tag `[focused]`

| ícone | intenção | pensamento | fala |
|---|---|---|---|
| <img src="../../../assets/icons/thought/idea.svg" width="28" alt="idea"> | ideia | Tive uma ideia! | Mi muri popi! |
| <img src="../../../assets/icons/thought/search.svg" width="28" alt="search"> | material | Preciso de mais madeira. | Mi nira mo boko lu. |
| <img src="../../../assets/icons/thought/tie.svg" width="28" alt="tie"> | amarrar | Amarra aqui e aperta. | Lira ti, kopa nene. |
| <img src="../../../assets/icons/thought/cut.svg" width="28" alt="cut"> | cortar | Vou cortar este aqui. | Mi pako bini ti boko. |
| <img src="../../../assets/icons/thought/drape.svg" width="28" alt="drape"> | cobrir | Palha por cima, pronto. | Ramu nulu lu, ru tipa. |
| <img src="../../../assets/icons/thought/doubt.svg" width="28" alt="doubt"> | conferir | Será que fica de pé? | Peru tela paki ke? |
| <img src="../../../assets/icons/thought/build.svg" width="28" alt="build"> | pronto | Minha obra-prima! | Mi baru mako mabo! |

### Brincar · `play` · tag `[playful]`

| ícone | intenção | pensamento | fala |
|---|---|---|---|
| <img src="../../../assets/icons/thought/kick.svg" width="28" alt="kick"> | chutar | E se eu der um chute? | Noma mi toka paki ke? |
| <img src="../../../assets/icons/thought/balance.svg" width="28" alt="balance"> | equilibrar | Aposto que fica na cabeça. | Peru ti tela mi kapi. |
| <img src="../../../assets/icons/thought/drape.svg" width="28" alt="drape"> | vestir | Que tal este chapéu? | Ketiba mi popi kapi? |
| <img src="../../../assets/icons/thought/fun.svg" width="28" alt="fun"> | jogar | Lá vai longe! | Toka rolo nu! |
| <img src="../../../assets/icons/thought/dance.svg" width="28" alt="dance"> | dançar | Dança comigo! | Kanta ru mi! |
| <img src="../../../assets/icons/thought/chase.svg" width="28" alt="chase"> | perseguir | Volta aqui, seu danado! | Wapa ti, rako pelata! |

### Conversar · `talk` · tag `[friendly]`

| ícone | intenção | pensamento | fala |
|---|---|---|---|
| <img src="../../../assets/icons/thought/talk.svg" width="28" alt="talk"> | Gerald | E aí, Gerald, tudo bem? | Nomaru, Geru, tiki ke? |
| <img src="../../../assets/icons/thought/talk.svg" width="28" alt="talk"> | objeto | Você também veio do mar? | Ni wapa momo mopo ke? |
| <img src="../../../assets/icons/thought/fond.svg" width="28" alt="fond"> | segredo | Só você me entende. | Ni nu muri mi lu. |
| <img src="../../../assets/icons/thought/talk.svg" width="28" alt="talk"> | discussão | Não me olhe assim. | Ka miru mi ti. |
| <img src="../../../assets/icons/thought/fond.svg" width="28" alt="fond"> | despedida | Até amanhã, amiguinho. | Nomaru sia, bibilu. |

### Mar e horizonte · `sea` · tag `[wistful]`

| ícone | intenção | pensamento | fala |
|---|---|---|---|
| <img src="../../../assets/icons/thought/sea.svg" width="28" alt="sea"> | olhar | Vou olhar o mar um pouco. | Mi miru momo mika lu. |
| <img src="../../../assets/icons/thought/find_out.svg" width="28" alt="find_out"> | navio | Aquilo é um navio? | Sa mabo nabu ke? |
| <img src="../../../assets/icons/thought/sea.svg" width="28" alt="sea"> | chamar | Ei! Aqui! Estou aqui! | Ha! Ti! Mi ti nu! |
| <img src="../../../assets/icons/thought/sky.svg" width="28" alt="sky"> | desistir | Era só uma nuvem. | Nulu mabolu nu. |

### Tempo e noite · `weather` · tag `[reacting]`

| ícone | intenção | pensamento | fala |
|---|---|---|---|
| <img src="../../../assets/icons/thought/sky.svg" width="28" alt="sky"> | chuva chegando | Vem chuva aí. | Tiri wapa nene. |
| <img src="../../../assets/icons/thought/flee.svg" width="28" alt="flee"> | abrigar | Corre pro abrigo! | Rapi mo mi hopo! |
| <img src="../../../assets/icons/thought/sky.svg" width="28" alt="sky"> | frio | Brr, que friozinho. | Brr, muna mika lu. |
| <img src="../../../assets/icons/thought/sleep.svg" width="28" alt="sleep"> | noite | Hora de dormir. | Na muna, nana. |
| <img src="../../../assets/icons/thought/sky.svg" width="28" alt="sky"> | amanhecer | Lá vem o sol. | Rana wapa nu. |

### Explorar lugares · `places` · tag `[curious]`

| ícone | intenção | pensamento | fala |
|---|---|---|---|
| <img src="../../../assets/icons/thought/explore.svg" width="28" alt="explore"> | ir | Vou ver o que tem lá. | Mi wapa miru sa nu. |
| <img src="../../../assets/icons/thought/explore.svg" width="28" alt="explore"> | caverna | Essa gruta me chama. | Sa boto muna pari mi. |
| <img src="../../../assets/icons/thought/search.svg" width="28" alt="search"> | procurar | Deve ter algo por aqui. | Peru mabo nene ti. |
| <img src="../../../assets/icons/thought/stroll.svg" width="28" alt="stroll"> | voltar | Melhor voltar pra casa. | Mi wapa mopo mi hopo. |

## Custo estimado no ElevenLabs

Modelo `eleven_v4`, voz Ozzy (a aprovada). 284 falas, 8,954 caracteres com as tags. Taxa conferida em 2026-12-28 com `estimate_only` (sem gerar): 0,5 crédito por caractere, já com 50% de desconto do conector; sem o desconto, dobre.

| cenário | créditos | US$ aprox. | % do saldo |
|---|---|---|---|
| 1 tomada por fala | 4,477 | 0.90 | 16% |
| 2 tomadas (para escolher) | 8,954 | 1.79 | 32% |
| recomendado: 2 tomadas, 3 nas falas curtas | 9,161 | 1.83 | 32% |
| pior caso: 4 tomadas | 17,908 | 3.58 | 63% |

Saldo lido em 2026-12-28: 28,243 de 31.037 créditos (renova em 2027-01-23). O valor em US$ usa o preço por crédito que o próprio `estimate_only` devolveu.

Premissas e limites:
- Refazer uma fala custa de novo; não há semente no v4.
- Falas muito curtas saem instáveis, por isso 3 tomadas nelas.
- O desconto de 50% não tem fim anunciado, mas pode acabar.
- Não inclui as ondas 2 e 3 de sons já listadas (PR 287); os resmungos daquela lista se sobrepõem em parte a estas falas.
- Sugestão: gerar primeiro um piloto de 10 falas (cerca de 320 créditos com 2 tomadas) e ouvir antes do lote.

## Ícones

Usam os de `assets/icons/thought/`. Sacudir, cheirar e lamber não têm ícone próprio: aqui usam `tap`, `find_out` e `eat`.
