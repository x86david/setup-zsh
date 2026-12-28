#!/usr/bin/env bash
set -euo pipefail

# Avoid running as root (keeps root on Bash)
if [[ "${EUID}" -eq 0 ]]; then
  echo "Please run this script as your normal user, not root (it will call sudo when needed)." >&2
  exit 1
fi

echo "==> 1. Installing zsh, git, and curl via apt..."
sudo apt update
sudo apt install -y zsh git curl

ZSH_DIR="${HOME}/.oh-my-zsh"
ZSH_CUSTOM="${ZSH_CUSTOM:-${ZSH_DIR}/custom}"

echo "==> 2. Installing Oh My Zsh (unattended)..."
if [[ -d "${ZSH_DIR}" ]]; then
  echo "Oh My Zsh is already installed at ${ZSH_DIR}, skipping."
else
  # RUNZSH=no prevents dropping into zsh mid-script; CHSH=no lets us run chsh cleanly below
  RUNZSH=no CHSH=no KEEP_ZSHRC=no \
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi

echo "==> 3. Installing community plugins..."
clone_plugin() {
  local name="$1"
  local repo="$2"
  local dest="${ZSH_CUSTOM}/plugins/${name}"
  if [[ -d "${dest}" ]]; then
    echo "Plugin '${name}' already installed, updating..."
    git -C "${dest}" pull --ff-only
  else
    git clone --depth=1 "${repo}" "${dest}"
  fi
}

clone_plugin "zsh-autosuggestions" "https://github.com/zsh-users/zsh-autosuggestions.git"
clone_plugin "zsh-syntax-highlighting" "https://github.com/zsh-users/zsh-syntax-highlighting.git"

echo "==> 4. Updating ~/.zshrc plugins..."
ZSHRC="${HOME}/.zshrc"
PLUGINS_LINE="plugins=(git sudo z zsh-autosuggestions zsh-syntax-highlighting)"

if grep -q '^plugins=' "${ZSHRC}"; then
  sed -i "s/^plugins=.*/${PLUGINS_LINE}/" "${ZSHRC}"
else
  printf '\n%s\n' "${PLUGINS_LINE}" >> "${ZSHRC}"
fi

# Carry over Go PATH if Go is installed via tarball
if [[ -d /usr/local/go/bin ]] && ! grep -q '/usr/local/go/bin' "${ZSHRC}"; then
  echo "==> 5. Adding Go to PATH in ~/.zshrc..."
  printf '\n# Go toolchain\nexport PATH="$PATH:/usr/local/go/bin:$HOME/go/bin"\n' >> "${ZSHRC}"
fi

echo "==> 6. Setting Zsh as the default shell..."
ZSH_BIN="$(command -v zsh)"
if [[ "${SHELL}" != "${ZSH_BIN}" ]]; then
  chsh -s "${ZSH_BIN}"
  echo "Default shell changed to ${ZSH_BIN}."
else
  echo "Default shell is already ${ZSH_BIN}."
fi

echo
echo "Done! Log out and back in (or run 'exec zsh') to start using Zsh."
