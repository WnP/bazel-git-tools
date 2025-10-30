"""Module extensions for Git tools configuration."""
load("@git_tools//private:git_download.bzl", "git_download_repository")
load("@git_tools//:repository.bzl", "git_repository")
def _git_config_impl(ctx):
    """Implementation of git_config extension."""
    configs = ctx.modules[0].tags.configure if ctx.modules else []
    config = configs[0] if configs else struct(
        version = "2.43.0",
        verify_tls = True,
        shallow_clone = True,
    )
    git_download_repository(
        name = "git_runtime",
        version = config.version,
    )
_configure = tag_class(
    attrs = {
        "version": attr.string(
            default = "2.43.0",
            doc = "Git version to use",
        ),
        "verify_tls": attr.bool(
            default = True,
            doc = "Whether to verify TLS certificates",
        ),
        "shallow_clone": attr.bool(
            default = True,
            doc = "Whether to use shallow clones by default",
        ),
    },
)
git_config = module_extension(
    implementation = _git_config_impl,
    tag_classes = {"configure": _configure},
)

# Module extension for git_repository
def _git_deps_impl(ctx):
    """Implementation of git_deps extension for fetching git repositories."""
    for mod in ctx.modules:
        for repo in mod.tags.repository:
            git_repository(
                name = repo.name,
                url = repo.url,
                sha = repo.sha,
                depth = repo.depth if hasattr(repo, "depth") else None,
                submodules = repo.submodules if hasattr(repo, "submodules") else False,
                sparse_paths = repo.sparse_paths if hasattr(repo, "sparse_paths") else None,
                verify_tls = repo.verify_tls if hasattr(repo, "verify_tls") else True,
                strip_git = repo.strip_git if hasattr(repo, "strip_git") else True,
            )

_repository = tag_class(
    attrs = {
        "name": attr.string(
            mandatory = True,
            doc = "Name of the repository",
        ),
        "url": attr.string(
            mandatory = True,
            doc = "Git repository URL",
        ),
        "sha": attr.string(
            mandatory = True,
            doc = "Git commit SHA (40 characters)",
        ),
        "depth": attr.int(
            doc = "Shallow clone depth",
        ),
        "submodules": attr.bool(
            default = False,
            doc = "Whether to initialize submodules",
        ),
        "sparse_paths": attr.string_list(
            doc = "Paths for sparse checkout",
        ),
        "verify_tls": attr.bool(
            default = True,
            doc = "Whether to verify TLS certificates",
        ),
        "strip_git": attr.bool(
            default = True,
            doc = "Whether to remove .git directory",
        ),
    },
)

git_deps = module_extension(
    implementation = _git_deps_impl,
    tag_classes = {"repository": _repository},
)
