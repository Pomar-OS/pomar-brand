#!/usr/bin/env bash
# Instala um pacote de marca (nomes, logotipo, tela de boot, GRUB e nome do sistema) e redesenha só o necessário.
# Idempotente: o que já está igual não é refeito (initramfs e GRUB só quando a imagem ou a configuração mudam).
#
# Uso (root):
#   aplicar-marca.sh <pasta-do-pacote>          instala o pacote e aplica tudo
#   aplicar-marca.sh [--so PARTE] [pasta]        só uma parte: nomes | boot | grub | sistema | icones (sem pasta: o pacote ativo)
#   --sem-atualizar                              não roda update-initramfs nem update-grub (a etapa que chamou roda)
#   --remover                                    tira a marca do sistema (os-release, Sobre, gancho do apt, idiomas do GRUB)
#
# Pacote: pasta com `nomes` (chave=valor; ver marca/pomar/nomes), `logo.svg` (fill=currentColor) e, opcionais,
# `Logo.qml` (logotipo do menu da barra) e `grub-fundo.jpg` (fundo do GRUB). Pasta opcional `sons/`: os sons do sistema da marca.
# Instalado em /usr/local/share/pomar/marca/<pacote>/ (o link `atual` aponta para ele); o nome fica em /etc/pomar/marca.
# RAIZ=/outra/raiz: aplica numa raiz falsa (testes); só as partes de arquivos, sem initramfs/GRUB.
set -euo pipefail
export LC_ALL=C.UTF-8
AQUI=$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)
RAIZ=${RAIZ:-}
BASE=$RAIZ/usr/local/share/pomar/marca
ETC=$RAIZ/etc/pomar/marca
SO=; ATUALIZAR=1; DIR=; REMOVER=
while [ $# -gt 0 ]; do
  case "$1" in
    --so) SO=${2:?falta a parte}; shift 2;;
    --sem-atualizar) ATUALIZAR=; shift;;
    --remover) REMOVER=1; shift;;
    -h|--help) sed -n '2,14p' "$0"; exit 0;;
    *) DIR=$1; shift;;
  esac
done
if [ -z "$RAIZ" ] && [ "$(id -u)" != 0 ]; then
  a=(); [ -z "$REMOVER" ] || a+=(--remover); [ -z "$SO" ] || a+=(--so "$SO"); [ -n "$ATUALIZAR" ] || a+=(--sem-atualizar); [ -z "$DIR" ] || a+=("$(readlink -f "$DIR")")
  exec sudo -n bash "$0" "${a[@]}"
fi
[ -z "$RAIZ" ] || ATUALIZAR=

# Ícones do tema trocados pela marca (parte "icones"): os originais ficam em $BASE/.icones-originais e voltam
# quando o pacote não pede a troca (a marca apple) ou com --remover. Só volta o que ainda tem a nossa assinatura:
# se o tema foi reinstalado por cima, o arquivo novo do tema fica.
ICONES_TEMA=$RAIZ/usr/share/icons
SINAL_ICONE='<!-- pomar-marca -->'
icones_restaurar(){
  local lista=$BASE/.icones orig=$BASE/.icones-originais t
  if [ -f "$lista" ]; then
    while read -r t; do
      [ -n "$t" ] || continue
      if [ -e "$orig/$t" ] || [ -L "$orig/$t" ]; then
        if [ -f "$ICONES_TEMA/$t" ] && tail -1 "$ICONES_TEMA/$t" | grep -qF "$SINAL_ICONE"; then
          rm -f "$ICONES_TEMA/$t"; cp -a "$orig/$t" "$ICONES_TEMA/$t"
        fi
      fi
    done < "$lista"
    ICONES_MUDOU=1
    echo "marca: ícones originais do tema de volta"
  fi
  rm -rf "$lista" "$orig"
}
icones_cache(){
  local d
  # O cache de ícones do KDE (por usuário) não percebe arquivo trocado dentro do tema: sai e é refeito no próximo uso
  rm -f "$RAIZ"/home/*/.cache/icon-cache.kcache "$RAIZ"/root/.cache/icon-cache.kcache 2>/dev/null || true
  for d in "$ICONES_TEMA"/MacTahoe*/; do
    [ -d "$d" ] || continue
    [ -f "$d/icon-theme.cache" ] && command -v gtk-update-icon-cache >/dev/null && gtk-update-icon-cache -qf "$d" 2>/dev/null || true
  done
}

# --remover: desfaz só o que este script gerou (cada arquivo é conferido pela assinatura antes de sair).
# A tela de boot e o tema do GRUB saem pelas etapas 56 e 55 (--remover), que o ./instalar --remover roda antes.
if [ -n "$REMOVER" ]; then
  OS=$RAIZ/etc/os-release; KCM=$RAIZ/etc/xdg/kcm-about-distrorc
  if [ -f "$OS" ] && [ ! -L "$OS" ] && head -1 "$OS" | grep -qF '# pomar-marca'; then
    ln -sfn ../usr/lib/os-release "$OS"; echo "marca: os-release original de volta"
  fi
  if [ -f "$KCM" ] && head -1 "$KCM" | grep -q '^# pomar-marca'; then rm -f "$KCM"; fi
  rm -f "$RAIZ/etc/apt/apt.conf.d/99pomar-marca" "$RAIZ/etc/default/grub.d/97-marca.cfg"
  if [ -f "$BASE/.grub-idiomas" ]; then
    while read -r i; do [ -n "$i" ] && rm -rf "$RAIZ/usr/share/locale/$i"; done < "$BASE/.grub-idiomas"
  fi
  if [ -f "$BASE/.grub-icones" ] && [ -d "$RAIZ/boot/grub/themes/whitesur/icons" ]; then
    while read -r i; do [ -n "$i" ] && rm -f "$RAIZ/boot/grub/themes/whitesur/icons/$i"; done < "$BASE/.grub-icones"
  fi
  icones_restaurar; [ -z "${ICONES_MUDOU:-}" ] || icones_cache
  rm -rf "$BASE" "$(dirname "$ETC")" "$RAIZ/usr/local/sbin/pomar-marca"
  rmdir "$RAIZ/usr/local/share/pomar" 2>/dev/null || true
  # o GRUB do Ubuntu tira o nome do menu do NAME do /etc/os-release: refaz o menu com o nome original
  if [ -n "$ATUALIZAR" ] && command -v update-grub >/dev/null; then update-grub 2>/dev/null || echo "marca: update-grub falhou"; fi
  echo "marca: removida"
  exit 0
fi

ler(){ sed -n "s/^$2=//p" "$1/nomes" 2>/dev/null | head -1 || true; }
ativa(){ local n; n=$(head -1 "$ETC" 2>/dev/null | tr -d '/ ' || true); echo "${n:-pomar}"; }
parte(){ [ -z "$SO" ] || [ "$SO" = "$1" ]; }
render(){ # svg cor altura saída: o logotipo numa cor, recortado, com a altura pedida
  local t; t=$(mktemp -d)
  sed "s/currentColor/$2/g; s/color:#[0-9a-fA-F]*/color:$2/" "$1" > "$t/l.svg"
  rsvg-convert -h 600 "$t/l.svg" -o "$t/g.png"
  convert "$t/g.png" -trim +repage -resize "x$3" -strip "$4"
  rm -rf "$t"
}

# Pacote: o pedido, ou o do repositório com o nome do ativo (mais novo que a cópia instalada), ou a cópia
# instalada (pacote de fora do repositório), ou o Pomar
# ($MARCA, se definido: a pasta de um pacote ou o nome de um pacote ao lado deste script)
if [ -z "$DIR" ] && [ -n "${MARCA:-}" ]; then
  if [ -f "$MARCA/nomes" ]; then DIR=$MARCA; elif [ -f "$AQUI/${MARCA##*/}/nomes" ]; then DIR=$AQUI/${MARCA##*/}; fi
fi
if [ -z "$DIR" ]; then
  for DIR in "$AQUI/$(ativa)" "$BASE/$(ativa)" "$AQUI/pomar"; do [ -f "$DIR/nomes" ] && break; done
fi
DIR=$(cd "$DIR" && pwd)
[ -f "$DIR/nomes" ] || { echo "ERRO: $DIR não é um pacote de marca (falta o arquivo nomes)" >&2; exit 1; }
NOME=$(ler "$DIR" pacote); NOME=${NOME:-$(basename "$DIR")}; NOME=${NOME//\//}
[ -f "$DIR/logo.svg" ] || { echo "ERRO: $DIR sem logo.svg" >&2; exit 1; }

# Arquivos do pacote (sem os .py, que são receitas e geradores) e a pasta sons/ (os sons do sistema da marca:
# .oga e sons.json, gerados por som/gerar-sons.py; o tema "pomar" em /usr/local/share/sounds aponta para atual/sons)
copiar_pacote(){
  ( cd "$1" && find . -maxdepth 1 -type f ! -name '*.py' ! -name '*.pyc' -exec cp -p {} "$2/" \; )
  if [ -d "$1/sons" ]; then
    ( cd "$1" && find sons -type f \( -name '*.oga' -o -name 'sons.json' \) -print0 | \
        while IFS= read -r -d '' f; do install -Dpm644 "$f" "$2/$f"; done )
  fi
  # sons-originais/: os sons do próprio macOS do dono (só no repositório privado, marca apple), no lugar dos
  # sintetizados e com o mesmo nivelamento; sem numpy/ffmpeg ou com erro, ficam os sintetizados
  if [ -f "$1/sons-originais/sons-mac.tar.xz" ]; then
    install -Dpm644 "$1/sons-originais/sons-mac.tar.xz" "$2/sons-originais/sons-mac.tar.xz"
    local imp; imp=$(cd "$AQUI/../som" 2>/dev/null && pwd)/importar-originais.py
    if [ -f "$imp" ]; then
      python3 "$imp" "$2/sons-originais/sons-mac.tar.xz" "$2/sons" || echo "marca: sons originais não importados (ficam os sintetizados)" >&2
    fi
  fi
  # apps/: atalhos (.desktop) e ícones que só esta marca traz (ex.: web apps da versão pessoal)
  if [ -d "$1/apps" ]; then
    ( cd "$1" && find apps -maxdepth 1 -type f \( -name '*.desktop' -o -name '*.svg' -o -name '*.png' \) -print0 | \
        while IFS= read -r -d '' f; do install -Dpm644 "$f" "$2/$f"; done )
  fi
}

# Atalhos da marca ativa em /usr/local/share/applications; os de outra marca (lista em .apps) saem
APPS_DIR=/usr/local/share/applications
aplicar_apps(){
  local lista=$BASE/.apps f n
  if [ -f "$lista" ]; then
    while IFS= read -r n; do [ -n "$n" ] && [ ! -f "$1/apps/$n" ] && rm -f "$APPS_DIR/$n"; done < "$lista"
  fi
  : > "$lista.novo"
  for f in "$1"/apps/*.desktop; do
    [ -f "$f" ] || continue
    n=$(basename "$f"); install -Dm644 "$f" "$APPS_DIR/$n"; echo "$n" >> "$lista.novo"
  done
  mv "$lista.novo" "$lista"
  command -v update-desktop-database >/dev/null && update-desktop-database -q "$APPS_DIR" 2>/dev/null || true
}

# 1) Instala o pacote (só no modo completo)
if [ -z "$SO" ]; then
  mkdir -p "$BASE" "$(dirname "$ETC")"
  if [ "$DIR" != "$BASE/$NOME" ]; then
    rm -rf "$BASE/$NOME.novo"; mkdir -p "$BASE/$NOME.novo"
    copiar_pacote "$DIR" "$BASE/$NOME.novo"
    rm -rf "$BASE/$NOME"; mv "$BASE/$NOME.novo" "$BASE/$NOME"
  fi
  # O Pomar fica sempre instalado: é o padrão das chaves que faltam
  if [ "$NOME" != pomar ] && [ -f "$AQUI/pomar/nomes" ] && [ "$AQUI/pomar" != "$BASE/pomar" ]; then
    rm -rf "$BASE/pomar"; mkdir -p "$BASE/pomar"
    copiar_pacote "$AQUI/pomar" "$BASE/pomar"
  fi
  chmod -R a+rX "$BASE"
  [ "$(cat "$ETC" 2>/dev/null)" = "$NOME" ] || { echo "$NOME" > "$ETC.novo"; mv "$ETC.novo" "$ETC"; }
  ln -sfn "$NOME" "$BASE/atual"
  DIR=$BASE/$NOME
  [ -n "$RAIZ" ] || aplicar_apps "$DIR"
  # Módulo Python dos apps e este script (o gancho do apt o chama de novo)
  if [ -z "$RAIZ" ]; then
    PY=$(python3 -c 'import sys; print(f"/usr/local/lib/python3.{sys.version_info.minor}/dist-packages")')
    [ ! -f "$AQUI/../comum/marca.py" ] || install -Dm644 "$AQUI/../comum/marca.py" "$PY/marca.py"
    [ "$(readlink -f "$0")" = /usr/local/sbin/pomar-marca ] || install -Dm755 "$0" /usr/local/sbin/pomar-marca
  fi
  echo "marca: pacote '$NOME' instalado em $BASE/$NOME"
fi

# 2) Textos da marca nos arquivos instalados:
#    - .desktop e units do systemd: X-Pomar-Nome=modelo dá o Name= (e Name[pt_BR]=) do grupo; X-Pomar-<Chave>=modelo
#      dá a linha <Chave>= (ex.: X-Pomar-Keywords=backup;{palavras.timemachine}, X-Pomar-Description=...).
#      Modelos: {chave} e {prep:chave} da tabela nomes (ver comum/marca.py). O systemd ignora chaves X-.
#    - plasmoides do projeto: Name e Description do metadata.json pelas chaves plasmoide.<id>.nome/.descricao.
if parte nomes; then
  PYM=$AQUI/../comum/marca.py; [ -f "$PYM" ] || PYM=$(python3 -c 'import marca; print(marca.__file__)' 2>/dev/null || true)
  if [ -n "$PYM" ] && [ -f "$PYM" ]; then
    POMAR_MARCA_DIR=$DIR python3 - "$PYM" "$RAIZ" <<'PY'
import glob, json, os, re, sys
from importlib.machinery import SourceFileLoader
m = SourceFileLoader('marca', sys.argv[1]).load_module()
raiz = sys.argv[2]
mudou = 0


def gravar(f, texto):
    global mudou
    st = os.stat(f)
    open(f, 'w', encoding='utf-8').write(texto)
    if os.geteuid() == 0:
        os.chown(f, st.st_uid, st.st_gid)
    mudou += 1


fs = [f for p in ('/usr/local/share/applications/*.desktop', '/usr/local/share/kglobalaccel/*.desktop',
                  '/home/*/.config/autostart/macbook-*.desktop', '/usr/local/lib/systemd/user/*.service',
                  '/usr/local/lib/systemd/user/*.timer') for f in glob.glob(raiz + p)]
X = re.compile(r'^X-Pomar-([^=]+)=(.*)$')
for f in fs:
    linhas = open(f, encoding='utf-8').read().split('\n')
    if not any(X.match(l) for l in linhas):
        continue
    # por grupo ([Desktop Entry], [Desktop Action x], [Unit]...): {início do grupo: {chave: (texto, linha do X-)}}
    grupos, atual = {}, None
    for i, l in enumerate(linhas):
        if l.startswith('['):
            atual = i
            continue
        x = X.match(l)
        if not x:
            continue
        k, v = x.group(1).strip(), x.group(2).strip()
        g = grupos.setdefault(atual, {})
        if k == 'Nome':
            t = m.texto(v if '{' in v else '{' + v + '}')
            g['Name'] = (t, i)
        else:
            g[k] = (m.texto(v), i)
    # chaves que já existem em cada grupo
    existe, atual = set(), None
    for l in linhas:
        if l.startswith('['):
            atual = l
            gi = linhas.index(l)
        elif '=' in l and not l.startswith(('X-Pomar-', '#')) and atual is not None:
            existe.add((gi, l.split('=', 1)[0]))
    novo, atual = [], None
    for i, l in enumerate(linhas):
        if l.startswith('['):
            atual = i
        k = l.split('=', 1)[0] if '=' in l and not l.startswith(('X-Pomar-', '#', '[')) else None
        g = grupos.get(atual, {})
        if k and (k in g or (k == 'Name[pt_BR]' and 'Name' in g)):
            l = k + '=' + g.get(k, g.get('Name'))[0]
        novo.append(l)
        if X.match(l):                 # chave que o arquivo não tem: entra logo depois do X-Pomar-
            for k, (t, j) in g.items():
                if j == i and (atual, k) not in existe:
                    novo.append(k + '=' + t)
    if novo != linhas:
        gravar(f, '\n'.join(novo))

for f in glob.glob(raiz + '/usr/share/plasma/plasmoids/br.projeto.*/metadata.json'):
    pid = os.path.basename(os.path.dirname(f))[len('br.projeto.'):]
    try:
        d = json.load(open(f, encoding='utf-8'))
    except (OSError, ValueError):
        continue
    k = d.get('KPlugin', {})
    antes = dict(k)
    for chave, campo in (('nome', 'Name'), ('descricao', 'Description')):
        v = m.nome(f'plasmoide.{pid}.{chave}', '')
        if v:
            k[campo] = v
    if k != antes:
        gravar(f, json.dumps(d, indent=4, ensure_ascii=False) + '\n')
print(f'marca: textos em {mudou} arquivo(s) atualizados')
PY
    [ -n "$RAIZ" ] || update-desktop-database -q /usr/local/share/applications 2>/dev/null || true
  else
    echo "marca: sem marca.py; nomes dos atalhos não atualizados" >&2
  fi
fi

# 3) Tela de boot (Plymouth, tema da etapa 56): o logotipo em branco, 92 px de altura
T=$RAIZ/usr/share/plymouth/themes/macos
if parte boot && [ -d "$T" ] && command -v rsvg-convert >/dev/null && command -v convert >/dev/null; then
  tmp=$(mktemp --suffix=.png); render "$DIR/logo.svg" '#ffffff' 92 "$tmp"
  # mesma imagem = mesmos pixels (o PNG guarda a data de criação, então os bytes mudam a cada vez)
  # nome e descrição do tema (chaves plymouth.nome e plymouth.descricao)
  pn=$(ler "$DIR" plymouth.nome); pd=$(ler "$DIR" plymouth.descricao); mudou_tema=
  if [ -f "$T/macos.plymouth" ] && [ -n "$pn" ]; then
    antes_t=$(cat "$T/macos.plymouth")
    sed -i -e "s|^Name=.*|Name=$pn|" ${pd:+-e "s|^Description=.*|Description=$pd|"} "$T/macos.plymouth"
    [ "$antes_t" = "$(cat "$T/macos.plymouth")" ] || mudou_tema=1
  fi
  if [ -z "$mudou_tema" ] && [ -f "$T/maca.png" ] && [ "$(compare -metric AE "$tmp" "$T/maca.png" null: 2>&1 || true)" = 0 ]; then
    rm -f "$tmp"; echo "marca: tela de boot já está com o logotipo do pacote"
  else
    install -m644 "$tmp" "$T/maca.png"; rm -f "$tmp"
    if [ -n "$ATUALIZAR" ]; then update-initramfs -u >/dev/null; fi
    echo "marca: tela de boot atualizada${ATUALIZAR:+ (initramfs refeito)}"
  fi
fi

# 4) GRUB: nome do sistema no menu (GRUB_DISTRIBUTOR) e o ícone dele no tema (classe = 1ª palavra, minúscula)
if parte grub && { [ -d "$RAIZ/etc/default/grub.d" ] || [ -n "$RAIZ" ]; }; then
  CFG=$RAIZ/etc/default/grub.d/97-marca.cfg
  TG=$RAIZ/boot/grub/themes/whitesur/icons
  REG=$BASE/.grub-icones
  DIST=$(ler "$DIR" grub.distribuidor)
  antes=$(cat "$CFG" 2>/dev/null || true)
  REGL=$BASE/.grub-idiomas
  # traduções e ícones postos antes por este script saem (troca de pacote)
  if [ -f "$REGL" ]; then while read -r i; do [ -n "$i" ] && rm -rf "$RAIZ/usr/share/locale/$i"; done < "$REGL"; rm -f "$REGL"; fi
  if [ -f "$REG" ]; then while read -r i; do [ -n "$i" ] && rm -f "$TG/$i"; done < "$REG"; rm -f "$REG"; fi
  if [ -n "$DIST" ]; then
    mkdir -p "$(dirname "$CFG")"
    # Só dentro do grub-mkconfig (que define pkgdatadir): o grub-install também lê este arquivo e usaria o nome como
    # pasta na ESP (EFI/<nome>) e entrada nova na NVRAM; lá o nome continua o do Ubuntu.
    { echo '# Marca do sistema (arquivos/marca/aplicar-marca.sh): nome no menu do GRUB'
      echo "if [ -n \"\${pkgdatadir:-}\" ]; then GRUB_DISTRIBUTOR=\"$DIST\"; fi"; } > "$CFG"
    # Textos do menu no idioma do sistema, se o pacote os tiver (grub-textos.<idioma>, msgid=tradução). O 10_linux
    # fixa TEXTDOMAINDIR=/usr/share/locale, então o grub.mo vai para um "idioma" só do pacote (pt_BR@pomar), escolhido
    # por LANGUAGE só dentro do grub-mkconfig; o grub.mo do sistema não é tocado.
    IDI=$(sed -n 's/^LANG=//p' "$RAIZ/etc/default/locale" 2>/dev/null | tr -d '"' | head -1 || true)
    L=${IDI%%.*}
    if [ -n "$L" ] && [ -f "$DIR/grub-textos.$L" ] && { [ -n "$RAIZ" ] || locale -a 2>/dev/null | grep -qix "$L.utf-\?8"; }; then
      MO=/usr/share/locale/$L@$NOME/LC_MESSAGES/grub.mo
      mkdir -p "$RAIZ$(dirname "$MO")"
      python3 - "$DIR/grub-textos.$L" "$RAIZ$MO" <<'PY'
import struct, sys
pares = {}
for l in open(sys.argv[1], encoding='utf-8'):
    l = l.rstrip('\n')
    if l.strip() and not l.startswith('#') and '=' in l:
        k, _, v = l.partition('=')
        pares[k] = v
pares[''] = 'Content-Type: text/plain; charset=UTF-8\n'
ks = sorted(pares)
ids = [k.encode() for k in ks]; strs = [pares[k].encode() for k in ks]
n = len(ks); o_ids = 28; o_strs = o_ids + 8 * n; dados = o_strs + 8 * n
tab_i, tab_s, blob = [], [], b''
for b in ids:
    tab_i.append((len(b), dados + len(blob))); blob += b + b'\0'
for b in strs:
    tab_s.append((len(b), dados + len(blob))); blob += b + b'\0'
out = struct.pack('<7I', 0x950412de, 0, n, o_ids, o_strs, 0, dados)
out += b''.join(struct.pack('<2I', *t) for t in tab_i) + b''.join(struct.pack('<2I', *t) for t in tab_s) + blob
open(sys.argv[2], 'wb').write(out)
PY
      mkdir -p "$BASE"; echo "$L@$NOME" >> "$REGL"
      echo "if [ -n \"\${pkgdatadir:-}\" ]; then export LC_ALL=$IDI LANGUAGE=$L@$NOME; fi" >> "$CFG"
    fi
    classe=$(echo "$DIST" | tr 'A-Z' 'a-z' | cut -d' ' -f1 | sed 's/[^[:alnum:]_]/_/g')
    if [ -d "$TG" ] && [ ! -e "$TG/$classe.png" ] && command -v rsvg-convert >/dev/null; then
      tmp=$(mktemp --suffix=.png); render "$DIR/logo.svg" '#ffffff' 28 "$tmp"
      convert "$tmp" -background none -gravity center -extent 32x32 -strip "$TG/$classe.png"; rm -f "$tmp"
      mkdir -p "$BASE"; echo "$classe.png" > "$REG"
    fi
  else
    rm -f "$CFG"
  fi
  # Fundo do tema: grub-fundo.jpg do pacote, ou o original do whitesur (do grub2-themes baixado pela etapa 55),
  # no tamanho do fundo atual. Só regrava se os pixels mudarem.
  FT=$RAIZ/boot/grub/themes/whitesur/background.jpg
  FO=$RAIZ/opt/projeto-macbook/fontes/grub2-themes/backgrounds/1080p/background-whitesur.jpg
  [ -f "$FO" ] || FO=$RAIZ/opt/pomar/dados/fontes/grub2-themes/backgrounds/1080p/background-whitesur.jpg
  FN=$DIR/grub-fundo.jpg; [ -f "$FN" ] || FN=$FO
  if [ -f "$FT" ] && [ -f "$FN" ] && command -v convert >/dev/null; then
    tam=$(identify -format '%wx%h' "$FT" 2>/dev/null || echo 1920x1080)
    tmp=$(mktemp --suffix=.jpg); convert "$FN" -resize "$tam^" -gravity center -extent "$tam" "$tmp"
    if [ "$(compare -metric AE "$tmp" "$FT" null: 2>&1 || true)" != 0 ]; then
      install -m644 "$tmp" "$FT"; echo "marca: fundo do GRUB trocado"
    fi
    rm -f "$tmp"
  fi
  if [ "$antes" != "$(cat "$CFG" 2>/dev/null || true)" ]; then
    if [ -n "$ATUALIZAR" ]; then
      t=$(mktemp)
      if grub-mkconfig -o "$t" 2>/dev/null && grub-script-check "$t"; then rm -f "$t"; update-grub 2>/dev/null; sync
      else rm -f "$t" "$CFG"; echo "ERRO: GRUB inválido com a marca; configuração anterior mantida" >&2; exit 1; fi
    fi
    echo "marca: GRUB ${DIST:+com \"$DIST\"}${DIST:-com o nome padrão do sistema}"
  fi
fi

# 5) Nome do sistema: /etc/os-release (só NAME e PRETTY_NAME; ID, ID_LIKE, VERSION_* intactos) e Configurações ▸ Sobre.
#    /etc/os-release é um link para /usr/lib/os-release (do base-files): vira um arquivo gerado a partir dele, refeito
#    depois de cada apt pelo gancho 99pomar-marca. Sem sistema.nome no pacote, o link original volta.
if parte sistema; then
  OS=$RAIZ/etc/os-release
  KCM=$RAIZ/etc/xdg/kcm-about-distrorc
  GANCHO=$RAIZ/etc/apt/apt.conf.d/99pomar-marca
  SIS=$(ler "$DIR" sistema.nome); VER=$(ler "$DIR" sistema.versao)
  SINAL='# pomar-marca: gerado de /usr/lib/os-release por aplicar-marca.sh'
  if [ -n "$SIS" ] && [ -f "$RAIZ/usr/lib/os-release" ]; then
    orig=$(sed -n 's/^PRETTY_NAME=//p' "$RAIZ/usr/lib/os-release" | tr -d '"')
    { echo "$SINAL"
      sed -e "s|^NAME=.*|NAME=\"$SIS\"|" -e "s|^PRETTY_NAME=.*|PRETTY_NAME=\"$SIS${VER:+ $VER} ($orig)\"|" "$RAIZ/usr/lib/os-release"
    } > "$OS.novo"
    if [ -L "$OS" ] || ! cmp -s "$OS.novo" "$OS"; then mv -f "$OS.novo" "$OS"; echo "marca: os-release com \"$SIS\""; else rm -f "$OS.novo"; fi
    mkdir -p "$(dirname "$KCM")" "$(dirname "$GANCHO")"
    LOGO=/usr/local/share/pomar/marca/$NOME/logo-256.png
    if command -v rsvg-convert >/dev/null && [ -d "$RAIZ$(dirname "$LOGO")" ]; then
      [ -f "$RAIZ$LOGO" ] || { tmp=$(mktemp --suffix=.png); render "$DIR/logo.svg" '#1d1d1f' 200 "$tmp"
        convert "$tmp" -background none -gravity center -extent 256x256 -strip "$RAIZ$LOGO"; rm -f "$tmp"; chmod 644 "$RAIZ$LOGO"; }
    fi
    var=$(sed -n 's/^VERSION=//p' "$RAIZ/usr/lib/os-release" | tr -d '"')
    { echo '# pomar-marca: Configurações ▸ Sobre (aplicar-marca.sh)'
      echo '[General]'; echo "Name=$SIS"; [ ! -f "$RAIZ$LOGO" ] || echo "LogoPath=$LOGO"
      echo "Variant=Ubuntu ${var}"; } > "$KCM"
    printf '%s\n' 'DPkg::Post-Invoke { "[ ! -x /usr/local/sbin/pomar-marca ] || /usr/local/sbin/pomar-marca --so sistema >/dev/null || true"; };' > "$GANCHO"
  else
    if [ -f "$OS" ] && [ ! -L "$OS" ] && head -1 "$OS" | grep -qF "$SINAL"; then
      ln -sfn ../usr/lib/os-release "$OS"; echo "marca: os-release original de volta"
    fi
    if [ -f "$KCM" ] && head -1 "$KCM" | grep -q '^# pomar-marca'; then rm -f "$KCM"; fi
    rm -f "$GANCHO"
  fi
fi

# 6) Ícones do tema (MacTahoe) que trazem o logotipo de outra marca: o arquivo `icones` do pacote diz, um por linha,
#    `nome=outro` (usa o ícone `outro` do mesmo tema, no mesmo tamanho) ou `nome=@logo` (o logotipo do pacote, na cor
#    do ícone original). Sem o arquivo, os ícones originais do tema voltam.
if parte icones; then
  icones_restaurar >/dev/null
  if [ -f "$DIR/icones" ] && ls -d "$ICONES_TEMA"/MacTahoe*/ >/dev/null 2>&1; then
    mkdir -p "$BASE/.icones-originais"; : > "$BASE/.icones"; n=0
    while IFS='=' read -r nome alvo; do
      nome=${nome// /}; alvo=${alvo// /}
      case "$nome" in ''|\#*) continue;; esac
      while read -r f; do
        rel=${f#"$ICONES_TEMA"/}; tema=${rel%%/*}; tam=$(basename "$(dirname "$f")")
        if [ "$alvo" = @logo ]; then
          cor=$(grep -oE 'fill(:|=")#[0-9a-fA-F]{3,6}' "$f" | grep -oE '#[0-9a-fA-F]+' | head -1 || true)
          novo=$(sed "s/currentColor/${cor:-#333333}/g" "$DIR/logo.svg")
        else
          src=
          for c in "$ICONES_TEMA/$tema"/*/"$tam/$alvo.svg" "$ICONES_TEMA/MacTahoe"/*/"$tam/$alvo.svg" \
                   "$ICONES_TEMA/$tema"/*/scalable/"$alvo.svg" "$ICONES_TEMA/MacTahoe"/*/scalable/"$alvo.svg"; do
            [ -e "$c" ] && { src=$c; break; }
          done
          [ -n "$src" ] || continue
          novo=$(cat "$src")
        fi
        mkdir -p "$BASE/.icones-originais/$(dirname "$rel")"
        cp -a "$f" "$BASE/.icones-originais/$rel"
        rm -f "$f"; printf '%s\n%s\n' "$novo" "$SINAL_ICONE" > "$f"; chmod 644 "$f"
        echo "$rel" >> "$BASE/.icones"; n=$((n + 1))
      done < <(find "$ICONES_TEMA"/MacTahoe*/ -name "$nome.svg" \( -type f -o -type l \) 2>/dev/null | sort)
    done < "$DIR/icones"
    icones_cache
    echo "marca: $n ícones do tema trocados"
  elif [ -n "${ICONES_MUDOU:-}" ]; then
    icones_cache
  fi
fi

[ -n "$SO" ] || echo "marca: '$NOME' aplicada. A barra superior e a Dock mostram os nomes novos no próximo login."
