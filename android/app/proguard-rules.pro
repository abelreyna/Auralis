# Reglas de R8 propias de la app. El plugin de Flutter carga este archivo
# automáticamente en las compilaciones de release.

# audio_service, just_audio y audio_session no incluyen reglas de R8. Sin estas
# líneas el audio suena, pero el estado de reproducción no llega a Android: no
# aparece la notificación con los controles, el servicio no pasa a primer plano
# y el sistema puede cerrar la app en segundo plano. Probado en un Honor 90 Lite
# (Android 14): con R8 y sin estas reglas la sesión multimedia queda en NONE.
-keep class com.ryanheise.** { *; }
-keep class android.support.v4.media.** { *; }
-keep class androidx.media.** { *; }
