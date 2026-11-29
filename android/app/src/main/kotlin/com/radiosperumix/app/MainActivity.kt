package com.radiosperumix.app

import android.app.ActivityManager
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// audio_service necesita que la actividad principal herede de
// AudioServiceActivity para compartir el motor de Flutter con el servicio
// de reproducción en segundo plano.
class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Botón Cerrar de la notificación: saca la app de Recientes. Usa el
        // contexto de la aplicación porque el motor sigue vivo para el audio en
        // segundo plano aunque Android destruya esta actividad.
        val appContext = applicationContext
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "close") {
                    appContext.getSystemService(ActivityManager::class.java)
                        .appTasks.forEach { it.finishAndRemoveTask() }
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }

    private companion object {
        const val CHANNEL = "com.radiosperumix.app/app"
    }
}
