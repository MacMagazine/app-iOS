#!/bin/bash

# ci_pre_xcodebuild.sh
# Runs before every Xcode Cloud xcodebuild action.
# Sets the build number (4th component of CURRENT_PROJECT_VERSION) to CI_BUILD_NUMBER.

set -e

if [ -z "$CI_BUILD_NUMBER" ]; then
    echo "CI_BUILD_NUMBER is not set, leaving the build number untouched"
    exit 0
fi

cd "$CI_PRIMARY_REPOSITORY_PATH"

echo "=== Pre-xcodebuild: Setting build number to $CI_BUILD_NUMBER ==="
./Support/Scripts/updateBuildVersion.sh --build "$CI_BUILD_NUMBER"
