<!-- vale off -->
# Zertifikate

Für die Nutzung von [Let's Encrypt](https://letsencrypt.org/) im lokalen Heimnetz dient [duckdns.org](https://www.duckdns.org) als Dynamic-DNS-Service (DDNS). Dort wird die lokale IP des Ingress-Controllers einer Domain zugeordnet. Durch diese Einschränkung ist es aktuell leider nicht möglich, mehr als einen Cluster pro Domain zu betreiben.


DuckDNS-Webhook für cert-manager: [ebrianne/cert-manager-webhook-duckdns](https://github.com/ebrianne/cert-manager-webhook-duckdns/)


## Bereitstellung

1. Anlegen des [duckdns.org](https://www.duckdns.org/)-Tokens für das Anlegen der TXT-Records.


    ??? example "Umgebungsvariablen"

        ??? example "Konfiguration aus Secret"

            {%
               include-markdown "../../../src/applications/cert-manager-webhook-duckdns/README.md"
               start="<!--classic-secret-start-->"
               end="<!--classic-secret-end-->"
            %}

        ??? example "Konfiguration aus Vault"

            1. Vorbereitende Schritte für den Zugriff auf Vault
                {%
                   include-markdown "../../../src/applications/vault/README.md"
                   start="<!--port-forward-start-->"
                   end="<!--port-forward-end-->"
                %}
                {%
                   include-markdown "../../../src/applications/vault/README.md"
                   start="<!--env-vars-port-forward-start-->"
                   end="<!--env-vars-port-forward-end-->"
                %}

            2. Kopieren des Zugriffstokens von [duckdns.org](https://www.duckdns.org) aus dem privaten Passwort-Store in das zentrale [Secret-Management](vault.md).
                {%
                   include-markdown "../../../src/applications/cert-manager-webhook-duckdns/README.md"
                   start="<!--vault-secret-start-->"
                   end="<!--vault-secret-end-->"
                %}

2. Starten des [ebrianne/cert-manager-webhook-duckdns](https://github.com/ebrianne/cert-manager-webhook-duckdns/) Deployments über Argo Workflows



    {%
       include-markdown "../../../src/applications/cert-manager-webhook-duckdns/README.md"
       start="<!--workflow-deploy-start-->"
       end="<!--workflow-deploy-end-->"
    %}

    ```sh
    argo wait \
      -n argocd @latest
    ```

3. Generieren eines zentralen Wildcard-Zertifikats, siehe Helm-Chart [cert-wildcard](https://github.com/nolte/helm-charts-repo/tree/main/charts/stable/cert-wildcard)

    ```sh
    argo submit \
      -n argocd \
      --from workflowtemplate/app-cert-wildcard \
      -p cert-wildcard-dns-name=just-a-lab.duckdns.org \
      -p helm-values-filename=values-contour-tls-delegate.yaml
    ```

    ```sh
    argo wait \
      -n argocd @latest
    ```
<!-- vale on -->
