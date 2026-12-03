# Fase 15 — Publicação no GitHub

## Licenciamento

O projeto adota dupla licença **MIT OR Apache-2.0**, à escolha de quem recebe o software. Os textos completos estão em:
- `LICENSE-MIT`
- `LICENSE-APACHE`

O campo `license` do workspace Cargo usa `MIT OR Apache-2.0`. O arquivo `LICENSE` explica a escolha entre as duas opções.

## Conteúdo preparado

- README do projeto com marca, requisitos, estado e instruções.
- CHANGELOG, CONTRIBUTING e SECURITY.
- Documentação de build e roadmap.
- Símbolo e logotipo em SVG/PNG.
- Ícones Android por densidade e recurso ICO para Windows.
- Documentação Linux e instalador Inno Setup.
- Workflows GitHub Actions e Dependabot.

## Proteção de dados

A keystore Android, propriedades locais, arquivos de ambiente, logs, relatórios, builds e scripts de auditoria específicos da máquina ficam fora do conjunto versionado. A keystore existente não deve ser substituída nem publicada.

## Publicação

Proprietário pretendido: `dzstudio1`.
Repositório pretendido: `Droply`.
Branch padrão: `main`.

A primeira versão pública deve ser identificada como `v1.0.0-rc.1` enquanto as fases 12–14 ainda não tiverem aprovação completa. A versão estável `v1.0.0` fica bloqueada até a validação física da matriz e a assinatura Android de produção.
