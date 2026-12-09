from os import environ
from pathlib import Path

scripts = Path(__file__).resolve().parent
repo = scripts.parents[1]
infra = Path(environ.get('MONOLITH_DEV_HOME') or repo / '.dev-tools/workspace').resolve()
