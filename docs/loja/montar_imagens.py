"""Monta as imagens da vitrine da Play (1080x1920) a partir das fotos das telas.

Uso: python docs/loja/montar_imagens.py PASTA_DAS_FOTOS
As fotos vêm do workflow "Telas da loja" (artefato telas-loja: 01-hoje.png...).
Estilo: fundo em degradê quente com colinas suaves, título grande em duas
linhas com a palavra-chave em cor de chama, subtítulo, etiquetas e o celular
com a tela real.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

RAIZ = Path(__file__).resolve().parents[2]
FONTES = RAIZ / "app/assets/fonts"
BRAND = RAIZ / "app/assets/brand"
SAIDA = RAIZ / "docs/loja/saida"

W, H = 1080, 1920
CREME = (251, 238, 227)
CHAMA = (255, 210, 122)

# (foto, linha 1, linha 2 em destaque, subtítulo, etiquetas, céu de cima, céu de baixo)
IMAGENS = [
    ("01-hoje", "Leia a Bíblia", "em paz", "Sem nenhuma propaganda, nunca.",
     ["Sem anúncios", "Sem rastreadores"], (42, 13, 18), (122, 38, 24)),
    ("03-culto", "Letra grande", "de verdade", "Modo culto: tela acesa, sem distrações.",
     ["Letra ajustável", "Modo culto"], (52, 16, 22), (150, 52, 22)),
    ("04-biblia", "Funciona", "sem internet", "A Bíblia inteira dentro do celular.",
     ["Bíblia Livre", "Nova Bíblia Viva"], (36, 14, 24), (110, 40, 40)),
    ("05-devocional", "Um devocional", "para cada dia", "366 textos curtos e fiéis à Palavra.",
     ["Ouça em voz alta", "Datas especiais"], (58, 20, 18), (170, 70, 24)),
    ("06-planos", "Planos que te levam", "até o fim", "Bíblia em 1 ano, Novo Testamento em 90 dias e mais.",
     ["Sequência de dias", "Conquistas"], (40, 12, 20), (128, 44, 30)),
    ("07-conta", "Trocou de celular?", "Está tudo lá", "Seu progresso guardado na nuvem.",
     ["Entre com Google", "Ou com e-mail"], (46, 15, 22), (140, 50, 28)),
    ("08-imagem", "Mande um versículo", "no WhatsApp", "Imagens bonitas em um toque.",
     ["Vários modelos", "Pronto para enviar"], (50, 14, 20), (160, 60, 26)),
]


def fonte(nome, tam, peso=None):
    f = ImageFont.truetype(str(FONTES / nome), tam)
    if peso is not None:
        try:
            f.set_variation_by_axes([peso])
        except Exception:
            pass
    return f


def degrade(c1, c2):
    img = Image.new("RGB", (W, H), c1)
    d = ImageDraw.Draw(img)
    for y in range(H):
        t = y / (H - 1)
        d.line([(0, y), (W, y)], fill=tuple(int(a + (b - a) * t) for a, b in zip(c1, c2)))
    return img


def cenario(img, c1, c2):
    # brilho de "amanhecer" atrás do celular
    brilho = Image.new("L", (W, H), 0)
    ImageDraw.Draw(brilho).ellipse((90, 700, 990, 1600), fill=150)
    brilho = brilho.filter(ImageFilter.GaussianBlur(140))
    img.paste(Image.new("RGB", (W, H), (255, 140, 60)), (0, 0), brilho)
    # colinas em duas camadas
    d = ImageDraw.Draw(img, "RGBA")
    escuro = tuple(int(v * 0.55) for v in c1)
    d.ellipse((-500, 1500, 900, 2500), fill=escuro + (210,))
    d.ellipse((300, 1560, 1700, 2600), fill=escuro + (235,))
    return img


def celular(tela, largura=640):
    tela = tela.convert("RGB")
    alt = int(tela.height * largura / tela.width)
    tela = tela.resize((largura, alt), Image.LANCZOS)
    borda, raio = 18, 64
    cw, ch = largura + 2 * borda, alt + 2 * borda
    corpo = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    ImageDraw.Draw(corpo).rounded_rectangle((0, 0, cw - 1, ch - 1), raio, fill=(16, 10, 12, 255))
    mascara = Image.new("L", tela.size, 0)
    ImageDraw.Draw(mascara).rounded_rectangle((0, 0, largura - 1, alt - 1), raio - borda, fill=255)
    corpo.paste(tela, (borda, borda), mascara)
    # sombra
    sombra = Image.new("RGBA", (cw + 120, ch + 120), (0, 0, 0, 0))
    ImageDraw.Draw(sombra).rounded_rectangle((60, 80, cw + 60, ch + 80), raio, fill=(0, 0, 0, 150))
    sombra = sombra.filter(ImageFilter.GaussianBlur(30))
    sombra.alpha_composite(corpo, (60, 60))
    return sombra


def centro(d, y, texto, f, cor):
    w = d.textlength(texto, font=f)
    d.text(((W - w) / 2, y), texto, font=f, fill=cor)


def etiquetas(img, y, itens, f):
    camada = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(camada)
    pad, gap = 30, 24
    larg = [d.textlength(t, font=f) + 2 * pad for t in itens]
    x = (W - sum(larg) - gap * (len(itens) - 1)) / 2
    for t, lw in zip(itens, larg):
        d.rounded_rectangle((x, y, x + lw, y + 64), 32, fill=(255, 255, 255, 38), outline=(255, 210, 122, 140), width=2)
        d.text((x + pad, y + 14), t, font=f, fill=CREME)
        x += lw + gap
    img.alpha_composite(camada)


def montar(pasta_fotos: Path):
    SAIDA.mkdir(parents=True, exist_ok=True)
    titulo = fonte("BricolageGrotesque.ttf", 92, 800)
    sub = fonte("AtkinsonHyperlegible-Regular.ttf", 40)
    chip = fonte("AtkinsonHyperlegible-Bold.ttf", 30)
    chama = Image.open(BRAND / "icon_foreground.png").convert("RGBA").resize((150, 150), Image.LANCZOS)
    for n, (foto, l1, l2, subt, chips, c1, c2) in enumerate(IMAGENS, start=1):
        arq = pasta_fotos / f"{foto}.png"
        if not arq.exists():
            print("falta", arq.name)
            continue
        img = cenario(degrade(c1, c2), c1, c2).convert("RGBA")
        img.alpha_composite(chama, ((W - 150) // 2, 40))
        d = ImageDraw.Draw(img, "RGBA")
        centro(d, 190, l1, titulo, CREME)
        centro(d, 295, l2, titulo, CHAMA)
        centro(d, 425, subt, sub, CREME)
        etiquetas(img, 500, chips, chip)
        tel = celular(Image.open(arq))
        img.alpha_composite(tel, ((W - tel.width) // 2, 560))
        img.convert("RGB").save(SAIDA / f"{n:02d}-{foto[3:]}.png")
        print("ok", n, foto)


if __name__ == "__main__":
    montar(Path(sys.argv[1]))
