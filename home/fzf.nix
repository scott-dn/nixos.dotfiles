# fzf with zsh integration: Ctrl-R fuzzy history search (plus Ctrl-T files, Alt-C cd).
{ ... }:
{
  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };
}
