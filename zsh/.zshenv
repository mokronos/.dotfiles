# One kubeconfig per cluster in ~/.kube/<cluster>.yaml (symlinks allowed), for every zsh including non-interactive ones.
_kubeconfigs=("$HOME"/.kube/*.yaml(N-.))
if (( ${#_kubeconfigs} )); then
    export KUBECONFIG="${(j.:.)_kubeconfigs}"
fi
unset _kubeconfigs
