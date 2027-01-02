# Wilson: falas de pensamento, língua inventada e custo

Status: **proposta**. Fonte: `lexico.txt`, `falas.txt`, `intencoes.txt`, `expressao.txt`; este arquivo sai de `build.py`.

Como gerar e estender: [GERAR.md](GERAR.md).

Cada linha tem o pensamento em português (vai ao lado do avatar), a fala que vai para o ElevenLabs (com tags e sons), o grau e a intenção. A "tradução" é de sentido, não palavra por palavra.

## Graus

| grau | quando | no rosto |
|---|---|---|
| 1 leve | intensidade abaixo de 0,4 | cara `_soft`, quando existe |
| 2 médio | entre 0,4 e 0,8 | cara base |
| 3 forte | 0,8 ou mais | cara `_strong`, quando existe |

São os mesmos cortes das caras do PR 285 (`grades` em `content/wilson_look.json`).

## Tags e sons (ElevenLabs `eleven_v4`)

| o quê | como escrever | exemplos |
|---|---|---|
| tom (emoção) | `[tag]` antes da fala; vale até a próxima tag | `[curious]`, `[excited]`, `[angry]`, `[sad]`, `[nervous]`, `[tired]` |
| entrega | `[tag]` em palavras simples, sem hífen | `[whispers]`, `[shouting]`, `[softly]`, `[slowly]`, `[raspy]`, `[trembling voice]` |
| som sem palavra | `[tag]` no ponto da fala | `[laughs]`, `[laughs harder]`, `[chuckles]`, `[giggles]`, `[sighs]`, `[exhales]`, `[gasps]`, `[clears throat]`, `[crying]`, `[snorts]`, `[gulps]` |
| som escrito | como texto, sem colchetes | `Arrgh!`, `Uff...`, `Hnnng!`, `Haa...`, `Hmm...`, `Ops...` |
| pausa e ênfase | pontuação | `...`, `!`, MAIÚSCULA em uma palavra |

Os exemplos de tag vêm da [guia do v4](https://elevenlabs.io/docs/best-practices/prompting/eleven-v4) e da guia do conector. As tags são livres, mas o modelo pode ignorar uma ou tocá-la como efeito sonoro; `[groans]`, `[grunts]`, `[yawns]`, `[sniffs]`, `[snores]`, `[hums softly]` e `[mumbling]` e os sons escritos não têm garantia na guia: ouvir antes. **Tags contam como caracteres cobrados.**

## A língua

- **De onde vem:** parte das falas já gravadas e do plano de som (`mabo`, `tikela`, `noma`, `ka nu`, `pelata`), então o áudio existente continua valendo.
- **Sons:** vogais a, e, i, o, u; consoantes principais p, b, t, k, m, n, l, r; s, d, w, h, y e G só em poucas palavras, nomes e interjeições.
- **Sílabas:** abertas (consoante + vogal). Nada de encontros consonantais, fora interjeições (`brr`, `arrgh`, `bleh`).
- **Tônica:** na penúltima sílaba (ti-KE-la, MA-bo).
- **Por que soa bem:** muita vogal, muito m/n/l, palavras de 1 a 3 sílabas e repetição.
- **Um sentido por palavra.** Verbo e substantivo da mesma ideia dividem a palavra (`muni` é comer e comida); `mi` e `ni` antes de um nome indicam posse; palavras juntas somam os sentidos (`toka paki`, chutar).
- **Sufixos:** `-lu` pequeno ou querido (`mabolu`, `bibilu`); `-ta` grande ou forte (`mabota`).
- **Repetir** intensifica (`lomi lomi`, `mo mo`). `ka` antes nega. `ke` no fim pergunta. `nu` no fim dá ênfase. `ru` é "e".
- **Para o ElevenLabs:** a voz pode puxar para o inglês (`me`, `no`, `to`). Se sair torto, escrever a sílaba com hífen.

## Mini dicionário (106 palavras)

Origem: ✔ já está nas falas aprovadas, + nova.

| palavra | sentido | origem |
|---|---|---|
| `mabo` | coisa | ✔ |
| `mabolu` | coisinha | ✔ |
| `noma` | então | ✔ |
| `nomaru` | depois | ✔ |
| `ru` | e | ✔ |
| `ti` | isso | ✔ |
| `lu` | pequeno | ✔ |
| `tikela` | bom | ✔ |
| `tikanu` | estranho | ✔ |
| `tipa` | pronto | ✔ |
| `ka` | não | ✔ |
| `nu` | mesmo | ✔ |
| `pelata` | ruim | ✔ |
| `pelu` | cair | ✔ |
| `lomi` | calmo | ✔ |
| `ketiba` | por quê | ✔ |
| `ke` | o quê (pergunta) | ✔ |
| `baru` | grande | ✔ |
| `baruke` | que enorme (baru + ke) | ✔ |
| `peru` | talvez | ✔ |
| `mi` | eu | + |
| `ni` | você | + |
| `sa` | aquilo | + |
| `mo` | mais | + |
| `mopo` | de novo | + |
| `na` | agora | + |
| `aya` | sim | + |
| `mika` | um pouco | + |
| `kopa` | pegar | + |
| `muni` | comer | + |
| `wami` | água | + |
| `lupa` | beber | + |
| `nana` | dormir | + |
| `moa` | cansado | + |
| `pako` | bater | + |
| `tumi` | mexer | + |
| `miru` | ver | + |
| `bini` | abrir | + |
| `boto` | dentro | + |
| `sumo` | cheirar | + |
| `lami` | lamber | + |
| `toka` | jogar | + |
| `mako` | fazer | + |
| `tela` | guardar | + |
| `pari` | procurar | + |
| `wapa` | ir | + |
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
| `popi` | novo | + |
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
| `ramu` | árvore | + |
| `koko` | coco | + |
| `piku` | peixe | + |
| `rako` | caranguejo | + |
| `kiki` | pássaro | + |
| `tomo` | pedra | + |
| `boko` | madeira | + |
| `lira` | corda | + |
| `hopo` | casa | + |
| `nabu` | navio | + |
| `ilu` | ilha | + |
| `piro` | fogo | + |
| `Geru` | Gerald (nome) | + |
| `dapi` | conseguir | + |
| `koti` | achar | + |
| `bena` | vir | + |
| `nami` | gostoso | + |
| `ina` | aqui | + |
| `sana` | ali | + |
| `taka` | quebrar | + |
| `nupi` | sumir | + |
| `kana` | como | + |
| `roku` | entender | + |
| `kuta` | contar | + |
| `tala` | falar | + |
| `tapu` | chapéu | + |
| `bumu` | barulho | + |
| `kili` | grudar | + |
| `moka` | ficar | + |
| `sapi` | salgado | + |
| `poli` | brincar | + |
| `lani` | ouvir | + |
| `kata` | cortar | + |
| `lalo` | dançar | + |

## Falas por emoção (as 45 caras)

### Neutro · `neutral`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | plano | Primeiro eu vejo, depois eu faço. | [softly] Mi miru na, nomaru mi mako. |
| 1 | mar | O mar está calmo hoje. | [softly] [sighs] Momo lomi na sia. |
| 1 | vazio | Hum... nada por aqui. | [softly] Hmm... Hmm... ka mabo ina. |
| 2 | olhar em volta | O que tem de novo hoje? | Ke popi na sia ina? |
| 2 | rotina | Mais um dia na ilha. | Mm... Mo sia ina ilu. |
| 2 | ideia | Talvez eu vá por ali. | Peru mi wapa sana. |
| 2 | amigo | O Geru anda sumido. | Geru ka nene na. |
| 3 | lembrança | Onde eu deixei aquilo? | [curious] Hmm... Mi tela sa mabo ke? |

### Contente · `happy`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | cantar | Vou cantar um pouquinho. | [softly] Mi kanta mikalu. Mm-mm... |
| 1 | gratidão | Até que aqui não é ruim. | [softly] Noma ina ilu ka pelata. |
| 2 | bom dia | Bom dia, ilha! | [cheerful] Tiki sia, ilu! |
| 2 | andar | Que dia bonito pra andar. | [cheerful] Lili sia, noma mi wapa. |
| 2 | sol | Que sol gostoso. | [cheerful] Haa... Nami, nami rana. |
| 3 | amigo | Oi, amiguinho! | [excited] Oh, bibilu! [chuckles] |
| 3 | plano | Hoje eu consigo! | [excited] Na sia mi dapi! |

### Desanimado · `low`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | resignação | Tá... vamos indo. | [quietly] Lomi... mi wapa. |
| 1 | consolo | Amanhã melhora. | [quietly] [sighs] Nomaru tikela, peru. |
| 2 | peso | Hoje não tô pra nada. | [downcast] [sighs] Na sia ka, ka nu. |
| 2 | corpo | As pernas estão pesadas. | [downcast] Uff... Mi paki mo mo moa. |
| 3 | dúvida | Pra quê, mesmo? | [dejected] [sighs] Ketiba ru ke? |
| 3 | solidão | Ninguém pra conversar. | [dejected] Ka bibi, mi sonu. |

### Alegria · `joy`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | pequeno sucesso | Olha, deu certo. | [happy] Noma, ti dapi. |
| 1 | agrado | Gostei disso. | [happy] Mm. Mi pima ti. |
| 1 | companhia | Bom te ver, amiguinho. | [happy] Tiki miru ni, bibilu. [chuckles] |
| 1 | memória | Lembrei de uma coisa boa. | [happy] Mi lena tiki mabolu. |
| 2 | conquista | Consegui! Consegui! | [excited] Dapi! Dapi! [laughs] |
| 2 | achado | Olha o que eu achei! | [excited] Miru, mi koti mabo! |
| 2 | comemorar | Eu sou um gênio! | [excited] Ha! Mi baru kapi! |
| 2 | partilhar | Gerald, você viu isso?! | [excited] Geru, ni miru ti ke?! |
| 2 | antecipar | Hoje vai ter festa! | [excited] Na muna baru kanta! |
| 2 | sorte | A maré me trouxe um presente! | [excited] Momo toka mi popi mabo! |
| 2 | comida | Coco! Muito coco! | [excited] Koko! Mo mo koko! |
| 2 | dançar | Ninguém me segura! | [excited] Wee! Ka mabo kopa mi! |
| 3 | explosão | Consegui! Eu consegui mesmo! | [ecstatic] Dapi! Mi dapi, dapi nu! [laughs] |
| 3 | grito | Uhuuu! Melhor dia da ilha! | [ecstatic] Wee hoo! Baru sia ina ilu! |
| 3 | incrédulo | Não acredito! Funcionou! | [ecstatic] [gasps] Ka nu muri! Ti dapi! |
| 3 | dança | Olha meus pés dançando! | [ecstatic] Miru mi paki lalo! [laughs harder] |

### Surpresa · `surprise`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | notar | Ué, que é isso? | [mildly surprised] Ha? Ha, ti mabo ke? |
| 1 | olhar | Olha só... | [mildly surprised] Miru nu... |
| 1 | curioso | Isso é novo. | [mildly surprised] Ti mabo popi. |
| 2 | susto bom | Opa! De onde veio isso? | [surprised] Oh! Ti mabo bena ke? |
| 2 | barulho | Que barulho foi esse? | [surprised] [gasps] Ketiba sa bumu ke? |
| 2 | mudança | Isso não estava aqui! | [surprised] Ti mabo ka ina nu! |
| 2 | sumiço | Ué, cadê a coisa? | [surprised] Ha? Mabo na ke? |
| 2 | visita | Uma gaivota! Agora? | [surprised] Kiki, kiki! Na nu ke? |
| 2 | reação | Essa eu não esperava. | [surprised] Ti mi ka muri nu. |
| 3 | choque | Pelas barbas do coqueiro! | [shocked] [gasps] Baruke ru ramu koko! |
| 3 | queda | Caiu do céu?! Do céu! | [shocked] Nulu pelu?! Nulu nu! |
| 3 | navio | Um navio?! Um navio! | [shocked] [gasps] Nabu?! Ti nabu nu! |
| 3 | grito | Não pode ser! Não pode! | [shocked] Ka nu baru! Ka nu nu! |

### Encanto · `wonder`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | mistério | O que será que isso guarda? | [softly amazed] Ti mabo boto tela ke? |
| 1 | pequeno | Que bichinho bonito. | [softly amazed] Lili rako lu nu. [chuckles] |
| 2 | descoberta | Então é assim que funciona! | [amazed] Noma kana ti mako dapi! |
| 2 | beleza | Que coisa mais linda. | [amazed] Ti mabo mo lili. |
| 2 | brilho | Tá brilhando pra mim. | [amazed] Oh... Rana lu bena mi. |
| 3 | céu | Olha quantas estrelas. | [awestruck] [gasps] Miru nulu mo mo lu. |
| 3 | mar | O mar não acaba nunca. | [awestruck] [exhales] Momo rolo, ka tipa. |

### Calma · `serenity`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | mar | Só eu e as ondas. | [softly] Mi ru momo lomi. |
| 1 | noite | A noite está quietinha. | [softly] Muna lomi mikalu. |
| 2 | descanso | Aqui tá tão calmo. | [relaxed] Haa... Ina lomi, lomi nu. |
| 2 | sombra | Sombra, brisa e nada mais. | [relaxed] Mm... Ramu lomi ru ka mo mabo. |
| 3 | gratidão | Dá pra viver assim. | [dreamily] [sighs] Mi nana ina, tikela. |
| 3 | fogo | O fogo faz companhia. | [dreamily] Piro lu bibi mi. Mm-mm... |

### Medo · `fear`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | dúvida | Será que é seguro? | [nervous] Peru ti lomi ke? |
| 1 | hesitar | Vai você primeiro, Gerald. | [nervous] Ni wapa na nu, Geru. |
| 1 | ouvir | Ouviu isso? | [nervous] Ni lani ti ke? |
| 2 | alerta | Tem alguma coisa ali... | [scared] Mabo nene sana... |
| 2 | fuga | Melhor sair daqui! | [scared] Mi rapi na rolo! |
| 2 | noite | Tá escuro demais. | [scared] Muna mo mo pelata. |
| 2 | trovão | Não gostei desse trovão. | [scared] [gasps] Mi ka pima tiri pako. |
| 2 | pedido | Fica longe de mim! | [scared] Ni wapa rolo mi! |
| 2 | coragem | Calma, Wilson. Calma. | [scared] [exhales] Lomi, Wilson. Lomi. |
| 3 | pânico | Socorro! Socorro! | [terrified] Bibi! Bibi! |
| 3 | correr | Corre, Wilson, corre! | [terrified] Rapi, Wilson, rapi! |
| 3 | tempestade | O céu vai cair na minha cabeça! | [terrified] Nulu baru pelu mi kapi! |
| 3 | esconder | Não me viu! Não me viu! | [terrified] Ka miru mi! Ka miru! [crying] |

### Raiva · `anger`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | resmungo | Ah, para com isso. | [annoyed] Tsc. Ha, ka ti mopo. |
| 1 | pedra | Pedra no caminho de novo. | [annoyed] [sighs] Tomo ina paki mopo. |
| 1 | barulho | Dá pra fazer silêncio? | [annoyed] Ni lomi mika ke? |
| 2 | roubo | Ei! Isso é meu! | [angry] Ha! Ti mabo mi! |
| 2 | bronca | Larga já, seu caranguejo! | [angry] Toka na, ni rako pelata! |
| 2 | injustiça | De novo não! | [angry] Mopo ka nu! |
| 2 | ameaça | Você me paga, gaivota! | [angry] Mi pako ni, kiki raka! |
| 2 | objeto | Coisa ruim! | [angry] Tsc. Mabo pelata! |
| 2 | chega | Agora chega! | [angry] Na tipa nu! |
| 3 | explosão | Chega dessa porcaria toda! | [furious shouting] Tipa nu ti pelata baru! |
| 3 | céu | Qual é a sua, céu?! | [furious shouting] Ketiba ni ke, nulu?! |
| 3 | quebrar | Eu vou jogar tudo no mar! | [furious shouting] Mi toka mo mabo momo! |
| 3 | grito | Aaargh! Não! Não! Não! | [furious shouting] Arrgh! Ka nu! Ka nu! Ka nu! |

### Frustração · `frustration`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | ferramenta | Não dá com a mão. | [muttering] Ka dapi ru mani. |
| 1 | desistir | Deixa pra lá. | [muttering] [sighs] Lomi... toka ti. |
| 1 | pensar | Tem que ter outro jeito. | [muttering] Hmm... Peru popi mako nira. |
| 2 | falha | Por pouco! Por tão pouco! | [frustrated] Aaah... Mika! Ti mo mika! |
| 2 | repetir | Três vezes e nada. | [frustrated] [sighs] Mopo, mopo, ka mabo. |
| 3 | desabar | Desmontou tudo outra vez. | [exasperated] [groans] Mi mako mabo pelu mopo. |
| 3 | nó | Esse nó não fica! | [exasperated] Arrgh! Ti lira ka moka nu! |

### Tristeza · `sadness`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | suspiro | Que pena... | [quietly sad] [sighs] Umu lu... |
| 1 | objeto | Ele era tão bonitinho. | [quietly sad] Ti mabo mo mo lili lu. |
| 1 | tarde | O dia já vai embora. | [quietly sad] Sia na wapa rolo. |
| 2 | perda | Quebrou... eu gostava dele. | [sad] Taka... mi pima ti lu. [sighs] |
| 2 | solidão | Ninguém vem me buscar. | [sad] Ka nabu bena mi. |
| 2 | chuva | Até o céu tá triste. | [sad] Nulu lu umu na. |
| 2 | amigo | Cadê você, amiguinho? | [sad] Ni na ke, bibilu? |
| 2 | cansaço | Não sei se eu aguento. | [sad] [sighs] Mi ka muri, peru. |
| 2 | quietude | Só quero ficar quieto. | [sad] Mi nira moka lomi. |
| 3 | desabafo | Eu quero ir pra casa! | [crying] Mi nira wapa hopo! |
| 3 | perda | Tudo que eu fiz se foi! | [crying] Mi mako mabo nupi! [crying] |
| 3 | só | Não me deixa sozinho! | [crying] Ka toka mi sonu! |

### Saudade · `longing`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | comida | Que saudade de pão quentinho. | [softly] Mi nira muni piro lu nami. |
| 1 | música | Como era aquela música? | [softly] Sa kanta lena, kana ke? [hums softly] |
| 2 | casa | Lá em casa tinha café. | [wistful] [sighs] Sana hopo, lupa nami. |
| 2 | gente | Saudade de gente falando. | [wistful] Mi lena bibi ru tala. |
| 3 | horizonte | Um dia passa um navio. | [longing] Sia nomaru nabu bena. [sighs] |
| 3 | mar | Será que alguém me procura? | [longing] Peru bibi pari mi ke? |

### Gosto · `delight`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | cheiro | Que cheiro bom! | [pleased] [sniffs] Nami sumo! |
| 1 | textura | Tão calminho. | [pleased] Lomi, lomi lu. |
| 2 | água | Água fresquinha! | [delighted] Wami mo nami! |
| 2 | repetir | Quero mais um. | [delighted] Mi nira mo lu. [chuckles] |
| 3 | comida | Que delícia! | [thrilled] Mmm! Nami muni! |

### Orgulho · `pride`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | habilidade | Sou bom nisso, né? | [pleased] [clears throat] Tikela mi, ke? |
| 1 | troféu | Vai ficar na minha coleção. | [pleased] Ti mabo tela mi hopo. |
| 2 | abrigo | Isso sim é uma casa. | [proud] Ti nu, baru hopo. |
| 2 | exibir | Pode olhar, Gerald. | [proud] Miru nu, miru, Geru. |
| 3 | obra | Olha o que eu fiz! | [triumphant] Ha-ha! Miru, mi mako ti! |
| 3 | melhoria | Ficou melhor que o outro. | [triumphant] Ti mo lili ru sa mabo. [laughs] |

### Dor · `pain`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | queda | Essa doeu de verdade. | [wincing] Ssss... Ti pako baru pelata nu. |
| 2 | fogo | Fogo! Fogo! | [in pain] Piro! Piro! |
| 3 | pancada | Ai! Minha cabeça! | [shouting in pain] Au! Mi kapi! |
| 3 | dedo | Meu dedinho do pé! | [shouting in pain] Au! Mi paki lu! |
| 3 | pinça | Larga, larga, caranguejo! | [shouting in pain] [gasps] Toka, toka, rako pelata! |

### Enjoo · `sickness`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | comeu mal | Isso não caiu bem. | [queasy] Ti muni ka tikela. |
| 1 | pedido | Preciso deitar um pouco. | [queasy] [sighs] Mi nira nana mika lu. |
| 2 | arrependimento | Nunca mais como isso. | [nauseous] Uugh... Ka nu muni ti mopo. |
| 3 | barriga | Minha barriga está virando. | [groaning] [groans] Mi bubu tumi mo mo. |

### Nojo · `disgust`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | recusa | Nem pensar em comer isso. | [wary] Ka nu, ka muni ti pelata. |
| 2 | cheiro | Isso aqui fede. | [disgusted] Uff... Ti sumo pelata. |
| 2 | podre | Tá ruim, ruim. | [disgusted] Pelata nu. |
| 3 | gosto | Eca! Que gosto é esse? | [revolted] Bleh! Ti muni ketiba? |
| 3 | gosma | Grudou na minha mão! | [revolted] Pff! Ti mabo kili mi mani! |

### Graça · `amusement`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | próprio | Eu pareço um bobo. | [amused] [snorts] Mi mako mi lu kiki. |
| 2 | piada | Essa foi boa, Gerald. | [chuckling] Ti tikela nu, Geru. [chuckles] |
| 2 | ironia | Claro, caiu em mim. | [chuckling] Aya, pelu mi kapi. |
| 3 | bicho | Olha o jeito dele andar! | [laughing] Miru, ti rako wapa! [laughs] |
| 3 | riso | Ha! De novo, de novo! | [laughing] Ha! Mopo, mopo nu! [laughs harder] |

### Alívio · `relief`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | obra | Aguentou firme. | [quietly relieved] Mi hopo moka. |
| 1 | corpo | Agora sim, melhorei. | [quietly relieved] [sighs] Na nu, mi lomi mopo. |
| 2 | susto | Era só um coco. | [relieved] [exhales] Haa... koko lu nu. |
| 2 | chuva | A chuva parou, enfim. | [relieved] Tiri tipa, rana mopo. |
| 3 | achado | Ufa, tá aqui. | [very relieved] [exhales] Haa, ti ina nu. |

### Vergonha · `embarrassment`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | bobagem | Eu falando com um coco... | [sheepish] [clears throat] Mi tala ru koko lu... |
| 2 | queda | Ninguém viu, né? | [embarrassed] Ops... Ka bibi miru, ke? |
| 2 | erro | Era pra ser assim mesmo. | [embarrassed] Mi nira mako ti nu, aya. |
| 3 | flagra | Para de me olhar, Gerald. | [mortified] Ka miru mi mo, Geru. |

### Confusão · `confused`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | não entender | Ué, não entendi nada. | [puzzled] Ha? Mi ka roku mabo. |
| 1 | duas vias | Isso entra onde? | [puzzled] Ti boto wapa ke? |
| 2 | memória | O que eu ia fazer mesmo? | [confused] Hmm... Mi nira mako ke nu? |
| 3 | mapa | Esse mapa tá de cabeça pra baixo? | [bewildered] Ti mabo kapi paki paki ke? |

### Pensando · `thinking`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | lembrar | Já vi isso em algum lugar. | [mumbling] Mi miru ti mabo sana. |
| 1 | contar | Um, dois... quantos faltam? | [mumbling] [mumbling] Mabo, mabo... mo mabo ke? |
| 2 | hipótese | Se eu juntar isso com aquilo... | [thoughtful] Hmm... Peru mi kopa ti ru sa... |
| 2 | avaliar | Hmm, será que aguenta? | [thoughtful] Hmm, peru moka ke? |
| 2 | plano | Primeiro a madeira, depois a corda. | [thoughtful] Na boko, nomaru lira. |

### Concentrado · `focused`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | cuidado | Devagar... devagarinho... | [whispers] Lomi... lomi lomi lu... |
| 1 | nó | Passa por dentro e puxa. | [whispers] Lira wapa boto, kopa. |
| 2 | equilíbrio | Não mexe, não mexe... | [focused] Ka tumi, ka tumi... |
| 2 | quase | Mais um pouquinho só. | [focused] Hnn... Mo mika mika lu. |

### Desconfiado · `suspicious`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | cheiro | Isso tá me cheirando mal. | [low voice] [sniffs] Ti sumo ka tikela. |
| 2 | sumiço | Alguém andou mexendo aqui. | [suspicious] Hmm... Bibi tumi mabo ina. |
| 3 | acusar | Foi você, não foi? | [accusingly] Ti ni nu, aya ke? |
| 3 | gaivota | Tô de olho em você, gaivota. | [accusingly] Mi miru ni nu, kiki. |

### Travessura · `mischief`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | esconder | Ele nem vai perceber. | [sly] Geru ka roku nu. |
| 2 | pegar | Só vou pegar emprestado. | [mischievously] Mi kopa lu, nomaru tela. |
| 2 | susto | Vou assustar aquele bicho. | [mischievously] Mi mako buru sa rako. |
| 3 | riso | Hehe... boa ideia. | [giggling] Hehe... tikela muri. [giggles] |

### Piscadela · `wink`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | cumplicidade | Fica entre nós. | [playful] Mi ru ni, lomi. |
| 1 | exibir | Viu? Bom, né? | [playful] Miru? Tikela. |
| 2 | charme | De nada, viu? | [playful] Aya, bibilu. [chuckles] |

### Brincalhão · `playful`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 2 | convite | Quer brincar comigo? | [teasing] Ni nira poli ru mi? |
| 2 | desafio | Duvido você me pegar! | [teasing] Ni ka kopa mi paki! [giggles] |
| 3 | bola | Lá vai, pega! | [laughing] Mi toka, kopa! [laughs] |
| 3 | chapéu | Olha meu chapéu novo! | [laughing] Miru mi popi tapu! |

### Esforço · `effort`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 2 | puxar | Vem... vem... vem! | [straining] [grunts] Bena... bena... hup! |
| 3 | peso | Que coisa pesada! | [grunting hard] Hnnng! Mabota pelata! |
| 3 | golpe | Abre, sua teimosa! | [grunting hard] Hup! Bini, ni mabo raka! |
| 3 | empurrar | Só mais uma batida! | [grunting hard] [groans] Mo mabo pako lu! |

### Decidido · `determined`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 2 | tentar | Dessa vez vai. | [determined] Na mopo dapi. |
| 2 | desafio | Você não me vence, coco. | [determined] Ni ka pako mi, koko. |
| 2 | obra | Vou terminar isso hoje. | [determined] [exhales] Mi mako tipa na sia. |
| 3 | persistir | Não saio daqui sem abrir. | [shouting] Mi ka wapa ka bini ti. |

### Entediado · `bored`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | contar | Já contei todas as pedras. | [flat] Mi kuta tomo mo mo lu. |
| 2 | nada | Não tem nada pra fazer. | [bored] [sighs] Ka mabo mako, ka nu. |
| 2 | chamar | Gerald, faz alguma coisa. | [bored] Geru, ni mako mabo lu. |
| 3 | suspiro | Que tédio... | [very bored] [sighs] Moa mabo... |

### Cansado · `tired`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | sentar | Só um minutinho sentado. | [tired] Uff... Mi moka mika mikalu. |
| 2 | parar | Chega por hoje. | [weary] Tipa na sia. |
| 3 | corpo | Minhas costas não aguentam. | [exhausted] [exhales] Mi moa, moa mo mo moa. |
| 3 | carregar | Cada tronco pesa mais. | [exhausted] [groans] Boko mo mabota mopo. |

### Bocejo · `yawn`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | noite | Já escureceu? | [sleepy] Na muna ke? |
| 1 | cama | Cadê minha cama? | [sleepy] Mi nana mabo ke? [yawns] |
| 2 | sono | Que sono... que sono... | [yawning] [yawns] Haa... nana... nana... |

### Dormindo · `asleep`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | ronco | Zzz... coco... zzz... | [asleep] [snores] Mm... koko... mm... |
| 2 | sonho bom | Mais um pedaço de bolo... | [sleepy mumbling] Mo muni nami lu... [snores] |
| 2 | sonho bicho | Sai, caranguejo... é meu... | [sleepy mumbling] Wapa, rako... ti mi... |
| 2 | sonho navio | Ei, navio... me espera... | [sleepy mumbling] Nabu... moka, kopa mi... |

### Mastigando · `chewing`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | oferecer | Quer um pedaço? | [mouth full] Ni nira muni ke? |
| 1 | julgar | Um pouco duro. | [mouth full] Mika tomo lu. |
| 2 | aprovar | Hum, tá bom isso. | [mouth full] Nham! Mm, ti muni nami. |
| 2 | repetir | Nham, mais um. | [mouth full] Mm, mm, mo lu. [gulps] |

### Tímido · `shy`

| grau | intenção | pensamento | fala |
|---|---|---|---|
| 1 | presente | Isso é... pra você. | [shy] [clears throat] Ti mabo... ni. |
| 2 | elogio | Ah, para, não foi nada. | [bashful] Ha, ka, ka mabo nu. |
| 3 | apresentar | Oi... eu sou o Wilson. | [stammering] Eh... Oh... mi nu Wilson. |

## Falas de intenção e interação

### Descobrir o que é · `discover`

| grau | ícone | intenção | pensamento | fala |
|---|---|---|---|---|
| 1 | <img src="../../../assets/icons/thought/look.svg" width="28" alt="look"> | chegar perto | Vou olhar de perto. | [curious softly] Mi miru nene nu. |
| 1 | <img src="../../../assets/icons/thought/sea.svg" width="28" alt="sea"> | origem | De onde isso veio? | [curious softly] Ti mabo bena ke? |
| 1 | <img src="../../../assets/icons/thought/unknown.svg" width="28" alt="unknown"> | função | Pra que será que serve? | [curious softly] Hmm... Peru ti mako ke? |
| 1 | <img src="../../../assets/icons/thought/similar.svg" width="28" alt="similar"> | comparar | Parece aquela outra coisa. | [curious softly] Ti mabo nu sa mabo. |
| 2 | <img src="../../../assets/icons/thought/find_out.svg" width="28" alt="find_out"> | ver de longe | O que é aquilo? | [curious] Hmm? Sa mabo ke? |
| 2 | <img src="../../../assets/icons/thought/talk.svg" width="28" alt="talk"> | primeiro contato | E você, quem é? | [curious] Noma ni, ni ke? |
| 2 | <img src="../../../assets/icons/thought/doubt.svg" width="28" alt="doubt"> | perigo | Será que me come? | [curious] Peru muni mi ke? |
| 3 | <img src="../../../assets/icons/thought/sea.svg" width="28" alt="sea"> | achado na praia | A maré deixou um presente. | [excited] [gasps] Momo toka popi mabolu. |

### Sacudir · `shake`

| grau | ícone | intenção | pensamento | fala |
|---|---|---|---|---|
| 1 | <img src="../../../assets/icons/thought/empty.svg" width="28" alt="empty"> | nada | Não faz barulho nenhum. | [curious softly] Hmm... Ka bumu, ka mabo nu. |
| 2 | <img src="../../../assets/icons/thought/tap.svg" width="28" alt="tap"> | hipótese | E se chacoalhar? | [curious] Noma mi tumi ke? |
| 2 | <img src="../../../assets/icons/thought/wonder.svg" width="28" alt="wonder"> | escutar | Tem barulho aí dentro. | [curious] Ti boto bumu lu. |
| 3 | <img src="../../../assets/icons/thought/tap.svg" width="28" alt="tap"> | mais forte | Vou sacudir com força. | [excited] Mi tumi mo mo nu. |

### Olhar dentro · `inside`

| grau | ícone | intenção | pensamento | fala |
|---|---|---|---|---|
| 1 | <img src="../../../assets/icons/thought/open.svg" width="28" alt="open"> | tentar | Vou tentar abrir. | [curious softly] [grunts] Mi peru bini ti. |
| 1 | <img src="../../../assets/icons/thought/empty.svg" width="28" alt="empty"> | vazio | Ah, está vazio. | [curious softly] [sighs] Ha, boto ka mabo. |
| 2 | <img src="../../../assets/icons/thought/look_round.svg" width="28" alt="look_round"> | pergunta | O que tem dentro? | [curious] Hmm? Boto mabo ke? |
| 2 | <img src="../../../assets/icons/thought/open.svg" width="28" alt="open"> | abrir | Como é que abre isso? | [curious] Kana bini ti ke? |
| 3 | <img src="../../../assets/icons/thought/wonder.svg" width="28" alt="wonder"> | prêmio | Tem coisa boa aqui! | [excited] [gasps] Ina tikela mabo! |

### Bater, golpear · `strike`

| grau | ícone | intenção | pensamento | fala |
|---|---|---|---|---|
| 1 | <img src="../../../assets/icons/thought/tap.svg" width="28" alt="tap"> | leve | Toc, toc... tem alguém? | [focused] Toc, toc... bibi ke? |
| 1 | <img src="../../../assets/icons/thought/doubt.svg" width="28" alt="doubt"> | errou | Passou longe... | [focused] Ah... Pako rolo... |
| 2 | <img src="../../../assets/icons/thought/break.svg" width="28" alt="break"> | pedra | Com uma pedra deve ir. | [determined] Tomo, peru dapi. |
| 3 | <img src="../../../assets/icons/thought/break.svg" width="28" alt="break"> | forte | Toma essa! | [shouting] [grunts] Kopa ti pako! |
| 3 | <img src="../../../assets/icons/thought/broken.svg" width="28" alt="broken"> | rachou | Rachou! Rachou! | [shouting] Taka! Taka! |

### Cheirar e provar · `smell`

| grau | ícone | intenção | pensamento | fala |
|---|---|---|---|---|
| 1 | <img src="../../../assets/icons/thought/eat.svg" width="28" alt="eat"> | lamber | Só uma lambidinha. | [curious softly] Mika lami lu nu. |
| 1 | <img src="../../../assets/icons/thought/doubt.svg" width="28" alt="doubt"> | recusar | Melhor não arriscar. | [curious softly] Ka lami, lomi nu. |
| 2 | <img src="../../../assets/icons/thought/find_out.svg" width="28" alt="find_out"> | cheirar | Que cheiro é esse? | [curious] [sniffs] Ti sumo ke nu? |
| 2 | <img src="../../../assets/icons/thought/food.svg" width="28" alt="food"> | aprovar | Pode comer, eu acho. | [curious] Peru muni, mi muri. |
| 3 | <img src="../../../assets/icons/thought/sea.svg" width="28" alt="sea"> | salgado | Salgado... muito salgado. | [disgusted] Bleh! Sapi... mo mo sapi. |

### Fome e comida · `food`

| grau | ícone | intenção | pensamento | fala |
|---|---|---|---|---|
| 1 | <img src="../../../assets/icons/thought/sky.svg" width="28" alt="sky"> | alto | Tá lá em cima... | [hungry] [sighs] Sana nulu ramu... |
| 1 | <img src="../../../assets/icons/thought/store.svg" width="28" alt="store"> | guardar | Esse fica pra depois. | [hungry] Ti mabo tela nomaru. |
| 2 | <img src="../../../assets/icons/thought/hunger.svg" width="28" alt="hunger"> | fome | Minha barriga roncou. | [hopeful] Mi bubu bumu baru. |
| 2 | <img src="../../../assets/icons/thought/search.svg" width="28" alt="search"> | procurar | Cadê o coco gostoso? | [hopeful] Nami koko ina ke? |
| 2 | <img src="../../../assets/icons/thought/eat.svg" width="28" alt="eat"> | comer | Agora eu como. | [hopeful] Na mi muni nu. [chuckles] |
| 3 | <img src="../../../assets/icons/thought/food.svg" width="28" alt="food"> | derrubar | Cai, coquinho, cai! | [excited] Pelu, kokolu, pelu! |

### Sede e água · `drink`

| grau | ícone | intenção | pensamento | fala |
|---|---|---|---|---|
| 1 | <img src="../../../assets/icons/thought/store.svg" width="28" alt="store"> | chuva | Vou guardar a chuva. | [parched] Mi tela tiri wami. |
| 2 | <img src="../../../assets/icons/thought/thirst.svg" width="28" alt="thirst"> | sede | Que sede danada. | [hopeful] Uff... Mi nira mo wami. |
| 2 | <img src="../../../assets/icons/thought/drink.svg" width="28" alt="drink"> | beber | Um golinho só. | [hopeful] Lupa mika lu. [exhales] |
| 3 | <img src="../../../assets/icons/thought/find_out.svg" width="28" alt="find_out"> | nascente | Tem água ali! | [excited] [gasps] Wami sana nu! |

### Pegar e levar · `carry`

| grau | ícone | intenção | pensamento | fala |
|---|---|---|---|---|
| 1 | <img src="../../../assets/icons/thought/store.svg" width="28" alt="store"> | destino | Isso vai pra casa. | [strained] Ti wapa mi hopo. |
| 1 | <img src="../../../assets/icons/thought/put_down.svg" width="28" alt="put_down"> | largar | Fica aí um pouco. | [strained] Uff... Ni moka ina mika. |
| 2 | <img src="../../../assets/icons/thought/take.svg" width="28" alt="take"> | pegar | Vou levar isso. | [casual] Mi kopa ti mabo. |
| 3 | <img src="../../../assets/icons/thought/take.svg" width="28" alt="take"> | peso | Pesa mais do que parece. | [grunting] Hnnng! Ti mabota, mi ka muri. |
| 3 | <img src="../../../assets/icons/thought/broken.svg" width="28" alt="broken"> | derrubar | Ops, escorregou! | [grunting] Ops! Ha, ti pelu mani! |

### Construir · `build`

| grau | ícone | intenção | pensamento | fala |
|---|---|---|---|---|
| 1 | <img src="../../../assets/icons/thought/search.svg" width="28" alt="search"> | material | Preciso de mais madeira. | [muttering] Mi nira mo boko lu. |
| 1 | <img src="../../../assets/icons/thought/drape.svg" width="28" alt="drape"> | cobrir | Palha por cima, pronto. | [muttering] Ramu nulu lu, ru tipa. |
| 1 | <img src="../../../assets/icons/thought/doubt.svg" width="28" alt="doubt"> | conferir | Será que fica de pé? | [muttering] Peru moka paki ke? |
| 2 | <img src="../../../assets/icons/thought/tie.svg" width="28" alt="tie"> | amarrar | Amarra aqui e aperta. | [focused] [grunts] Lira ti, kopa nene. |
| 2 | <img src="../../../assets/icons/thought/cut.svg" width="28" alt="cut"> | cortar | Vou cortar este aqui. | [focused] Mi kata ti boko. |
| 3 | <img src="../../../assets/icons/thought/idea.svg" width="28" alt="idea"> | ideia | Tive uma ideia! | [excited] [gasps] Mi muri popi! |
| 3 | <img src="../../../assets/icons/thought/build.svg" width="28" alt="build"> | pronto | Minha obra-prima! | [excited] Mi baru mako mabo! [laughs] |

### Brincar · `play`

| grau | ícone | intenção | pensamento | fala |
|---|---|---|---|---|
| 2 | <img src="../../../assets/icons/thought/kick.svg" width="28" alt="kick"> | chutar | E se eu der um chute? | [excited] Noma mi toka paki ke? |
| 2 | <img src="../../../assets/icons/thought/balance.svg" width="28" alt="balance"> | equilibrar | Aposto que fica na cabeça. | [excited] Peru ti moka mi kapi. |
| 2 | <img src="../../../assets/icons/thought/drape.svg" width="28" alt="drape"> | vestir | Que tal este chapéu? | [excited] Kana mi popi tapu? [chuckles] |
| 3 | <img src="../../../assets/icons/thought/fun.svg" width="28" alt="fun"> | jogar | Lá vai longe! | [laughing] Uhuu! Toka rolo nu! |
| 3 | <img src="../../../assets/icons/thought/dance.svg" width="28" alt="dance"> | dançar | Dança comigo! | [laughing] Lalo ru mi! [laughs] |
| 3 | <img src="../../../assets/icons/thought/chase.svg" width="28" alt="chase"> | perseguir | Volta aqui, seu danado! | [laughing] Bena ina, rako pelata! |

### Conversar · `talk`

| grau | ícone | intenção | pensamento | fala |
|---|---|---|---|---|
| 1 | <img src="../../../assets/icons/thought/fond.svg" width="28" alt="fond"> | segredo | Só você me entende. | [softly] [whispers] Ni nu roku mi. |
| 1 | <img src="../../../assets/icons/thought/fond.svg" width="28" alt="fond"> | despedida | Até amanhã, amiguinho. | [softly] Nomaru sia, bibilu. |
| 2 | <img src="../../../assets/icons/thought/talk.svg" width="28" alt="talk"> | Gerald | E aí, Gerald, tudo bem? | [friendly] Oh, Geru, tiki ke? |
| 2 | <img src="../../../assets/icons/thought/talk.svg" width="28" alt="talk"> | objeto | Você também veio do mar? | [friendly] Ni bena momo mopo ke? |
| 2 | <img src="../../../assets/icons/thought/talk.svg" width="28" alt="talk"> | discussão | Não me olhe assim. | [friendly] [sighs] Ka miru mi, ka nu. |

### Mar e horizonte · `sea`

| grau | ícone | intenção | pensamento | fala |
|---|---|---|---|---|
| 1 | <img src="../../../assets/icons/thought/sea.svg" width="28" alt="sea"> | olhar | Vou olhar o mar um pouco. | [softly] [sighs] Mi miru momo mika lu. |
| 1 | <img src="../../../assets/icons/thought/sky.svg" width="28" alt="sky"> | desistir | Era só uma nuvem. | [softly] [sighs] Nulu mabolu nu. |
| 2 | <img src="../../../assets/icons/thought/find_out.svg" width="28" alt="find_out"> | navio | Aquilo é um navio? | [wistful] Sa mabo nabu ke? |
| 3 | <img src="../../../assets/icons/thought/sea.svg" width="28" alt="sea"> | chamar | Ei! Aqui! Estou aqui! | [shouting] Ha! Ina! Mi ina nu! |

### Tempo e noite · `weather`

| grau | ícone | intenção | pensamento | fala |
|---|---|---|---|---|
| 1 | <img src="../../../assets/icons/thought/sleep.svg" width="28" alt="sleep"> | noite | Hora de dormir. | [quietly] [yawns] Na muna, nana. |
| 1 | <img src="../../../assets/icons/thought/sky.svg" width="28" alt="sky"> | amanhecer | Lá vem o sol. | [quietly] Rana bena nu. |
| 2 | <img src="../../../assets/icons/thought/sky.svg" width="28" alt="sky"> | chuva chegando | Vem chuva aí. | [alert] Tiri bena nene. |
| 2 | <img src="../../../assets/icons/thought/sky.svg" width="28" alt="sky"> | frio | Brr, que friozinho. | [alert] Brr! Brr, brr, mika lu. |
| 3 | <img src="../../../assets/icons/thought/flee.svg" width="28" alt="flee"> | abrigar | Corre pro abrigo! | [urgent] Rapi mi hopo! |

### Explorar lugares · `places`

| grau | ícone | intenção | pensamento | fala |
|---|---|---|---|---|
| 1 | <img src="../../../assets/icons/thought/search.svg" width="28" alt="search"> | procurar | Deve ter algo por aqui. | [curious softly] Peru mabo nene ina. |
| 1 | <img src="../../../assets/icons/thought/stroll.svg" width="28" alt="stroll"> | voltar | Melhor voltar pra casa. | [curious softly] Mi wapa mopo mi hopo. |
| 2 | <img src="../../../assets/icons/thought/explore.svg" width="28" alt="explore"> | ir | Vou ver o que tem lá. | [curious] Mi wapa miru sana nu. |
| 2 | <img src="../../../assets/icons/thought/explore.svg" width="28" alt="explore"> | caverna | Essa gruta me chama. | [curious] Hmm... Sa boto muna nira mi. |

## Custo estimado no ElevenLabs

Modelo `eleven_v4`. 284 falas, 9,304 caracteres, dos quais 4,247 (46%) são tags, sons e espaços entre eles. Taxa conferida em 2026-12-28 com `estimate_only` na voz Ozzy: 0,5 crédito por caractere, já com 50% de desconto do conector; sem o desconto, dobre.

| cenário | créditos | US$ aprox. | % do saldo |
|---|---|---|---|
| 1 tomada por fala | 4,652 | 0.93 | 16% |
| 2 tomadas (para escolher) | 9,304 | 1.86 | 33% |
| recomendado: 2 tomadas, 3 nas falas curtas | 9,590 | 1.92 | 34% |
| pior caso: 4 tomadas | 18,608 | 3.72 | 66% |

Saldo lido em 2026-12-28 antes do piloto: 28,243 de 31.037 créditos (renova em 2027-01-23). O valor em US$ usa o preço por crédito que o próprio `estimate_only` devolveu.

Premissas e limites:
- Refazer uma fala custa de novo; não há semente no v4.
- Falas muito curtas saem instáveis, por isso 3 tomadas nelas.
- O desconto de 50% não tem fim anunciado, mas pode acabar.
- Não inclui as ondas 2 e 3 de sons já listadas (PR 287); os resmungos daquela lista se sobrepõem em parte a estas falas.

## Ícones

Usam os de `assets/icons/thought/`. Sacudir, cheirar e lamber não têm ícone próprio: aqui usam `tap`, `find_out` e `eat`.
