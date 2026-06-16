#!/usr/bin/env bats
export BATS_LIB_PATH=${BATS_LIB_PATH:-"/usr/lib"}
bats_load_library bats-support
bats_load_library bats-assert

setup() {
  TMP=$(mktemp -d)
  cd "$TMP"
  git init -b main >/dev/null
  git config user.name "Test"
  git config user.email "test@example.com"
  touch README && git add README && git commit -m "initial" >/dev/null

  SOURCE="../../../../..$(pwd)" # Workaround for "GITHUB_WORKSPACE" prefix in script
}

teardown() {
  rm -rf "$TMP"
}

run_entry() {
  bash "$BATS_TEST_DIRNAME/../entrypoint.sh"
}

@test "TAG_FROM_BRANCH: tags from a merge-commit message" {
  # Arrange
  export SOURCE="$SOURCE"
  export DRY_RUN="true"
  export WITH_V="true"
  export TAG_FROM_BRANCH="true"
  git commit -m "Merge pull request #1 from interchecks/release/2.5.0" --allow-empty >/dev/null

  # Act
  run run_entry

  # Assert
  assert_success
  assert_line "Bumping tag v0.0.0 - New tag v2.5.0"
}

@test "TAG_FROM_BRANCH: tags from a squash-merge commit message" {
  # Arrange
  export SOURCE="$SOURCE"
  export DRY_RUN="true"
  export WITH_V="true"
  export TAG_FROM_BRANCH="true"
  git commit -m "release/2.5.0 (#1)" --allow-empty >/dev/null

  # Act
  run run_entry

  # Assert
  assert_success
  assert_line "Bumping tag v0.0.0 - New tag v2.5.0"
}

@test "TAG_FROM_BRANCH: falls back to the current branch name" {
  # Arrange
  export SOURCE="$SOURCE"
  export DRY_RUN="true"
  export WITH_V="true"
  export TAG_FROM_BRANCH="true"
  git checkout -b release/3.0.0 >/dev/null 2>&1
  git commit -m "some unrelated work" --allow-empty >/dev/null

  # Act
  run run_entry

  # Assert
  assert_success
  assert_line "Bumping tag v0.0.0 - New tag v3.0.0"
}

@test "TAG_FROM_BRANCH: respects an existing prefixed tag as the base" {
  # Arrange
  export SOURCE="$SOURCE"
  export DRY_RUN="true"
  export WITH_V="true"
  export TAG_FROM_BRANCH="true"
  git tag "v1.0.0" >/dev/null
  git commit -m "Merge pull request #2 from interchecks/release/1.0.1" --allow-empty >/dev/null

  # Act
  run run_entry

  # Assert
  assert_success
  assert_line "Bumping tag v1.0.0 - New tag v1.0.1"
}

@test "TAG_FROM_BRANCH: fails loudly when no version can be recovered" {
  # Arrange
  export SOURCE="$SOURCE"
  export DRY_RUN="true"
  export WITH_V="true"
  export TAG_FROM_BRANCH="true"
  git commit -m "a rebased commit with no branch name" --allow-empty >/dev/null

  # Act
  run run_entry

  # Assert
  assert_failure
  assert_line --partial "no version matching"
}

@test "TAG_FROM_BRANCH: honours a custom BRANCH_VERSION_REGEX" {
  # Arrange
  export SOURCE="$SOURCE"
  export DRY_RUN="true"
  export WITH_V="true"
  export TAG_FROM_BRANCH="true"
  export BRANCH_VERSION_REGEX='rel-([0-9]+\.[0-9]+\.[0-9]+)'
  git commit -m "Merge pull request #3 from interchecks/rel-4.1.0" --allow-empty >/dev/null

  # Act
  run run_entry

  # Assert
  assert_success
  assert_line "Bumping tag v0.0.0 - New tag v4.1.0"
}
