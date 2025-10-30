"""Repository rule for fetching Git repositories during the fetch phase."""

load("@git_tools//private:validation.bzl", "validate_git_url", "validate_git_sha")

def _git_repository_impl(repository_ctx):
    """Implementation of the git_repository rule.
    
    This runs during the fetch phase, not the build phase.
    """
    # Validate inputs
    url_result = validate_git_url(repository_ctx.attr.url)
    if not url_result.valid:
        fail("Invalid Git URL: %s" % url_result.error)
    
    sha_result = validate_git_sha(repository_ctx.attr.sha)
    if not sha_result.valid:
        fail("Invalid Git SHA: %s" % sha_result.error)
    
    # Build git clone command
    clone_args = ["git", "clone", "--progress"]
    
    if repository_ctx.attr.depth:
        clone_args.extend(["--depth", str(repository_ctx.attr.depth)])
    
    if repository_ctx.attr.submodules:
        clone_args.append("--recurse-submodules")
    
    if repository_ctx.attr.sparse_paths:
        clone_args.append("--filter=blob:none")
    
    clone_args.extend([repository_ctx.attr.url, "."])
    
    # Clone the repository
    result = repository_ctx.execute(
        clone_args,
        environment = {} if repository_ctx.attr.verify_tls else {"GIT_SSL_NO_VERIFY": "1"},
    )
    
    if result.return_code != 0:
        fail("Failed to clone repository: %s\nError: %s" % (repository_ctx.attr.url, result.stderr))
    
    # Configure sparse checkout if needed
    if repository_ctx.attr.sparse_paths:
        repository_ctx.execute(["git", "sparse-checkout", "init"])
        repository_ctx.execute(["git", "sparse-checkout", "set"] + repository_ctx.attr.sparse_paths)
    
    # Checkout the specific SHA
    checkout_result = repository_ctx.execute(["git", "checkout", repository_ctx.attr.sha])
    if checkout_result.return_code != 0:
        fail("Failed to checkout SHA %s: %s" % (repository_ctx.attr.sha, checkout_result.stderr))
    
    # Clean up .git directory to save space (optional)
    if repository_ctx.attr.strip_git:
        repository_ctx.execute(["rm", "-rf", ".git"])
    
    # Generate a BUILD file with useful targets
    if not repository_ctx.path("BUILD.bazel").exists and not repository_ctx.path("BUILD").exists:
        repository_ctx.file("BUILD.bazel", """
# Auto-generated BUILD file for git repository
exports_files(glob(["**"]))

filegroup(
    name = "all_files",
    srcs = glob(["**"]),
    visibility = ["//visibility:public"],
)

# Archive target for easy consumption (e.g., by helm_release)
genrule(
    name = "archive",
    srcs = [":all_files"],
    outs = ["archive.tar.gz"],
    # Archive all source files from the repository
    # Use the directory of BUILD.bazel which is always at the repository root
    # Filter sources to find BUILD.bazel, get its directory, then archive from there
    cmd = "REPO_ROOT=$$(dirname $$(echo $(SRCS) | tr ' ' '\\n' | grep BUILD.bazel | head -1)); tar czfh $@ -C $$REPO_ROOT .",
    visibility = ["//visibility:public"],
    message = "Creating archive from git repository",
)
""")

git_repository = repository_rule(
    implementation = _git_repository_impl,
    attrs = {
        "url": attr.string(
            mandatory = True,
            doc = "The URL of the Git repository to clone",
        ),
        "sha": attr.string(
            mandatory = True,
            doc = "The exact commit SHA to checkout (40 characters)",
        ),
        "depth": attr.int(
            doc = "Create a shallow clone with history truncated to this many commits",
        ),
        "submodules": attr.bool(
            default = False,
            doc = "Whether to initialize and update submodules",
        ),
        "sparse_paths": attr.string_list(
            doc = "List of paths for sparse checkout",
        ),
        "verify_tls": attr.bool(
            default = True,
            doc = "Whether to verify TLS certificates",
        ),
        "strip_git": attr.bool(
            default = True,
            doc = "Whether to remove .git directory after clone",
        ),
    },
    doc = """Fetches a Git repository during the fetch phase.

This repository rule clones a Git repository and makes it available as an external
repository in Bazel. Unlike genrule-based approaches, this runs during the fetch
phase, ensuring network operations happen before the build starts.

Example usage in WORKSPACE:

```starlark
load("@git_tools//:repository.bzl", "git_repository")

git_repository(
    name = "my_external_repo",
    url = "https://github.com/example/repo.git",
    sha = "abcdef1234567890abcdef1234567890abcdef12",
)
```

Then in BUILD files:
```starlark
deps = ["@my_external_repo//:all_files"]
```
""",
)