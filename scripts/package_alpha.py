"""Build source distributions; requires only Python 3 standard library."""
from pathlib import Path
from hashlib import sha256
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parent.parent
VERSION = "0.33"
NAME = f"Lua-Flash-Studio-Alpha-{VERSION}"
DIST = ROOT / "dist"
RUNTIME = ("engine", "editor", "examples", "assets")
REQUIRED = {
    "main.lua", "conf.lua", "assets/alpha_signal.png",
    "examples/alpha_manifest.lua", "examples/alpha_sample.lua", "examples/alpha_check.lua",
    "editor/launcher.lua", "engine/project_player.lua",
}

def collect():
    files = [ROOT / "main.lua", ROOT / "conf.lua"]
    for folder in RUNTIME:
        files.extend(p for p in (ROOT / folder).rglob("*") if p.is_file()
                     and not p.is_symlink() and not any(
                         part.startswith(".") for part in p.relative_to(ROOT).parts
                     ))
    return {p.relative_to(ROOT).as_posix(): p for p in files}

def archive(path, files):
    names = set(files)
    assert REQUIRED <= names, f"Missing runtime files: {REQUIRED - names}"
    temp = path.with_suffix(path.suffix + ".tmp")
    try:
        with ZipFile(temp, "w") as z:
            for name, source in sorted(files.items()):
                info = ZipInfo(name, (2020, 1, 1, 0, 0, 0))
                info.compress_type = ZIP_DEFLATED
                info.external_attr = 0o100644 << 16
                z.writestr(info, source.read_bytes())
        with ZipFile(temp) as z:
            assert set(z.namelist()) == names and z.testzip() is None
        temp.replace(path)
    finally:
        if temp.exists():
            temp.unlink()

def main():
    DIST.mkdir(exist_ok=True)
    runtime = collect()
    archive(DIST / (NAME + ".love"), runtime)
    windows = dict(runtime)
    for name in ("Editor.bat", "Demo.bat", "Sample.bat", "README.md"):
        windows[name] = ROOT / name
    for p in sorted((ROOT / "docs").glob("*.md")):
        windows[p.relative_to(ROOT).as_posix()] = p
    archive(DIST / (NAME + "-Windows.zip"), windows)
    packages = (DIST / (NAME + ".love"), DIST / (NAME + "-Windows.zip"))
    checksum = "".join(f"{sha256(p.read_bytes()).hexdigest()}  {p.name}\n" for p in packages)
    (DIST / "SHA256SUMS.txt").write_text(checksum, encoding="ascii", newline="\n")
    print("Alpha source packages built and ZIP integrity verified")

if __name__ == "__main__":
    main()
