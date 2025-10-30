"""Unit tests for Git implementation functions."""

load("@bazel_skylib//lib:unittest.bzl", "asserts", "unittest")
load("@git_tools//private:implementation.bzl",
     "create_git_clone_targets", "create_git_archive_targets",
     "get_clone_directory", "create_clone_command")
load("@git_tools//private:providers.bzl", "create_git_repository_info")

def _create_git_clone_targets_success_test_impl(ctx):
    """Test successful Git clone targets creation."""
    env = unittest.begin(ctx)

    # Arrange
    name = "test_repo"
    url = "https://github.com/example/repo.git"
    sha = "a1b2c3d4e5f6789012345678901234567890abcd"

    # Act
    result = create_git_clone_targets(
        name = name,
        url = url,
        sha = sha,
    )

    # Assert
    asserts.equals(env, None, result.error)
    asserts.equals(env, 4, len(result.targets))  # clone, fetch, checkout, info

    # Check target names
    target_names = tuple([t.name for t in result.targets])
    expected_names = (
        "test_repo_clone",
        "test_repo_fetch",
        "test_repo_checkout",
        "test_repo_info",
    )
    asserts.equals(env, expected_names, target_names)

    # Check environment variables are set
    clone_target = result.targets[0]
    asserts.equals(env, url, clone_target.env["GIT_URL"])
    asserts.equals(env, sha, clone_target.env["GIT_SHA"])

    return unittest.end(env)

def _create_git_clone_targets_with_options_test_impl(ctx):
    """Test Git clone targets creation with all options."""
    env = unittest.begin(ctx)

    # Arrange
    name = "test_repo"
    url = "https://github.com/example/repo.git"
    sha = "a1b2c3d4e5f6789012345678901234567890abcd"
    depth = 5
    sparse_paths = ("src/", "docs/")
    auth_token = "ghp_token123"

    # Act
    result = create_git_clone_targets(
        name = name,
        url = url,
        sha = sha,
        depth = depth,
        submodules = True,
        sparse_paths = sparse_paths,
        auth_token = auth_token,
        verify_tls = False,
    )

    # Assert
    asserts.equals(env, None, result.error)

    # Check environment variables
    clone_target = result.targets[0]
    asserts.equals(env, "5", clone_target.env["GIT_DEPTH"])
    asserts.equals(env, "true", clone_target.env["GIT_SUBMODULES"])
    asserts.equals(env, "false", clone_target.env["GIT_VERIFY_TLS"])
    asserts.equals(env, auth_token, clone_target.env["GIT_AUTH_TOKEN"])
    asserts.equals(env, "src/ docs/", clone_target.env["GIT_SPARSE_PATHS"])

    return unittest.end(env)

def _create_git_clone_targets_invalid_url_test_impl(ctx):
    """Test Git clone targets creation with invalid URL."""
    env = unittest.begin(ctx)

    # Arrange
    name = "test_repo"
    url = "invalid-url"
    sha = "a1b2c3d4e5f6789012345678901234567890abcd"

    # Act
    result = create_git_clone_targets(
        name = name,
        url = url,
        sha = sha,
    )

    # Assert
    asserts.true(env, result.error != None)
    asserts.equals(env, (), result.targets)

    return unittest.end(env)

def _create_git_clone_targets_invalid_sha_test_impl(ctx):
    """Test Git clone targets creation with invalid SHA."""
    env = unittest.begin(ctx)

    # Arrange
    name = "test_repo"
    url = "https://github.com/example/repo.git"
    sha = "invalid-sha"

    # Act
    result = create_git_clone_targets(
        name = name,
        url = url,
        sha = sha,
    )

    # Assert
    asserts.true(env, result.error != None)
    asserts.equals(env, (), result.targets)

    return unittest.end(env)

def _create_git_archive_targets_success_test_impl(ctx):
    """Test successful Git archive targets creation."""
    env = unittest.begin(ctx)

    # Arrange
    name = "test_archive"
    url = "https://github.com/example/repo.git"
    sha = "a1b2c3d4e5f6789012345678901234567890abcd"
    format = "tar.gz"

    # Act
    result = create_git_archive_targets(
        name = name,
        url = url,
        sha = sha,
        format = format,
    )

    # Assert
    asserts.equals(env, None, result.error)
    asserts.true(env, result.command != None)
    asserts.equals(env, "test_archive.tar.gz", result.output_file)

    # Check command contains expected elements
    asserts.true(env, "git clone" in result.command)
    asserts.true(env, "git checkout %s" % sha in result.command)
    asserts.true(env, "git archive" in result.command)
    asserts.true(env, "gzip" in result.command)

    return unittest.end(env)

def _create_git_archive_targets_with_prefix_test_impl(ctx):
    """Test Git archive targets creation with prefix."""
    env = unittest.begin(ctx)

    # Arrange
    name = "test_archive"
    url = "https://github.com/example/repo.git"
    sha = "a1b2c3d4e5f6789012345678901234567890abcd"
    format = "tar"
    prefix = "repo-archive"

    # Act
    result = create_git_archive_targets(
        name = name,
        url = url,
        sha = sha,
        format = format,
        prefix = prefix,
    )

    # Assert
    asserts.equals(env, None, result.error)
    asserts.true(env, "--prefix='%s/'" % prefix in result.command)

    return unittest.end(env)

def _create_git_archive_targets_invalid_format_test_impl(ctx):
    """Test Git archive targets creation with invalid format."""
    env = unittest.begin(ctx)

    # Arrange
    name = "test_archive"
    url = "https://github.com/example/repo.git"
    sha = "a1b2c3d4e5f6789012345678901234567890abcd"
    format = "invalid"

    # Act
    result = create_git_archive_targets(
        name = name,
        url = url,
        sha = sha,
        format = format,
    )

    # Assert
    asserts.true(env, result.error != None)
    asserts.equals(env, None, result.command)

    return unittest.end(env)

def _get_clone_directory_test_impl(ctx):
    """Test get_clone_directory function."""
    env = unittest.begin(ctx)

    # Arrange
    name = "my_repo"

    # Act
    directory = get_clone_directory(name)

    # Assert
    asserts.equals(env, ".git-repos/my_repo", directory)

    return unittest.end(env)

def _create_clone_command_basic_test_impl(ctx):
    """Test create_clone_command with basic options."""
    env = unittest.begin(ctx)

    # Arrange
    repo_info = create_git_repository_info(
        url = "https://github.com/example/repo.git",
        sha = "a1b2c3d4e5f6789012345678901234567890abcd",
    )
    target_dir = "repo_clone"

    # Act
    command = create_clone_command(repo_info, target_dir)

    # Assert
    asserts.true(env, "git clone" in command)
    asserts.true(env, "git checkout %s" % repo_info.sha in command)
    asserts.true(env, "'%s'" % repo_info.url in command)
    asserts.true(env, "'%s'" % target_dir in command)

    return unittest.end(env)

def _create_clone_command_with_depth_test_impl(ctx):
    """Test create_clone_command with depth."""
    env = unittest.begin(ctx)

    # Arrange
    repo_info = create_git_repository_info(
        url = "https://github.com/example/repo.git",
        sha = "a1b2c3d4e5f6789012345678901234567890abcd",
        depth = 10,
    )
    target_dir = "repo_clone"

    # Act
    command = create_clone_command(repo_info, target_dir)

    # Assert
    asserts.true(env, "git clone" in command)
    asserts.true(env, "--depth 10" in command)
    asserts.true(env, "git checkout %s" % repo_info.sha in command)

    return unittest.end(env)

def _create_clone_command_submodules_test_impl(ctx):
    """Test create_clone_command with submodules."""
    env = unittest.begin(ctx)

    # Arrange
    repo_info = create_git_repository_info(
        url = "https://github.com/example/repo.git",
        sha = "a1b2c3d4e5f6789012345678901234567890abcd",
        submodules = True,
        sparse_paths = ("src/", "docs/"),
    )
    target_dir = "repo_clone"

    # Act
    command = create_clone_command(repo_info, target_dir)

    # Assert
    asserts.true(env, "--recurse-submodules" in command)
    asserts.true(env, "git sparse-checkout init" in command)
    asserts.true(env, "git sparse-checkout add 'src/'" in command)
    asserts.true(env, "git sparse-checkout add 'docs/'" in command)

    return unittest.end(env)

# Create test rules
create_git_clone_targets_success_test = unittest.make(_create_git_clone_targets_success_test_impl)
create_git_clone_targets_with_options_test = unittest.make(_create_git_clone_targets_with_options_test_impl)
create_git_clone_targets_invalid_url_test = unittest.make(_create_git_clone_targets_invalid_url_test_impl)
create_git_clone_targets_invalid_sha_test = unittest.make(_create_git_clone_targets_invalid_sha_test_impl)
create_git_archive_targets_success_test = unittest.make(_create_git_archive_targets_success_test_impl)
create_git_archive_targets_with_prefix_test = unittest.make(_create_git_archive_targets_with_prefix_test_impl)
create_git_archive_targets_invalid_format_test = unittest.make(_create_git_archive_targets_invalid_format_test_impl)
get_clone_directory_test = unittest.make(_get_clone_directory_test_impl)
create_clone_command_basic_test = unittest.make(_create_clone_command_basic_test_impl)
create_clone_command_with_depth_test = unittest.make(_create_clone_command_with_depth_test_impl)
create_clone_command_submodules_test = unittest.make(_create_clone_command_submodules_test_impl)

def implementation_test_suite(name = "implementation_tests"):
    """Test suite for implementation functions."""
    unittest.suite(        name,
        create_git_clone_targets_success_test,
        create_git_clone_targets_with_options_test,
        create_git_clone_targets_invalid_url_test,
        create_git_clone_targets_invalid_sha_test,
        create_git_archive_targets_success_test,
        create_git_archive_targets_with_prefix_test,
        create_git_archive_targets_invalid_format_test,
        get_clone_directory_test,
        create_clone_command_basic_test,
        create_clone_command_with_depth_test,
        create_clone_command_submodules_test)
