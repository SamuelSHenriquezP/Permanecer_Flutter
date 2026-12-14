# Permanecer

Una Palabra que nutre. Un corazón que se transforma. Un carácter que da fruto.

App Flutter en español con datos locales, sin cuentas ni backend. Incluye plataformas Android, web y Windows.

## Ejecutar

Requiere Flutter 3.44+ y Dart 3.11+. Verificado con Flutter 3.47.7.

```powershell
flutter pub get
flutter run -d chrome
```

Para Android: SDK 36, Java 17 y teléfono o emulador. Ejecuta `flutter run` o `flutter build apk --release`. El APK queda en `build/app/outputs/flutter-apk/app-release.apk`. La configuración lo firma con una clave de desarrollo para instalarlo y probarlo. Antes de publicar en una tienda, configura tu propia clave de publicación.

Para Windows: Visual Studio con Desarrollo para el escritorio con C++, y `flutter run -d windows`. Este equipo no tiene ese compilador. iOS y macOS todavía no tienen configuración nativa ni avisos implementados.

## Construir tu camino

En **Carácter**, pulsa + o **Crear un nodo**. El selector incluye error por corregir, reflexión, frase para recordar, propósito, gratitud, oración, pasaje bíblico y tipo personalizado. Puedes cambiar el contenido y el tipo después, completar su historia y conectar con Corazón. Usa el filtro para ver un tipo concreto.

Los errores mantienen su enseñanza y las acciones **Fallé** y **Respondí mejor**, con opción de deshacer. Una caída no elimina frutos previos. Cada nodo conserva reflexiones, pasajes, reparaciones, frutos y poda.

En **Corazón** puedes crear y renombrar descubrimientos, clasificarlos por transformar, cultivar o comprender, conectar unos con otros y con Carácter, y conservar su historia. El mapa permite desplazamiento y zoom.

**Palabra** contiene un índice de referencias de 66 libros, 1189 capítulos y 31102 versículos. Selecciona versículos para marcarlos como leídos o impactantes, vincularlos con un proceso o escribir devocionales. Los devocionales se pueden editar conservando la fecha. No incluye texto bíblico. La numeración KJV puede diferir de otras traducciones. Fuente del índice: https://github.com/tuxr/bible-data/blob/main/Sources/BibleFormat/Resources/versification/eng.json

## Recordatorios diarios

Al crear o editar un nodo, activa **Recordarme cada día**, escribe la frase y elige una hora. La hora inicial es **8:00 a. m.**, en la zona horaria del dispositivo. Cada nodo tiene texto y horario propios.

**Carácter → Recordatorios** reúne las frases activas y pausadas. Abre una tarjeta y pulsa **Editar nodo y recordatorio** para cambiar el horario o pausar los avisos. Eliminar el nodo retira su aviso pendiente. Restaurar un respaldo reprograma los recordatorios restaurados.

En **Android**, los avisos locales funcionan con la app cerrada, sujetos a permisos y restricciones del sistema. El permiso se solicita al activar recordatorios, nunca al iniciar. Tocar un aviso abre el nodo. Se reprograman después de reiniciar el teléfono y al volver a la app. La programación es aproximada: el ahorro de batería puede retrasarla. No se solicita permiso de alarmas exactas.

Si el permiso está desactivado, la frase se conserva y se muestra un aviso. Revisa los permisos en ajustes de Android y usa **Configuración → Activar o reintentar avisos**. En **web y Windows**, consulta las frases dentro de la app; no se programan avisos con la app cerrada.

## Fuentes, colores y permisos

Inter y Cormorant Garamond están empaquetadas en `assets/fonts`, con licencias SIL OFL del repositorio oficial https://github.com/google/fonts. Funcionan sin internet; se puede cambiar a fuentes del sistema. Las licencias se consultan desde Configuración.

La paleta conserva marfil, verde, terracota, marrón y dorado. Los textos tienen contraste de al menos 4,5:1 en sus combinaciones previstas. Los bordes de campos y botones tienen al menos 3:1 sobre blanco. Las pruebas verifican estas combinaciones. Los estados usan etiquetas e iconos además de color.

Android usa notificaciones, vibración y recepción del reinicio para reprogramar avisos. La versión de distribución no solicita acceso a internet, cámara, ubicación, contactos ni archivos externos. Los manifiestos debug/profile conservan internet para las herramientas de desarrollo de Flutter.

## Datos

SharedPreferences guarda el contenido en el dispositivo. Configuración permite copiar un respaldo JSON y restaurarlo con confirmación. Los respaldos anteriores sin tipos ni recordatorios siguen siendo compatibles. La importación valida horarios, identificadores, fechas, conexiones y referencias antes de reemplazar datos. Un registro ilegible queda protegido contra sobrescritura. Los guardados y avisos se encolan para respetar el orden.

Los datos y respaldos no están cifrados por la app. Android tiene el respaldo automático desactivado. Conserva periódicamente una copia privada; desinstalar o limpiar datos puede borrar el registro. La aplicación no asigna puntuaciones espirituales ni diagnostica motivaciones.

## Verificar

```powershell
flutter analyze
flutter test
flutter test tool/preview_test.dart
flutter build web --release
flutter build apk --release
```

Las vistas móviles se exportan a `build/previews`. Las pruebas cubren almacenamiento, respaldos, compatibilidad, edición, tipos, horarios, pausas, permisos Android simulados, fuentes locales y contraste. La entrega real de avisos debe comprobarse en un teléfono físico.

`lib/core` contiene dominio, almacenamiento, notificaciones y tema; `lib/screens`, las pantallas; `lib/widgets`, componentes compartidos; `lib/data/bible.dart`, el índice bíblico; `test`, las pruebas; `assets/fonts`, fuentes y licencias.
