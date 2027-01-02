configs
=======

Ansible playbooks
-----------------

```
$ ansible-playbook playbooks/laptop.yml -e "var_user=$USER var_home=/home/$USER" --ask-become-pass
$ ansible-playbook playbooks/asahi.yml -e "var_user=$USER var_home=/home/$USER" -e trusted_wifi_ssid=<ssid> --ask-become-pass
```

- `-e trusted_wifi_ssid=<ssid>` is optional: when provided, that Wi-Fi profile is assigned to the `FedoraWorkstation` firewalld zone (`ssh`, `mdns`, and ports `1025-65535/tcp+udp`), while other networks use `drop` with only `dhcpv6-client` enabled; when omitted, the NetworkManager assignment step is skipped.
