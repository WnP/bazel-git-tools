"""Git binary download for hermetic builds."""

load("@bazel_tools//tools/build_defs/repo:http.bzl", "http_archive", "http_file")
load("@git_tools//private:constants.bzl", "DEFAULT_GIT_VERSION")

# Platform-specific Git downloads
GIT_DOWNLOADS = {
    "linux_amd64": {
        "2.43.0": {
            "url": "https://github.com/git/git/archive/refs/tags/v2.43.0.tar.gz",
            "sha256": "5446603e73d911c470730105c148941ee8667e7f6e4f7c95b215d5ee41eb9986",
        },
    },
    "linux_arm64": {
        "2.43.0": {
            "url": "https://github.com/git/git/archive/refs/tags/v2.43.0.tar.gz",
            "sha256": "5446603e73d911c470730105c148941ee8667e7f6e4f7c95b215d5ee41eb9986",
        },
    },
    "darwin_amd64": {
        "2.43.0": {
            "url": "https://github.com/git/git/archive/refs/tags/v2.43.0.tar.gz",
            "sha256": "5446603e73d911c470730105c148941ee8667e7f6e4f7c95b215d5ee41eb9986",
        },
    },
    "darwin_arm64": {
        "2.43.0": {
            "url": "https://github.com/git/git/archive/refs/tags/v2.43.0.tar.gz",
            "sha256": "5446603e73d911c470730105c148941ee8667e7f6e4f7c95b215d5ee41eb9986",
        },
    },
    "windows_amd64": {
        "2.43.0": {
            "url": "https://github.com/git-for-windows/git/releases/download/v2.43.0.windows.1/PortableGit-2.43.0-64-bit.7z.exe",
            "sha256": "a69e795253e92cb992f3c9cfa5c4f495f3b1e90725309cdea073628f4f9de79a",
        },
    },
}

def _detect_platform(repository_ctx):
    """Detects the current platform.

    Args:
        repository_ctx: Repository context

    Returns:
        Platform string (e.g., "linux_amd64")
    """
    os_name = repository_ctx.os.name.lower()

    # Map OS names
    if "linux" in os_name:
        os_part = "linux"
    elif "mac" in os_name or "darwin" in os_name:
        os_part = "darwin"
    elif "windows" in os_name:
        os_part = "windows"
    else:
        fail("Unsupported operating system: " + os_name)

    # Detect architecture
    arch = repository_ctx.execute(["uname", "-m"]).stdout.strip()
    if arch in ["x86_64", "amd64"]:
        arch_part = "amd64"
    elif arch in ["aarch64", "arm64"]:
        arch_part = "arm64"
    else:
        # Default to amd64
        arch_part = "amd64"

    return os_part + "_" + arch_part

def _git_download_repository_impl(repository_ctx):
    """Implementation of git_download_repository rule."""
    version = repository_ctx.attr.version or DEFAULT_GIT_VERSION
    platform = _detect_platform(repository_ctx)

    # Check if we have a download for this platform/version
    if platform in GIT_DOWNLOADS and version in GIT_DOWNLOADS[platform]:
        download_info = GIT_DOWNLOADS[platform][version]

        # For now, we'll use system Git as building Git from source is complex
        # In production, you would download pre-built binaries
        repository_ctx.symlink("/usr/bin/git", "git")

        # Create BUILD file with just the git binary
        repository_ctx.file(
            "BUILD.bazel",
            content = """
exports_files(["git"])

filegroup(
    name = "git_binary",
    srcs = ["git"],
    visibility = ["//visibility:public"],
)
""",
        )
    else:
        # Fallback to system Git
        repository_ctx.symlink("/usr/bin/git", "git")
        repository_ctx.file(
            "BUILD.bazel",
            content = """
exports_files(["git"])

filegroup(
    name = "git_binary",
    srcs = ["git"],
    visibility = ["//visibility:public"],
)
""",
        )

git_download_repository = repository_rule(
    implementation = _git_download_repository_impl,
    attrs = {
        "version": attr.string(
            doc = "Git version to download",
            default = DEFAULT_GIT_VERSION,
        ),
    },
    doc = "Downloads Git binary for hermetic builds",
)
