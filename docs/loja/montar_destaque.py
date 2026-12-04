"""Monta a imagem de destaque da Play (1024x500) e copia o ícone 512."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

RAIZ = Path(__file__).resolve().parents[2]
BRAND = RAIZ / "app/assets/brand"
FONTES = RAIZ / "app/assets/fonts"
SAIDA = RAIZ / "docs/loja/saida"

VINHO = (42, 13, 18)
CHAMA = (255, 210, 122)
CREME = (251, 238, 227)


def fonte(nome, tam, peso=None):
    f = ImageFont.truetype(str(FONTES / nome), tam)
    if peso is not None:
        try:
            f.set_variation_by_axes([peso])
        except Exception:
            pass
    return f


def destaque():
    w, h = 1024, 500
    img = Image.new("RGB", (w, h), VINHO)
    brilho = Image.new("L", (w, h), 0)
    ImageDraw.Draw(brilho).ellipse((60, 40, 480, 460), fill=120)
    brilho = brilho.filter(ImageFilter.GaussianBlur(90))
    img.paste(Image.new("RGB", (w, h), (120, 40, 20)), (0, 0), brilho)

    chama = Image.open(BRAND / "icon_foreground.png").convert("RGBA")
    chama = chama.resize((520, 520), Image.LANCZOS)
    img.paste(chama, (10, -10), chama)

    d = ImageDraw.Draw(img)
    titulo = fonte("BricolageGrotesque.ttf", 112, 800)
    sub = fonte("AtkinsonHyperlegible-Bold.ttf", 40)
    d.text((500, 120), "Sarça", font=titulo, fill=CREME)
    d.text((504, 262), "Bíblia e devocional", font=sub, fill=CREME)
    d.text((504, 318), "sem nenhuma propaganda", font=sub, fill=CHAMA)
    img.save(SAIDA / "destaque-1024x500.png")


def icone():
    Image.open(BRAND / "play_store_512.png").save(SAIDA / "icone-512.png")


if __name__ == "__main__":
    SAIDA.mkdir(parents=True, exist_ok=True)
    destaque()
    icone()
    print("ok")
