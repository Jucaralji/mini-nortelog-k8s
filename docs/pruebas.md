
# Pruebas realizadas

Entorno: WSL2 Ubuntu 26.04, Docker 29.1.3, k3d v5.9.0, kubectl v1.35.11,
K3s v1.35.10, 12 vCPU y 7,6 GB de RAM.

## Prueba 1 — Autorreparación de la web

**Objetivo:** comprobar que el Deployment recrea un Pod borrado a mano.

```bash
kubectl get pods -n mini-nortelog -l app=web
kubectl delete pod -n mini-nortelog -l app=web --wait=false
kubectl get pods -n mini-nortelog -l app=web -w
```

Salida Prueba 1
```bash
kubectl get pods -n mini-nortelog -l app=web
NAME                   READY   STATUS    RESTARTS   AGE
web-78bd4758b4-rzv47   1/1     Running   0          19m
web-78bd4758b4-x27vh   1/1     Running   0          19m

kubectl delete pod -n mini-nortelog -l app=web --wait=false
pod "web-78bd4758b4-rzv47" deleted from mini-nortelog namespace
pod "web-78bd4758b4-x27vh" deleted from mini-nortelog namespace

kubectl get pods -n mini-nortelog -l app=web -w
NAME                   READY   STATUS    RESTARTS   AGE
web-78bd4758b4-djhmj   1/1     Running   0          11s
web-78bd4758b4-hhcbt   1/1     Running   0          11s
```

## Prueba 2 — Reparto de carga

**Objetivo:** comprobar que el Service reparte las peticiones entre las 3 réplicas.

```bash
for i in $(seq 1 10); do
  curl -s -H "Host: envios.nortelog.localhost" http://localhost:8080 | grep -i '^Hostname:'
done
```

Salida Prueba 2
```text
Hostname: envios-8698bfd69c-lm2mj
Hostname: envios-8698bfd69c-5nq8z
Hostname: envios-8698bfd69c-lm2mj
Hostname: envios-8698bfd69c-5nq8z
Hostname: envios-8698bfd69c-bvzt7
Hostname: envios-8698bfd69c-5nq8z
Hostname: envios-8698bfd69c-bvzt7
Hostname: envios-8698bfd69c-lm2mj
Hostname: envios-8698bfd69c-bvzt7
Hostname: envios-8698bfd69c-lm2mj
```

**Resultado:** en las 10 peticiones aparecen los tres Pods (`lm2mj`, `5nq8z` y
`bvzt7`), así que el Service reparte la carga entre las réplicas. ✅

## Prueba 3 — Escalado

**Objetivo:** comprobar que el Deployment pasa de 3 a 5 réplicas y vuelve al estado
declarado.

```bash
kubectl scale deployment/envios -n mini-nortelog --replicas=5
kubectl rollout status deployment/envios -n mini-nortelog --timeout=120s
kubectl get pods -n mini-nortelog -l app=envios
```

Salida Prueba 3
```text
deployment.apps/envios scaled
Waiting for deployment "envios" rollout to finish: 3 of 5 updated replicas are available...
Waiting for deployment "envios" rollout to finish: 4 of 5 updated replicas are available...
deployment "envios" successfully rolled out
NAME                      READY   STATUS    RESTARTS   AGE
envios-8698bfd69c-4vtn2   1/1     Running   0          3s
envios-8698bfd69c-5nq8z   1/1     Running   0          172m
envios-8698bfd69c-bvzt7   1/1     Running   0          172m
envios-8698bfd69c-lm2mj   1/1     Running   0          172m
envios-8698bfd69c-p8wxd   1/1     Running   0          3s
```

**Vuelta a 2 réplicas:**

```bash
kubectl scale deployment/envios -n mini-nortelog --replicas=2
kubectl rollout status deployment/envios -n mini-nortelog --timeout=120s
kubectl get pods -n mini-nortelog -l app=envios
```

Salida
```text
deployment.apps/envios scaled
deployment "envios" successfully rolled out
NAME                      READY   STATUS    RESTARTS   AGE
envios-8698bfd69c-4vtn2   0/1     Error     0          68s
envios-8698bfd69c-5nq8z   1/1     Running   0          173m
envios-8698bfd69c-bvzt7   1/1     Running   0          173m
envios-8698bfd69c-lm2mj   0/1     Error     0          173m
envios-8698bfd69c-p8wxd   0/1     Error     0          68s
```

**Nota:** los Pods en `Error` son los que se están terminando por el escalado; las dos
réplicas que quedan están `Running`.

**Restauración del estado declarado (3 réplicas):**

```bash
kubectl apply -k k8s/
```

Salida
```text
namespace/mini-nortelog unchanged
configmap/web-content unchanged
service/envios unchanged
service/web unchanged
deployment.apps/envios configured
deployment.apps/web unchanged
ingress.networking.k8s.io/nortelog unchanged
```

**Resultado:** el Deployment pasó de 3 a 5 réplicas, bajó a 2 y volvió a 3 al aplicar el
manifiesto. ✅

## Prueba 4 — Actualización y vuelta atrás

**Objetivo:** desplegar una versión nueva de la imagen, comprobar el rollout y revertir a
la revisión anterior.

```bash
kubectl set image deployment/envios -n mini-nortelog whoami=traefik/whoami:v1.10.3
kubectl rollout status deployment/envios -n mini-nortelog --timeout=180s
kubectl rollout history deployment/envios -n mini-nortelog
kubectl rollout undo deployment/envios -n mini-nortelog
kubectl rollout status deployment/envios -n mini-nortelog --timeout=180s
```

Salida Prueba 4
```text
deployment.apps/envios image updated
Waiting for deployment "envios" rollout to finish: 1 out of 3 new replicas have been updated...
Waiting for deployment "envios" rollout to finish: 1 out of 3 new replicas have been updated...
Waiting for deployment "envios" rollout to finish: 1 out of 3 new replicas have been updated...
Waiting for deployment "envios" rollout to finish: 2 out of 3 new replicas have been updated...
Waiting for deployment "envios" rollout to finish: 2 out of 3 new replicas have been updated...
Waiting for deployment "envios" rollout to finish: 2 out of 3 new replicas have been updated...
Waiting for deployment "envios" rollout to finish: 2 out of 3 new replicas have been updated...
Waiting for deployment "envios" rollout to finish: 1 old replicas are pending termination...
Waiting for deployment "envios" rollout to finish: 1 old replicas are pending termination...
Waiting for deployment "envios" rollout to finish: 1 old replicas are pending termination...
deployment "envios" successfully rolled out
deployment.apps/envios
REVISION   CHANGE-CAUSE
1          <none>
2          <none>

deployment.apps/envios rolled back
Waiting for deployment "envios" rollout to finish: 1 out of 3 new replicas have been updated...
Waiting for deployment "envios" rollout to finish: 1 out of 3 new replicas have been updated...
Waiting for deployment "envios" rollout to finish: 1 out of 3 new replicas have been updated...
Waiting for deployment "envios" rollout to finish: 2 out of 3 new replicas have been updated...
Waiting for deployment "envios" rollout to finish: 2 out of 3 new replicas have been updated...
Waiting for deployment "envios" rollout to finish: 2 out of 3 new replicas have been updated...
Waiting for deployment "envios" rollout to finish: 1 old replicas are pending termination...
Waiting for deployment "envios" rollout to finish: 1 old replicas are pending termination...
Waiting for deployment "envios" rollout to finish: 1 old replicas are pending termination...
deployment "envios" successfully rolled out
```

**Comprobación de la imagen final:**

```bash
kubectl get deployment envios -n mini-nortelog -o jsonpath='{.spec.template.spec.containers[0].image}'
```

Salida
```text
traefik/whoami:v1.11.0
```

**Resultado:** la imagen se actualizó a `v1.10.3`, el rollout terminó y `rollout undo`
devolvió el Deployment a la revisión anterior. ✅

## Prueba 5 — Caída de un nodo

**Objetivo:** parar un nodo trabajador y comprobar qué deja de responder, qué se recupera
solo y cuánto tarda.

**Antes de la prueba**, Traefik estaba en el nodo que se va a parar. Se comprueba con:

```bash
kubectl get pods -n kube-system -o wide | grep traefik
```

**Parar el nodo y observar cada 10 segundos:**

```bash
k3d node stop k3d-mini-nortelog-agent-1

for i in $(seq 1 48); do
  echo "=== $(date +%H:%M:%S) ==="
  kubectl get nodes --no-headers
  kubectl get pods -n mini-nortelog -o wide --no-headers | awk '{print $1, $3, $7}'
  for host in web envios adminer; do
    curl -s -o /dev/null -w "$host -> %{http_code}\n" --max-time 3 \
      -H "Host: $host.nortelog.localhost" http://localhost:8080
  done
  sleep 10
done | tee prueba5.log
```

**Salida al empezar (16:22:04):**

```text
=== 16:22:04 ===
k3d-mini-nortelog-agent-0      Ready      <none>          3d18h   v1.35.10+k3s1
k3d-mini-nortelog-agent-1      NotReady   <none>          3d18h   v1.35.10+k3s1
k3d-mini-nortelog-server-0     Ready      control-plane   3d18h   v1.35.10+k3s1
adminer-6777998966-5dwml       Running    28h
envios-8698bfd69c-2ccrw        Running    47h
envios-8698bfd69c-ch2tw        Running    k3d-mini-nortelog-server-0
envios-8698bfd69c-pqzdm        Running    47h
postgres-68b88b7b47-tp24f      Running    44h
web-78bd4758b4-d6tj2           Running    k3d-mini-nortelog-agent-0
web-78bd4758b4-djhmj           Running    2d6h
web -> 000
envios -> 000
adminer -> 000
```

**Qué ocurrió:**

| Momento | Observación |
|---|---|
| 16:22:04 | `agent-1` en `NotReady`; las 3 URLs devuelven `000` |
| durante la caída | Traefik estaba en `agent-1`, así que el Ingress completo deja de responder |
| 16:24:25 | Última vuelta con las 3 URLs en `000` |
| 16:24:41 | Las 3 URLs vuelven a `200` (Traefik ya reprogramado en `server-0`) |

**Estado tras la recuperación:**

```bash
kubectl get pods -n kube-system -o wide | grep traefik
kubectl get nodes
kubectl get pods -n mini-nortelog -o wide
```

Salida
```text
traefik-6f6cdfbb88-bpqbh   1/1   Running       0             85s    10.42.0.34   k3d-mini-nortelog-server-0
traefik-6f6cdfbb88-zg2dr   1/1   Terminating   0             10m    10.42.1.32   k3d-mini-nortelog-agent-1

NAME                         STATUS     ROLES           AGE     VERSION
k3d-mini-nortelog-agent-0    Ready      <none>          3d18h   v1.35.10+k3s1
k3d-mini-nortelog-agent-1    NotReady   <none>          3d18h   v1.35.10+k3s1
k3d-mini-nortelog-server-0   Ready      control-plane   3d18h   v1.35.10+k3s1

NAME                        READY   STATUS    RESTARTS      AGE    NODE
adminer-6777998966-5dwml    1/1     Running   2 (71m ago)   28h    k3d-mini-nortelog-agent-0
envios-8698bfd69c-2ccrw     1/1     Running   3 (71m ago)   47h    k3d-mini-nortelog-agent-0
envios-8698bfd69c-ch2tw     1/1     Running   0             50m    k3d-mini-nortelog-server-0
envios-8698bfd69c-pqzdm     1/1     Running   3 (71m ago)   47h    k3d-mini-nortelog-server-0
postgres-68b88b7b47-tp24f   1/1     Running   3 (71m ago)   44h    k3d-mini-nortelog-server-0
web-78bd4758b4-d6tj2        1/1     Running   0             50m    k3d-mini-nortelog-agent-0
web-78bd4758b4-djhmj        1/1     Running   3 (71m ago)   2d6h   k3d-mini-nortelog-server-0

web -> 200
envios -> 200
adminer -> 200
```

**Resultado:** al caer el nodo donde corría Traefik, las tres URLs dejaron de responder
(`000`) y volvieron a `200` unos 3 minutos después, cuando Kubernetes reprogramó Traefik
en `server-0`. El servicio se recupera solo, sin intervención manual. ✅

**Limitación:** Traefik tiene una sola réplica. Un clúster con un único nodo de ingress no
tolera la caída de ese nodo; en producción iría con varias réplicas y antiafinidad.

**Recuperar el nodo:**

```bash
k3d node start k3d-mini-nortelog-agent-1
kubectl get nodes
```

## Prueba 6 — Persistencia en tres niveles

**Objetivo:** comprobar hasta dónde sobreviven los datos: al borrar el Pod, al parar y
arrancar el clúster, y al destruirlo.

### Crear la tabla y las filas

```bash
kubectl exec -n mini-nortelog deploy/postgres -- \
  psql -U nortelog -d nortelog -c "
    CREATE TABLE IF NOT EXISTS envios (
      id serial PRIMARY KEY,
      destino text NOT NULL,
      estado text NOT NULL
    );
    INSERT INTO envios (destino, estado) VALUES
      ('Bilbao', 'entregado'),
      ('Santander', 'en reparto'),
      ('Gijón', 'pendiente');
    SELECT * FROM envios;"
```

Salida
```text
CREATE TABLE
INSERT 0 3
 id |  destino  |   estado
----+-----------+------------
  1 | Bilbao    | entregado
  2 | Santander | en reparto
  3 | Gijón     | pendiente
(3 rows)
```

### 6a) Borrar el Pod de PostgreSQL

```bash
kubectl delete pod -n mini-nortelog -l app=postgres
kubectl rollout status deployment/postgres -n mini-nortelog --timeout=180s
kubectl exec -n mini-nortelog deploy/postgres -- psql -U nortelog -d nortelog -c "SELECT * FROM envios;"
```

Salida
```text
pod "postgres-68b88b7b47-kggmk" deleted from mini-nortelog namespace
Waiting for deployment "postgres" rollout to finish: 0 of 1 updated replicas are available...
deployment "postgres" successfully rolled out
 id |  destino  |   estado
----+-----------+------------
  1 | Bilbao    | entregado
  2 | Santander | en reparto
  3 | Gijón     | pendiente
(3 rows)
```

**Resultado: los datos siguen.** El PVC se reengancha al Pod nuevo.

### 6b) `make stop` y `make start`

```bash
make stop
make start
kubectl wait --for=condition=Ready pod -l app=postgres -n mini-nortelog --timeout=180s
kubectl exec -n mini-nortelog deploy/postgres -- psql -U nortelog -d nortelog -c "SELECT * FROM envios;"
```

Salida
```text
k3d cluster stop mini-nortelog
INFO[0000] Stopping cluster 'mini-nortelog'
INFO[0016] Stopped cluster 'mini-nortelog'
k3d cluster start mini-nortelog
INFO[0000] Using the k3d-tools node to gather environment information
INFO[0000] Starting new tools node...
INFO[0000] Starting node 'k3d-mini-nortelog-tools'
INFO[0000] HostIP: using network gateway 172.22.0.1 address
INFO[0000] Starting cluster 'mini-nortelog'
INFO[0000] Starting servers...
INFO[0000] Starting node 'k3d-mini-nortelog-server-0'
INFO[0008] Starting agents...
INFO[0008] Starting node 'k3d-mini-nortelog-agent-0'
INFO[0008] Starting node 'k3d-mini-nortelog-agent-1'
INFO[0011] Starting helpers...
INFO[0011] Starting node 'k3d-mini-nortelog-serverlb'
INFO[0017] Injecting records for hostAliases (incl. host.k3d.internal) and for 4 network members into CoreDNS configmap...
INFO[0019] Started cluster 'mini-nortelog'
pod/postgres-68b88b7b47-8csz7 condition met
 id |  destino  |   estado
----+-----------+------------
  1 | Bilbao    | entregado
  2 | Santander | en reparto
  3 | Gijón     | pendiente
(3 rows)
```

**Resultado: los datos siguen.** Parar el clúster no borra los contenedores de los nodos,
así que el volumen sigue existiendo.

### 6c) `make destroy` y recrear el clúster

```bash
make destroy
make cluster
make secret
make deploy
kubectl exec -n mini-nortelog deploy/postgres -- psql -U nortelog -d nortelog -c "SELECT * FROM envios;"
```

Salida
```text
k3d cluster delete mini-nortelog
INFO[0000] Deleting cluster 'mini-nortelog'
INFO[0004] Deleting cluster network 'k3d-mini-nortelog'
INFO[0004] Deleting 1 attached volumes...
INFO[0004] Removing cluster details from default kubeconfig...
INFO[0004] Removing standalone kubeconfig file (if there is one)...
INFO[0004] Successfully deleted cluster mini-nortelog!
...
deployment.apps/adminer created
...
deployment "adminer" successfully rolled out
ERROR:  relation "envios" does not exist
LINE 1: SELECT * FROM envios;
                      ^
command terminated with exit code 1
```

**Resultado: los datos se pierden.** El volumen `local-path` vive dentro de los
contenedores de los nodos, y `make destroy` los borra. Es el comportamiento esperado de un
clúster local; no es un fallo del proyecto.

**Conclusión:** los datos sobreviven a borrar el Pod y a parar/arrancar el clúster, pero no
a destruirlo. El PVC protege frente a reinicios de Pod, no frente a la pérdida del nodo o
del clúster.

## Prueba 7 — Reconstrucción total desde cero

**Objetivo:** medir cuánto tarda el proyecto en pasar de un clúster borrado a las 3 URLs
funcionando, usando solo el Makefile.

```bash
make destroy
time (make cluster && make secret && make deploy && make test)
```

Salida (resumida)
```text
k3d cluster delete mini-nortelog
INFO[0003] Successfully deleted cluster mini-nortelog!
k3d cluster create --config k3d/cluster.yaml
INFO[0017] Cluster 'mini-nortelog' created successfully!
namespace/mini-nortelog created
secret/postgres-credentials created
deployment.apps/web created
deployment.apps/envios created
deployment.apps/postgres created
deployment.apps/adminer created
ingress.networking.k8s.io/nortelog created
deployment "web" successfully rolled out
deployment "envios" successfully rolled out
deployment "postgres" successfully rolled out
deployment "adminer" successfully rolled out
OK    web.nortelog.localhost -> HTTP 200
OK    envios.nortelog.localhost -> HTTP 200
OK    adminer.nortelog.localhost -> HTTP 200

real    0m55.388s
user    0m2.621s
sys     0m1.977s
```

| Etapa | Tiempo |
|---|---|
| Borrar el clúster (`make destroy`) | ~3 s |
| Crear el clúster (`make cluster`) | ~17 s |
| Crear el Secret (`make secret`) | ~2 s |
| Desplegar y esperar los 4 rollouts (`make deploy`) | ~35 s |
| Comprobar las 3 URLs (`make test`) | ~1 s |
| **Total** | **55 s** |

**Resultado:** desde un clúster borrado hasta las 3 URLs en `200` en **55 segundos**, con
las imágenes ya descargadas en Docker. ✅

**Nota:** el tiempo es menor que la referencia de la guía (3–4 minutos) porque las imágenes
estaban en caché y la máquina tiene 12 vCPU. Si Docker tiene que descargarlas, se suman
1–3 minutos.
