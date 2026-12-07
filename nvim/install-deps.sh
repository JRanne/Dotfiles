#!/usr/bin/env bash
# Installs what the Neovim config needs from the system package manager.
#
# Language servers, formatters (stylua, prettier, black, isort, goimports) and
# debug adapters (debugpy, delve) are NOT installed here: Mason installs them
# inside Neovim on first start, the same way on every machine.
#
#   ./install-deps.sh             everything
#   ./install-deps.sh --no-latex  skip TeX and the PDF viewer (several GB)

set -euo pipefail

WITH_LATEX=1
for arg in "$@"; do
    case "$arg" in
        --no-latex) WITH_LATEX=0 ;;
        -h|--help) sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "Unknown option: $arg" >&2; exit 2 ;;
    esac
done

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_header()  { echo -e "\n${BLUE}== $1 ==${NC}"; }
print_success() { echo -e "${GREEN}✓ $1${NC}"; }
print_warning() { echo -e "${YELLOW}! $1${NC}"; }
print_error()   { echo -e "${RED}✗ $1${NC}"; }

have() { command -v "$1" &> /dev/null; }

detect_os() {
    if [[ "$OSTYPE" == "darwin"* ]]; then
        echo "macos"
    elif [ -f /etc/arch-release ]; then
        echo "arch"
    elif [ -f /etc/debian_version ]; then
        echo "debian"
    else
        echo "unknown"
    fi
}

OS=$(detect_os)
echo "Detected OS: $OS"

if [ "$OS" == "unknown" ]; then
    print_error "Unsupported OS. This script supports Arch, Debian/Ubuntu, and macOS."
    exit 1
fi

install_arch()   { sudo pacman -S --needed --noconfirm "$@"; }
install_debian() { sudo apt-get install -y "$@"; }
install_macos()  { brew install "$@"; }

nvim_is_new_enough() {
    have nvim && nvim --headless -u NONE "+if !has('nvim-0.12') | cquit | endif" +qa &> /dev/null
}

# Debian and Ubuntu ship a Neovim that is too old, so use the official build.
install_nvim_tarball() {
    local arch
    case "$(uname -m)" in
        x86_64) arch="x86_64" ;;
        aarch64|arm64) arch="arm64" ;;
        *) print_error "No official Neovim build for $(uname -m); install 0.12+ manually."; return 1 ;;
    esac
    local tmp
    tmp="$(mktemp -d)"
    curl -fL -o "$tmp/nvim.tar.gz" \
        "https://github.com/neovim/neovim/releases/latest/download/nvim-linux-${arch}.tar.gz"
    sudo rm -rf "/opt/nvim-linux-${arch}"
    sudo tar -C /opt -xzf "$tmp/nvim.tar.gz"
    sudo ln -sf "/opt/nvim-linux-${arch}/bin/nvim" /usr/local/bin/nvim
    rm -rf "$tmp"
}

# ---------------------------------------------------------------------------
print_header "Package manager"
case $OS in
    arch)
        sudo pacman -Sy
        ;;
    debian)
        sudo apt-get update
        ;;
    macos)
        if ! have brew; then
            print_error "Homebrew is not installed. Install it from https://brew.sh and run this again."
            exit 1
        fi
        brew update
        ;;
esac

# ---------------------------------------------------------------------------
print_header "Neovim, git and a C compiler"
case $OS in
    arch)
        install_arch neovim git curl unzip base-devel
        ;;
    debian)
        install_debian git curl unzip build-essential
        if ! nvim_is_new_enough; then
            install_nvim_tarball
        fi
        ;;
    macos)
        install_macos neovim git
        # The C compiler comes with the Xcode command line tools.
        if ! xcode-select -p &> /dev/null; then
            print_warning "Installing the Xcode command line tools; rerun this script when that finishes."
            xcode-select --install || true
        fi
        ;;
esac

# ---------------------------------------------------------------------------
print_header "Search tools (Telescope)"
case $OS in
    arch)
        install_arch ripgrep fd
        ;;
    debian)
        install_debian ripgrep fd-find
        # Debian names the binary fdfind
        if ! have fd && have fdfind; then
            sudo ln -sf "$(command -v fdfind)" /usr/local/bin/fd
        fi
        ;;
    macos)
        install_macos ripgrep fd
        ;;
esac

# ---------------------------------------------------------------------------
print_header "Runtimes Mason needs (Node.js, Python, Go)"
case $OS in
    arch)
        have node || install_arch nodejs npm
        have python3 || install_arch python
        have go || install_arch go
        ;;
    debian)
        if ! have node; then
            curl -fsSL https://deb.nodesource.com/setup_lts.x | sudo -E bash -
            install_debian nodejs
        fi
        install_debian python3 python3-venv
        have go || install_debian golang-go
        ;;
    macos)
        have node || install_macos node
        have python3 || install_macos python
        have go || install_macos go
        ;;
esac

# ---------------------------------------------------------------------------
print_header "tree-sitter CLI (parser compilation)"
if have tree-sitter; then
    print_success "tree-sitter already installed"
else
    case $OS in
        arch)   install_arch tree-sitter-cli ;;
        debian) sudo npm install -g tree-sitter-cli ;;
        macos)  install_macos tree-sitter-cli ;;
    esac
fi

# ---------------------------------------------------------------------------
print_header "Terraform (formatting)"
case $OS in
    arch)
        install_arch terraform
        ;;
    debian)
        if ! have terraform; then
            curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
            echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
            sudo apt-get update
            install_debian terraform
        fi
        ;;
    macos)
        have terraform || { brew tap hashicorp/tap && brew install hashicorp/tap/terraform; }
        ;;
esac

# ---------------------------------------------------------------------------
if [ "$WITH_LATEX" == 1 ]; then
    print_header "LaTeX (XeLaTeX, latexmk, biber) and PDF viewer"
    case $OS in
        arch)
            install_arch texlive-basic texlive-latex texlive-latexrecommended texlive-latexextra \
                texlive-xetex texlive-bibtexextra texlive-binextra biber zathura zathura-pdf-mupdf
            ;;
        debian)
            install_debian texlive-latex-base texlive-latex-recommended texlive-latex-extra \
                texlive-xetex texlive-bibtex-extra biber latexmk zathura
            ;;
        macos)
            have latexmk || brew install --cask mactex-no-gui
            # Skim is the viewer vimtex drives on macOS (forward and inverse search).
            [ -d /Applications/Skim.app ] || brew install --cask skim
            ;;
    esac
else
    print_warning "Skipping LaTeX (--no-latex)"
fi

# ---------------------------------------------------------------------------
print_header "Check"
if nvim_is_new_enough; then
    print_success "$(nvim --version | head -n 1)"
else
    print_error "Neovim 0.12 or newer is required; found: $(nvim --version 2> /dev/null | head -n 1 || echo none)"
    exit 1
fi

echo
echo "Next steps:"
echo "  1. Link the config:  ../sync_dotfiles.sh"
echo "  2. Install plugins at the pinned versions:  nvim --headless '+Lazy! restore' +qa"
echo "  3. Open nvim once; Mason installs language servers and formatters"
echo "  4. Run  :checkhealth config  to see what is still missing"
