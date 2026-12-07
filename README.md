![CI](https://github.com/Jucaralji/mini-nortelog-k8s/actions/workflows/ci.yml/badge.svg)

# mini-nortelog-k8s

## Qué es

Versión reducida de los servicios de NorteLog, una empresa ficticia de logística,
desplegada en un clúster local de Kubernetes creado con k3d. Todo el entorno es
declarativo y se levanta con unos pocos comandos.

A reduced version of a fictional logistics company's services running on a local
Kubernetes cluster built with k3d. Fully declarative, reproducible in minutes, and
intended as a DevOps portfolio project.

## Arquitectura

### Exterior: Windows, WSL y contenedores de k3d

```text
┌────────────────────────── Windows ──────────────────────────┐
│  Navegador: http://web.nortelog.localhost:8080              │
└──────────────────────────────┬──────────────────────────────┘
                               │ localhost:8080 (reenvío WSL2)
┌──────────────────────────────▼──────────────────────────────┐
│ WSL2 · Ubuntu                                               │
│  ┌─────────────────────── Docker ────────────────────────┐  │
│  │  k3d-mini-nortelog-serverlb   (publica el 8080)       │  │
│  │    ├── k3d-mini-nortelog-server-0                     │  │
│  │    ├── k3d-mini-nortelog-agent-0                      │  │
│  │    └── k3d-mini-nortelog-agent-1                      │  │
│  └───────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
```

### Interior del clúster

```text
Ingress (Traefik)
 ├── web.nortelog.localhost     → Service web     → 2 Pods nginx
 ├── envios.nortelog.localhost  → Service envios  → 3 Pods whoami
 └── adminer.nortelog.localhost → Service adminer → 1 Pod adminer
                                                       │
Service postgres ← 1 Pod postgres ← PVC 1Gi (local-path)

Secret postgres-credentials → Pod postgres
ConfigMap web-content       → Pods web
```

## Tecnologías

| Herramienta | Para qué |
|---|---|
| k3d | Crear el clúster local con nodos que son contenedores |
| K3s | Distribución ligera de Kubernetes |
| Traefik | Ingress incluido en K3s; enruta por nombre de host |
| nginx | Servidor de la web corporativa |
| traefik/whoami | Servicio simulado que devuelve el nombre del Pod |
| PostgreSQL | Base de datos persistente |
| Adminer | Interfaz web para consultar PostgreSQL |
| kustomize | Agrupar y aplicar los manifiestos |
| make | Ciclo de vida del proyecto |
| GitHub Actions | Validación y despliegue en un clúster limpio |

## Requisitos previos

Probado en WSL2 con Ubuntu 26.04 (12 vCPU, 7,6 GB de RAM).

| Herramienta | Versión probada | Para qué |
|---|---|---|
| Docker | 29.1.3 | motor donde corren los nodos de k3d |
| k3d | v5.9.0 | crear y gestionar el clúster |
| K3s | v1.35.10 | Kubernetes dentro de los nodos |
| kubectl | v1.35.11 | desplegar y consultar recursos |
| make | 4.3 | ejecutar el ciclo de vida (opcional si usas los comandos manuales) |
| git | 2.53 | clonar el repositorio |

```bash
sudo apt install -y make
```

Se recomiendan **8 GB de RAM** para WSL: 1 server + 2 agents + PostgreSQL.

## Cómo levantarlo

### Con Makefile (recomendado)

```bash
cp .env.example .env
make cluster secret deploy test
```

`make images` es opcional: descarga las cuatro imágenes y las importa en el clúster para
no depender de Docker Hub.

| Comando | Qué hace |
|---|---|
| `make cluster` | Crea el clúster con `k3d/cluster.yaml` |
| `make secret` | Crea o actualiza el Secret de PostgreSQL desde `.env` |
| `make images` | Descarga las imágenes y las importa en los nodos |
| `make deploy` | Aplica los manifiestos y espera a los 4 rollouts |
| `make test` | Comprueba que las 3 URLs responden `200` |
| `make status` | Muestra nodos, pods, servicios e ingress |
| `make logs SERVICE=web` | Últimos logs de un servicio |
| `make stop` / `make start` | Para o arranca el clúster sin borrarlo |
| `make destroy` | Borra el clúster y sus volúmenes |

Las tres URLs quedan en:

- http://web.nortelog.localhost:8080
- http://envios.nortelog.localhost:8080
- http://adminer.nortelog.localhost:8080

### Sin Makefile

```bash
cp .env.example .env
k3d cluster create --config k3d/cluster.yaml
kubectl apply -f k8s/namespace.yaml
kubectl create secret generic postgres-credentials -n mini-nortelog --from-env-file=.env
kubectl apply -k k8s/
kubectl rollout status deployment/web -n mini-nortelog
kubectl rollout status deployment/envios -n mini-nortelog
kubectl rollout status deployment/postgres -n mini-nortelog
kubectl rollout status deployment/adminer -n mini-nortelog
curl -s -o /dev/null -w "%{http_code}\n" -H "Host: web.nortelog.localhost" http://localhost:8080
curl -s -o /dev/null -w "%{http_code}\n" -H "Host: envios.nortelog.localhost" http://localhost:8080
curl -s -o /dev/null -w "%{http_code}\n" -H "Host: adminer.nortelog.localhost" http://localhost:8080
```

## Estructura del repositorio

```text
mini-nortelog-k8s/
├── README.md
├── LICENSE
├── Makefile
├── .gitignore
├── .gitattributes
├── .env.example
├── .yamllint
├── .gitleaks.toml
├── k3d/
│   └── cluster.yaml
├── k8s/
│   ├── kustomization.yaml
│   ├── namespace.yaml
│   ├── ingress.yaml
│   ├── web/
│   ├── envios/
│   ├── postgres/
│   └── adminer/
├── docs/
│   ├── pruebas.md
│   └── adr/
│       └── 001-k3d.md
├── runbooks/
│   └── RB-01-despliegue-desde-cero.md
└── .github/workflows/
    └── ci.yml
```

## Pruebas realizadas

Se han ejecutado siete pruebas: autorreparación, reparto de carga, escalado,
actualización y rollback, caída de nodo, persistencia en tres niveles y reconstrucción
total. Los comandos y las salidas están en [docs/pruebas.md](docs/pruebas.md).

La reconstrucción completa desde cero (`make destroy` y volver a levantar todo) tarda
**55 segundos** con las imágenes ya descargadas.

## Limitaciones

- **k3d no es producción:** todos los nodos comparten un solo host; no hay tolerancia a
  fallos de hardware.
- **`local-path` es almacenamiento local:** los datos viven dentro del contenedor del
  nodo y se pierden al borrar el clúster.
- **PostgreSQL tiene una sola réplica:** no hay alta disponibilidad ni conmutación.
- **Traefik tiene una sola réplica:** la caída del nodo donde corre deja sin servicio las
  tres URLs hasta que Kubernetes lo reprograma (unos 3 minutos en las pruebas).
- **Sin TLS:** todo va por HTTP en local.
- **Sin políticas de red ni multi-tenant:** no es un entorno compartido.

Con Docker 29 y el almacenamiento containerd, `k3d image import` falla al importar
imágenes multiplataforma (`content digest ... not found`). Por eso `make images` guarda
las imágenes para `linux/amd64` en un archivo temporal y lo importa con `k3d image import`.
Así las cuatro imágenes quedan disponibles en los tres nodos.

## Lo que he aprendido

He entendido que Kubernetes no ejecuta comandos, sino que reconcilia un estado deseado, y
que por eso los ficheros YAML son la fuente de verdad. He comprobado en primera persona
cómo un Deployment repone un Pod en segundos y cómo un nodo caído tarda minutos en
recuperarse, y he visto que la pieza más frágil no era la base de datos sino el Ingress.
También he aprendido a separar secretos del repositorio y a medir la persistencia en sus
tres niveles. Como mejora, añadiría varias réplicas de Traefik con antiafinidad, TLS con
cert-manager y un almacenamiento de red en lugar de `local-path`.

## Autor y licencia

Proyecto formativo de **Juan Carlos Álvarez Jiménez**. La empresa NorteLog es ficticia.
Distribuido bajo licencia [MIT](LICENSE).
