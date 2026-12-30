"""Checks docs/promises.md against the code, and the promises that can be proven by reading the code. Runs anywhere."""
import glob, plistlib, re, sys

def read(*patterns): return {p: open(p, encoding="utf-8").read() for g in patterns for p in sorted(glob.glob(g, recursive=True))}

problems = []
app, widgets, shared = read("App/**/*.swift"), read("Widgets/*.swift"), read("Shared/*.swift")
shipped = {**app, **widgets, **shared}
code = re.sub(r"\\\((?:Setup\.max(?:Photos|Dates))\)", "20", "\n".join(shipped.values()))
tests = {f"{name}.{test}" for text in read("Tests/*.swift", "UITests/*.swift").values()
         for name, body in re.findall(r"final class (\w+): XCTestCase \{(.*?)\n\}", text, re.S)
         for test in re.findall(r"func (test\w+)", body)}

named, proven = set(), False
for number, line in enumerate(open("docs/promises.md", encoding="utf-8"), 1):
    proven = line.startswith("|") and (proven or "| Proof |" in line)
    named |= set(re.findall(r"`(\w+\.test\w+)`", line))
    if proven and "Proof" not in line and "---" not in line:
        proof = line.split("|")[2]
        if not re.search(r"\w+\.test\w+|check_\w+", proof): problems.append(f"line {number}: no test for this promise")
    problems += [f"line {number}: the app no longer says “{words}”" for words in re.findall(r"“([^”]+)”", line) if words not in code]
problems += [f"{test} is named but does not exist" for test in sorted(named - tests)]
problems += [f"{test} exists but proves no promise" for test in sorted(tests - named)]

# The place is used only here, and only for the weather.
PLACE = {"Shared/Weather.swift": {"CoreLocation", "WeatherKit"}, "App/Locator.swift": {"CoreLocation"}, "App/AppModel.swift": {"CoreLocation"}}
for path, text in shipped.items():
    for word in re.findall(r"URLSession|NWConnection|WKWebView|CFNetwork|ATTrackingManager|ASIdentifierManager|CLLocationManager", text):
        if not (word == "CLLocationManager" and path in PLACE): problems.append(f"{path}: {word} breaks the privacy promise")
    for framework in set(re.findall(r"^import ([\w.]+)", text, re.M)) - {"Foundation", "AppIntents", "SwiftUI", "UIKit", "BackgroundTasks", "WidgetKit", "StoreKit", "PhotosUI", "Vision", "ImageIO", "Observation", "CoreImage.CIFilterBuiltins"} - (PLACE.get(path) or set()):
        problems.append(f"{path}: {framework} is not on the list")
if "XCRemoteSwiftPackageReference" in open("Carglance.xcodeproj/project.pbxproj").read(): problems.append("an outside package was added")

# The kinds of code Apple wants explained in the privacy file.
kinds = {"UserDefaults": r"UserDefaults", "FileTimestamp": r"[mM]odificationDate|creationDate|\bstat\(", "DiskSpace": r"volumeAvailable|systemFreeSize",
         "SystemBootTime": r"systemUptime|mach_absolute_time", "ActiveKeyboards": r"activeInputModes"}
privacy = plistlib.load(open("App/PrivacyInfo.xcprivacy", "rb"))
declared = {item["NSPrivacyAccessedAPIType"].removeprefix("NSPrivacyAccessedAPICategory") for item in privacy["NSPrivacyAccessedAPITypes"]}
used = {kind for kind, pattern in kinds.items() if re.search(pattern, code)}
if declared != used: problems.append(f"privacy file says {declared}, code uses {used}")
if privacy["NSPrivacyTracking"] or privacy["NSPrivacyCollectedDataTypes"]: problems.append("privacy file says something is collected")

for path, text in {**widgets, **{path: shared[path] for path in ("Shared/WidgetFaces.swift", "Shared/RoadFaces.swift", "Shared/WidgetFace.swift")}}.items():
    for words in re.findall(r'"([^"\n]*)"', text):
        if re.search(r"\bPlus\b|[Uu]pgrade|[Uu]nlock|\$(?!0[.,] ?\.?[a-z])\d|\b[Bb]uy\b", words): problems.append(f"{path}: a widget may not say “{words}”")
for path, text in shipped.items():
    if path != "App/Demo.swift" and re.search(r"\$\d+\.\d\d", text): problems.append(f"{path}: a price is typed in. It has to come from Apple")

for path, text in app.items():
    if "soraFixed" in text or "fixedSize:" in text: problems.append(f"{path}: these words do not grow with the text size")

left = len(glob.glob("Later/[0-9]*.swift"))
if left < 2: print(f"::warning::Only {left} monthly updates are ready. Draw the next ones.")

print(*problems or [f"{len(tests)} tests, every promise has one."], sep="\n")
sys.exit(bool(problems))
