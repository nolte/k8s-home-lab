# Screenplay

A screenplay builds a cluster step by step: it rolls out a fixed sequence of
[bundles](#bundles) and waits after each step until all deployed services are running.
This page describes the mechanism; the source of truth is
[`src/bundles/README.md`](https://github.com/nolte/k8s-home-lab/blob/master/src/bundles/README.md).

{%
   include-markdown "../../../../src/bundles/README.md"
   start="<!--screenplay-start-->"
   end="<!--screenplay-end-->"
%}

## Bundles

{%
   include-markdown "../../../../src/bundles/README.md"
   start="<!--intro-start-->"
   end="<!--intro-end-->"
%}

{%
   include-markdown "../../../../src/bundles/README.md"
   start="<!--structure-start-->"
   end="<!--structure-end-->"
%}
