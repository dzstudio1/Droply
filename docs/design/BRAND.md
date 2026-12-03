# Droply — Identidade visual

## Produto
Droply é um aplicativo de transferência de arquivos entre dispositivos.

## Direção visual
- Interface clara, simples e funcional.
- Prioridade para selecionar, enviar, receber e acompanhar arquivos.
- Aparência consistente entre Windows, Linux e Android.
- Layout adaptável a diferentes tamanhos de tela.
- Estados de carregamento, sucesso, falha e ausência de dispositivos sempre visíveis.
- Evitar efeitos pesados que prejudiquem desempenho ou acessibilidade.

## Princípios
1. A ação principal de cada tela deve ser fácil de identificar.
2. O usuário deve saber para qual dispositivo e destino está enviando.
3. Transferências devem mostrar progresso, velocidade quando disponível e estado.
4. Erros devem explicar o problema e oferecer uma ação possível.
5. Não exibir dispositivos, arquivos ou resultados fictícios.
6. Respeitar as configurações de acessibilidade do sistema sempre que possível.

## Nome
Droply

## Logotipo e símbolo
A identidade visual v1 utiliza um símbolo geométrico que combina duas setas curvas em sentidos opostos, formando um monograma inspirado na letra D. O símbolo comunica envio, recebimento e circulação de arquivos sem usar elementos de nuvem ou dispositivos genéricos.

Paleta do logotipo:
- Fundo navy: #0B1024.
- Gradiente violeta: #A16BFF → #713CE8.
- Gradiente ciano: #65EFF2 → #24B9E8.
- Texto claro: #F4F6FF.

Arquivos-fonte: `assets/branding/droply-icon.svg` e `assets/branding/droply-logo.svg`.
Arquivos raster e de plataforma: `assets/branding/`, `apps/client/android/app/src/main/res/mipmap-*/` e `apps/client/windows/runner/resources/app_icon.ico`.

Para regenerar os PNGs de Flutter, mipmaps Android e o ICO do Windows, execute `python scripts/generate_brand_assets.py` (requer Pillow).

Usar o mesmo símbolo em todos os executáveis, instaladores e pacotes. Não recriar o símbolo com ícones genéricos dentro da interface.
