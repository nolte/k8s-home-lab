# Blackbox Exporter

<!--description-start-->
Prometheus exporter that probes endpoints over HTTP, HTTPS, DNS, TCP and ICMP.
<!--description-end-->

<!--header-start-->
**Namespace:** `monitoring`  
**Deployment:** Helm, [prometheus-community/prometheus-blackbox-exporter](https://github.com/prometheus-community/helm-charts/tree/main/charts/prometheus-blackbox-exporter)  
**Web:** [prometheus/blackbox_exporter](https://github.com/prometheus/blackbox_exporter)  
<!--header-end-->

<!--blackbox-exporter-port-forward-start-->
```sh
kubectl -n monitoring port-forward svc/prometheus-blackbox-exporter 9115
```
<!--blackbox-exporter-port-forward-end-->
