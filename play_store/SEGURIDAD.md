# Seguridad de Auralis: pasos en las consolas

El código ya está preparado. Estos pasos se hacen una vez, en este orden, con tu cuenta.

## 1. Reglas de la base de datos

Firebase → Firestore → **Reglas**: pega [`firestore.rules`](../firestore.rules) y pulsa **Publicar**. Son compatibles con la versión 2.0.1, así que se pueden publicar ya.

## 2. Registro con correo

Firebase → Authentication:

- **Método de acceso → Agregar proveedor → Correo electrónico/contraseña → Habilitar.** Deja apagado «Vínculo del correo electrónico».
- **Configuración → Acciones del usuario:** deja activada la **protección contra enumeración de correos**.
- **Configuración → Política de contraseñas:** exige 10 caracteres como mínimo y un número, igual que la app.
- **Plantillas:** revisa el nombre del remitente (Auralis) en los mensajes de verificación y de cambio de contraseña.

Mientras no se active, la app avisa que el registro con correo todavía no está disponible.

## 3. App Check: que solo entre la app original

1. Firebase → **App Check → Apps →** la app de Android → **Play Integrity**. Agrega las tres huellas SHA-256 de firma que muestra Play Console (Protegida con Play → Firma de aplicaciones). No agregues la de la clave de subida:
   - Actual: `50:D0:57:4A:B5:41:9E:13:57:CD:E7:39:A6:CA:01:4B:E1:C1:40:5E:A0:7C:22:15:67:31:31:08:32:7A:20:6B`
   - Poscuántica: `99:76:C7:67:C9:8A:46:5C:FC:BE:DF:DA:D7:78:45:9F:65:B0:4F:48:BC:D8:A0:4D:B0:2A:47:DF:4A:36:0F:F6`
   - Anterior: `A1:62:3D:AC:BF:35:1F:41:8F:2D:F4:14:7B:17:05:F2:62:7C:6B:41:12:2D:EB:D8:E9:7F:17:47:09:34:A2:83`

   En Play Console → **Protegida con Play → API Play Integrity → Empezar**, vincula el proyecto de Google Cloud `auralis-7a283`.
2. En `firebase_config.json` pon `"FIREBASE_APP_CHECK": "true"` y compila.
3. Publica la versión. En **App Check → APIs** mira las métricas y, cuando casi todas las peticiones salgan verificadas, pulsa **Aplicar** en Firestore y en Authentication.

No lo apliques antes: dejaría fuera a quienes aún tienen la 2.0.x. Un APK instalado a mano tampoco pasa esta comprobación; para probarlo usa la prueba interna de Play.

## 4. Servidor de YouTube

Sigue [`server/README.md`](../server/README.md). Hasta entonces la clave de YouTube va dentro de la app y se puede extraer. Necesita el paso 3 funcionando.

## 5. Claves y avisos

- Google Cloud → Credenciales: restringe la clave de Firebase a la app de Android y a sus API (la lista está en la [guía](GUIA_PUBLICACION.md)); si activas App Check, incluye **Firebase App Check API**.
- Activa la verificación en dos pasos en tus cuentas de Google, GitHub y Cloudflare. Quien entre a ellas controla la app.

## Comprobaciones

| Qué | Cómo |
| --- | --- |
| App: validaciones, direcciones peligrosas, límites, caché | `flutter test` |
| Base de datos: intentos de leer o ensuciar datos ajenos | `npm install` y `npm test` en `tool/reglas` |
| Servidor: avalanchas, falsificaciones, cupo | `npm test` en `server` |
