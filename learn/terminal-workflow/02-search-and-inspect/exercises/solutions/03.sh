rg -g '*.yaml' -or '$1' '^\s*max_range:\s*(\S+)' --with-filename --no-heading config | sed 's/:/: /' | sort
