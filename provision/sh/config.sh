#!/bin/bash

## update the list of hosts
sudo sh -c "echo '127.0.0.1 localhost\n127.0.1.1 vagrant\n' > /etc/hosts"
sudo sh -c "cat /vagrant/hosts.list >> /etc/hosts"

## build TF_CLUSTER dynamically from IP_LIST

# read IP addresses dumped from Vagrant
IP_LIST=($(cat /vagrant/ip.list))
TF_PORT="2000"
workers=()
for ip in "${IP_LIST[@]}"; do
    workers+=("\"$ip:$TF_PORT\"")
done

# join all elements in workers[] with commas
TF_CLUSTER=$(printf '"cluster": { "worker": [ %s ] }' "$(IFS=,; echo "${workers[*]}")")

# determine this node's task index (first IP in IP_LIST has index 0, etc.)
TF_MY_IP=$(hostname -I | awk '{print $2}')
TASK_INDEX=-1
for i in "${!IP_LIST[@]}"; do
    if [[ "${IP_LIST[$i]}" == "$TF_MY_IP" ]]; then
        TASK_INDEX=$i
        break
    fi
done

if [[ "$TASK_INDEX" -lt 0 ]]; then
    echo "Error: This node's IP ($TF_MY_IP) not found in IP_LIST. Aborting."
    exit 1
fi

# build TF_TASK for this node
TF_TASK=$(printf '"task": { "type": "worker", "index": %d }' "$TASK_INDEX")

## build full TF_CONFIG
TF_CONFIG=$(echo '{' "$TF_CLUSTER" ',' "$TF_TASK" '}')

# save variable to be sourced
echo "export TF_CONFIG='$TF_CONFIG'" > /etc/profile.d/tf.sh
echo "export CUDA_VISIBLE_DEVICES='-1'" >> /etc/profile.d/tf.sh

## activate tensorflow virtual env for 'vagrant' user.
echo -e "\nsource ~/miniconda3/bin/activate tf" >> /home/vagrant/.bashrc
