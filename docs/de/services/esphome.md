# ESPHome

{%
   include-markdown "../../../src/applications/esphome/README.md"
   start="<!--description-start-->"
   end="<!--description-end-->"
%}

---

{%
   include-markdown "../../../src/applications/esphome/README.md"
   start="<!--header-start-->"
   end="<!--header-end-->"
%}

---


??? example "Port-Forward starten"

    {%
       include-markdown "../../../src/applications/esphome/README.md"
       start="<!--port-forward-start-->"
       end="<!--port-forward-end-->"
    %}

## Installation


??? example "Umgebungsvariablen"

    ??? example "Secret mit privatem Git-Schlüssel"

        Erforderliche Variablen und Login
        {%
            include-markdown "../../../src/applications/esphome/README.md"
            start="<!--preconditions-git-creds-start-->"
            end="<!--preconditions-git-creds-end-->"
        %}

    ??? example "ESPHome-Konfiguration"

        Erforderliche Variablen und Login
        {%
            include-markdown "../../../src/applications/esphome/README.md"
            start="<!--preconditions-esphome-config-start-->"
            end="<!--preconditions-esphome-config-end-->"
        %}
