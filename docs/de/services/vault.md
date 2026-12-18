# Secret-Management

{%
   include-markdown "../../../src/applications/vault/README.md"
   start="<!--description-start-->"
   end="<!--description-end-->"
%}

---

{%
   include-markdown "../../../src/applications/vault/README.md"
   start="<!--header-start-->"
   end="<!--header-end-->"
%}

---

## Ersteinrichtung

{%
   include-markdown "../../../src/applications/vault/README.md"
   start="<!--vault-init-start-->"
   end="<!--vault-init-end-->"
%}

## Nützliche Befehle

??? example "Port-Forward starten"
    {%
       include-markdown "../../../src/applications/vault/README.md"
       start="<!--port-forward-start-->"
       end="<!--port-forward-end-->"
    %}

??? example "Im Browser öffnen"
    {%
       include-markdown "../../../src/applications/vault/README.md"
       start="<!--httpproxies-start-->"
       end="<!--httpproxies-end-->"
    %}


### Nützliche Umgebungsvariablen

??? example "Über Ingress"

      {%
         include-markdown "../../../src/applications/vault/README.md"
         start="<!--env-vars-start-->"
         end="<!--env-vars-end-->"
      %}

??? example "Über Port-Forward"

      {%
         include-markdown "../../../src/applications/vault/README.md"
         start="<!--login-port-forward-start-->"
         end="<!--login-port-forward-end-->"
      %}
