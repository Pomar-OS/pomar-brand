import sys
exec(open(__import__('os').path.join(__import__('os').path.dirname(__file__), 'formas.py')).read())
def broto():
    f1 = QPainterPath(QPointF(51, 18)); f1.cubicTo(55, 10, 62, 8, 67, 10); f1.cubicTo(63, 17, 57, 20, 51, 18)
    f2 = QPainterPath(QPointF(50, 20)); f2.cubicTo(46, 14, 40, 13, 35, 15); f2.cubicTo(39, 21, 45, 22, 50, 20)
    return f1.united(f2)
def pomar():
    return corpo().subtracted(circulo(83, 62, 13.5)).united(cabo()).united(broto())
def escalar(p, s, cx, cy, dy=0):
    t = QTransform(); t.translate(cx, cy + dy); t.scale(s, s); t.translate(-cx, -cy); return t.map(p)
def cabo_grosso():
    p = QPainterPath(QPointF(47.6, 28))
    p.cubicTo(47.6, 21, 48.8, 15, 52, 10)
    p.lineTo(56, 12.5)
    p.cubicTo(53.2, 17, 52.4, 22, 52.4, 28)
    p.closeSubpath(); return p
def pomar_pequeno():
    # Mesmo desenho para 14-24 px (barra superior): mordida mais funda no bojo, cabo e broto mais grossos,
    # para a mordida e as duas folhinhas não sumirem no tamanho do menu.
    return corpo().subtracted(circulo(80, 64, 17)).united(cabo_grosso()).united(escalar(broto(), 1.8, 51, 19, -5))
def salvar_svg(P, arquivo, caixa):
    d = []; i = 0; n = P.elementCount()
    while i < n:
        e = P.elementAt(i)
        if e.type == 0: d.append(f"M{e.x:.2f} {e.y:.2f}"); i += 1
        elif e.type == 1: d.append(f"L{e.x:.2f} {e.y:.2f}"); i += 1
        else:
            a, b = P.elementAt(i + 1), P.elementAt(i + 2)
            d.append(f"C{e.x:.2f} {e.y:.2f} {a.x:.2f} {a.y:.2f} {b.x:.2f} {b.y:.2f}"); i += 3
    open(arquivo, 'w').write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{caixa}"><title>Pomar OS</title>'
                             f'<path fill="currentColor" fill-rule="nonzero" d="{" ".join(d)}"/></svg>\n')
P = pomar()
# SVGs a partir do mesmo desenho: logo.svg (caixa 10 0 80 120) e logo-pequeno.svg (barra; 7 unidades a mais em cima)
salvar_svg(P, 'logo.svg', '10 0 80 120')
salvar_svg(pomar_pequeno(), 'logo-pequeno.svg', '10 -7 80 120')
W, H = 1100, 440
img = QImage(W, H, QImage.Format_ARGB32); img.fill(QColor('#f2f2f7'))
pt = QPainter(img); pt.setRenderHint(QPainter.Antialiasing); pt.setFont(QFont('DejaVu Sans', 15))
pt.fillRect(QRectF(W / 2, 0, W / 2, H), QColor('#1c1c1e'))
for k, (cor, barra) in enumerate([(QColor('#1d1d1f'), QColor('#d9d9de')), (QColor('#f5f5f7'), QColor('#2c2c2e'))]):
    x0 = k * W / 2
    def p(x, y, lado):
        pt.save(); pt.translate(x, y); s = lado / 120.0; pt.scale(s, s); pt.translate(10, 0); pt.fillPath(P, cor); pt.restore()
    p(x0 + 40, 30, 300)
    pt.fillRect(QRectF(x0 + 330, 80, 190, 26), barra); p(x0 + 334, 81, 23)
    pt.setPen(cor); pt.drawText(QPointF(x0 + 358, 98), 'Arquivo  Editar')
    pt.drawText(QPointF(x0 + 330, 70), 'na barra:')
    p(x0 + 360, 150, 64); pt.drawText(QPointF(x0 + 330, 140), 'ícone médio:')
    pt.drawText(QPointF(x0 + 330, 260), 'Pomar OS')
pt.end(); img.save(os.path.join(os.environ.get('PREVIA', '/tmp'), 'pomar-final.png'))
z = QImage(80, 30, QImage.Format_ARGB32); z.fill(QColor('#d9d9de'))
q = QPainter(z); q.setRenderHint(QPainter.Antialiasing); q.fillRect(QRectF(40, 0, 40, 30), QColor('#2c2c2e'))
for j, cor in enumerate([QColor('#1d1d1f'), QColor('#f5f5f7')]):
    q.save(); q.translate(j * 40 + 8, 4); q.scale(23 / 120, 23 / 120); q.translate(10, 0); q.fillPath(P, cor); q.restore()
q.end(); z.scaled(480, 180, Qt.IgnoreAspectRatio, Qt.FastTransformation).save(os.path.join(os.environ.get('PREVIA', '/tmp'), 'pomar-zoom.png'))
