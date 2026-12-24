# Por dentro

```
Sources/BarrinhaCore   o que decide: reconhecer, conferir, buscar. Sem interface, com testes.
Sources/Barrinha       o que aparece e age: barra, painel, permissões e conexões.
Tests                  os testes do que decide.
recursos               ícone, regras e configuração de exemplo.
```

## Do gesto à barra

1. **`Controlador`** percebe que o mouse soltou depois de arrastar, ou o duplo clique.
2. **`LeitorDeSelecao`** pede o texto ao app pela Acessibilidade. Se o app não responde, simula um ⌘C e devolve o que estava na área de transferência.
3. **`Detector`** decide que tipo de texto é. **`Regras`** confere as suas decisões. Tudo no Mac.
4. **`Barra`** abre perto da seleção, sem tirar o foco do app em que você está.

## Decisões que valem explicar

- **A barra nunca vira a janela ativa.** Se virasse, a seleção do outro app sumiria e não haveria onde colar.
- **O próprio ⌘C é marcado.** Sem isso, a Barrinha ouviria a tecla que ela mesma simulou e fecharia a barra.
- **Nenhum texto passa por um shell.** Ele entra em outros programas só pela entrada padrão. Selecionar `$(rm -rf ~)` é selecionar letras.
- **A IA não tem ferramentas.** O Claude Code é chamado sem acesso a arquivos ou comandos: lê o texto e responde.
- **Senha nunca aparece inteira.** No painel, só os últimos caracteres.

## Veja sem instalar

```bash
swift build
.build/debug/Barrinha --amostra barra "te mando o arquivo amanhã"
.build/debug/Barrinha --amostra ensaio "rm -rf fotos-antigas"
.build/debug/Barrinha --exportar ./telas     # as telas em PNG, 4x, com exemplos fictícios
```
