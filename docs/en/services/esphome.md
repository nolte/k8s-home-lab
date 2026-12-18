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


??? example "Start port forward"

    {%
       include-markdown "../../../src/applications/esphome/README.md"
       start="<!--port-forward-start-->"
       end="<!--port-forward-end-->"
    %}

## Installation


??? example "Environment variable"

    ??? example "Secret Git Private Key"

        Required Vars and Login
        {%
            include-markdown "../../../src/applications/esphome/README.md"
            start="<!--preconditions-git-creds-start-->"
            end="<!--preconditions-git-creds-end-->"
        %}

    ??? example "ESPHome Config"

        Required Vars and Login
        {%
            include-markdown "../../../src/applications/esphome/README.md"
            start="<!--preconditions-esphome-config-start-->"
            end="<!--preconditions-esphome-config-end-->"
        %}
