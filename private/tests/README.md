# Git Tools Test Suite

Comprehensive test coverage for the git_tools Bazel module, including validation, implementation, integration, and edge case testing.

## Test Organization

```
private/tests/
├── BUILD.bazel                    # Test suite configuration
├── providers_test.bzl             # Provider creation and validation tests
├── validation_test.bzl            # Comprehensive validation function tests
├── implementation_test.bzl        # Implementation function tests
├── defs_logic_test.bzl           # Public API logic tests
├── integration_test.bzl           # Integration and workflow tests
├── error_handling_test.bzl        # Error conditions and edge cases
└── README.md                      # This documentation
```

## Test Coverage

### Total Test Count: **91 Tests**

The test suite provides comprehensive coverage across:

1. **Validation Functions (47 tests)**
   - URL validation for all supported protocols
   - SHA validation (strict 40-character hexadecimal requirement)
   - Parameter validation with type safety
   - Edge cases and boundary conditions
   - Authentication token validation

2. **Provider Functions (7 tests)**
   - Provider creation and immutability
   - Type safety and data integrity
   - Error handling and validation

3. **Implementation Functions (10 tests)**
   - Target creation logic
   - Command generation
   - Environment variable handling
   - Error propagation

4. **Public API Logic (6 tests)**
   - Reference resolution
   - Command building
   - URL classification
   - Archive path logic
   - Sparse checkout commands

5. **Integration Tests (10 tests)**
   - Parameter interaction scenarios
   - Workflow validation
   - Command optimization
   - Protocol handling consistency

6. **Error Handling Tests (10 tests)**
   - Multiple validation errors
   - Boundary conditions
   - Type coercion edge cases
   - Error message quality
   - Case sensitivity

7. **Load Test (1 test)**
   - Module loading verification

## Key Testing Features

### 1. **Comprehensive Edge Case Coverage**

- **Type Safety**: Tests for all parameter types, ensuring proper type validation
- **Boundary Conditions**: Tests minimum/maximum values, empty strings, null values
- **Protocol Support**: Full coverage of HTTPS, HTTP, SSH, Git protocols
- **SHA Validation**: Exhaustive testing of 40-character commit SHA requirements

### 2. **Advanced Validation Testing**

```starlark
# Example: Comprehensive URL protocol testing
test_cases = [
    ("https://github.com/example/repo.git", True),   # Standard HTTPS
    ("git@github.com:example/repo.git", True),       # SSH format
    ("ssh://git@server.com/repo.git", True),         # SSH protocol
    ("git://github.com/example/repo.git", True),     # Git protocol
    ("ftp://invalid.com/repo.git", False),           # Unsupported protocol
]
```

### 3. **Integration Scenarios**

- **Parameter Interactions**: How depth, sparse paths, and chart_path work together
- **Command Generation**: Verification of complex command building logic
- **Error Propagation**: How validation errors bubble up through the system
- **Workflow Consistency**: End-to-end parameter handling

### 4. **Error Handling Quality**

- **Multiple Error Collection**: Tests that multiple validation errors are properly collected
- **Message Quality**: Ensures error messages are descriptive and helpful
- **Type Safety**: Comprehensive testing of type coercion and validation
- **Boundary Testing**: Edge cases for all numeric and string parameters

## Test Categories in Detail

### Validation Tests (`validation_test.bzl`)

**URL Validation (10 tests)**
- HTTPS/HTTP protocols with security warnings
- SSH protocols (both `git@` and `ssh://` formats)
- Git protocol support
- Invalid protocol detection
- Type safety and empty value handling

**Reference Validation (12 tests)**
- **SHA Validation**:
  - 40-character length requirement
  - Strict hexadecimal character validation
  - Rejection of non-SHA inputs (branches, tags)
- Comprehensive error handling for invalid SHA formats
- Type safety and empty input checks

**Parameter Validation (25 tests)**
- Clone depth (boundaries, warnings, type safety)
- Sparse paths (relative vs absolute, empty values, type checking)
- Archive formats (supported formats, case sensitivity)
- Auth tokens (GitHub/GitLab formats, warnings, type safety)

### Implementation Tests (`implementation_test.bzl`)

**Target Creation (6 tests)**
- Basic clone target generation
- Complex parameter combinations
- Environment variable handling
- Error condition testing

**Command Generation (4 tests)**
- Clone directory logic
- Command building with various options
- Submodule and sparse checkout handling

### Public API Logic Tests (`defs_logic_test.bzl`)

**Reference Resolution (1 test)**
- Mutual exclusivity validation
- Priority handling (commit > tag > branch > ref > HEAD)
- Error detection for invalid combinations

**Command Building (5 tests)**
- Clone command construction
- URL classification (SSH vs HTTPS)
- Archive path resolution
- Sparse checkout commands
- Commit checkout handling

### Integration Tests (`integration_test.bzl`)

**Workflow Validation (10 tests)**
- Parameter interaction edge cases
- URL protocol consistency
- Command optimization logic
- Archive creation priorities
- End-to-end validation

### Error Handling Tests (`error_handling_test.bzl`)

**Comprehensive Edge Cases (10 tests)**
- Multiple simultaneous validation errors
- Boundary conditions for all parameters
- Type coercion and safety
- Error message quality and specificity
- Case sensitivity requirements

## Running Tests

### Run All Tests
```bash
cd /workspace/tools/git_tools
bazelisk test //private/tests:all_tests
```

### Run Specific Test Suites
```bash
# Validation tests only
bazelisk test //private/tests:validation_tests

# Integration tests only
bazelisk test //private/tests:integration_tests

# Error handling tests only
bazelisk test //private/tests:error_handling_tests
```

### Test Output Options
```bash
# Summary output
bazelisk test //private/tests:all_tests --test_output=summary

# Detailed output for failures
bazelisk test //private/tests:all_tests --test_output=errors

# All output
bazelisk test //private/tests:all_tests --test_output=all
```

## Test Philosophy

### Functional Programming Principles
- **Pure Functions**: All validation and utility functions are pure
- **Immutable Data**: Tests verify tuple usage over lists for immutability
- **No Side Effects**: Validation logic tested in isolation

### Starlark Compatibility
- **String Iteration**: Uses index-based iteration (`for i in range(len(string))`)
- **Type Safety**: Proper type checking without `isinstance()`
- **Error Handling**: Graceful handling of type mismatches

### Test Quality Standards
- **Clear Naming**: Test names indicate scenario and expected outcome
- **Good Documentation**: Each test has descriptive docstrings
- **Comprehensive Coverage**: Edge cases and boundary conditions included
- **Maintainable Structure**: Organized by functionality and complexity

## Coverage Improvements Made

### Original Coverage Gaps
1. **Limited validation edge cases** → Added 28+ new validation tests
2. **No public API testing** → Added comprehensive repository rule tests
3. **Missing error scenarios** → Added 10 error handling tests
4. **No integration testing** → Added 10 integration workflow tests
5. **Basic type checking** → Added comprehensive type safety tests

### New Test Coverage
- **47 validation tests** (was 18)
- **6 public API logic tests** (was 0)
- **10 integration tests** (was 0)
- **10 error handling tests** (was 0)
- **Total: 91 tests** (was 36)

## Contributing to Tests

When adding new features or fixing bugs:

1. **Add validation tests** for any new parameters or validation logic
2. **Add integration tests** for complex parameter interactions
3. **Add error handling tests** for new error conditions
4. **Update documentation** to reflect test coverage changes
5. **Follow naming conventions**: `_function_scenario_expectation_test_impl`

## Debugging Test Failures

### Common Issues
- **Starlark compatibility**: Use index-based string iteration
- **Type safety**: Check for proper type validation in tests
- **Error messages**: Verify exact error message strings in assertions
- **Immutability**: Ensure tuples are used instead of lists where required

### Debug Techniques
```starlark
# Use print statements for debugging (remove before commit)
print("Debug value:", actual_value)

# Test error messages by examining the actual result
result = validate_function(input)
print("Error:", result.error)
```
