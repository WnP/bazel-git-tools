"""Constants for Git tools module."""

# Git binary path (will be set by git_download.bzl)
GIT_BINARY = "git"

# Default timeout for Git operations
DEFAULT_TIMEOUT = "10m"

# Supported Git protocols
SUPPORTED_PROTOCOLS = (
    "https://",
    "http://",
    "git://",
    "ssh://",
    "git@",
)

# Supported archive formats
SUPPORTED_ARCHIVE_FORMATS = (
    "tar.gz",
    "tar",
    "zip",
)

# Default Git version to download
DEFAULT_GIT_VERSION = "2.43.0"

# Git download URLs by platform and architecture
GIT_DOWNLOAD_URLS = {
    "linux_amd64": "https://github.com/git/git/archive/v{version}.tar.gz",
    "linux_arm64": "https://github.com/git/git/archive/v{version}.tar.gz",
    "darwin_amd64": "https://github.com/git/git/archive/v{version}.tar.gz",
    "darwin_arm64": "https://github.com/git/git/archive/v{version}.tar.gz",
    "windows_amd64": "https://github.com/git/git/archive/v{version}.tar.gz",
}

# Maximum clone depth allowed
MAX_CLONE_DEPTH = 1000

# SHA validation constants
SHA_LENGTH = 40
HEXADECIMAL_CHARS = "0123456789abcdefABCDEF"

# Git SHA pattern (exactly 40 hexadecimal characters)
SHA_PATTERN = "^[a-fA-F0-9]{40}$"
