#!/usr/bin/env bash
# build.sh - Automated build script for LEGO Star Wars: The Video Game native port
#
# This script automates the gc-recomp + Starlet build process:
# 1. Clones gc-recomp and Starlet repositories
# 2. Builds gc-recomp (cmake --build)
# 3. Builds Starlet (meson setup build && ninja -C build)
# 4. Provides instructions for extracting main.dol from the RVZ
# 5. Runs gc-recomp translate with the generated config
# 6. Copies the resulting binary to the port directory
#
# Usage: ./build.sh [options]
# Options:
#   --skip-deps     Skip cloning/building dependencies (use existing builds)
#   --clean         Clean build directories before building
#   --help          Show this help message
#
# Requirements:
#   - CMake 3.20+
#   - C++17 compiler (GCC/Clang/MSVC)
#   - Meson build system (meson, ninja)
#   - Git
#   - Dolphin Emulator (for extracting main.dol from RVZ)
#   - Symbol map file (GL5E4F.symbols.txt) in the port directory

set -euo pipefail

# Configuration
PORT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GAME_ID="GL5E4F"
GAME_NAME="LEGO Star Wars: The Video Game"
BINARY_NAME="legostarwarsthevideogame"

# Repository URLs
GC_RECOMP_REPO="https://github.com/Producdevity/gc-recomp.git"
STARLET_REPO="https://github.com/Producdevity/starlet.git"

# Build directories
BUILD_ROOT="${PORT_DIR}/build"
GC_RECOMP_DIR="${BUILD_ROOT}/gc-recomp"
GC_RECOMP_BUILD="${BUILD_ROOT}/gc-recomp-build"
STARLET_DIR="${BUILD_ROOT}/starlet"
GC_RECOMP_BIN="${GC_RECOMP_BUILD}/gekko-recomp"
STARLET_LIB="${STARLET_DIR}/build/libstarlet.so"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Flags
SKIP_DEPS=false
CLEAN_BUILD=false

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --skip-deps)
            SKIP_DEPS=true
            shift
            ;;
        --clean)
            CLEAN_BUILD=true
            shift
            ;;
        --help|-h)
            echo "Usage: $0 [options]"
            echo ""
            echo "Options:"
            echo "  --skip-deps     Skip cloning/building dependencies (use existing builds)"
            echo "  --clean         Clean build directories before building"
            echo "  --help, -h      Show this help message"
            exit 0
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            echo "Use --help for usage information."
            exit 1
            ;;
    esac
done

# Helper functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $*"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $*"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $*"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $*"
}

check_command() {
    if ! command -v "$1" &> /dev/null; then
        log_error "Required command '$1' not found. Please install it."
        return 1
    fi
}

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."

    local missing=0

    check_command "git" || missing=1
    check_command "cmake" || missing=1
    check_command "meson" || missing=1
    check_command "ninja" || missing=1

    if [[ $missing -eq 1 ]]; then
        log_error "Missing required tools. Please install them and try again."
        exit 1
    fi

    # Check for Dolphin (optional, but needed for DOL extraction)
    if ! command -v "dolphin-emu" &> /dev/null && ! command -v "dolphin-emu-nogui" &> /dev/null; then
        log_warn "Dolphin Emulator not found in PATH. You'll need it to extract main.dol from the RVZ."
        log_warn "Install it or use 'dolphin-emu-nogui' (headless) for extraction."
    fi

    log_success "Prerequisites check passed."
}

# Clean build directories
clean_build_dirs() {
    if [[ "$CLEAN_BUILD" == true ]]; then
        log_info "Cleaning build directories..."
        rm -rf "${BUILD_ROOT}"
        log_success "Build directories cleaned."
    fi
}

# Clone or update gc-recomp
setup_gc_recomp() {
    log_info "Setting up gc-recomp..."

    if [[ ! -d "${GC_RECOMP_DIR}" ]]; then
        log_info "Cloning gc-recomp from ${GC_RECOMP_REPO}..."
        git clone "${GC_RECOMP_REPO}" "${GC_RECOMP_DIR}"
    else
        log_info "gc-recomp directory exists. Updating..."
        cd "${GC_RECOMP_DIR}" && git pull
    fi

    log_success "gc-recomp repository ready."
}

# Build gc-recomp (CMake-based)
build_gc_recomp() {
    log_info "Building gc-recomp (this may take several minutes)..."

    if [[ ! -d "${GC_RECOMP_BUILD}" ]] || [[ "$CLEAN_BUILD" == true ]]; then
        rm -rf "${GC_RECOMP_BUILD}"
        mkdir -p "${GC_RECOMP_BUILD}"
        cd "${GC_RECOMP_BUILD}"
        cmake "${GC_RECOMP_DIR}" -DGC_BUILD_RECOMPILER=ON -DGC_FRONTEND=OFF -DGC_TESTS=OFF
    fi

    cd "${GC_RECOMP_BUILD}"
    cmake --build . --config Release --parallel

    if [[ ! -f "${GC_RECOMP_BIN}" ]]; then
        log_error "gc-recomp build failed: binary not found at ${GC_RECOMP_BIN}"
        exit 1
    fi

    log_success "gc-recomp built successfully at ${GC_RECOMP_BIN}"
}

# Clone or update Starlet
setup_starlet() {
    log_info "Setting up Starlet..."

    if [[ ! -d "${STARLET_DIR}" ]]; then
        log_info "Cloning Starlet from ${STARLET_REPO}..."
        git clone "${STARLET_REPO}" "${STARLET_DIR}"
    else
        log_info "Starlet directory exists. Updating..."
        cd "${STARLET_DIR}" && git pull
    fi

    log_success "Starlet repository ready."
}

# Build Starlet
build_starlet() {
    log_info "Building Starlet..."

    cd "${STARLET_DIR}"

    if [[ ! -d "build" ]] || [[ "$CLEAN_BUILD" == true ]]; then
        meson setup build
    fi

    ninja -C build

    if [[ ! -f "${STARLET_LIB}" ]]; then
        log_error "Starlet build failed: library not found at ${STARLET_LIB}"
        exit 1
    fi

    log_success "Starlet built successfully at ${STARLET_LIB}"
}

# Extract main.dol from RVZ
extract_main_dol() {
    local rvz_file=""
    local dol_file="${PORT_DIR}/main.dol"

    # Find RVZ file in gamefiles directory
    for f in "${PORT_DIR}/gamefiles/"*.rvz "${PORT_DIR}/gamefiles/"*.iso "${PORT_DIR}/gamefiles/"*.gcm; do
        if [[ -f "$f" ]]; then
            rvz_file="$f"
            break
        fi
    done

    if [[ -z "$rvz_file" ]]; then
        log_error "No disc image found in ${PORT_DIR}/gamefiles/"
        log_error "Please place your ${GAME_NAME} disc image (.rvz, .iso, or .gcm) in the gamefiles/ directory."
        return 1
    fi

    log_info "Found disc image: ${rvz_file}"

    # Check if main.dol already exists
    if [[ -f "${dol_file}" ]]; then
        log_info "main.dol already exists at ${dol_file}. Skipping extraction."
        echo "${dol_file}"
        return 0
    fi

    log_info "Extracting main.dol from disc image..."

    # Try dolphin-emu-nogui first (headless), then dolphin-emu
    local dolphin_cmd=""
    if command -v "dolphin-emu-nogui" &> /dev/null; then
        dolphin_cmd="dolphin-emu-nogui"
    elif command -v "dolphin-emu" &> /dev/null; then
        dolphin_cmd="dolphin-emu"
    else
        log_error "Dolphin Emulator not found. Cannot extract main.dol automatically."
        log_error "Please extract main.dol manually using Dolphin:"
        log_error "  1. Open Dolphin"
        log_error "  2. Right-click the game -> Properties -> Filesystem"
        log_error "  3. Extract sys/main.dol to ${PORT_DIR}/main.dol"
        log_error ""
        log_error "Alternative: Use dolphin-emu-nogui (headless):"
        log_error "  dolphin-emu-nogui -e \"${rvz_file}\" --extract-main-dol \"${dol_file}\""
        return 1
    fi

    # Extract using Dolphin
    if "${dolphin_cmd}" -e "${rvz_file}" --extract-main-dol "${dol_file}" 2>/dev/null; then
        log_success "main.dol extracted to ${dol_file}"
        echo "${dol_file}"
        return 0
    else
        log_error "Failed to extract main.dol using Dolphin."
        log_error "Try manually:"
        log_error "  ${dolphin_cmd} -e \"${rvz_file}\" --extract-main-dol \"${dol_file}\""
        return 1
    fi
}

# Run gc-recomp translate
run_gc_recomp_translate() {
    local dol_file="$1"
    local config_file="${PORT_DIR}/${GAME_ID}.cfg"
    local symbols_file="${PORT_DIR}/${GAME_ID}.symbols.txt"
    local output_binary="${PORT_DIR}/${BINARY_NAME}.aarch64"

    log_info "Running gc-recomp translate..."

    # Check required files
    if [[ ! -f "${config_file}" ]]; then
        log_error "Config file not found: ${config_file}"
        log_error "Please create ${GAME_ID}.cfg with HLE addresses from the symbol map."
        return 1
    fi

    if [[ ! -f "${symbols_file}" ]]; then
        log_error "Symbols file not found: ${symbols_file}"
        log_error "Please obtain the symbol map (GL5E4F.symbols.txt) from lsw1-decomp"
        log_error "and place it in the port directory."
        return 1
    fi

    if [[ ! -f "${dol_file}" ]]; then
        log_error "main.dol not found: ${dol_file}"
        return 1
    fi

    # Run gc-recomp translate
    log_info "Translating ${GAME_NAME} (this may take 5-15 minutes)..."
    "${GC_RECOMP_BIN}" translate \
        --dol "${dol_file}" \
        --symbols "${symbols_file}" \
        --config "${config_file}" \
        --output "${output_binary}"

    if [[ ! -f "${output_binary}" ]]; then
        log_error "Translation failed: output binary not found at ${output_binary}"
        return 1
    fi

    # Make executable
    chmod +x "${output_binary}"

    log_success "Translation complete! Binary at ${output_binary}"
    echo "${output_binary}"
}

# Main build function
main() {
    echo "=========================================="
    echo "  ${GAME_NAME} - Native Port Build Script"
    echo "=========================================="
    echo ""

    check_prerequisites
    clean_build_dirs

    if [[ "$SKIP_DEPS" == false ]]; then
        setup_gc_recomp
        build_gc_recomp
        setup_starlet
        build_starlet
    else
        log_info "Skipping dependency setup (--skip-deps flag used)"

        # Verify existing builds
        if [[ ! -f "${GC_RECOMP_BIN}" ]]; then
            log_error "gc-recomp binary not found at ${GC_RECOMP_BIN}"
            log_error "Run without --skip-deps or build gc-recomp manually."
            exit 1
        fi
        if [[ ! -f "${STARLET_LIB}" ]]; then
            log_error "Starlet library not found at ${STARLET_LIB}"
            log_error "Run without --skip-deps or build Starlet manually."
            exit 1
        fi
        log_success "Existing builds verified."
    fi

    echo ""
    log_info "Step 4: Extracting main.dol from disc image..."
    dol_file=$(extract_main_dol) || exit 1

    echo ""
    log_info "Step 5: Running gc-recomp translate..."
    output_binary=$(run_gc_recomp_translate "${dol_file}") || exit 1

    echo ""
    echo "=========================================="
    log_success "Build completed successfully!"
    echo "=========================================="
    echo ""
    echo "Output binary: ${output_binary}"
    echo ""
    echo "Next steps:"
    echo "  1. Test the port: cd ${PORT_DIR} && ./${BINARY_NAME}.sh"
    echo "  2. The first launch will compile shaders (takes ~1-2 minutes)"
    echo "  3. Subsequent launches will be instant"
    echo ""
    echo "Configuration:"
    echo "  - Edit ${PORT_DIR}/portverse.cfg to adjust FPS, render divisor, etc."
    echo "  - Edit ${PORT_DIR}/${GAME_ID}.cfg to add HLE addresses if needed"
    echo ""
}

# Run main function
main "$@"