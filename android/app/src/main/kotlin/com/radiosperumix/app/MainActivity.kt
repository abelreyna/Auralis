package com.radiosperumix.app

import android.app.ActivityManager
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.speech.RecognizerIntent
import android.telephony.TelephonyManager
import com.ryanheise.audioservice.AudioControlsLink
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

// audio_service necesita que la actividad principal herede de
// AudioServiceActivity para compartir el motor de Flutter con el servicio
// de reproducción en segundo plano.
class MainActivity : AudioServiceActivity() {
    private var voiceChannel: MethodChannel? = null

    /** Respuesta pendiente del dictado por voz. */
    private var pendingVoice: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Usa el contexto de la aplicación porque el motor sigue vivo para el
        // audio en segundo plano aunque Android destruya esta actividad.
        val appContext = applicationContext
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // Botón Cerrar de la notificación: saca la app de Recientes.
                    "close" -> {
                        appContext.getSystemService(ActivityManager::class.java)
                            .appTasks.forEach { it.finishAndRemoveTask() }
                        result.success(null)
                    }
                    // Al sonar una radio: los botones de la notificación.
                    "linkControls" -> {
                        AudioControlsLink.restore()
                        result.success(null)
                    }
                    // País donde está el teléfono, para mostrar sus radios.
                    "deviceCountry" -> result.success(deviceCountry(appContext))
                    // Cuándo se instaló la app y si después se actualizó, para
                    // reconocer una reinstalación con datos restaurados.
                    "installInfo" -> {
                        val info = appContext.packageManager
                            .getPackageInfo(appContext.packageName, 0)
                        result.success(
                            mapOf(
                                "installedAt" to info.firstInstallTime,
                                "updated" to (info.lastUpdateTime > info.firstInstallTime),
                            ),
                        )
                    }
                    // Nombres de los países en el idioma de la app.
                    "countryNames" -> {
                        val language = Locale(call.argument<String>("language") ?: "es")
                        result.success(
                            Locale.getISOCountries().associateWith { code ->
                                Locale("", code).getDisplayCountry(language)
                            },
                        )
                    }
                    else -> result.notImplemented()
                }
            }

        // Este canal depende de la actividad, así que se suelta en
        // cleanUpFlutterEngine cuando ella se destruye.
        voiceChannel = MethodChannel(messenger, VOICE_CHANNEL).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "listen" -> listen(
                        language = call.argument<String>("language") ?: Locale.getDefault().toLanguageTag(),
                        prompt = call.argument<String>("prompt") ?: "",
                        result = result,
                    )
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        voiceChannel?.setMethodCallHandler(null)
        voiceChannel = null
        pendingVoice?.success(null)
        pendingVoice = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    /**
     * Búsqueda por voz: abre la ventana de reconocimiento de voz de Android
     * (la de Google). Ella pide el micrófono y devuelve el texto; la app no
     * graba audio.
     */
    private fun listen(language: String, prompt: String, result: MethodChannel.Result) {
        if (pendingVoice != null) {
            result.error("busy", "Ya se está escuchando", null)
            return
        }
        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            .putExtra(RecognizerIntent.EXTRA_LANGUAGE, language)
            .putExtra(RecognizerIntent.EXTRA_PROMPT, prompt)
            .putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 1)
        try {
            pendingVoice = result
            startActivityForResult(intent, REQUEST_VOICE)
        } catch (e: ActivityNotFoundException) {
            pendingVoice = null
            result.error("unavailable", "Sin reconocimiento de voz", null)
        }
    }

    @Deprecated("Flutter aún entrega aquí los resultados de las actividades")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != REQUEST_VOICE) {
            super.onActivityResult(requestCode, resultCode, data)
            return
        }
        val text = if (resultCode == RESULT_OK) {
            data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)?.firstOrNull()
        } else {
            null
        }
        pendingVoice?.success(text)
        pendingVoice = null
    }

    /**
     * País de la red móvil o, si no hay, del chip; si tampoco, la región del
     * teléfono. No usa el GPS ni necesita permisos.
     */
    private fun deviceCountry(context: Context): String? {
        val telephony = context.getSystemService(TelephonyManager::class.java)
        val candidates = listOfNotNull(
            telephony?.networkCountryIso,
            telephony?.simCountryIso,
            Locale.getDefault().country,
        )
        return candidates.map { it.trim().uppercase(Locale.ROOT) }
            .firstOrNull { it.length == 2 }
    }

    private companion object {
        const val CHANNEL = "com.radiosperumix.app/app"
        const val VOICE_CHANNEL = "com.radiosperumix.app/voice"
        const val REQUEST_VOICE = 4210
    }
}
