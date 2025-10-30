"""Implementation functions for Git tools following functional programming principles."""

load("@git_tools//private:providers.bzl", "create_git_repository_info", "create_git_archive_info")
load("@git_tools//private:validation.bzl",
     "validate_git_url", "validate_git_sha", "validate_clone_depth",
     "validate_sparse_paths", "validate_archive_format")
load("@git_tools//private:constants.bzl", "GIT_BINARY", "DEFAULT_TIMEOUT")

def create_git_clone_targets(
        name,
        url,
        sha,
        depth = None,
        submodules = False,
        sparse_paths = (),
        auth_token = None,
        verify_tls = True,
        visibility = None,
        tags = None,
        kwargs = None):
    """Creates target definitions for Git clone operations.

    Pure function that returns target definitions without side effects.

    Args:
        name: Base name for targets
        url: Repository URL
        sha: 40-character commit SHA
        depth: Clone depth
        submodules: Whether to init submodules
        sparse_paths: Sparse checkout paths
        auth_token: Auth token
        verify_tls: TLS verification
        visibility: Target visibility
        tags: Target tags
        kwargs: Additional kwargs

    Returns:
        Struct with targets list and error
    """
    # Validate all inputs
    validations = (
        validate_git_url(url),
        validate_git_sha(sha),
        validate_clone_depth(depth),
        validate_sparse_paths(sparse_paths),
    )

    # Collect errors
    errors = tuple([v.error for v in validations if not v.valid])
    if errors:
        return struct(targets = (), error = " | ".join(errors))

    # Create repository info
    repo_info = create_git_repository_info(
        url = url,
        sha = sha,
        depth = depth,
        submodules = submodules,
        sparse_paths = sparse_paths,
        auth_token = auth_token,
        verify_tls = verify_tls,
    )

    # Create environment variables
    base_env = {
        "GIT_URL": url,
        "GIT_SHA": sha,
        "GIT_VERIFY_TLS": "true" if verify_tls else "false",
        "GIT_SUBMODULES": "true" if submodules else "false",
    }

    if depth:
        base_env["GIT_DEPTH"] = str(depth)

    if auth_token:
        base_env["GIT_AUTH_TOKEN"] = auth_token

    if sparse_paths:
        base_env["GIT_SPARSE_PATHS"] = " ".join(sparse_paths)

    # Define targets using Go binaries
    targets = (
        struct(
            name = "%s_clone" % name,
            srcs = ["@git_tools//private/go:clone_repository"],
            data = [],
            env = base_env,
            visibility = visibility,
            tags = tuple(tags) if tags else (),
            kwargs = kwargs or {},
        ),
        struct(
            name = "%s_fetch" % name,
            srcs = ["@git_tools//private/go:fetch_repository"],
            data = [],
            env = base_env,
            visibility = visibility,
            tags = tuple(tags) if tags else (),
            kwargs = kwargs or {},
        ),
        struct(
            name = "%s_checkout" % name,
            srcs = ["@git_tools//private/go:checkout_ref"],
            data = [],
            env = base_env,
            visibility = visibility,
            tags = tuple(tags) if tags else (),
            kwargs = kwargs or {},
        ),
        struct(
            name = "%s_info" % name,
            srcs = ["@git_tools//private/go:repository_info"],
            data = [],
            env = base_env,
            visibility = visibility,
            tags = tuple(tags) if tags else (),
            kwargs = kwargs or {},
        ),
    )

    return struct(targets = targets, error = None)

def create_git_archive_targets(
        name,
        url,
        sha,
        format,
        prefix = None,
        output = None,
        auth_token = None,
        verify_tls = True,
        visibility = None,
        tags = None,
        kwargs = None):
    """Creates target definitions for Git archive operations.

    Pure function that returns archive target definition.

    Args:
        name: Target name
        url: Repository URL
        sha: 40-character commit SHA
        format: Archive format
        prefix: Directory prefix
        output: Output filename
        auth_token: Auth token
        verify_tls: TLS verification
        visibility: Target visibility
        tags: Target tags
        kwargs: Additional kwargs

    Returns:
        Struct with command, output_file, and error
    """
    # Validate inputs
    validations = (
        validate_git_url(url),
        validate_git_sha(sha),
        validate_archive_format(format),
    )

    # Collect errors
    errors = tuple([v.error for v in validations if not v.valid])
    if errors:
        return struct(command = None, output_file = None, error = " | ".join(errors))

    # Create repository info
    repo_info = create_git_repository_info(
        url = url,
        sha = sha,
        auth_token = auth_token,
        verify_tls = verify_tls,
    )

    # Create archive info
    archive_info = create_git_archive_info(
        repository = repo_info,
        format = format,
        prefix = prefix,
        output_file = output or "%s.%s" % (name, format),
    )

    # Build the command
    cmd_parts = []

    # Set up auth if needed
    if auth_token:
        cmd_parts.append("export GIT_AUTH_TOKEN='%s'" % auth_token)

    # Configure TLS verification
    if not verify_tls:
        cmd_parts.append("export GIT_SSL_NO_VERIFY=true")

    # Clone repository and checkout specific SHA
    cmd_parts.append("git clone '%s' repo_tmp" % url)
    cmd_parts.append("cd repo_tmp && git checkout %s && cd .." % sha)

    # Change to repo directory
    cmd_parts.append("cd repo_tmp")

    # Create archive based on format
    if format == "tar.gz":
        if prefix:
            cmd_parts.append("git archive --format=tar --prefix='%s/' HEAD | gzip > ../$@" % prefix)
        else:
            cmd_parts.append("git archive --format=tar HEAD | gzip > ../$@")
    elif format == "tar":
        if prefix:
            cmd_parts.append("git archive --format=tar --prefix='%s/' HEAD > ../$@" % prefix)
        else:
            cmd_parts.append("git archive --format=tar HEAD > ../$@")
    elif format == "zip":
        if prefix:
            cmd_parts.append("git archive --format=zip --prefix='%s/' HEAD > ../$@" % prefix)
        else:
            cmd_parts.append("git archive --format=zip HEAD > ../$@")

    # Clean up
    cmd_parts.append("cd ..")
    cmd_parts.append("rm -rf repo_tmp")

    # Join command parts
    command = " && ".join(cmd_parts)

    return struct(
        command = command,
        output_file = archive_info.output_file,
        error = None,
    )

def get_clone_directory(name):
    """Gets the clone directory path for a repository.

    Pure function that returns the clone directory path.

    Args:
        name: Repository name

    Returns:
        String with directory path
    """
    return ".git-repos/%s" % name

def create_clone_command(repo_info, target_dir):
    """Creates a Git clone command from repository info.

    Pure function that builds a clone command.

    Args:
        repo_info: GitRepositoryInfo provider
        target_dir: Target directory for clone

    Returns:
        String with clone command
    """
    cmd_parts = []

    # Base clone command
    base_cmd = "git clone"

    # Add depth if specified
    if repo_info.depth:
        base_cmd += " --depth %d" % repo_info.depth

    # Add submodules flag
    if repo_info.submodules:
        base_cmd += " --recurse-submodules"

    # Add URL and target
    base_cmd += " '%s' '%s'" % (repo_info.url, target_dir)

    cmd_parts.append(base_cmd)

    # Always checkout the specific SHA
    cmd_parts.append("cd '%s' && git checkout %s" % (target_dir, repo_info.sha))

    # Handle sparse checkout if needed
    if repo_info.sparse_paths:
        sparse_cmds = [
            "cd '%s'" % target_dir,
            "git sparse-checkout init --cone",
        ]
        for path in repo_info.sparse_paths:
            sparse_cmds.append("git sparse-checkout add '%s'" % path)
        cmd_parts.extend(sparse_cmds)

    return " && ".join(cmd_parts)
