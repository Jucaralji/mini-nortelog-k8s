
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