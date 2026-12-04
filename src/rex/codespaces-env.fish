# Managed by the Rex devcontainer feature.
if set -q REX_BLOCK; and test -n "$REX_BLOCK"; and test -r /workspaces/.codespaces/shared/.env-secrets
    begin
        set -l fish_trace
        while read -l line; or test -n "$line"
            set -l parts (string split -m 1 '=' -- "$line")
            if test (count $parts) -ne 2
                continue
            end
            set -l key "$parts[1]"
            if not string match -rq '^[a-zA-Z_][a-zA-Z0-9_]*$' -- "$key"
                continue
            end
            if set -l value (printf '%s' "$parts[2]" | base64 -d | string collect --no-trim-newlines --allow-empty
                    test $pipestatus[2] -eq 0)
                if test "$key" = PATH
                    for entry in (string split ':' -- "$value")
                        if test -n "$entry"; and not contains -- "$entry" $PATH
                            set -gx PATH $PATH "$entry"
                        end
                    end
                    continue
                end
                set -gx -- "$key" "$value"
            end
        end </workspaces/.codespaces/shared/.env-secrets
    end
end
