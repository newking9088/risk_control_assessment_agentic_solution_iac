"""Draw the SVG diagrams in docs/diagrams. No packages needed: python docs/scripts/draw_diagrams.py

Every diagram is 880 units wide, which is about the width of a page on GitHub, so text
shows at its real size. Each has its own light background, so it also reads in dark mode.
"""

from html import escape
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "diagrams"
WIDTH = 880
INK, SOFT, LINE = "#1f2328", "#59636e", "#6e7781"
# fill, border: the same meaning in every diagram
COLORS = {
    "code": ("#ddf4ff", "#0969da"),
    "model": ("#fbefff", "#8250df"),
    "person": ("#dafbe1", "#1a7f37"),
    "data": ("#fff8c5", "#9a6700"),
    "plain": ("#f6f8fa", "#818b98"),
}
FONT = "-apple-system, BlinkMacSystemFont, 'Segoe UI', 'Noto Sans', Helvetica, Arial, sans-serif"


class Drawing:
    def __init__(self, name, height, title, description):
        self.name, self.height = name, height
        self.parts = [
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {WIDTH} {height}" '
            f'width="{WIDTH}" height="{height}" role="img" aria-labelledby="t d" '
            f'font-family="{FONT}">',
            f'<title id="t">{escape(title)}</title><desc id="d">{escape(description)}</desc>',
            '<defs><marker id="arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" '
            f'markerHeight="8" orient="auto-start-reverse"><path d="M0 0L10 5L0 10z" fill="{LINE}"/>'
            "</marker></defs>",
            f'<rect x=".5" y=".5" width="{WIDTH - 1}" height="{height - 1}" rx="10" fill="#ffffff" '
            'stroke="#d1d9e0"/>',
        ]

    def text(self, x, y, words, size=14, color=INK, weight=400, anchor="start", room=None):
        """`room` is the space the words must fit in. Widths are estimates, on the wide side."""
        width = len(words) * size * (0.56 if weight > 400 else 0.52)
        if room and width > room:
            raise ValueError(f"{self.name}: {words!r} needs {width:.0f}, has {room:.0f}")
        self.parts.append(
            f'<text x="{x}" y="{y}" font-size="{size}" font-weight="{weight}" fill="{color}" '
            f'text-anchor="{anchor}">{escape(words)}</text>'
        )

    def rect(self, x, y, w, h, kind, dashed=False):
        fill, border = COLORS[kind]
        dash = ' stroke-dasharray="6 4"' if dashed else ""
        self.parts.append(
            f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="8" fill="{fill}" '
            f'stroke="{border}" stroke-width="1.5"{dash}/>'
        )

    def box(self, x, y, w, h, title, lines=(), kind="code", dashed=False):
        """A box with a bold title and smaller lines, centered as one block."""
        self.rect(x, y, w, h, kind, dashed)
        top = y + (h - 16 - 19 * len(lines)) / 2 + 13
        self.text(x + w / 2, top, title, 16, INK, 600, "middle", w - 12)
        for number, line in enumerate(lines, 1):
            self.text(x + w / 2, top + 20 * number, line, 14, SOFT, 400, "middle", w - 12)

    def arrow(self, *points, dashed=False):
        path = " ".join(f"{x},{y}" for x, y in points)
        dash = ' stroke-dasharray="6 4"' if dashed else ""
        self.parts.append(
            f'<polyline points="{path}" fill="none" stroke="{LINE}" stroke-width="1.5" '
            f'marker-end="url(#arrow)"{dash}/>'
        )

    def key(self, y, items):
        x = 40
        for kind, words in items:
            self.rect(x, y - 12, 16, 14, kind)
            self.text(x + 24, y, words, 13, SOFT)
            x += 46 + len(words) * 7

    def save(self):
        OUT.mkdir(exist_ok=True)
        text = "\n".join([*self.parts, "</svg>"]) + "\n"
        (OUT / f"{self.name}.svg").write_text(text, encoding="utf-8", newline="\n")


def architecture():
    d = Drawing(
        "architecture", 690,
        "What one environment holds",
        "The application reaches the Key Vault and the data services through private endpoints in a "
        "virtual network. PostgreSQL runs inside the network. Firewalls refuse everyone else.",
    )
    d.box(40, 40, 200, 110, "Application", ["runs in its own", "cluster, as one", "identity"], "person")
    d.rect(290, 24, 560, 430, "plain")
    d.text(310, 52, "Virtual network", 16, INK, 600)
    d.box(310, 74, 240, 86, "Private endpoints", ["one for each service", "that is turned on"])
    d.box(590, 74, 240, 86, "PostgreSQL 16", ["with pgvector, in a", "subnet of its own"], "data")
    d.arrow((240, 95), (308, 95))
    d.text(310, 200, "Reached only through the endpoints", 14, SOFT)
    for number, (name, line, kind) in enumerate([
        ("Key Vault", "always created", "data"),
        ("Storage", "uploaded documents", "data"),
        ("Managed Redis", "cache", "data"),
        ("Document Intelligence", "reads uploaded files", "model"),
        ("Service Bus", "a queue of jobs", "code"),
        ("AI Search", "search index", "code"),
    ]):
        d.box(310 + 280 * (number % 2), 216 + 76 * (number // 2), 240, 62, name, [line], kind)
    d.arrow((140, 150), (140, 216))
    d.box(40, 218, 200, 128, "What it may do", ["read secrets,", "use the data in", "each service,", "manage nothing"])
    d.text(40, 494, "Also optional", 16, INK, 600)
    for number, (name, lines) in enumerate([
        ("Own encryption key", ["a second vault, with", "a key that rotates"]),
        ("Logs", ["Log Analytics, fed by", "most services above"]),
        ("Analytics", ["Databricks, Data", "Factory, and Synapse"]),
    ]):
        d.box(40 + 275 * number, 510, 250, 86, name, lines, "plain", dashed=True)
    d.key(636, [("person", "application"), ("data", "stored data"), ("model", "AI service"), ("code", "other service or rule")])
    d.text(40, 668, "A new environment starts with the network and the Key Vault. Everything else is off.", 14, SOFT, room=800)
    d.save()


if __name__ == "__main__":
    architecture()
