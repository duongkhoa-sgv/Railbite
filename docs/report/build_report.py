"""Build Railbite-BaoCao.docx from railbite-report.html using python-docx (no Word/Java needed)."""
from __future__ import annotations

import pathlib
import re

from docx import Document
from docx.enum.section import WD_ORIENT
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor
from lxml import html as lhtml
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent
HTML_PATH = ROOT / "railbite-report.html"
DOCX_PATH = ROOT / "Railbite-BaoCao.docx"

CONTENT_WIDTH_CM = 16.0


def set_run_font(run, size: float | None = None, bold: bool = False,
                 italic: bool = False, mono: bool = False) -> None:
    name = "Consolas" if mono else "Times New Roman"
    run.font.name = name
    run._element.rPr.rFonts.set(qn("w:eastAsia"), name)
    if size is not None:
        run.font.size = Pt(size)
    run.bold = bold
    run.italic = italic


def add_inline(par, node, bold=False, italic=False, mono=False) -> None:
    def emit(text: str | None) -> None:
        if not text:
            return
        run = par.add_run(text)
        set_run_font(run, bold=bold, italic=italic, mono=mono, size=10 if mono else None)

    emit(node.text)
    for child in node:
        tag = child.tag.lower() if isinstance(child.tag, str) else ""
        add_inline(
            par,
            child,
            bold or tag in ("b", "strong"),
            italic or tag in ("i", "em"),
            mono or tag == "code",
        )
        emit(child.tail)


def shade(cell, fill: str) -> None:
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:val"), "clear")
    shd.set(qn("w:color"), "auto")
    shd.set(qn("w:fill"), fill)
    tc_pr.append(shd)


def add_field(par, instruction: str, placeholder: str = "") -> None:
    r1 = OxmlElement("w:r")
    begin = OxmlElement("w:fldChar")
    begin.set(qn("w:fldCharType"), "begin")
    r1.append(begin)
    r2 = OxmlElement("w:r")
    instr = OxmlElement("w:instrText")
    instr.set(qn("xml:space"), "preserve")
    instr.text = instruction
    r2.append(instr)
    r3 = OxmlElement("w:r")
    sep = OxmlElement("w:fldChar")
    sep.set(qn("w:fldCharType"), "separate")
    r3.append(sep)
    r4 = OxmlElement("w:r")
    text = OxmlElement("w:t")
    text.text = placeholder
    r4.append(text)
    r5 = OxmlElement("w:r")
    end = OxmlElement("w:fldChar")
    end.set(qn("w:fldCharType"), "end")
    r5.append(end)
    for el in (r1, r2, r3, r4, r5):
        par._p.append(el)


def setup_styles(doc: Document) -> None:
    normal = doc.styles["Normal"]
    normal.font.name = "Times New Roman"
    normal.element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
    normal.font.size = Pt(13)
    normal.paragraph_format.line_spacing = 1.5
    normal.paragraph_format.space_after = Pt(6)

    for name, size in (("Heading 1", 16), ("Heading 2", 14), ("Heading 3", 13)):
        style = doc.styles[name]
        style.font.name = "Times New Roman"
        style.element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
        style.font.size = Pt(size)
        style.font.bold = True
        style.font.color.rgb = RGBColor(0, 0, 0)


def setup_page(doc: Document) -> None:
    section = doc.sections[0]
    section.orientation = WD_ORIENT.PORTRAIT
    section.page_width = Cm(21)
    section.page_height = Cm(29.7)
    section.top_margin = Cm(2)
    section.bottom_margin = Cm(2)
    section.left_margin = Cm(3)
    section.right_margin = Cm(2)

    footer = section.footer.paragraphs[0]
    footer.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = footer.add_run("Trang ")
    set_run_font(run, size=10)
    add_field(footer, "PAGE", "1")


def image_width_cm(el) -> float:
    raw = el.get("width") or "600"
    try:
        px = float(re.sub(r"[^0-9.]", "", raw))
    except ValueError:
        px = 600.0
    width_cm = px * 2.54 / 96.0
    src = ROOT / (el.get("src") or "")
    if src.exists():
        img_w, img_h = Image.open(src).size
        height_cm = width_cm * img_h / img_w
        max_height = 21.5
        if height_cm > max_height:
            width_cm = width_cm * max_height / height_cm
    return min(width_cm, CONTENT_WIDTH_CM)


def add_table(doc: Document, table_el) -> None:
    rows = table_el.xpath("./tr")
    if not rows:
        return
    header_cells = rows[0].xpath("./th|./td")
    cols = len(header_cells)
    table = doc.add_table(rows=0, cols=cols)
    table.style = "Table Grid"
    table.alignment = WD_TABLE_ALIGNMENT.CENTER

    widths: list[float] = []
    for cell_el in header_cells:
        style = cell_el.get("style") or ""
        match = re.search(r"width:\s*([0-9.]+)%", style)
        widths.append(CONTENT_WIDTH_CM * (float(match.group(1)) / 100.0) if match else CONTENT_WIDTH_CM / cols)

    for row_index, row_el in enumerate(rows):
        row = table.add_row()
        cells = row_el.xpath("./th|./td")
        for col_index in range(cols):
            cell = row.cells[col_index]
            cell.width = Cm(widths[col_index] if widths else CONTENT_WIDTH_CM / cols)
            par = cell.paragraphs[0]
            par.paragraph_format.line_spacing = 1.15
            par.paragraph_format.space_after = Pt(0)
            if col_index < len(cells):
                cell_el = cells[col_index]
                add_inline(par, cell_el, bold=(cell_el.tag.lower() == "th"))
            for run in par.runs:
                run.font.size = Pt(11)
                run.font.name = "Times New Roman"
                run._element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
            if row_index == 0:
                shade(cell, "D9E2F3")
                for run in par.runs:
                    run.bold = True


def add_list(doc: Document, el, ordered: bool) -> None:
    style = "List Number" if ordered else "List Bullet"
    for li in el.xpath("./li"):
        par = doc.add_paragraph(style=style)
        par.paragraph_format.line_spacing = 1.3
        add_inline(par, li)
        for run in par.runs:
            run.font.name = "Times New Roman"
            run._element.rPr.rFonts.set(qn("w:eastAsia"), "Times New Roman")
            run.font.size = Pt(13)


def add_cover(doc: Document, div) -> None:
    for _ in range(6):
        doc.add_paragraph()
    for p_el in div.xpath("./p"):
        par = doc.add_paragraph()
        par.alignment = WD_ALIGN_PARAGRAPH.CENTER
        par.paragraph_format.line_spacing = 1.4
        is_title = "title" in (p_el.get("class") or "")
        has_bold = bool(p_el.xpath(".//b"))
        add_inline(par, p_el, bold=is_title or has_bold)
        for run in par.runs:
            set_run_font(run, size=20 if is_title else 14, bold=is_title or has_bold)
    doc.add_page_break()


def build() -> None:
    text = HTML_PATH.read_text(encoding="utf-8-sig")
    tree = lhtml.fromstring(text)
    body = tree.xpath("//body")[0]

    doc = Document()
    setup_page(doc)
    setup_styles(doc)

    settings = doc.settings.element
    update = OxmlElement("w:updateFields")
    update.set(qn("w:val"), "true")
    settings.append(update)

    first_h1 = True
    for el in body:
        if not isinstance(el.tag, str):
            continue
        tag = el.tag.lower()
        classes = el.get("class") or ""
        style_attr = el.get("style") or ""

        if tag == "div":
            if "cover" in classes:
                add_cover(doc, el)
            elif "page-break" in style_attr:
                doc.add_page_break()
            continue

        if tag == "h1":
            if first_h1:
                first_h1 = False
            else:
                doc.add_page_break()
            if el.text_content().strip().upper() == "MỤC LỤC":
                par = doc.add_paragraph()
                par.alignment = WD_ALIGN_PARAGRAPH.CENTER
                run = par.add_run("MỤC LỤC")
                set_run_font(run, size=16, bold=True)
                continue
            par = doc.add_paragraph(style="Heading 1")
            par.alignment = WD_ALIGN_PARAGRAPH.CENTER
            add_inline(par, el)
            for run in par.runs:
                set_run_font(run, size=16, bold=True)
        elif tag in ("h2", "h3"):
            level = 2 if tag == "h2" else 3
            par = doc.add_paragraph(style=f"Heading {level}")
            add_inline(par, el)
            for run in par.runs:
                set_run_font(run, size=14 if level == 2 else 13, bold=True)
        elif tag == "p":
            if (el.text or "").strip() == "[[TOC]]":
                toc_par = doc.add_paragraph()
                add_field(toc_par, r'TOC \o "1-3" \h \z \u',
                          "Nhấn chuột phải chọn Update Field để cập nhật mục lục")
                continue
            par = doc.add_paragraph()
            if "caption" in classes:
                par.alignment = WD_ALIGN_PARAGRAPH.CENTER
                add_inline(par, el)
                for run in par.runs:
                    set_run_font(run, size=11, italic=True)
            else:
                par.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
                add_inline(par, el)
        elif tag == "figure":
            img = el.xpath(".//img")
            if img:
                path = ROOT / (img[0].get("src") or "")
                if path.exists():
                    par = doc.add_paragraph()
                    par.alignment = WD_ALIGN_PARAGRAPH.CENTER
                    par.add_run().add_picture(str(path), width=Cm(image_width_cm(img[0])))
        elif tag == "table":
            add_table(doc, el)
        elif tag == "ul":
            add_list(doc, el, ordered=False)
        elif tag == "ol":
            add_list(doc, el, ordered=True)
        elif tag == "pre":
            par = doc.add_paragraph()
            par.paragraph_format.line_spacing = 1.0
            run = par.add_run(el.text_content())
            set_run_font(run, size=10, mono=True)

    doc.save(DOCX_PATH)
    print(f"SAVED={DOCX_PATH}")


if __name__ == "__main__":
    build()
