![CI](https://github.com/Jucaralji/mini-nortelog-k8s/actions/workflows/ci.yml/badge.svg)

### Introducción
Versión reducida de los servicios de NorteLog, una empresa ficticia de logística,
desplegada en un clúster local de Kubernetes creado con k3d. Todo el entorno es
declarativo y se levanta con unos pocos comandos.

A reduced version of a fictional logistics company's services running on a local
Kubernetes cluster built with k3d. Fully declarative, reproducible in minutes, and
intended as a DevOps portfolio project.

## Arquitectura


## Tecnologías


## Requisitos previos


## Cómo levantarlo


## Estructura del repositorio


## Pruebas realizadas


## Limitaciones

Con Docker 29 y el almacenamiento containerd, `k3d image import` falla al importar
imágenes multiplataforma (`content digest ... not found`). Por eso `make images` guarda
las imágenes para `linux/amd64` en un archivo temporal y lo importa con `k3d image import`.
Así las cuatro imágenes quedan disponibles en los tres nodos.

## Lo que he aprendido


## Autor y licencia

