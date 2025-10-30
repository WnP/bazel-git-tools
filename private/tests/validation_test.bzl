"""Unit tests for Git validation functions following functional programming principles."""

load("@bazel_skylib//lib:unittest.bzl", "asserts", "unittest")
load("@git_tools//private:validation.bzl",
     "validate_git_url", "validate_git_sha", "validate_clone_depth",
     "validate_sparse_paths", "validate_archive_format", "validate_auth_token")

def _validate_git_url_https_success_test_impl(ctx):
    """Test successful HTTPS URL validation."""
    env = unittest.begin(ctx)

    # Arrange
    url = "https://github.com/example/repo.git"

    # Act
    result = validate_git_url(url)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)
    asserts.equals(env, (), result.warnings)

    return unittest.end(env)

def _validate_git_url_ssh_success_test_impl(ctx):
    """Test successful SSH URL validation."""
    env = unittest.begin(ctx)

    # Arrange
    url = "git@github.com:example/repo.git"

    # Act
    result = validate_git_url(url)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)

    return unittest.end(env)

def _validate_git_url_http_warning_test_impl(ctx):
    """Test HTTP URL validation with warning."""
    env = unittest.begin(ctx)

    # Arrange
    url = "http://github.com/example/repo.git"

    # Act
    result = validate_git_url(url)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)
    asserts.equals(env, 1, len(result.warnings))
    asserts.true(env, "insecure" in result.warnings[0])

    return unittest.end(env)

def _validate_git_url_invalid_protocol_test_impl(ctx):
    """Test invalid protocol URL validation."""
    env = unittest.begin(ctx)

    # Arrange
    url = "ftp://example.com/repo.git"

    # Act
    result = validate_git_url(url)

    # Assert
    asserts.false(env, result.valid)
    asserts.true(env, "must start with" in result.error)

    return unittest.end(env)

def _validate_git_url_empty_test_impl(ctx):
    """Test empty URL validation."""
    env = unittest.begin(ctx)

    # Arrange
    url = ""

    # Act
    result = validate_git_url(url)

    # Assert
    asserts.false(env, result.valid)
    asserts.equals(env, "URL must not be empty", result.error)

    return unittest.end(env)

def _validate_git_sha_success_test_impl(ctx):
    """Test successful 40-character SHA validation."""
    env = unittest.begin(ctx)

    # Arrange
    sha = "a1b2c3d4e5f6789012345678901234567890abcd"

    # Act
    result = validate_git_sha(sha)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)
    asserts.equals(env, (), result.warnings)

    return unittest.end(env)

def _validate_git_sha_short_test_impl(ctx):
    """Test short SHA validation (should fail)."""
    env = unittest.begin(ctx)

    # Arrange
    sha = "a1b2c3d"

    # Act
    result = validate_git_sha(sha)

    # Assert
    asserts.false(env, result.valid)
    asserts.true(env, "must be exactly 40 characters" in result.error)

    return unittest.end(env)

def _validate_git_sha_invalid_chars_test_impl(ctx):
    """Test SHA with invalid characters."""
    env = unittest.begin(ctx)

    # Arrange - exactly 40 chars but with invalid characters
    sha = "a1b2c3d4e5f6789012345678901234567890-bcd"

    # Act
    result = validate_git_sha(sha)

    # Assert
    asserts.false(env, result.valid)
    asserts.true(env, "must be hexadecimal" in result.error)

    return unittest.end(env)

def _validate_git_sha_too_long_test_impl(ctx):
    """Test SHA that's too long (should fail)."""
    env = unittest.begin(ctx)

    # Arrange
    sha = "a1b2c3d4e5f6789012345678901234567890abcd12345"

    # Act
    result = validate_git_sha(sha)

    # Assert
    asserts.false(env, result.valid)
    asserts.true(env, "must be exactly 40 characters" in result.error)

    return unittest.end(env)

def _validate_git_sha_empty_test_impl(ctx):
    """Test empty SHA validation."""
    env = unittest.begin(ctx)

    # Arrange
    sha = ""

    # Act
    result = validate_git_sha(sha)

    # Assert
    asserts.false(env, result.valid)
    asserts.equals(env, "SHA must not be empty", result.error)

    return unittest.end(env)

def _validate_clone_depth_success_test_impl(ctx):
    """Test successful clone depth validation."""
    env = unittest.begin(ctx)

    # Arrange
    depth = 10

    # Act
    result = validate_clone_depth(depth)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)

    return unittest.end(env)

def _validate_clone_depth_none_test_impl(ctx):
    """Test None clone depth validation."""
    env = unittest.begin(ctx)

    # Arrange
    depth = None

    # Act
    result = validate_clone_depth(depth)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)

    return unittest.end(env)

def _validate_clone_depth_invalid_test_impl(ctx):
    """Test invalid clone depth validation."""
    env = unittest.begin(ctx)

    # Arrange
    depth = -1

    # Act
    result = validate_clone_depth(depth)

    # Assert
    asserts.false(env, result.valid)
    asserts.equals(env, "Clone depth must be positive", result.error)

    return unittest.end(env)

def _validate_sparse_paths_success_test_impl(ctx):
    """Test successful sparse paths validation."""
    env = unittest.begin(ctx)

    # Arrange
    paths = ("src/", "docs/", "README.md")

    # Act
    result = validate_sparse_paths(paths)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)

    return unittest.end(env)

def _validate_sparse_paths_absolute_path_test_impl(ctx):
    """Test sparse paths validation with absolute path."""
    env = unittest.begin(ctx)

    # Arrange
    paths = ("/absolute/path", "relative/path")

    # Act
    result = validate_sparse_paths(paths)

    # Assert
    asserts.false(env, result.valid)
    asserts.true(env, "should be relative" in result.error)

    return unittest.end(env)

def _validate_archive_format_success_test_impl(ctx):
    """Test successful archive format validation."""
    env = unittest.begin(ctx)

    # Arrange
    format = "tar.gz"

    # Act
    result = validate_archive_format(format)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)

    return unittest.end(env)

def _validate_archive_format_invalid_test_impl(ctx):
    """Test invalid archive format validation."""
    env = unittest.begin(ctx)

    # Arrange
    format = "rar"

    # Act
    result = validate_archive_format(format)

    # Assert
    asserts.false(env, result.valid)
    asserts.true(env, "must be one of" in result.error)

    return unittest.end(env)

def _validate_auth_token_github_success_test_impl(ctx):
    """Test successful GitHub token validation."""
    env = unittest.begin(ctx)

    # Arrange
    token = "ghp_1234567890abcdef1234567890abcdef12345678"

    # Act
    result = validate_auth_token(token)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)

    return unittest.end(env)

def _validate_auth_token_unknown_format_test_impl(ctx):
    """Test unknown token format validation."""
    env = unittest.begin(ctx)

    # Arrange
    token = "some-random-token"

    # Act
    result = validate_auth_token(token)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)
    asserts.equals(env, 1, len(result.warnings))
    asserts.true(env, "doesn't match common formats" in result.warnings[0])

    return unittest.end(env)

# Additional comprehensive edge case tests

def _validate_git_url_git_protocol_test_impl(ctx):
    """Test git:// protocol URL validation."""
    env = unittest.begin(ctx)

    # Arrange
    url = "git://github.com/example/repo.git"

    # Act
    result = validate_git_url(url)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)

    return unittest.end(env)

def _validate_git_url_ssh_protocol_test_impl(ctx):
    """Test ssh:// protocol URL validation."""
    env = unittest.begin(ctx)

    # Arrange
    url = "ssh://git@github.com/example/repo.git"

    # Act
    result = validate_git_url(url)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)

    return unittest.end(env)

def _validate_git_url_scp_style_test_impl(ctx):
    """Test SCP-style URL validation."""
    env = unittest.begin(ctx)

    # Arrange
    url = "user@server:path/to/repo.git"

    # Act
    result = validate_git_url(url)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)

    return unittest.end(env)

def _validate_git_url_type_safety_test_impl(ctx):
    """Test URL validation with non-string type."""
    env = unittest.begin(ctx)

    # Arrange
    url = 123  # Non-string type

    # Act
    result = validate_git_url(url)

    # Assert
    asserts.false(env, result.valid)
    asserts.true(env, "must be a string" in result.error)

    return unittest.end(env)

def _validate_git_url_none_test_impl(ctx):
    """Test URL validation with None."""
    env = unittest.begin(ctx)

    # Arrange
    url = None

    # Act
    result = validate_git_url(url)

    # Assert
    asserts.false(env, result.valid)
    asserts.true(env, "must not be empty" in result.error)

    return unittest.end(env)

def _validate_git_sha_type_safety_test_impl(ctx):
    """Test SHA validation with non-string type."""
    env = unittest.begin(ctx)

    # Arrange
    sha = 123

    # Act
    result = validate_git_sha(sha)

    # Assert
    asserts.false(env, result.valid)
    asserts.true(env, "must be a string" in result.error)

    return unittest.end(env)


def _validate_clone_depth_type_safety_test_impl(ctx):
    """Test clone depth validation with string type."""
    env = unittest.begin(ctx)

    # Arrange
    depth = "10"  # String instead of int

    # Act
    result = validate_clone_depth(depth)

    # Assert
    asserts.false(env, result.valid)
    asserts.true(env, "must be an integer" in result.error)

    return unittest.end(env)

def _validate_clone_depth_zero_test_impl(ctx):
    """Test clone depth validation with zero."""
    env = unittest.begin(ctx)

    # Arrange
    depth = 0

    # Act
    result = validate_clone_depth(depth)

    # Assert
    asserts.false(env, result.valid)
    asserts.true(env, "must be positive" in result.error)

    return unittest.end(env)

def _validate_clone_depth_one_warning_test_impl(ctx):
    """Test clone depth validation with depth 1 warning."""
    env = unittest.begin(ctx)

    # Arrange
    depth = 1

    # Act
    result = validate_clone_depth(depth)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)
    asserts.equals(env, 1, len(result.warnings))
    asserts.true(env, "may cause issues" in result.warnings[0])

    return unittest.end(env)

def _validate_sparse_paths_empty_list_test_impl(ctx):
    """Test sparse paths validation with empty list."""
    env = unittest.begin(ctx)

    # Arrange
    paths = []

    # Act
    result = validate_sparse_paths(paths)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)

    return unittest.end(env)

def _validate_sparse_paths_none_test_impl(ctx):
    """Test sparse paths validation with None."""
    env = unittest.begin(ctx)

    # Arrange
    paths = None

    # Act
    result = validate_sparse_paths(paths)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)

    return unittest.end(env)

def _validate_sparse_paths_non_string_test_impl(ctx):
    """Test sparse paths validation with non-string path."""
    env = unittest.begin(ctx)

    # Arrange
    paths = ["src/", 123, "docs/"]  # Contains non-string

    # Act
    result = validate_sparse_paths(paths)

    # Assert
    asserts.false(env, result.valid)
    asserts.true(env, "must be strings" in result.error)

    return unittest.end(env)

def _validate_sparse_paths_empty_string_test_impl(ctx):
    """Test sparse paths validation with empty string path."""
    env = unittest.begin(ctx)

    # Arrange
    paths = ["src/", "", "docs/"]

    # Act
    result = validate_sparse_paths(paths)

    # Assert
    asserts.false(env, result.valid)
    asserts.true(env, "must not be empty" in result.error)

    return unittest.end(env)

def _validate_archive_format_empty_test_impl(ctx):
    """Test archive format validation with empty string."""
    env = unittest.begin(ctx)

    # Arrange
    format = ""

    # Act
    result = validate_archive_format(format)

    # Assert
    asserts.false(env, result.valid)
    asserts.equals(env, "Archive format must not be empty", result.error)

    return unittest.end(env)

def _validate_archive_format_type_safety_test_impl(ctx):
    """Test archive format validation with non-string type."""
    env = unittest.begin(ctx)

    # Arrange
    format = 123

    # Act
    result = validate_archive_format(format)

    # Assert
    asserts.false(env, result.valid)
    asserts.true(env, "must be a string" in result.error)

    return unittest.end(env)

def _validate_archive_format_zip_success_test_impl(ctx):
    """Test successful zip format validation."""
    env = unittest.begin(ctx)

    # Arrange
    format = "zip"

    # Act
    result = validate_archive_format(format)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)

    return unittest.end(env)

def _validate_archive_format_tar_success_test_impl(ctx):
    """Test successful tar format validation."""
    env = unittest.begin(ctx)

    # Arrange
    format = "tar"

    # Act
    result = validate_archive_format(format)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)

    return unittest.end(env)

def _validate_auth_token_none_test_impl(ctx):
    """Test auth token validation with None."""
    env = unittest.begin(ctx)

    # Arrange
    token = None

    # Act
    result = validate_auth_token(token)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)

    return unittest.end(env)

def _validate_auth_token_empty_test_impl(ctx):
    """Test auth token validation with empty string."""
    env = unittest.begin(ctx)

    # Arrange
    token = ""

    # Act
    result = validate_auth_token(token)

    # Assert
    asserts.false(env, result.valid)
    asserts.true(env, "must not be empty if provided" in result.error)

    return unittest.end(env)

def _validate_auth_token_type_safety_test_impl(ctx):
    """Test auth token validation with non-string type."""
    env = unittest.begin(ctx)

    # Arrange
    token = 123

    # Act
    result = validate_auth_token(token)

    # Assert
    asserts.false(env, result.valid)
    asserts.true(env, "must be a string" in result.error)

    return unittest.end(env)

def _validate_auth_token_gitlab_success_test_impl(ctx):
    """Test successful GitLab token validation."""
    env = unittest.begin(ctx)

    # Arrange
    token = "glpat-1234567890abcdef"

    # Act
    result = validate_auth_token(token)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)
    asserts.equals(env, (), result.warnings)  # Should have no warnings

    return unittest.end(env)

def _validate_auth_token_github_app_success_test_impl(ctx):
    """Test successful GitHub App token validation."""
    env = unittest.begin(ctx)

    # Arrange
    token = "ghs_1234567890abcdef1234567890abcdef"

    # Act
    result = validate_auth_token(token)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)
    asserts.equals(env, (), result.warnings)

    return unittest.end(env)

def _validate_auth_token_github_pat_success_test_impl(ctx):
    """Test successful GitHub PAT validation."""
    env = unittest.begin(ctx)

    # Arrange
    token = "github_pat_1234567890abcdef"

    # Act
    result = validate_auth_token(token)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)
    asserts.equals(env, (), result.warnings)

    return unittest.end(env)

# Additional comprehensive SHA validation tests
def _validate_git_sha_all_lowercase_test_impl(ctx):
    """Test SHA with all lowercase hexadecimal characters."""
    env = unittest.begin(ctx)

    # Arrange
    sha = "abcdef1234567890abcdef1234567890abcdef12"

    # Act
    result = validate_git_sha(sha)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)
    asserts.equals(env, (), result.warnings)

    return unittest.end(env)

def _validate_git_sha_all_uppercase_test_impl(ctx):
    """Test SHA with all uppercase hexadecimal characters."""
    env = unittest.begin(ctx)

    # Arrange
    sha = "ABCDEF1234567890ABCDEF1234567890ABCDEF12"

    # Act
    result = validate_git_sha(sha)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)
    asserts.equals(env, (), result.warnings)

    return unittest.end(env)

def _validate_git_sha_mixed_case_test_impl(ctx):
    """Test SHA with mixed case hexadecimal characters."""
    env = unittest.begin(ctx)

    # Arrange
    sha = "AbCdEf1234567890aBcDeF1234567890aBcDeF12"

    # Act
    result = validate_git_sha(sha)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)
    asserts.equals(env, (), result.warnings)

    return unittest.end(env)

def _validate_git_sha_all_numbers_test_impl(ctx):
    """Test SHA with all numeric characters."""
    env = unittest.begin(ctx)

    # Arrange
    sha = "1234567890123456789012345678901234567890"

    # Act
    result = validate_git_sha(sha)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)
    asserts.equals(env, (), result.warnings)

    return unittest.end(env)

def _validate_git_sha_all_letters_test_impl(ctx):
    """Test SHA with all letter characters (a-f)."""
    env = unittest.begin(ctx)

    # Arrange
    sha = "abcdefabcdefabcdefabcdefabcdefabcdefabcd"

    # Act
    result = validate_git_sha(sha)

    # Assert
    asserts.true(env, result.valid)
    asserts.equals(env, None, result.error)
    asserts.equals(env, (), result.warnings)

    return unittest.end(env)

def _validate_git_sha_thirty_nine_chars_test_impl(ctx):
    """Test SHA with 39 characters (should fail)."""
    env = unittest.begin(ctx)

    # Arrange
    sha = "a1b2c3d4e5f6789012345678901234567890abc"  # 39 chars

    # Act
    result = validate_git_sha(sha)

    # Assert
    asserts.false(env, result.valid)
    asserts.true(env, "must be exactly 40 characters" in result.error)
    asserts.true(env, "got 39 characters" in result.error)

    return unittest.end(env)

def _validate_git_sha_forty_one_chars_test_impl(ctx):
    """Test SHA with 41 characters (should fail)."""
    env = unittest.begin(ctx)

    # Arrange
    sha = "a1b2c3d4e5f6789012345678901234567890abcde"  # 41 chars

    # Act
    result = validate_git_sha(sha)

    # Assert
    asserts.false(env, result.valid)
    asserts.true(env, "must be exactly 40 characters" in result.error)
    asserts.true(env, "got 41 characters" in result.error)

    return unittest.end(env)

def _validate_git_sha_with_spaces_test_impl(ctx):
    """Test SHA with spaces (should fail)."""
    env = unittest.begin(ctx)

    # Arrange
    sha = "a1b2c3d4e5f6789012345678901234567890 bcd"

    # Act
    result = validate_git_sha(sha)

    # Assert
    asserts.false(env, result.valid)
    asserts.true(env, "must be hexadecimal" in result.error)
    # Check that it identifies the space as invalid character
    asserts.true(env, "invalid character:" in result.error)

    return unittest.end(env)

def _validate_git_sha_with_special_chars_test_impl(ctx):
    """Test SHA with special characters (should fail)."""
    env = unittest.begin(ctx)

    # Arrange
    sha = "a1b2c3d4e5f6789012345678901234567890@#$%"

    # Act
    result = validate_git_sha(sha)

    # Assert
    asserts.false(env, result.valid)
    asserts.true(env, "must be hexadecimal" in result.error)
    asserts.true(env, "invalid character: @" in result.error)

    return unittest.end(env)

def _validate_git_sha_with_g_character_test_impl(ctx):
    """Test SHA with 'g' character (should fail - not hex)."""
    env = unittest.begin(ctx)

    # Arrange
    sha = "a1b2c3d4e5f6789012345678901234567890abcg"

    # Act
    result = validate_git_sha(sha)

    # Assert
    asserts.false(env, result.valid)
    asserts.true(env, "must be hexadecimal" in result.error)
    asserts.true(env, "invalid character: g" in result.error)

    return unittest.end(env)

def _validate_git_sha_none_test_impl(ctx):
    """Test SHA validation with None."""
    env = unittest.begin(ctx)

    # Arrange
    sha = None

    # Act
    result = validate_git_sha(sha)

    # Assert
    asserts.false(env, result.valid)
    asserts.true(env, "must not be empty" in result.error)

    return unittest.end(env)

# Create test rules
validate_git_url_https_success_test = unittest.make(_validate_git_url_https_success_test_impl)
validate_git_url_ssh_success_test = unittest.make(_validate_git_url_ssh_success_test_impl)
validate_git_url_http_warning_test = unittest.make(_validate_git_url_http_warning_test_impl)
validate_git_url_invalid_protocol_test = unittest.make(_validate_git_url_invalid_protocol_test_impl)
validate_git_url_empty_test = unittest.make(_validate_git_url_empty_test_impl)
validate_git_sha_success_test = unittest.make(_validate_git_sha_success_test_impl)
validate_git_sha_short_test = unittest.make(_validate_git_sha_short_test_impl)
validate_git_sha_invalid_chars_test = unittest.make(_validate_git_sha_invalid_chars_test_impl)
validate_git_sha_too_long_test = unittest.make(_validate_git_sha_too_long_test_impl)
validate_git_sha_empty_test = unittest.make(_validate_git_sha_empty_test_impl)
validate_git_sha_type_safety_test = unittest.make(_validate_git_sha_type_safety_test_impl)
validate_clone_depth_success_test = unittest.make(_validate_clone_depth_success_test_impl)
validate_clone_depth_none_test = unittest.make(_validate_clone_depth_none_test_impl)
validate_clone_depth_invalid_test = unittest.make(_validate_clone_depth_invalid_test_impl)
validate_sparse_paths_success_test = unittest.make(_validate_sparse_paths_success_test_impl)
validate_sparse_paths_absolute_path_test = unittest.make(_validate_sparse_paths_absolute_path_test_impl)
validate_archive_format_success_test = unittest.make(_validate_archive_format_success_test_impl)
validate_archive_format_invalid_test = unittest.make(_validate_archive_format_invalid_test_impl)
validate_auth_token_github_success_test = unittest.make(_validate_auth_token_github_success_test_impl)
validate_auth_token_unknown_format_test = unittest.make(_validate_auth_token_unknown_format_test_impl)

# Additional comprehensive test rules
validate_git_url_git_protocol_test = unittest.make(_validate_git_url_git_protocol_test_impl)
validate_git_url_ssh_protocol_test = unittest.make(_validate_git_url_ssh_protocol_test_impl)
validate_git_url_scp_style_test = unittest.make(_validate_git_url_scp_style_test_impl)
validate_git_url_type_safety_test = unittest.make(_validate_git_url_type_safety_test_impl)
validate_git_url_none_test = unittest.make(_validate_git_url_none_test_impl)
validate_clone_depth_type_safety_test = unittest.make(_validate_clone_depth_type_safety_test_impl)
validate_clone_depth_zero_test = unittest.make(_validate_clone_depth_zero_test_impl)
validate_clone_depth_one_warning_test = unittest.make(_validate_clone_depth_one_warning_test_impl)
validate_sparse_paths_empty_list_test = unittest.make(_validate_sparse_paths_empty_list_test_impl)
validate_sparse_paths_none_test = unittest.make(_validate_sparse_paths_none_test_impl)
validate_sparse_paths_non_string_test = unittest.make(_validate_sparse_paths_non_string_test_impl)
validate_sparse_paths_empty_string_test = unittest.make(_validate_sparse_paths_empty_string_test_impl)
validate_archive_format_empty_test = unittest.make(_validate_archive_format_empty_test_impl)
validate_archive_format_type_safety_test = unittest.make(_validate_archive_format_type_safety_test_impl)
validate_archive_format_zip_success_test = unittest.make(_validate_archive_format_zip_success_test_impl)
validate_archive_format_tar_success_test = unittest.make(_validate_archive_format_tar_success_test_impl)
validate_auth_token_none_test = unittest.make(_validate_auth_token_none_test_impl)
validate_auth_token_empty_test = unittest.make(_validate_auth_token_empty_test_impl)
validate_auth_token_type_safety_test = unittest.make(_validate_auth_token_type_safety_test_impl)
validate_auth_token_gitlab_success_test = unittest.make(_validate_auth_token_gitlab_success_test_impl)
validate_auth_token_github_app_success_test = unittest.make(_validate_auth_token_github_app_success_test_impl)
validate_auth_token_github_pat_success_test = unittest.make(_validate_auth_token_github_pat_success_test_impl)

# New comprehensive SHA validation test rules
validate_git_sha_all_lowercase_test = unittest.make(_validate_git_sha_all_lowercase_test_impl)
validate_git_sha_all_uppercase_test = unittest.make(_validate_git_sha_all_uppercase_test_impl)
validate_git_sha_mixed_case_test = unittest.make(_validate_git_sha_mixed_case_test_impl)
validate_git_sha_all_numbers_test = unittest.make(_validate_git_sha_all_numbers_test_impl)
validate_git_sha_all_letters_test = unittest.make(_validate_git_sha_all_letters_test_impl)
validate_git_sha_thirty_nine_chars_test = unittest.make(_validate_git_sha_thirty_nine_chars_test_impl)
validate_git_sha_forty_one_chars_test = unittest.make(_validate_git_sha_forty_one_chars_test_impl)
validate_git_sha_with_spaces_test = unittest.make(_validate_git_sha_with_spaces_test_impl)
validate_git_sha_with_special_chars_test = unittest.make(_validate_git_sha_with_special_chars_test_impl)
validate_git_sha_with_g_character_test = unittest.make(_validate_git_sha_with_g_character_test_impl)
validate_git_sha_none_test = unittest.make(_validate_git_sha_none_test_impl)

def validation_test_suite(name = "validation_tests"):
    """Comprehensive test suite for validation functions.

    Covers:
    - URL validation for all supported protocols
    - SHA validation with comprehensive hex and length checking
    - Parameter validation with type safety
    - Edge cases and boundary conditions
    - Authentication token validation
    """
    unittest.suite(        name,
        # Basic URL validation tests
        validate_git_url_https_success_test,
        validate_git_url_ssh_success_test,
        validate_git_url_http_warning_test,
        validate_git_url_invalid_protocol_test,
        validate_git_url_empty_test,

        # Extended URL validation tests
        validate_git_url_git_protocol_test,
        validate_git_url_ssh_protocol_test,
        validate_git_url_scp_style_test,
        validate_git_url_type_safety_test,
        validate_git_url_none_test,

        # Git SHA validation tests
        validate_git_sha_success_test,
        validate_git_sha_short_test,
        validate_git_sha_invalid_chars_test,
        validate_git_sha_too_long_test,
        validate_git_sha_empty_test,
        validate_git_sha_type_safety_test,

        # Comprehensive SHA validation tests
        validate_git_sha_all_lowercase_test,
        validate_git_sha_all_uppercase_test,
        validate_git_sha_mixed_case_test,
        validate_git_sha_all_numbers_test,
        validate_git_sha_all_letters_test,
        validate_git_sha_thirty_nine_chars_test,
        validate_git_sha_forty_one_chars_test,
        validate_git_sha_with_spaces_test,
        validate_git_sha_with_special_chars_test,
        validate_git_sha_with_g_character_test,
        validate_git_sha_none_test,

        # Clone depth validation tests
        validate_clone_depth_success_test,
        validate_clone_depth_none_test,
        validate_clone_depth_invalid_test,
        validate_clone_depth_type_safety_test,
        validate_clone_depth_zero_test,
        validate_clone_depth_one_warning_test,

        # Sparse paths validation tests
        validate_sparse_paths_success_test,
        validate_sparse_paths_absolute_path_test,
        validate_sparse_paths_empty_list_test,
        validate_sparse_paths_none_test,
        validate_sparse_paths_non_string_test,
        validate_sparse_paths_empty_string_test,

        # Archive format validation tests
        validate_archive_format_success_test,
        validate_archive_format_invalid_test,
        validate_archive_format_empty_test,
        validate_archive_format_type_safety_test,
        validate_archive_format_zip_success_test,
        validate_archive_format_tar_success_test,

        # Auth token validation tests
        validate_auth_token_github_success_test,
        validate_auth_token_unknown_format_test,
        validate_auth_token_none_test,
        validate_auth_token_empty_test,
        validate_auth_token_type_safety_test,
        validate_auth_token_gitlab_success_test,
        validate_auth_token_github_app_success_test,
        validate_auth_token_github_pat_success_test)
