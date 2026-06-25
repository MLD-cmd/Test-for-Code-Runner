from fastapi import UploadFile

from app.services.correction_service import check_and_correct_ocr_text


async def transcribe_handwritten_c_code(
    image: UploadFile,
    ocr_text: str,
) -> tuple[str, str]:
    """POC OCR-output-to-corrected-code seam.

    The first physical-phone demo supplies `ocr_text` manually as the simulated
    output from the future custom OCR module. This preserves the intended
    architecture: our OCR module -> LLM checker/correction -> code runner.
    """
    corrected_code, correction_mode = await check_and_correct_ocr_text(ocr_text)
    return corrected_code, correction_mode
