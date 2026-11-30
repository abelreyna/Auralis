package com.radiosperumix.app

import android.annotation.TargetApi
import android.app.ActivityManager
import android.app.PendingIntent
import android.app.PictureInPictureParams
import android.app.RemoteAction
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
import android.util.Rational
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.MessageDigest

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

    private var pipChannel: MethodChannel? = null
    private var pipState = PipState()

    // Botones de la ventana flotante: Android los envía como un broadcast
    // privado de la app y aquí se pasan a Flutter.
    private val pipReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            val command = intent.getStringExtra(EXTRA_COMMAND) ?: return
            pipChannel?.invokeMethod("action", command)
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val filter = IntentFilter(ACTION_PIP)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(pipReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(pipReceiver, filter)
        }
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
                    else -> result.notImplemented()
                }
            }

        // Ventana flotante (picture-in-picture) de la música de YouTube. Este
        // canal sí depende de la actividad, así que se suelta en
        // cleanUpFlutterEngine cuando ella se destruye.
        pipChannel = MethodChannel(messenger, PIP_CHANNEL).also { channel ->
            channel.setMethodCallHandler { call, result ->
                when (call.method) {
                    "update" -> {
                        pipState = PipState(
                            enabled = call.argument<Boolean>("enabled") ?: false,
                            playing = call.argument<Boolean>("playing") ?: false,
                            hasPrevious = call.argument<Boolean>("hasPrevious") ?: false,
                            hasNext = call.argument<Boolean>("hasNext") ?: false,
                        )
                        applyPipParams()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        pipChannel?.setMethodCallHandler(null)
        pipChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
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
        pipChannel?.invokeMethod("changed", isInPictureInPictureMode)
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
            .setActions(
                listOf(
                    pipAction("previous", R.drawable.ic_pip_previous, "Anterior", state.hasPrevious),
                    if (state.playing) {
                        pipAction("toggle", R.drawable.ic_pip_pause, "Pausar", true)
                    } else {
                        pipAction("toggle", R.drawable.ic_pip_play, "Reproducir", true)
                    },
                    pipAction("next", R.drawable.ic_pip_next, "Siguiente", state.hasNext),
                ),
            )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            builder.setAutoEnterEnabled(state.enabled)
        }
        return builder.build()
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
        const val PIP_CHANNEL = "com.radiosperumix.app/pip"
        const val ACTION_PIP = "com.radiosperumix.app.PIP_ACTION"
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
