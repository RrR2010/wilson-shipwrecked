Status: OPEN

# Plano de sonorização da primeira ilha

- **Data:** 2026-12-26. **Base:** `origin/main` em `1a7dd2c`. Considera o que o PR #228 (rascunho: reações, esperas, contemplação, duas mãos) vai trazer.
- **Escopo:** só planejamento. Nenhum código, conteúdo ou arquivo de áudio entra neste PR.
- **Já decidido pelo operador:** música rara (a ilha é a trilha); voz sem palavras, com resmungos e "pensar alto" em língua inventada; ambiente natural e suave, reações mais expressivas; ElevenLabs liberado; sintetizar localmente o que ficar bom; **voz do Wilson aprovada** (§3).

## Resumo

1. O som é **derivado dos dados** (material × verbo × tamanho × estado), como a aparência já é. Objeto novo soa certo sem arquivo novo.
2. Onda 1 é a que mais preenche a ilha: mar, vento, mata, nascente, chuva, passos, impactos básicos, comer e beber, resmungos.
3. **Atenção a dois pontos** antes de gerar em quantidade: o repositório é **público** e os termos de efeitos sonoros do ElevenLabs não permitem distribuir os arquivos soltos (§6); e o custo foi simulado: o catálogo inteiro cabe no saldo do plano Starter (§5).

## 1. Arquitetura

### 1.1 Peças

| peça | onde | papel |
|---|---|---|
| `content/sound_look.json` | dados | irmão do `diorama_look.json`: classes de som, receitas por evento e ação, exceções por tipo, ambientes, vozes |
| `presentation/sound/cue_resolver.gd` | código puro | recebe o que a cena vê e devolve uma lista de **deixas** `{banco, ponto, ganho_db, tom, prioridade, atraso}`; testável sem áudio |
| `presentation/sound/sound_stage.gd` | cena | toca as deixas: vozes, limites, ambientes, ouvinte, música |

Nada disso é lido de volta pela simulação. Nenhum fim de áudio decide nada (mesma regra da animação em `AGENTS.md`). O som usa um `RandomNumberGenerator` próprio, fora da semente do jogo. Nomes de objetos ficam nos dados, por causa do guarda de conteúdo específico.

### 1.2 O que a cena precisa passar a ver

Hoje o `RunView` leva coisas, ato em curso, tempo e necessidades, mas **não os eventos**. A simulação já os registra em cada passo (`trace` → `committed_events`), e a cena descarta o `trace`. A costura é pequena: `RunView` ganha

- `events`: `{evento, tipo do alvo, tipo da ferramenta, ponto, desdobra_em_segundos}`. O ponto e o tipo são copiados na hora, porque o alvo pode deixar de existir (quebrou);
- `moment` (do PR #228): `watch`, `surprise`, `wonder`, `joy`, `frustration`, `anger`, `fear`, `sadness`, `longing`, `serenity`;
- `falls` / acontecimentos em curso (`HappeningStore`, #228), com o tempo que falta.

Os arquivos do diorama estão sendo alterados pelo #228, então a implementação do som deve começar depois que ele entrar.

### 1.3 Derivação genérica

**Classe de som do material**, por regras ordenadas sobre os traços que já existem em `core_composition.json` (família, dureza, densidade, `breaks`, `shine`), com exceção explícita quando necessário:

| classe | quem cai nela hoje |
|---|---|
| `wood` | madeira, osso |
| `stone` | pedra, sílex, coral, cerâmica |
| `glass` | vidro |
| `shell` | concha |
| `husk` | casca, casca verde |
| `metal` | ferro, latão |
| `soft` | pano, couro, fibra, folha, pena, papel, borracha, cera |
| `wet` | polpa, fungo, carne |
| `grain` | areia, terra, argila, sal, cinza |

**Depois a forma, o tamanho e o estado:**

- forma da família `hollow` (tigela, frasco, caixa, tubo) soma uma camada de ressonância (é o que faz o coco soar como coco);
- tamanho e peso (S/M/L × densidade) mudam tom e ganho: S tom 1,12 e −3 dB; M 1,0; L 0,88 e +2 dB;
- `moisture` encharcado abafa (tom 0,95, −2 dB) e soma um toque molhado; `decay` podre troca para `wet`;
- tipos sem partes (nascente, moita, marcos, animais, obras) recebem a classe direto em `sound_look.json`, como já ganham modelo em `diorama_look.json`.

**Receitas** (camadas), da mais específica para a mais geral: exceção por tipo → evento → traços do evento → ação → silêncio.

| gatilho | receita |
|---|---|
| `struck`, `struck_hard`, `tapped` | `hit:alvo` + `hit:ferramenta` (−8 dB); força muda o ganho |
| `split_open`, `chopped`, `thing_shattered`, `thing_cracked`, `thing_crumbled`, `thing_came_apart` | quebra por classe + `debris_settle` no fim do tempo que o evento leva (`unfolds`) |
| `came_down` (queda) | `fall_rustle` no começo, `hit:alvo` × chão quando o tempo acaba |
| `item_taken`, `laid_down` | `handle_pick` + `hit:alvo` bem baixo; volumoso (duas mãos) soma resmungo de esforço |
| `drank`, `ate`, `felt_sick` | ação de beber/comer; `felt_sick` chama a voz |
| `drive_in`, `chop`, `haft`, `lash`, `spread` | som de trabalho no **ritmo da pose** que a figura já usa (presentação marcando o compasso, nunca o contrário) |
| `shaken` + `rattles` | `rattle` |
| evento desconhecido com traço `loud`, `sudden` ou `destroys` | quebra genérica da classe do alvo |
| `shouted`, `cheered`, `talked`, momentos | voz (§3) |

**Passos:** o compasso vem da passada da figura; o piso vem dos polígonos de `first_island_ground.json` (areia, molhada, trilha, mata, bosque, rocha). Precisa de uma consulta "que chão há neste ponto".

**Ambiente por região e clima:** mar em emissores sobre os pontos do contorno da ilha mais próximos do ouvinte; folhas e pássaros nas manchas de mata e bosque; ondas em pedra na costa rochosa; água na nascente (volume segue a quantidade dela, para não soar cheia quando seca); vento global que sobe com o "gloom" do clima; chuva em camadas (base, sobre folhas, sob cobertura quando ele está abrigado); trovões em momentos sorteados na tempestade. O ambiente faz crossfade de 3 a 5 s entre climas.

### 1.4 Variação

3 a 8 tomadas por banco, sem repetir a última; tom ±4% (passos ±8%); volume ±2 dB; camadas de ambiente com durações primas (23 s, 31 s) para o conjunto não se repetir.

A variação é feita **em GDScript**, escolhendo arquivos `AudioStreamWAV`/Ogg comuns e ajustando `pitch_scale` e `volume_db`, e não com [`AudioStreamRandomizer`](https://docs.godotengine.org/en/4.7/classes/class_audiostreamrandomizer.html). Motivo: a exportação web toca em [modo *sample*](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_web.html), e pela leitura do [código 4.7](https://raw.githubusercontent.com/godotengine/godot/4.7-stable/servers/audio/audio_stream.h) um stream só vira sample se declarar que pode; o padrão é não. É uma inferência para confirmar num export de teste antes de fechar.

### 1.5 Espaço, câmera e zoom

A câmera usa perspectiva fraca e fica longe: cerca de 37 m no zoom inicial e muito mais com a lente fechada. Usar a câmera como ouvinte deixaria tudo distante e dependente da lente. Proposta: um [`AudioListener3D`](https://docs.godotengine.org/en/4.7/classes/class_audiolistener3d.html) **no ponto que a câmera olha**, girado junto com ela (esquerda da tela = esquerda do som) e elevado em `0,35 × altura da imagem`.

- Aproximar o zoom: o ouvinte desce, os detalhes ficam fortes.
- Afastar: os detalhes somem e uma camada "ilha inteira" (vento e mar distante) toma o lugar.
- A câmera precisa expor o ponto de foco (hoje é privado; `watched` é Wilson, não o foco ao arrastar).
- [`AudioStreamPlayer3D`](https://docs.godotengine.org/en/4.7/classes/class_audiostreamplayer3d.html): `unit_size` perto de 5, `max_distance` perto de 30 m, `panning_strength` perto de 0,7 para o panorama não ficar brusco. O filtro de distância deve ser validado na web.
- Mono para tudo que é posicional; estéreo só em ambiente geral, música e interface.

### 1.6 Prioridade e limite de vozes

Teto de 24 vozes (seguro para web e celular): ambientes 6, emissores pontuais 6, efeitos 8, passos 2, voz do Wilson 1, interface 1, música 1 (os grupos são tetos, não reservas). Ordem: voz > ameaça e sons `loud` > ações do Wilson > animais > mundo > detalhes de ambiente. Cheio, sai o de menor prioridade e mais distante. O mesmo banco não dispara duas vezes em menos de 80 ms. [`max_polyphony`](https://docs.godotengine.org/en/4.7/classes/class_audiostreamplayer3d.html) é 1 por padrão, então o palco mantém seu próprio conjunto de players.

### 1.7 Velocidade e pausa

- **Nunca** acelerar o áudio (`AudioServer.playback_speed_scale` mudaria o tom).
- 2× e 4×: os intervalos mínimos são em segundos **reais**; atrasos e tempos de queda são divididos pela velocidade; em 4× os passos são rareados e os detalhes de prioridade baixa caem. Sons de trabalho seguem o compasso da pose até um teto de 3 por segundo.
- Pausa: efeitos, voz e atrasos pendentes pausam (`stream_paused`); o ambiente continua 8 dB mais baixo (pergunta 4).

### 1.8 Buses, volume, loops e arquivos ausentes

- Buses: `Master` → `Music`, `Ambience`, `World`, `Voice`, `UI` ([AudioServer](https://docs.godotengine.org/en/4.7/classes/class_audioserver.html)). Volume e mudo por bus, gravados em `user://`, fora do save da partida. Sem efeitos de bus: não funcionam no modo sample da web, então o que precisar de eco (gruta) já vem no arquivo. Conferir no export que o volume por bus vale na web.
- Loops: Ogg com `loop` ligado para camas longas, WAV `Forward` para curtos ([importação](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/importing_audio_samples.html)). Emenda feita no tratamento, cruzando o fim com o começo (`ffmpeg acrossfade`); a geração do ElevenLabs também tem a opção `loop`. Todo loop é ouvido 3 voltas antes de entrar.
- **Arquivo ausente vira silêncio**, anotado uma vez numa lista `missing`, como o `DioramaWords` faz. Nunca há erro nem espera. Os testes headless verificam as deixas, não o som.
- Web: navegadores só tocam depois de um clique ou tecla; uma tela "clique para começar" resolve.

### 1.9 Esperas, contemplação e duas mãos

- **Coisas que levam tempo:** o evento já diz quantos segundos leva; a queda tem começo, meio em silêncio e impacto no fim, e o silêncio enquanto Wilson assiste é intencional.
- **Contemplação e passeio:** o ambiente sobe 3 dB em 2 s, os pássaros ficam um pouco mais frequentes, a voz no máximo suspira. Contemplação longa é candidata a música.
- **Reações:** cada `moment` chama um resmungo com chance própria.
- **Duas mãos:** pegar coisa volumosa tem esforço audível; largar para pegar outra tem um `laid_down` discreto, para o jogador notar o que ficou no chão.

## 2. Lista de sons

Voz está no §3. "var." é o número de arquivos a guardar; os créditos são de tabela, a 10 por segundo, com 50% de sobra para refazer (§5). A música entra na conta do §5.

| onda | famílias de som | arquivos | local | CC0 | ElevenLabs SFX | Music | créditos SFX (com 50% de sobra) |
|---|---|---|---|---|---|---|---|
| 1 | 27 | 104 | 18 | 35 | 51 | 0 | 3.750 |
| 2 | 29 | 106 | 19 | 6 | 81 | 0 | 2.165 |
| 3 | 10 | 25 | 10 | 0 | 8 | 7 | 533 |
| **total** | 66 | 235 | 47 | 41 | 140 | 7 | 6.448 |

### A. Ambiente e clima

| id | onda | var. | seg. | loop | fonte | créditos | prompt (inglês) ou método |
|---|---|---|---|---|---|---|---|
| `amb_surf_near` | 1 | 2 | 30 | sim | ElevenLabs SFX | 900 | Gentle small waves washing onto a sandy tropical beach, soft foam hiss, calm, close, no birds, no wind |
| `amb_surf_far` | 1 | 1 | 30 | sim | local | – | ruído filtrado com envelopes lentos (2 períodos primos) |
| `amb_wind` | 1 | 2 | 25 | sim | local | – | ruído passa-banda com rajadas lentas; ganho sobe com o tempo fechado |
| `amb_leaves` | 1 | 2 | 20 | sim | ElevenLabs SFX | 600 | Light breeze rustling palm fronds and broad tropical leaves, soft dry swishing, no birds, no water |
| `amb_forest_life` | 1 | 1 | 30 | sim | ElevenLabs SFX | 600 | Quiet tropical grove, faint insects and very distant soft birds, airy, sparse, calm |
| `bird_call` | 1 | 8 | 2 | não | CC0 | – | Freesound com filtro CC0: pássaros tropicais, chamadas curtas |
| `spring_water` | 1 | 1 | 20 | sim | ElevenLabs SFX | 400 | Small natural spring trickling into a shallow rocky pool, clear gentle babbling, close, seamless |
| `rain_base` | 1 | 1 | 30 | sim | local | – | gotas sintéticas densas sobre ruído suave |
| `rain_leaves` | 1 | 1 | 20 | sim | ElevenLabs SFX | 400 | Steady tropical rain pattering on large leaves, soft dense drops, no thunder, no wind |
| `thunder_far` | 1 | 3 | 6 | não | ElevenLabs SFX | 300 | Distant rolling thunder, deep soft rumble, long natural tail, no rain |
| `thunder_close` | 2 | 2 | 5 | não | ElevenLabs SFX | 150 | Close thunder crack followed by a heavy rolling rumble, natural, not cinematic |
| `rain_on_cover` | 2 | 1 | 15 | sim | ElevenLabs SFX | 300 | Rain drumming on a thatched palm roof heard from underneath, muffled soft patter |
| `waves_rocks` | 2 | 4 | 4 | não | ElevenLabs SFX | 240 | Single ocean wave slapping against coastal rocks, splash and draining water, natural |
| `tide_pool` | 2 | 1 | 15 | sim | ElevenLabs SFX | 300 | Tiny tide pool, small water movements and occasional soft bubbles among rocks |
| `cave_air` | 3 | 1 | 20 | sim | ElevenLabs SFX | 400 | Faint hollow wind at a cave entrance with rare distant water drips, subtle |
| `drip` | 3 | 5 | 1 | não | local | – | seno com queda de altura + ressonância |

### B. Passos e movimento

| id | onda | var. | seg. | loop | fonte | créditos | prompt (inglês) ou método |
|---|---|---|---|---|---|---|---|
| `step_sand` | 1 | 5 | 0,5 | não | ElevenLabs SFX | 40 | Single barefoot step on dry soft sand, close, quiet grainy crunch |
| `step_wet_sand` | 1 | 5 | 0,5 | não | ElevenLabs SFX | 40 | Single barefoot step on wet packed beach sand, soft squelch, close |
| `step_leaves` | 1 | 5 | 0,5 | não | ElevenLabs SFX | 40 | Single barefoot step on forest floor with dry leaves and soil, soft crunch, close |
| `step_rock` | 1 | 5 | 0,5 | não | ElevenLabs SFX | 40 | Single barefoot step on flat rock, soft dry slap, close |
| `step_grass` | 1 | 5 | 0,5 | não | CC0 | – | Kenney, pacotes de áudio CC0 (passos em grama) |
| `cloth_move` | 1 | 6 | 0,6 | não | CC0 | – | Kenney RPG Audio (tecido) |
| `sit_lie` | 2 | 4 | 1 | não | ElevenLabs SFX | 60 | Person settling down onto sand, soft body and cloth movement, gentle |

### C. Impactos por material (servem a qualquer objeto)

| id | onda | var. | seg. | loop | fonte | créditos | prompt (inglês) ou método |
|---|---|---|---|---|---|---|---|
| `hit_wood` | 1 | 5 | 0,6 | não | CC0 | – | Kenney Impact Sounds (madeira) |
| `hit_stone` | 1 | 5 | 0,5 | não | local | – | síntese modal + clique de ruído |
| `hit_husk_hollow` | 1 | 5 | 0,6 | não | local | – | síntese modal de cavidade (toc de coco) |
| `hit_soft` | 1 | 5 | 0,5 | não | CC0 | – | Kenney Impact Sounds (macio): pano, couro, fibra, folha, borracha |
| `hit_sand` | 1 | 4 | 0,5 | não | ElevenLabs SFX | 30 | Small heavy object dropping onto soft sand, muffled thump, close |
| `hit_water` | 1 | 4 | 1 | não | ElevenLabs SFX | 60 | Small object plopping into shallow water, short natural splash, close |
| `hit_metal` | 2 | 5 | 1,5 | não | local | – | síntese modal (parciais inarmônicas, cauda longa) |
| `hit_glass` | 2 | 4 | 0,8 | não | local | – | síntese modal aguda |
| `hit_shell` | 2 | 4 | 0,6 | não | local | – | síntese modal curta e seca |
| `hit_flesh` | 2 | 3 | 0,5 | não | ElevenLabs SFX | 25 | Soft wet fruit pulp squish on impact, short, close |

### D. Ações de Wilson

| id | onda | var. | seg. | loop | fonte | créditos | prompt (inglês) ou método |
|---|---|---|---|---|---|---|---|
| `handle_pick` | 1 | 6 | 0,5 | não | CC0 | – | Kenney RPG Audio (manusear); o material entra por cima com hit_* bem baixo |
| `eat_crunch` | 1 | 5 | 1,5 | não | ElevenLabs SFX | 120 | Person taking a bite of crisp fruit and chewing twice, natural, close, no voice |
| `drink_sip` | 1 | 4 | 1,5 | não | ElevenLabs SFX | 90 | Person sipping water from a coconut shell, two soft gulps, close, no voice |
| `swing_whoosh` | 1 | 4 | 0,5 | não | local | – | ruído com filtro varrendo |
| `split_husk` | 2 | 4 | 1 | não | ElevenLabs SFX | 60 | Coconut cracking open with a rock, sharp woody crack and small liquid splash |
| `break_wood` | 2 | 4 | 1,2 | não | ElevenLabs SFX | 72 | Old wooden crate breaking apart, dry splintering crack and planks falling on sand |
| `shatter_glass` | 2 | 3 | 1,2 | não | ElevenLabs SFX | 60 | Small glass bottle shattering on rock, short bright natural break |
| `crack_stone` | 2 | 3 | 1 | não | ElevenLabs SFX | 50 | Rock cracking into pieces, dry heavy crack and small fragments tumbling |
| `crumble` | 2 | 3 | 1,2 | não | ElevenLabs SFX | 60 | Brittle lump crumbling into grains and small bits, soft dry rustle |
| `tear` | 2 | 3 | 0,8 | não | ElevenLabs SFX | 40 | Wet plant fiber and leaf tearing apart, short, close |
| `rattle` | 2 | 4 | 0,8 | não | ElevenLabs SFX | 49 | Small dry seeds rattling inside a hollow gourd, two quick shakes |
| `tie_cord` | 2 | 4 | 1,5 | não | ElevenLabs SFX | 90 | Rough natural rope being pulled tight and knotted, fibrous creak |
| `lay_leaves` | 2 | 4 | 1,2 | não | ElevenLabs SFX | 72 | Large dry palm leaves being laid and patted into place, papery rustle |
| `drive_stake` | 2 | 4 | 0,6 | não | ElevenLabs SFX | 36 | Wooden stake being struck into sand with a stone, dull solid knock |
| `chop_wood` | 2 | 4 | 0,6 | não | ElevenLabs SFX | 36 | Stone hatchet chopping into a green palm trunk, dull fibrous thock |
| `lick` | 3 | 2 | 0,6 | não | ElevenLabs SFX | 18 | Comical single tongue lick, short, wet, close |

### E. Quedas e esperas (algo que leva tempo)

| id | onda | var. | seg. | loop | fonte | créditos | prompt (inglês) ou método |
|---|---|---|---|---|---|---|---|
| `fall_rustle` | 1 | 4 | 1,5 | não | ElevenLabs SFX | 90 | Heavy fruit breaking loose and rustling down through palm leaves, no impact at the end |
| `creak_give` | 2 | 3 | 1,5 | não | ElevenLabs SFX | 75 | Palm trunk or wooden frame creaking as it starts to give way, slow strain |
| `debris_settle` | 2 | 4 | 1 | não | ElevenLabs SFX | 60 | Small wooden and stone debris settling on sand, sparse little clicks |

### F. Animais

| id | onda | var. | seg. | loop | fonte | créditos | prompt (inglês) ou método |
|---|---|---|---|---|---|---|---|
| `parrot_squawk` | 2 | 6 | 1 | não | ElevenLabs SFX | 90 | Cheeky tropical parrot squawk, short, expressive, close, no other birds |
| `parrot_chatter` | 2 | 5 | 1,5 | não | ElevenLabs SFX | 120 | Parrot muttering and clicking to itself, mischievous curious chatter, no human words |
| `wing_flap` | 2 | 4 | 1 | não | ElevenLabs SFX | 60 | Medium bird taking off, a few quick soft wing flaps, close |
| `gull_cry` | 2 | 6 | 1,5 | não | CC0 | – | Freesound com filtro CC0: gaivota |
| `crab_skitter` | 2 | 4 | 1 | não | ElevenLabs SFX | 60 | Small crab legs skittering on rock, fast tiny dry clicks |
| `crab_snip` | 3 | 3 | 0,5 | não | ElevenLabs SFX | 25 | Tiny crab claw snapping twice, crisp small clicks |

### G. Interface e balão

| id | onda | var. | seg. | loop | fonte | créditos | prompt (inglês) ou método |
|---|---|---|---|---|---|---|---|
| `ui_click` | 2 | 3 | 0,5 | não | local | – | bloco de madeira sintético |
| `balloon_pop` | 2 | 3 | 0,5 | não | local | – | bolha suave (seno ascendente) |
| `ui_speed` | 3 | 3 | 0,5 | não | local | – | três tiques em alturas diferentes |

### H. Raros e música

| id | onda | var. | seg. | loop | fonte | créditos | prompt (inglês) ou método |
|---|---|---|---|---|---|---|---|
| `bell_ring` | 3 | 2 | 3 | não | local | – | síntese modal longa |
| `conch_horn` | 3 | 2 | 3 | não | ElevenLabs SFX | 90 | Soft conch shell horn blown once, warm low tone, natural, distant |
| `music_discovery` | 3 | 3 | 6 | não | ElevenLabs Music | – | Short warm ukulele and marimba phrase, curious and bright, ends resolved, no drums |
| `music_achievement` | 3 | 2 | 10 | não | ElevenLabs Music | – | Gentle tropical celebration, ukulele, marimba, light hand percussion, warm, ends cleanly |
| `music_serenity` | 3 | 2 | 30 | não | ElevenLabs Music | – | Very sparse slow nylon guitar and soft pads, peaceful seaside evening, lots of space |


Os pacotes Kenney são indicados como CC0 pelas fontes encontradas, mas o site recusou minha leitura: confirmar o `license.txt` de cada pacote baixado. No [Freesound](https://freesound.org/help/faq/), usar só arquivos cuja página diga CC0 (o filtro amplo também traz CC-BY), e é preciso ter conta para baixar.

## 3. A voz do Wilson

### 3.1 Direção aprovada pelo operador

| item | valor |
|---|---|
| voz | "Ozzy - Quirky Comedy Voice" (biblioteca compartilhada, categoria `professional`) |
| `voice_id` | `VjgsT5aF5XmdS15rVG4F` |
| modelo | `eleven_v4`, sem `voice_settings` |
| teste | uma tomada de cada, 151 créditos pelas quatro |

Textos aprovados (copiar exatamente):

```text
curious:     [curious] Hmm? ... Mabo ru tikela? Noma peru... ti lu?
frustrated:  [frustrated] [groans] Arrgh! Mabo, mabo, MABO! Ti ka nu... brruh pelata. [sighs]
celebrating: [excited] Ha! HA! Tikela! Noma tikela, ba-ru! [laughs] Wee hoo!
mumbling:    [mumbling to himself] Mm... peru noma... ti lu, ti lu... [hums softly] ...mabo ke? Nah. Ru tipa... mm-hm.
```

### 3.2 A língua inventada

Construída só sobre essas sílabas; é original, sem imitar Simlish nem palavras de outro jogo.

- **Palavras-base:** `mabo` (coisa, "isso aí"), `tikela` (achado, deu certo), `noma` (então, mas), `ti lu` (ladainha pensativa), `ru` (ligação), `ka nu` (negação, irritação), `pelata` (queixa), `ba-ru` (festa), `ru tipa` (conclusão).
- **Derivadas para variar:** `mabolu`, `tikanu`, `nomaru`, `ketiba`, `pelu`, `lomi`, `baruke`.
- Os "significados" servem só para escrever falas coerentes: a repetição de `mabo` e `tikela` faz o jogador sentir que é uma língua. Nada é mostrado nem prometido na tela.
- **A emoção vem da melodia:** pergunta sobe, satisfação desce e arrasta, irritação é curta com maiúscula numa palavra, festa sobe em degraus, contemplação tem reticências.

### 3.3 Falas por momento

Os resmungos curtos (coluna 2) são o dia a dia; as frases (coluna 3) são o "pensar alto".

| momento | resmungos curtos | pensar alto | onda |
|---|---|---|---|
| curiosidade / `wonder` | `[curious] Hmm?` · `[curious] Mabo?` · `[curious] Oh? Tikanu?` | o texto `curious` aprovado · `[curious] Ketiba... mabo lomi? Ru, ru... ti lu.` | 1 |
| surpresa | `[surprised] Oh!` · `[gasps] Mabo!` · `[surprised] Wha-ta?!` | — | 1 |
| frustração / raiva | `[frustrated] [sighs] Mm.` · `[annoyed] Ka nu!` · `[groans] Pelata...` | o texto `frustrated` aprovado · `[grumbling] Noma ka nu, ka nu... mabo pelu. [sighs]` | 1 |
| alegria | `[excited] Ha-ha!` · `[happy] Tikela!` · `[chuckles] Ba-ru.` | o texto `celebrating` aprovado · `[proud] Noma ru tipa! Tikela, tikela. [chuckles]` | 1 |
| esforço (pesado, golpe) | `[straining] Hnnng.` · `[exhales] Hup!` · `[grunts] Mmf!` | — | 1 |
| satisfação (comeu, bebeu) | `[satisfied] Mmm.` · `[exhales] Haa...` · `[happy] Mm, tikela.` | — | 1 |
| nojo / passou mal | `[disgusted] Bleh!` · `[groans] Uugh, ka nu...` | — | 2 |
| medo | `[scared] Ah!` · `[nervous] Mabo... mabo?` | — | 2 |
| cansaço | `[tired] [yawns] Hmaa...` · `[tired] [sighs] Lomi...` | `[tired] Noma... ti lu... [yawns] ru tipa.` | 2 |
| contemplação / `serenity` | `[softly] [sighs] Haaah.` · `[hums softly] Mm-mm...` | `[softly] Mm... lomi noma... ti lu... [hums softly]` | 2 |
| saudade / tristeza | `[sad] [sighs] Mm.` | `[sad] Noma... mabo ru... ka nu. [sighs]` | 3 |
| falando com um objeto | `[friendly] Mabo!` | o texto `mumbling` aprovado · `[whispers] Ti lu, mabo... noma ka nu pelata. Ru? Ru.` | 2 |

### 3.4 Com que frequência

- Resmungo: intervalo mínimo de 10 s reais; chance por momento (surpresa 80%, pegar coisa comum 10%). Nunca dois iguais seguidos.
- Pensar alto: **raro**, no máximo um a cada 4 minutos reais, só em descoberta, obra terminada, falha repetida, contemplação longa ou conversa com objeto, e mesmo então com chance de 50%. Toca junto com o balão de pensamento, que já existe.
- Em 4× valem os mesmos intervalos reais.

### 3.5 Caminhos comparados

| caminho | serve para | limites |
|---|---|---|
| **Fala com `eleven_v4` + tags** (aprovado) | resmungos e frases, mesma voz | falas de uma ou duas palavras tendem a sair instáveis: gerar 2 ou 3 tomadas e escolher; uma tag pode virar efeito sonoro ou ser lida; sem semente nem velocidade no v4; o sotaque pode puxar para o inglês ([boas práticas](https://elevenlabs.io/docs/overview/capabilities/text-to-speech/best-practices)) |
| **[Voice Changer](https://elevenlabs.io/docs/overview/capabilities/voice-changer)** (speech-to-speech) | quando a melodia precisa ser exata: alguém grava e a voz vira a do Wilson, mantendo risos e suspiros | 1.000 créditos por minuto; precisa de gravação limpa; resmungo sem sílaba pode converter mal (testar) |
| **[Voice Design](https://elevenlabs.io/docs/overview/capabilities/voices)** | criar uma voz própria como reserva | cobra pelos caracteres do texto de prévia; a tabela não informa a taxa |
| **Efeitos sonoros** | esforço físico genérico | não mantém a mesma voz entre gerações: não usar para Wilson |
| **Local: sintetizar** | nada | síntese de formantes soa robótica; não há motor de TTS instalado |
| **Local: gravar e processar** (ffmpeg `rubberband`) | alternativa gratuita com boa melodia | depende de alguém gravar; qualidade do microfone |

Truque útil e gratuito: variação de ±1 semitom com `ffmpeg rubberband` multiplica as tomadas aprovadas. Para depois: o Gerald "imitar" o Wilson tocando uma fala já gravada, mais aguda e rápida, sem gerar nada.

### 3.6 Voz de biblioteca num jogo publicado

Conferido em 2026-12-26 no [adendo da Voice Library](https://elevenlabs.io/vla) (21/12/2026) e nos [termos de uso](https://elevenlabs.io/terms-of-use) (09/10/2026). Leitura de um assistente, não parecer jurídico.

- **Se o dono retirar a voz:** quem já a adicionou continua usando pelo prazo de aviso que o dono escolheu, que ele pode aumentar, mas não reduzir.
- **Arquivos já gerados:** o que foi gerado antes do fim do prazo continua existindo e utilizável.
- **Ponto sem resposta:** a ElevenLabs pode remover uma voz por decisão própria, com ou sem aviso, e essa cláusula não fala dos arquivos já gerados.
- **Plano:** uso comercial exige plano pago (Starter atende); o plano grátis não permite. Gerar tudo enquanto o plano for pago.
- **Não sei o prazo de aviso da Ozzy** (o conector não mostra) nem se ela tem tarifa própria: conferir na página da voz no site.

Recomendação: adicionar a voz a "My Voices" já (hoje o espaço tem 0 vozes adicionadas), gerar e guardar **cedo** o conjunto completo de falas, registrar texto e data de cada uma. Uma voz própria via Voice Design como reserva só se o prazo de aviso for curto; trocar de voz depois significa regravar tudo (cerca de 2 mil créditos de tabela).

### 3.7 Amostras seguintes (baratas, antes do pacote)

Mesma voz e modelo, sem `voice_settings`, uma tomada cada:

```text
surprise:  [surprised] Oh! ... [gasps] Mabo! Tikanu?!
effort:    [straining] Hnnng... [exhales] Hup! [grunts] Mmf!
serenity:  [softly] [sighs] Haaah... lomi noma... ti lu... [hums softly]
short:     [curious] Hmm?
```

A última testa o pior caso (fala curtíssima). Mais três efeitos, com `prompt_influence` 0.3: `step_sand` (0,5 s), `parrot_squawk` (1 s) e `amb_surf_near` (10 s, `loop`), usando os prompts do §2. Custo: cerca de 200 créditos de voz e 115 de efeitos pelo preço de tabela.

## 4. O que dá para fazer localmente

Instalado: Python 3.12 com `numpy` e `scipy` (gravação WAV via `scipy.io.wavfile`), `ffmpeg` 9.0.1 (`loudnorm`, `rubberband`, `silencedetect`, `anoisesrc`, `libvorbis`), Godot. Não há `sox`, `csound`, SuperCollider nem motor de TTS. Nada precisa ser instalado. Os geradores ficam em `assets/generators/audio/`, com semente, como os do Blender.

| fica bom | como | fica razoável (ouvir antes) | **não** fica bom |
|---|---|---|---|
| pedra, metal, vidro, concha, coco oco, cliques de interface | síntese modal (parciais amortecidas + ruído) | mar distante, chuva, vento, gota, *whoosh* | pássaros, papagaio, gaivota, voz, comer, beber, passos em areia ou folha, quebra de madeira, música |

Se uma síntese local não passar na escuta, o item vai para o ElevenLabs.

## 5. ElevenLabs: geração, custo e formato

**Catálogo pronto:** `assets/generators/audio/elevenlabs_catalogue.json` (95 itens: id, onda, tipo, prompt ou fala exata, modelo, parâmetros, duração, arquivos a guardar, tentativas previstas, loop, nomes). `estimate_cost.py`, ao lado, refaz a conta abaixo sem chamar nada.

**Como se cobra** (simulações do conector em 2026-12-26, com `estimate_only`; nada foi gasto):

| tipo | preço de tabela | pelo conector hoje | depende de |
|---|---|---|---|
| fala (`eleven_v4`) | 1 por caractere | 0,5 por caractere | caracteres, **incluindo as tags**, × tomadas |
| efeito (`sfx v3`) | 10 por segundo | 5 por segundo | segundos × tomadas; o tamanho do prompt e o `loop` não mudam |
| música (`music v2.5`) | 25 por segundo | 12,5 por segundo | segundos × tomadas; sem duração, cobra 60 s |

O operador está certo sobre as falas: é por caractere. Efeitos e música são por tempo. O teste de voz confere: 302 caracteres, 151 créditos.

**Total do catálogo** ("uma de cada" = sem refazer nada; "com sobra" = 1,5 tentativa por efeito e música, 2 por fala). As 4 amostras aprovadas não são cobradas de novo.

| onda | tipo | arquivos | uma de cada: tabela | uma de cada: com 50% | com sobra: tabela | com sobra: com 50% |
|---|---|---|---|---|---|---|
| 1 | fala | 30 | 580 | 290 | 1.160 | 580 |
| 1 | efeitos | 51 | 2.235 | 1.118 | 3.750 | 1.875 |
| **1** | **total** | **81** | **2.815** | **1.408** | **4.910** | **2.455** |
| 2 | fala | 17 | 413 | 206 | 826 | 413 |
| 2 | efeitos | 81 | 1.317 | 658 | 2.164 | 1.082 |
| **2** | **total** | **98** | **1.730** | **865** | **2.990** | **1.495** |
| 3 | fala | 3 | 69 | 34 | 138 | 69 |
| 3 | efeitos | 8 | 287 | 144 | 533 | 266 |
| 3 | música | 7 | 2.450 | 1.225 | 3.750 | 1.875 |
| **3** | **total** | **18** | **2.806** | **1.403** | **4.421** | **2.210** |
| **tudo** | | **197** | **7.351** | **3.676** | **12.321** | **6.160** |

**Cabe.** Há 28.939 créditos (31.037 menos 2.098 usados; renova em 2027-01-23). Tudo, com sobra e sem desconto, usa 43% disso.

**Desconto de 50%:** promoção de lançamento do conector (MCP), aplicada na cobrança "enquanto durarem as vagas com desconto". A ferramenta só informa vagas para imagem (50) e vídeo (10); para fala, música e efeitos não diz quantidade nem data. Só vale gerando pelo conector. Não planejar contando com ela.

**Uma divergência a confirmar.** A [página de preços](https://elevenlabs.io/pricing) informa 40 por segundo em efeitos, quatro vezes o que o conector simula. Na primeira geração real, fazer um só efeito longo (`amb_leaves`, 20 s) e ler o saldo: deve cair 100 (ou 200 sem desconto). Se cair muito mais, parar. No pior caso (40/s, sem desconto) o total iria a cerca de 31.700, pouco acima do saldo; a onda 1 (~16.200) ainda caberia.

**Onde economizar, se preciso:** música (30% do total a preço de tabela; cortar `music_serenity`, ou usar CC0); menos tentativas nas falas curtas; menos variações de passos; camas longas em 15 s em vez de 30 s; mar, ondas e gotejamento por síntese local.

**Formato.** Baixar o melhor que o plano der: WAV 48 kHz em efeitos sem loop quando disponível, senão MP3 128 kbps (a [API](https://elevenlabs.io/docs/api-reference/text-to-sound-effects/convert) reserva PCM/WAV 44,1 kHz ao plano Pro). O original fica intocado; o que o jogo usa é derivado:

| uso | formato no jogo |
|---|---|
| efeitos curtos posicionais | WAV 16 bits mono 44,1 kHz, importado como QOA |
| camas de ambiente | Ogg Vorbis ~96 kbps |
| voz | Ogg Vorbis mono ~64 kbps |
| música | Ogg Vorbis ~128 kbps estéreo |

Estimativa do total no jogo: cerca de 12 MB.

**Volume.** Mix final perto de −18 LUFS integrados, pico real −1 dBTP. Por arquivo: camas −30 LUFS; música −23 LUFS; voz −20 LUFS; efeitos curtos com pico em −6 dBFS (LUFS não mede bem menos de 3 s) e equilíbrio final pelo ganho no `sound_look.json`.

**Nomes e pastas.** `snake_case`, `{banco}_{NN}.{ext}`, igual ao `id` das tabelas:

```text
assets/generators/audio/          geradores locais (versionados)
assets/source/audio/              originais (.gdignore)
assets/audio/{ambience,world,actors,voice,ui,music}/step_sand_01.wav
assets/audio/manifest.json        proveniência
assets/audio/LICENSES.md
```

**Proveniência.** Uma entrada por arquivo: `file`, `sha256`, `source` (`local` | `elevenlabs` | `cc0`), `license`, data, e conforme a origem: script e semente; modelo, texto ou prompt exato, parâmetros, `voice_id` e plano da conta; ou autor, URL, licença lida e nome do pacote. Cortes e tratamentos anotados. Um teste simples pode exigir que todo arquivo em `assets/audio/` esteja no manifesto. `docs/ASSET_PIPELINE.md` ganha um parágrafo quando isso for implementado.

## 6. Licença e repositório público

- Pelos [termos de efeitos sonoros](https://elevenlabs.io/sound-effects-terms) (18/12/2026): em plano pago o resultado pode ir dentro de um jogo, mas **não** pode ser distribuído ou disponibilizado como arquivo de áudio isolado, nem como parte de biblioteca de sons. Atribuição não é exigida.
- Este repositório é **público**. Commitar os arquivos brutos ou tratados do ElevenLabs os deixaria baixáveis um a um.
- Os termos gerais dizem que o resultado é do usuário e não trazem a mesma frase para voz; por prudência, tratar voz igual.
- Arquivos sintetizados localmente e CC0 podem ser públicos.

## 7. Ordem de implementação sugerida

1. Depois do #228: `events`, `moment` e quedas no `RunView`; `cue_resolver` com testes; buses e volumes.
2. Export web mínimo para confirmar modo sample, volume por bus e áudio posicional.
3. Onda 1: geradores locais, CC0, ElevenLabs; escuta do operador na ilha.
4. Ondas 2 e 3.

## 8. Perguntas em aberto

1. **Onde guardar o áudio do ElevenLabs, com o repositório público?** Recomendo um repositório privado só para o áudio, copiado para `assets/audio/` (ignorado no público); sem ele o jogo roda em silêncio nesses sons. A alternativa é tornar o repositório privado.
2. **Gerar a onda 1?** Recomendo sim, começando por um efeito só para conferir a cobrança (§5). O plano Starter basta.
3. **Baixar os pacotes CC0** (Kenney e Freesound; o Freesound pede conta sua). Recomendo autorizar a lista exata, com nome, origem e tamanho, na hora da implementação.
4. **Ambiente durante a pausa?** Recomendo continuar, 8 dB mais baixo.
5. **`peru` nas falas aprovadas** soa como a palavra em português. Recomendo manter as amostras aprovadas e, nas falas novas, usar `pelu`; se incomodar na ilha, regravar as duas.
6. **Voz reserva?** Recomendo decidir depois de ver o prazo de aviso da Ozzy.
7. **Música na onda 3?** Recomendo sim, poucas peças (descoberta, obra pronta, serenidade longa), no máximo uma a cada 6 minutos reais.
