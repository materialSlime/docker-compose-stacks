STACKS := traefik bind core immich-app arr monitoring portainer
s ?= $(STACKS)

-include network/.env
export MACVLAN_PARENT MACVLAN_SUBNET MACVLAN_GATEWAY MACVLAN_IP_RANGE BIND_NETWORK_SUBNET

.PHONY: help network up down pull ps logs check

help:
	@echo "make up | down | pull | ps | check | logs s=arr"


network:
	@docker network inspect traefik > /dev/null 2>&1 || ./network/create-traefik.sh
	@docker network inspect direct-ip-macvlan > /dev/null 2>&1 || ./network/create-macvlan.sh
	@docker network inspect bind_default > /dev/null 2>&1 || docker network create --driver bridge --subnet "$${BIND_NETWORK_SUBNET:-172.19.0.0/16}" --label com.docker.compose.project=bind --label com.docker.compose.network=default bind_default
	# @docker network connect --ip 192.168.1.241 direct-ip-macvlan twingate-practical-crocodile
	# @docker network connect traefik twingate-wandering-hawk

up: network
	@for d in $(s); do \
		echo "Starting $$d"; \
		(cd $$d && docker compose up -d ) || exit 1; \
	done

down:
	@for d in $$(echo $(s) | tr " " "\n" | tac); do \
		echo "Stoping $$d"; \
		(cd $$d && docker compose down); \
	done

pull:
	@for d in $(s); do \
		echo "Pulling for $$d"; \
		(cd $$d && docker compose pull) || exit 1; \
	done

ps:
	@ docker ps --format="table {{.Names}}\t{{.Status}}\t{{.Ports}}"

check:
	@for d in $(s); do \
		if [ -f "$$d/.env.example" ] && [ ! -f "$$d/.env" ]; then \
			echo "Missing $$d/.env; copy $$d/.env.example and configure it" >&2; exit 1; \
		fi; \
		(cd "$$d" && docker compose config -q) && echo "OK $$d" || exit 1; \
	done
	@duplicates=$$(for file in */.env; do \
		[ -f "$$file" ] || continue; \
		awk -F= '/^[A-Z_]+_IP=.+/ {print $$2}' "$$file"; \
	done | sort | uniq -d); \
	if [ -n "$$duplicates" ]; then \
		printf '%s\nDUPLICATE IP above!\n' "$$duplicates"; exit 1; \
	fi; echo "OK NO DUPLICATE IPs"

logs:
	@cd $(s) && docker compose logs -f --tail=50
