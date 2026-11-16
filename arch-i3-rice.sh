#!/bin/sh
# Arch Linux + i3 rice (slate-blue, translucent, rounded, polybar bottom bar)
# Run as your normal user (not root). Put your wallpaper at ~/Pictures/wallpapers/wall.jpg
# Existing configs are backed up to ~/.config-backup-<timestamp> before being replaced.

set -e

sudo pacman -S --needed --noconfirm \
  i3-wm polybar picom kitty feh rofi scrot neovim btop fastfetch xclip \
  brightnessctl xorg-xrandr xorg-xinput xorg-xrdb xorg-xinit \
  ttf-jetbrains-mono-nerd

# ---------------------------------------------------------------- backup
BK=~/.config-backup-$(date +%s)
mkdir -p "$BK"
for d in i3 polybar picom kitty fastfetch; do
  [ -e ~/.config/$d ] && cp -r ~/.config/$d "$BK/" || true
done
[ -e ~/.Xresources ] && cp ~/.Xresources "$BK/" || true
[ -e ~/.xinitrc ] && cp ~/.xinitrc "$BK/" || true

mkdir -p ~/.config/i3 ~/.config/polybar ~/.config/picom ~/.config/kitty \
         ~/.config/fastfetch ~/Pictures/wallpapers ~/Pictures/Screenshots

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
gaps inner 10
gaps outer 4

# colors: border  background  text  indicator  child_border
client.focused          #8f9fcf #1c2230 #d6dcea #8f9fcf #8f9fcf
client.focused_inactive #3a4560 #1c2230 #9aa5c0 #3a4560 #3a4560
client.unfocused        #2c3448 #1c2230 #7d88a6 #2c3448 #2c3448
client.urgent           #d98a9a #1c2230 #d6dcea #d98a9a #d98a9a

# autostart
exec_always --no-startup-id feh --bg-scale ~/Pictures/wallpapers/wall.jpg
exec_always --no-startup-id pkill picom; picom --config ~/.config/picom/picom.conf
exec_always --no-startup-id ~/.config/polybar/launch.sh
exec --no-startup-id xrdb -merge ~/.Xresources
# touchpad: tap to click, natural feel, faster pointer (works with libinput)
exec --no-startup-id sh -c 'for id in $(xinput list --id-only); do xinput list-props $id 2>/dev/null | grep -q "libinput Tapping Enabled (" && { xinput set-prop $id "libinput Tapping Enabled" 1; xinput set-prop $id "libinput Accel Speed" 0.7; }; done'

# apps
bindsym $mod+space exec kitty
bindsym $mod+d exec rofi -show drun
bindsym $mod+q kill
bindsym $mod+Shift+c reload
bindsym $mod+Shift+r restart
bindsym $mod+Shift+e exec i3-nagbar -t warning -m 'Exit i3?' -B 'Yes' 'i3-msg exit'

# wallpapers
bindsym $mod+z exec --no-startup-id feh --bg-scale ~/Pictures/wallpapers/wall.jpg
bindsym $mod+Shift+z exec --no-startup-id feh --bg-scale ~/Pictures/wallpapers/wall2.jpg

# compositor toggle
bindsym $mod+p exec --no-startup-id pkill picom
bindsym $mod+Shift+p exec --no-startup-id picom --config ~/.config/picom/picom.conf

# screenshot / brightness
bindsym Print exec --no-startup-id scrot ~/Pictures/Screenshots/%F_%T.png
bindsym XF86MonBrightnessUp   exec --no-startup-id brightnessctl set 10%+
bindsym XF86MonBrightnessDown exec --no-startup-id brightnessctl set 10%-

# external monitor (run `xrandr` to see your output names, e.g. HDMI-1)
bindsym $mod+x exec xrandr --output HDMI-1 --auto
bindsym $mod+Shift+x exec xrandr --output HDMI-1 --right-of eDP-1 --auto
bindsym $mod+Ctrl+x exec xrandr --output HDMI-1 --off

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
set $ws1 1
set $ws2 2
set $ws3 3
set $ws4 4
set $ws5 5
set $ws6 6
bindsym $mod+1 workspace $ws1
bindsym $mod+2 workspace $ws2
bindsym $mod+3 workspace $ws3
bindsym $mod+4 workspace $ws4
bindsym $mod+5 workspace $ws5
bindsym $mod+6 workspace $ws6
bindsym $mod+Shift+1 move container to workspace $ws1
bindsym $mod+Shift+2 move container to workspace $ws2
bindsym $mod+Shift+3 move container to workspace $ws3
bindsym $mod+Shift+4 move container to workspace $ws4
bindsym $mod+Shift+5 move container to workspace $ws5
bindsym $mod+Shift+6 move container to workspace $ws6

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
cat > ~/.config/picom/picom.conf <<'EOF'
backend = "glx";
vsync = true;

corner-radius = 14;
rounded-corners-exclude = [ "class_g = 'Polybar'" ];

opacity-rule = [
  "80:class_g = 'kitty'",
  "92:class_g = 'Rofi'"
];

blur-method = "dual_kawase";
blur-strength = 6;
blur-background-exclude = [ "class_g = 'Polybar'", "window_type = 'dock'" ];

shadow = true;
shadow-radius = 18;
shadow-opacity = 0.35;
shadow-offset-x = -12;
shadow-offset-y = -12;
shadow-exclude = [ "class_g = 'Polybar'" ];

fading = true;
fade-in-step = 0.04;
fade-out-step = 0.04;
EOF

# ------------------------------------------------------------------- kitty
cat > ~/.config/kitty/kitty.conf <<'EOF'
font_family      JetBrainsMono Nerd Font
font_size        11.0
window_padding_width 10
background_opacity 0.80
confirm_os_window_close 0

foreground #d6dcea
background #1c2230
selection_foreground #1c2230
selection_background #8f9fcf
cursor #b9c4ea

color0  #2c3448
color8  #4a5573
color1  #d98a9a
color9  #e6a3b1
color2  #8fc4a8
color10 #a8d6bd
color3  #d9c48a
color11 #e6d6a3
color4  #7d9bd1
color12 #9bb4e3
color5  #a99bd6
color13 #c0b4e6
color6  #7cc0cf
color14 #9bd3de
color7  #c9d0e3
color15 #eef1fa
EOF

# --------------------------------------------------------------- polybar
# Linux has /proc and /sys, so polybar's built-in modules work directly.
cat > ~/.config/polybar/config.ini <<'EOF'
[colors]
bg       = #cc1c2230
fg       = #d6dcea
dim      = #6c7794
accent   = #8f9fcf
urgent   = #d98a9a

[bar/main]
width = 100%
height = 26
bottom = true
background = ${colors.bg}
foreground = ${colors.fg}
font-0 = JetBrainsMono Nerd Font:size=10;2
padding-left = 1
padding-right = 2
module-margin = 2
modules-left = i3
modules-center = title
modules-right = ram cpu battery date
separator = |
separator-foreground = ${colors.dim}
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
label = %title:0:60:...%

[module/ram]
type = internal/memory
interval = 3
format = RAM <label>
label = %percentage_used%%

[module/cpu]
type = internal/cpu
interval = 2
format = CPU <label>
label = %percentage%%

[module/battery]
type = internal/battery
; run `ls /sys/class/power_supply` and change if yours isn't BAT0/AC
battery = BAT0
adapter = AC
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
date = %H:%M
label = %date%
EOF

cat > ~/.config/polybar/launch.sh <<'EOF'
#!/bin/sh
pkill polybar
sleep 0.3
polybar main >/dev/null 2>&1 &
EOF
chmod +x ~/.config/polybar/launch.sh

# --------------------------------------------------------------- fastfetch
cat > ~/.config/fastfetch/config.jsonc <<'EOF'
{
  "logo": { "type": "builtin", "source": "arch", "color": { "1": "blue" } },
  "display": { "separator": ": " },
  "modules": [
    "title", "separator",
    "os", "host", "uptime", "packages", "shell", "wm", "memory",
    "break", "colors"
  ]
}
EOF

# ---------------------------------------------------------------- startx
# If you log in from a TTY, `startx` will launch i3.
# (Skip this if you use a display manager like lightdm/sddm.)
cat > ~/.xinitrc <<'EOF'
[ -f ~/.Xresources ] && xrdb -merge ~/.Xresources
exec i3
EOF

echo "Done. Add a wallpaper at ~/Pictures/wallpapers/wall.jpg, then run 'startx' (or pick i3 in your display manager)."
echo "Old configs were backed up to $BK"
