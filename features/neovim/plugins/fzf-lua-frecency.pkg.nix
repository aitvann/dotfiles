{
  vimUtils,
  fetchgit,
}:
vimUtils.buildVimPlugin {
  pname = "fzf-lua-frecency";
  version = "2026-01-25";
  src = fetchgit {
    url = "https://github.com/elanmed/fzf-lua-frecency.nvim";
    rev = "5726403e132fe8699d670c7ef8d59dbed887b4e6";
    sha256 = "sha256-VUH5DFjk026IyIs9uOZp7+YW+k1xFdH8w9rCUe+fln0=";
  };
  meta.homepage = "https://github.com/elanmed/fzf-lua-frecency.nvim";
}
