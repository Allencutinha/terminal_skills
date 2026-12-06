cd "$(dirname "$0")/../../examples"
cp ssh_config /tmp/ssh_config_ex
printf '\nHost trainbox\n  HostName trainbox.lab.example-av.net\n  User allen\n  ProxyJump bastion\n' >> /tmp/ssh_config_ex
ssh -F /tmp/ssh_config_ex -G trainbox 2>/dev/null | grep -E '^(hostname|proxyjump) '
