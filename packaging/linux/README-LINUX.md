# Droply para Linux

## Pacotes

Arquitetura: Linux x86_64 / amd64. Ambiente do pipeline: Ubuntu 22.04.

Os pacotes existentes devem ser regenerados pelo pipeline GitLab após as Fases 12–13 antes de serem considerados atualizados:

- droply-1.0.0_amd64.deb
- Droply-1.0.0-linux-x86_64.AppImage
- Droply-1.0.0-linux-x86_64.tar.gz
- SHA256SUMS.txt

## Instalação

### AppImage

    chmod +x Droply-1.0.0-linux-x86_64.AppImage
    ./Droply-1.0.0-linux-x86_64.AppImage

Sem FUSE 2:

    APPIMAGE_EXTRACT_AND_RUN=1 ./Droply-1.0.0-linux-x86_64.AppImage

### Debian / Ubuntu

    sudo apt install ./droply-1.0.0_amd64.deb

Abra pelo menu ou execute droply.

### TAR.GZ

    tar -xzf Droply-1.0.0-linux-x86_64.tar.gz
    cd Droply
    ./run-droply.sh

## Requisitos de rede

- UDP 45821 para descoberta.
- TCP 45822 para transferência.
- Liberar as portas no firewall quando necessário.
- A descoberta depende de UDP broadcast na LAN. Redes de convidados, isolamento de clientes Wi-Fi, VPNs e sub-redes sem rota podem impedir a conexão.

## Cofre de credenciais

A identidade e os dispositivos confiáveis são guardados no cofre nativo por Secret Service.

O ambiente gráfico precisa ter serviço Secret Service compatível (por exemplo, GNOME Keyring ou KWallet), iniciado e desbloqueado. Em ambientes headless ou sem esse serviço, o Droply informa que o armazenamento seguro está indisponível e não permite pareamento/transferência. As chaves não são gravadas em arquivos de texto como alternativa.

## Requisitos gráficos

- x86_64 / amd64.
- GLIBC e componentes GTK exigidos pelo Flutter.
- Dependências de sistema declaradas pelo pacote DEB.
- O AppImage não substitui a GLIBC nem todos os componentes gráficos.

## Conferir os downloads

    sha256sum -c SHA256SUMS.txt

## Diagnóstico

    ldd droply_app

Linhas "not found" indicam bibliotecas ausentes. Para reportar problema, informe distribuição, versão, arquitetura e formato.

## Validação pendente

O pipeline automatizado compila, analisa, testa e empacota em Ubuntu 22.04. Antes da distribuição final, testar em ambiente gráfico real com Secret Service desbloqueado e transferir arquivos entre Linux e Windows/Android.
