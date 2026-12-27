<p align="center">
  <img src="docs/assets/barrinha.gif" width="100%" alt="A pessoa seleciona 'Ana, te envio a proposta amanhã' e a Barrinha oferece Lembrar. Seleciona 'rm -rf fotos-antigas' e ela mostra o que seria apagado. Seleciona uma senha e ela se esconde.">
</p>

<p align="center">
  <a href="https://github.com/saraivabr/barrinha/actions/workflows/test.yml"><img src="https://github.com/saraivabr/barrinha/actions/workflows/test.yml/badge.svg" alt="Testes"></a>
  <img src="https://img.shields.io/badge/licen%C3%A7a-MIT-0A84FF" alt="Licença MIT">
  <img src="https://img.shields.io/badge/macOS-14%20ou%20mais%20novo-1D1D1F" alt="macOS 14 ou mais novo">
  <img src="https://img.shields.io/badge/depend%C3%AAncias-zero-0A84FF" alt="Zero dependências">
</p>

<p align="center">
  <a href="MANIFESTO.md"><b>Manifesto</b></a> ·
  <a href="#instale">Instale</a> ·
  <a href="#quinze-ferramentas-um-gesto">As 15 ferramentas</a> ·
  <a href="#o-que-sai-do-seu-mac">O que sai do seu Mac</a> ·
  <a href="docs/CONFIGURAR.md">Deixe do seu jeito</a> ·
  <a href="docs/POR-DENTRO.md">Por dentro</a> ·
  <a href="README.en.md">English: Bluemark</a>
</p>

---

# Selecionar é apontar. Seu Mac nunca prestou atenção.

**Conheça a Barrinha: você marca um texto, e o Mac oferece só o que faz sentido para ele.**

Todo dia você seleciona dezenas de textos. Uma data, um endereço, um comando, uma promessa que fez para alguém. Cada seleção diz a mesma coisa: *isto aqui importa*.

E o computador pinta de azul e espera.

A Barrinha lê o que você marcou e responde na hora:

| Você seleciona | Ela percebe | E oferece |
|---|---|---|
| "te envio a proposta amanhã" | é uma promessa | **Lembrar** |
| `rm -rf fotos-antigas` | é um comando que apaga | **Ensaiar**, antes de rodar |
| `senha: girassol-4821` | é um segredo | **Guardar no cofre** |
| "Entregamos em 24 horas" | contraria uma regra sua | **1 regra** |
| (11) 98765-4321 | é um telefone | **Telefone** |

Copiar, colar, traduzir, explicar, buscar e corrigir continuam ali, a um clique.

> ### Selecione. O resto aparece.
> Leia o [manifesto](MANIFESTO.md).

## Quinze ferramentas, um gesto

O brilho no fim da barra abre todas. [Guia completo](docs/FERRAMENTAS.md).

<p align="center">
  <img src="docs/assets/ferramentas.png" width="100%" alt="O painel com as 15 ferramentas e cinco delas abertas: Laço, Ensaio, Guardião, Cofre e Promessa. Embaixo, a barra laranja avisa que o texto contraria uma regra.">
</p>

| | |
|---|---|
| **Trabalho** | |
| Manda pro agente | vira tarefa para o seu agente, com o link e o app de origem |
| Destino certo | telefone, link, erro ou perfil: cada um com as suas saídas |
| Laço | junta trechos de vários apps em um só pedido |
| Faz igual | você muda um item à mão, ela repete nos outros |
| Promessa | o que você combinou vira lembrete |
| **Conteúdo** | |
| Vira Reel | gancho, roteiro falado e ideias de imagem |
| Ouvir antes | o texto na sua voz, com os trechos que travam |
| Teste do dedo | onde a pessoa para de ler |
| Já falei disso? | procura nos seus roteiros e legendas |
| **Memória e proteção** | |
| Guardião | confere o texto com as suas regras |
| Raio-X | quem é a pessoa e o que ficou pendente |
| Máquina do tempo | onde você já viu isto |
| Cofre | guarda a senha e cola sem mostrar |
| **Comando e IA** | |
| Ensaio | o que o comando faz, antes de rodar |
| Passa o bastão | o resumo para continuar em outra IA |

## Instale

### [Baixar a Barrinha para Mac](https://github.com/saraivabr/barrinha/releases/latest/download/Barrinha.dmg)

Abra o arquivo e arraste a Barrinha para Aplicativos. Serve para Apple Silicon e Intel, com macOS 14 ou mais novo.

**Na primeira vez**, o macOS avisa que não conseguiu verificar o app. É esperado: a Barrinha ainda não tem o certificado pago da Apple.

1. Feche o aviso e vá em **Ajustes do Sistema → Privacidade e Segurança**. Desça e clique em **Abrir Mesmo Assim**.
2. Na mesma tela, entre em **Acessibilidade** e ligue a Barrinha. É essa permissão que deixa ela ler o que você selecionou.

Selecione qualquer texto. Também dá para chamar com **⌃⌥P**.

O instalador é montado pelo GitHub, a partir deste código. Para conferir o seu: `gh attestation verify Barrinha.dmg --repo saraivabr/barrinha`.

### Ou monte a sua

Com o [Xcode 26](https://developer.apple.com/xcode/) instalado:

```bash
git clone https://github.com/saraivabr/barrinha.git
cd barrinha
./montar.sh --instalar
open ~/Applications/Barrinha.app
```

> Atualizou ou montou de novo? O macOS trata a nova cópia como outro app. Remova a Barrinha da lista de Acessibilidade e adicione outra vez.

## O que precisa de quê

A Barrinha funciona sem conta e sem chave. Algumas ferramentas ficam mais fortes com o que você já usa:

| Para usar | Você precisa de |
|---|---|
| Barra, reconhecimento, Cofre, conferência do Guardião, Já falei disso | nada |
| Traduzir sem sair do texto | macOS 26 e os idiomas baixados. Sem isso, abre o Google Tradutor |
| Explicar, Promessa, Vira Reel, Faz igual, Laço, Teste do dedo, Passa o bastão, correção do Guardião e explicações | [Claude Code](https://claude.com/claude-code) instalado e com login |
| Mandar para uma IA | conta no ChatGPT, no Claude ou no Muse, no app ou no navegador. Sem chave |
| Ouvir antes | uma conta na ElevenLabs |
| Manda pro agente | [um programa seu](docs/CONFIGURAR.md#o-seu-agente) que receba texto |

## O que sai do seu Mac

Um app que lê o que você seleciona precisa responder isso antes de qualquer outra coisa.

**Só de selecionar, nada sai.** O reconhecimento roda no Mac, com regras simples que você pode ler em [`Detector.swift`](Sources/BarrinhaCore/Detector.swift).

| Quando você clica em | O que sai | Para onde |
|---|---|---|
| Copiar, colar, Cofre, conferir regras | nada | |
| Explicar, ou uma ferramenta com IA | o texto, com os segredos reconhecidos mascarados | Claude, pela sua conta |
| Raio-X e Máquina do tempo, no resumo | os trechos encontrados, também mascarados | Claude, pela sua conta |
| Ouvir antes | o texto | ElevenLabs, pela sua conta |
| Mandar para uma IA | o texto, com os segredos reconhecidos mascarados | ChatGPT, Claude ou Muse, pela sua conta |
| Buscar, ou Traduzir pelo navegador | o texto | o site aberto |
| Manda pro agente | o texto mascarado e a origem | o programa que você configurou |

A Barrinha não tem servidor, cadastro nem estatística de uso. O reconhecimento de segredos cobre os formatos comuns, mas não todos: leia [SECURITY.md](SECURITY.md).

## Ensine as suas regras

O Guardião lembra das decisões que você já tomou. Cada regra é uma linha em JSON, e salvar o arquivo já vale:

```json
{
  "nome": "Desconto máximo de 15%",
  "padrao": "\\b(1[6-9]|[2-9]\\d|100)\\s*%\\s*(de\\s+)?(desconto|off)",
  "motivo": "Acima disso a venda dá prejuízo."
}
```

Escreveu "40% de desconto" em qualquer app e selecionou? A barra fica laranja. [Como criar regras](docs/CONFIGURAR.md#as-suas-regras).

## Como funciona

```mermaid
flowchart LR
  A["🖱️ Você seleciona"] --> B["👀 Lê o texto<br/>pela Acessibilidade"]
  B --> C["🧭 Reconhece<br/>no próprio Mac"]
  C --> D["🔵 Barra<br/>a melhor ação primeiro"]
  D -->|"seu clique"| E["⚙️ Ferramenta"]
  E --> F["✅ Você decide:<br/>copiar, substituir, rodar"]
```

São cerca de 2 mil linhas de Swift, sem nenhuma dependência. [Veja por dentro](docs/POR-DENTRO.md).

## Quando não usar

- **Se você quer algo pronto e com suporte hoje.** O [PopClip](https://www.popclip.app) existe há mais de dez anos e tem centenas de extensões. Foi ele que popularizou a barra na seleção, e merece o crédito.
- **Se a sua empresa proíbe enviar texto para IA.** Use só a parte que roda no Mac.
- **Em Windows ou Linux.** Ela é feita para macOS.

A Barrinha foi escrita do zero e não tem relação com o PopClip nem com a Apple.

## Em que pé está

Versão 2.0, em uso no Mac de quem criou.

- [x] Barra, reconhecimento, regras e busca, com testes automáticos
- [x] Seleção, substituição e correção pelo Guardião, conferidas em app de verdade
- [ ] Guardar e colar do Cofre, criar lembrete e Faz igual: prontos, mas ainda sem uso prolongado
- [ ] Teste em macOS 14 e 15. Até aqui, só no macOS 26
- [ ] Aplicativo assinado, para instalar sem o Xcode

## Ajude a prestar atenção

O melhor jeito de começar: conte [em uma issue](https://github.com/saraivabr/barrinha/issues) **o que você seleciona todo dia e o Mac ignora**. Não precisa programar. Se quiser programar, veja o [guia de contribuição](CONTRIBUTING.md).

---

<p align="center"><img src="docs/assets/icone.png" width="96" alt="Ícone da Barrinha"></p>

<p align="center">Criada por <a href="https://saraiva.ai">Fellipe Saraiva</a>, de quem também é o <a href="https://github.com/saraivabr/conversaos">ConversaOS</a><br/><a href="LICENSE">Licença MIT</a> · Feito no Brasil 🇧🇷</p>
