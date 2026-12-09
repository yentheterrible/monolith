import concurrent.futures
import json
import os
from pathlib import Path
import subprocess
import tarfile
import tempfile

from paths import infra as root, scripts
references = json.loads((scripts / 'references.json').read_text())

def restore(ref):
    destination = root / ref['source_path']
    marker = destination / '.monolith-reference-commit'
    if marker.is_file() and marker.read_text().strip() == ref['commit']:
        return f"Verified {ref['name']} {ref['commit']}"
    if destination.exists():
        raise FileExistsError(f"Preserving existing {destination}")
    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=destination.parent) as staging:
        staging = Path(staging)
        archive = staging / 'repository.tar.gz'
        subprocess.run(['curl','-fsSL','--retry','2','--max-time','120',ref['install'],'-o',str(archive)],check=True)
        with tarfile.open(archive) as tar:
            tar.extractall(staging, filter='data')
        checkout, = (p for p in staging.iterdir() if p.is_dir())
        (checkout / marker.name).write_text(ref['commit']+'\n')
        os.rename(checkout,destination)
    return f"Restored {ref['name']} {ref['commit']}"

with concurrent.futures.ThreadPoolExecutor(5) as pool:
    for result in pool.map(restore,references):
        print(result,flush=True)
