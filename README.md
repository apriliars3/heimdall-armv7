# heimdall-armv7

Imagen Docker de [Heimdall](https://github.com/linuxserver/Heimdall) para **ARMv7 de 32 bits** (Raspberry Pi 2B y similares), compilada automáticamente con cada versión nueva de Heimdall.

> Proyecto no oficial y sin relación con los autores de Heimdall ni con LinuxServer.io. Este repositorio solo contiene los ficheros para compilar la imagen; Heimdall se descarga de su repositorio original en el momento de la compilación.

## ¿Por qué existe?

LinuxServer.io dejó de publicar imágenes de Heimdall para armhf (32 bits) en 2023. Las versiones recientes solo existen para amd64 y arm64, y a partir de la 2.8 Heimdall exige PHP 8.4. Esta imagen permite seguir usando una versión actual en equipos armv7.

## Imagen

```
ghcr.io/apriliars3/heimdall-armv7
```

| Etiqueta | Contenido |
|----------|-----------|
| `latest` | Última versión de Heimdall publicada |
| `2.8.5` (ejemplo) | Versión concreta, para fijar la que quieras usar |

Plataforma: `linux/arm/v7`.

## Uso rápido

```yaml
services:
  heimdall:
    image: ghcr.io/apriliars3/heimdall-armv7:latest
    container_name: heimdall
    volumes:
      - /ruta/a/tus/datos/heimdall:/config
    ports:
      - "8888:80"
    restart: unless-stopped
```

Después abre `http://IP-DEL-EQUIPO:8888`.

También con `docker run`:

```bash
docker run -d --name heimdall --restart unless-stopped \
  -p 8888:80 \
  -v /ruta/a/tus/datos/heimdall:/config \
  ghcr.io/apriliars3/heimdall-armv7:latest
```

La imagen solo sirve HTTP por el puerto 80. Si quieres HTTPS, ponle delante un proxy inverso (Nginx Proxy Manager, Caddy, Traefik...).

## Datos persistentes

Todo lo que hay que conservar vive en el volumen `/config`:

| Ruta dentro de `/config` | Qué es |
|--------------------------|--------|
| `.env` | Configuración de Laravel (incluye la clave de la aplicación) |
| `database/app.sqlite` | Base de datos con tus aplicaciones y ajustes |
| `storage-public/` | Iconos subidos, fondos y recursos públicos |

En el primer arranque el contenedor crea estos ficheros, genera la clave, fuerza `APP_ENV=production` y ejecuta las migraciones de la base de datos. En cada arranque aplica las migraciones pendientes.

## Actualizar

La imagen se actualiza sola: un workflow de GitHub Actions comprueba cada día si hay una versión nueva de Heimdall y, si la hay, compila y publica la imagen.

Para que tu equipo la recoja:

- **Con [Watchtower](https://containrrr.dev/watchtower/)**: se encarga de descargar la imagen nueva y recrear el contenedor.
- **A mano**:
  ```bash
  docker compose pull && docker compose up -d
  ```

**Haz copia de seguridad de `database/app.sqlite` antes de actualizar.** Heimdall migra su base de datos al arrancar con una versión nueva y no hay vuelta atrás automática. Si quieres controlar cuándo actualizas, usa una etiqueta de versión (`2.8.5`) en lugar de `latest`.

## Migrar desde la imagen de LinuxServer

Con el contenedor parado y partiendo de la carpeta de configuración antigua (`<antigua>`):

```bash
mkdir -p /ruta/nueva/database /ruta/nueva/storage-public/icons
cp <antigua>/www/app.sqlite /ruta/nueva/database/app.sqlite
cp -r <antigua>/www/icons/. /ruta/nueva/storage-public/icons/
chown -R 33:33 /ruta/nueva/database /ruta/nueva/storage-public
```

Arranca el contenedor nuevo con `/ruta/nueva` montada en `/config`. Si los iconos de tus aplicaciones no aparecen, comprueba que la columna `icon` de la tabla `items` apunta a `icons/<fichero>`.

## Cómo funciona la compilación

- `Dockerfile`: parte de `debian:bookworm-slim`, instala Apache y PHP 8.4 desde el repositorio de [Sury](https://deb.sury.org/), descarga la versión de Heimdall indicada en `HEIMDALL_VERSION` e instala sus dependencias con Composer (sin las de desarrollo).
- `entrypoint.sh`: prepara `/config`, genera la clave, ejecuta las migraciones, ajusta permisos y arranca Apache.
- `.github/workflows/build.yml`: cada día a las 06:00 UTC consulta la última versión de `linuxserver/Heimdall`; si esa versión no está publicada, compila para `linux/arm/v7` (con QEMU) y sube la imagen a GHCR. También se ejecuta manualmente o al cambiar el `Dockerfile` o el `entrypoint.sh`.

### Compilar a mano

```bash
docker buildx build --platform linux/arm/v7 \
  --build-arg HEIMDALL_VERSION=v2.8.5 \
  -t heimdall-armv7:2.8.5 --load .
```

Si compilas directamente en una Raspberry Pi con poca memoria, añade un archivo de swap temporal, porque el paso de Composer consume bastante.

## Limitaciones conocidas

- Si una versión futura de Heimdall exige otra versión de PHP, la compilación fallará hasta que se actualice el `Dockerfile`.
- PHP 8.4 en armhf depende del repositorio de Sury; si deja de publicarlo para bookworm, habrá que buscar otra base.
- Las aplicaciones que Heimdall descarga de su catálogo se guardan dentro del contenedor (`app/SupportedApps`), no en `/config`; al recrear el contenedor se vuelven a descargar cuando hace falta. Los iconos de tus tarjetas no se pierden porque están en `/config`.
- GitHub desactiva los workflows programados tras 60 días sin actividad en el repositorio; se reactivan desde la pestaña *Actions*.
