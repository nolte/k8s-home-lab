# Speed Test Exporter

<!--description-start-->
Prometheus exporter that measures the internet connection speed.
<!--description-end-->

<!--header-start-->
**Namespace:** `monitoring`  
**Deployment:** Helm, [k8s-at-home/speedtest-exporter](https://github.com/k8s-at-home/charts/tree/master/charts/stable/speedtest-exporter)  
**Web:** [MiguelNdeCarvalho/speedtest-exporter](https://github.com/MiguelNdeCarvalho/speedtest-exporter)  
<!--header-end-->

<!--port-forward-start-->
```sh
kubectl -n monitoring port-forward svc/speedtest-exporter 9798
```
<!--port-forward-end-->
