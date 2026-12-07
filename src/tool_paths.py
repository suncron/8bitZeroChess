"""Explicit external build tools; no ROM or personal-path fallback."""
from pathlib import Path
import os
TEST_TOOLS=Path(os.environ["ZX81_TEST_TOOLS"]).resolve()
