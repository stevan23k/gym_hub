---
name: flutter-release
description: Flujo obligatorio para este proyecto Flutter. Cargar SIEMPRE antes de modificar código, hacer un commit o preparar una versión o release.
---

# Flutter release

## 1. Antes de cambiar algo
1. Leer `README.md`, `pubspec.yaml` y `CHANGELOG.md`.
2. Ejecutar `git status`. Si hay cambios ajenos a la tarea, avisar y no incluirlos.
3. No trabajar directamente sobre `master`/`main`. Crear y usar una rama de trabajo (p. ej. `feat/<tema>` o `release/vX.Y.Z+N`) para que los cambios incompletos no lleguen a la rama principal ni disparen avisos de actualización.
4. Explicar en pocas líneas el plan. Pedir confirmación si el cambio es grande, borra datos o agrega dependencias.

## 2. Versión (en cada commit que cambie código)
La versión vive en `pubspec.yaml` con el formato `version: X.Y.Z+N`.

- Corrección o ajuste interno: sube Z (1.0.0 -> 1.0.1).
- Función nueva compatible: sube Y y Z vuelve a 0 (1.0.1 -> 1.1.0).
- Cambio que rompe compatibilidad: sube X, Y y Z vuelven a 0 (1.1.0 -> 2.0.0). Preguntar antes.
- El número de build `N` siempre sube en 1 y nunca se reinicia.
- Si el commit solo cambia documentación, no subir la versión.

## 3. Changelog
Agregar arriba en `CHANGELOG.md` (crearlo si no existe):

    ## [X.Y.Z+N] - AAAA-MM-DD
    ### Agregado
    ### Cambiado
    ### Corregido
    ### Eliminado
    ### Notas de despliegue

Omitir las secciones vacías. Escribir lo que nota el usuario, no nombres de archivos. Esta sección es la fuente de las notas de la release en GitHub.

## 4. Verificación antes del commit
Ejecutar en este orden y detenerse si algo falla:

1. `flutter pub get`
2. `dart format .`
3. `flutter analyze`
4. `flutter test` (si existe la carpeta `test/`)
5. Build de release (según destino):
   - APK (distribución directa / GitHub Releases): `flutter build apk --release`
   - AAB (Play Store): `flutter build appbundle --release`
   - Si el proyecto publica en iOS, web o escritorio, adaptar el build.

Revisar `git diff`: sin claves, tokens, `key.properties`, archivos `.jks` o `.keystore`, `.env` ni `print` de depuración.

## 5. Artefacto APK (cuando se prepara una release Android)
1. Crear la carpeta si no existe: `mkdir -p outputs/apk/releases`.
2. Copiar y nombrar el APK con la versión:
   - origen: `build/app/outputs/flutter-apk/app-release.apk`
   - destino: `outputs/apk/releases/gym_hub-vX.Y.Z+N.apk`
3. Confirmar que el APK existe en `outputs/apk/releases/` antes de continuar.
4. `outputs/` contiene binarios locales; no commitear APKs salvo que el usuario lo pida explícitamente.

## 6. Commit y tag
1. Confirmar que estás en la rama de trabajo (no en `master`/`main`) antes de commitear.
2. Incluir juntos el código, `pubspec.yaml`, `pubspec.lock` (si cambió) y `CHANGELOG.md`. No incluir APKs ni archivos de firma.
3. Mensaje: `tipo: descripción (vX.Y.Z+N)`, con tipo `feat`, `fix`, `refactor`, `chore` o `docs`.
4. Si subió la versión, crear el tag anotado/local: `git tag vX.Y.Z+N`.

## 7. Publicar en `master`/`main` y crear la release en GitHub (solo con autorización explícita)
Solo ejecutar este paso si el usuario lo pidió explícitamente en el mensaje actual. No fusionar a `master`/`main` ni publicar hasta que la versión esté verificada y lista, para evitar avisos de actualización prematuros.

1. Confirmar que `gh` está autenticado (`gh auth status`) y que el remoto es el esperado (`git remote -v`).
2. Subir la rama de trabajo y el tag: `git push origin <rama> --tags`.
3. Solo cuando la versión esté lista para publicar, integrar la rama en `master`/`main` (merge/PR según lo acordado) y subirla: `git push origin master` (o `main`). No hacer este push a la rama principal antes de tiempo.
4. En el mismo paso del push a `master`/`main`, crear la release en GitHub y adjuntar el APK (para que la versión publicada y el aviso de actualización queden alineados):
   ```sh
   gh release create vX.Y.Z+N outputs/apk/releases/gym_hub-vX.Y.Z+N.apk \
     --title "vX.Y.Z+N" \
     --notes "<pegar la sección correspondiente del CHANGELOG.md>"
   ```
5. Si la release ya existe, subir/reemplazar el asset con `gh release upload vX.Y.Z+N outputs/apk/releases/gym_hub-vX.Y.Z+N.apk --clobber` (solo con autorización explícita).
6. Verificar la release: `gh release view vX.Y.Z+N`.

Notas:
- El push a `master`/`main` y la release de GitHub deben hacerse juntos cuando la versión esté lista (el push/release puede disparar avisos de actualización).
- No publicar en tiendas ni desplegar sin autorización explícita.
- Para automatizarlo en CI (al pushear un tag `v*`) haría falta un workflow en `.github/workflows/` y secrets para la firma (`key.properties`/keystore); no crear secretos ni workflows de publicación sin autorización explícita.

## 8. Límites
- No hacer push, publicar en GitHub Releases, publicar en tiendas ni desplegar sin autorización explícita.
- No afirmar que algo pasó las pruebas si no se ejecutaron.
- No commitear claves, tokens, `key.properties`, `.jks`, `.keystore`, `.env` ni APKs.

## 9. Informe final
Indicar versión anterior y nueva, resultado de cada verificación, ruta del APK generado (si aplica), si se creó el tag, si se publicó la release en GitHub y lo que falta para publicar.
