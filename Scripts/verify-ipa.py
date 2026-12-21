import plistlib, sys, zipfile
from pathlib import PurePosixPath
with zipfile.ZipFile(sys.argv[1]) as z:
    assert z.testzip() is None, "corrupt ZIP"
    names = set(z.namelist())
    root = "Payload/WatchArcadeUltra.app/"
    watch = root + "Watch/ArcadeWatch.app/"
    host = plistlib.loads(z.read(root+"Info.plist"))
    w = plistlib.loads(z.read(watch+"Info.plist"))
    assert host["CFBundleIdentifier"] == w["WKCompanionAppBundleIdentifier"]
    assert w["CFBundleIdentifier"].startswith(host["CFBundleIdentifier"]+".")
    assert w.get("WKApplication") or w.get("WKWatchKitApp")
    assert "iPhoneOS" in host["CFBundleSupportedPlatforms"]
    assert "WatchOS" in w["CFBundleSupportedPlatforms"]
    for prefix, info in [(root,host),(watch,w)]:
        executable = prefix + info["CFBundleExecutable"]
        assert executable in names, executable
        assert z.read(executable)[:4] in (b"\xcf\xfa\xed\xfe", b"\xce\xfa\xed\xfe", b"\xca\xfe\xba\xbe", b"\xca\xfe\xba\xbf"), "not Mach-O"
    assert not any(PurePosixPath(n).is_absolute() or ".." in PurePosixPath(n).parts for n in names)
    print("IPA layout OK: iOS host + watchOS app + matched bundle identifiers")
