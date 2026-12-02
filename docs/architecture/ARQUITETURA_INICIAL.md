# Droply — Arquitetura inicial

## Objetivo

Criar um aplicativo de transferencia de arquivos entre dispositivos, com suporte planejado
a Android, Windows e Linux. Esta arquitetura e um ponto de partida para o desenvolvimento,
nao uma declaracao de funcionalidades ja implementadas.

## Estrutura

- `crates/droply-core`: tipos compartilhados e coordenacao de alto nivel.
- `crates/droply-protocol`: mensagens, formatos e regras de comunicacao.
- `crates/droply-discovery`: descoberta de dispositivos na rede local.
- `crates/droply-transfer`: fluxo de transferencia e gerenciamento de progresso.
- `crates/droply-security`: validacao, autorizacao e protecoes relacionadas.
- `apps/windows`: aplicativo/shell para Windows.
- `apps/linux`: aplicativo/shell para Linux.
- `apps/android`: aplicativo/shell para Android.
- `docs/architecture`: documentos de arquitetura e decisoes tecnicas.

## Diretrizes

1. A logica compartilhada deve ficar em crates Rust, evitando duplicacao entre plataformas.
2. Os aplicativos de cada plataforma devem atuar como camada de interface e integracao
   com recursos especificos do sistema operacional.
3. O protocolo deve ser documentado e versionado antes de ser usado para transferencias reais.
4. Descoberta, conexao e transferencia devem ser componentes separados e testaveis.
5. A seguranca deve ser considerada antes de implementar envio e recebimento.
6. Nenhuma funcionalidade deve ser apresentada como pronta antes de ser implementada e testada.
7. Dependencias externas devem ser adicionadas quando houver requisito concreto e avaliacao
   de compatibilidade entre plataformas.

## Decisoes ainda pendentes

- Framework de interface para Windows e Linux.
- Tecnologia de interface Android e mecanismo de integracao com Rust.
- Metodo de descoberta de dispositivos.
- Transporte de dados e estrategia de conexao.
- Formato final das mensagens do protocolo.
- Modelo de pareamento, autorizacao e criptografia.
- Licenca definitiva do projeto.

Essas decisoes devem ser resolvidas nas fases correspondentes do roadmap, antes de
serem tratadas como requisitos implementados.
