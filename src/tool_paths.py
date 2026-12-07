"""External test/build dependencies; no third-party ROM or opponent is shipped."""
from pathlib import Path
import os
HERE=Path(__file__).resolve().parent
TEST_TOOLS=Path(os.environ.get('ZX81_TEST_TOOLS', str(HERE/'tools'))).resolve()

