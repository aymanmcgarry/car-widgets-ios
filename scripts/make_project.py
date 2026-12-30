"""Writes Carglance.xcodeproj. Folders are synchronized, so new Swift files need no change here."""
import os

ROOT = os.path.join(os.path.dirname(__file__), "..", "Carglance.xcodeproj")
def i(n): return f"DA5A{n:020X}"

BASE = {"SDKROOT": "iphoneos", "IPHONEOS_DEPLOYMENT_TARGET": "26.2", "SWIFT_VERSION": "5.0",
        "TARGETED_DEVICE_FAMILY": "1", "MARKETING_VERSION": "1.0", "CURRENT_PROJECT_VERSION": "1",
        "CODE_SIGN_STYLE": "Automatic", "GENERATE_INFOPLIST_FILE": "YES", "ENABLE_USER_SCRIPT_SANDBOXING": "YES",
        "CLANG_ENABLE_MODULES": "YES", "ALWAYS_SEARCH_USER_PATHS": "NO", "SWIFT_EMIT_LOC_STRINGS": "NO"}
DEBUG = {"SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG", "SWIFT_OPTIMIZATION_LEVEL": "-Onone",
         "ONLY_ACTIVE_ARCH": "YES", "ENABLE_TESTABILITY": "YES", "DEBUG_INFORMATION_FORMAT": "dwarf"}
RELEASE = {"SWIFT_COMPILATION_MODE": "wholemodule", "VALIDATE_PRODUCT": "YES"}
APP = {"INFOPLIST_FILE": "Config/App-Info.plist", "PRODUCT_BUNDLE_IDENTIFIER": "com.carglance.app", "PRODUCT_NAME": "Carglance",
       "CODE_SIGN_ENTITLEMENTS": "Config/Carglance.entitlements", "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
       "INFOPLIST_KEY_CFBundleDisplayName": "Carglance",
       "INFOPLIST_KEY_UILaunchScreen_Generation": "YES", "INFOPLIST_KEY_UIUserInterfaceStyle": "Dark",
       "INFOPLIST_KEY_UISupportedInterfaceOrientations": "UIInterfaceOrientationPortrait",
       "INFOPLIST_KEY_ITSAppUsesNonExemptEncryption": "NO",
       "LD_RUNPATH_SEARCH_PATHS": "$(inherited) @executable_path/Frameworks"}
WID = {"PRODUCT_BUNDLE_IDENTIFIER": "com.carglance.app.widgets", "PRODUCT_NAME": "CarglanceWidgets",
       "CODE_SIGN_ENTITLEMENTS": "Config/Carglance.entitlements", "INFOPLIST_FILE": "Config/Widgets-Info.plist",
       "INFOPLIST_KEY_CFBundleDisplayName": "Carglance", "SKIP_INSTALL": "YES", "APPLICATION_EXTENSION_API_ONLY": "YES",
       "LD_RUNPATH_SEARCH_PATHS": "$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks"}
UIT = {"PRODUCT_BUNDLE_IDENTIFIER": "com.carglance.app.uitests", "PRODUCT_NAME": "$(TARGET_NAME)",
       "TEST_TARGET_NAME": "Carglance"}
UNT = {"PRODUCT_BUNDLE_IDENTIFIER": "com.carglance.app.tests", "PRODUCT_NAME": "$(TARGET_NAME)",
       "TEST_HOST": "$(BUILT_PRODUCTS_DIR)/Carglance.app/Carglance", "BUNDLE_LOADER": "$(TEST_HOST)"}

out = []
def obj(n, isa, **kw):
    def v(x):
        if isinstance(x, list): return "(" + "".join(v(y) + ", " for y in x) + ")"
        if isinstance(x, dict): return "{" + "".join(f'"{k}" = {v(y)}; ' for k, y in x.items()) + "}"
        return '"' + str(x) + '"'
    out.append(f"\t\t{i(n)} = {{isa = {isa}; " + "".join(f"{k} = {v(x)}; " for k, x in kw.items()) + "};\n")

def configs(n, extra):
    for k, (name, more) in enumerate((("Debug", DEBUG), ("Release", RELEASE))):
        obj(n + 1 + k, "XCBuildConfiguration", name=name, buildSettings={**extra, **(more if n == 100 else {})})
    obj(n, "XCConfigurationList", buildConfigurations=[i(n + 1), i(n + 2)], defaultConfigurationIsVisible=0, defaultConfigurationName="Release")

configs(100, BASE); configs(110, APP); configs(120, WID); configs(130, UIT); configs(140, UNT)
FOLDERS = {10: "App", 11: "Shared", 12: "Widgets", 13: "UITests", 14: "Tests", 15: "TestStore"}
for n, p in FOLDERS.items(): obj(n, "PBXFileSystemSynchronizedRootGroup", path=p, sourceTree="<group>")
PRODUCTS = {20: ("Carglance.app", "wrapper.application"), 21: ("CarglanceWidgets.appex", "wrapper.app-extension"),
            22: ("CarglanceUITests.xctest", "wrapper.cfbundle"), 23: ("CarglanceTests.xctest", "wrapper.cfbundle")}
for n, (p, t) in PRODUCTS.items():
    obj(n, "PBXFileReference", explicitFileType=t, includeInIndex=0, path=p, sourceTree="BUILT_PRODUCTS_DIR")
obj(2, "PBXGroup", children=[i(n) for n in FOLDERS] + [i(3)], sourceTree="<group>")
obj(3, "PBXGroup", children=[i(n) for n in PRODUCTS], name="Products", sourceTree="<group>")

def target(n, name, product, kind, folders, conf, extra=(), deps=()):
    phases = [n + 1, n + 2, n + 3]
    for p, isa in zip(phases, ("PBXSourcesBuildPhase", "PBXFrameworksBuildPhase", "PBXResourcesBuildPhase")):
        obj(p, isa, buildActionMask=2147483647, files=[], runOnlyForDeploymentPostprocessing=0)
    obj(n, "PBXNativeTarget", name=name, productName=name, productType=kind, productReference=i(product),
        buildConfigurationList=i(conf), buildPhases=[i(p) for p in phases + list(extra)], buildRules=[],
        dependencies=[i(d) for d in deps], fileSystemSynchronizedGroups=[i(f) for f in folders])
def depends(n, on, name):
    obj(n + 1, "PBXContainerItemProxy", containerPortal=i(1), proxyType=1, remoteGlobalIDString=i(on), remoteInfo=name)
    obj(n, "PBXTargetDependency", target=i(on), targetProxy=i(n + 1))

obj(60, "PBXBuildFile", fileRef=i(21), settings={"ATTRIBUTES": ["RemoveHeadersOnCopy"]})
obj(61, "PBXCopyFilesBuildPhase", buildActionMask=2147483647, dstPath="", dstSubfolderSpec=13, files=[i(60)],
    name="Embed Widgets", runOnlyForDeploymentPostprocessing=0)
depends(70, 40, "CarglanceWidgets"); depends(72, 30, "Carglance"); depends(74, 30, "Carglance")
target(30, "Carglance", 20, "com.apple.product-type.application", (10, 11), 110, (61,), (70,))
target(40, "CarglanceWidgets", 21, "com.apple.product-type.app-extension", (11, 12), 120)
target(50, "CarglanceUITests", 22, "com.apple.product-type.bundle.ui-testing", (13, 15), 130, (), (72,))
target(80, "CarglanceTests", 23, "com.apple.product-type.bundle.unit-test", (14, 15), 140, (), (74,))
obj(1, "PBXProject", attributes={"BuildIndependentTargetsInParallel": 1, "LastUpgradeCheck": 2600,
    "TargetAttributes": {i(50): {"TestTargetID": i(30)}, i(80): {"TestTargetID": i(30)}}}, buildConfigurationList=i(100), compatibilityVersion="Xcode 16.0",
    developmentRegion="en", hasScannedForEncodings=0, knownRegions=["en", "Base", "en-GB", "en-CA"] + os.environ.get("REGIONS", "").split(), mainGroup=i(2), productRefGroup=i(3),
    projectDirPath="", projectRoot="", targets=[i(30), i(40), i(50), i(80)])

os.makedirs(os.path.join(ROOT, "xcshareddata", "xcschemes"), exist_ok=True)
with open(os.path.join(ROOT, "project.pbxproj"), "w") as f:
    f.write("// !$*UTF8*$!\n{\n\tarchiveVersion = 1;\n\tclasses = {};\n\tobjectVersion = 77;\n\tobjects = {\n"
            + "".join(sorted(out)) + f"\t}};\n\trootObject = {i(1)};\n}}\n")
ref = lambda n, prod, name: (f'<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="{i(n)}" '
                             f'BuildableName="{prod}" BlueprintName="{name}" ReferencedContainer="container:Carglance.xcodeproj"/>')
app = ref(30, "Carglance.app", "Carglance")
with open(os.path.join(ROOT, "xcshareddata", "xcschemes", "Carglance.xcscheme"), "w") as f:
    f.write(f'''<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="2600" version="1.7">
  <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries>
    <BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="YES" buildForArchiving="YES" buildForAnalyzing="YES">{app}</BuildActionEntry>
  </BuildActionEntries></BuildAction>
  <TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB" selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB" shouldUseLaunchSchemeArgsEnv="YES" preferredScreenCaptureFormat="screenshots" systemAttachmentLifetime="keepNever"><Testables>
    <TestableReference skipped="NO">{ref(80, "CarglanceTests.xctest", "CarglanceTests")}</TestableReference>
    <TestableReference skipped="NO">{ref(50, "CarglanceUITests.xctest", "CarglanceUITests")}</TestableReference>
  </Testables></TestAction>
  <LaunchAction buildConfiguration="Debug"><BuildableProductRunnable runnableDebuggingMode="0">{app}</BuildableProductRunnable><StoreKitConfigurationFileReference identifier="../../TestStore/Plus.storekit"/></LaunchAction>
  <ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
</Scheme>
''')
