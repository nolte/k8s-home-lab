# Wildcard Certificate

<!--description-start-->
Wildcard TLS certificate for a DuckDNS.org domain, issued by cert-manager through the DuckDNS webhook.
<!--description-end-->

<!--header-start-->
**Namespace:** `cert-manager`  
**Deployment:** Helm, [nolte/cert-wildcard](https://github.com/nolte/helm-charts-repo/tree/main/charts/stable/cert-wildcard)  
**Web:** [cert-manager.io](https://cert-manager.io/)  
<!--header-end-->

```sh
argo submit \
  -n argocd \
  --from workflowtemplate/app-cert-wildcard \
  -p name-prefix=rpi- \
  -p destination-name=rpi \
  -p cert-wildcard-dns-name=rpi-just-homestyle.duckdns.org

```
