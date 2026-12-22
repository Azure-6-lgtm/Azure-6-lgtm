#!/usr/bin/env bash
# Tokyo Night i3 rice for a minimal Arch Linux install.
# Usage: ./arch-i3-rice.sh /path/to/wallpaper [--no-autostart]
# Run as your normal user (with sudo rights), with a working network.
set -euo pipefail

die() { printf '\e[31merror:\e[0m %s\n' "$*" >&2; exit 1; }
say() { printf '\e[34m==>\e[0m %s\n' "$*"; }

WALL="" AUTOSTART=1
for a in "$@"; do
  case $a in
    --no-autostart) AUTOSTART=0 ;;
    *) WALL=$a ;;
  esac
done

[[ $EUID -ne 0 ]] || die "run as your normal user, not root"
[[ -f /etc/arch-release ]] || die "this script is for Arch Linux"
command -v sudo >/dev/null || die "install sudo first (as root: pacman -S sudo, then add your user to wheel)"
[[ -n $WALL && -f $WALL ]] || die "usage: $0 /path/to/wallpaper [--no-autostart]"

CFG=$HOME/.config
WALLDIR=$HOME/Pictures/wallpapers
BACKUP=$HOME/.rice-backup-$(date +%Y%m%d-%H%M%S)

# ---------------------------------------------------------------- packages
say "Installing packages (full system upgrade first)"
sudo pacman -Syu --needed --noconfirm \
  xorg-server xorg-xinit xorg-xrandr xorg-xinput xorg-xrdb xorg-xset mesa \
  i3-wm i3lock polybar picom rofi kitty feh dunst libnotify \
  neovim git ripgrep xclip chromium \
  fastfetch btop figlet maim brightnessctl \
  pipewire pipewire-pulse wireplumber libpulse \
  ttf-jetbrains-mono-nerd noto-fonts noto-fonts-cjk noto-fonts-emoji

# ---------------------------------------------------------------- backup
say "Backing up existing configs to $BACKUP"
mkdir -p "$BACKUP"
for p in .config/{i3,polybar,picom,rofi,kitty,nvim,fastfetch,btop,dunst,rice-chromium} \
         .config/chromium-flags.conf .xinitrc .bashrc .bash_profile; do
  if [[ -e $HOME/$p ]]; then
    mkdir -p "$BACKUP/$(dirname "$p")"
    cp -a "$HOME/$p" "$BACKUP/$p"
  fi
done

mkdir -p "$CFG"/{i3,polybar,picom,rofi,kitty,nvim,fastfetch,btop,dunst} \
         "$CFG"/rice-chromium/{theme,newtab} \
         "$HOME/.local/bin" "$WALLDIR" "$HOME/Pictures/Screenshots"

ext=${WALL##*.}
cp -f "$WALL" "$WALLDIR/current.tmp"
mv -f "$WALLDIR/current.tmp" "$WALLDIR/rice.$ext"
ln -sfn "$WALLDIR/rice.$ext" "$CFG/i3/wallpaper"

# ---------------------------------------------------------------- i3
say "Writing i3 config"
cat > "$CFG/i3/config" <<'EOF'
# i3 config file (v4)
set $mod Mod4
font pango:JetBrainsMono Nerd Font 9
floating_modifier $mod

gaps inner 10
default_border pixel 0
default_floating_border pixel 0

#                       border  bg      text    indicator
client.focused          #7aa2f7 #7aa2f7 #1a1b26 #7aa2f7
client.focused_inactive #1a1b26 #1a1b26 #a9b1d6 #1a1b26
client.unfocused        #1a1b26 #1a1b26 #565f89 #1a1b26

exec_always --no-startup-id feh --no-fehbg --bg-fill ~/.config/i3/wallpaper
exec --no-startup-id picom --config ~/.config/picom/picom.conf
exec_always --no-startup-id ~/.config/polybar/launch.sh
exec --no-startup-id dunst
exec --no-startup-id xrdb -merge ~/.Xresources

# apps
bindsym $mod+space exec kitty
bindsym $mod+Return exec kitty
bindsym $mod+b exec chromium
bindsym $mod+d exec --no-startup-id rofi -show drun
bindsym $mod+Tab exec --no-startup-id rofi -show window
bindsym $mod+Escape exec --no-startup-id ~/.local/bin/rice-power
bindsym $mod+w exec --no-startup-id ~/.local/bin/rice-wallpaper
bindsym $mod+o exec --no-startup-id ~/.local/bin/rice-showcase

# picom toggle
bindsym $mod+k exec --no-startup-id pkill -x picom
bindsym $mod+p exec --no-startup-id picom --config ~/.config/picom/picom.conf

# hardware keys
bindsym XF86MonBrightnessDown exec --no-startup-id brightnessctl set 10%-
bindsym XF86MonBrightnessUp exec --no-startup-id brightnessctl set +10%
bindsym XF86AudioRaiseVolume exec --no-startup-id wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+
bindsym XF86AudioLowerVolume exec --no-startup-id wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-
bindsym XF86AudioMute exec --no-startup-id wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
bindsym Print exec --no-startup-id maim ~/Pictures/Screenshots/$(date +%F_%H-%M-%S).png

# windows
bindsym $mod+q kill
bindsym $mod+f fullscreen toggle
bindsym $mod+Shift+space floating toggle
bindsym $mod+a focus mode_toggle
bindsym $mod+h split h
bindsym $mod+v split v
bindsym $mod+e layout toggle split

bindsym $mod+Left focus left
bindsym $mod+Down focus down
bindsym $mod+Up focus up
bindsym $mod+Right focus right
bindsym $mod+Shift+Left move left
bindsym $mod+Shift+Down move down
bindsym $mod+Shift+Up move up
bindsym $mod+Shift+Right move right

bindsym $mod+1 workspace number 1
bindsym $mod+2 workspace number 2
bindsym $mod+3 workspace number 3
bindsym $mod+4 workspace number 4
bindsym $mod+5 workspace number 5
bindsym $mod+6 workspace number 6
bindsym $mod+Shift+1 move container to workspace number 1
bindsym $mod+Shift+2 move container to workspace number 2
bindsym $mod+Shift+3 move container to workspace number 3
bindsym $mod+Shift+4 move container to workspace number 4
bindsym $mod+Shift+5 move container to workspace number 5
bindsym $mod+Shift+6 move container to workspace number 6

mode "resize" {
    bindsym Left  resize shrink width 5 px or 5 ppt
    bindsym Down  resize grow height 5 px or 5 ppt
    bindsym Up    resize shrink height 5 px or 5 ppt
    bindsym Right resize grow width 5 px or 5 ppt
    bindsym Escape mode "default"
    bindsym Return mode "default"
}
bindsym $mod+r mode "resize"

bindsym $mod+Shift+c reload
bindsym $mod+Shift+r restart
bindsym $mod+Shift+e exec --no-startup-id ~/.local/bin/rice-power

# showcase windows (mod+o)
for_window [class="^rice-fetch$"] floating enable, resize set 44 ppt 38 ppt, move position 55 ppt 3 ppt
for_window [class="^rice-banner$"] floating enable, resize set 42 ppt 20 ppt, move position 1 ppt 73 ppt
EOF

# ---------------------------------------------------------------- picom
say "Writing picom config"
cat > "$CFG/picom/picom.conf" <<'EOF'
backend = "glx";
vsync = true;

corner-radius = 12;

blur-method = "dual_kawase";
blur-strength = 6;
blur-background = true;

shadow = true;
shadow-radius = 14;
shadow-opacity = 0.45;
shadow-offset-x = -14;
shadow-offset-y = -14;

fading = true;
fade-delta = 4;

rules: (
  { match = "window_type = 'dock'";    corner-radius = 0; shadow = false; },
  { match = "window_type = 'desktop'"; corner-radius = 0; shadow = false; blur-background = false; },
  { match = "class_g = 'Chromium' && !fullscreen"; opacity = 0.93; },
  { match = "fullscreen"; corner-radius = 0; },
  { match = "class_g = 'maim' || class_g = 'slop'"; blur-background = false; shadow = false; }
);
EOF

# ---------------------------------------------------------------- polybar
say "Writing polybar config"
cat > "$CFG/polybar/config.ini" <<'EOF'
[colors]
bg = #c824283b
bg-active = #66565f89
fg = #c0caf5
dim = #565f89
blue = #7aa2f7
red = #f7768e

[bar/main]
monitor = ${env:MONITOR:}
bottom = true
width = 100%
height = 24
background = ${colors.bg}
foreground = ${colors.fg}
font-0 = JetBrainsMono Nerd Font:size=9;3
line-size = 2
padding-right = 1
module-margin = 0
separator = " | "
separator-foreground = ${colors.dim}
modules-left = i3
modules-center = title
modules-right = ${env:RIGHT_MODULES:volume memory cpu date}
enable-ipc = true
cursor-click = pointer

[module/i3]
type = internal/i3
pin-workspaces = true
format = <label-state> <label-mode>
label-focused = %index%
label-focused-background = ${colors.bg-active}
label-focused-underline = ${colors.blue}
label-focused-padding = 1
label-unfocused = %index%
label-unfocused-padding = 1
label-visible = %index%
label-visible-padding = 1
label-urgent = %index%
label-urgent-background = ${colors.red}
label-urgent-padding = 1
label-mode = %mode%
label-mode-foreground = ${colors.red}

[module/title]
type = internal/xwindow
label = %{F#7aa2f7}󰖯%{F-} %title:0:60:...%
label-empty = %{F#7aa2f7}󰖯%{F-} ~

[module/volume]
type = internal/pulseaudio
format-volume = <label-volume>
label-volume = %{F#7aa2f7}VOL%{F-} %percentage%%
label-muted = muted
label-muted-foreground = ${colors.dim}

[module/memory]
type = internal/memory
interval = 2
label = %{F#7aa2f7}RAM%{F-} %percentage_used%%

[module/cpu]
type = internal/cpu
interval = 2
label = %{F#7aa2f7}CPU%{F-} %percentage:2%%

[module/battery]
type = internal/battery
battery = ${env:BATTERY:BAT0}
adapter = ${env:ADAPTER:AC}
label-charging = %{F#7aa2f7}CHR%{F-} %percentage%%
label-discharging = %{F#7aa2f7}BAT%{F-} %percentage%%
label-full = %{F#7aa2f7}BAT%{F-} %percentage%%
label-low = %{F#f7768e}BAT %percentage%%%{F-}

[module/date]
type = internal/date
interval = 5
date = %H:%M
label = %date%
label-foreground = ${colors.blue}
EOF

cat > "$CFG/polybar/launch.sh" <<'EOF'
#!/usr/bin/env bash
pkill -x polybar
while pgrep -x polybar >/dev/null; do sleep 0.2; done

bat="" ac=""
for d in /sys/class/power_supply/*; do
  [[ -r $d/type ]] || continue
  case $(<"$d/type") in
    Battery) [[ -z $bat && ${d##*/} == BAT* ]] && bat=${d##*/} ;;
    Mains)   ac=${d##*/} ;;
  esac
done
export RIGHT_MODULES="volume memory cpu date"
if [[ -n $bat ]]; then
  export BATTERY=$bat ADAPTER=${ac:-AC} RIGHT_MODULES="volume memory cpu battery date"
fi

for m in $(polybar --list-monitors | cut -d: -f1); do
  MONITOR=$m polybar main >/tmp/polybar-$m.log 2>&1 &
done
EOF
chmod +x "$CFG/polybar/launch.sh"

# ---------------------------------------------------------------- kitty
say "Writing kitty config"
cat > "$CFG/kitty/kitty.conf" <<'EOF'
font_family      JetBrainsMono Nerd Font
font_size        9.5
window_padding_width 12
background_opacity 0.82
confirm_os_window_close 0
enable_audio_bell no
cursor_shape beam

background #24283b
foreground #c0caf5
selection_background #364a82
selection_foreground #c0caf5
cursor #c0caf5

color0  #15161e
color8  #565f89
color1  #f7768e
color9  #f7768e
color2  #9ece6a
color10 #9ece6a
color3  #e0af68
color11 #e0af68
color4  #7aa2f7
color12 #7aa2f7
color5  #bb9af7
color13 #bb9af7
color6  #7dcfff
color14 #7dcfff
color7  #a9b1d6
color15 #c0caf5
EOF

# ---------------------------------------------------------------- rofi
say "Writing rofi theme and menus"
cat > "$CFG/rofi/config.rasi" <<'EOF'
configuration {
    modi: "drun,run,window";
    show-icons: true;
    display-drun: "apps";
    display-run: "run";
    display-window: "win";
    drun-display-format: "{name}";
}
@theme "~/.config/rofi/tokyo.rasi"
EOF
cat > "$CFG/rofi/tokyo.rasi" <<'EOF'
* {
    bg: #24283bd9;
    fg: #c0caf5;
    dim: #565f89;
    blue: #7aa2f7;
    sel: #565f8966;
    background-color: transparent;
    text-color: @fg;
    font: "JetBrainsMono Nerd Font 10";
}
window    { width: 32%; background-color: @bg; border-radius: 12px; }
mainbox   { padding: 12px; spacing: 10px; children: [ inputbar, message, listview ]; }
inputbar  { padding: 8px 10px; spacing: 10px; background-color: @sel; border-radius: 8px; children: [ prompt, entry ]; }
prompt    { text-color: @blue; }
entry     { placeholder: "search..."; placeholder-color: @dim; }
message   { padding: 4px 10px; }
listview  { lines: 8; fixed-height: false; scrollbar: false; spacing: 4px; }
element   { padding: 6px 10px; spacing: 10px; border-radius: 8px; }
element selected  { background-color: @sel; text-color: @blue; }
element-icon      { size: 18px; }
element-text      { text-color: inherit; }
EOF

cat > "$HOME/.local/bin/rice-power" <<'EOF'
#!/usr/bin/env bash
choice=$(printf '%s\n' "󰌾  lock" "󰤄  suspend" "󰍃  logout" "󰜉  reboot" "󰐥  shutdown" |
  rofi -dmenu -i -p power -theme-str 'window { width: 18%; } listview { lines: 5; } entry { placeholder: ""; }')
case $choice in
  *lock)     i3lock -c 24283b ;;
  *suspend)  i3lock -c 24283b && systemctl suspend ;;
  *logout)   i3-msg exit ;;
  *reboot)   systemctl reboot ;;
  *shutdown) systemctl poweroff ;;
esac
EOF

cat > "$HOME/.local/bin/rice-wallpaper" <<'EOF'
#!/usr/bin/env bash
dir=$HOME/Pictures/wallpapers
pick=$(find "$dir" -maxdepth 1 -type f -printf '%f\n' | sort | rofi -dmenu -i -p wallpaper) || exit 0
[[ -f $dir/$pick ]] || exit 0
ln -sfn "$dir/$pick" "$HOME/.config/i3/wallpaper"
feh --no-fehbg --bg-fill "$HOME/.config/i3/wallpaper"
EOF

# ---------------------------------------------------------------- fetch box + banner
say "Writing fastfetch box and showcase scripts"
cat > "$CFG/fastfetch/arch.txt" <<'EOF'
            /\
           /  \
          /    \
         /      \
        /   ,,   \
       /   |  |   \
      /_-''    ''-_\
     /              \
EOF
cat > "$CFG/fastfetch/config.jsonc" <<'EOF'
{
  "logo": {
    "source": "~/.config/fastfetch/arch.txt",
    "type": "file",
    "color": { "1": "blue" },
    "padding": { "top": 2, "left": 1, "right": 3 }
  },
  "display": { "separator": ": ", "color": { "keys": "blue" } },
  "modules": [
    "break",
    { "type": "title", "format": "      {#1;4;34}USER: {user-name}@{host-name}{#}" },
    { "type": "custom", "format": "┌──────────────────────────────┐" },
    { "type": "os",       "key": "  OS",       "format": "{name} {arch}" },
    { "type": "host",     "key": "  Host",     "format": "{name}" },
    { "type": "uptime",   "key": "  Uptime" },
    { "type": "packages", "key": "  Packages" },
    { "type": "shell",    "key": "  Shell",    "format": "{pretty-name} {version}" },
    { "type": "wm",       "key": "  WM",       "format": "{pretty-name}" },
    { "type": "memory",   "key": "  Memory",   "format": "{used} / {total}" },
    { "type": "custom", "format": "└──────────────────────────────┘" },
    "break",
    { "type": "colors", "symbol": "circle", "paddingLeft": 6 }
  ]
}
EOF

cat > "$HOME/.local/bin/rice-banner" <<'EOF'
#!/usr/bin/env bash
clear
tput civis
printf '\e[34m'
figlet -w 100 "Arch Linux"
printf '\e[0m'
exec sleep infinity
EOF

cat > "$HOME/.local/bin/rice-showcase" <<'EOF'
#!/usr/bin/env bash
kitty --class rice-fetch -o font_size=8.5 bash -c 'fastfetch; exec bash' &
kitty --class rice-banner -o font_size=8.5 ~/.local/bin/rice-banner &
EOF
chmod +x "$HOME"/.local/bin/rice-{power,wallpaper,banner,showcase}

# ---------------------------------------------------------------- btop + dunst
cat > "$CFG/btop/btop.conf" <<'EOF'
color_theme = "tokyo-night"
theme_background = False
rounded_corners = True
graph_symbol = "braille"
shown_boxes = "cpu mem net proc"
EOF
cat > "$CFG/dunst/dunstrc" <<'EOF'
[global]
    font = JetBrainsMono Nerd Font 9
    origin = top-right
    offset = (12, 12)
    corner_radius = 12
    frame_width = 0
    gap_size = 6
[urgency_low]
    background = "#24283bd9"
    foreground = "#c0caf5"
[urgency_normal]
    background = "#24283bd9"
    foreground = "#c0caf5"
[urgency_critical]
    background = "#f7768ee6"
    foreground = "#1a1b26"
    timeout = 0
EOF

# ---------------------------------------------------------------- neovim
say "Writing neovim config"
cat > "$CFG/nvim/init.lua" <<'EOF'
vim.g.mapleader = " "
local o = vim.opt
o.number = true
o.termguicolors = true
o.showmode = false
o.laststatus = 3
o.cmdheight = 0
o.wrap = true
o.expandtab = true
o.shiftwidth = 4
o.tabstop = 4
o.ignorecase = true
o.smartcase = true
o.clipboard = "unnamedplus"
o.fillchars = { eob = " " }

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable",
    "https://github.com/folke/lazy.nvim.git", lazypath })
end
o.rtp:prepend(lazypath)

require("lazy").setup({
  {
    "folke/tokyonight.nvim",
    priority = 1000,
    config = function()
      require("tokyonight").setup({
        style = "storm",
        transparent = true,
        styles = { sidebars = "transparent", floats = "transparent" },
      })
      vim.cmd.colorscheme("tokyonight")
    end,
  },
  {
    "brenoprata10/nvim-highlight-colors",
    opts = { render = "virtual", virtual_symbol = "■", virtual_symbol_position = "inline" },
  },
  {
    "nvim-lualine/lualine.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
      local c = { bg = "#2f3449", dark = "#1a1b26", fg = "#c0caf5",
                  blue = "#7aa2f7", red = "#f7768e", green = "#9ece6a" }
      local function icon(glyph, colour)
        return { function() return glyph end, color = { fg = c.dark, bg = colour },
                 separator = { left = "\u{e0b6}", right = "" }, padding = { left = 0, right = 1 } }
      end
      local function text(fn)
        return { fn, color = { fg = c.fg, bg = c.bg }, separator = { right = "\u{e0b4}" } }
      end
      local mode = { a = { fg = c.dark, bg = c.blue, gui = "bold" },
                     b = { fg = c.fg, bg = c.bg }, c = { fg = c.fg, bg = "NONE" } }
      require("lualine").setup({
        options = {
          theme = { normal = mode, insert = mode, visual = mode,
                    replace = mode, command = mode, inactive = mode },
          globalstatus = true,
          component_separators = "",
          section_separators = { left = "", right = "" },
        },
        sections = {
          lualine_a = { { "mode", icon = "\u{e62b}", separator = { right = "\u{e0bc}" } } },
          lualine_b = { { "filename", separator = { right = "\u{e0bc}" } } },
          lualine_c = {},
          lualine_x = {},
          lualine_y = {
            icon("\u{f024b}", c.red),
            text(function() return vim.fn.fnamemodify(vim.fn.getcwd(), ":t") end),
          },
          lualine_z = {
            icon("\u{e612}", c.green),
            text(function() return vim.fn.line(".") .. "/" .. vim.fn.col(".") end),
          },
        },
      })
    end,
  },
}, { change_detection = { enabled = false } })
EOF

# ---------------------------------------------------------------- chromium
say "Writing chromium theme and new tab page"
cat > "$CFG/rice-chromium/theme/manifest.json" <<'EOF'
{
  "manifest_version": 3,
  "name": "Tokyo Night Rice",
  "version": "1.0",
  "theme": {
    "colors": {
      "frame": [26, 27, 38],
      "frame_inactive": [26, 27, 38],
      "toolbar": [36, 40, 59],
      "tab_text": [192, 202, 245],
      "tab_background_text": [86, 95, 137],
      "bookmark_text": [192, 202, 245],
      "toolbar_button_icon": [122, 162, 247],
      "omnibox_background": [47, 52, 73],
      "omnibox_text": [192, 202, 245],
      "ntp_background": [36, 40, 59],
      "ntp_text": [192, 202, 245]
    }
  }
}
EOF
cat > "$CFG/rice-chromium/newtab/manifest.json" <<'EOF'
{
  "manifest_version": 3,
  "name": "Rice New Tab",
  "version": "1.0",
  "chrome_url_overrides": { "newtab": "tab.html" }
}
EOF
cat > "$CFG/rice-chromium/newtab/tab.html" <<'EOF'
<!doctype html>
<meta charset="utf-8">
<title>New Tab</title>
<style>
  body { margin:0; height:100vh; display:flex; flex-direction:column; gap:28px;
         align-items:center; justify-content:center; background:#24283b;
         color:#c0caf5; font:15px "JetBrainsMono Nerd Font", monospace; }
  h1 { margin:0; font-size:42px; color:#7aa2f7; }
  form { width:min(560px, 80vw); }
  input { box-sizing:border-box; width:100%; padding:14px 18px; border:0; border-radius:10px;
          background:#2f3449; color:inherit; font:inherit; outline:none; }
  input:focus { box-shadow:0 0 0 2px #7aa2f7; }
</style>
<h1>Chromium</h1>
<form action="https://duckduckgo.com/">
  <input name="q" placeholder="Search with DuckDuckGo" autocomplete="off">
</form>
EOF
cat > "$CFG/chromium-flags.conf" <<EOF
--force-dark-mode
--load-extension=$CFG/rice-chromium/theme,$CFG/rice-chromium/newtab
EOF

# ---------------------------------------------------------------- session
say "Setting up shell and startx"
cat > "$HOME/.xinitrc" <<'EOF'
[ -f ~/.Xresources ] && xrdb -merge ~/.Xresources
xset s 600 600
exec i3
EOF
touch "$HOME/.Xresources" "$HOME/.bashrc"

if ! grep -q '# >>> rice >>>' "$HOME/.bashrc"; then
  cat >> "$HOME/.bashrc" <<'EOF'

# >>> rice >>>
export PATH="$HOME/.local/bin:$PATH"
export EDITOR=nvim
PS1='\[\e[34m\]ARCH \w \$ \[\e[0m\]'
# <<< rice <<<
EOF
fi

# login shells must keep loading .bashrc
if [[ ! -f $HOME/.bash_profile ]]; then
  echo '[[ -f ~/.bashrc ]] && . ~/.bashrc' > "$HOME/.bash_profile"
fi
if (( AUTOSTART )) && ! grep -q 'exec startx' "$HOME/.bash_profile"; then
  echo '[[ -z $DISPLAY && $XDG_VTNR == 1 ]] && exec startx' >> "$HOME/.bash_profile"
fi

# touchpad: tap to click
sudo mkdir -p /etc/X11/xorg.conf.d
sudo tee /etc/X11/xorg.conf.d/30-touchpad.conf >/dev/null <<'EOF'
Section "InputClass"
    Identifier "touchpad"
    MatchIsTouchpad "on"
    Driver "libinput"
    Option "Tapping" "on"
    Option "AccelSpeed" "0.5"
EndSection
EOF

say "Installing neovim plugins"
nvim --headless "+Lazy! sync" +qa || say "plugin sync failed; open nvim later and run :Lazy sync"

say "Done. Backup of old files: $BACKUP"
say "Reboot (or run 'startx' from a TTY). Mod = Super. mod+o opens the fetch box layout."
