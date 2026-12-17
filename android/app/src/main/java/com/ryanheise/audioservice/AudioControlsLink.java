package com.ryanheise.audioservice;

/**
 * Vuelve a unir los botones de la notificación con la app.
 *
 * <p>Al destruirse, {@link AudioService} suelta a quien atiende sus botones. Si
 * la app se reabre justo después de cerrarla, su motor sigue vivo y
 * audio_service (0.18.19) no lo vuelve a registrar: la radio suena, pero Cerrar
 * y Pausa no hacen nada. Está en este paquete porque usa un método interno.
 */
public final class AudioControlsLink {
    private AudioControlsLink() {}

    /** Se puede llamar siempre: si ya estaban unidos, no cambia nada. */
    public static void restore() {
        try {
            AudioService.init(AudioServicePlugin.audioHandlerInterface());
        } catch (Exception e) {
            // El audio aún no se ha configurado: lo hará al arrancar.
        }
    }
}
