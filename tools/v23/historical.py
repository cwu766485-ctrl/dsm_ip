"""Extract minimal historical D0/D1/D4 evidence from the V2.0 archive."""
import argparse
import re
import subprocess
import tarfile
from pathlib import Path

GAINS = {(20,4500):(5120,16348), (20,6500):(5120,16096),
         (100,4500):(6144,16333), (100,6500):(5120,16083)}
CASE = re.compile(r'b(20|100)_r(4500|6500)_s(20[0-2][0-9]|203[01])_g([0-9]+)')
FILES = {'d0.mem', 'reference.npz', 'd1_packed.csv', 'd4_packed.csv'}


def extract(archive, out):
    with subprocess.Popen(['zstd','-qdc',str(archive)], stdout=subprocess.PIPE) as stream:
        found = set()
        with tarfile.open(fileobj=stream.stdout, mode='r|') as tar:
            for member in tar:
                parts = Path(member.name).parts
                if not member.isfile() or len(parts) < 4 or parts[-3] != 'comm' or parts[-1] not in FILES:
                    continue
                name, filename = parts[-2:]
                match = CASE.fullmatch(name)
                if match is None:
                    continue
                bw, rms, _, gain = map(int, match.groups())
                if gain not in (16384,GAINS[bw,rms][1]):
                    continue
                case = out/name
                case.mkdir(parents=True, exist_ok=True)
                (case/filename).write_bytes(tar.extractfile(member).read())
                found.add((name,filename))
        if stream.wait():
            raise RuntimeError('zstd did not finish')
    if len(found) != 256*len(FILES):
        raise ValueError((len(found),256*len(FILES)))
    print('Extracted', len(found), 'historical archive members')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('archive', type=Path)
    parser.add_argument('out', type=Path)
    args = parser.parse_args()
    extract(args.archive, args.out)
