# Droply para Linux

## Pacotes da versão 1.0.0

Os pacotes desta entrega são destinados a Linux x86_64 (amd64), compilados em Ubuntu 22.04.

### AppImage

```bash
chmod +x Droply-1.0.0-linux-x86_64.AppImage
./Droply-1.0.0-linux-x86_64.AppImage
```

Se a distribuição não tiver FUSE 2 disponível, tente executar com:

```bash
APPIMAGE_EXTRACT_AND_RUN=1 ./Droply-1.0.0-linux-x86_64.AppImage
```

### Debian / Ubuntu (.deb)

No diretório em que o arquivo foi baixado:

```bash
sudo apt install ./droply-1.0.0_amd64.deb
```

Depois, abra Droply pelo menu de aplicativos ou execute:

```bash
droply
```

### TAR.GZ portátil

```bash
tar -xzf Droply-1.0.0-linux-x86_64.tar.gz
cd Droply
./run-droply.sh
```

## Requisitos e compatibilidade

- Arquitetura: x86_64 / amd64.
- Ambiente de build e validação: Ubuntu 22.04.
- O sistema de destino precisa fornecer a GLIBC e os componentes gráficos GTK exigidos pelo Flutter.
- O DEB declara as dependências de sistema para o gerenciador de pacotes.
- O AppImage inclui bibliotecas redistribuíveis, mas não substitui a GLIBC nem todos os componentes gráficos do sistema.

## Verificação dos downloads

O arquivo `SHA256SUMS.txt` contém os hashes SHA-256 dos três pacotes. Compare os hashes antes de instalar ou executar os arquivos.

Ubuntu/Debian:

```bash
sha256sum -c SHA256SUMS.txt
```

## Diagnóstico

Para verificar dependências dinâmicas do executável extraído:

```bash
ldd droply_app
```

Linhas com `not found` indicam bibliotecas ausentes. Para relatar um problema, informe a distribuição Linux, versão, arquitetura e o formato utilizado.