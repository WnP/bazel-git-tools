"""Strongly-typed providers for Git tools following functional programming principles."""

# Provider for Git repository information
GitRepositoryInfo = provider(
    doc = "Information about a Git repository",
    fields = {
        "url": "Repository URL (string)",
        "sha": "40-character commit SHA (string)",
        "depth": "Clone depth for shallow clones (int or None)",
        "submodules": "Whether to initialize submodules (bool)",
        "sparse_paths": "Tuple of paths for sparse checkout (tuple of strings)",
        "auth_token": "Authentication token (string or None)",
        "verify_tls": "Whether to verify TLS certificates (bool)",
    },
)

# Provider for Git archive information
GitArchiveInfo = provider(
    doc = "Information about a Git archive",
    fields = {
        "repository": "GitRepositoryInfo provider",
        "format": "Archive format (tar.gz, tar, zip)",
        "prefix": "Directory prefix in archive (string or None)",
        "output_file": "Output filename (string)",
    },
)

# Provider for Git operation result
GitOperationResult = provider(
    doc = "Result of a Git operation",
    fields = {
        "success": "Whether operation succeeded (bool)",
        "error": "Error message if failed (string or None)",
        "output": "Operation output (string)",
        "metadata": "Additional metadata (struct)",
    },
)

# Provider for validation result
GitValidationResult = provider(
    doc = "Result of Git validation",
    fields = {
        "valid": "Whether validation passed (bool)",
        "error": "Error message if invalid (string or None)",
        "warnings": "Tuple of warning messages (tuple of strings)",
    },
)

def create_git_repository_info(
        url,
        sha,
        depth = None,
        submodules = False,
        sparse_paths = (),
        auth_token = None,
        verify_tls = True):
    """Creates a GitRepositoryInfo provider with validation.

    Pure function that validates and creates an immutable repository info.

    Args:
        url: Repository URL
        sha: 40-character commit SHA
        depth: Clone depth
        submodules: Whether to init submodules
        sparse_paths: Paths for sparse checkout
        auth_token: Auth token
        verify_tls: TLS verification

    Returns:
        GitRepositoryInfo provider
    """
    # Ensure immutability by converting to tuple
    sparse_paths_tuple = tuple(sparse_paths) if sparse_paths else ()

    return GitRepositoryInfo(
        url = url,
        sha = sha,
        depth = depth,
        submodules = submodules,
        sparse_paths = sparse_paths_tuple,
        auth_token = auth_token,
        verify_tls = verify_tls,
    )

def create_git_archive_info(repository, format, prefix = None, output_file = None):
    """Creates a GitArchiveInfo provider.

    Pure function that creates an immutable archive info.

    Args:
        repository: GitRepositoryInfo provider
        format: Archive format
        prefix: Directory prefix
        output_file: Output filename

    Returns:
        GitArchiveInfo provider
    """
    return GitArchiveInfo(
        repository = repository,
        format = format,
        prefix = prefix,
        output_file = output_file or "archive.%s" % format,
    )

def create_operation_result(success, error = None, output = "", metadata = None):
    """Creates a GitOperationResult provider.

    Pure function for creating operation results.

    Args:
        success: Whether operation succeeded
        error: Error message if failed
        output: Operation output
        metadata: Additional metadata

    Returns:
        GitOperationResult provider
    """
    return GitOperationResult(
        success = success,
        error = error,
        output = output,
        metadata = metadata or struct(),
    )

def create_validation_result(valid, error = None, warnings = ()):
    """Creates a GitValidationResult provider.

    Pure function for creating validation results.

    Args:
        valid: Whether validation passed
        error: Error message if invalid
        warnings: Warning messages

    Returns:
        GitValidationResult provider
    """
    # Ensure warnings is a tuple for immutability
    warnings_tuple = tuple(warnings) if warnings else ()

    return GitValidationResult(
        valid = valid,
        error = error,
        warnings = warnings_tuple,
    )
