# Segurança

## Encontrou uma falha?

Não abra uma issue pública. Use **Security → Report a vulnerability** neste repositório.

## Antes de usar

- **A permissão de Acessibilidade é forte.** Ela permite ler e alterar o que está em outros apps. A Barrinha usa para ler a seleção e colar o resultado. Monte a partir do código que você leu e desconfie de cópias prontas de terceiros.
- **O reconhecimento de segredos não é completo.** Ele cobre chaves com formato conhecido e textos como `senha: …`. Uma senha solta e curta pode passar. Não envie para a IA um texto com segredo contando só com a máscara.
- **As ferramentas com IA mandam o texto para o Claude, pela sua conta.** O Claude Code é chamado sem ferramentas, sem plugins e sem guardar a sessão. O texto selecionado é tratado como dado, mas uma instrução escondida nele ainda pode afetar a resposta. Por isso o resultado sempre aparece antes de ser usado.
- **Mandar para uma IA nunca aperta Enter.** O texto fica no campo de mensagem até você enviar. Pelo navegador, ele vai no endereço da página e pode ficar no histórico. Para colar, a Barrinha confere antes que o foco está no campo de mensagem da IA; na dúvida, copia e avisa.
- **Ouvir antes não mascara segredos.** O texto precisa ir inteiro para a ElevenLabs para virar voz. O botão some quando um segredo é reconhecido.
- **O Ensaio explica, não garante.** Os alertas de risco vêm de regras locais, e a explicação vem da IA. Leia o comando antes de rodar.
- **O Cofre usa as Chaves do macOS**, só neste Mac e com ele desbloqueado. Ao colar, o valor passa pela área de transferência por um instante. Ele não substitui um gerenciador de senhas.
- **O programa do agente roda com as suas permissões.** O texto entra pela entrada padrão, nunca como parte de um comando. No seu programa, mantenha assim.
- **`~/Library/Application Support/Barrinha`** guarda as suas regras, a configuração e os áudios. Fica legível só para você. Não publique essa pasta.
