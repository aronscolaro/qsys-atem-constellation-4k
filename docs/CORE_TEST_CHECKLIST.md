# Checklist de validação no Q-SYS Core e ATEM

## Preparação

- [ ] Confirmar janela de manutenção ou saída sem público.
- [ ] Confirmar o endereço configurado do ATEM e a conectividade a partir do Core.
- [ ] Registrar versão do Q-SYS Core OS e firmware/Software Control do ATEM.
- [ ] Registrar Program, Preview, estilo/taxa de transição e estado do FTB.
- [ ] Registrar fontes atuais dos AUX 1–6.
- [ ] Registrar On Air/Next Transition dos USKs 1–4 e estado do DSK 1.
- [ ] Identificar uma macro explicitamente segura; não testar slots desconhecidos.
- [ ] Manter ATEM Software Control ou painel físico disponível para restauração.

## Somente leitura

- [ ] Executar `npm run test:hardware:readonly` e conferir produto/topologia.
- [ ] Instalar o artefato com `npm run install:qsys` e reiniciar o Designer.
- [ ] Adicionar o plugin e entrar em Emulate.
- [ ] Confirmar `Connected and synchronized`.
- [ ] Confirmar `DeviceSupported = true`.
- [ ] Confirmar nomes das entradas 1–10 e saídas 1–6.
- [ ] Confirmar Program, Preview, seis AUX, quatro USKs e DSK.
- [ ] Alterar uma seleção pelo ATEM Software Control e verificar feedback no Q-SYS.
- [ ] Desconectar/reconectar a rede de teste ou usar IP inválido e verificar recuperação.

## Operação — executar somente após autorização

- [ ] Trocar Preview entre entradas preparadas e restaurar.
- [ ] Trocar Program em janela segura e restaurar.
- [ ] Validar Cut e Auto com fontes preparadas.
- [ ] Validar Mix, Dip, Wipe, DVE e Stinger usando configurações já conhecidas.
- [ ] Validar Preview Transition e FTB; limpar FTB imediatamente após o teste.
- [ ] Roteiar cada AUX para uma entrada preparada e restaurar os seis valores.
- [ ] Validar On Air e Next Transition dos quatro USKs, restaurando cada estado.
- [ ] Validar On Air, Tie, Auto e Rate do DSK 1 e restaurar.
- [ ] Executar somente a macro declarada segura e confirmar seu resultado.

## Core

- [ ] Executar o design no Core 24f.
- [ ] Confirmar rota pela NIC correta ou configurar `Default Local IP`.
- [ ] Confirmar reconexão após reiniciar apenas o plugin/design.
- [ ] Confirmar reconexão após reiniciar o ATEM em janela autorizada.
- [ ] Manter sessão por pelo menos 30 minutos e observar timeouts/retransmissões.
- [ ] Confirmar funcionamento com o computador de desenvolvimento desligado da rede.

## Encerramento

- [ ] Comparar Program, Preview, transição, FTB, AUX e keyers com o snapshot inicial.
- [ ] Restaurar qualquer diferença.
- [ ] Registrar versão do plugin, SHA-256 e resultado dos testes.
- [ ] Guardar o `.qplug` aprovado junto ao arquivo de design Q-SYS.

