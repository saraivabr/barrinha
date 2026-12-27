# Deixe do seu jeito

[English](CONFIGURE.md)

Tudo fica em `~/Library/Application Support/Barrinha/`. Nada disso vai para o repositório.

## As suas regras

Arquivo `regras.json`, criado na primeira vez com três exemplos. Mudou e salvou? Já vale.

| Campo | Para quê |
|---|---|
| `nome` | o aviso que aparece |
| `padrao` | o que procurar, em [expressão regular](https://developer.apple.com/documentation/foundation/nsregularexpression) |
| `motivo` | por que você decidiu isso |
| `contexto` | opcional: só vale se isto também estiver no texto |
| `exceto` | opcional: não vale se isto estiver no texto |
| `minimo` | opcional: avisa quando o número achado for menor que este |

Um preço mínimo, com exceção:

```json
{
  "nome": "Consultoria custa no mínimo R$ 500",
  "padrao": "R\\$\\s*([\\d.,]+)",
  "contexto": "consultoria",
  "exceto": "ong|escola pública",
  "minimo": 500,
  "motivo": "Decidido em janeiro, depois de refazer as contas."
}
```

Não sabe escrever o padrão? Peça a uma IA: *"escreva esta regra no formato do Guardião da Barrinha"* e cole a tabela acima.

## O resto

Copie [`config.exemplo.json`](../recursos/config.exemplo.json) para `config.json` naquela pasta, apague o que não usa e reabra a Barrinha. Todo campo é opcional.

| Campo | Para quê |
|---|---|
| `nome` | como o seu agente deve chamar você |
| `agente` | nome, programa e o que dizer quando ele recebe |
| `voz` | id da voz e **caminho** do arquivo com a chave da ElevenLabs |
| `publico` | para quem são os seus vídeos (Vira Reel) |
| `conteudo` | pastas com roteiros e legendas (Já falei disso?) |
| `notas` | pastas com notas em Markdown (Raio-X e Máquina do tempo) |
| `telas` | pastas com resumos de tela, em Markdown, com a data no começo do nome |
| `modelo` | modelo do Claude Code; o padrão é `sonnet` |

Guarde a chave em um arquivo só seu (`chmod 600`), nunca dentro do `config.json`.

## O seu agente

"Manda pro agente" entrega o pedido a qualquer programa que leia a entrada padrão. Terminou com código 0? A Barrinha entende que chegou. Qualquer outro código mostra o erro na tela.

O mais simples possível, que guarda os pedidos em um arquivo:

```bash
#!/bin/bash
set -e
{ date; cat; echo; } >> "$HOME/pedidos.txt"
```

Torne executável com `chmod +x` e aponte o `programa` para ele. Trate o texto como dado: não use em `eval` nem monte um comando com ele. O limite é de 40 segundos, então, se o agente demora, receba o pedido e trabalhe em segundo plano.
