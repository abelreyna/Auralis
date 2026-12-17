# Guía de publicación en Google Play — Auralis

Auralis es una app de radio. Se llamó **Radios Perú Mix** hasta la 1.0.1; el identificador `com.radiosperumix.app` no cambia, porque Play no lo permite. Los pasos marcados con 🔒 solo los puedes hacer tú.

| Archivo | Para qué sirve |
| --- | --- |
| [`ficha_auralis.md`](ficha_auralis.md) | Textos de la ficha y notas de la versión |
| `icon-512.png` | Ícono de la ficha (512 × 512) |
| `feature-graphic.png` | Imagen destacada (1024 × 500): `python tool/generar_imagen_destacada.py` |
| `screenshots/*.png` | Capturas promocionales (1080 × 1920) |
| `capturas_app/*.png` | Capturas reales de la app (1080 × 2160) con las que se arman las promocionales |
| `web_2.2/*.html` | Páginas web que se publican junto con la 2.2.0 |
| [`SEGURIDAD.md`](SEGURIDAD.md) | Ajustes de Firebase, App Check y claves |

Para actualizar las capturas promocionales, reemplaza las de `capturas_app/` y ejecuta:

```
powershell -ExecutionPolicy Bypass -File tool\generar_promo.ps1
```

## Estado

- Cuenta de desarrollador verificada (comerciante) y acceso a producción concedido el 16 de diciembre de 2026.
- En la prueba cerrada está la 2.1.1 (6), que todavía tiene la sección de música.
- La **2.2.0 (7), solo radio**, está en `main` sin publicar. Es la pensada para el primer lanzamiento a producción.

## Publicar la 2.2.0 (7)

1. **Genera el paquete** y súbelo a la prueba cerrada. Queda en `build/app/outputs/bundle/release/app-release.aab`:
   ```
   flutter build appbundle --release --dart-define-from-file=firebase_config.json --obfuscate --split-debug-info=build/simbolos
   ```
2. **Pruébala instalada desde Play:** radios, anterior y siguiente, favoritas, cuenta, temporizador y «¿Es tu emisora?».
3. **Páginas web:** copia `play_store/web_2.2/*.html` sobre `docs/`, cambia `FECHA_DE_PUBLICACION` por la fecha y súbelo a `main`. Hasta entonces las páginas describen la 2.1.1, que es la que se puede instalar.
4. **Ficha:** pega los textos de [ficha_auralis.md](ficha_auralis.md) y cambia las capturas por las seis de `screenshots/` y sube la imagen destacada.
5. 🔒 **Contenido de la app:** revisa cada respuesta de la tabla de abajo; la declaración es tuya.
6. 🔒 **Producción:** elige los países y lanza primero a un porcentaje de usuarios.

### Contenido de la app

| Sección | Qué responder en la 2.2.0 |
| --- | --- |
| **Política de privacidad** | `https://abelreyna.github.io/Auralis/privacidad.html` |
| **Anuncios** | Pasa a **No**, cuando ninguna pista activa tenga la 2.1.1 (era Sí por el reproductor de música). |
| **Acceso a la app** | Todo funciona sin iniciar sesión. Si piden instrucciones: «El inicio de sesión es opcional: toca Ajustes → Continuar con Google, o crea una cuenta con correo y contraseña. Toda la app funciona sin cuenta.» |
| **Clasificación del contenido** | Vuelve a llenarla: radio en vivo de terceros (puede haber canciones con letras explícitas), sin videos, sin comunicación entre usuarios, sin compras. |
| **Público objetivo** | 13 años o más. No marques menores de 13. |
| **Eliminación de la cuenta** | `https://abelreyna.github.io/Auralis/privacidad.html#eliminar-cuenta`. También en la app: **Mi cuenta → Eliminar cuenta**. |
| **App de noticias, gubernamental, financiera o de salud** | **No** |
| **Servicio en primer plano** | **Reproducción de contenido multimedia** (texto abajo) |

**Seguridad de los datos.** Todo va encriptado en tránsito y nada se comparte:

| Dato | Detalle |
| --- | --- |
| Nombre, correo, ID de usuario, edad («Otra información») | Opcionales, solo con cuenta. Funcionalidad de la app y Administración de la cuenta |
| Foto de perfil | Opcional, solo con cuenta |
| Radios favoritas («Otro contenido generado por el usuario») | Opcional, solo con cuenta. Quita la mención a las playlists |
| Historial de búsqueda en la app | Opcional y efímero: buscar una radio puede consultar Radio Browser |
| Ubicación aproximada | Efímero: el código del país, para pedir sus radios. No usa GPS ni pide permiso |

La búsqueda por voz la hace el teléfono y la app solo recibe el texto, así que no se declara audio.

**Texto para el servicio en primer plano:**

```
Auralis es un reproductor de radio en vivo. Cuando el usuario toca una emisora, la app inicia un servicio en primer plano de tipo mediaPlayback para que el audio siga sonando con la pantalla apagada o mientras usa otras apps. El servicio muestra una notificación con los controles Anterior, Play, Pausa, Siguiente y Cerrar, y termina cuando el usuario detiene la radio, cuando pulsa Cerrar, cuando vence el temporizador de apagado o cuando cierra la app desde Recientes.
```

El video de demostración es `play_store/video-servicio-primer-plano.mp4` (no está en git): la radio sonando, la app en segundo plano, y pausa y reproducción desde el Centro de control.

## Publicar actualizaciones

1. Sube `version` en `pubspec.yaml` (por ejemplo `2.2.1+8`) y `appVersion` en `lib/core/constants.dart`. El número después de `+` siempre debe aumentar. En Play se escribe `2.2.1 (8)`.
2. Genera el paquete con el comando de arriba y súbelo en Play Console.

Las radios, los logos corregidos y las emisoras retiradas (`assets/data/*.json`) se actualizan desde `main` sin publicar otra versión.

## Firma de la app

- La clave de subida está en `C:\Users\ADMIN\keys\radiosperumix-upload.jks` y su contraseña en `android\key.properties`. **Ninguno de los dos se sube a GitHub.**
- **Guarda una copia del `.jks` y de la contraseña** fuera de esta PC. Si la pierdes, puedes pedir a Google que la reemplace desde Play Console.

## Firebase

- Proyecto **Auralis** (`auralis-7a283`), plan gratuito Spark, en la misma cuenta de Google de Play Console. Firestore en `southamerica-west1` (Santiago), con las reglas de [`firestore.rules`](../firestore.rules).
- Huellas SHA-1 de la app de Android. Sin la correcta, Google rechaza el inicio de sesión:

  | Huella SHA-1 | Para qué sirve |
  | --- | --- |
  | `C2:B7:48:CB:8E:A8:6C:73:DD:D0:82:CB:2E:28:A2:92:78:31:73:7E` | Clave de firma de Play (la app instalada desde Play) |
  | `86:DA:BB:8F:54:3B:D9:EA:E7:8A:7B:95:C2:43:28:AF:7A:F6:81:6E` y `CF:AD:A6:2A:8F:DD:8A:5E:7D:D6:B3:A7:34:2C:99:CA:5B:B9:A5:20` | Las otras claves de firma que muestra Play Console (poscuántica y anterior) |
  | `3A:8C:4E:55:D8:46:7C:58:D7:43:21:68:A6:9E:2F:82:0D:A9:A1:B3` | Clave de subida (un APK instalado a mano) |
  | `04:51:EF:4B:49:4F:E7:9F:DE:13:ED:25:20:DD:84:5D:86:32:8A:B8` | Depuración de esta PC (`flutter run`) |

  Si Play cambia la clave de firma, copia las huellas nuevas de Play Console → **Protegida con Play → Gestiona la firma de aplicaciones de Play** y agrégalas en Firebase → Configuración del proyecto → app de Android → **Agregar huella digital**.
- La clave de Firebase (Google Cloud → **APIs y servicios → Credenciales → Android key**) se restringe a `com.radiosperumix.app` con esas huellas y a estas API: Identity Toolkit, Token Service, Cloud Firestore, Firebase Installations y Firebase App Check.

## Cuando nadie use la 2.1.1

El código de la 2.1.1 está en la rama [`version-2.1.1`](https://github.com/abelreyna/Auralis/tree/version-2.1.1); sus cambios se hacen ahí. En `main` quedan, solo para quien aún la use, la lista de música (esa versión la descarga de `main`) y el servidor. Además, `CloudLibrary.oldPlaylists` conserva las playlists de las cuentas, sin usarlas.

Borra las claves de YouTube en Google Cloud, apaga el servidor de Cloudflare y quita del proyecto `server/`, `assets/data/musica_peru.json`, `youtube_api.json` y la sección 6 de la política. Antes no: la música de esas versiones dejaría de funcionar.

## Riesgos a tener en cuenta

- **Marcas de las emisoras:** Google puede retirar la app si una emisora reclama por su nombre o su logo. La descripción aclara que Auralis es un directorio independiente; si una emisora lo pide, sigue «Retirar una emisora» del [README](../README.md#retirar-una-emisora).
- **Transmisiones caídas:** las direcciones de las emisoras cambian. Revisa de vez en cuando que las del catálogo curado sigan sonando.
