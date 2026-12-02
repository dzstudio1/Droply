# Droply para Linux

## Formatos

- **AppImage:** execute o arquivo `.AppImage`. Se o sistema não tiver FUSE 2, tente `--appimage-extract` e execute o conteúdo extraído.
- **DEB:** em Ubuntu, Debian e derivados, instale com `sudo apt install ./droply_1.0.0_amd64.deb` ou abra o arquivo pelo instalador gráfico.
- **TAR.GZ:** extraia o arquivo e execute `./run-droply.sh` dentro da pasta Droply.

## Requisitos

A versão Linux é compilada para x86_64. O ambiente de destino precisa fornecer as bibliotecas gráficas e de sistema exigidas pelo Flutter/GTK. O pacote DEB declara dependências para o gerenciador de pacotes. O AppImage inclui bibliotecas redistribuíveis, mas não substitui a GLIBC nem todos os componentes do sistema.

## Diagnóstico

Execute `ldd droply_app` para verificar bibliotecas dinâmicas. Linhas com `not found` indicam dependências ausentes. Para relatar um problema, inclua a distribuição Linux, versão, arquitetura e o formato utilizado.
