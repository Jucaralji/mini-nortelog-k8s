# RB-01 — Despliegue desde cero

## Requisitos

- Docker en marcha
- k3d v5.9.0 o superior
- kubectl v1.35 o superior
- make
- 8 GB de RAM disponibles en WSL

## Procedimiento

1. Clonar el repositorio y entrar en él.

   ```bash
   git clone https://github.com/Jucaralji/mini-nortelog-k8s.git
   cd mini-nortelog-k8s
   ```

2. Crear el fichero de entorno y poner una contraseña real.

   ```bash
   cp .env.example .env
   ```

3. Crear el clúster, el Secret, desplegar y probar.

   ```bash
   make cluster
   make secret
   make deploy
   make test
   ```

   Opcional, para no depender de Docker Hub:

   ```bash
   make images
   ```

4. Abrir las tres URLs en el navegador:

   - http://web.nortelog.localhost:8080
   - http://envios.nortelog.localhost:8080
   - http://adminer.nortelog.localhost:8080

## Comprobaciones

```bash
kubectl get nodes
kubectl get pods -n mini-nortelog
kubectl get ingress -n mini-nortelog
```

Los tres nodos deben estar `Ready`, los cuatro Deployments con sus Pods `Running` y el
Ingress con los tres hosts.

## Si algo falla

| Síntoma | Causa probable | Solución |
|---|---|---|
| `namespaces "mini-nortelog" not found` | El namespace no existe | `kubectl apply -f k8s/namespace.yaml` |
| Pods en `ImagePullBackOff` | Imagen mal etiquetada o sin red | Revisar la etiqueta y `make images` |
| `404` de Traefik | `Host` incorrecto o Ingress mal aplicado | `kubectl describe ingress -n mini-nortelog` |
| `000` en las tres URLs | Traefik caído o nodo parado | `kubectl get pods -n kube-system` |
| PostgreSQL en `CrashLoopBackOff` | Secret ausente o PVC mal montado | `kubectl logs -n mini-nortelog deploy/postgres` |
| `content digest ... not found` al importar imágenes | Docker 29 con almacenamiento containerd | `make images` ya guarda un tar de `linux/amd64` y lo importa como archivo |
| `deployments.apps "traefik" not found` en la CI | Traefik aún no instalado | Esperar al Job `helm-install-traefik` antes de comprobar las URLs |

## Limpieza

```bash
make destroy
```
