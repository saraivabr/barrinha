# Como contribuir

O jeito mais fácil não precisa de código: abra uma issue contando **o que você seleciona todo dia e o Mac ignora**. Diga em qual app, com um exemplo inventado, e o que gostaria que aparecesse.

Para mexer no código:

1. Rode `swift test`.
2. Veja a mudança na tela sem instalar: `.build/debug/Barrinha --amostra barra "texto"`.
3. Abra uma issue antes de uma mudança grande.
4. Mudou um comportamento? Mude ou crie um teste. O que decide mora em `BarrinhaCore`, sem interface, justamente para ser testável.

O que não muda sem uma boa conversa:

- nada sai do Mac só porque a pessoa selecionou um texto;
- o que apaga, envia ou substitui espera um clique;
- não ter dependência externa;
- não colocar dado real de pessoa ou empresa em teste, exemplo, imagem ou issue.

Ao sugerir uma ferramenta nova, responda: qual seleção a chama, e por que ela merece ser a primeira opção?
