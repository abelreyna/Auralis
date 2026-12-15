package com.radiosperumix.app

import android.annotation.TargetApi
import android.app.ActivityManager
import android.app.PendingIntent
import android.app.PictureInPictureParams
import android.app.RemoteAction
import android.content.ActivityNotFoundException
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.content.pm.Signature
import android.content.res.Configuration
import android.graphics.drawable.Icon
import android.os.Build
import android.os.Bundle
import android.speech.RecognizerIntent
import android.telephony.TelephonyManager
import android.util.Rational
import android.view.WindowManager
import androidx.core.content.ContextCompat
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.MessageDigest
import java.util.Locale

// audio_service necesita que la actividad principal herede de
// AudioServiceActivity para compartir el motor de Flutter con el servicio
// de reproducción en segundo plano.
class MainActivity : AudioServiceActivity() {
    /** Estado de la música que la app envía para la ventana flotante. */
    private data class PipState(
        val enabled: Boolean = false,
        val playing: Boolean = false,
        val hasPrevious: Boolean = false,
        val hasNext: Boolean = false,
    )

    private var windowChannel: MethodChannel? = null
    private var voiceChannel: MethodChannel? = null
    private var pipState = PipState()

    /** Respuesta pendiente del dictado por voz. */
    private var pendingVoice: MethodChannel.Result? = null

    // Botones de la ventana flotante: Android los envía como un broadcast
    // privado de la app y aquí se pasan a Flutter.
    private val pipReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            val command = intent.getStringExtra(EXTRA_COMMAND) ?: return
            windowChannel?.invokeMethod("action", command)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Solo la propia app puede usar estos botones, en todas las versiones
        // de Android.
        ContextCompat.registerReceiver(
            this,
            pipReceiver,
            IntentFilter(ACTION_PIP),
            ContextCompat.RECEIVER_NOT_EXPORTED,
        )
    }

    override fun onDestroy() {
        unregisterReceiver(pipReceiver)
        super.onDestroy()
    }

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
                    // Huella con la que la app se identifica ante la API de
                    // YouTube (la clave solo acepta esta app firmada).
                    "signatureSha1" -> result.success(signatureSha1(appContext))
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

        // Ventana del reproductor de música de YouTube: ventana flotante
        // (picture-in-picture) y pantalla bloqueada. Este canal sí depende de
        // la actividad, así que se suelta en cleanUpFlutterEngine cuando ella
        // se destruye.
        windowChannel = MethodChannel(messenger, WINDOW_CHANNEL).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "updatePip" -> {
                        pipState = PipState(
                            enabled = call.argument<Boolean>("enabled") ?: false,
                            playing = call.argument<Boolean>("playing") ?: false,
                            hasPrevious = call.argument<Boolean>("hasPrevious") ?: false,
                            hasNext = call.argument<Boolean>("hasNext") ?: false,
                        )
                        applyPipParams()
                        result.success(null)
                    }
                    "screensaver" -> {
                        applyScreensaver(keepOn = call.argument<Boolean>("keepOn") ?: false)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }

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
        windowChannel?.setMethodCallHandler(null)
        windowChannel = null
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

    // Botón Bloquear de la ventana flotante: abre la app a pantalla completa
    // (sale de la ventanita) y Flutter muestra la pantalla bloqueada.
    override fun onNewIntent(intent: Intent) {
        if (intent.action == ACTION_LOCK) {
            windowChannel?.invokeMethod("action", "lock")
            return
        }
        super.onNewIntent(intent)
    }

    /**
     * Pantalla bloqueada de la música: [keepOn] impide que la pantalla se
     * apague sola mientras suena. El brillo no se toca: sigue siendo el que
     * eligió el usuario (o el automático del celular). El video sigue a la
     * vista, como exige YouTube.
     */
    private fun applyScreensaver(keepOn: Boolean) {
        if (isDestroyed) return
        if (keepOn) {
            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        }
    }

    // Android 8 a 11: al salir con el botón de inicio o Recientes mientras
    // suena la música, se abre la ventana flotante. Desde Android 12 lo hace
    // el sistema solo (setAutoEnterEnabled).
    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        if (Build.VERSION.SDK_INT in Build.VERSION_CODES.O until Build.VERSION_CODES.S &&
            pipState.enabled && supportsPip()
        ) {
            try {
                enterPictureInPictureMode(buildPipParams())
            } catch (e: IllegalStateException) {
                // El usuario desactivó la ventana flotante para esta app.
            }
        }
    }

    override fun onPictureInPictureModeChanged(
        isInPictureInPictureMode: Boolean,
        newConfig: Configuration,
    ) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        windowChannel?.invokeMethod("pipChanged", isInPictureInPictureMode)
    }

    private fun supportsPip(): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)

    private fun applyPipParams() {
        if (!supportsPip() || isDestroyed) return
        try {
            setPictureInPictureParams(buildPipParams())
        } catch (e: IllegalStateException) {
            // La ventana flotante está desactivada para esta app.
        }
    }

    @TargetApi(Build.VERSION_CODES.O)
    private fun buildPipParams(): PictureInPictureParams {
        val state = pipState
        val builder = PictureInPictureParams.Builder()
            // Cuadrada, como el reproductor dentro de la app: así la ventana
            // sale más grande que con 16:9.
            .setAspectRatio(Rational(1, 1))
            .setActions(pipActions(state))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            builder.setAutoEnterEnabled(state.enabled)
        }
        return builder.build()
    }

    /**
     * Botones de la ventanita. La mayoría de los celulares muestra solo 3:
     * entonces se omite Anterior y quedan pausa, siguiente y bloquear.
     */
    @TargetApi(Build.VERSION_CODES.O)
    private fun pipActions(state: PipState): List<RemoteAction> {
        val previous = pipAction("previous", R.drawable.ic_pip_previous, getString(R.string.pip_previous), state.hasPrevious)
        val actions = mutableListOf(
            previous,
            if (state.playing) {
                pipAction("toggle", R.drawable.ic_pip_pause, getString(R.string.pip_pause), true)
            } else {
                pipAction("toggle", R.drawable.ic_pip_play, getString(R.string.pip_play), true)
            },
            pipAction("next", R.drawable.ic_pip_next, getString(R.string.pip_next), state.hasNext),
            lockAction(),
        )
        if (actions.size > maxNumPictureInPictureActions) actions.remove(previous)
        return actions
    }

    /** Bloquear: vuelve a abrir esta actividad, lo que cierra la ventanita. */
    @TargetApi(Build.VERSION_CODES.O)
    private fun lockAction(): RemoteAction {
        val intent = Intent(this, MainActivity::class.java)
            .setAction(ACTION_LOCK)
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
        val pending = PendingIntent.getActivity(
            this,
            ACTION_LOCK.hashCode(),
            intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val title = getString(R.string.pip_lock)
        return RemoteAction(Icon.createWithResource(this, R.drawable.ic_pip_lock), title, title, pending)
    }

    @TargetApi(Build.VERSION_CODES.O)
    private fun pipAction(command: String, icon: Int, title: String, enabled: Boolean): RemoteAction {
        val intent = Intent(ACTION_PIP)
            .setPackage(packageName)
            .putExtra(EXTRA_COMMAND, command)
        val pending = PendingIntent.getBroadcast(
            this,
            command.hashCode(),
            intent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        return RemoteAction(Icon.createWithResource(this, icon), title, title, pending)
            .apply { isEnabled = enabled }
    }

    private companion object {
        const val CHANNEL = "com.radiosperumix.app/app"
        const val WINDOW_CHANNEL = "com.radiosperumix.app/player_window"
        const val VOICE_CHANNEL = "com.radiosperumix.app/voice"
        const val REQUEST_VOICE = 4210
        const val ACTION_PIP = "com.radiosperumix.app.PIP_ACTION"
        const val ACTION_LOCK = "com.radiosperumix.app.LOCK_SCREEN"
        const val EXTRA_COMMAND = "command"

        /** SHA-1 del certificado de firma, en hexadecimal y mayúsculas. */
        fun signatureSha1(context: Context): String? {
            val signature = currentSignature(context) ?: return null
            return MessageDigest.getInstance("SHA-1")
                .digest(signature.toByteArray())
                .joinToString("") { "%02X".format(it) }
        }

        @Suppress("DEPRECATION")
        private fun currentSignature(context: Context): Signature? {
            val pm = context.packageManager
            return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                val info = pm.getPackageInfo(
                    context.packageName,
                    PackageManager.GET_SIGNING_CERTIFICATES,
                ).signingInfo ?: return null
                if (info.hasMultipleSigners()) {
                    info.apkContentsSigners.firstOrNull()
                } else {
                    info.signingCertificateHistory.lastOrNull()
                }
            } else {
                pm.getPackageInfo(context.packageName, PackageManager.GET_SIGNATURES)
                    .signatures?.firstOrNull()
            }
        }
    }
}
