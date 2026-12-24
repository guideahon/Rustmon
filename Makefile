VERSION := $(shell sed -n 's/^version = "\(.*\)"/\1/p' Cargo.toml | head -1)
APP_ID  := io.github.guideahon.rustmon

.PHONY: help flatpak flatpak-install deb rpm aur appimage appimage-install clean release

help:
	@echo "rustmon packaging targets:"
	@echo "  make flatpak         build a local .flatpak bundle"
	@echo "  make flatpak-install build + install for the current user"
	@echo "  make deb             build a .deb (target/debian/)"
	@echo "  make rpm             build an .rpm (target/generate-rpm/)"
	@echo "  make aur             build the AUR rustmon-bin package locally with makepkg"
	@echo "  make appimage        build an .AppImage (rustmon-*.AppImage)"
	@echo "  make appimage-install build + install locally (~/.local/)"
	@echo "  make release         interactive: bump version, tag, push -> CI publishes release"
	@echo "  make clean           remove build artefacts"

# --- Flatpak ----------------------------------------------------------------

flatpak: build/repo
	flatpak build-bundle build/repo \
		rustmon-$(VERSION)-x86_64.flatpak \
		$(APP_ID)
	@echo "==> rustmon-$(VERSION)-x86_64.flatpak"

flatpak-install: build/repo
	flatpak --user remote-add --if-not-exists --no-gpg-verify \
		rustmon-local build/repo
	flatpak --user install --reinstall --assumeyes rustmon-local $(APP_ID)

build/repo: packaging/flatpak/cargo-sources.json
	@command -v flatpak-builder >/dev/null 2>&1 || { \
		echo "flatpak-builder not found. Install it: sudo dnf install flatpak-builder (or apt)"; exit 1; }
	@flatpak info org.freedesktop.Sdk//24.08 >/dev/null 2>&1 || \
		flatpak install --user --assumeyes flathub \
		  org.freedesktop.Platform//24.08 \
		  org.freedesktop.Sdk//24.08 \
		  org.freedesktop.Sdk.Extension.rust-stable//24.08
	flatpak-builder --user --force-clean --repo=build/repo \
		build/flatpak packaging/flatpak/$(APP_ID).yml

packaging/flatpak/cargo-sources.json: Cargo.lock
	@mkdir -p build
	@test -f build/flatpak-cargo-generator.py || \
		curl -sSfL -o build/flatpak-cargo-generator.py \
		  https://raw.githubusercontent.com/flatpak/flatpak-builder-tools/master/cargo/flatpak-cargo-generator.py
	python3 build/flatpak-cargo-generator.py $< -o $@

# --- Debian / RPM -----------------------------------------------------------

deb:
	@command -v cargo-deb >/dev/null 2>&1 || cargo install cargo-deb --locked
	cargo deb

rpm:
	@command -v cargo-generate-rpm >/dev/null 2>&1 || cargo install cargo-generate-rpm --locked
	cargo build --release --locked
	strip target/release/rustmon
	cargo generate-rpm

# --- AUR --------------------------------------------------------------------
# Builds rustmon-bin from packaging/aur/PKGBUILD using the *currently
# published* GitHub release for the version pinned in the PKGBUILD.
# Run this from an Arch host (or `pacman -S devtools` on a derivative)
# with makepkg available.

aur:
	@command -v makepkg >/dev/null 2>&1 || { \
		echo "makepkg not found. Install pacman/base-devel (Arch) or pkg from your distro."; exit 1; }
	cd packaging/aur && makepkg -f --clean
# --- AppImage ---------------------------------------------------------------

APPIMAGE_TOOL ?= build/appimagetool-x86_64.AppImage

appimage: target/release/rustmon
	@mkdir -p build/appimage/AppDir/usr/bin
	cp target/release/rustmon build/appimage/AppDir/usr/bin/
	cp packaging/io.github.guideahon.rustmon.desktop \
	   build/appimage/AppDir/
	cp packaging/icons/hicolor/scalable/apps/$(APP_ID).svg \
	   build/appimage/AppDir/$(APP_ID).svg
	cp packaging/appimage/AppRun build/appimage/AppDir/AppRun
	chmod +x build/appimage/AppDir/AppRun
	@test -f $(APPIMAGE_TOOL) || { \
		echo "Downloading appimagetool…"; \
		curl -sSfL -o $(APPIMAGE_TOOL) \
		  https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-x86_64.AppImage; \
		chmod +x $(APPIMAGE_TOOL); \
	}
	cd build/appimage && ../../$(APPIMAGE_TOOL) AppDir \
		../../rustmon-$(VERSION)-x86_64.AppImage
	@echo "==> rustmon-$(VERSION)-x86_64.AppImage"

# --- Install AppImage locally ----------------------------------------------

appimage-install: appimage
	@bash scripts/appimage_install.sh \
		rustmon-$(VERSION)-x86_64.AppImage \
		packaging/$(APP_ID).desktop \
		packaging/icons/hicolor/scalable/apps/$(APP_ID).svg

target/release/rustmon:
	cargo build --release --locked

# --- Release flow -----------------------------------------------------------
# Interactive. Prompts for the bump kind, bumps version, commits, tags
# vX.Y.Z and pushes — the Release workflow then builds and publishes
# .deb, .rpm and .flatpak to GitHub Releases.

release:
	@bash scripts/release.sh

# --- Housekeeping -----------------------------------------------------------

clean:
	rm -rf build rustmon-*.flatpak rustmon-*.AppImage \
	       target/debian target/generate-rpm \
	       packaging/flatpak/cargo-sources.json \
	       packaging/aur/src packaging/aur/pkg \
	       packaging/aur/rustmon-bin-*.pkg.tar.* \
	       packaging/aur/rustmon-*.tar.gz \
	       packaging/aur/rustmon-*.desktop \
	       packaging/aur/rustmon-*.metainfo.xml \
	       packaging/aur/rustmon-*.svg \
	       packaging/aur/rustmond-*.service \
	       packaging/aur/LICENSE-*
