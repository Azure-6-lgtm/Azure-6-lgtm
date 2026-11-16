#!/bin/sh
# Arch Linux: remove the old rice, install drivers, build a new i3 rice.
# Run as your normal user (not root):  sh arch-reset-and-rice.sh
#
# What it removes: ONLY the packages the previous rice script installed, plus
# its config folders (backed up first). It does NOT touch your system, kernel,
# bootloader, user files, or anything else.

set -u

say() { printf '\n==> %s\n' "$*"; }

# -------------------------------------------------------------- 1. uninstall
OLD="i3-wm polybar picom kitty feh rofi scrot neovim btop fastfetch xclip brightnessctl ttf-jetbrains-mono-nerd"
FOUND=""
for p in $OLD; do pacman -Qq "$p" >/dev/null 2>&1 && FOUND="$FOUND $p"; done

if [ -n "$FOUND" ]; then
  say "These packages will be removed:$FOUND"
  printf 'Continue? [y/N] '
  read ans
  [ "$ans" = "y" ] || [ "$ans" = "Y" ] || { echo "Cancelled."; exit 0; }
  sudo pacman -Rns --noconfirm $FOUND || true
fi

BK=~/.config-backup-$(date +%s)
mkdir -p "$BK"
for d in i3 polybar picom kitty fastfetch rofi; do
  [ -e ~/.config/$d ] && mv ~/.config/$d "$BK/" || true
done
for f in .Xresources .xinitrc; do
  [ -e ~/$f ] && mv ~/$f "$BK/" || true
done
say "Old configs moved to $BK"

# ----------------------------------------------------------------- 2. drivers
say "Installing base graphics stack"
sudo pacman -S --needed --noconfirm \
  pciutils xorg-server xorg-xinit xorg-xrandr xorg-xrdb xorg-xinput \
  xf86-input-libinput mesa mesa-utils

GPU=$(lspci -nn | grep -Ei 'vga|3d|display')
echo "Detected: $GPU"

if echo "$GPU" | grep -qi intel; then
  say "Intel GPU: installing drivers"
  sudo pacman -S --needed --noconfirm vulkan-intel intel-media-driver
fi
if echo "$GPU" | grep -Eqi 'amd|ati|radeon'; then
  say "AMD GPU: installing drivers"
  sudo pacman -S --needed --noconfirm xf86-video-amdgpu vulkan-radeon libva-mesa-driver
fi
if echo "$GPU" | grep -qi nvidia; then
  say "NVIDIA GPU: installing drivers"
  if pacman -Qq linux >/dev/null 2>&1; then
    sudo pacman -S --needed --noconfirm nvidia nvidia-utils
  else
    sudo pacman -S --needed --noconfirm nvidia-dkms nvidia-utils linux-headers
  fi
fi

say "Installing audio (pipewire)"
sudo pacman -S --needed --noconfirm pipewire pipewire-pulse wireplumber pavucontrol

# tap-to-click + natural touchpad behaviour, system-wide
sudo mkdir -p /etc/X11/xorg.conf.d
sudo tee /etc/X11/xorg.conf.d/40-libinput.conf >/dev/null <<'EOF'
Section "InputClass"
    Identifier "libinput touchpad"
    MatchIsTouchpad "on"
    Driver "libinput"
    Option "Tapping" "on"
    Option "NaturalScrolling" "on"
    Option "DisableWhileTyping" "on"
EndSection
EOF

# --------------------------------------------------------------- 3. new rice
say "Installing rice packages"
sudo pacman -S --needed --noconfirm \
  i3-wm polybar picom kitty feh rofi scrot neovim btop fastfetch xclip \
  brightnessctl imagemagick ttf-jetbrains-mono-nerd

mkdir -p ~/.config/i3 ~/.config/polybar ~/.config/picom ~/.config/kitty \
         ~/.config/fastfetch ~/.config/rofi ~/Pictures/wallpapers ~/Pictures/Screenshots

# Palette ("ink"): bg #0f141c  panel #161c27  fg #dde5f0  dim #6b778c
#                  accent teal #5ec4b6  warm coral #f2a07b  urgent #e56b7f

# --- wallpaper (generated, so transparency has something to show through) ---
magick -size 1920x1080 radial-gradient:'#2c4a6e-#080b12' \
  \( -size 1920x1080 radial-gradient:'#5ec4b655-#00000000' -geometry +500+300 \) \
  -compose screen -composite ~/Pictures/wallpapers/wall.png 2>/dev/null \
  || magick -size 1920x1080 radial-gradient:'#2c4a6e-#080b12' ~/Pictures/wallpapers/wall.png

# ---------------------------------------------------------------- Xresources
cat > ~/.Xresources <<'EOF'
Xft.dpi: 96
Xft.antialias: 1
Xft.hinting: 1
Xft.rgba: rgb
EOF

# ---------------------------------------------------------------------- i3
cat > ~/.config/i3/config <<'EOF'
set $mod Mod1
font pango:JetBrainsMono Nerd Font 10

floating_modifier $mod
default_border pixel 2
default_floating_border pixel 2
hide_edge_borders smart
gaps inner 12
gaps outer 6
gaps top 38

# border  background  text  indicator  child_border
client.focused          #5ec4b6 #0f141c #dde5f0 #5ec4b6 #5ec4b6
client.focused_inactive #2a3446 #0f141c #9aa5ba #2a3446 #2a3446
client.unfocused        #1f2735 #0f141c #6b778c #1f2735 #1f2735
client.urgent           #e56b7f #0f141c #dde5f0 #e56b7f #e56b7f

# autostart
exec_always --no-startup-id feh --bg-fill ~/Pictures/wallpapers/wall.png
exec_always --no-startup-id ~/.config/picom/start.sh
exec_always --no-startup-id ~/.config/polybar/launch.sh
exec --no-startup-id xrdb -merge ~/.Xresources

# apps
bindsym $mod+space exec kitty
bindsym $mod+d exec rofi -show drun
bindsym $mod+q kill
bindsym $mod+Shift+c reload
bindsym $mod+Shift+r restart
bindsym $mod+Shift+e exec i3-nagbar -t warning -m 'Exit i3?' -B 'Yes' 'i3-msg exit'

# compositor toggle
bindsym $mod+p exec --no-startup-id pkill -x picom
bindsym $mod+Shift+p exec --no-startup-id ~/.config/picom/start.sh

# media keys
bindsym Print exec --no-startup-id scrot ~/Pictures/Screenshots/%F_%T.png
bindsym XF86MonBrightnessUp   exec --no-startup-id brightnessctl set 10%+
bindsym XF86MonBrightnessDown exec --no-startup-id brightnessctl set 10%-
bindsym XF86AudioRaiseVolume  exec --no-startup-id pactl set-sink-volume @DEFAULT_SINK@ +5%
bindsym XF86AudioLowerVolume  exec --no-startup-id pactl set-sink-volume @DEFAULT_SINK@ -5%
bindsym XF86AudioMute         exec --no-startup-id pactl set-sink-mute @DEFAULT_SINK@ toggle

# external monitor: auto-detect and extend
bindsym $mod+x exec xrandr --auto

# focus / move
bindsym $mod+h focus left
bindsym $mod+j focus down
bindsym $mod+k focus up
bindsym $mod+l focus right
bindsym $mod+Shift+h move left
bindsym $mod+Shift+j move down
bindsym $mod+Shift+k move up
bindsym $mod+Shift+l move right
bindsym $mod+b split h
bindsym $mod+v split v
bindsym $mod+f fullscreen toggle
bindsym $mod+s layout stacking
bindsym $mod+w layout tabbed
bindsym $mod+e layout toggle split
bindsym $mod+Shift+space floating toggle

# workspaces 1-6
bindsym $mod+1 workspace 1
bindsym $mod+2 workspace 2
bindsym $mod+3 workspace 3
bindsym $mod+4 workspace 4
bindsym $mod+5 workspace 5
bindsym $mod+6 workspace 6
bindsym $mod+Shift+1 move container to workspace 1
bindsym $mod+Shift+2 move container to workspace 2
bindsym $mod+Shift+3 move container to workspace 3
bindsym $mod+Shift+4 move container to workspace 4
bindsym $mod+Shift+5 move container to workspace 5
bindsym $mod+Shift+6 move container to workspace 6

mode "resize" {
    bindsym h resize shrink width 10 px or 10 ppt
    bindsym j resize grow height 10 px or 10 ppt
    bindsym k resize shrink height 10 px or 10 ppt
    bindsym l resize grow width 10 px or 10 ppt
    bindsym Return mode "default"
    bindsym Escape mode "default"
}
bindsym $mod+r mode "resize"
EOF

# ------------------------------------------------------------------- picom
# Main config: GLX with blur. Fallback config: plain xrender, no blur.
# start.sh tries the main one and falls back automatically if it fails.
cat > ~/.config/picom/picom.conf <<'EOF'
backend = "glx";
vsync = true;

corner-radius = 14;
rounded-corners-exclude = [ "window_type = 'dock'" ];

opacity-rule = [
  "78:class_g = 'kitty'",
  "92:class_g = 'Rofi'"
];

blur-method = "dual_kawase";
blur-strength = 5;
blur-background-exclude = [ "window_type = 'dock'" ];

shadow = true;
shadow-radius = 16;
shadow-opacity = 0.4;
shadow-offset-x = -10;
shadow-offset-y = -10;
shadow-exclude = [ "window_type = 'dock'" ];

fading = true;
fade-in-step = 0.05;
fade-out-step = 0.05;
EOF

cat > ~/.config/picom/fallback.conf <<'EOF'
backend = "xrender";
vsync = false;
corner-radius = 12;
rounded-corners-exclude = [ "window_type = 'dock'" ];
opacity-rule = [
  "78:class_g = 'kitty'",
  "92:class_g = 'Rofi'"
];
shadow = false;
fading = false;
EOF

cat > ~/.config/picom/start.sh <<'EOF'
#!/bin/sh
pkill -x picom
sleep 0.3
picom --config ~/.config/picom/picom.conf -b 2>/tmp/picom.log \
  || picom --config ~/.config/picom/fallback.conf -b 2>>/tmp/picom.log
EOF
chmod +x ~/.config/picom/start.sh

# ------------------------------------------------------------------- kitty
cat > ~/.config/kitty/kitty.conf <<'EOF'
font_family      JetBrainsMono Nerd Font
font_size        11.0
window_padding_width 12
background_opacity 0.78
confirm_os_window_close 0
cursor_shape beam

foreground #dde5f0
background #0f141c
selection_foreground #0f141c
selection_background #5ec4b6
cursor #5ec4b6

color0  #1f2735
color8  #3a475e
color1  #e56b7f
color9  #ee8a9a
color2  #7fd1a0
color10 #9be0b6
color3  #e6c27a
color11 #efd495
color4  #6fa3e0
color12 #8fb8ea
color5  #b393e0
color13 #c7aeec
color6  #5ec4b6
color14 #85d6ca
color7  #c3cddc
color15 #eef2f9
EOF

# ------------------------------------------------------------------- rofi
cat > ~/.config/rofi/config.rasi <<'EOF'
configuration { font: "JetBrainsMono Nerd Font 11"; show-icons: false; }
* {
  bg: #0f141cee; fg: #dde5f0; accent: #5ec4b6; dim: #6b778c;
  background-color: transparent; text-color: @fg;
}
window { width: 520px; background-color: @bg; border: 2px; border-color: @accent; border-radius: 14px; }
mainbox { padding: 14px; }
inputbar { padding: 8px 10px; margin: 0 0 10px 0; background-color: #161c27; border-radius: 10px; }
prompt { text-color: @accent; margin: 0 8px 0 0; }
listview { lines: 8; }
element { padding: 8px 10px; border-radius: 8px; }
element selected { background-color: @accent; text-color: #0f141c; }
EOF

# --------------------------------------------------------------- polybar
cat > ~/.config/polybar/config.ini <<'EOF'
[colors]
bg      = #e6161c27
fg      = #dde5f0
dim     = #6b778c
accent  = #5ec4b6
warm    = #f2a07b
urgent  = #e56b7f

[bar/main]
width = 98%
height = 28
offset-x = 1%
offset-y = 8
radius = 14
bottom = false
fixed-center = true
background = ${colors.bg}
foreground = ${colors.fg}
font-0 = JetBrainsMono Nerd Font:size=10;2
padding-left = 2
padding-right = 2
module-margin = 2
modules-left = i3
modules-center = title
modules-right = volume cpu ram battery date
enable-ipc = true

[module/i3]
type = internal/i3
pin-workspaces = true
label-focused = %name%
label-focused-foreground = ${colors.accent}
label-focused-underline = ${colors.accent}
label-focused-padding = 1
label-unfocused = %name%
label-unfocused-foreground = ${colors.dim}
label-unfocused-padding = 1
label-urgent = %name%
label-urgent-foreground = ${colors.urgent}
label-urgent-padding = 1

[module/title]
type = internal/xwindow
label = %title:0:50:...%
label-foreground = ${colors.dim}

[module/volume]
type = internal/pulseaudio
format-volume = VOL <label-volume>
label-volume = %percentage%%
label-muted = VOL muted
label-muted-foreground = ${colors.dim}

[module/cpu]
type = internal/cpu
interval = 2
format = <label>
label = CPU %percentage%%
format-foreground = ${colors.accent}

[module/ram]
type = internal/memory
interval = 3
label = RAM %percentage_used%%
format-foreground = ${colors.warm}

[module/battery]
type = internal/battery
battery = ${env:PB_BAT:BAT0}
adapter = ${env:PB_AC:AC}
full-at = 99
format-charging = BAT <label-charging>
format-discharging = BAT <label-discharging>
format-full = BAT <label-full>
label-charging = %percentage%%+
label-discharging = %percentage%%
label-full = 100%

[module/date]
type = internal/date
interval = 30
date = %a %d %b  %H:%M
label = %date%
EOF

cat > ~/.config/polybar/launch.sh <<'EOF'
#!/bin/sh
pkill -x polybar
sleep 0.3
export PB_BAT=$(ls /sys/class/power_supply 2>/dev/null | grep -m1 '^BAT')
export PB_AC=$(ls /sys/class/power_supply 2>/dev/null | grep -m1 -E '^(AC|ADP)')
polybar main >/tmp/polybar.log 2>&1 &
EOF
chmod +x ~/.config/polybar/launch.sh

# --------------------------------------------------------------- fastfetch
cat > ~/.config/fastfetch/config.jsonc <<'EOF'
{
  "logo": { "type": "builtin", "source": "arch", "color": { "1": "cyan" } },
  "display": { "separator": ": " },
  "modules": ["title", "separator", "os", "host", "kernel", "uptime", "packages", "shell", "wm", "gpu", "memory", "break", "colors"]
}
EOF

# ---------------------------------------------------------------- startx
cat > ~/.xinitrc <<'EOF'
[ -f ~/.Xresources ] && xrdb -merge ~/.Xresources
exec i3
EOF

say "All done."
echo "1. Reboot (needed for new GPU drivers):  sudo reboot"
echo "2. Log in on the TTY and run:  startx"
echo "3. Alt+Space = terminal, Alt+d = launcher, Alt+q = close, Alt+Shift+e = exit"
echo "Old configs: $BK"
echo "If transparency is missing, check /tmp/picom.log"
