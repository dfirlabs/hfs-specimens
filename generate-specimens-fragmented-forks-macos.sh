#!/bin/bash
#
# Script to generate HFS+ test files with a resource fork and a data fork
# fragmented past the 8 extents a catalog record holds, so that the rest of
# each fork is in the extents overflow file
# Requires Mac OS

source ./shared_macos.sh

assert_availability_binary dd
assert_availability_binary hdiutil
assert_availability_binary seq
assert_availability_binary sw_vers

MACOS_VERSION=$(sw_vers -productVersion)

SPECIMENS_PATH="specimens/${MACOS_VERSION}"

mkdir -p "${SPECIMENS_PATH}"

set -e

IMAGE_FILE="${SPECIMENS_PATH}/hfsplus_fragmented_forks"

if test -f "${IMAGE_FILE}.dmg"
then
    echo "Specimen: ${IMAGE_FILE}.dmg already exists."

    exit ${EXIT_FAILURE}
fi

echo "Creating: case-insensitive HFS+; with fragmented forks"
hdiutil create -fs 'HFS+' -size "8M" -type UDIF -volname TestVolume "${IMAGE_FILE}"

hdiutil attach "${IMAGE_FILE}.dmg"

MOUNT_POINT="/Volumes/TestVolume"

# Fill the volume with 8 KiB files, then remove every other one, so that the
# free space is in many small pieces
mkdir "${MOUNT_POINT}/fill"

NUMBER_OF_FILES=0

while test ${NUMBER_OF_FILES} -lt 5000 && dd if=/dev/zero of="${MOUNT_POINT}/fill/${NUMBER_OF_FILES}" bs=8192 count=1 2> /dev/null
do
    NUMBER_OF_FILES=$(( NUMBER_OF_FILES + 1 ))
done

for (( NUMBER=0; NUMBER < NUMBER_OF_FILES; NUMBER+=2 ))
do
    rm "${MOUNT_POINT}/fill/${NUMBER}"
done

# Create a file whose data fork and resource fork each take more than 8
# extents; their content is numbered lines, so a misplaced block shows
seq -f "data fork line %08g" 0 15999 | head -c 307205 > "${MOUNT_POINT}/fragmented"
seq -f "resource fork line %08g" 0 10999 | head -c 204809 > "${MOUNT_POINT}/fragmented/..namedfork/rsrc"

detach_image "${IMAGE_FILE}.dmg"

exit ${EXIT_SUCCESS}
