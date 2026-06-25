import asyncio
import sys
from pathlib import Path


sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from app.services.judge0_service import run_c_code


async def main() -> None:
    result = await run_c_code(
        '#include <stdio.h>\nint main(){ printf("Hello World"); return 0; }'
    )
    print(result.model_dump_json(indent=2))


if __name__ == "__main__":
    asyncio.run(main())
