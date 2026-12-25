"""Sons do Pomar (pacote de marca público): receitas originais, feitas do zero com o motor som/sintese.py.

O caráter segue o de um sistema de mesa atual (curto, macio, de vidro e madeira), mas cada som é nosso: outras
alturas, outros timbres e outros nomes, tirados do pomar. O som de inicialização é um arpejo que floresce
(kalimba e um coro suave em Ré com nona), de propósito diferente de qualquer acorde de inicialização conhecido.
Gerar: python3 scripts/remote/arquivos/som/gerar-sons.py pomar
"""
import numpy as np

from sintese import (TAXA, curva, env_janela, env_pontos, env_queda, eco, fm, juntar, modal, nota,
                     passa_baixa, passa_banda, reverb, ruido, seno, serra, silencio, tempo, triangulo)

NOME = 'Pomar'

# Parciais de referência (razões medidas de barras e taças ideais, arredondadas)
VIDRO = [(1, 1.0, 0.55), (2.32, 0.42, 0.30), (4.25, 0.22, 0.16), (6.63, 0.10, 0.09)]
MADEIRA = [(1, 1.0, 0.16), (3.93, 0.32, 0.05), (9.0, 0.10, 0.02)]          # marimba (barra afinada)
KALIMBA = [(1, 1.0, 0.7), (5.4, 0.18, 0.07), (8.9, 0.07, 0.03)]
SININHO = [(1, 1.0, 0.9), (2.76, 0.5, 0.45), (5.40, 0.26, 0.22), (8.93, 0.12, 0.10)]


def _sala(x, t=0.9, m=0.18, brilho=7000):
    return reverb(x, tamanho=t, mistura=m, brilho=brilho)


# ---------------------------------------------------------------- alertas (a lista de Ajustes ▸ Som)
def orvalho():          # padrão: gota de vidro, duas alturas quase juntas
    a = modal(nota('E6'), 0.7, VIDRO)
    b = modal(nota('B6'), 0.6, VIDRO) * 0.55
    return _sala(juntar((a, 0), (b, 0.055))[0], 0.8, 0.16)


def gota():             # pingo d'água: seno que sobe rápido
    d = 0.18
    x = seno((nota('A5'), nota('A6'), 0.6), d) * env_queda(d, 0.05, 0.001)
    return _sala(x, 0.6, 0.15)


def cristal():          # taça tocada de leve, longa
    x = modal(nota('C#7'), 1.4, [(1, 1.0, 0.9), (2.32, 0.30, 0.5), (4.25, 0.12, 0.25)])
    return _sala(x, 1.4, 0.22, 9000)


def sino():             # sininho de porta, duas batidas
    a = modal(nota('G5'), 1.2, SININHO)
    return _sala(juntar((a, 0), (a * 0.6, 0.16))[0], 1.2, 0.2)


def graveto():          # madeira seca: estalo grave e curto
    x = modal(nota('D4'), 0.35, MADEIRA)
    x += passa_banda(ruido(0.35, 11), 1800, 2) * env_queda(0.35, 0.008) * 0.6
    return _sala(x, 0.5, 0.12, 5000)


def bolha():            # bolha que sobe e estoura
    d = 0.22
    x = seno((nota('D5'), nota('D6'), 0.4), d) * env_pontos(d, [(0, 0), (0.01, 1), (0.12, 0.6), (d, 0)])
    return _sala(x, 0.6, 0.14)


def brisa():            # sopro filtrado com uma nota escondida
    d = 0.75
    n = passa_banda(ruido(d, 5), curva(d, 500, 1100), 6) * env_janela(d, 0.25, 0.4)
    t = seno(nota('A5'), d) * env_janela(d, 0.3, 0.4) * 0.25
    return _sala(n * 2.5 + t, 0.8, 0.2, 5000)


def seixo():            # pedrinha batendo em pedra: dois cliques secos e um tom curto
    def clique(s):
        return passa_banda(ruido(0.06, s), 3200, 3) * env_queda(0.06, 0.006, 0.0005)
    tom = modal(nota('F#6'), 0.25, [(1, 1, 0.06), (2.9, 0.4, 0.03)]) * 0.5
    return _sala(juntar((clique(3), 0), (clique(4) * 0.7, 0.07), (tom, 0.07))[0], 0.5, 0.12)


def pio():              # passarinho: dois chilreios
    def chil(f0, f1):
        d = 0.09
        return seno((f0, f1, 0.7), d) * env_janela(d, 0.01, 0.05)
    return _sala(juntar((chil(2600, 3900), 0), (chil(2800, 4300), 0.12))[0], 0.6, 0.16)


def marimba():          # duas notas de marimba, descendo uma quinta
    a = modal(nota('E5'), 0.45, MADEIRA)
    b = modal(nota('A4'), 0.55, MADEIRA)
    return _sala(juntar((a, 0), (b, 0.11))[0], 0.7, 0.15)


def fagulha():          # faísca: brilho curto de FM
    d = 0.4
    x = fm(nota('A6'), nota('A6') * 1.41, 2.5, d, 0.05) * env_queda(d, 0.09, 0.001)
    return _sala(x, 0.8, 0.2, 9000)


def grilo():            # grilo: trinado rápido
    d = 0.32
    t = tempo(d)
    x = seno(4400, d) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 32 * t))) * env_janela(d, 0.02, 0.08)
    return _sala(passa_baixa(x, 7000), 0.5, 0.12)


def eco_():             # nota de vidro com eco que se afasta
    x = modal(nota('B5'), 0.4, VIDRO)
    return _sala(eco(x, 0.13, 0.45, 3), 0.9, 0.18)


def grave():            # batida grave e abafada (o "não" do sistema)
    d = 0.4
    x = triangulo((nota('A2'), nota('F2'), 1), d) * env_queda(d, 0.12, 0.003)
    x = passa_baixa(x, curva(d, 1200, 300))
    return _sala(x, 0.5, 0.1, 3000)


ALERTA_PADRAO = 'orvalho'
ALERTAS = [
    ('orvalho', 'Orvalho', orvalho), ('bolha', 'Bolha', bolha), ('brisa', 'Brisa', brisa),
    ('cristal', 'Cristal', cristal), ('eco', 'Eco', eco_), ('fagulha', 'Fagulha', fagulha),
    ('gota', 'Gota', gota), ('graveto', 'Graveto', graveto), ('grave', 'Grave', grave),
    ('grilo', 'Grilo', grilo), ('marimba', 'Marimba', marimba), ('pio', 'Pio', pio),
    ('seixo', 'Seixo', seixo), ('sino', 'Sino', sino),
]


# ---------------------------------------------------------------- eventos (nomes do tema de som do freedesktop)
def lixeira():          # folhas secas varridas
    d = 0.7
    x = np.zeros(int(d * TAXA))
    rng = np.random.default_rng(21)
    for i in range(38):
        t0 = rng.uniform(0, d - 0.08) ** 1.3
        g = passa_banda(ruido(0.05, 100 + i), rng.uniform(1500, 5000), 1.5) * env_queda(0.05, 0.01, 0.0008)
        k = int(t0 * TAXA)
        x[k:k + len(g)] += g * rng.uniform(0.3, 1.0) * (1 - t0 / d)
    x += passa_banda(ruido(d, 22), curva(d, 2500, 900), 0.8) * env_janela(d, 0.05, 0.4) * 0.5
    return _sala(x, 0.5, 0.1, 6000)


def obturador():        # câmera: um clique de madeira e mola, sem imitar câmera de verdade
    def k(s, f):
        return passa_banda(ruido(0.05, s), f, 2.5) * env_queda(0.05, 0.007, 0.0004)
    return _sala(juntar((k(31, 2600), 0), (modal(nota('C6'), 0.08, [(1, 1, 0.02)]) * 0.4, 0.005),
                        (k(32, 1700) * 0.8, 0.085))[0], 0.4, 0.08)


def captura():          # captura de tela: clique e um brilho
    b = modal(nota('A6'), 0.3, [(1, 1, 0.12), (2.3, 0.3, 0.05)]) * 0.35
    return juntar((obturador(), 0), (b, 0.09))


def volume():           # retorno do volume: gota curta e macia
    d = 0.09
    x = seno((nota('E5'), nota('B5'), 0.5), d) * env_queda(d, 0.025, 0.002)
    return passa_baixa(x, 4000)


def chegou():           # mensagem: duas gotas de kalimba subindo
    a = modal(nota('D6'), 0.5, KALIMBA)
    b = modal(nota('A6'), 0.6, KALIMBA)
    return _sala(juntar((a, 0), (b * 0.8, 0.09))[0], 0.8, 0.16)


def correio_novo():     # e-mail: três notas de vidro
    p = [modal(nota(n), 0.6, VIDRO) for n in ('A5', 'E6', 'A6')]
    return _sala(juntar((p[0], 0), (p[1] * 0.8, 0.08), (p[2] * 0.6, 0.16))[0], 0.9, 0.18)


def enviado():          # e-mail enviado: vento que passa da esquerda para a direita
    d = 0.55
    n = passa_banda(ruido(d, 41), curva(d, 600, 3800, 0.8), 2.2) * env_pontos(d, [(0, 0), (0.18, 1), (d, 0)])
    t = tempo(d)
    p = np.clip(t / d * 2 - 1, -1, 1)
    a = (p + 1) * np.pi / 4
    return np.stack([n * np.cos(a), n * np.sin(a)])


def concluido():        # tarefa concluída: duas notas de sininho, terça maior
    a = modal(nota('C6'), 0.9, SININHO)
    b = modal(nota('E6'), 1.0, SININHO)
    return _sala(juntar((a, 0), (b * 0.8, 0.12))[0], 1.0, 0.18)


def conectado():        # dispositivo conectado: madeira subindo
    return _sala(juntar((modal(nota('G5'), 0.3, MADEIRA), 0), (modal(nota('D6'), 0.35, MADEIRA), 0.08))[0], 0.5, 0.12)


def desconectado():     # dispositivo removido: madeira descendo
    return _sala(juntar((modal(nota('D6'), 0.3, MADEIRA), 0), (modal(nota('G5'), 0.35, MADEIRA), 0.08))[0], 0.5, 0.12)


def tomada():           # carregador ligado: um sininho claro
    return _sala(modal(nota('B6'), 1.0, SININHO), 1.0, 0.2, 9000)


def sem_tomada():       # carregador tirado: o mesmo sininho, mais baixo e curto
    return _sala(modal(nota('F#6'), 0.6, SININHO) * 0.8, 0.8, 0.18)


def bateria_fraca():    # duas notas descendo, macias
    a = modal(nota('E5'), 0.5, KALIMBA)
    b = modal(nota('C5'), 0.6, KALIMBA)
    return _sala(juntar((a, 0), (b, 0.16))[0], 0.8, 0.16)


def despertador():      # Relógio: três pulsos de kalimba, como gotas em sequência (o app repete)
    p = modal(nota('A5'), 0.3, KALIMBA) + modal(nota('E6'), 0.3, KALIMBA) * 0.5
    x = juntar((p, 0), (p, 0.18), (p, 0.36), (silencio(0.5), 0.36))
    return _sala(x[0], 0.7, 0.15)


def atencao():          # janela pedindo atenção: uma nota suave
    return _sala(modal(nota('G6'), 0.4, KALIMBA) * 0.8, 0.6, 0.14)


def informacao():       # aviso informativo: gota baixa
    return _sala(modal(nota('E6'), 0.35, KALIMBA) * 0.7, 0.6, 0.14)


def sair():             # fim de sessão: dois tons descendo
    a = modal(nota('A5'), 0.6, KALIMBA)
    b = modal(nota('D5'), 0.8, KALIMBA)
    return _sala(juntar((a, 0), (b, 0.14))[0], 1.0, 0.2)


def inicializacao():    # a flor: arpejo de kalimba em Ré com nona, sobre um coro macio que abre
    d = 2.6
    notas = ['D4', 'A4', 'E5', 'F#5', 'A5', 'E6']
    partes = []
    for i, n in enumerate(notas):
        partes.append((modal(nota(n), 1.8, KALIMBA) * (0.9 - i * 0.07), i * 0.085))
    coro = np.zeros(int(d * TAXA))
    for n in ('D3', 'A3', 'E4', 'F#4'):
        for desv in (-0.12, 0.0, 0.11):
            f = nota(n) * 2 ** (desv / 12)
            coro += serra(f, d, 10)
    coro = passa_baixa(coro, curva(d, 500, 2600, 0.6)) * env_pontos(d, [(0, 0), (0.6, 0.5), (1.4, 0.4), (d, 0)])
    partes.append((coro * 0.05, 0.25))
    x = juntar(*partes)
    return reverb(x[0], tamanho=2.2, mistura=0.3, brilho=6500)


EVENTOS = {
    'trash-empty': lixeira,
    'camera-shutter': obturador,
    'screen-capture': captura,
    'audio-volume-change': volume,
    'message-new-instant': chegou,
    'message-new-email': correio_novo,
    'message-sent-email': enviado,
    'complete': concluido,
    'device-added': conectado,
    'device-removed': desconectado,
    'power-plug': tomada,
    'power-unplug': sem_tomada,
    'battery-low': bateria_fraca,
    'battery-caution': bateria_fraca,
    'alarm-clock-elapsed': despertador,
    'window-attention': atencao,
    'dialog-information': informacao,
    'service-login': chegou,
    'service-logout': sair,
    'desktop-logout': sair,
}
INICIALIZACAO = inicializacao


# ---------------------------------------------------------------- sons dos apps do projeto
def lixeira_mover():    # Arquivos: mover para a Lixeira (um punhado de folhas)
    d = 0.32
    x = np.zeros(int(d * TAXA))
    rng = np.random.default_rng(23)
    for i in range(14):
        t0 = rng.uniform(0, d - 0.06)
        g = passa_banda(ruido(0.04, 200 + i), rng.uniform(1800, 4500), 1.5) * env_queda(0.04, 0.008, 0.0008)
        k = int(t0 * TAXA)
        x[k:k + len(g)] += g * rng.uniform(0.4, 1.0)
    return _sala(x, 0.4, 0.08)


def contagem():         # Câmera: bipe da contagem 3-2-1
    return _sala(modal(nota('E6'), 0.25, KALIMBA) * 0.9, 0.4, 0.1)


def peca():             # Xadrez: peça de madeira na casa
    x = modal(nota('G3'), 0.18, [(1, 1, 0.04), (2.6, 0.5, 0.02), (5.1, 0.2, 0.01)])
    x += passa_banda(ruido(0.18, 61), 900, 1.5) * env_queda(0.18, 0.006, 0.0004) * 0.7
    return _sala(x, 0.3, 0.06, 4000)


def captura_peca():     # Xadrez: captura (duas peças se tocam)
    return juntar((peca(), 0), (peca() * 0.8, 0.06))


def xeque():            # Xadrez: xeque (peça e um sininho de aviso)
    return juntar((peca(), 0), (_sala(modal(nota('A6'), 0.4, SININHO) * 0.35, 0.5, 0.12), 0.05))


def gravar_inicio():    # Gravador: começou (duas gotas subindo)
    return _sala(juntar((modal(nota('C6'), 0.2, KALIMBA), 0), (modal(nota('G6'), 0.25, KALIMBA), 0.07))[0], 0.4, 0.1)


def gravar_fim():       # Gravador: parou (duas gotas descendo)
    return _sala(juntar((modal(nota('G6'), 0.2, KALIMBA), 0), (modal(nota('C6'), 0.25, KALIMBA), 0.07))[0], 0.4, 0.1)


def sem_correio():      # Correio: nenhuma mensagem nova (uma gota baixa)
    return _sala(modal(nota('A4'), 0.4, KALIMBA) * 0.8, 0.5, 0.12)


def lembrete():         # Lembretes e Calendário: três notas de sininho
    p = [modal(nota(n), 0.7, SININHO) for n in ('E6', 'G#6', 'B6')]
    return _sala(juntar((p[0], 0), (p[1] * 0.8, 0.1), (p[2] * 0.7, 0.2))[0], 1.0, 0.18)


def puf():              # Dock: item que sai e vira poeira (sopro que sobe e um estalinho de semente)
    d = 0.38
    n = passa_banda(ruido(d, 93), curva(d, 900, 3200, 0.7), 1.4)
    n *= env_pontos(d, [(0, 0), (0.02, 1), (0.1, 0.45), (d, 0)])
    estalo = modal(nota('C6'), 0.12, [(1, 1, 0.025), (2.7, 0.4, 0.01)]) * 0.25
    return _sala(juntar((n, 0), (estalo, 0.01))[0], 0.4, 0.1, 6000)


EVENTOS.update({
    'dock-poof': puf,
    'trash-move': lixeira_mover,
    'countdown-tick': contagem,
    'chess-move': peca,
    'chess-capture': captura_peca,
    'chess-check': xeque,
    'record-start': gravar_inicio,
    'record-stop': gravar_fim,
    'mail-no-new': sem_correio,
    'reminder-due': lembrete,
})


# ---------------------------------------------------------------- toques do Relógio (o app repete cada um)
def _repete(fn, vezes, passo, fim=0.4):
    x = juntar(*[(fn(), i * passo) for i in range(vezes)], (silencio(fim), (vezes - 1) * passo))
    return x[0]


def despertar():        # pulsos de kalimba (o padrão)
    return despertador()


def aurora():           # coro que abre e sininhos por cima
    d = 2.2
    coro = sum(serra(nota(n) * 2 ** (dv / 12), d, 8) for n in ('A3', 'E4', 'C#5') for dv in (-0.1, 0.1))
    coro = passa_baixa(coro, curva(d, 400, 2200)) * env_pontos(d, [(0, 0), (0.9, 0.6), (d, 0)]) * 0.06
    sinos = juntar(*[(modal(nota(n), 0.9, SININHO) * 0.5, 0.5 + i * 0.22) for i, n in enumerate(('E6', 'A6', 'C#7', 'E7'))])
    return _sala(juntar((coro, 0), (sinos[0], 0))[0], 1.4, 0.25)


def sabia():            # canto de passarinho
    def frase(s):
        rng = np.random.default_rng(s)
        partes = []
        t = 0.0
        for _ in range(5):
            d = rng.uniform(0.05, 0.11)
            f0, f1 = rng.uniform(2200, 3200), rng.uniform(2600, 4200)
            partes.append((seno((f0, f1, 0.7), d) * env_janela(d, 0.008, 0.03), t))
            t += d + rng.uniform(0.02, 0.06)
        return juntar(*partes)[0]
    return _sala(juntar((frase(1), 0), (frase(2) * 0.8, 0.75), (silencio(0.5), 1.2))[0], 0.9, 0.2)


def campanario():       # sino grande, duas badaladas
    sino_ = [(0.5, 0.6, 2.0), (1, 1.0, 1.4), (1.19, 0.5, 1.0), (1.5, 0.35, 0.8), (2.0, 0.3, 0.6), (2.74, 0.15, 0.4)]
    return _sala(juntar((modal(nota('D5'), 2.2, sino_), 0), (modal(nota('A4'), 2.2, sino_) * 0.8, 0.9))[0], 1.8, 0.25)


def cascata():          # arpejos que descem como água
    notas = ['E7', 'B6', 'G#6', 'E6', 'B5', 'G#5']
    return _sala(juntar(*[(modal(nota(n), 0.6, VIDRO) * 0.6, i * 0.07) for i, n in enumerate(notas)],
                        (silencio(0.6), 0.6))[0], 1.2, 0.22, 9000)


def vagalume():         # cintilar agudo
    rng = np.random.default_rng(9)
    notas = ['B6', 'E7', 'F#7', 'B7']
    return _sala(juntar(*[(modal(nota(notas[rng.integers(4)]), 0.5, VIDRO) * rng.uniform(0.3, 0.7), i * 0.11)
                          for i in range(10)], (silencio(0.4), 1.0))[0], 1.2, 0.25, 10000)


def colmeia():          # pulsos ritmados, graves e macios
    def pulso():
        d = 0.12
        return passa_baixa(triangulo(nota('D4'), d) + 0.5 * triangulo(nota('A4'), d), 1800) * env_janela(d, 0.005, 0.06)
    return _sala(_repete(pulso, 6, 0.16, 0.3), 0.5, 0.12)


def mare():             # onda que vem e vai, com uma nota longa
    d = 2.4
    n = passa_banda(ruido(d, 71), curva(d, 400, 1400, 1.0), 0.8) * env_pontos(d, [(0, 0), (1.1, 1), (d, 0)])
    t = seno(nota('E5'), d) * env_pontos(d, [(0, 0), (0.8, 0.25), (d, 0)])
    return _sala(n + t, 1.2, 0.2, 5000)


ALARME_PADRAO = 'despertar'
ALARMES = [
    ('despertar', 'Despertar', despertar), ('alvorada', 'Alvorada', aurora), ('campanario', 'Campanário', campanario),
    ('cascata', 'Cascata', cascata), ('colmeia', 'Colmeia', colmeia), ('mare', 'Maré', mare),
    ('sabia', 'Sabiá', sabia), ('vagalume', 'Vaga-lume', vagalume),
]
