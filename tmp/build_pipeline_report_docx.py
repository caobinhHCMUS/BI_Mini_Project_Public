from __future__ import annotations

import re
from pathlib import Path

from docx import Document
from docx.enum.style import WD_STYLE_TYPE
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor


SOURCE = Path("BaoCao_Cac_Pipeline.md")
OUTPUT = Path("BaoCao_Cac_Pipeline.docx")
FONT_NAME = "Times New Roman"
BLACK = RGBColor(0, 0, 0)


def apply_font(run, size=13, bold=None):
    run.font.name = FONT_NAME
    run._element.rPr.rFonts.set(qn("w:ascii"), FONT_NAME)
    run._element.rPr.rFonts.set(qn("w:hAnsi"), FONT_NAME)
    run._element.rPr.rFonts.set(qn("w:eastAsia"), FONT_NAME)
    run.font.size = Pt(size)
    run.font.color.rgb = BLACK
    if bold is not None:
        run.bold = bold


def set_style(style, size, bold=False, space_before=0, space_after=6):
    style.font.name = FONT_NAME
    style._element.rPr.rFonts.set(qn("w:ascii"), FONT_NAME)
    style._element.rPr.rFonts.set(qn("w:hAnsi"), FONT_NAME)
    style._element.rPr.rFonts.set(qn("w:eastAsia"), FONT_NAME)
    style.font.size = Pt(size)
    style.font.bold = bold
    style.font.color.rgb = BLACK
    pf = style.paragraph_format
    pf.space_before = Pt(space_before)
    pf.space_after = Pt(space_after)
    pf.line_spacing = 1.15


def add_inline(paragraph, text):
    parts = re.split(r"(\*\*.*?\*\*|`.*?`)", text)
    for part in parts:
        if not part:
            continue
        if part.startswith("**") and part.endswith("**"):
            run = paragraph.add_run(part[2:-2])
            apply_font(run, bold=True)
        elif part.startswith("`") and part.endswith("`"):
            run = paragraph.add_run(part[1:-1])
            apply_font(run)
        else:
            run = paragraph.add_run(part)
            apply_font(run)


def add_body_paragraph(doc, text, style=None):
    paragraph = doc.add_paragraph(style=style)
    paragraph.paragraph_format.line_spacing = 1.15
    paragraph.paragraph_format.space_after = Pt(4)
    add_inline(paragraph, text)
    return paragraph


def main():
    doc = Document()
    section = doc.sections[0]
    section.top_margin = Cm(2.54)
    section.bottom_margin = Cm(2.54)
    section.left_margin = Cm(2.54)
    section.right_margin = Cm(2.54)

    normal = doc.styles["Normal"]
    set_style(normal, 13, bold=False, space_before=0, space_after=4)
    set_style(doc.styles["Title"], 14, bold=True, space_before=0, space_after=12)
    set_style(doc.styles["Heading 1"], 14, bold=True, space_before=12, space_after=6)
    set_style(doc.styles["Heading 2"], 14, bold=True, space_before=10, space_after=4)
    set_style(doc.styles["Heading 3"], 14, bold=True, space_before=8, space_after=3)
    set_style(doc.styles["List Bullet"], 13, bold=False, space_before=0, space_after=2)
    set_style(doc.styles["List Number"], 13, bold=False, space_before=4, space_after=2)

    for style_name in ("Title", "Heading 1", "Heading 2", "Heading 3"):
        doc.styles[style_name].paragraph_format.keep_with_next = True

    lines = SOURCE.read_text(encoding="utf-8").splitlines()
    in_code = False
    code_lines = []

    def flush_code():
        nonlocal code_lines
        if not code_lines:
            return
        p = doc.add_paragraph()
        p.paragraph_format.left_indent = Cm(0.5)
        p.paragraph_format.space_after = Pt(5)
        add_inline(p, " ".join(code_lines))
        code_lines = []

    for raw in lines:
        line = raw.rstrip()
        if line.startswith("```"):
            if in_code:
                flush_code()
            in_code = not in_code
            continue
        if in_code:
            code_lines.append(line)
            continue
        if not line:
            continue

        heading = re.match(r"^(#{1,3})\s+(.*)$", line)
        if heading:
            level = len(heading.group(1))
            text = heading.group(2).replace("`", "")
            style = "Title" if level == 1 else f"Heading {level - 1}"
            p = doc.add_paragraph(style=style)
            add_inline(p, text)
            continue

        if line.startswith("- "):
            p = add_body_paragraph(doc, line[2:], style="List Bullet")
            p.paragraph_format.left_indent = Cm(0.65)
            p.paragraph_format.first_line_indent = Cm(-0.35)
            continue

        if re.match(r"^\d+\.\s+", line):
            p = add_body_paragraph(doc, re.sub(r"^\d+\.\s+", "", line), style="List Number")
            p.paragraph_format.left_indent = Cm(0.7)
            p.paragraph_format.first_line_indent = Cm(-0.4)
            continue

        add_body_paragraph(doc, line)

    flush_code()
    doc.core_properties.title = "Báo cáo pipeline ETL và DDS"
    doc.core_properties.subject = "Mô tả các pipeline Mage và dbt"
    doc.save(OUTPUT)


if __name__ == "__main__":
    main()
