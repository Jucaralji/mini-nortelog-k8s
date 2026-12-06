.DEFAULT_GOAL := help
SHELL := /bin/bash

CLUSTER   ?= mini-nortelog
NAMESPACE ?= mini-nortelog
DOMAIN    ?= nortelog.localhost
PORT      ?= 8080
ENV_FILE  ?= .env

WEB_IMAGE      := nginx:1.27.4-alpine
ENVIOS_IMAGE   := traefik/whoami:v1.11.0
POSTGRES_IMAGE := postgres:16.4-alpine
ADMINER_IMAGE  := adminer:4.8.1
IMAGES := $(WEB_IMAGE) $(ENVIOS_IMAGE) $(POSTGRES_IMAGE) $(ADMINER_IMAGE)

.PHONY: help cluster secret deploy test images stop start destroy status logs

help: ## Muestra los objetivos disponibles
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-10s\033[0m %s\n", $$1, $$2}'

cluster: ## Crea el clúster de k3d a partir de k3d/cluster.yaml
	k3d cluster create --config k3d/cluster.yaml

secret: ## Crea o actualiza el Secret de PostgreSQL desde .env
	@test -f $(ENV_FILE) || { echo "ERROR: falta $(ENV_FILE). Ejecuta: cp .env.example .env"; exit 1; }
	kubectl apply -f k8s/namespace.yaml
	kubectl create secret generic postgres-credentials \
		--namespace $(NAMESPACE) \
		--from-env-file=$(ENV_FILE) \
		--dry-run=client -o yaml | kubectl apply -f -

deploy: ## Despliega todo con kustomize y espera a que esté listo
	@kubectl get secret postgres-credentials --namespace $(NAMESPACE) >/dev/null 2>&1 \
		|| { echo "ERROR: falta el Secret. Ejecuta: make secret"; exit 1; }
	kubectl apply -k k8s/
	kubectl rollout status deployment/web --namespace $(NAMESPACE) --timeout=180s
	kubectl rollout status deployment/envios --namespace $(NAMESPACE) --timeout=180s
	kubectl rollout status deployment/postgres --namespace $(NAMESPACE) --timeout=180s
	kubectl rollout status deployment/adminer --namespace $(NAMESPACE) --timeout=180s

test: ## Comprueba que las 3 URLs responden
	@for host in web envios adminer; do \
		code=$$(curl -s -o /dev/null -w '%{http_code}' -H "Host: $$host.$(DOMAIN)" http://localhost:$(PORT)); \
		if [ "$$code" = "200" ]; then \
			echo "OK    $$host.$(DOMAIN) -> HTTP $$code"; \
		else \
			echo "FALLO $$host.$(DOMAIN) -> HTTP $$code"; exit 1; \
		fi; \
	done


# Docker 29 con containerd rompe k3d image import con imágenes multiplataforma.
# Se guarda un tar solo de linux/amd64 y se importa como archivo.
images: ## Descarga las imágenes y las importa al clúster
	docker pull $(WEB_IMAGE)
	docker pull $(ENVIOS_IMAGE)
	docker pull $(POSTGRES_IMAGE)
	docker pull $(ADMINER_IMAGE)
	docker save --platform linux/amd64 -o images.tar $(IMAGES)
	k3d image import --mode direct --cluster $(CLUSTER) images.tar
	rm -f images.tar

stop: ## Para el clúster sin borrarlo
	k3d cluster stop $(CLUSTER)

start: ## Arranca el clúster parado
	k3d cluster start $(CLUSTER)

destroy: ## Borra el clúster
	k3d cluster delete $(CLUSTER)

status: ## Muestra nodos, pods, servicios e ingress
	kubectl get nodes -o wide
	kubectl get pods,svc,ingress --namespace $(NAMESPACE) -o wide

logs: ## Muestra los últimos logs de un servicio: make logs SERVICE=web
	kubectl logs --namespace $(NAMESPACE) -l app=$(SERVICE) --tail=50
