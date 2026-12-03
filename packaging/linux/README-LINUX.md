# Droply para Linux x86_64

## Pacotes

Cada release gera três distribuições:
- `Droply-<versao>-linux-x86_64.AppImage`
- `droply-<versao>_amd64.deb`
- `Droply-<versao>-linux-x86_64.tar.gz`

Os três pacotes incluem o ícone Droply, o logotipo horizontal e os textos de licença MIT e Apache 2.0. O DEB registra o ícone no tema hicolor do sistema; os pacotes portáteis incluem `droply.png` e `droply-logo.png`.

## AppImage

```bash
chmod +x Droply-<versao>-linux-x86_64.AppImage
./Droply-<versao>-linux-x86_64.AppImage
```

Sem FUSE 2:

```bash
APPIMAGE_EXTRACT_AND_RUN=1 ./Droply-<versao>-linux-x86_64.AppImage
```

## Debian / Ubuntu

```bash
sudo apt install ./droply-<versao>_amd64.deb
```

Abra o Droply pelo menu de aplicativos ou execute `droply`.

## TAR.GZ

```bash
tar -xzf Droply-<versao>-linux-x86_64.tar.gz
cd Droply
./run-droply.sh
```

## Rede e segurança

- UDP 45821: descoberta de dispositivos.
- TCP 45822: transferência de arquivos.
- Permita as portas no firewall quando necessário.
- A descoberta usa UDP broadcast na LAN. Redes de convidados, isolamento Wi-Fi, VPNs ou sub-redes sem rota podem impedir a conexão.
- O cofre de identidades e dispositivos confiáveis usa Secret Service (por exemplo, GNOME Keyring ou KWallet). O serviço precisa estar instalado, iniciado e desbloqueado; o Droply não substitui o cofre por armazenamento de chaves em texto puro.

## Verificar integridade

Na pasta que contém `SHA256SUMS.txt`:

```bash
sha256sum -c SHA256SUMS.txt
```

As releases públicas também incluem `SHA256SUMS-all.txt`, que cobre todos os instaladores e pacotes anexados à release.

## Diagnóstico

```bash
ldd droply_app
```

Linhas `not found` indicam bibliotecas do sistema ausentes. Informe distribuição, versão, arquitetura e formato ao relatar um problema.

## Estado

A compilação e os smoke tests de pacote são automatizados em Ubuntu 22.04. A validação de transferência DPNT entre hosts físicos independentes é separada dos smoke tests e deve ser consultada na roadmap da versão.
