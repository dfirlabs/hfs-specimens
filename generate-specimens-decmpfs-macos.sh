#!/bin/bash
#
# Script to generate HFS+ test files with a com.apple.decmpfs extended
# attribute on files that are not marked compressed (UF_COMPRESSED is not
# set), which Mac OS reads as their data fork
# Requires Mac OS

source ./shared_macos.sh

assert_availability_binary hdiutil
assert_availability_binary sw_vers
assert_availability_binary xattr

MACOS_VERSION=$(sw_vers -productVersion)

SPECIMENS_PATH="specimens/${MACOS_VERSION}"

mkdir -p "${SPECIMENS_PATH}"

set -e

IMAGE_FILE="${SPECIMENS_PATH}/hfsplus_decmpfs_not_compressed"

if test -f "${IMAGE_FILE}.dmg"
then
    echo "Specimen: ${IMAGE_FILE}.dmg already exists."

    exit ${EXIT_FAILURE}
fi

echo "Creating: case-insensitive HFS+; with decmpfs attributes on files not marked compressed"
hdiutil create -fs 'HFS+' -size "4M" -type UDIF -volname TestVolume "${IMAGE_FILE}"

hdiutil attach "${IMAGE_FILE}.dmg"

MOUNT_POINT="/Volumes/TestVolume"

# A decmpfs header of type 3 (data in the attribute) for 5 bytes, "hello"
DECMPFS_HEADER="66706d630300000005000000000000ff68656c6c6f"

# Create an empty file with a decmpfs attribute: Mac OS reads it as empty
touch "${MOUNT_POINT}/empty_with_decmpfs"
xattr -wx com.apple.decmpfs "${DECMPFS_HEADER}" "${MOUNT_POINT}/empty_with_decmpfs"

# Create a file with data and a decmpfs attribute: Mac OS reads its data fork
echo "plain data" > "${MOUNT_POINT}/data_with_decmpfs"
xattr -wx com.apple.decmpfs "${DECMPFS_HEADER}" "${MOUNT_POINT}/data_with_decmpfs"

detach_image "${IMAGE_FILE}.dmg"

exit ${EXIT_SUCCESS}
