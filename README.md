🇧🇷 Português · [🇺🇸 English](README.en.md)

# Pomar Marca

Os nomes dos apps, o logotipo, a tela de carregamento, o menu de inicialização e o nome do sistema vêm de um pacote de marca trocável.

Faz parte do **[Pomar OS](https://github.com/Pomar-OS/pomar-os)**, que dá o jeito do Mac a qualquer computador com Ubuntu 24.04, principalmente aos Macs antigos. O desenvolvimento acontece no `pomar-os`; este repositório é uma cópia sincronizada a cada versão, para quem quer estudar ou reaproveitar só este programa.

![Marca](https://raw.githubusercontent.com/Pomar-OS/pomar-os/main/docs/imagens/tela-de-carregamento.webp)

## O que faz

- Pacote padrão: pomar (a pera); crie o seu com nomes, logo.svg e fundo do GRUB
- Aplicar: sudo pomar-marca /caminho/do/pacote (ou ./instalar --marca /caminho)
- Só redesenha o que mudou: a imagem de boot e o GRUB só quando a marca muda
- O nome do sistema muda só no NAME e PRETTY_NAME do os-release; ID=ubuntu continua, para o apt e os programas

## Usar

O jeito mais simples é instalar o Pomar OS inteiro: veja o [guia de instalação](https://github.com/Pomar-OS/pomar-os/blob/main/docs/INSTALAR.md).

Para estudar ou rodar só este programa num Ubuntu 24.04 com KDE Plasma 5, o código está em `src/` (com `src/comum/`, a biblioteca comum dos apps). As dependências de cada app estão na etapa `75-macos.sh` do pomar-os.

Os nomes que aparecem na tela vêm do pacote de marca (`src/comum/marca.py`).

## Testes

Os arquivos `teste_*.py` rodam sem tela (`QT_QPA_PLATFORM=offscreen`), com dados e serviços falsos.

## Licença e autores

GPL-3.0. Criado por **Alan Grossi** e **Claude** (Anthropic), 2026.

