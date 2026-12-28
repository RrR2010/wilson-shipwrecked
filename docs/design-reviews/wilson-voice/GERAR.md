# Como gerar e estender as falas do Wilson

Guia para acrescentar ou mudar falas sem quebrar o que já existe. O texto das falas fica neste repositório (público); **o áudio fica só no repositório privado `wilson-shipwrecked-audio`**.

## Os arquivos

| arquivo | o que guarda | quando mexer |
|---|---|---|
| `lexico.txt` | dicionário: `palavra\|sentido\|origem` | palavra nova |
| `falas.txt` | falas por cara: `@cara\|tag\|título` e linhas `intenção\|pensamento\|fala` | fala de emoção |
| `intencoes.txt` | falas de ação, com um 4º campo: o ícone em `assets/icons/thought/` | fala de intenção |
| `expressao.txt` | por grupo: tag de tom dos graus 1, 2 e 3, e um item `grau[:som]` por fala | grau, tag ou som |
| `build.py` | confere tudo e escreve `README.md` e `falas.json` | regra nova |
| `content/wilson_lines.json` | catálogo do jogo, também escrito por `build.py` | não editar |
| `importar.py` | baixa os áudios prontos e registra no repositório privado | mudança no fluxo de áudio |

`README.md`, `falas.json` e `content/wilson_lines.json` são gerados: não editar à mão.

## Regras da língua

1. **Um sentido por palavra** e uma palavra por sentido. Verbo e substantivo da mesma ideia dividem a palavra (`muni`: comer e comida).
2. Sílabas abertas, vogais a e i o u, consoantes p b t k m n l r (s, d, w, h, y, G raras). Sem encontros consonantais, fora interjeições. Tônica na penúltima.
3. `-lu` pequeno ou querido; `-ta` grande ou forte; repetir intensifica; `ka` nega; `ke` pergunta; `nu` enfatiza; `ru` é "e".
4. Juntar palavras antes de criar outra (`toka paki`: chutar).
5. A fala tem mais ou menos as mesmas sílabas do pensamento (folga de 2, ou 35% nas longas).

## Graus, tags e sons

- **Grau:** 1 leve (intensidade abaixo de 0,4), 2 médio, 3 forte (0,8 ou mais), os mesmos cortes das caras.
- **Tag de tom:** `[curious]`, `[excited]`... uma por grau em cada grupo de `expressao.txt`. Só o neutro de grau 2 vai sem tag.
- **Som:** `2:[sighs]` antes da fala, `2:[sighs]>` depois; som escrito é igual (`3:Arrgh!`). Nem toda fala precisa.
- Tags e sons contam como caracteres cobrados. A lista do que o `eleven_v4` entende está no `README.md`.

## Acrescentar ou mudar falas

1. Escrever a linha **no fim do grupo** em `falas.txt` ou `intencoes.txt`, e o item dela no fim da linha do mesmo grupo em `expressao.txt`. O id do áudio é `line_<grupo>_<posição>`: inserir no meio ou reordenar muda os ids seguintes.
2. Palavra nova entra em `lexico.txt` e, se estiver numa fala gravada, não muda de sentido.
3. `python build.py`: se algo estiver errado, ele para e diz o quê; se uma fala antiga mudou, ele lista os ids a regravar.
4. Grupo novo: cabeçalho `@nome|tag|Título` nas falas e `@nome|tag1|tag2|tag3` em `expressao.txt`.

## Gerar o áudio

Gastar créditos precisa do sim do dono, com o custo à vista.

| configuração | valor |
|---|---|
| voz | Ozzy - Quirky Comedy Voice (`VjgsT5aF5XmdS15rVG4F`), da Voice Library |
| modelo | `eleven_v4`, sem `voice_settings`, sem semente |
| saída | `mp3_44100_128` |
| tomadas | 1 por fala |
| custo | 0,5 crédito por caractere (com o desconto de 50% do conector; sem ele, 1) |

1. `python importar.py <repo privado>` lista as falas sem áudio em lotes de 20, já no formato de lista de texto, com o custo aproximado.
2. No ElevenLabs (conector ou Flows): um nó de lista de texto por lote, um nó TTS com a voz e o modelo acima, ligação em modo "each", 1 geração.
3. Rodar **um lote por vez** e manter **lotes de 20**: a resposta de status traz no máximo 20 links por lote. Vários lotes juntos, ou um de 64, dão erro 429 (fila cheia); o erro não cobra.
4. Salvar a resposta de `creative_get_flow_run_status` de cada lote num `.json`.
5. `python importar.py <repo privado> lote1.json lote2.json ...`: guarda o MP3 original em `assets/source/audio/`, converte para OGG em `assets/audio/voice/`, escreve o manifesto e cria a cópia nivelada (-17 LUFS) em `assets/game/`. Os links expiram em cerca de um dia; consultar o status de novo dá links novos, sem custo. Se um lote tiver mais de 20, `creative_get_generations` (4 por chamada) dá os links que faltam, mas no domínio `elevenlabsusercontent.com`, que precisa estar liberado na rede.
6. `python importar.py <repo privado> --page ouvir_falas.html` monta uma página com todas as falas e os players, para conferir. É para uso próprio: não publicar.

Para refazer só uma fala ruim, gere a linha de novo e, antes de importar, apague a entrada dela em `assets/audio/manifest.json`.

## Licença

Uso comercial pede plano pago na hora de gerar. A voz é de um terceiro: o dono pode retirá-la (o que foi gerado antes continua utilizável) e a ElevenLabs pode removê-la. Os detalhes estão em `LICENSES.md` no repositório privado.

## O serviço de fala e pensamento no jogo

- `content/wilson_lines.json`: o catálogo do jogo, gerado por `build.py` (id, chave, grau, pensamento, ícone). Chave é a cara ou a ação; o grau já diz se é leve ou forte.
- `content/wilson_speech.json`: a ligação, editada à mão. `acts` e `events` dizem que chave cada ação e acontecimento usa, `idle` diz o que ele pensa parado (regras em ordem, por hora, necessidade ou emoção), `aliases` dá outro nome a uma chave, e há o corte dos graus e a frequência das falas de intenção.
- `src/infrastructure/presentation/speech/speech_lines.gd`: o serviço. `pick(nome, força)` devolve uma fala ou `{}`; nome sem fala não diz nada e o jogo segue como antes, com o grunhido.
- No jogo: `sound.say("joy", 0.9)` faz o Wilson falar; o sinal `sound.said` entrega a linha a quem quiser escrevê-la (hoje, a legenda sobre a cabeça).

Para uma emoção ou ação nova: acrescente as falas, rode `build.py`, gere o áudio e, se o nome do jogo for diferente do da chave, inclua-o em `acts`, `events` ou `aliases`. Sem áudio, a legenda já aparece.
