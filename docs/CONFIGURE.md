# Make it yours

[Português](CONFIGURAR.md)

Everything lives in `~/Library/Application Support/Barrinha/`. None of it goes to the repository. Field names are in Portuguese, because the same file serves both languages.

## Your rules

File `regras.json`, created the first time with three examples. Saved a change? It already counts.

| Field | What it is for |
|---|---|
| `nome` | name: the warning you see |
| `padrao` | pattern: what to look for, as a [regular expression](https://developer.apple.com/documentation/foundation/nsregularexpression) |
| `motivo` | reason: why you decided this |
| `contexto` | optional: only applies if this is also in the text |
| `exceto` | optional: does not apply if this is in the text |
| `minimo` | optional: warns when the number found is below this |

A minimum price, with an exception:

```json
{
  "nome": "Consulting starts at $500",
  "padrao": "\\$\\s*([\\d.,]+)",
  "contexto": "consulting",
  "exceto": "nonprofit|public school",
  "minimo": 500,
  "motivo": "Decided in January, after redoing the math."
}
```

Can't write the pattern? Ask an AI to *"write this rule in the Bluemark Guardian format"* and paste the table above.

## The rest

Copy [`config.exemplo.json`](../recursos/config.exemplo.json) to `config.json` in that folder, delete what you don't use and reopen Bluemark. Every field is optional.

| Field | What it is for |
|---|---|
| `nome` | what your agent should call you |
| `agente` | your agent: name, program, and what to say when it receives a request |
| `voz` | voice id and the **path** to the file with your ElevenLabs key |
| `publico` | who your videos are for (Make a Reel) |
| `conteudo` | folders with scripts and captions (Said it before?) |
| `notas` | folders with Markdown notes (X-ray and Time machine) |
| `telas` | folders with Markdown screen summaries, with the date at the start of the name |
| `modelo` | Claude Code model; the default is `sonnet` |

Keep the key in a file only you can read (`chmod 600`), never inside `config.json`.

## Your agent

"Send to agent" delivers the request to any program that reads standard input. Exit code 0 means it arrived. Any other code shows the error on screen.

The simplest one possible, which saves requests to a file:

```bash
#!/bin/bash
set -e
{ date; cat; echo; } >> "$HOME/requests.txt"
```

Make it executable with `chmod +x` and point `programa` to it. Treat the text as data: never use it in `eval` or build a command with it. The limit is 40 seconds, so a slow agent should accept the request and work in the background.
