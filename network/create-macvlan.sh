#!/usr/bin/env bash
set -e
docker network create -d macvlan \
  --subnet="${MACVLAN_SUBNET:-192.168.1.0/24}" --gateway="${MACVLAN_GATEWAY:-192.168.1.1}" \
  --ip-range="${MACVLAN_IP_RANGE:-192.168.1.224/27}" \
  -o "parent=${MACVLAN_PARENT:-enp3s0}" \
  direct-ip-macvlan
