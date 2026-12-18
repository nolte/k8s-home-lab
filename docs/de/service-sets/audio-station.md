# Audio Station

{%
   include-markdown "../../../src/bundles/audio-station/README.md"
   start="<!--description-start-->"
   end="<!--description-end-->"
%}

**Funktionen:**

{%
   include-markdown "../../../src/bundles/audio-station/README.md"
   start="<!--service-set-start-->"
   end="<!--service-set-end-->"
%}

## Konfiguration

??? example "Umgebungsvariablen"

    ??? example "Spotify-Authentifizierung"

        {%
           include-markdown "../../../src/bundles/audio-station/README.md"
           start="<!--mopidy-spotify-auth-start-->"
           end="<!--mopidy-spotify-auth-end-->"
        %}

## Zugriff (Port-Forward)


??? example "Port-Forward für Mopidy starten"

    {%
       include-markdown "../../../src/bundles/audio-station/README.md"
       start="<!--mopidy-port-forward-start-->"
       end="<!--mopidy-port-forward-end-->"
    %}  


??? example "Port-Forward für den Snapcast-Server starten"

    {%
       include-markdown "../../../src/bundles/audio-station/README.md"
       start="<!--snapcast-server-port-forward-start-->"
       end="<!--snapcast-server-port-forward-end-->"
    %}
