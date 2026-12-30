#!/bin/bash

# ci_post_clone.sh
# Runs after Xcode Cloud clones the repository

set -e

if [ -n "$FIREBASE_API_KEY" ]; then
    echo "=== Post-clone: Generating GoogleService-Info.plist from Xcode Cloud secrets ==="
    "$CI_PRIMARY_REPOSITORY_PATH/Support/Scripts/generate-firebase-config.sh"
else
    echo "=== Post-clone: FIREBASE_API_KEY not set, using the placeholder GoogleService-Info.plist ==="
    "$CI_PRIMARY_REPOSITORY_PATH/Support/Scripts/setup-firebase.sh"
fi

echo "=== Post-clone: Resolving packages with plugin validation disabled ==="

cd "$CI_PRIMARY_REPOSITORY_PATH/MacMagazine"

# Resolve package dependencies while skipping plugin validation
xcodebuild -resolvePackageDependencies \
    -project MacMagazine.xcodeproj \
    -scheme MacMagazine \
    -skipPackagePluginValidation \
    -skipMacroValidation

echo "=== Package resolution completed ==="
