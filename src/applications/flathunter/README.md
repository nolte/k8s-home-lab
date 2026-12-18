# Flathunter

<!--description-start-->
Bot that crawls real-estate portals for new flat offers and sends notifications via Telegram.
<!--description-end-->

<!--header-start-->
**Namespace:** `flathunter`  
**Deployment:** [docker.io/nolte/flathunter](https://hub.docker.com/r/nolte/flathunter) *wrapper from the [bjw-s/helm-charts](https://github.com/bjw-s-labs/helm-charts/tree/main/charts/other/app-template) app-template chart*  
**Web:** [flathunters/flathunter](https://github.com/flathunters/flathunter)  
<!--header-end-->

```
kubectl -n flathunter create secret generic flathunter-secrets \
    --from-literal=FLATHUNTER_CAPMONSTER_KEY=$(pass internet/capmonster.cloud/nolte07@googlemail.com/token) \
    --from-literal=FLATHUNTER_TELEGRAM_RECEIVER_IDS="$(pass internet/telegram.me/flathunter/receiverId)" \
    --from-literal=FLATHUNTER_TELEGRAM_BOT_TOKEN="$(pass internet/telegram.me/flathunter/token)"
```
