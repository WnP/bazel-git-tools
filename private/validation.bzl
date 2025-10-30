"""Pure validation functions for Git tools following functional programming principles."""

load("@git_tools//private:providers.bzl", "create_validation_result")

def validate_git_url(url):
    """Validates a Git repository URL.

    Pure function that validates Git URLs without side effects.

    Args:
        url: URL to validate

    Returns:
        GitValidationResult provider
    """
    if not url:
        return create_validation_result(False, "URL must not be empty")

    if type(url) != "string":
        return create_validation_result(False, "URL must be a string")

    # Check for supported protocols
    valid_protocols = ("https://", "http://", "git://", "ssh://", "git@")
    has_valid_protocol = False
    for protocol in valid_protocols:
        if url.startswith(protocol):
            has_valid_protocol = True
            break

    if not has_valid_protocol:
        # Check for SCP-style format (user@host:path)
        if "@" in url and ":" in url:
            parts = url.split(":")
            if len(parts) == 2:
                has_valid_protocol = True

    if not has_valid_protocol:
        return create_validation_result(
            False,
            "URL must start with https://, http://, git://, ssh://, or use git@host:path format"
        )

    # Warn about HTTP
    warnings = ()
    if url.startswith("http://"):
        warnings = ("Using HTTP is insecure, consider HTTPS",)

    return create_validation_result(True, None, warnings)

def validate_git_sha(sha):
    """Validates a Git commit SHA.

    Pure function that validates Git commit SHAs, enforcing 40-character hexadecimal format.

    Args:
        sha: SHA to validate (must be exactly 40 hexadecimal characters)

    Returns:
        GitValidationResult provider
    """
    if not sha:
        return create_validation_result(False, "SHA must not be empty")

    if type(sha) != "string":
        return create_validation_result(False, "SHA must be a string")

    # Enforce exactly 40 characters
    if len(sha) != 40:
        return create_validation_result(
            False,
            "SHA must be exactly 40 characters, got %d characters" % len(sha)
        )

    # Check if it's hexadecimal
    valid_chars = "0123456789abcdefABCDEF"
    for i in range(len(sha)):
        char = sha[i]
        if char not in valid_chars:
            return create_validation_result(
                False,
                "SHA must be hexadecimal, found invalid character: %s at position %d" % (char, i)
            )

    return create_validation_result(True)

def validate_clone_depth(depth):
    """Validates clone depth parameter.

    Pure function that validates clone depth.

    Args:
        depth: Clone depth to validate

    Returns:
        GitValidationResult provider
    """
    if depth == None:
        return create_validation_result(True)

    if type(depth) != "int":
        return create_validation_result(False, "Clone depth must be an integer")

    if depth <= 0:
        return create_validation_result(False, "Clone depth must be positive")

    warnings = ()
    if depth == 1:
        warnings = ("Depth of 1 may cause issues with some operations",)

    return create_validation_result(True, None, warnings)

def validate_sparse_paths(paths):
    """Validates sparse checkout paths.

    Pure function that validates sparse paths.

    Args:
        paths: Tuple or list of paths to validate

    Returns:
        GitValidationResult provider
    """
    if not paths:
        return create_validation_result(True)

    # Convert to tuple for immutability
    paths_tuple = tuple(paths) if type(paths) == "list" else paths

    for path in paths_tuple:
        if type(path) != "string":
            return create_validation_result(
                False,
                "All sparse paths must be strings, got: %s" % type(path)
            )

        if not path:
            return create_validation_result(False, "Sparse paths must not be empty")

        # Path should not start with /
        if path.startswith("/"):
            return create_validation_result(
                False,
                "Sparse paths should be relative, not absolute: %s" % path
            )

    return create_validation_result(True)

def validate_archive_format(format):
    """Validates archive format.

    Pure function that validates archive format.

    Args:
        format: Archive format to validate

    Returns:
        GitValidationResult provider
    """
    if not format:
        return create_validation_result(False, "Archive format must not be empty")

    if type(format) != "string":
        return create_validation_result(False, "Archive format must be a string")

    valid_formats = ("tar.gz", "tar", "zip")
    if format not in valid_formats:
        return create_validation_result(
            False,
            "Archive format must be one of: %s" % ", ".join(valid_formats)
        )

    return create_validation_result(True)

def validate_auth_token(token):
    """Validates authentication token.

    Pure function that validates auth tokens.

    Args:
        token: Authentication token to validate

    Returns:
        GitValidationResult provider
    """
    if token == None:
        return create_validation_result(True)

    if type(token) != "string":
        return create_validation_result(False, "Auth token must be a string")

    if not token:
        return create_validation_result(False, "Auth token must not be empty if provided")

    warnings = ()
    # Check for common token prefixes
    if not (token.startswith("ghp_") or token.startswith("ghs_") or
            token.startswith("github_pat_") or token.startswith("glpat-")):
        warnings = ("Token doesn't match common formats (GitHub/GitLab), ensure it's valid",)

    return create_validation_result(True, None, warnings)
