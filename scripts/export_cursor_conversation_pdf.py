#!/usr/bin/env python3
"""
Lit les transcripts Cursor (.jsonl) du dossier agent-transcripts du projet
et génère un PDF dans le dépôt (UTF-8, français).
"""
from __future__ import annotations

import html
import json
import os
import re
import sys
from pathlib import Path

# reportlab installé localement (voir README ou pip install -t tmp/pdfgen reportlab)
ROOT = Path(__file__).resolve().parents[1]
VENDOR = ROOT / "tmp" / "pdfgen"
if VENDOR.is_dir():
    sys.path.insert(0, str(VENDOR))

from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.lib.units import cm
from reportlab.platypus import Paragraph, SimpleDocTemplate, Spacer, PageBreak

TRANSCRIPTS_DIR = Path.home() / ".cursor" / "projects" / "Users-jeannesauron-code-jsauron-web-project-ai-portfolio" / "agent-transcripts"
OUT_PDF = ROOT / "docs" / "conversation_cursor_export.pdf"


def strip_user_query(s: str) -> str:
    s = re.sub(r"^<user_query>\s*", "", s, flags=re.MULTILINE)
    s = re.sub(r"\s*</user_query>\s*$", "", s, flags=re.MULTILINE)
    return s.strip()


def extract_text(message: dict) -> str:
    if not message:
        return ""
    content = message.get("content")
    if isinstance(content, str):
        return content
    if not isinstance(content, list):
        return ""
    parts: list[str] = []
    for item in content:
        if not isinstance(item, dict):
            continue
        if item.get("type") == "text":
            parts.append(item.get("text", ""))
        elif "text" in item:
            parts.append(str(item["text"]))
    return "\n".join(parts)


def collect_messages() -> list[tuple[str, str]]:
    """Fichiers .jsonl triés par date de modification (plus ancien d’abord), puis lignes dans l’ordre du fichier."""
    messages: list[tuple[str, str]] = []
    if not TRANSCRIPTS_DIR.is_dir():
        print(f"Transcripts introuvables: {TRANSCRIPTS_DIR}", file=sys.stderr)
        return []

    jsonl_files = sorted(
        TRANSCRIPTS_DIR.rglob("*.jsonl"),
        key=lambda p: p.stat().st_mtime if p.exists() else 0,
    )

    for jsonl in jsonl_files:
        try:
            with open(jsonl, encoding="utf-8") as f:
                for line in f:
                    line = line.strip()
                    if not line:
                        continue
                    try:
                        obj = json.loads(line)
                    except json.JSONDecodeError:
                        continue
                    role = (obj.get("role") or "?").strip()
                    msg = obj.get("message") or {}
                    text = extract_text(msg)
                    if not text:
                        continue
                    if role == "user":
                        text = strip_user_query(text)
                    messages.append((role, text))
        except OSError as e:
            print(f"Lecture ignorée {jsonl}: {e}", file=sys.stderr)

    return messages


def build_pdf(path: Path, messages: list[tuple[str, str]]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    styles = getSampleStyleSheet()
    title_style = ParagraphStyle(
        "Title",
        parent=styles["Heading1"],
        fontSize=16,
        spaceAfter=12,
        textColor=colors.HexColor("#2a2040"),
    )
    user_style = ParagraphStyle(
        "User",
        parent=styles["Normal"],
        fontSize=9,
        leading=12,
        leftIndent=0,
        spaceAfter=8,
        textColor=colors.HexColor("#0b1d3a"),
        backColor=colors.HexColor("#eef1f6"),
        borderPadding=8,
    )
    assistant_style = ParagraphStyle(
        "Assistant",
        parent=styles["Normal"],
        fontSize=9,
        leading=12,
        leftIndent=0,
        spaceAfter=8,
        textColor=colors.HexColor("#2a2040"),
    )
    meta_style = ParagraphStyle(
        "Meta",
        parent=styles["Normal"],
        fontSize=8,
        textColor=colors.grey,
    )

    story: list = []
    story.append(Paragraph("Export Cursor — conversations (agent-transcripts)", title_style))
    story.append(
        Paragraph(
            f"Source : dossier local Cursor (JSONL). Fichiers générés automatiquement, "
            f"<b>{len(messages)}</b> messages.",
            meta_style,
        )
    )
    story.append(Spacer(1, 0.5 * cm))

    for i, (role, text) in enumerate(messages, 1):
        label = "Vous" if role == "user" else ("Assistant" if role == "assistant" else role)
        safe = html.escape(text).replace("\n", "<br/>")
        if role == "user":
            story.append(Paragraph(f"<b>{i}. {label}</b><br/>{safe}", user_style))
        else:
            story.append(Paragraph(f"<b>{i}. {label}</b><br/>{safe}", assistant_style))
        if i % 40 == 0:
            story.append(PageBreak())

    doc = SimpleDocTemplate(
        str(path),
        pagesize=A4,
        rightMargin=2 * cm,
        leftMargin=2 * cm,
        topMargin=2 * cm,
        bottomMargin=2 * cm,
    )
    doc.build(story)


def main() -> None:
    print(f"Transcripts : {TRANSCRIPTS_DIR}")
    msgs = collect_messages()
    if not msgs:
        print("Aucun message à exporter.", file=sys.stderr)
        sys.exit(1)
    build_pdf(OUT_PDF, msgs)
    print(f"PDF créé : {OUT_PDF}")


if __name__ == "__main__":
    main()
