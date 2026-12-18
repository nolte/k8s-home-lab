# Übersicht  

{%
   include-markdown "../../../../src/clusters/dev-kind-powerdns/README.md"
   start="<!--intro-start-->"
   end="<!--intro-end-->"
%}

{%
   include-markdown "../../../../src/clusters/dev-kind-powerdns/README.md"
   start="<!--cmd-recreate-start-->"
   end="<!--cmd-recreate-end-->"
%}

## Terraform

Für die Entwicklung ist es hilfreich, die Terraform-Skripte vom lokalen Gerät aus auszuführen.

??? example "Umgebungsvariablen"

    ??? example "Vault-Zugriff"

        Benötigte Variablen und Login
        {%
           include-markdown "../../../../src/applications/vault/README.md"
           start="<!--env-vars-start-->"
           end="<!--env-vars-end-->"
        %}


    ??? example "S3-State-Backend"

        Geplant ist die Verwendung von `secrets-tf/services/s3/users/svc-tf-argo`
        {%
           include-markdown "../../services/minio.md"
           start="<!--s3-state-tf-env-vars-start-->"
           end="<!--s3-state-tf-env-vars-end-->"
        %}

    ??? example "IAM-Keycloak-Zugriff"


        {%
           include-markdown "../../../../src/applications/keycloak/README.md"
           start="<!--keycloak-tf-env-vars-start-->"
           end="<!--keycloak-tf-env-vars-end-->"
        %}


    ??? example "Harbor-Zugriff"


        {%
           include-markdown "../../../../src/applications/harbor/README.md"
           start="<!--tf-env-vars-start-->"
           end="<!--tf-env-vars-end-->"
        %}




## Secrets von Drittanbietern

??? example "Benötigte Secrets"

    ??? example "Duckdns"

        Wird für [duckdns.org](https://www.duckdns.org/) als DNS-Service verwendet.
        {%
           include-markdown "../../../../src/applications/cert-manager-webhook-duckdns/README.md"
           start="<!--vault-secret-start-->"
           end="<!--vault-secret-end-->"
        %}

    ??? example "GitHub-App"

        Verwendet [github.com](https://docs.github.com/en/apps/creating-github-apps/setting-up-a-github-app/creating-a-github-app) als externen Identity Provider (IdP) für Single Sign-on mit dem persönlichen Account.
        {%
        include-markdown "../../../../src/applications/keycloak/README.md"
        start="<!--identity-providers-github-app-vault-start-->"
        end="<!--identity-providers-github-app-vault-end-->"
        %}
