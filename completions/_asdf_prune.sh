_asdf_prune() {
  _arguments \
    '(-h --help)'{-h,--help}'[Show help]' \
    '(-k --keep)'{-k,--keep}'[Keep the N newest release lines of each tool]:count' \
    '(-b --by)'{-b,--by}'[What a release line is]:level:(major minor patch)' \
    '(-a --apply)'{-a,--apply}'[Uninstall the stale versions]' \
    '*:tool:(${(f)"$(asdf plugin list 2>/dev/null)"})' && return 0
}
