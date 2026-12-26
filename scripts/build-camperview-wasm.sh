#!/bin/bash

# This script builds the standalone RV illustration (tools/camperview) as WebAssembly.
# To install the requirements, execute build-wasm-install-requirements.sh once.

set -e

BASE_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )/.." &> /dev/null && pwd )"
BUILD_DIR="${BASE_DIR}/build-camperview-wasm"
FILES_DIR="${BASE_DIR}/build-camperview-wasm_files_to_copy"

if [ -f "${BASE_DIR}/scripts/.env" ]; then
    export $(grep -v '^#' "${BASE_DIR}/scripts/.env" | xargs)
else
    echo "## ${BASE_DIR}/scripts/.env file not found!"
    exit 1
fi
export PATH=${OUTPUTDIR}/Qt/Tools/CMake/bin:${PATH}
export QTDIR=${OUTPUTDIR}/Qt/${QT_VERSION}/wasm_singlethread

source "${OUTPUTDIR}/emsdk/emsdk_env.sh"

rm -rf "${BUILD_DIR}" "${FILES_DIR}"
${QTDIR}/bin/qt-cmake -S "${BASE_DIR}/tools/camperview" -B "${BUILD_DIR}" -DCMAKE_BUILD_TYPE=MinSizeRel
cmake --build "${BUILD_DIR}" --parallel "${CMAKE_BUILD_PARALLEL_LEVEL:-$(nproc)}"

mkdir -p "${FILES_DIR}"
cp "${BUILD_DIR}"/camperview.{js,wasm} "${BUILD_DIR}/qtloader.js" "${FILES_DIR}/"
cp "${BUILD_DIR}/camperview.html" "${FILES_DIR}/index.html"

cd "${FILES_DIR}"

# Drop the Qt logo from the loading page, as it is not shipped and would 404.
sed -i '/qtlogo\.svg/d' index.html

# Expose the loader entry as window.createQtAppInstance, which the VRM remote console calls, as
# scripts/build-wasm.sh does for gui-v2.
if grep -q -E '^var createQtAppInstance' camperview.js; then
    sed -i "s%^var \(createQtAppInstance\)%window.\1%" camperview.js
fi
line="window.createQtAppInstance = camperview_entry;"
grep -qxF "$line" camperview.js || echo "$line" >> camperview.js

# Enable only the features the input already uses: --all-features lets wasm-opt add
# reference types, which older Safari, iOS WebViews and MFD browsers cannot run.
"${EMSDK}/upstream/bin/wasm-opt" -Oz --enable-bulk-memory --enable-sign-ext --enable-mutable-globals \
    --enable-nontrapping-float-to-int -o camperview-opt.wasm camperview.wasm
mv camperview-opt.wasm camperview.wasm
gzip -9 -k camperview.wasm
brotli -q 11 -k camperview.wasm

ls -l camperview.wasm*
