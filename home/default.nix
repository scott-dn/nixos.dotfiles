# Home-manager entry point for scott-dang: imports per-tool modules and holds shared packages.
{ pkgs, ... }:
{
  imports = [
    ./alacritty.nix
    ./direnv.nix
    ./git.nix
    ./lazygit.nix
    ./neovim.nix
    ./plasma.nix
    ./ssh.nix
    ./starship.nix
    ./tmux.nix
    ./zsh.nix
  ];

  # Release this home-manager config was first created on; do not change.
  home.stateVersion = "26.11";

  # User packages with no module of their own (CLI tools, fonts, apps).
  home.packages = with pkgs; [
    # --- Docs ---
    man-pages
    man-pages-posix

    # --- C toolchain (pairs with sessionVariables below) ---
    gnumake
    pkg-config
    liburing

    # --- CLI utilities ---
    wget
    curl
    ripgrep
    fd
    fzf
    lsd
    bat
    diff-so-fancy
    less
    unzip
    wl-clipboard
    btop

    # --- Fonts ---
    nerd-fonts.jetbrains-mono

    # --- JS runtime ---
    nodejs_26
    pnpm_12

    # --- Dev tools ---
    terraform
    claude-code
    vscode

    # --- Work apps ---
    google-chrome
    slack
    goldendict-ng

    # --- Personal apps ---
    discord
    proton-vpn
    steam
    vlc
    qbittorrent
  ];

  home.sessionVariables = {
    NIX_CFLAGS_COMPILE = "-isystem ${pkgs.liburing.dev}/include";
    NIX_LDFLAGS = "-L${pkgs.liburing}/lib";
    PKG_CONFIG_PATH = "${pkgs.liburing.dev}/lib/pkgconfig";
  };
}
