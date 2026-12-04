#!/bin/sh
# Managed by the Rex devcontainer feature.
if [ -n "${REX_BLOCK:-}" ] && [ -r /workspaces/.codespaces/shared/.env-secrets ]; then
    case "$-" in
        *x*) _rex_codespaces_xtrace=1; set +x ;;
        *) _rex_codespaces_xtrace=0 ;;
    esac
    while IFS= read -r _rex_codespaces_line || [ -n "$_rex_codespaces_line" ]; do
        case "$_rex_codespaces_line" in *=*) ;; *) continue ;; esac
        _rex_codespaces_key=${_rex_codespaces_line%%=*}
        case "$_rex_codespaces_key" in ''|[0-9]*|*[!a-zA-Z0-9_]*) continue ;; esac
        if _rex_codespaces_value=$(printf '%s' "${_rex_codespaces_line#*=}" | base64 -d && printf '.'); then
            _rex_codespaces_value=${_rex_codespaces_value%.}
            export "$_rex_codespaces_key=$_rex_codespaces_value"
        fi
    done < /workspaces/.codespaces/shared/.env-secrets
    unset _rex_codespaces_line _rex_codespaces_key _rex_codespaces_value
    if [ "$_rex_codespaces_xtrace" = 1 ]; then
        unset _rex_codespaces_xtrace
        set -x
    else
        unset _rex_codespaces_xtrace
    fi
fi
