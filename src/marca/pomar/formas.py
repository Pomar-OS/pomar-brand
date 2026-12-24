# Formas do logotipo do Pomar OS (pera). Usado por desenhar-logo.py.
import os, sys
os.environ['QT_QPA_PLATFORM'] = 'offscreen'
from PyQt5.QtCore import Qt, QPointF, QRectF
from PyQt5.QtGui import QGuiApplication, QImage, QPainter, QPainterPath, QColor, QFont, QTransform
app = QGuiApplication(sys.argv)

def corpo():
    p = QPainterPath(QPointF(50, 26))
    p.cubicTo(59, 26, 63, 34, 63.5, 43)
    p.cubicTo(64, 51, 69, 57, 75, 64)
    p.cubicTo(84, 75, 85, 95, 74, 105)
    p.cubicTo(66, 112, 57, 114, 50, 114)
    p.cubicTo(43, 114, 34, 112, 26, 105)
    p.cubicTo(15, 95, 16, 75, 25, 64)
    p.cubicTo(31, 57, 36, 51, 36.5, 43)
    p.cubicTo(37, 34, 41, 26, 50, 26)
    return p

def cabo():
    p = QPainterPath(QPointF(48.6, 27))
    p.cubicTo(48.6, 22, 49.5, 17, 52.5, 12.5)
    p.lineTo(55, 14)
    p.cubicTo(52.5, 18, 51.6, 22, 51.6, 27)
    p.closeSubpath()
    return p

def folha_pontuda():          # folha em ângulo, à direita do cabo
    p = QPainterPath(QPointF(54, 20))
    p.cubicTo(56, 10, 64, 5, 74, 5)
    p.cubicTo(73, 15, 65, 21, 54, 20)
    return p

def folha_redonda():          # meio círculo, como a Prepear depois do acordo
    p = QPainterPath(QPointF(54, 21))
    p.cubicTo(54, 12, 60, 7, 69, 7)
    p.cubicTo(69, 16, 63, 21, 54, 21)
    return p

def circulo(x, y, r):
    p = QPainterPath(); p.addEllipse(QPointF(x, y), r, r); return p

def opcao1():                 # pera mordida
    c = corpo().subtracted(circulo(83, 62, 13.5))
    return c.united(cabo()).united(folha_pontuda())

def opcao2():                 # sem mordida, folha redonda
    return corpo().united(cabo()).united(folha_redonda())

def opcao3():                 # brilho em forma de folha vazado no corpo + broto de duas folhinhas
    brilho = QPainterPath(QPointF(62, 74))
    brilho.cubicTo(70, 79, 72, 90, 66, 99)
    brilho.cubicTo(60, 92, 58, 81, 62, 74)
    c = corpo().subtracted(brilho)
    f1 = QPainterPath(QPointF(51, 18)); f1.cubicTo(55, 10, 62, 8, 67, 10); f1.cubicTo(63, 17, 57, 20, 51, 18)
    f2 = QPainterPath(QPointF(50, 20)); f2.cubicTo(46, 14, 40, 13, 35, 15); f2.cubicTo(39, 21, 45, 22, 50, 20)
    return c.united(cabo()).united(f1).united(f2)

