# Contribuindo com o Droply

Obrigado pelo interesse em contribuir. Este documento descreve o fluxo esperado para alterações no código e na documentação.

## Antes de começar

- Leia o README e os documentos em `docs/phases/`.
- Verifique issues abertas e evite duplicar trabalho.
- Para mudanças grandes, proponha primeiro uma issue descrevendo problema, solução e impacto.
- Não assuma que a matriz multiplataforma está aprovada: consulte o roadmap e os relatórios de validação.

## Ambiente de desenvolvimento

Consulte [docs/BUILDING.md](docs/BUILDING.md) para instalar Rust, Flutter, Android SDK e dependências nativas.

Antes de enviar alterações, execute:

```powershell
cargo fmt --all -- --check
cargo test --workspace --locked

Set-Location apps/client
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub
```

Se a alteração envolver transporte, criptografia, descoberta ou armazenamento seguro, inclua testes de regressão correspondentes. Não substitua testes entre dispositivos físicos por testes de loopback.

## Padrão de alterações

- Mantenha mudanças pequenas e focadas.
- Preserve compatibilidade entre as plataformas suportadas.
- Não introduza segredos, certificados, keystores, tokens, arquivos .env ou dados pessoais no Git.
- Não registre chaves privadas, senhas, conteúdo de arquivos transferidos ou material de sessão em logs.
- Não enfraqueça validações criptográficas ou verificações de integridade para fazer testes passarem.
- Atualize README, CHANGELOG e documentação técnica quando o comportamento mudar.
- Registre limitações e testes não executados; não declare aprovação sem evidência.

## Pull requests

Inclua no PR:

1. Objetivo e contexto.
2. Resumo das alterações.
3. Plataformas afetadas.
4. Testes executados e seus resultados.
5. Riscos, migrações ou limitações conhecidas.
6. Capturas de tela quando houver mudanças visuais relevantes.

Aguarde os checks do GitHub Actions. Não faça merge com verificações obrigatórias falhando.

## Segurança

Não abra issue pública para vulnerabilidade não corrigida. Siga o procedimento descrito em [SECURITY.md](SECURITY.md).

## Licença

As contribuições aceitas para o projeto são disponibilizadas sob a dupla licença MIT OR Apache-2.0, à escolha de quem recebe o software. Consulte `LICENSE-MIT` e `LICENSE-APACHE`.
