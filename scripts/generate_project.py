#!/usr/bin/env python3
"""Deterministically generate TripMate.xcodeproj/project.pbxproj.

Run from the repository root with:
    py -3 scripts/generate_project.py

The generator scans TripMate/ and TripMateTests/ so newly added Swift files and
resource folders are included without hand-editing the Xcode project file.
"""

from __future__ import annotations

import hashlib
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PROJECT_DIR = ROOT / "TripMate.xcodeproj"
PBXPROJ = PROJECT_DIR / "project.pbxproj"

APP_NAME = "TripMate"
TEST_NAME = "TripMateTests"
APP_BUNDLE_ID = "com.tripmate.student.TripMate"
TEST_BUNDLE_ID = "com.tripmate.student.TripMateTests"

PACKAGES = [
    ("firebase-ios-sdk", "https://github.com/firebase/firebase-ios-sdk.git", "12.0.0",
     ["FirebaseCore", "FirebaseAuth", "FirebaseFirestore"]),
    ("GoogleSignIn-iOS", "https://github.com/google/GoogleSignIn-iOS.git", "10.1.0",
     ["GoogleSignIn"]),
    ("swift-package-manager-google-mobile-ads",
     "https://github.com/googleads/swift-package-manager-google-mobile-ads.git", "13.13.0",
     ["GoogleMobileAds"]),
]


def oid(key: str) -> str:
    """Stable 24-character uppercase hex object identifier."""
    return ("F" + hashlib.sha1(key.encode("utf-8")).hexdigest()[:23]).upper()


def q(value: str) -> str:
    """Quote a pbxproj scalar when needed."""
    if value in {"YES", "NO"} or value.replace("_", "").isalnum() or re.fullmatch(r"-?\d+(\.\d+)?", value):
        return value
    return '"' + value.replace("\\", "\\\\").replace('"', '\\"') + '"'


def ref_line(identifier: str, comment: str) -> str:
    return f"{identifier} /* {comment} */"


class Builder:
    def __init__(self) -> None:
        self.objects: dict[str, str] = {}
        self.app_sources: list[str] = []
        self.test_sources: list[str] = []
        self.app_resources: list[str] = []
        self.framework_files: list[str] = []
        self.package_refs: list[str] = []
        self.product_deps: list[str] = []
        self.groups: dict[str, list[str]] = {}
        self.group_names: dict[str, str] = {}
        self.file_refs: dict[str, str] = {}

        self.project = oid("project")
        self.main_group = oid("group:root")
        self.products_group = oid("group:products")
        self.app_group = oid("group:TripMate")
        self.test_group = oid("group:TripMateTests")
        self.group_names[self.main_group] = ""
        self.group_names[self.products_group] = "Products"
        self.group_names[self.app_group] = "TripMate"
        self.group_names[self.test_group] = "TripMateTests"
        self.app_target = oid("target:app")
        self.test_target = oid("target:tests")
        self.app_product = oid("product:app")
        self.test_product = oid("product:tests")
        self.app_sources_phase = oid("phase:app:sources")
        self.app_frameworks_phase = oid("phase:app:frameworks")
        self.app_resources_phase = oid("phase:app:resources")
        self.test_sources_phase = oid("phase:tests:sources")
        self.test_frameworks_phase = oid("phase:tests:frameworks")
        self.test_resources_phase = oid("phase:tests:resources")
        self.project_cfg_list = oid("configlist:project")
        self.app_cfg_list = oid("configlist:app")
        self.test_cfg_list = oid("configlist:tests")
        self.project_debug = oid("config:project:debug")
        self.project_release = oid("config:project:release")
        self.app_debug = oid("config:app:debug")
        self.app_release = oid("config:app:release")
        self.test_debug = oid("config:tests:debug")
        self.test_release = oid("config:tests:release")
        self.target_proxy = oid("proxy:app")

        self.groups[self.main_group] = []
        self.groups[self.products_group] = []
        self.groups[self.app_group] = []
        self.groups[self.test_group] = []

    # ---------- object helpers ----------

    def add_object(self, identifier: str, body: str) -> None:
        if identifier in self.objects:
            raise RuntimeError(f"Duplicate object identifier: {identifier}")
        self.objects[identifier] = body

    def add_file(self, path: Path, parent_group: str, resource: bool, source: bool) -> None:
        rel = path.relative_to(ROOT).as_posix()
        identifier = oid("file:" + rel)
        name = path.name
        file_type = self.file_type(path)
        self.file_refs[rel] = identifier
        self.groups.setdefault(parent_group, []).append(ref_line(identifier, name))
        self.add_object(identifier, f"""\
\t\t{identifier} /* {name} */ = {{isa = PBXFileReference; {file_type}; path = "{name}"; sourceTree = "<group>"; }};""")
        if source:
            build_file = oid("buildfile:" + rel)
            self.add_object(build_file, f"""\
\t\t{build_file} /* {name} in Sources */ = {{isa = PBXBuildFile; fileRef = {ref_line(identifier, name)}; }};""")
            (self.test_sources if "TripMateTests/" in rel else self.app_sources).append(
                ref_line(build_file, f"{name} in Sources")
            )
        if resource:
            build_file = oid("buildfile:resource:" + rel)
            self.add_object(build_file, f"""\
\t\t{build_file} /* {name} in Resources */ = {{isa = PBXBuildFile; fileRef = {ref_line(identifier, name)}; }};""")
            self.app_resources.append(ref_line(build_file, f"{name} in Resources"))

    @staticmethod
    def file_type(path: Path) -> str:
        suffix = path.suffix.lower()
        if path.name.endswith(".xcassets"):
            return "lastKnownFileType = folder.assetcatalog"
        if path.name.endswith(".lproj"):
            return "lastKnownFileType = folder.lproj"
        return {
            ".swift": "lastKnownFileType = sourcecode.swift",
            ".plist": "lastKnownFileType = text.plist.xml",
            ".strings": "lastKnownFileType = text.plist.strings",
            ".json": "lastKnownFileType = text.json",
        }.get(suffix, "lastKnownFileType = file")

    def add_directory(self, directory: Path, parent_group: str, is_test: bool) -> None:
        for child in sorted(directory.iterdir(), key=lambda p: (p.is_file(), p.name.lower())):
            if child.name.startswith(".") or child.name == "__pycache__":
                continue
            if child.is_dir():
                if child.name.endswith(".lproj") or child.name.endswith(".xcassets"):
                    self.add_file(child, parent_group, resource=True, source=False)
                    continue
                group_id = oid("group:" + child.relative_to(ROOT).as_posix())
                self.groups.setdefault(group_id, [])
                self.group_names[group_id] = child.name
                self.groups.setdefault(parent_group, []).append(ref_line(group_id, child.name))
                self.add_directory(child, group_id, is_test)
                continue
            if child.suffix.lower() == ".swift":
                self.add_file(child, parent_group, resource=False, source=True)
            elif child.name == "Info.plist":
                self.add_file(child, parent_group, resource=False, source=False)

    # ---------- packages ----------

    def add_packages(self) -> None:
        for repo_name, url, version, products in PACKAGES:
            package_id = oid("package:" + repo_name)
            self.package_refs.append(ref_line(package_id, f'XCRemoteSwiftPackageReference "{repo_name}"'))
            self.add_object(package_id, f"""\
\t\t{package_id} /* XCRemoteSwiftPackageReference "{repo_name}" */ = {{
\t\t\tisa = XCRemoteSwiftPackageReference;
\t\t\trepositoryURL = "{url}";
\t\t\trequirement = {{
\t\t\t\tkind = exactVersion;
\t\t\t\tversion = {version};
\t\t\t}};
\t\t}};""")
            for product in products:
                dep_id = oid("product:" + product)
                self.product_deps.append(ref_line(dep_id, product))
                self.add_object(dep_id, f"""\
\t\t{dep_id} /* {product} */ = {{
\t\t\tisa = XCSwiftPackageProductDependency;
\t\t\tpackage = {ref_line(package_id, f'XCRemoteSwiftPackageReference "{repo_name}"')};
\t\t\tproductName = {product};
\t\t}};""")
                build_file = oid("framework:" + product)
                self.add_object(build_file, f"""\
\t\t{build_file} /* {product} in Frameworks */ = {{isa = PBXBuildFile; productRef = {ref_line(dep_id, product)}; }};""")
                self.framework_files.append(ref_line(build_file, f"{product} in Frameworks"))

    # ---------- configuration ----------

    @staticmethod
    def render_settings(settings: dict[str, object], indent: str = "\t\t\t\t") -> str:
        lines = []
        for key in sorted(settings):
            value = settings[key]
            if isinstance(value, list):
                rendered = "(\n" + "".join(
                    f"{indent}\t{q(str(item))},\n" for item in value
                ) + indent + ")"
                lines.append(f"{indent}{key} = {rendered};")
            else:
                lines.append(f"{indent}{key} = {q(str(value))};")
        return "\n".join(lines)

    def add_configurations(self) -> None:
        project_common = {
            "ALWAYS_SEARCH_USER_PATHS": "NO",
            "ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS": "YES",
            "CLANG_ANALYZER_NONNULL": "YES",
            "CLANG_ENABLE_MODULES": "YES",
            "CLANG_ENABLE_OBJC_ARC": "YES",
            "CLANG_ENABLE_OBJC_WEAK": "YES",
            "CLANG_WARN_DOCUMENTATION_COMMENTS": "YES",
            "CLANG_WARN_UNGUARDED_AVAILABILITY": "YES_AGGRESSIVE",
            "CODE_SIGN_STYLE": "Automatic",
            "DEBUG_INFORMATION_FORMAT": "dwarf",
            "ENABLE_STRICT_OBJC_MSGSEND": "YES",
            "ENABLE_TESTABILITY": "YES",
            "GCC_C_LANGUAGE_STANDARD": "gnu17",
            "GCC_NO_COMMON_BLOCKS": "YES",
            "GCC_OPTIMIZATION_LEVEL": "0",
            "GCC_PREPROCESSOR_DEFINITIONS": ["DEBUG=1", "$(inherited)"],
            "GCC_WARN_UNDECLARED_SELECTOR": "YES",
            "GCC_WARN_UNINITIALIZED_AUTOS": "YES_AGGRESSIVE",
            "GCC_WARN_UNUSED_FUNCTION": "YES",
            "GCC_WARN_UNUSED_VARIABLE": "YES",
            "IPHONEOS_DEPLOYMENT_TARGET": "17.0",
            "MTL_ENABLE_DEBUG_INFO": "INCLUDE_SOURCE",
            "ONLY_ACTIVE_ARCH": "YES",
            "SDKROOT": "iphoneos",
            "SUPPORTED_PLATFORMS": "iphoneos iphonesimulator",
            "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG",
            "SWIFT_OPTIMIZATION_LEVEL": "-Onone",
            "SWIFT_STRICT_CONCURRENCY": "minimal",
            "SWIFT_VERSION": "5.0",
        }
        project_release = dict(project_common)
        project_release.update({
            "DEBUG_INFORMATION_FORMAT": "dwarf-with-dsym",
            "ENABLE_NS_ASSERTIONS": "NO",
            "ENABLE_TESTABILITY": "NO",
            "GCC_OPTIMIZATION_LEVEL": "s",
            "MTL_ENABLE_DEBUG_INFO": "NO",
            "ONLY_ACTIVE_ARCH": "NO",
            "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "RELEASE",
            "SWIFT_OPTIMIZATION_LEVEL": "-O",
        })
        # Remove debug-only keys from release.
        for key in ("GCC_PREPROCESSOR_DEFINITIONS", "SWIFT_ACTIVE_COMPILATION_CONDITIONS"):
            if key in project_release and key == "GCC_PREPROCESSOR_DEFINITIONS":
                project_release.pop(key)

        app_common = {
            "ASSETCATALOG_COMPILER_APPICON_NAME": "AppIcon",
            "ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME": "Accent",
            "CODE_SIGN_STYLE": "Automatic",
            "CURRENT_PROJECT_VERSION": "1",
            "GENERATE_INFOPLIST_FILE": "NO",
            "INFOPLIST_FILE": "TripMate/Info.plist",
            "LD_RUNPATH_SEARCH_PATHS": ["$(inherited)", "@executable_path/Frameworks"],
            "MARKETING_VERSION": "1.0",
            "PRODUCT_BUNDLE_IDENTIFIER": APP_BUNDLE_ID,
            "PRODUCT_NAME": "$(TARGET_NAME)",
            "SWIFT_EMIT_LOC_STRINGS": "YES",
            "SWIFT_VERSION": "5.0",
            "TARGETED_DEVICE_FAMILY": "1,2",
        }
        app_debug = dict(app_common)
        app_release = dict(app_common)

        test_common = {
            "BUNDLE_LOADER": "$(TEST_HOST)",
            "CODE_SIGN_STYLE": "Automatic",
            "GENERATE_INFOPLIST_FILE": "YES",
            "INFOPLIST_KEY_UIApplicationSceneManifest_Generation": "YES",
            "LD_RUNPATH_SEARCH_PATHS": ["$(inherited)", "@executable_path/Frameworks", "@loader_path/Frameworks"],
            "PRODUCT_BUNDLE_IDENTIFIER": TEST_BUNDLE_ID,
            "PRODUCT_NAME": "$(TARGET_NAME)",
            "SWIFT_VERSION": "5.0",
            "TEST_HOST": "$(BUILT_PRODUCTS_DIR)/TripMate.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/TripMate",
        }
        test_debug = dict(test_common)
        test_release = dict(test_common)

        self.add_object(self.project_debug, f"""\
\t\t{self.project_debug} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
{self.render_settings(project_common)}
\t\t\t}};
\t\t\tname = Debug;
\t\t}};""")
        self.add_object(self.project_release, f"""\
\t\t{self.project_release} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
{self.render_settings(project_release)}
\t\t\t}};
\t\t\tname = Release;
\t\t}};""")
        self.add_object(self.app_debug, f"""\
\t\t{self.app_debug} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
{self.render_settings(app_debug)}
\t\t\t}};
\t\t\tname = Debug;
\t\t}};""")
        self.add_object(self.app_release, f"""\
\t\t{self.app_release} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
{self.render_settings(app_release)}
\t\t\t}};
\t\t\tname = Release;
\t\t}};""")
        self.add_object(self.test_debug, f"""\
\t\t{self.test_debug} /* Debug */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
{self.render_settings(test_debug)}
\t\t\t}};
\t\t\tname = Debug;
\t\t}};""")
        self.add_object(self.test_release, f"""\
\t\t{self.test_release} /* Release */ = {{
\t\t\tisa = XCBuildConfiguration;
\t\t\tbuildSettings = {{
{self.render_settings(test_release)}
\t\t\t}};
\t\t\tname = Release;
\t\t}};""")

        self.add_object(self.project_cfg_list, f"""\
\t\t{self.project_cfg_list} /* Build configuration list for PBXProject "TripMate" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{ref_line(self.project_debug, "Debug")},
\t\t\t\t{ref_line(self.project_release, "Release")},
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};""")
        self.add_object(self.app_cfg_list, f"""\
\t\t{self.app_cfg_list} /* Build configuration list for PBXNativeTarget "TripMate" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{ref_line(self.app_debug, "Debug")},
\t\t\t\t{ref_line(self.app_release, "Release")},
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};""")
        self.add_object(self.test_cfg_list, f"""\
\t\t{self.test_cfg_list} /* Build configuration list for PBXNativeTarget "TripMateTests" */ = {{
\t\t\tisa = XCConfigurationList;
\t\t\tbuildConfigurations = (
\t\t\t\t{ref_line(self.test_debug, "Debug")},
\t\t\t\t{ref_line(self.test_release, "Release")},
\t\t\t);
\t\t\tdefaultConfigurationIsVisible = 0;
\t\t\tdefaultConfigurationName = Release;
\t\t}};""")

    # ---------- render ----------

    def render_group(self, identifier: str) -> str:
        children = self.groups.get(identifier, [])
        body = "\n".join(f"\t\t\t\t{child},\n" for child in children)
        name = self.group_names.get(identifier, "Group")
        comment = name or "Project Root"
        path_line = "" if identifier == self.main_group else f'\t\t\tpath = "{name}";\n'
        return f"""\
\t\t{identifier} /* {comment} */ = {{
\t\t\tisa = PBXGroup;
\t\t\tchildren = (
{body}\t\t\t);
{path_line}\t\t\tsourceTree = "<group>";
\t\t}};"""

    def build(self) -> str:
        # Scan sources and resources.
        self.add_directory(ROOT / "TripMate", self.app_group, is_test=False)
        self.add_directory(ROOT / "TripMateTests", self.test_group, is_test=True)

        # Root-level Firebase plist is a bundled resource used by AppConfig.
        google_plist = ROOT / "GoogleService-Info.plist"
        if google_plist.exists():
            self.add_file(google_plist, self.main_group, resource=True, source=False)

        # Product file references.
        self.add_object(self.app_product, f"""\
\t\t{self.app_product} /* TripMate.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = TripMate.app; sourceTree = BUILT_PRODUCTS_DIR; }};""")
        self.add_object(self.test_product, f"""\
\t\t{self.test_product} /* TripMateTests.xctest */ = {{isa = PBXFileReference; explicitFileType = wrapper.cfbundle; includeInIndex = 0; path = TripMateTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; }};""")
        self.groups[self.products_group].insert(0, ref_line(self.app_product, "TripMate.app"))
        self.groups[self.products_group].insert(1, ref_line(self.test_product, "TripMateTests.xctest"))
        self.groups[self.main_group].insert(0, ref_line(self.app_group, "TripMate"))
        self.groups[self.main_group].insert(1, ref_line(self.test_group, "TripMateTests"))
        self.groups[self.main_group].append(ref_line(self.products_group, "Products"))

        self.add_packages()
        self.add_configurations()

        # Build phases.
        self.add_object(self.app_sources_phase, f"""\
\t\t{self.app_sources_phase} /* Sources */ = {{
\t\t\tisa = PBXSourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{''.join(f'\t\t\t\t{f},\n' for f in self.app_sources)}\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};""")
        self.add_object(self.app_frameworks_phase, f"""\
\t\t{self.app_frameworks_phase} /* Frameworks */ = {{
\t\t\tisa = PBXFrameworksBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{''.join(f'\t\t\t\t{f},\n' for f in self.framework_files)}\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};""")
        self.add_object(self.app_resources_phase, f"""\
\t\t{self.app_resources_phase} /* Resources */ = {{
\t\t\tisa = PBXResourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{''.join(f'\t\t\t\t{f},\n' for f in self.app_resources)}\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};""")
        self.add_object(self.test_sources_phase, f"""\
\t\t{self.test_sources_phase} /* Sources */ = {{
\t\t\tisa = PBXSourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
{''.join(f'\t\t\t\t{f},\n' for f in self.test_sources)}\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};""")
        self.add_object(self.test_frameworks_phase, f"""\
\t\t{self.test_frameworks_phase} /* Frameworks */ = {{
\t\t\tisa = PBXFrameworksBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};""")
        self.add_object(self.test_resources_phase, f"""\
\t\t{self.test_resources_phase} /* Resources */ = {{
\t\t\tisa = PBXResourcesBuildPhase;
\t\t\tbuildActionMask = 2147483647;
\t\t\tfiles = (
\t\t\t);
\t\t\trunOnlyForDeploymentPostprocessing = 0;
\t\t}};""")

        # Container proxy and target dependency.
        self.add_object(self.target_proxy, f"""\
\t\t{self.target_proxy} /* PBXContainerItemProxy */ = {{
\t\t\tisa = PBXContainerItemProxy;
\t\t\tcontainerPortal = {ref_line(self.project, "Project object")};
\t\t\tproxyType = 1;
\t\t\tremoteGlobalIDString = {ref_line(self.app_target, "TripMate")};
\t\t\tremoteInfo = TripMate;
\t\t}};""")
        test_dependency = oid("dependency:tests:app")
        self.add_object(test_dependency, f"""\
\t\t{test_dependency} /* PBXTargetDependency */ = {{
\t\t\tisa = PBXTargetDependency;
\t\t\ttarget = {ref_line(self.app_target, "TripMate")};
\t\t\ttargetProxy = {ref_line(self.target_proxy, "PBXContainerItemProxy")};
\t\t}};""")

        # Native targets.
        self.add_object(self.app_target, f"""\
\t\t{self.app_target} /* TripMate */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {ref_line(self.app_cfg_list, 'Build configuration list for PBXNativeTarget "TripMate"')};
\t\t\tbuildPhases = (
\t\t\t\t{ref_line(self.app_sources_phase, "Sources")},
\t\t\t\t{ref_line(self.app_frameworks_phase, "Frameworks")},
\t\t\t\t{ref_line(self.app_resources_phase, "Resources")},
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t);
\t\t\tname = TripMate;
\t\t\tpackageProductDependencies = (
{''.join(f'\t\t\t\t{dep},\n' for dep in self.product_deps)}\t\t\t);
\t\t\tproductName = TripMate;
\t\t\tproductReference = {ref_line(self.app_product, "TripMate.app")};
\t\t\tproductType = "com.apple.product-type.application";
\t\t}};""")
        self.add_object(self.test_target, f"""\
\t\t{self.test_target} /* TripMateTests */ = {{
\t\t\tisa = PBXNativeTarget;
\t\t\tbuildConfigurationList = {ref_line(self.test_cfg_list, 'Build configuration list for PBXNativeTarget "TripMateTests"')};
\t\t\tbuildPhases = (
\t\t\t\t{ref_line(self.test_sources_phase, "Sources")},
\t\t\t\t{ref_line(self.test_frameworks_phase, "Frameworks")},
\t\t\t\t{ref_line(self.test_resources_phase, "Resources")},
\t\t\t);
\t\t\tbuildRules = (
\t\t\t);
\t\t\tdependencies = (
\t\t\t\t{ref_line(test_dependency, "PBXTargetDependency")},
\t\t\t);
\t\t\tname = TripMateTests;
\t\t\tpackageProductDependencies = (
\t\t\t);
\t\t\tproductName = TripMateTests;
\t\t\tproductReference = {ref_line(self.test_product, "TripMateTests.xctest")};
\t\t\tproductType = "com.apple.product-type.bundle.unit-test";
\t\t}};""")

        # Project object.
        self.add_object(self.project, f"""\
\t\t{self.project} /* Project object */ = {{
\t\t\tisa = PBXProject;
\t\t\tattributes = {{
\t\t\t\tBuildIndependentTargetsInParallel = 1;
\t\t\t\tLastUpgradeCheck = 1600;
\t\t\t\tTargetAttributes = {{
\t\t\t\t\t{self.app_target} = {{
\t\t\t\t\t\tCreatedOnToolsVersion = 16.0;
\t\t\t\t\t}};
\t\t\t\t\t{self.test_target} = {{
\t\t\t\t\t\tCreatedOnToolsVersion = 16.0;
\t\t\t\t\t\tTestTargetID = {ref_line(self.app_target, "TripMate")};
\t\t\t\t\t}};
\t\t\t\t}};
\t\t\t}};
\t\t\tbuildConfigurationList = {ref_line(self.project_cfg_list, 'Build configuration list for PBXProject "TripMate"')};
\t\t\tcompatibilityVersion = "Xcode 14.0";
\t\t\tdevelopmentRegion = en;
\t\t\thasScannedForEncodings = 0;
\t\t\tknownRegions = (
\t\t\t\ten,
\t\t\t\tfr,
\t\t\t\tar,
\t\t\t\tBase,
\t\t\t);
\t\t\tmainGroup = {ref_line(self.main_group, "Project Root")};
\t\t\tpackageReferences = (
{''.join(f'\t\t\t\t{ref},\n' for ref in self.package_refs)}\t\t\t);
\t\t\tproductRefGroup = {ref_line(self.products_group, "Products")};
\t\t\tprojectDirPath = "";
\t\t\tprojectRoot = "";
\t\t\ttargets = (
\t\t\t\t{ref_line(self.app_target, "TripMate")},
\t\t\t\t{ref_line(self.test_target, "TripMateTests")},
\t\t\t);
\t\t}};""")

        # Groups are rendered last because their children are known after scanning.
        for identifier in list(self.groups):
            self.add_object(identifier, self.render_group(identifier))

        # Sort by identifier for stable diffs.
        sorted_objects = "\n".join(
            self.objects[key] for key in sorted(self.objects)
        )
        return f"""// !$*UTF8*$!
{{
\tarchiveVersion = 1;
\tclasses = {{
\t}};
\tobjectVersion = 56;
\tobjects = {{

{sorted_objects}
\t}};
\trootObject = {ref_line(self.project, "Project object")};
}}
"""


def main() -> None:
    PROJECT_DIR.mkdir(parents=True, exist_ok=True)
    pbxproj = Builder().build()
    PBXPROJ.write_text(pbxproj, encoding="utf-8")
    print(f"Wrote {PBXPROJ.relative_to(ROOT)}")
    print(f"Objects: {pbxproj.count('isa = ')}")


if __name__ == "__main__":
    main()
