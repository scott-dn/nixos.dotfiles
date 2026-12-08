# tmux: truecolor passthrough, mouse, arrow-key pane navigation, top status bar.
{ pkgs, ... }:
let
  # The cpu and battery plugins are not loaded via programs.tmux.plugins: they
  # substitute their #{...} placeholders into status-right at load time, and
  # home-manager emits plugin loading before extraConfig. Calling the scripts
  # directly makes the order irrelevant.
  cpu = "${pkgs.tmuxPlugins.cpu}/share/tmux-plugins/cpu/scripts";
  battery = "${pkgs.tmuxPlugins.battery}/share/tmux-plugins/battery/scripts";
in
{
  programs.tmux = {
    enable = true;

    # Default is "screen", which has no 256-colour or italics support.
    terminal = "tmux-256color";

    shell = "${pkgs.zsh}/bin/zsh";

    mouse = true;
    escapeTime = 10; # ms; low so <Esc> in nvim is not read as a sequence
    focusEvents = true; # lets nvim see FocusGained/FocusLost (autoread, autosave)

    extraConfig = ''
      # Tell tmux the outer terminal does 24-bit colour, otherwise themes get
      # quantised to 256 colours. terminal-features is the tmux 3.2+ spelling.
      set -as terminal-features ",*:RGB"

      # Pane navigation without the vi keys.
      bind-key Up    select-pane -U
      bind-key Down  select-pane -D
      bind-key Left  select-pane -L
      bind-key Right select-pane -R

      # Status bar at the top, window list centred, metrics on the right.
      # Colours are base46's onedark palette, the same one nvim and alacritty use:
      # 22262e statusline_bg, 2d3139 lightbg, abb2bf fg, b6bdca bright, 61afef accent.
      set -g status-position top
      set -g status-interval 5
      set -g status-justify centre
      set -g status-style "fg=#abb2bf,bg=#22262e"

      # Left: pane index.
      set -g status-left-length 90
      set -g status-left "#[fg=#1e222a,bg=#61afef,bold]  #P  "

      # Middle: window list. The active one reads by its blue background.
      setw -g window-status-format "#[fg=#b6bdca,bg=#22262e] #I #W "
      setw -g window-status-current-format "#[fg=#1e222a,bg=#61afef,bold]  #I #W  "
      # tmux 3.8 defaults the current window to underscore; the blue block is enough.
      setw -g window-status-current-style "none"

      # Right: date, time, cpu, mem, disk, battery.
      set -g status-right-length 120
      set -g status-right "#[fg=#abb2bf,bg=#2d3139] 📅 %-d %b %Y - %H:%M │ CPU(🧠) #(${cpu}/cpu_percentage.sh) │ Mem(📝) #(${cpu}/ram_percentage.sh) │ Disk(💾) #(df -h / | awk 'NR==2{print $5}') │ 🔋 #(${battery}/battery_percentage.sh) "
    '';
  };
}
