.PHONY: help install-zk uninstall-zk mkdir-local-bin install-neovim uninstall-neovim install-rust uninstall-rust aqua-prune

UNAME_S := $(shell uname -s)

ifneq (,$(findstring MINGW,$(UNAME_S)))
	MAKE_CMD ?= mingw32-make
else
	MAKE_CMD ?= make
endif

help:
	@echo "install-zk       Install zk"
	@echo "uninstall-zk     Uninstall zk"
	@echo "install-neovim   Install Neovim"
	@echo "uninstall-neovim Uninstall Neovim"
	@echo "install-rust     Install Rust via rustup"
	@echo "uninstall-rust   Uninstall Rust via rustup"
	@echo "aqua-prune       Remove the aqua root directory"
ifeq ($(UNAME_S),Linux)
	@echo "update-rio       Install or update Rio for X11 on Fedora"
	@echo "update-sbx  Install or update Docker Sandboxes on Fedora"
	@echo "install-keyd     Install keyd"
	@echo "uninstall-keyd   Uninstall keyd"
endif

mkdir-local-bin:
	mkdir -p ~/.local/bin


ZK_REPO ?= https://github.com/zk-org/zk.git
ZK_BUILD_DIR := .zk-build

MY_ZK_USE_SSH := $(shell chezmoi data | jq '.gitSigningkey != ""')
ifeq ($(MY_ZK_USE_SSH),true)
	MY_ZK_REPO := git@github.com:sh1nome/my-zk.git
else
	MY_ZK_REPO := https://github.com/sh1nome/my-zk.git
endif

ifneq (,$(findstring MINGW,$(UNAME_S)))
	ZK_BINARY = $(ZK_BUILD_DIR)/zk.exe
else
	ZK_BINARY = $(ZK_BUILD_DIR)/zk
endif

install-zk: mkdir-local-bin
	git clone $(ZK_REPO) $(ZK_BUILD_DIR)
	cd $(ZK_BUILD_DIR) && $(MAKE_CMD) build
	mv $(ZK_BINARY) ~/.local/bin/
	rm -rf ./$(ZK_BUILD_DIR)
	ghq get $(MY_ZK_REPO)

uninstall-zk:
	rm -f ~/.local/bin/zk*
	repo=$$(ghq list --exact --full-path my-zk) && [ -n "$$repo" ] && rm -rf "$$repo" || true


install-neovim:
ifeq ($(OS),Windows_NT)
	winget install --id Neovim.Neovim
else
	sudo dnf install -y neovim
endif

uninstall-neovim:
ifeq ($(OS),Windows_NT)
	winget uninstall --id Neovim.Neovim
else
	sudo dnf remove -y neovim
endif


install-rust:
	curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh

uninstall-rust:
	@if command -v rustup >/dev/null 2>&1; then \
		rustup self uninstall; \
	else \
		echo "rustup not found, skipping"; \
	fi

aqua-prune:
	root_dir="$$(aqua root-dir)" && [ -n "$$root_dir" ] && rm -rf "$$root_dir"


ifeq ($(UNAME_S),Linux)
.PHONY: install-keyd uninstall-keyd update-rio update-sbx

KEYD_REPO ?= https://github.com/rvaiya/keyd.git
KEYD_BUILD_DIR := .keyd-build

install-keyd:
	git clone $(KEYD_REPO) $(KEYD_BUILD_DIR)
	cd $(KEYD_BUILD_DIR) && make && sudo make install
	sudo systemctl enable --now keyd
	rm -rf ./$(KEYD_BUILD_DIR)

uninstall-keyd:
	sudo systemctl disable --now keyd
	git clone $(KEYD_REPO) $(KEYD_BUILD_DIR)
	cd $(KEYD_BUILD_DIR) && sudo make uninstall
	sudo systemctl daemon-reload
	rm -rf ./$(KEYD_BUILD_DIR)

update-rio: RELEASE_REPO := raphamorim/rio
update-rio: RPM_PATTERN = rioterm-*.$$(uname -m)_x11.rpm
update-sbx: RELEASE_REPO := docker/sbx-releases
update-sbx: RPM_PATTERN := DockerSandboxes-linux-amd64-rockylinux8.rpm

update-rio update-sbx:
	@set -eu; \
	tmp_dir=$$(mktemp -d); \
	trap 'rm -rf -- "$$tmp_dir"' EXIT; \
	rpm_path="$$tmp_dir/package.rpm"; \
	gh release download --repo $(RELEASE_REPO) --pattern "$(RPM_PATTERN)" --output "$$rpm_path"; \
	package_name=$$(rpm -qp --queryformat '%{NAME}' "$$rpm_path"); \
	if rpm -q --quiet "$$package_name"; then \
	    sudo dnf upgrade "$$rpm_path"; \
	else \
	    sudo dnf install "$$rpm_path"; \
	fi
endif
