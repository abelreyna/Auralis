package com.radiosperumix.app

import android.app.ActivityManager
import android.content.Context
import android.content.pm.PackageManager
import android.content.pm.Signature
import android.os.Build
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.MessageDigest

// audio_service necesita que la actividad principal herede de
// AudioServiceActivity para compartir el motor de Flutter con el servicio
// de reproducción en segundo plano.
class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Usa el contexto de la aplicación porque el motor sigue vivo para el
        // audio en segundo plano aunque Android destruya esta actividad.
        val appContext = applicationContext
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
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
    }

    private companion object {
        const val CHANNEL = "com.radiosperumix.app/app"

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
