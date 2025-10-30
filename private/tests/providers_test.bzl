"""Unit tests for Git providers following functional programming principles."""

load("@bazel_skylib//lib:unittest.bzl", "asserts", "unittest")
load("@git_tools//private:providers.bzl",
     "create_git_repository_info", "create_git_archive_info",
     "create_operation_result", "create_validation_result")

def _create_git_repository_info_test_impl(ctx):
    """Test GitRepositoryInfo provider creation."""
    env = unittest.begin(ctx)

    # Arrange
    url = "https://github.com/example/repo.git"
    sha = "a1b2c3d4e5f6789012345678901234567890abcd"

    # Act
    info = create_git_repository_info(
        url = url,
        sha = sha,
        submodules = True,
        sparse_paths = ("src/", "docs/"),
    )

    # Assert
    asserts.equals(env, url, info.url)
    asserts.equals(env, sha, info.sha)
    asserts.true(env, info.submodules)
    asserts.equals(env, ("src/", "docs/"), info.sparse_paths)
    asserts.true(env, info.verify_tls)
    asserts.equals(env, None, info.depth)

    return unittest.end(env)

def _create_git_archive_info_test_impl(ctx):
    """Test GitArchiveInfo provider creation."""
    env = unittest.begin(ctx)

    # Arrange
    repo_info = create_git_repository_info(
        url = "https://github.com/example/repo.git",
        sha = "a1b2c3d4e5f6789012345678901234567890abcd",
    )
    format = "tar.gz"
    prefix = "repo-1.0.0"
    output_file = "repo.tar.gz"

    # Act
    archive_info = create_git_archive_info(
        repository = repo_info,
        format = format,
        prefix = prefix,
        output_file = output_file,
    )

    # Assert
    asserts.equals(env, repo_info, archive_info.repository)
    asserts.equals(env, format, archive_info.format)
    asserts.equals(env, prefix, archive_info.prefix)
    asserts.equals(env, output_file, archive_info.output_file)

    return unittest.end(env)

def _create_operation_result_success_test_impl(ctx):
    """Test successful operation result."""
    env = unittest.begin(ctx)

    # Arrange & Act
    result = create_operation_result(
        success = True,
        output = "Operation completed",
        metadata = struct(duration = "5s"),
    )

    # Assert
    asserts.true(env, result.success)
    asserts.equals(env, None, result.error)
    asserts.equals(env, "Operation completed", result.output)
    asserts.equals(env, "5s", result.metadata.duration)

    return unittest.end(env)

def _create_operation_result_failure_test_impl(ctx):
    """Test failed operation result."""
    env = unittest.begin(ctx)

    # Arrange & Act
    result = create_operation_result(
        success = False,
        error = "Repository not found",
        output = "",
    )

    # Assert
    asserts.false(env, result.success)
    asserts.equals(env, "Repository not found", result.error)
    asserts.equals(env, "", result.output)

    return unittest.end(env)

def _create_validation_result_valid_test_impl(ctx):
    """Test valid validation result."""
    env = unittest.begin(ctx)

    # Arrange & Act
    result = create_validation_result(
        valid = True,
        warnings = ("This is a warning",),
    )

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)
    asserts.equals(env, ("This is a warning",), result.warnings)

    return unittest.end(env)

def _create_validation_result_invalid_test_impl(ctx):
    """Test invalid validation result."""
    env = unittest.begin(ctx)

    # Arrange & Act
    result = create_validation_result(
        valid = False,
        error = "Invalid input",
    )

    # Assert
    asserts.false(env, result.valid)
    asserts.equals(env, "Invalid input", result.error)
    asserts.equals(env, (), result.warnings)

    return unittest.end(env)

def _immutability_test_impl(ctx):
    """Test that providers maintain immutability."""
    env = unittest.begin(ctx)

    # Arrange
    original_paths = ["src/", "docs/"]

    # Act
    info = create_git_repository_info(
        url = "https://github.com/example/repo.git",
        sha = "a1b2c3d4e5f6789012345678901234567890abcd",
        sparse_paths = original_paths,
    )

    # Assert - sparse_paths should be a tuple (immutable)
    asserts.equals(env, "tuple", type(info.sparse_paths))
    asserts.equals(env, ("src/", "docs/"), info.sparse_paths)

    return unittest.end(env)

# Create test rules
create_git_repository_info_test = unittest.make(_create_git_repository_info_test_impl)
create_git_archive_info_test = unittest.make(_create_git_archive_info_test_impl)
create_operation_result_success_test = unittest.make(_create_operation_result_success_test_impl)
create_operation_result_failure_test = unittest.make(_create_operation_result_failure_test_impl)
create_validation_result_valid_test = unittest.make(_create_validation_result_valid_test_impl)
create_validation_result_invalid_test = unittest.make(_create_validation_result_invalid_test_impl)
immutability_test = unittest.make(_immutability_test_impl)

def providers_test_suite(name = "providers_tests"):
    """Test suite for provider functions."""
    unittest.suite(        name,
        create_git_repository_info_test,
        create_git_archive_info_test,
        create_operation_result_success_test,
        create_operation_result_failure_test,
        create_validation_result_valid_test,
        create_validation_result_invalid_test,
        immutability_test)
