[🇧🇷 Português](README.md) · 🇺🇸 English

# Pomar Brand packages

App names, logo, boot splash, boot menu and system name all come from a swappable brand package.

Part of **[Pomar OS](https://github.com/Pomar-OS/pomar-os)**, which brings the Mac way of working to any computer running Ubuntu 24.04, especially old Macs. Development happens in `pomar-os`; this repository is a copy synced on every release, for anyone who wants to study or reuse just this program. The interface is in Brazilian Portuguese (in Pomar OS this app is called **Marca**).

![Brand packages](https://raw.githubusercontent.com/Pomar-OS/pomar-os/main/docs/imagens/tela-de-carregamento.webp)

## What it does

- Default package: pomar (the pear); make your own with names, logo.svg and a GRUB background
- Apply it: sudo pomar-marca /caminho/do/pacote (or ./instalar --marca /caminho)
- Only redraws what changed: the boot image and GRUB are rebuilt only when the brand changes
- The system name changes only in NAME and PRETTY_NAME of os-release; ID=ubuntu stays, for apt and other programs

## Use

The easiest way is to install the whole of Pomar OS: see the [install guide](https://github.com/Pomar-OS/pomar-os/blob/main/docs/INSTALL.en.md).

To study or run just this program on Ubuntu 24.04 with KDE Plasma 5, the code is in `src/` (with `src/comum/`, the library shared by the apps). Dependencies for each app are listed in step `75-macos.sh` of pomar-os.

The names shown on screen come from the brand package (`src/comum/marca.py`).

## Tests

The `teste_*.py` files run headless (`QT_QPA_PLATFORM=offscreen`) with fake data and services.

## License and authors

GPL-3.0. Created by **Alan Grossi** and **Claude** (Anthropic), 2026.

