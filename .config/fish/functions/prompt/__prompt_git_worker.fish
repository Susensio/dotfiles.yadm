function __prompt_git_worker --argument-names state_var
    __prompt_git_publish $state_var

    # Fetch at most every 5 minutes, then publish again to show ahead/behind.
    set -l fetch_head (command git --no-optional-locks rev-parse --git-path FETCH_HEAD 2>/dev/null)
    or return
    test -z "$(find $fetch_head -mmin -5 2>/dev/null)"
    and command git fetch --quiet 2>/dev/null
    and __prompt_git_publish $state_var
end
