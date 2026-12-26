#!/usr/bin/env bash
# build-nixel-iso.sh - build the NixelLinux live ISO (Arch + archiso + HyDE/Hyprland)
#
# Run on an Arch Linux machine, as a NORMAL user with sudo (not as root):
#   sudo pacman -S --needed archiso git base-devel librsvg openssl rsync
#   ./build-nixel-iso.sh            # full build, AUR packages included
#   ./build-nixel-iso.sh --no-aur   # official repo packages only (faster, fewer HyDE bits)
#   ./build-nixel-iso.sh --clean    # wipe the work dir first
#
# Output: ./out/nixel-<date>-x86_64.iso   (live login: nixel / nixel, autologin into Hyprland)
# Test in a VM:
#   qemu-system-x86_64 -enable-kvm -cpu host -smp 4 -m 4G -device virtio-vga-gl \
#     -display gtk,gl=on -cdrom out/nixel-*.iso -boot d

set -Eeuo pipefail
trap 'echo "[nixel] build failed near line $LINENO" >&2' ERR

ISO_NAME="nixel"
ISO_PRETTY="NixelLinux"
ACCENT="#A855F7"
HYDE_REPO="https://github.com/HyDE-Project/HyDE"
WORK_DIR="${WORK_DIR:-$PWD/nixel-build}"
OUT_DIR="${OUT_DIR:-$PWD/out}"
WITH_AUR=1
CLEAN=0

info() { printf '\033[1;35m[nixel]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[nixel] warning:\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[nixel] error:\033[0m %s\n' "$*" >&2; exit 1; }

usage() { sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; }

while (($#)); do
  case "$1" in
    --no-aur) WITH_AUR=0 ;;
    --clean)  CLEAN=1 ;;
    --work)   WORK_DIR="$2"; shift ;;
    --out)    OUT_DIR="$2"; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown option: $1" ;;
  esac
  shift
done

PROFILE="$WORK_DIR/profile"
AIROOT="$PROFILE/airootfs"
REPO_DIR="$WORK_DIR/aur-repo"
AUR_SRC="$WORK_DIR/aur-src"
HYDE_DIR="$WORK_DIR/HyDE"
MKWORK="$WORK_DIR/mkarchiso-work"
BRAND="$AIROOT/usr/share/nixel/branding"

# ---------------------------------------------------------------- checks
check_env() {
  [[ -f /etc/arch-release ]] || die "this script must run on an Arch Linux machine"
  ((EUID != 0)) || die "run as a normal user with sudo (makepkg refuses to run as root)"
  local missing=() c
  for c in mkarchiso git makepkg repo-add rsvg-convert openssl rsync sudo; do
    command -v "$c" >/dev/null || missing+=("$c")
  done
  ((${#missing[@]} == 0)) || die "missing tools: ${missing[*]}  (sudo pacman -S --needed archiso git base-devel librsvg openssl rsync)"
  [[ -d /usr/share/archiso/configs/releng ]] || die "archiso releng profile not found"
  sudo -v
}

# ---------------------------------------------------------------- HyDE
fetch_hyde() {
  info "fetching HyDE"
  rm -rf "$HYDE_DIR"
  git clone --depth 1 "$HYDE_REPO" "$HYDE_DIR"
}

# first column of a HyDE .lst file, comments and "pkg|condition" suffixes stripped
parse_list() {
  sed -E 's/#.*//; s/\|.*//' "$1" | awk 'NF {print $1}'
}

# ---------------------------------------------------------------- profile
prepare_profile() {
  info "preparing archiso profile"
  if [[ -d "$WORK_DIR" ]]; then
    sudo rm -rf "$MKWORK" "$PROFILE"
  fi
  mkdir -p "$PROFILE" "$OUT_DIR"
  cp -r /usr/share/archiso/configs/releng/. "$PROFILE/"

  sed -i -E \
    -e "s|^iso_name=.*|iso_name=\"${ISO_NAME}\"|" \
    -e 's|^iso_label=.*|iso_label="NIXEL_$(date +%Y%m)"|' \
    -e "s|^iso_publisher=.*|iso_publisher=\"${ISO_PRETTY}\"|" \
    -e "s|^iso_application=.*|iso_application=\"${ISO_PRETTY} Live\"|" \
    -e "s|^install_dir=.*|install_dir=\"${ISO_NAME}\"|" \
    "$PROFILE/profiledef.sh"

  cat >> "$PROFILE/profiledef.sh" <<'EOF'

file_permissions+=(
  ["/usr/local/bin/nixel-live-setup"]="0:0:755"
)
EOF

  # boot menu titles
  find "$PROFILE/syslinux" "$PROFILE/grub" "$PROFILE/efiboot" -type f \
    \( -name '*.cfg' -o -name '*.conf' \) \
    -exec sed -i "s/Arch Linux/${ISO_PRETTY}/g" {} +
}

# ---------------------------------------------------------------- branding
icon_group() {
  cat <<EOF
<defs>
<linearGradient id="tile" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#1A0B2E"/><stop offset="1" stop-color="#07030D"/></linearGradient>
<linearGradient id="rim" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#C084FC"/><stop offset="1" stop-color="${ACCENT}" stop-opacity="0.15"/></linearGradient>
<filter id="glow" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="7"/></filter>
</defs>
<rect x="2" y="2" width="196" height="196" rx="48" fill="url(#tile)" stroke="url(#rim)" stroke-width="3"/>
<g filter="url(#glow)" fill="${ACCENT}" opacity="0.9"><rect x="66" y="66" width="20" height="20" rx="5"/><rect x="90" y="90" width="20" height="20" rx="5"/><rect x="114" y="114" width="20" height="20" rx="5"/></g>
<g fill="#F2F4F8">
<rect x="42" y="42" width="20" height="20" rx="5"/><rect x="42" y="66" width="20" height="20" rx="5"/><rect x="42" y="90" width="20" height="20" rx="5"/><rect x="42" y="114" width="20" height="20" rx="5"/><rect x="42" y="138" width="20" height="20" rx="5"/>
<rect x="138" y="42" width="20" height="20" rx="5"/><rect x="138" y="66" width="20" height="20" rx="5"/><rect x="138" y="90" width="20" height="20" rx="5"/><rect x="138" y="114" width="20" height="20" rx="5"/><rect x="138" y="138" width="20" height="20" rx="5"/>
</g>
<g fill="${ACCENT}"><rect x="66" y="66" width="20" height="20" rx="5"/><rect x="90" y="90" width="20" height="20" rx="5"/><rect x="114" y="114" width="20" height="20" rx="5"/></g>
EOF
}

write_branding() {
  info "generating Nixel branding (logo, wordmark, wallpaper, boot splash)"
  mkdir -p "$BRAND" "$AIROOT/usr/share/pixmaps" "$AIROOT/usr/share/icons/hicolor/scalable/apps" "$AIROOT/usr/share/icons/hicolor/256x256/apps"
  local font="'Space Grotesk','Inter','DejaVu Sans',sans-serif"

  # logo only
  { echo '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200" width="512" height="512">'
    icon_group; echo '</svg>'; } > "$BRAND/logo.svg"

  # name only
  cat > "$BRAND/wordmark.svg" <<EOF
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 900 140" width="900" height="140">
<text x="450" y="108" text-anchor="middle" font-family="${font}" font-size="110" letter-spacing="-3"><tspan font-weight="700" fill="#F2F4F8">Nixel</tspan><tspan font-weight="300" fill="${ACCENT}">Linux</tspan></text>
</svg>
EOF

  # wallpaper (logo + name)
  { echo '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1920 1080" width="1920" height="1080">'
    echo '<defs><radialGradient id="bg" cx="50%" cy="42%" r="60%"><stop offset="0" stop-color="#1A0B2E"/><stop offset="1" stop-color="#000000"/></radialGradient></defs>'
    echo '<rect width="1920" height="1080" fill="url(#bg)"/>'
    echo '<g transform="translate(830,230) scale(1.3)">'; icon_group; echo '</g>'
    echo "<text x=\"960\" y=\"800\" text-anchor=\"middle\" font-family=\"${font}\" font-size=\"120\" letter-spacing=\"-3\"><tspan font-weight=\"700\" fill=\"#F2F4F8\">Nixel</tspan><tspan font-weight=\"300\" fill=\"${ACCENT}\">Linux</tspan></text>"
    echo '</svg>'; } > "$BRAND/wallpaper.svg"

  # syslinux boot splash (640x480)
  { echo '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 640 480" width="640" height="480">'
    echo '<rect width="640" height="480" fill="#000"/>'
    echo '<g transform="translate(260,60) scale(0.6)">'; icon_group; echo '</g>'
    echo "<text x=\"320\" y=\"250\" text-anchor=\"middle\" font-family=\"${font}\" font-size=\"52\" letter-spacing=\"-1\"><tspan font-weight=\"700\" fill=\"#F2F4F8\">Nixel</tspan><tspan font-weight=\"300\" fill=\"${ACCENT}\">Linux</tspan></text>"
    echo '</svg>'; } > "$WORK_DIR/splash.svg"

  rsvg-convert -w 3840 -h 2160 "$BRAND/wallpaper.svg" -o "$BRAND/wallpaper.png"
  rsvg-convert -w 256 -h 256 "$BRAND/logo.svg" -o "$AIROOT/usr/share/icons/hicolor/256x256/apps/nixel.png"
  rsvg-convert -w 640 -h 480 "$WORK_DIR/splash.svg" -o "$PROFILE/syslinux/splash.png"

  cp "$BRAND/logo.svg" "$AIROOT/usr/share/pixmaps/nixel.svg"
  cp "$BRAND/logo.svg" "$AIROOT/usr/share/icons/hicolor/scalable/apps/nixel.svg"
  cp "$BRAND/logo.svg" "$AIROOT/usr/share/icons/hicolor/scalable/apps/distributor-logo-nixel.svg"
}

# ---------------------------------------------------------------- airootfs
setup_airootfs() {
  info "writing live-system configuration"
  local sd="$AIROOT/etc/systemd/system"
  mkdir -p "$AIROOT/etc/sddm.conf.d" "$AIROOT/usr/local/bin" "$AIROOT/opt" \
           "$sd/multi-user.target.wants" "$sd/graphical.target.wants"

  echo "nixel" > "$AIROOT/etc/hostname"

  cat > "$AIROOT/etc/os-release" <<EOF
NAME="${ISO_PRETTY}"
PRETTY_NAME="${ISO_PRETTY}"
ID=nixel
ID_LIKE=arch
BUILD_ID=rolling
ANSI_COLOR="38;2;168;85;247"
LOGO=nixel
EOF
  rm -f "$AIROOT/etc/os-release.bak"

  printf '%s \\r (\\l)\n\n' "${ISO_PRETTY}" > "$AIROOT/etc/issue"
  printf '\n  Welcome to %s - Arch + HyDE (Hyprland).\n  Live user: nixel   password: nixel\n\n' "${ISO_PRETTY}" > "$AIROOT/etc/motd"

  # graphical autologin into Hyprland
  cat > "$AIROOT/etc/sddm.conf.d/10-nixel-autologin.conf" <<'EOF'
[Autologin]
User=nixel
Session=hyprland
Relogin=false
EOF

  ln -sf /usr/lib/systemd/system/graphical.target "$sd/default.target"
  ln -sf /usr/lib/systemd/system/sddm.service "$sd/display-manager.service"

  # NetworkManager replaces the releng networkd/iwd setup
  find "$sd" -type l \( -name 'systemd-networkd*' -o -name 'iwd.service' \) -delete
  for u in NetworkManager bluetooth vmtoolsd vmware-vmblock-fuse qemu-guest-agent spice-vdagentd; do
    ln -sf "/usr/lib/systemd/system/${u}.service" "$sd/multi-user.target.wants/${u}.service"
  done

  # first-boot live user + HyDE setup
  cat > "$sd/nixel-live-setup.service" <<'EOF'
[Unit]
Description=NixelLinux live user and HyDE setup
After=local-fs.target NetworkManager.service
Before=display-manager.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/bin/nixel-live-setup
TimeoutStartSec=1200

[Install]
WantedBy=graphical.target
EOF
  ln -sf /etc/systemd/system/nixel-live-setup.service "$sd/graphical.target.wants/nixel-live-setup.service"

  cat > "$AIROOT/usr/local/bin/nixel-live-setup" <<'EOF'
#!/usr/bin/env bash
# Creates the live user and applies HyDE. Safe to re-run: nixel-live-setup
set -u
exec >>/var/log/nixel-live-setup.log 2>&1
U=nixel
H=/home/$U

if ! id "$U" &>/dev/null; then
  useradd -m -s /usr/bin/zsh -c "NixelLinux Live" "$U"
  for g in wheel audio video input storage optical; do
    getent group "$g" >/dev/null && usermod -aG "$g" "$U"
  done
  echo "$U:nixel" | chpasswd
  echo "$U ALL=(ALL:ALL) NOPASSWD: ALL" > /etc/sudoers.d/10-nixel-live
  chmod 440 /etc/sudoers.d/10-nixel-live
fi

install -d -o "$U" -g "$U" "$H/Pictures/Wallpapers"
install -m644 -o "$U" -g "$U" /usr/share/nixel/branding/wallpaper.png "$H/Pictures/Wallpapers/nixel.png"

if [[ ! -e $H/.nixel-hyde-done ]]; then
  echo "== applying HyDE =="
  rm -rf "$H/HyDE"
  cp -a /opt/HyDE "$H/HyDE"
  chown -R "$U:$U" "$H/HyDE"
  # HyDE restore-only mode; skips package install and theme re-download. Adjust here if upstream changes.
  if sudo -u "$U" env HOME="$H" timeout 900 dbus-run-session \
       bash -c "cd '$H/HyDE/Scripts' && ./install.sh -r -m" </dev/null; then
    touch "$H/.nixel-hyde-done"
    chown "$U:$U" "$H/.nixel-hyde-done"
  else
    echo "HyDE restore failed - see this log. Re-run: sudo nixel-live-setup" 
    printf 'HyDE setup did not finish.\nCheck /var/log/nixel-live-setup.log, then run: sudo nixel-live-setup\n' > "$H/NIXEL-README.txt"
    chown "$U:$U" "$H/NIXEL-README.txt"
  fi
fi

# VM friendliness + Nixel wallpaper inside HyDE themes
if [[ -d $H/.config/hypr ]]; then
  if systemd-detect-virt -q && ! grep -q NIXEL-VM "$H/.config/hypr/userprefs.conf" 2>/dev/null; then
    printf '\n# NIXEL-VM\nenv = WLR_NO_HARDWARE_CURSORS,1\n' >> "$H/.config/hypr/userprefs.conf"
    chown "$U:$U" "$H/.config/hypr/userprefs.conf"
  fi
fi
for d in "$H"/.config/hyde/themes/*/wallpapers; do
  [[ -d $d ]] && install -m644 -o "$U" -g "$U" /usr/share/nixel/branding/wallpaper.png "$d/nixel.png"
done
exit 0
EOF

  info "copying HyDE into the image (/opt/HyDE)"
  rsync -a "$HYDE_DIR/" "$AIROOT/opt/HyDE/"
}

# ---------------------------------------------------------------- packages
collect_packages() {
  info "collecting packages"
  local base=(
    hyprland sddm networkmanager network-manager-applet bluez bluez-utils
    zsh git curl wget jq unzip rsync sudo kitty firefox dolphin
    pipewire pipewire-pulse pipewire-alsa wireplumber
    xdg-desktop-portal-hyprland xdg-desktop-portal-gtk polkit-kde-agent
    qt5-wayland qt6-wayland xdg-user-dirs noto-fonts ttf-jetbrains-mono-nerd
    mesa vulkan-radeon vulkan-intel vulkan-virtio intel-media-driver
    open-vm-tools qemu-guest-agent spice-vdagent
  )
  local wanted=("${base[@]}") f
  for f in pkg_core.lst pkg_extra.lst; do
    if [[ -f "$HYDE_DIR/Scripts/$f" ]]; then
      mapfile -t -O "${#wanted[@]}" wanted < <(parse_list "$HYDE_DIR/Scripts/$f")
    else
      warn "HyDE Scripts/$f not found (upstream layout changed?)"
    fi
  done

  OFFICIAL=(); AUR=()
  local p
  for p in $(printf '%s\n' "${wanted[@]}" | sort -u); do
    if pacman -Si "$p" &>/dev/null; then OFFICIAL+=("$p"); else AUR+=("$p"); fi
  done
  info "${#OFFICIAL[@]} official packages, ${#AUR[@]} not in the official repos"
}

build_aur() {
  ((WITH_AUR)) || { warn "--no-aur: skipping ${#AUR[@]} packages: ${AUR[*]}"; return; }
  ((${#AUR[@]})) || return 0
  info "building AUR packages into a local repo (this takes a while)"
  mkdir -p "$AUR_SRC" "$REPO_DIR"
  local p failed=()
  for p in "${AUR[@]}"; do
    if [[ ! -d "$AUR_SRC/$p" ]]; then
      git clone --depth 1 "https://aur.archlinux.org/${p}.git" "$AUR_SRC/$p" 2>/dev/null \
        || { warn "AUR package not found: $p"; failed+=("$p"); continue; }
    fi
    ( cd "$AUR_SRC/$p" && PKGDEST="$REPO_DIR" makepkg -sf --noconfirm --needed ) \
      || { warn "build failed: $p"; failed+=("$p"); }
  done
  rm -f "$REPO_DIR"/*-debug-*.pkg.tar.*
  if compgen -G "$REPO_DIR/*.pkg.tar.*" >/dev/null; then
    rm -f "$REPO_DIR"/nixel-local.db* "$REPO_DIR"/nixel-local.files*
    repo-add -q "$REPO_DIR/nixel-local.db.tar.zst" "$REPO_DIR"/*.pkg.tar.*
    printf '\n[nixel-local]\nSigLevel = Optional TrustAll\nServer = file://%s\n' "$REPO_DIR" >> "$PROFILE/pacman.conf"
    local f; for f in "$REPO_DIR"/*.pkg.tar.*; do pacman -Qp "$f" | awk '{print $1}'; done >> "$WORK_DIR/aur-built.txt"
    OFFICIAL+=($(sort -u "$WORK_DIR/aur-built.txt"))
  fi
  ((${#failed[@]} == 0)) || warn "skipped (not built): ${failed[*]}"
}

write_packages() {
  printf '%s\n' "${OFFICIAL[@]}" | sort -u >> "$PROFILE/packages.x86_64"
}

# ---------------------------------------------------------------- build
build_iso() {
  info "running mkarchiso (several GB of packages - be patient)"
  sudo mkarchiso -v -w "$MKWORK" -o "$OUT_DIR" "$PROFILE"
  sudo chown -R "$USER": "$OUT_DIR"
  info "done:"
  ls -lh "$OUT_DIR"/${ISO_NAME}-*.iso
}

main() {
  check_env
  if ((CLEAN)) && [[ -d $WORK_DIR ]]; then sudo rm -rf "$WORK_DIR"; fi
  mkdir -p "$WORK_DIR"
  rm -f "$WORK_DIR/aur-built.txt"
  fetch_hyde
  prepare_profile
  write_branding
  setup_airootfs
  collect_packages
  build_aur
  write_packages
  build_iso
}
main
