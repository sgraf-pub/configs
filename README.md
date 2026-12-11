configs
=======

Ansible playbooks
-----------------

```
$ ansible-playbook playbooks/laptop.yml -e "var_user=$USER var_home=/home/$USER" --ask-become-pass
```
