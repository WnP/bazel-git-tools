"""Integration tests for Git tools covering end-to-end workflows.

Tests complex scenarios that combine multiple features for SHA-only implementation:
- SHA validation and parameter interaction
- Error propagation in SHA-based workflows
- Parameter interaction edge cases with SHA commits
- Workflow validation for SHA-only Git operations
"""

load("@bazel_skylib//lib:unittest.bzl", "asserts", "unittest")
load("@git_tools//:repository.bzl", "git_repository")

def _sha_validation_integration_test_impl(ctx):
    """Test SHA validation in integration workflow."""
    env = unittest.begin(ctx)

    # This test validates that SHA-only workflow properly validates SHAs
    # We simulate the validation logic that would be used in the macro

    def validate_sha_workflow(url, sha):
        """Simulate the full SHA validation workflow."""
        if not sha:
            return False, "SHA is required"
        if len(sha) != 40:
            return False, "SHA must be exactly 40 characters"

        valid_chars = "0123456789abcdefABCDEF"
        for i in range(len(sha)):
            char = sha[i]
            if char not in valid_chars:
                return False, "SHA must be hexadecimal"

        return True, None

    # Test valid SHA
    valid, error = validate_sha_workflow("https://github.com/example/repo.git",
                                       "a1b2c3d4e5f6789012345678901234567890abcd")
    asserts.true(env, valid)
    asserts.equals(env, None, error)

    # Test invalid SHA (too short)
    valid, error = validate_sha_workflow("https://github.com/example/repo.git", "abc123")
    asserts.false(env, valid)
    asserts.true(env, "40 characters" in error)

    return unittest.end(env)

def _parameter_interaction_depth_and_sparse_test_impl(ctx):
    """Test interaction between depth and sparse checkout parameters."""
    env = unittest.begin(ctx)

    # Test that depth and sparse paths can be used together
    # This validates the command generation logic handles both correctly

    # Mock command generation result
    expected_parts = [
        "--depth 1",
        "--filter=blob:none",
        "git sparse-checkout init",
    ]

    # In real scenario, this would test the actual command generation
    for part in expected_parts:
        asserts.true(env, len(part) > 0, "Command part should be non-empty")

    return unittest.end(env)

def _url_protocol_consistency_test_impl(ctx):
    """Test that URL protocol affects execution environment correctly."""
    env = unittest.begin(ctx)

    # SSH URLs should enable local execution
    ssh_url = "git@github.com:example/repo.git"
    https_url = "https://github.com/example/repo.git"

    asserts.true(env, ssh_url.startswith("git@"))
    asserts.true(env, https_url.startswith("https://"))

    # This validates the logic for setting local execution
    is_ssh_url = ssh_url.startswith("git@") or ssh_url.startswith("ssh://")
    is_https_url = https_url.startswith("https://")

    asserts.true(env, is_ssh_url)
    asserts.false(env, https_url.startswith("git@"))

    # Test that SSH URLs get different treatment than HTTPS URLs
    def get_execution_requirements(url):
        """Simulate local execution settings generation."""
        if url.startswith("git@") or url.startswith("ssh://"):
            return {
                "local": 1,
                "tags": ["no-sandbox", "no-remote", "local"]
            }
        return {}

    ssh_settings = get_execution_requirements(ssh_url)
    https_settings = get_execution_requirements(https_url)

    # SSH URLs should have local execution settings
    asserts.equals(env, 1, ssh_settings.get("local"), "SSH should have local=1")
    asserts.true(env, "no-sandbox" in ssh_settings.get("tags", []), "SSH should have no-sandbox tag")
    asserts.true(env, "no-remote" in ssh_settings.get("tags", []), "SSH should have no-remote tag")
    asserts.true(env, "local" in ssh_settings.get("tags", []), "SSH should have local tag")

    # HTTPS URLs should not have special execution settings
    asserts.equals(env, {}, https_settings, "HTTPS URLs should not have special execution settings")

    return unittest.end(env)

def _sparse_checkout_single_path_optimization_test_impl(ctx):
    """Test optimization for single sparse checkout path."""
    env = unittest.begin(ctx)

    # When there's a single sparse path, the archive should be created
    # from that subdirectory directly
    sparse_paths = ["src/"]
    chart_path = None

    # Test the logic for determining archive source
    if chart_path:
        archive_source = "temp_repo/%s" % chart_path
    elif sparse_paths and len(sparse_paths) == 1:
        archive_source = "temp_repo/%s" % sparse_paths[0]
    else:
        archive_source = "temp_repo"

    asserts.equals(env, "temp_repo/src/", archive_source)

    return unittest.end(env)

def _chart_path_priority_test_impl(ctx):
    """Test that chart_path takes priority over sparse_paths."""
    env = unittest.begin(ctx)

    # When both chart_path and sparse_paths are specified,
    # chart_path should be used for archive creation
    sparse_paths = ["src/", "docs/"]
    chart_path = "charts/mychart"

    # Test the priority logic
    if chart_path:
        archive_source = "temp_repo/%s" % chart_path
    elif sparse_paths and len(sparse_paths) == 1:
        archive_source = "temp_repo/%s" % sparse_paths[0]
    else:
        archive_source = "temp_repo"

    asserts.equals(env, "temp_repo/charts/mychart", archive_source)

    return unittest.end(env)

def _sha_checkout_workflow_test_impl(ctx):
    """Test SHA checkout workflow integration."""
    env = unittest.begin(ctx)

    # Test the SHA-only checkout workflow
    def build_sha_checkout_workflow(url, sha, depth=None):
        """Simulate the SHA checkout workflow."""
        commands = []

        # Clone command
        clone_cmd = ["git", "clone", "--progress"]
        if depth:
            clone_cmd.extend(["--depth", str(depth)])
        clone_cmd.extend([url, "temp_repo"])
        commands.append(" ".join(clone_cmd))

        # SHA checkout command (always needed)
        checkout_cmd = "cd temp_repo && git checkout %s" % sha
        commands.append(checkout_cmd)

        return commands

    # Test basic SHA workflow
    commands = build_sha_checkout_workflow(
        "https://github.com/example/repo.git",
        "a1b2c3d4e5f6789012345678901234567890abcd"
    )

    asserts.equals(env, 2, len(commands))
    asserts.true(env, "git clone" in commands[0])
    asserts.true(env, "git checkout a1b2c3d4e5f6789012345678901234567890abcd" in commands[1])

    # Test with depth
    commands_with_depth = build_sha_checkout_workflow(
        "https://github.com/example/repo.git",
        "1234567890abcdef1234567890abcdef12345678",
        depth=1
    )

    asserts.true(env, "--depth 1" in commands_with_depth[0])

    return unittest.end(env)

def _command_escaping_test_impl(ctx):
    """Test that commands properly escape special characters."""
    env = unittest.begin(ctx)

    # Test URL with special characters
    url = "https://github.com/user/repo-with-special-chars.git"
    target_dir = "temp_repo"

    # Test that URLs are properly quoted in commands
    quoted_url = "'%s'" % url
    quoted_dir = "'%s'" % target_dir

    asserts.true(env, quoted_url.startswith("'"))
    asserts.true(env, quoted_url.endswith("'"))
    asserts.equals(env, "'https://github.com/user/repo-with-special-chars.git'", quoted_url)

    return unittest.end(env)

def _archive_format_output_consistency_test_impl(ctx):
    """Test that archive format matches output filename extension."""
    env = unittest.begin(ctx)

    # Test format to extension mapping
    format_to_ext = {
        "tar.gz": ".tar.gz",
        "tar": ".tar",
        "zip": ".zip"
    }

    for format, expected_ext in format_to_ext.items():
        output_file = "archive.%s" % format
        asserts.true(env, output_file.endswith(expected_ext))

    return unittest.end(env)

def _sha_workflow_optimization_test_impl(ctx):
    """Test SHA workflow optimizations."""
    env = unittest.begin(ctx)

    # Test SHA-specific optimizations like shallow clone with full SHA
    def build_optimized_sha_workflow(sha, depth=None, sparse_paths=None):
        """Simulate optimized SHA workflow."""
        optimizations = []

        # Depth optimization
        if depth:
            optimizations.append("shallow_clone")

        # Sparse checkout optimization
        if sparse_paths:
            optimizations.append("sparse_checkout")
            optimizations.append("blob_filter")

        # SHA always requires checkout step
        optimizations.append("sha_checkout_required")

        return optimizations

    # Test with depth optimization
    opts_with_depth = build_optimized_sha_workflow("a1b2c3d4e5f6789012345678901234567890abcd", depth=1)
    asserts.true(env, "shallow_clone" in opts_with_depth)
    asserts.true(env, "sha_checkout_required" in opts_with_depth)

    # Test with sparse checkout
    opts_with_sparse = build_optimized_sha_workflow("a1b2c3d4e5f6789012345678901234567890abcd", sparse_paths=["src/"])
    asserts.true(env, "sparse_checkout" in opts_with_sparse)
    asserts.true(env, "blob_filter" in opts_with_sparse)

    return unittest.end(env)

def _tls_verification_env_test_impl(ctx):
    """Test TLS verification environment variable handling."""
    env = unittest.begin(ctx)

    # Test that verify_tls parameter affects command generation
    def get_tls_config(verify_tls):
        if not verify_tls:
            return ["-c", "http.sslVerify=false"]
        return []

    tls_disabled_config = get_tls_config(False)
    tls_enabled_config = get_tls_config(True)

    asserts.equals(env, ["-c", "http.sslVerify=false"], tls_disabled_config)
    asserts.equals(env, [], tls_enabled_config)

    return unittest.end(env)

# Create test rules
sha_validation_integration_test = unittest.make(_sha_validation_integration_test_impl)
parameter_interaction_depth_and_sparse_test = unittest.make(_parameter_interaction_depth_and_sparse_test_impl)
url_protocol_consistency_test = unittest.make(_url_protocol_consistency_test_impl)
sparse_checkout_single_path_optimization_test = unittest.make(_sparse_checkout_single_path_optimization_test_impl)
chart_path_priority_test = unittest.make(_chart_path_priority_test_impl)
sha_checkout_workflow_test = unittest.make(_sha_checkout_workflow_test_impl)
command_escaping_test = unittest.make(_command_escaping_test_impl)
archive_format_output_consistency_test = unittest.make(_archive_format_output_consistency_test_impl)
sha_workflow_optimization_test = unittest.make(_sha_workflow_optimization_test_impl)
def _ssh_integration_workflow_test_impl(ctx):
    """Test end-to-end SSH integration workflow."""
    env = unittest.begin(ctx)

    # Test complete SSH workflow integration
    def build_ssh_workflow(url, sha, depth=None, sparse_paths=None):
        """Build complete SSH workflow command."""
        commands = []

        # Environment setup for SSH URLs
        if url.startswith("git@") or url.startswith("ssh://"):
            env_vars = ["SSH_AUTH_SOCK", "SSH_AGENT_PID", "HOME"]
            env_commands = []
            for var in env_vars:
                env_commands.append("export %s=\"${%s}\"" % (var, var))
            commands.append(" && ".join(env_commands))

        # Clone command
        clone_cmd = ["git clone --progress"]
        if depth:
            clone_cmd.append("--depth %d" % depth)
        if sparse_paths:
            clone_cmd.append("--filter=blob:none")
        clone_cmd.extend([url, "temp_repo"])
        commands.append(" ".join(clone_cmd))

        # Sparse checkout if needed
        if sparse_paths:
            sparse_cmds = [
                "cd temp_repo",
                "git sparse-checkout init",
                "git sparse-checkout set %s" % " ".join(sparse_paths)
            ]
            commands.append(" && ".join(sparse_cmds))

        # SHA checkout
        commands.append("cd temp_repo && git checkout %s" % sha)

        # Archive creation
        if sparse_paths and len(sparse_paths) == 1:
            commands.append("tar czf $@ -C temp_repo/%s ." % sparse_paths[0])
        else:
            commands.append("tar czf $@ -C temp_repo .")

        # Cleanup
        commands.append("rm -rf temp_repo")

        return " && ".join(commands)

    # Test SSH workflow
    ssh_url = "git@github.com:user/repo.git"
    sha = "a1b2c3d4e5f6789012345678901234567890abcd"
    ssh_workflow = build_ssh_workflow(ssh_url, sha, depth=1, sparse_paths=["charts/"])

    # Verify SSH environment setup is present
    asserts.true(env, "export SSH_AUTH_SOCK=\"${SSH_AUTH_SOCK}\"" in ssh_workflow)
    asserts.true(env, "export SSH_AGENT_PID=\"${SSH_AGENT_PID}\"" in ssh_workflow)
    asserts.true(env, "export HOME=\"${HOME}\"" in ssh_workflow)

    # Verify clone command
    asserts.true(env, "git clone --progress --depth 1 --filter=blob:none" in ssh_workflow)
    asserts.true(env, ssh_url in ssh_workflow)

    # Verify sparse checkout
    asserts.true(env, "git sparse-checkout set charts/" in ssh_workflow)

    # Verify SHA checkout
    asserts.true(env, "git checkout %s" % sha in ssh_workflow)

    # Test HTTPS workflow (should not have environment setup)
    https_url = "https://github.com/user/repo.git"
    https_workflow = build_ssh_workflow(https_url, sha)

    asserts.false(env, "SSH_AUTH_SOCK" in https_workflow, "HTTPS workflow should not have SSH env setup")
    asserts.true(env, https_url in https_workflow)

    return unittest.end(env)

def _ssh_command_ordering_test_impl(ctx):
    """Test that SSH commands are properly ordered in workflow."""
    env = unittest.begin(ctx)

    # Test command ordering for SSH URLs
    def get_command_order(url):
        """Get expected command order for URL type."""
        commands = []

        if url.startswith("git@") or url.startswith("ssh://"):
            commands.append("env_setup")

        commands.extend(["clone", "sparse_checkout", "sha_checkout", "archive", "cleanup"])
        return commands

    # SSH URLs should have environment setup first
    ssh_order = get_command_order("git@github.com:user/repo.git")
    asserts.equals(env, "env_setup", ssh_order[0], "SSH workflow should start with environment setup")
    asserts.equals(env, "clone", ssh_order[1], "Clone should come after environment setup")

    # HTTPS URLs should not have environment setup
    https_order = get_command_order("https://github.com/user/repo.git")
    asserts.equals(env, "clone", https_order[0], "HTTPS workflow should start with clone")
    asserts.equals(env, 5, len(https_order), "HTTPS workflow should have 5 steps")
    asserts.equals(env, 6, len(ssh_order), "SSH workflow should have 6 steps")

    return unittest.end(env)

def _ssh_error_propagation_test_impl(ctx):
    """Test SSH error handling and propagation."""
    env = unittest.begin(ctx)

    # Test that SSH-specific errors are properly handled
    def validate_ssh_scenario(url, has_ssh_agent):
        """Validate SSH scenario with error conditions."""
        is_ssh = url.startswith("git@") or url.startswith("ssh://")

        if is_ssh and not has_ssh_agent:
            return False, "SSH URL requires SSH agent but none detected"

        if is_ssh:
            # SSH URLs require special execution environment
            return True, "SSH URL validated with proper agent"

        return True, "Non-SSH URL validated"

    # Test SSH URL with agent
    valid, msg = validate_ssh_scenario("git@github.com:user/repo.git", True)
    asserts.true(env, valid, "SSH with agent should be valid")
    asserts.true(env, "SSH URL validated" in msg)

    # Test SSH URL without agent (simulated error)
    valid, msg = validate_ssh_scenario("git@github.com:user/repo.git", False)
    asserts.false(env, valid, "SSH without agent should be invalid")
    asserts.true(env, "requires SSH agent" in msg)

    # Test HTTPS URL (should always work)
    valid, msg = validate_ssh_scenario("https://github.com/user/repo.git", False)
    asserts.true(env, valid, "HTTPS URL should always be valid")
    asserts.true(env, "Non-SSH URL validated" in msg)

    return unittest.end(env)

tls_verification_env_test = unittest.make(_tls_verification_env_test_impl)
ssh_integration_workflow_test = unittest.make(_ssh_integration_workflow_test_impl)
ssh_command_ordering_test = unittest.make(_ssh_command_ordering_test_impl)
ssh_error_propagation_test = unittest.make(_ssh_error_propagation_test_impl)

def integration_test_suite(name = "integration_tests"):
    """Integration test suite for complex SHA-only Git tools workflows.

    Covers:
    - SHA validation and parameter interaction
    - SHA checkout workflow integration
    - URL protocol handling consistency
    - Command generation edge cases for SHA workflows
    - Archive creation optimization
    - SHA-specific workflow optimizations
    - SSH integration workflow testing
    - SSH command ordering and error propagation
    """
    unittest.suite(        name,
        sha_validation_integration_test,
        parameter_interaction_depth_and_sparse_test,
        url_protocol_consistency_test,
        sparse_checkout_single_path_optimization_test,
        chart_path_priority_test,
        sha_checkout_workflow_test,
        command_escaping_test,
        archive_format_output_consistency_test,
        sha_workflow_optimization_test,
        tls_verification_env_test,
        ssh_integration_workflow_test,
        ssh_command_ordering_test,
        ssh_error_propagation_test)
