# Droply UI Stack

- Flutter: interface multiplataforma para Windows, Linux e Android.
- Rust: núcleo de domínio, protocolo, descoberta, transferência e segurança.
- Integração futura: FFI com flutter_rust_bridge, após estabilizar a API Rust.
- Estado atual: telas iniciais e navegação; sem transferência real.

## Limites
A interface não simula dispositivos nem transferências. As ações que dependem
do núcleo permanecem desativadas até a integração correspondente.
