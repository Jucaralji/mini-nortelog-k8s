
# Pruebas realizadas

Entorno: WSL2 Ubuntu 26.04, Docker 29.1.3, k3d v5.9.0, kubectl v1.35.11.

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