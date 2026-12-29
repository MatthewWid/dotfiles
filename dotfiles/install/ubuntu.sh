#!/bin/bash

sudo -v
export PATH="$HOME/.local/bin:$PATH"

echo "=== Dotfile and fresh machine setup by Matt W. ==="
echo -e "\
	Warning!\n \
	This script will update packages and overwrite your dotfiles, configuration files, SSH keys and more.\n \
	Make a backup before running!"

read -p "Are you sure you want to continue? (y/n) " -n 1 -r
echo

if ! [[ $REPLY =~ ^[Yy]$ ]]; then
	exit 0
fi

ask_yn() {
	local prompt="$1" reply
	Q_NUM=$((Q_NUM + 1))
	read -p "$prompt ($Q_NUM/$Q_TOTAL) (y/n) " -n 1 -r reply
	echo
	[[ $reply =~ ^[Yy]$ ]]
}

Q_NUM=0; Q_TOTAL=2
echo
DO_G560=false; DO_GUITAR_PRO=false
ask_yn "Install the Logitech G560 Linux GUI app?" && DO_G560=true
ask_yn "Set up Guitar Pro 8 (Wine)?" && DO_GUITAR_PRO=true

export DEBIAN_FRONTEND=noninteractive

# Update packages
echo "== Updating packages =="
sudo apt-get -y install software-properties-common
sudo add-apt-repository -y ppa:neovim-ppa/unstable
sudo add-apt-repository -y multiverse
sudo apt-get update
sudo apt-get -y upgrade
sudo apt-get -y autoremove
sudo apt-get -y autoclean

# Install packages
# Notes on updates for Ubuntu 26.04:
#   neofetch -> fastfetch (neofetch is gone from the archive)
#   pipx/python3-pip -> uv (installed via the official installer below)
#   dotnet-sdk-9.0 -> dotnet-sdk-10.0 (9.0 is EOL; 10.0 is in the Ubuntu 26.04 archive)
#   g++-14 -> g++ (Ubuntu 26.04 defaults to GCC 15; no symlink hack needed)
#   wslu -> removed (discontinued upstream, no longer in Ubuntu 26.04)
echo "== Installing new packages =="
sudo apt-get -y install \
	coreutils \
	curl \
	wget \
	tree \
	tmux \
	tcpdump \
	tar \
	zip \
	vim \
	nmap \
	fastfetch \
	software-properties-common \
	source-highlight \
	less \
	jq \
	ca-certificates \
	dos2unix \
	net-tools \
	figlet \
	cowsay \
	xclip \
	git \
	bash-completion \
	xdg-utils \
	silversearcher-ag \
	python3 \
	python3-venv \
	ranger \
	ffmpeg \
	sqlite3 \
	neovim \
	bat \
	xsel \
	ttf-mscorefonts-installer \
	make \
	cmake \
	ninja-build \
	g++ \
	gdb \
	uidmap \
	xfsprogs \
	cloc \
	apache2-utils \
	zsh \
	qrencode \
	keynav \
	httrack \
	tshark \
	trash-cli \
	dotnet-sdk-10.0 \
	htop \
	dnsutils \
	redis-tools \
	ripgrep

# Wine: always installed (not opt-in). Ubuntu 26.04's Wine 10 is WoW64 and runs
# 32-bit Windows installers on a 64-bit prefix without enabling i386; older
# releases still need the 32-bit loader for those.
echo "== Installing Wine =="
if dpkg --compare-versions "$(. /etc/os-release && echo "$VERSION_ID")" lt 26.04; then
	sudo dpkg --add-architecture i386
	sudo apt-get update
	sudo apt-get -y install wine wine32:i386 winetricks icoutils
else
	sudo apt-get -y install wine winetricks icoutils
fi

# uv: global Python tools, the Neovim Python provider and the G560 installer
echo "== Installing uv =="
if ! command -v uv >/dev/null 2>&1; then
	curl -LsSf https://astral.sh/uv/install.sh | sh
	export PATH="$HOME/.local/bin:$PATH"
fi

sudo -v

# Install Oh My Zsh
echo "== Installing Oh My Zsh =="
sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended

# Install zsh common theme
echo "== Installing zsh theme =="
zsh -i -c "wget -O \$ZSH_CUSTOM/themes/common.zsh-theme https://raw.githubusercontent.com/jackharrisonsherlock/common/master/common.zsh-theme"

# Install Oh My Zsh plugins
echo "== Installing zsh plugins =="
zsh -i -c "git clone https://github.com/jeffreytse/zsh-vi-mode \$ZSH_CUSTOM/plugins/zsh-vi-mode"

sudo -v

# Node, package managers and global packages
echo "== Installing Node and other package managers =="
curl -fsSL https://fnm.vercel.app/install | bash
export PATH="$HOME/.local/share/fnm:$PATH"
eval "$(fnm env --use-on-cd --shell bash)"
fnm install --lts
eval "$(fnm env --use-on-cd --shell bash)"
npm install -g \
	npm@latest \
	pnpm \
	yarn \
	tsx \
	open-cli \
	markserv \
	lorem-ipsum \
	@angular/cli \
	graphql-language-service-cli \
	typescript-language-server \
	http-server \
	@agentclientprotocol/claude-agent-acp

# Oh My Pi (omp coding agent) - installer fetches a prebuilt binary to ~/.local/bin
echo "== Installing Oh My Pi (omp) =="
curl -fsSL https://omp.sh/install | sh

sudo -v

# Python global tools via uv
echo "== Installing Python global tools =="
for tool in autopep8 pyinstaller poetry; do
	echo "  -> uv tool install $tool"
	uv tool install "$tool" || echo "  !! uv tool install '$tool' failed, continuing..." >&2
done

# Dotnet and global packages
echo "== Installing .NET global tools =="
dotnet tool install --global csharp-ls
dotnet tool install --global csharprepl
dotnet tool install --global csharpier

sudo -v

# Install Golang (latest stable)
echo "== Installing Golang =="
go_version=$(curl -fsSL 'https://go.dev/VERSION?m=text' | head -n1)
if [ -n "$go_version" ]; then
	go_tarball="${go_version}.linux-amd64.tar.gz"
	wget "https://go.dev/dl/${go_tarball}" && \
		sudo rm -rf /usr/local/go && \
		sudo tar -C /usr/local -xzf "${go_tarball}" && \
		rm -f "${go_tarball}"
else
	echo "  !! Could not determine the latest Go version, skipping Go install..." >&2
fi

sudo -v

# Install Rust
echo "== Installing Rust =="
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
source "$HOME/.cargo/env"

sudo -v

# Install fzf
echo "== Installing fzf =="
git clone --depth 1 https://github.com/junegunn/fzf.git ~/.fzf && \
	~/.fzf/install --all

# Install ChatGPT CLI
echo "== Installing ChatGPT CLI =="
curl -L -o chatgpt https://github.com/kardolus/chatgpt-cli/releases/latest/download/chatgpt-linux-amd64 && \
	chmod +x chatgpt && \
	sudo mv chatgpt /usr/local/bin/

# Install Ollama
echo "== Installing Ollama =="
if ! command -v ollama >/dev/null 2>&1; then
	curl -fsSL https://ollama.com/install.sh | sh || exit 1
fi

if [ -d /run/systemd/system ]; then
	sudo systemctl enable --now ollama || exit 1
elif ! ollama list >/dev/null 2>&1; then
	mkdir -p "$HOME/.ollama"
	nohup ollama serve > "$HOME/.ollama/serve.log" 2>&1 < /dev/null &
	echo "Started Ollama in the background; see ~/.ollama/serve.log for service output."
fi

ollama_attempt=0
until ollama list >/dev/null 2>&1; do
	ollama_attempt=$((ollama_attempt + 1))
	if [ "$ollama_attempt" -ge 30 ]; then
		echo "Ollama did not become available; see ~/.ollama/serve.log for details." >&2
		exit 1
	fi
	sleep 1
done

# Install htmlq
echo "== Installing htmlq =="
cargo install htmlq || echo "  !! htmlq install failed, continuing..." >&2

# Install yq
echo "== Installing yq =="
yq_tmp=$(mktemp) && \
	wget https://github.com/mikefarah/yq/releases/latest/download/yq_linux_amd64 -O "$yq_tmp" && \
	sudo install -m 0755 "$yq_tmp" /usr/bin/yq \
	|| echo "  !! yq install failed, continuing..." >&2
rm -f "$yq_tmp"

# Link batcat binary to bat
echo "== Symlinking bat binary to proper path =="
sudo ln -sf "$(command -v batcat)" /usr/local/bin/bat

# Update font cache to use Microsoft fonts
sudo fc-cache -f

# Generate and configure localisation files for Perl scripts to use
sudo locale-gen en_US en_US.UTF-8
sudo dpkg-reconfigure --frontend noninteractive locales

# Generate local SSH keys (Ed25519; -C "" keeps any name/email out of the key)
echo "== Generating SSH keys =="
if [ ! -f ~/.ssh/id_ed25519 ]; then
	mkdir -p ~/.ssh
	ssh-keygen -q -N "" -t ed25519 -a 100 -C "" -f ~/.ssh/id_ed25519 <<< "n" > /dev/null \
		|| echo "  !! SSH key generation failed, continuing..." >&2
else
	echo "  ~/.ssh/id_ed25519 already exists - leaving it alone."
fi

sudo -v

# Dotfiles, configuration files and scripts
echo "== Fetching dotfiles and scripts =="
curl -sL https://raw.githubusercontent.com/MatthewWid/dotfiles/refs/heads/master/dotfiles/sync | bash -s -- fetch
touch ~/.hushlogin

# These read the fetched dotfiles (~/.config/nvim, ~/.tmux.conf), so run after the fetch.
echo "== Installing NeoVim plugins =="
nvim_pyvenv="$HOME/.local/share/nvim/python3"
uv venv --clear "$nvim_pyvenv" && \
	uv pip install --python "$nvim_pyvenv/bin/python" --upgrade pynvim \
	|| echo "  !! pynvim install failed, continuing..." >&2
nvim --headless "+Lazy! sync" +qa || echo "  !! Neovim plugin sync failed, continuing..." >&2

echo "== Installing tmux plugin manager =="
git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm || echo "  !! tpm clone failed, continuing..." >&2
tmux source ~/.tmux.conf || echo "  !! tmux source failed, continuing..." >&2
~/.tmux/plugins/tpm/bin/install_plugins || echo "  !! tmux plugin install failed, continuing..." >&2

# Docker completions
if command -v docker &> /dev/null; then
	mkdir -p ~/.oh-my-zsh/completions
	docker completion zsh > ~/.oh-my-zsh/completions/_docker
fi

# Optional: Logitech G560 Linux GUI
if $DO_G560; then
	echo "== Installing Logitech G560 GUI =="
	G560_DIR="$HOME/dev/Logitech-G560-Linux-GUI"
	if [ -d "$G560_DIR/.git" ]; then
		git -C "$G560_DIR" pull --ff-only || echo "  !! Could not update the existing G560 checkout, installing it as-is..." >&2
	else
		mkdir -p "$(dirname "$G560_DIR")"
		git clone git@github.com:MatthewWid/Logitech-G560-Linux-GUI.git "$G560_DIR" \
			|| echo "  !! G560 clone failed, continuing..." >&2
	fi
	if [ -x "$G560_DIR/scripts/install.sh" ]; then
		"$G560_DIR/scripts/install.sh" || echo "  !! G560 install failed, continuing..." >&2
	fi
fi

# Set zsh as default shell
echo "== Setting zsh as default shell =="
chsh -s "$(which zsh)"

# Optional: Guitar Pro 8 (Wine)
if $DO_GUITAR_PRO; then
	echo "== Setting up Guitar Pro 8 =="
	bash -o pipefail -c 'curl -fsSL https://raw.githubusercontent.com/MatthewWid/dotfiles/refs/heads/master/dotfiles/install/sections/guitar-pro.section.sh | bash' \
		|| echo "  !! Guitar Pro setup failed, continuing..." >&2
fi

echo "== Done! =="
