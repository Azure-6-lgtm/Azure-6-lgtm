#!/usr/bin/env bash
# Blue-Lavender i3 rice for Arch Linux
# i3 + picom + polybar + kitty + rofi + btop + fastfetch + neovim
# Run as your normal user (not root):  bash bluelavender-rice.sh
set -euo pipefail

if [ "$(id -u)" -eq 0 ]; then
  echo "Run as a normal user, not root." >&2; exit 1
fi
command -v pacman >/dev/null || { echo "This script is for Arch Linux."; exit 1; }

STAMP=$(date +%s)
CFG="$HOME/.config"
backup() { [ -e "$1" ] && cp -a "$1" "$1.bak-$STAMP" && echo "  backed up $1" || true; }

echo "==> Installing packages"
sudo pacman -S --needed --noconfirm \
  xorg-server xorg-xinit xorg-xrandr xorg-xinput xorg-xrdb \
  i3-wm picom polybar rofi feh kitty btop fastfetch neovim firefox \
  brightnessctl maim imagemagick ttf-jetbrains-mono-nerd

echo "==> Creating directories"
mkdir -p "$CFG"/{i3,picom,polybar,kitty,rofi,btop/themes,fastfetch,nvim/colors} \
         "$HOME/Pictures/wallpapers" "$HOME/Pictures/Screenshots"

# ---------------------------------------------------------------------------
# Palette
#   bg        #1e2233   bg-alt   #2b3245   fg      #d5d9f0
#   blue      #8fa8d8   lavender #b4a7e8   muted   #6c7a9c
#   pink      #e0a0b8   green    #a8d8c0   yellow  #e8d8a8   cyan #9fd3e6
# ---------------------------------------------------------------------------

echo "==> Wallpaper (blue-lavender gradient; replace with your own art anytime)"
WALL="$HOME/Pictures/wallpapers/bluelavender.png"
if [ ! -f "$WALL" ]; then
  magick -size 1920x1080 radial-gradient:'#b4a7e8-#5f78a8' "$WALL" 2>/dev/null \
    || convert -size 1920x1080 radial-gradient:'#b4a7e8-#5f78a8' "$WALL"
fi

echo "==> i3"
backup "$CFG/i3/config"
cat > "$CFG/i3/config" <<'EOF'
set $mod Mod4
font pango:JetBrainsMono Nerd Font 10

gaps inner 10
gaps outer 4
default_border pixel 2
default_floating_border pixel 2
floating_modifier $mod

# class            border   bg       text     indicator child_border
client.focused     #b4a7e8  #b4a7e8  #1e2233  #8fa8d8   #b4a7e8
client.focused_inactive #2b3245 #2b3245 #d5d9f0 #2b3245 #2b3245
client.unfocused   #2b3245  #1e2233  #6c7a9c  #2b3245   #2b3245
client.urgent      #e0a0b8  #e0a0b8  #1e2233  #e0a0b8   #e0a0b8

exec_always --no-startup-id feh --bg-scale ~/Pictures/wallpapers/bluelavender.png
exec_always --no-startup-id picom --config ~/.config/picom/picom.conf
exec_always --no-startup-id ~/.config/polybar/launch.sh

# Touchpad (Synaptics) speed - harmless if absent
exec --no-startup-id xinput --set-prop "SynPS/2 Synaptics TouchPad" "libinput Accel Speed" .7

bindsym $mod+Return exec kitty
bindsym $mod+d exec rofi -show drun
bindsym $mod+Shift+q kill
bindsym $mod+space exec kitty --class fetchbox -e sh -c 'fastfetch; read'
bindsym $mod+f fullscreen toggle
bindsym $mod+Shift+space floating toggle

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

bindsym $mod+1 workspace number 1
bindsym $mod+2 workspace number 2
bindsym $mod+3 workspace number 3
bindsym $mod+4 workspace number 4
bindsym $mod+5 workspace number 5
bindsym $mod+Shift+1 move container to workspace number 1
bindsym $mod+Shift+2 move container to workspace number 2
bindsym $mod+Shift+3 move container to workspace number 3
bindsym $mod+Shift+4 move container to workspace number 4
bindsym $mod+Shift+5 move container to workspace number 5

bindsym XF86MonBrightnessDown exec brightnessctl set 10%-
bindsym XF86MonBrightnessUp   exec brightnessctl set +10%
bindsym Print exec maim ~/Pictures/Screenshots/$(date +%s).png

bindsym $mod+Shift+c reload
bindsym $mod+Shift+r restart
bindsym $mod+Shift+e exec i3-nagbar -t warning -m 'Exit i3?' -B 'Yes' 'i3-msg exit'

for_window [class="fetchbox"] floating enable, resize set 560 300
mode "resize" {
  bindsym h resize shrink width 10 px or 10 ppt
  bindsym j resize grow height 10 px or 10 ppt
  bindsym k resize shrink height 10 px or 10 ppt
  bindsym l resize grow width 10 px or 10 ppt
  bindsym Escape mode "default"
  bindsym Return mode "default"
}
bindsym $mod+r mode "resize"
EOF

echo "==> picom"
backup "$CFG/picom/picom.conf"
cat > "$CFG/picom/picom.conf" <<'EOF'
backend = "glx";
vsync = true;

corner-radius = 12;
rounded-corners-exclude = [
  "class_g = 'Polybar'",
  "window_type = 'dock'"
];

shadow = true;
shadow-radius = 14;
shadow-opacity = 0.45;
shadow-offset-x = -10;
shadow-offset-y = -10;
shadow-exclude = [ "class_g = 'Polybar'" ];

blur-method = "dual_kawase";
blur-strength = 6;
blur-background-exclude = [ "window_type = 'dock'" ];

fading = true;
fade-in-step = 0.05;
fade-out-step = 0.05;

inactive-opacity = 1.0;
active-opacity = 1.0;
EOF

echo "==> kitty"
backup "$CFG/kitty/kitty.conf"
cat > "$CFG/kitty/kitty.conf" <<'EOF'
font_family      JetBrainsMono Nerd Font
font_size        10.5
window_padding_width 12
background_opacity 0.72
confirm_os_window_close 0
cursor_shape beam

foreground #d5d9f0
background #1e2233
selection_foreground #1e2233
selection_background #b4a7e8
cursor #b4a7e8
url_color #8fa8d8

color0  #2b3245
color8  #6c7a9c
color1  #e0a0b8
color9  #eab4c8
color2  #a8d8c0
color10 #bde4d0
color3  #e8d8a8
color11 #f0e4be
color4  #8fa8d8
color12 #a6bde6
color5  #b4a7e8
color13 #c6bcf0
color6  #9fd3e6
color14 #b4e0ee
color7  #d5d9f0
color15 #eef0fb
EOF

echo "==> polybar"
backup "$CFG/polybar/config.ini"
BAT=$(ls /sys/class/power_supply 2>/dev/null | grep -m1 '^BAT' || echo BAT0)
cat > "$CFG/polybar/config.ini" <<'EOF'
[colors]
bg      = #cc1e2233
bg-alt  = #2b3245
fg      = #d5d9f0
blue    = #8fa8d8
lav     = #b4a7e8
muted   = #6c7a9c

[bar/main]
bottom = true
width = 100%
height = 24
radius = 0
background = ${colors.bg}
foreground = ${colors.fg}
font-0 = JetBrainsMono Nerd Font:size=9;2
padding-left = 0
padding-right = 2
module-margin = 1
modules-left = i3
modules-right = memory cpu battery date
wm-restack = i3
enable-ipc = true

[module/i3]
type = internal/i3
index-sort = true
label-focused = %index%
label-focused-background = ${colors.lav}
label-focused-foreground = #1e2233
label-focused-padding = 2
label-unfocused = %index%
label-unfocused-foreground = ${colors.muted}
label-unfocused-padding = 2
label-visible = %index%
label-visible-padding = 2
label-urgent = %index%
label-urgent-background = #e0a0b8
label-urgent-foreground = #1e2233
label-urgent-padding = 2

[module/memory]
type = internal/memory
interval = 3
format-prefix = "RAM "
format-prefix-foreground = ${colors.blue}
label = %percentage_used%%

[module/cpu]
type = internal/cpu
interval = 2
format-prefix = "CPU "
format-prefix-foreground = ${colors.lav}
label = %percentage%%

[module/battery]
type = internal/battery
battery = BATX
adapter = AC
full-at = 99
format-charging-prefix = "BAT "
format-discharging-prefix = "BAT "
format-full-prefix = "BAT "
format-charging-prefix-foreground = ${colors.blue}
format-discharging-prefix-foreground = ${colors.blue}
format-full-prefix-foreground = ${colors.blue}
label-charging = %percentage%%+
label-discharging = %percentage%%
label-full = %percentage%%

[module/date]
type = internal/date
interval = 30
date = %H:%M
label = %date%
label-foreground = ${colors.lav}
EOF
sed -i "s/BATX/$BAT/" "$CFG/polybar/config.ini"

backup "$CFG/polybar/launch.sh"
cat > "$CFG/polybar/launch.sh" <<'EOF'
#!/bin/sh
killall -q polybar
while pgrep -u "$UID" -x polybar >/dev/null; do sleep 0.2; done
polybar main >/dev/null 2>&1 &
EOF
chmod +x "$CFG/polybar/launch.sh"

echo "==> rofi"
backup "$CFG/rofi/config.rasi"
cat > "$CFG/rofi/config.rasi" <<'EOF'
configuration { font: "JetBrainsMono Nerd Font 10"; show-icons: false; }
* {
  bg: #1e2233ee; bg-alt: #2b3245; fg: #d5d9f0; accent: #b4a7e8; muted: #6c7a9c;
  background-color: transparent; text-color: @fg;
}
window { width: 480px; background-color: @bg; border: 2px; border-color: @accent; border-radius: 12px; padding: 12px; }
inputbar { background-color: @bg-alt; border-radius: 8px; padding: 8px; children: [prompt, entry]; }
prompt { text-color: @accent; padding: 0 8px 0 0; }
listview { lines: 8; margin: 10px 0 0 0; }
element { padding: 6px 8px; border-radius: 8px; }
element selected { background-color: @accent; text-color: #1e2233; }
EOF

echo "==> btop"
cat > "$CFG/btop/themes/bluelavender.theme" <<'EOF'
theme[main_bg]="#1e2233"
theme[main_fg]="#d5d9f0"
theme[title]="#b4a7e8"
theme[hi_fg]="#b4a7e8"
theme[selected_bg]="#2b3245"
theme[selected_fg]="#d5d9f0"
theme[inactive_fg]="#6c7a9c"
theme[graph_text]="#8fa8d8"
theme[meter_bg]="#2b3245"
theme[proc_misc]="#9fd3e6"
theme[cpu_box]="#8fa8d8"
theme[mem_box]="#b4a7e8"
theme[net_box]="#8fa8d8"
theme[proc_box]="#b4a7e8"
theme[div_line]="#2b3245"
theme[temp_start]="#8fa8d8"
theme[temp_mid]="#b4a7e8"
theme[temp_end]="#e0a0b8"
theme[cpu_start]="#8fa8d8"
theme[cpu_mid]="#b4a7e8"
theme[cpu_end]="#e0a0b8"
theme[free_start]="#8fa8d8"
theme[free_mid]="#9fd3e6"
theme[free_end]="#a8d8c0"
theme[cached_start]="#8fa8d8"
theme[cached_mid]="#b4a7e8"
theme[cached_end]="#c6bcf0"
theme[used_start]="#b4a7e8"
theme[used_mid]="#c6bcf0"
theme[used_end]="#e0a0b8"
theme[available_start]="#8fa8d8"
theme[available_mid]="#9fd3e6"
theme[available_end]="#a8d8c0"
theme[download_start]="#8fa8d8"
theme[download_mid]="#9fd3e6"
theme[download_end]="#b4a7e8"
theme[upload_start]="#b4a7e8"
theme[upload_mid]="#c6bcf0"
theme[upload_end]="#e0a0b8"
EOF
if [ -f "$CFG/btop/btop.conf" ]; then
  backup "$CFG/btop/btop.conf"
  sed -i 's/^color_theme.*/color_theme = "bluelavender"/; s/^theme_background.*/theme_background = False/; s/^rounded_corners.*/rounded_corners = True/' "$CFG/btop/btop.conf"
else
  printf 'color_theme = "bluelavender"\ntheme_background = False\nrounded_corners = True\n' > "$CFG/btop/btop.conf"
fi

echo "==> fastfetch"
backup "$CFG/fastfetch/config.jsonc"
cat > "$CFG/fastfetch/config.jsonc" <<'EOF'
{
  "logo": { "type": "builtin", "source": "arch_small", "color": { "1": "38;2;180;167;232" } },
  "display": { "separator": "  ", "color": { "keys": "38;2;143;168;216", "title": "38;2;180;167;232" } },
  "modules": [
    "title", "separator",
    "os", "host", "uptime", "packages", "shell", "wm", "memory",
    "break", "colors"
  ]
}
EOF

echo "==> neovim colorscheme"
backup "$CFG/nvim/init.lua"
cat > "$CFG/nvim/colors/bluelavender.lua" <<'EOF'
vim.cmd("hi clear")
vim.g.colors_name = "bluelavender"
vim.o.termguicolors = true
vim.o.background = "dark"
local c = { bg="#1e2233", alt="#2b3245", fg="#d5d9f0", blue="#8fa8d8", lav="#b4a7e8",
            muted="#6c7a9c", pink="#e0a0b8", green="#a8d8c0", yellow="#e8d8a8", cyan="#9fd3e6" }
local hl = {
  Normal={fg=c.fg}, NormalFloat={fg=c.fg,bg=c.alt}, CursorLine={bg=c.alt},
  LineNr={fg=c.muted}, CursorLineNr={fg=c.lav}, Visual={bg="#3a4260"},
  StatusLine={fg=c.fg,bg=c.alt}, StatusLineNC={fg=c.muted,bg=c.alt},
  Comment={fg=c.muted,italic=true}, String={fg=c.green}, Number={fg=c.yellow},
  Constant={fg=c.yellow}, Function={fg=c.blue}, Keyword={fg=c.lav}, Statement={fg=c.lav},
  Type={fg=c.cyan}, Identifier={fg=c.fg}, Special={fg=c.pink}, PreProc={fg=c.lav},
  Search={fg=c.bg,bg=c.yellow}, Pmenu={fg=c.fg,bg=c.alt}, PmenuSel={fg=c.bg,bg=c.lav},
  Error={fg=c.pink}, MatchParen={fg=c.lav,bold=true},
}
for g, v in pairs(hl) do vim.api.nvim_set_hl(0, g, v) end
EOF
cat > "$CFG/nvim/init.lua" <<'EOF'
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.expandtab = true
vim.opt.shiftwidth = 2
vim.opt.cursorline = true
vim.cmd.colorscheme("bluelavender")
-- transparent background so picom blur shows through
for _, g in ipairs({ "Normal", "NormalNC", "SignColumn", "EndOfBuffer" }) do
  vim.api.nvim_set_hl(0, g, { bg = "NONE" })
end
EOF

echo "==> Start i3 from tty (.xinitrc)"
if ! grep -qs "exec i3" "$HOME/.xinitrc" 2>/dev/null; then
  backup "$HOME/.xinitrc"
  echo "exec i3" >> "$HOME/.xinitrc"
fi

echo
echo "Done. Log out to a TTY and run:  startx"
echo "Keys: Super+Enter terminal | Super+d launcher | Super+Space fetch | Super+Shift+r restart i3"
echo "Wallpaper: swap ~/Pictures/wallpapers/bluelavender.png with your own art (same filename)."
