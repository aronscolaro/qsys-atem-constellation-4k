# ATEM 1 M/E Constellation 4K Control Suite para Q-SYS

Plugin Q-SYS 10.2 para controlar diretamente o **Blackmagic Design ATEM 1 M/E Constellation 4K** por UDP. O Core fala com o switcher sem gateway, serviço no Windows ou computador ligado depois da implantação.

O modelo oferece 10 entradas, 6 AUX, 1 M/E, quatro upstream keyers e um downstream keyer.

## Créditos e apoio

- Desenvolvido por **Aron Scolaro** e **Jota Soares**.
- Apoio: **Nova_XD Technology Experience** e **AVXP Experience**.

## Recursos

- Conexão UDP com handshake, ACK, retransmissão, timeout e reconexão.
- Validação do produto e topologia antes de liberar comandos de escrita.
- Program e Preview para as 10 entradas físicas, além de Source ID arbitrário.
- Cut, Auto, Preview Transition, Mix, Dip, Wipe, DVE, Stinger e Fade To Black.
- Roteamento independente das seis saídas AUX, com matriz 6 x 10 e Source ID arbitrário.
- On Air e inclusão na próxima transição para os quatro upstream keyers.
- On Air, Tie, Auto e Rate para o downstream keyer.
- Execução das macros 1 a 10, nomes, status e Stop.
- Feedback autoritativo de controles, nomes de entrada/saída e fontes internas.
- Diagnóstico de produto, API, topologia, último TX/RX e contadores.

O plugin ignora o mixer de áudio clássico do projeto anterior. Este ATEM usa Fairlight e o controle de áudio não faz parte da versão 1.0.3.

## Segurança operacional

`Connected` só fica ativo depois de:

1. completar o handshake UDP;
2. receber o marcador ATEM `InCm`, que encerra a sincronização inicial;
3. confirmar o produto `ATEM 1 M/E Constellation 4K`;
4. confirmar 1 M/E, 6 AUX e 1 DSK na topologia.

Pacotes de outro IP ou porta, sessões incorretas e tamanhos inválidos são descartados. Nenhum comando de operação é enviado durante a conexão inicial.

O protocolo ATEM usado pelo Core é binário e não é publicado oficialmente pela Blackmagic. O transporte foi derivado do plugin anterior e confrontado com `atem-connection@3.9.0`, que se conectou ao equipamento real. Mantenha ATEM e Core em uma rede AV/VLAN controlada; não exponha UDP 9910 à Internet.

## Páginas do plugin

### Switcher

- `Program1..Program10` e `Preview1..Preview10`
- `ProgramSourceID`, `PreviewSourceID` e respectivos botões Set
- `Cut`, `Auto` e `PreviewTransition`
- `TransitionMix`, `TransitionDip`, `TransitionWipe`, `TransitionDVE`, `TransitionStinger`
- `MixRate`, `DipRate`, `DipInput`, `WipeRate`
- `FadeToBlack`, slider de taxa e campo `segundos:frames`

### Aux

Cada saída possui:

- `AuxNLabel`, `AuxNSource` e `AuxNSourceName`
- `AuxNSourceID` e `SetAuxNSource`
- `AuxNInput1..AuxNInput10`

Os índices do protocolo são zero-based internamente, mas a interface Q-SYS é `Aux1..Aux6`.

### Keyers

- `USK1OnAir..USK4OnAir`
- `USK1NextTransition..USK4NextTransition`
- `BackgroundNextTransition`
- `DSK1OnAir`, `DSK1Tie`, `DSK1Auto`, `DSK1Rate`

Fill/cut, tipo de key, chroma, máscara e parâmetros DVE continuam configurados no ATEM Software Control.

### Macros

- `Macro1Run..Macro10Run`
- `Macro1Label..Macro10Label`
- `MacroStatus` e `MacroStop`

Não execute macros desconhecidas em produção. Os slots podem conter qualquer sequência programada no ATEM.

### Setup

Exibe conexão, produto, versão de API, topologia, fontes descobertas, último TX/RX, erro e contadores.

## Propriedades

| Propriedade | Padrão | Função |
| --- | --- | --- |
| `Default ATEM IP` | vazio | Endereço IPv4 do switcher |
| `Default Local IP` | vazio | Prende o socket a uma NIC/IP do Core em instalações multi-NIC |
| `ATEM Port` | `9910` | Porta UDP do protocolo ATEM |
| `Transition FPS` | `30` | Converte FTB entre frames e `segundos:frames` |
| `Auto Connect` | ligado | Inicia conexão quando o design entra em execução |
| `Debug Level` | `Status` | `Off`, mensagens de estado ou TX/RX hexadecimal |

## Source IDs observados

| IDs | Fontes |
| --- | --- |
| `0` | Black |
| `1..10` | Entradas físicas SDI |
| `1000` | Color Bars |
| `2001`, `2002` | Color 1/2 |
| `3010`, `3020` | Media Player 1/2 |
| `3011`, `3021` | Keys dos media players |
| `4010..4040` | Máscaras dos quatro USKs |
| `5010` | Máscara do DSK 1 |
| `7001` | Clean Feed 1 |
| `8001..8006` | Saídas configuráveis 1..6 |
| `10010`, `10011` | Program e Preview |

Os nomes são carregados dinamicamente por `InPr`; os campos Source ID também aceitam outras fontes anunciadas pelo equipamento.

## Build e testes

Requisitos de desenvolvimento: Node.js 20 ou mais recente e npm.

```powershell
npm install
npm run check
```

`npm run check` executa:

- typecheck da ferramenta somente leitura;
- testes Lua/Fengari do protocolo, layout e runtime;
- geração determinística do `.qplug`;
- verificação de sintaxe Lua, metadata, UUID, versão, páginas e SHA-256.

O artefato é gerado em:

```text
dist/ATEM 1ME Constellation 4K Control Suite.qplug
```

### Pacote criptografado `.qplugx`

Para distribuir o plugin sem expor o código Lua:

```powershell
npm run build:qplugx
```

O comando executa todos os testes, obtém a ferramenta oficial da QSC em um cache local, fixa o commit `a3e0917ce61afb8d122bd17765027f712d514df7`, verifica o SHA-256 do executável e gera:

```text
dist/ATEM 1ME Constellation 4K Control Suite.qplugx
```

`.qplugx` é o nome correto da extensão Q-SYS. O arquivo é criptografado e não pode ser editado; mantenha `src/` e o `.qplug` como fontes de desenvolvimento.

Edite sempre os módulos em `src/`; não edite `dist/` manualmente.

## Diagnóstico somente leitura

O comando abaixo conecta, recebe o estado e desconecta sem alterar Program, Preview, AUX, keyers, transições ou macros:

```powershell
npm run test:hardware:readonly -- --ip 192.0.2.150 --timeout-ms 12000
```

Substitua o IP de exemplo pelo endereço do ATEM. O comando imprime identificação, capacidades, Program/Preview, seis AUX e todas as fontes anunciadas.

## Instalação no Q-SYS Designer

Para instalar sem compilar, baixe o `.qplugx` em [Releases](https://github.com/aronscolaro/qsys-atem-constellation-4k/releases/download/v1.0.3/ATEM_1ME_Constellation_4K_Control_Suite.qplugx) e copie para a pasta de plugins do Q-SYS Designer. Para instalar a partir do código-fonte:

```powershell
npm run install:qsys
```

O instalador refaz todos os testes, gera/verifica o artefato, copia-o para `Documentos\QSC\Q-Sys Designer\Plugins` e compara o SHA-256. Reinicie o Q-SYS Designer após instalar ou atualizar.

Depois do reinício:

1. Localize `Video > Blackmagic Design > ATEM 1 M/E Constellation 4K Control Suite`.
2. Adicione o componente ao design.
3. Abra `Setup` e confirme o IP.
4. Entre em Emulate ou execute no Core.
5. Aguarde `Connected and synchronized` e `DeviceSupported = true`.
6. Confira feedbacks antes de autorizar qualquer automação de operação.

## Validação no equipamento

Consulte [docs/CORE_TEST_CHECKLIST.md](docs/CORE_TEST_CHECKLIST.md). Os testes que mudam a saída devem ocorrer em janela controlada, com estado inicial registrado e restauração preparada.

## Estrutura

```text
src/plugin.lua             entrada do build
src/info.lua               metadata e constantes
src/design.lua             propriedades, controles e cinco páginas
src/protocol.lua           framing e comandos ATEM puros
src/runtime.lua            socket, sessão, parser e eventos Q-SYS
tests/lua/                 testes do protocolo, layout e runtime
tools/build.js             agregador determinístico
tools/verify.js            verificação do artefato
tools/atem-readonly.ts     inventário real sem comandos de escrita
tools/install.ps1          instalação com verificação de hash
dist/                      artefato distribuível
```

## Limites da v1.0.3

- Somente ATEM 1 M/E Constellation 4K; modelos 2 M/E e 4 M/E são bloqueados.
- Q-SYS Designer/Core OS 10.2 é o baseline.
- Sem Fairlight, EQ/dinâmica, talkback ou roteamento avançado de áudio.
- Sem upload de mídia, configuração de multiview, câmera ou formato de vídeo.
- Sem edição detalhada de chroma, DVE ou Stinger; o plugin apenas seleciona o estilo já configurado.
