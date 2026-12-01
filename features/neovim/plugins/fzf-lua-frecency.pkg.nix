{
  vimUtils,
  fetchgit,
}:
vimUtils.buildVimPlugin {
  pname = "fzf-lua-frecency";
  version = "2026-11-14";
  src = fetchgit {
    url = "https://github.com/elanmed/fzf-lua-frecency.nvim";
    rev = "8bc61658653d2e74cf7d7fb0e12cb09f42d4aeeb";
    sha256 = "sha256-k15lDiOKLoC04KATNa9g+04+Q9IXMW9OrwTThM6AEVs=";
  };
  meta.homepage = "https://github.com/elanmed/fzf-lua-frecency.nvim";
}
