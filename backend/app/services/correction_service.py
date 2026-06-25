import re


COMMON_OCR_REPLACEMENTS = {
    "“": '"',
    "”": '"',
    "‘": "'",
    "’": "'",
    "；": ";",
    "（": "(",
    "）": ")",
    "｛": "{",
    "｝": "}",
    "＃": "#",
    "〈": "<",
    "〉": ">",
    "stdio h": "stdio.h",
    "studio.h": "stdio.h",
    "# include": "#include",
    "Printf": "printf",
    "Scanf": "scanf",
}


def _strip_markdown_fences(text: str) -> str:
    stripped = text.strip()
    if stripped.startswith("```"):
        stripped = re.sub(r"^```[a-zA-Z0-9_+-]*\s*", "", stripped)
        stripped = re.sub(r"\s*```$", "", stripped)
    return stripped.strip()


async def check_and_correct_ocr_text(raw_ocr_text: str) -> tuple[str, str]:
    """POC LLM-checker seam.

    This function represents the LLM transcriber/checker layer in the
    conceptual pipeline. For local testing it applies conservative deterministic
    cleanup only. Replace this internals later with a real LLM call while
    preserving the same interface.
    """
    corrected = _strip_markdown_fences(raw_ocr_text)

    for old, new in COMMON_OCR_REPLACEMENTS.items():
        corrected = corrected.replace(old, new)

    corrected = re.sub(r"^\s*#\s*include", "#include", corrected, flags=re.MULTILINE)
    corrected = re.sub(r"#include\s*<\s*stdio\.h\s*>", "#include <stdio.h>", corrected)

    # Keep spacing readable without changing student logic.
    corrected = "\n".join(line.rstrip() for line in corrected.splitlines()).strip()
    return corrected, "llm_checker_stub"
