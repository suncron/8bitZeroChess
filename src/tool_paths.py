"""Explicit external build-tool root."""
from pathlib import Path
import os
TEST_TOOLS=Path(os.environ["ZX81_TEST_TOOLS"]).resolve()
