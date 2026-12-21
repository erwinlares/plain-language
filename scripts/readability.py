#!/usr/bin/env python3
"""Approximate English readability diagnostics for Markdown; not comprehension measures."""
import argparse
import json
import re
from pathlib import Path


def prose(text):
    # Conservative heuristic, not a complete Markdown parser.
    text = re.sub(r'\A---\s*\n.*?\n---\s*\n', '', text, flags=re.S)
    text = re.sub(r'^\s*(```|~~~).*?\n.*?^\s*\1[^\n]*', '', text, flags=re.M | re.S)
    text = re.sub(r'`[^`\n]+`', ' ', text)
    text = re.sub(r'!?\[([^\]]*)\]\([^\n)]*\)', r'\1', text)
    text = re.sub(r'https?://\S+', ' ', text)
    text = re.sub(r'^\s*(?:#{1,6}\s+|[-*+]\s+|\d+[.)]\s+|>\s*)', '', text, flags=re.M)
    return text.strip()


def syllables(word):
    w = word.lower().strip("'’")
    n = len(re.findall(r'[aeiouy]+', w))
    if w.endswith('e') and not w.endswith(('le', 'ye')) and n > 1:
        n -= 1
    return max(1, n)


def metrics(text, language):
    clean = prose(text)
    words = re.findall(r"[^\W\d_]+(?:['’][^\W\d_]+)*", clean, re.UNICODE)
    # Common abbreviation/decimal guard, still heuristic.
    normalized = re.sub(r'\b(?:Mr|Mrs|Ms|Dr|Prof|vs|etc|Fig)\.', lambda m: m.group()[:-1], clean, flags=re.I)
    normalized = re.sub(r'(?<=\d)\.(?=\d)', '', normalized)
    sentences = [s for s in re.split(r'[.!?]+(?:[\"”’\')\]]*)\s*', normalized) if re.search(r'[^\W\d_]', s)]
    paragraphs = [p for p in re.split(r'\n\s*\n', clean) if re.search(r'[^\W\d_]', p)]
    english = language.lower().split('-')[0] == 'en'
    w, s, p = len(words), len(sentences), len(paragraphs)
    out = {'language': language, 'method': 'heuristic Markdown stripping and tokenization; English syllable approximation',
           'words_approx': w, 'sentences_approx': s, 'paragraphs_approx': p,
           'mean_words_per_sentence': round(w/s, 2) if s else None,
           'mean_words_per_paragraph': round(w/p, 2) if p else None,
           'flesch_reading_ease_approx': None, 'flesch_kincaid_grade_approx': None,
           'warnings': ['Not a validated Markdown parser or measure of actual comprehension. Code, abbreviations, headings, lists, and technical terms may distort counts.']}
    if not english:
        out['warnings'].append('English formulas disabled for this language. Token counts may also be unsuitable for its writing system.')
    elif w and s:
        y = sum(syllables(word) for word in words)
        out['flesch_reading_ease_approx'] = round(206.835 - 1.015*w/s - 84.6*y/w, 2)
        out['flesch_kincaid_grade_approx'] = round(0.39*w/s + 11.8*y/w - 15.59, 2)
        if w < 100:
            out['warnings'].append('Short sample: formula estimates are particularly unstable.')
    return out


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('original'); parser.add_argument('suggested', nargs='?'); parser.add_argument('--language', required=True)
    args = parser.parse_args()
    result = {'original': metrics(Path(args.original).read_text(encoding='utf-8'), args.language)}
    if args.suggested:
        result['suggested'] = metrics(Path(args.suggested).read_text(encoding='utf-8'), args.language)
    print(json.dumps(result, ensure_ascii=False, indent=2))
