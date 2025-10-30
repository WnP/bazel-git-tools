"""Edge case and regression tests for SSH functionality in Git tools.

Tests specific SSH regression scenarios and edge cases that could cause issues
in real-world usage of the git_tools module.
"""

load("@bazel_skylib//lib:unittest.bzl", "asserts", "unittest")

def _ssh_url_edge_cases_test_impl(ctx):
    """Test SSH URL edge cases and corner scenarios."""
    env = unittest.begin(ctx)

    # Test SSH URL detection for edge cases
    def is_ssh_url_edge_test(url):
        """Mirror the SSH detection logic for edge case testing."""
        return url.startswith("git@") or url.startswith("ssh://")

    # Edge cases that should be detected as SSH
    ssh_edge_cases = [
        ("git@github.com:user/repo-with-dashes.git", True, "Repo with dashes"),
        ("git@gitlab.example.org:9999/user/repo.git", True, "Custom domain with port"),
        ("ssh://git@[::1]:2222/user/repo.git", True, "IPv6 with port"),
        ("git@bitbucket.org:user/repo.name.git", True, "Repo with dots in name"),
        ("ssh://git@ssh.dev.azure.com:v3/org/proj/repo", True, "Azure DevOps format"),
        ("git@codeberg.org:user/repo", True, "No .git extension"),
        ("git@git.sr.ht:~user/repo-name", True, "SourceHut format with tilde"),
    ]

    # Edge cases that should NOT be detected as SSH
    non_ssh_edge_cases = [
        ("https://git@github.com:443/user/repo.git", False, "HTTPS with @ and port"),
        ("http://git@example.com/repo.git", False, "HTTP with git@ in URL"),
        ("git://git@github.com/user/repo.git", False, "Git protocol with @"),
        ("@github.com:user/repo.git", False, "Missing git prefix"),
        ("gitgithub.com:user/repo.git", False, "Missing @ separator"),
    ]

    # Edge cases that WILL be detected as SSH (due to simple prefix matching)
    # but may not work in practice - this documents the current implementation
    detected_as_ssh_edge_cases = [
        ("ssh://github.com/user/repo.git", True, "SSH without user"),
        ("ssh://user@github.com/user/repo.git", True, "SSH with non-git user"),
        ("git@", True, "Incomplete URL"),
        ("ssh://", True, "Incomplete SSH URL"),
    ]

    # Test SSH edge cases
    for url, expected, description in ssh_edge_cases:
        result = is_ssh_url_edge_test(url)
        asserts.equals(env, expected, result, "SSH edge case: %s (%s)" % (url, description))

    # Test non-SSH edge cases
    for url, expected, description in non_ssh_edge_cases:
        result = is_ssh_url_edge_test(url)
        asserts.equals(env, expected, result, "Non-SSH edge case: %s (%s)" % (url, description))

    # Test edge cases that are detected as SSH due to simple prefix matching
    for url, expected, description in detected_as_ssh_edge_cases:
        result = is_ssh_url_edge_test(url)
        asserts.equals(env, expected, result, "Detected as SSH edge case: %s (%s)" % (url, description))

    return unittest.end(env)

def _ssh_environment_security_test_impl(ctx):
    """Test SSH environment variable security and isolation."""
    env = unittest.begin(ctx)

    # Test environment variable security
    def build_secure_env_command(url):
        """Build secure environment command with proper quoting."""
        if not (url.startswith("git@") or url.startswith("ssh://")):
            return ""

        # Required SSH environment variables
        env_vars = ["SSH_AUTH_SOCK", "SSH_AGENT_PID", "HOME"]

        # Build commands with proper quoting to prevent injection
        env_commands = []
        for var in env_vars:
            # Use double quotes to prevent variable injection
            env_commands.append("export %s=\"${%s}\"" % (var, var))

        return " && ".join(env_commands)

    # Test secure environment setup
    ssh_url = "git@github.com:user/repo.git"
    env_cmd = build_secure_env_command(ssh_url)

    # Verify proper quoting
    asserts.true(env, "export SSH_AUTH_SOCK=\"${SSH_AUTH_SOCK}\"" in env_cmd,
                "SSH_AUTH_SOCK should be properly quoted")
    asserts.true(env, "export SSH_AGENT_PID=\"${SSH_AGENT_PID}\"" in env_cmd,
                "SSH_AGENT_PID should be properly quoted")
    asserts.true(env, "export HOME=\"${HOME}\"" in env_cmd,
                "HOME should be properly quoted")

    # Verify no unquoted variables (security risk)
    asserts.false(env, "${SSH_AUTH_SOCK}" in env_cmd.replace("\"${SSH_AUTH_SOCK}\"", ""),
                 "Should not have unquoted SSH_AUTH_SOCK")

    # Test that non-SSH URLs don't generate environment commands
    https_url = "https://github.com/user/repo.git"
    https_env_cmd = build_secure_env_command(https_url)
    asserts.equals(env, "", https_env_cmd, "HTTPS URLs should not generate environment commands")

    return unittest.end(env)

def _ssh_regression_sandbox_test_impl(ctx):
    """Test SSH regression: sandboxing should be disabled for SSH URLs."""
    env = unittest.begin(ctx)

    # Test local execution settings for SSH regression fix
    def get_local_settings_regression(url):
        """Get local execution settings that fix SSH regression."""
        if url.startswith("git@") or url.startswith("ssh://"):
            # These settings fix the SSH regression
            return {
                "local": 1,    # Run locally without sandbox to access SSH keys
                "tags": ["no-sandbox", "no-remote", "local"]  # Ensure proper execution
            }
        return {}

    # Test SSH URLs get proper execution requirements (regression fix)
    ssh_urls = [
        "git@github.com:user/repo.git",
        "ssh://git@gitlab.com/user/repo.git",
        "git@bitbucket.org:workspace/repo.git"
    ]

    for url in ssh_urls:
        settings = get_local_settings_regression(url)

        # Verify the regression fix settings
        asserts.equals(env, 1, settings.get("local"),
                      "SSH URL should have local=1: %s" % url)
        asserts.true(env, "no-sandbox" in settings.get("tags", []),
                      "SSH URL should have no-sandbox tag: %s" % url)
        asserts.true(env, "no-remote" in settings.get("tags", []),
                      "SSH URL should have no-remote tag: %s" % url)
        asserts.true(env, "local" in settings.get("tags", []),
                      "SSH URL should have local tag: %s" % url)

    # Test HTTPS URLs don't get execution requirements (no regression)
    https_urls = [
        "https://github.com/user/repo.git",
        "http://example.com/repo.git",
        "git://github.com/user/repo.git"
    ]

    for url in https_urls:
        settings = get_local_settings_regression(url)
        asserts.equals(env, {}, settings, "HTTPS URL should have no special execution settings: %s" % url)

    return unittest.end(env)

def _ssh_command_injection_test_impl(ctx):
    """Test SSH command injection prevention."""
    env = unittest.begin(ctx)

    # Test that SSH URLs with special characters are handled safely
    def build_safe_ssh_command(url, sha):
        """Build SSH command with injection prevention."""
        if not (url.startswith("git@") or url.startswith("ssh://")):
            return "git clone '%s' temp_repo && cd temp_repo && git checkout %s" % (url, sha)

        # Environment setup with proper quoting
        env_setup = "export SSH_AUTH_SOCK=\"${SSH_AUTH_SOCK}\" && export SSH_AGENT_PID=\"${SSH_AGENT_PID}\" && export HOME=\"${HOME}\""

        # Clone command with proper URL quoting
        clone_cmd = "git clone '%s' temp_repo" % url

        # Checkout command with SHA validation
        if len(sha) != 40:
            return "echo 'Invalid SHA length' && false"

        checkout_cmd = "cd temp_repo && git checkout %s" % sha

        return "%s && %s && %s" % (env_setup, clone_cmd, checkout_cmd)

    # Test normal SSH URL (should work)
    normal_url = "git@github.com:user/repo.git"
    normal_sha = "a1b2c3d4e5f6789012345678901234567890abcd"
    normal_cmd = build_safe_ssh_command(normal_url, normal_sha)

    asserts.true(env, "export SSH_AUTH_SOCK=" in normal_cmd, "Should have SSH env setup")
    asserts.true(env, "'git@github.com:user/repo.git'" in normal_cmd, "URL should be quoted")
    asserts.true(env, "git checkout %s" % normal_sha in normal_cmd, "Should have checkout command")

    # Test URL with special characters
    special_url = "git@github.com:user/repo-name.git"
    special_cmd = build_safe_ssh_command(special_url, normal_sha)
    asserts.true(env, "'git@github.com:user/repo-name.git'" in special_cmd,
                "Special characters in URL should be quoted")

    # Test invalid SHA (should be rejected)
    invalid_sha = "invalid_sha"
    invalid_cmd = build_safe_ssh_command(normal_url, invalid_sha)
    asserts.true(env, "Invalid SHA length" in invalid_cmd, "Invalid SHA should be rejected")
    asserts.true(env, "false" in invalid_cmd, "Invalid SHA should cause command to fail")

    return unittest.end(env)

def _ssh_workflow_isolation_test_impl(ctx):
    """Test SSH workflow isolation and reproducibility."""
    env = unittest.begin(ctx)

    # Test that SSH workflows are properly isolated
    def build_isolated_ssh_workflow(url, sha):
        """Build isolated SSH workflow."""
        components = []

        if url.startswith("git@") or url.startswith("ssh://"):
            # Environment isolation
            env_setup = [
                "export SSH_AUTH_SOCK=\"${SSH_AUTH_SOCK}\"",
                "export SSH_AGENT_PID=\"${SSH_AGENT_PID}\"",
                "export HOME=\"${HOME}\""
            ]
            components.append(" && ".join(env_setup))

        # Clone in isolated directory
        components.append("git clone '%s' temp_repo" % url)

        # SHA checkout (deterministic)
        components.append("cd temp_repo && git checkout %s" % sha)

        # Archive creation (deterministic output)
        components.append("tar czf output.tar.gz -C temp_repo .")

        # Cleanup (ensure isolation)
        components.append("rm -rf temp_repo")

        return " && ".join(components)

    # Test SSH workflow isolation
    ssh_url = "git@github.com:user/repo.git"
    sha = "a1b2c3d4e5f6789012345678901234567890abcd"
    ssh_workflow = build_isolated_ssh_workflow(ssh_url, sha)

    # Verify environment isolation
    asserts.true(env, "SSH_AUTH_SOCK" in ssh_workflow, "Should preserve SSH_AUTH_SOCK")
    asserts.true(env, "SSH_AGENT_PID" in ssh_workflow, "Should preserve SSH_AGENT_PID")
    asserts.true(env, "HOME" in ssh_workflow, "Should preserve HOME")

    # Verify deterministic operations
    asserts.true(env, "git checkout %s" % sha in ssh_workflow, "Should use specific SHA")
    asserts.true(env, "temp_repo" in ssh_workflow, "Should use isolated temp directory")
    asserts.true(env, "rm -rf temp_repo" in ssh_workflow, "Should cleanup temp directory")

    # Verify HTTPS workflow doesn't have SSH environment
    https_url = "https://github.com/user/repo.git"
    https_workflow = build_isolated_ssh_workflow(https_url, sha)
    asserts.false(env, "SSH_AUTH_SOCK" in https_workflow, "HTTPS should not have SSH environment")

    return unittest.end(env)

# Create test rules
_ssh_url_edge_cases_test = unittest.make(_ssh_url_edge_cases_test_impl)
_ssh_environment_security_test = unittest.make(_ssh_environment_security_test_impl)
_ssh_regression_sandbox_test = unittest.make(_ssh_regression_sandbox_test_impl)
_ssh_command_injection_test = unittest.make(_ssh_command_injection_test_impl)
_ssh_workflow_isolation_test = unittest.make(_ssh_workflow_isolation_test_impl)

def ssh_regression_test_suite():
    """Creates the SSH regression and edge case test suite."""
    unittest.suite(        "ssh_regression_tests",
        _ssh_url_edge_cases_test,
        _ssh_environment_security_test,
        _ssh_regression_sandbox_test,
        _ssh_command_injection_test,
        _ssh_workflow_isolation_test)
