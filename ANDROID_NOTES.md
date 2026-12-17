# Notes Android izy

Le projet ne dépend pas d’un serveur. `MainActivity` expose le canal Flutter `izy.overlay`, `BubbleAlarmReceiver` programme les échéances avec `AlarmManager`, puis `OverlayService` dessine la bulle avec `TYPE_APPLICATION_OVERLAY`. Le service est lancé en foreground pour rester disponible lorsque l’utilisateur est dans WhatsApp ou que l’écran izy n’est plus visible.

L’autorisation spéciale est demandée via les réglages Android avec `Settings.ACTION_MANAGE_OVERLAY_PERMISSION`. Les bulles sont supprimées ou reprogrammées par les réponses de la fiche Flutter.
