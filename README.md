# Git Tools for Bazel

A modern Bazel module for fetching Git repositories using Bzlmod, following Bazel best practices by performing network operations during the fetch phase rather than the build phase.

## Features

- 🚀 **Fetch Phase Operations**: Network calls happen during `bazel fetch`, not during builds
- 🔒 **Hermetic Builds**: Build phase requires no network access
- 💾 **Proper Caching**: Repositories fetched once and reused
- 🌿 **Sparse Checkout**: Fetch only the paths you need
- ⚡ **Shallow Clones**: Reduce clone time with depth control
- 🔧 **Submodule Support**: Automatically initialize Git submodules
- 🛡️ **TLS Control**: Configure certificate verification
- 🌐 **Proxy Support**: Works with corporate proxies

## Installation

Add to your `MODULE.bazel`:

```starlark
bazel_dep(name = "git_tools", version = "1.0.0")

# Configure the extension
git_deps = use_extension("@git_tools//:extensions.bzl", "git_deps")

# Add your Git repositories
git_deps.repository(
    name = "my_repo",
    url = "https://github.com/example/repo.git",
    sha = "abcdef1234567890abcdef1234567890abcdef12",
)
use_repo(git_deps, "my_repo")
```

## Usage

### Basic Repository

```starlark
git_deps.repository(
    name = "bazel_skylib",
    url = "https://github.com/bazelbuild/bazel-skylib.git",
    sha = "27d429d8d036af3d010be837cc5924de1ca8d163",  # Use exact SHA
)
use_repo(git_deps, "bazel_skylib")
```

### Sparse Checkout

Fetch only specific paths from a large repository:

```starlark
git_deps.repository(
    name = "sparse_repo",
    url = "https://github.com/bazelbuild/bazel.git",
    sha = "9656b8bc023919786376a683da898b0766b6cae5",
    sparse_paths = [
        "src/main/java/com/google/devtools/build/lib/rules",
        "examples/",
    ],
    depth = 1,  # Shallow clone
)
use_repo(git_deps, "sparse_repo")
```

### Using in BUILD Files

Once repositories are fetched, use them in your BUILD files:

```starlark
# Use all files from the repository
filegroup(
    name = "repo_files",
    srcs = ["@my_repo//:all_files"],
)

# Use specific files
cc_library(
    name = "my_lib",
    srcs = ["@my_repo//:src/lib.cc"],
    hdrs = ["@my_repo//:include/lib.h"],
)

# Create archive from fetched content
genrule(
    name = "create_archive",
    srcs = ["@my_repo//:all_files"],
    outs = ["my_repo.tar.gz"],
    cmd = "tar czf $@ -C external/my_repo .",
)
```

## Complete Example

See [`MODULE.bazel.example`](MODULE.bazel.example) for a complete example:

```starlark
module(name = "my_project", version = "1.0.0")

bazel_dep(name = "git_tools", version = "1.0.0")

# Configure git tools (optional)
git_config = use_extension("@git_tools//:extensions.bzl", "git_config")
git_config.configure(
    version = "2.43.0",
    verify_tls = True,
    shallow_clone = True,
)

# Fetch Git repositories
git_deps = use_extension("@git_tools//:extensions.bzl", "git_deps")

# Basic repository
git_deps.repository(
    name = "bazel_skylib",
    url = "https://github.com/bazelbuild/bazel-skylib.git",
    sha = "27d429d8d036af3d010be837cc5924de1ca8d163",
)
use_repo(git_deps, "bazel_skylib")

# Repository with sparse checkout
git_deps.repository(
    name = "sparse_bazel",
    url = "https://github.com/bazelbuild/bazel.git",
    sha = "9656b8bc023919786376a683da898b0766b6cae5",
    sparse_paths = ["examples/"],
    depth = 1,
)
use_repo(git_deps, "sparse_bazel")

# Repository with submodules
git_deps.repository(
    name = "repo_with_submodules",
    url = "https://github.com/example/repo.git",
    sha = "abcdef1234567890abcdef1234567890abcdef12",
    submodules = True,
)
use_repo(git_deps, "repo_with_submodules")
```

## Configuration Options

### Repository Parameters

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `name` | string | required | Repository name |
| `url` | string | required | Git repository URL |
| `sha` | string | required | Exact commit SHA (40 chars) |
| `depth` | int | None | Shallow clone depth |
| `submodules` | bool | False | Initialize submodules |
| `sparse_paths` | list | None | Paths for sparse checkout |
| `verify_tls` | bool | True | Verify TLS certificates |
| `strip_git` | bool | True | Remove .git directory |

### Global Configuration

Configure Git tools globally in your MODULE.bazel:

```starlark
git_config = use_extension("@git_tools//:extensions.bzl", "git_config")
git_config.configure(
    version = "2.43.0",
    verify_tls = True,
    shallow_clone = True,
)
```

## Proxy Configuration

The module respects standard proxy environment variables. Configure in `.bazelrc`:

```bash
# .bazelrc
build --action_env=http_proxy
build --action_env=https_proxy
build --action_env=HTTP_PROXY
build --action_env=HTTPS_PROXY
build --action_env=no_proxy
build --action_env=NO_PROXY
```

Then set environment variables:

```bash
export http_proxy=http://proxy.company.com:8080
export https_proxy=http://proxy.company.com:8080
bazel fetch //...
```

## How It Works

This module uses Bazel's repository_rule to fetch Git repositories during the **fetch phase**:

1. **Fetch Phase** (`bazel fetch` or first use):
   - Clones Git repositories
   - Checks out specific SHAs
   - Configures sparse checkout if needed
   - Generates BUILD files for the repository

2. **Build Phase** (`bazel build`):
   - Uses already-fetched repositories
   - No network access required
   - Fully hermetic and reproducible

This separation ensures:
- ✅ Hermetic builds (no network during build)
- ✅ Reproducible results (same SHA = same content)
- ✅ Efficient caching (fetch once, use many times)
- ✅ CI/CD reliability (network issues don't break builds)
- ✅ Offline support (can build without network after fetch)

## Updating Repositories

To update fetched repositories:

```bash
# Update specific repository
bazel sync --configure @my_repo

# Update all repositories
bazel sync --configure
```

## Examples

See the [`examples/`](examples/) directory for complete examples showing how to use fetched repositories in BUILD files.

## Best Practices

1. **Always use exact SHAs**: Never use branch names or tags for reproducibility
2. **Enable sparse checkout**: For large repositories, fetch only needed paths
3. **Use shallow clones**: Set `depth = 1` when history isn't needed
4. **Strip .git directory**: Set `strip_git = True` unless you need Git metadata
5. **Cache fetched repositories**: Let Bazel manage the cache, don't re-fetch unnecessarily

## SSH Support

For SSH-based Git URLs:

1. Ensure SSH keys are properly configured:
   ```bash
   ssh-add ~/.ssh/id_rsa
   ```

2. Use SSH URL format:
   ```starlark
   git_deps.repository(
       name = "private_repo",
       url = "git@github.com:company/private-repo.git",
       sha = "...",
   )
   ```

## Troubleshooting

### Network Issues

If you encounter connection timeouts:
1. Check proxy configuration
2. Verify network access to Git hosting service
3. Consider using `verify_tls = False` for internal repositories (use with caution)

### Invalid SHA References

Ensure you're using:
- Full 40-character commit SHAs
- Valid commits that exist in the repository
- Not shortened SHAs or branch/tag names

### Permission Denied

For private repositories:
- Configure SSH keys for SSH URLs
- Use personal access tokens for HTTPS URLs
- Ensure proper repository permissions

## Requirements

- Bazel 6.0+ with Bzlmod enabled
- Git installed on the system
- Network access during fetch phase

## License

Apache License 2.0