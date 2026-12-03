# Política de segurança

## Versões suportadas

O Droply está em estágio de release candidate 1.0.0. Ainda não existe uma política formal de suporte de versões estáveis. Correções de segurança devem ser priorizadas para a versão em desenvolvimento.

## Reportar uma vulnerabilidade

Não publique detalhes de uma vulnerabilidade não corrigida em uma issue pública.

Quando o repositório GitHub estiver configurado, utilize a opção **Report a vulnerability** na aba Security (GitHub Private Vulnerability Reporting), se habilitada. Até lá, não envie material sensível em issues públicas nem inclua segredos em relatórios.

Ao reportar, inclua:
- versão/commit afetado;
- sistema operacional e arquitetura;
- passos mínimos para reproduzir;
- impacto observado;
- logs sanitizados, sem chaves, senhas, tokens ou arquivos pessoais.

## Princípios de segurança do projeto

- Não registrar segredos ou chaves privadas.
- Não armazenar chaves em texto puro como fallback.
- Validar identidade do peer antes da transferência.
- Autenticar e criptografar manifesto, blocos e confirmação.
- Verificar SHA-256 antes de publicar o arquivo recebido.
- Evitar sobrescrita de arquivos existentes.
