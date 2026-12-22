"""Give an already built IPA the fork's release version, without a Mac.

Does what prepare_dependencies.sh does with FORK_RELEASE=true, for fork-release.yml's build_run input.

Usage: python stamp_release.py <ipa>...
Env: GITHUB_RUN_NUMBER
"""
import os
import plistlib
import sys
import zipfile

INFO = "Payload/LiveContainer.app/Info.plist"


def stamp(path):
    with zipfile.ZipFile(path) as src, zipfile.ZipFile(path + ".tmp", "w", zipfile.ZIP_DEFLATED) as dst:
        for item in src.infolist():
            data = src.read(item)
            if item.filename == INFO:
                info = plistlib.loads(data)
                if info.get("LCForkNightly"):
                    sys.exit(f"{path} already has a release version")
                base = info["CFBundleShortVersionString"]
                major_minor, patch = base.rsplit(".", 1)
                version = f"{major_minor}.{int(patch) * 1000 + int(os.environ['GITHUB_RUN_NUMBER'])}"
                info.update(CFBundleShortVersionString=version, CFBundleVersion=version, LCForkNightly=True)
                data = plistlib.dumps(info, fmt=plistlib.FMT_BINARY)
                print(f"{path}: version {base} -> {version}")
            dst.writestr(item, data)
    os.replace(path + ".tmp", path)


for ipa in sys.argv[1:]:
    stamp(ipa)
