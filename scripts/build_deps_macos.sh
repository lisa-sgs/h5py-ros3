#!/bin/sh
set -eu

if [ "$#" -ne 1 ]; then
  echo "Usage: $0 <install-prefix>" >&2
  exit 1
fi
: "${HDF5_VERSION:?HDF5_VERSION must be set}"
: "${MACOSX_DEPLOYMENT_TARGET:?MACOSX_DEPLOYMENT_TARGET must be set}"
export MACOSX_DEPLOYMENT_TARGET
ZLIB_VERSION="${ZLIB_VERSION:-1.3.1}"

mkdir -p "$1"
PREFIX="$(cd "$1" && pwd)"
ARCH="$(uname -m)"
JOBS="$(sysctl -n hw.ncpu)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
cd "$WORK"

echo "Building ROS3 dependencies for macOS $ARCH (target $MACOSX_DEPLOYMENT_TARGET) into $PREFIX"

cmake_install() {
  src="$1"
  shift
  cmake -S "$src" -B "$src/build" \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="$PREFIX" \
    -DCMAKE_PREFIX_PATH="$PREFIX" \
    -DCMAKE_INSTALL_NAME_DIR="$PREFIX/lib" \
    -DCMAKE_OSX_ARCHITECTURES="$ARCH" \
    -DCMAKE_OSX_DEPLOYMENT_TARGET="$MACOSX_DEPLOYMENT_TARGET" \
    -DBUILD_SHARED_LIBS=ON \
    -DBUILD_TESTING=OFF \
    "$@"
  cmake --build "$src/build" --parallel "$JOBS" --target install
}

curl -fsSL -o zlib.tar.gz \
  "https://github.com/madler/zlib/releases/download/v${ZLIB_VERSION}/zlib-${ZLIB_VERSION}.tar.gz"
mkdir zlib && tar xzf zlib.tar.gz --strip-components=1 -C zlib
cmake_install zlib

for repo in \
  awslabs/aws-c-common \
  awslabs/aws-checksums \
  awslabs/aws-c-cal \
  awslabs/aws-c-io \
  awslabs/aws-c-compression \
  awslabs/aws-c-http \
  awslabs/aws-c-sdkutils \
  awslabs/aws-c-auth \
  awslabs/aws-c-s3
do
  name="${repo#*/}"
  git clone --depth 1 "https://github.com/$repo.git" "$name"
  if [ "$name" = "aws-c-io" ]; then
    cmake_install "$name" -DUSE_S2N=OFF
  else
    cmake_install "$name"
  fi
done

git clone --depth 1 --branch "$HDF5_VERSION" https://github.com/HDFGroup/hdf5.git hdf5
cmake_install hdf5 \
  -DBUILD_STATIC_LIBS=OFF \
  -DHDF5_ENABLE_ROS3_VFD=ON \
  -DHDF5_ENABLE_ZLIB_SUPPORT=ON \
  -DZLIB_ROOT="$PREFIX" \
  -DHDF5_BUILD_HL_LIB=ON \
  -DHDF5_BUILD_CPP_LIB=OFF \
  -DHDF5_BUILD_FORTRAN=OFF \
  -DHDF5_BUILD_JAVA=OFF \
  -DHDF5_BUILD_TOOLS=OFF \
  -DHDF5_BUILD_UTILS=OFF \
  -DHDF5_BUILD_EXAMPLES=OFF

echo "Installed libraries:"
ls -l "$PREFIX/lib"/*.dylib