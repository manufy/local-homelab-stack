<p align="center">
  <img src="docs/images/logo-horizontal.png" width="720" alt="local-homelab-stack">
</p>

# local-homelab-stack

<p align="center">
  <a href="README.md">English</a> · <strong>Español</strong>
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-blue.svg"
    alt="Licencia: Apache 2.0"></a>
  <img src="https://img.shields.io/badge/platform-macOS%20%7C%20Linux%20%7C%20WSL2-lightgrey.svg"
    alt="Plataformas: macOS, Linux, WSL2">
  <img src="https://img.shields.io/badge/docker-compose-2496ED?logo=docker&logoColor=white"
    alt="Docker Compose">
  <a href="https://github.com/manufy/local-homelab-stack/actions/workflows/ci.yml">
    <img src="https://github.com/manufy/local-homelab-stack/actions/workflows/ci.yml/badge.svg"
      alt="CI"></a>
</p>

Un stack local autocontenido para un Mac (probado en Apple Silicon): DNS privado,
HTTPS con una CA interna, SSO en todos los servicios, monitorización con
notificaciones, copias de seguridad automáticas y un panel de proxy con OIDC.

Cuatro stacks de compose, un certificado wildcard, un solo login y ninguna
cuenta en la nube.

```sh
git clone https://github.com/manufy/local-homelab-stack.git
cd local-homelab-stack
make init DOMAIN=lab.home.arpa   # .env + secretos generados
make doctor                      # docker, puertos, CA, red, DNS
```

Viene de un homelab real y se publica como **plantilla de referencia**. No es un
producto y no hay soporte.

**Estado:** plantilla de referencia, última prueba en macOS (Apple Silicon) con
Docker Compose v2.

La documentación detallada está en inglés, en [`docs/`](docs/).

## Índice

- [Por qué es útil](#por-qué-es-útil)
- [Capturas](#capturas)
- [Arquitectura](#arquitectura)
- [Servicios](#servicios)
- [Puertos](#puertos)
- [Requisitos](#requisitos)
- [Plataformas](#plataformas)
- [Puesta en marcha](#puesta-en-marcha)
- [Operación](#operación)
- [Documentación](#documentación)
- [Contribuir](#contribuir)
- [Seguridad](#seguridad)
- [Licencia](#licencia)
- [Notas](#notas)

## Por qué es útil

- **Local por defecto**: DNS, TLS, SSO, monitorización, logs, notificaciones y
  copias corren en una sola máquina. Sin cuenta en la nube y sin que los datos
  salgan de tu LAN; algunos componentes hacen comprobaciones de actualización
  (NPMplus consulta GitHub cada hora), que puedes desactivar para un lab aislado.
- **Privado por defecto**: una CA interna emite un único certificado wildcard, y
  solo 80/443/53 son alcanzables desde la LAN; el resto de servicios solo se
  alcanzan a través del proxy.
- **Un solo login para todo**: OIDC en las apps que lo soportan y forward-auth en
  las que no, así que entras una vez.
- **Funciona sin internet**: una vez descargadas las imágenes, el stack sigue
  funcionando sin acceso a internet; solo necesitas conexión para actualizar.
- **Operación aburrida**: copias consistentes con rotación, renovación automática
  del certificado y health checks que avisan.
- **Fácil de entender y mover**: cada servicio guarda sus datos en `dockerdata/`,
  los scripts son shell/Python sin dependencias y no hay lock-in.

![Arquitectura](docs/images/architecture.svg)

![Flujo de autenticación](docs/images/auth-flow.svg)

## Capturas

La captura de Dozzle es de este despliegue; el resto son demos de los proyectos
upstream. Fuentes y licencias: [`CREDITS.md`](CREDITS.md).

| Componente | Captura |
|---|---|
| [Dozzle](https://github.com/amir20/dozzle) (logs) — este despliegue | ![Dozzle](docs/images/dozzle-own.png) |
| [NPMplus](https://github.com/ZoeyVid/NPMplus) (proxy) | ![NPMplus](docs/images/upstream/npmplus-dashboard.png) |
| [Authentik](https://github.com/goauthentik/authentik) (SSO) | ![Authentik](docs/images/upstream/authentik-apps.jpg) |
| [Uptime Kuma](https://github.com/louislam/uptime-kuma) (monitorización) | ![Uptime Kuma](docs/images/upstream/kuma-dashboard.jpg) |
| [LiteLLM](https://github.com/BerriAI/litellm) (pasarela de IA) | ![LiteLLM](docs/images/upstream/litellm-dashboard.png) |
| [ntfy](https://github.com/binwiederhier/ntfy) (notificaciones) | ![ntfy](docs/images/upstream/ntfy-web.png) |
| [OpenBao](https://github.com/openbao/openbao) (CA/secretos) | ![OpenBao](docs/images/upstream/openbao-ui.png) |
| [Technitium DNS](https://github.com/TechnitiumSoftware/DnsServer) | ![Technitium DNS](docs/images/upstream/technitium-dashboard.png) |
| [Open WebUI](https://github.com/open-webui/open-webui) (chat) | ![Open WebUI](docs/images/upstream/openwebui.png) |

## Arquitectura

| Stack | Contenido |
|---|---|
| `stacks/dns` | [Technitium](https://github.com/TechnitiumSoftware/DnsServer): zona interna y wildcard a `127.0.0.1` |
| `stacks/ops` | [NPMplus](https://github.com/ZoeyVid/NPMplus), [Authentik](https://github.com/goauthentik/authentik) (server/worker/postgres/redis), [Kuma](https://github.com/louislam/uptime-kuma), [Dozzle](https://github.com/amir20/dozzle), [LiteLLM](https://github.com/BerriAI/litellm) (perfil `ai`) |
| `stacks/pki` | [OpenBao](https://github.com/openbao/openbao) (CA interna + UI) y la página de confianza |
| `stacks/ntfy` | [ntfy](https://github.com/binwiederhier/ntfy), servidor de notificaciones push |
| *externo* | [Open WebUI](https://github.com/open-webui/open-webui) (opcional): corre en el host, no en estos compose |

## Servicios

Ajusta los subdominios a tu zona; la columna de autenticación es lo que configura
el stack.

| URL | Servicio | Autenticación |
|---|---|---|
| `npm.$DOMAIN` | Panel de NPMplus | OIDC |
| `auth.$DOMAIN` | Authentik | local |
| `kuma.$DOMAIN` | Uptime Kuma | forward-auth |
| `dozzle.$DOMAIN` | Dozzle | OIDC |
| `litellm.$DOMAIN` | LiteLLM (perfil `ai`) | forward-auth |
| `openwebui.$DOMAIN` | Open WebUI (externo, opcional) | OIDC |
| `pki.$DOMAIN` | OpenBao | OIDC |
| `ca.$DOMAIN` | Página de confianza de la CA | público |
| `ntfy.$DOMAIN` | ntfy | — |
| `dns.$DOMAIN` | Technitium | local |

Open WebUI **no** forma parte de los compose: corre en el host (la app nativa o
tu propio contenedor) en `127.0.0.1:8088`, y el proxy reenvía
`openwebui.$DOMAIN` hacia él. Los scripts `openwebui-*` apuntan a la app nativa
de macOS; bórralos si no lo usas.

## Puertos

| Puerto | Servicio | Alcance |
|---|---|---|
| 53/tcp+udp | Technitium | LAN |
| 80/443 | NPMplus | LAN |
| 81 | Panel de NPMplus | loopback |
| 5380 | UI de Technitium | loopback |
| 2586 | ntfy | loopback |
| 4000 | LiteLLM | loopback |
| 9000 | Authentik | loopback |
| 8088 | Open WebUI (externo, opcional) | loopback |
| — | Kuma, Dozzle, OpenBao | solo proxy |

## Requisitos

- Docker con Compose v2 (OrbStack o Docker Desktop en macOS, Docker Engine en
  Linux, Docker Desktop + WSL2 en Windows).
- Un dominio interno (aquí `example.test`) servido por tu propio DNS.
- Puertos 80/443/53 libres en el host.
- `openssl`, `curl`, `sqlite3` y `python3` para los scripts.

## Plataformas

| Plataforma | Estado | Notas |
|---|---|---|
| macOS (Apple Silicon) | Probado | OrbStack o Docker Desktop |
| Linux | Parcialmente probado | Ubuntu 26.04: dns, pki y ntfy verificados; ver `docs/platforms.md` |
| Windows | Vía WSL2 | Ejecuta el stack dentro de WSL2; PowerShell nativo no está soportado |

Consulta [`docs/platforms.md`](docs/platforms.md) para DNS, confianza de la CA,
copias y conflictos de puertos por sistema operativo.

## Puesta en marcha

Atajo: `make init` (crea los `.env` y genera los secretos) y, cuando exista la
CA, `make up` (arranca los stacks en orden). `make help` lista todos los
objetivos. El primer arranque sigue necesitando la secuencia manual de abajo,
porque `stacks/pki` tiene que emitir la CA raíz antes de que `stacks/ops` pueda
montarla. `docs/walkthrough.md` lo recorre paso a paso.

1. `make init DOMAIN=lab.home.arpa` crea los cuatro `.env` y genera las
   contraseñas, `NPM_COOKIE_SECRET`, `AUTHENTIK_SECRET_KEY` y
   `LITELLM_MASTER_KEY`. Rellena lo que solo puedes poner tú: emails,
   `LAN_CIDR`, `AUTHENTIK_TRUSTED_PROXY_CIDRS` y, más adelante, los client
   ids/secrets de OIDC de Authentik.
2. Arranca DNS: `cd stacks/dns && docker compose up -d`, y crea la zona con un
   registro A por servicio más un wildcard `*` a `127.0.0.1`.
3. Arranca `stacks/pki`: OpenBao sube sellado. Inicialízalo
   (`bao operator init`), guarda las shares de unseal y deséllalo. Crea la CA
   raíz y el rol de emisión, y exporta la CA pública a
   `stacks/pki/ca-site/CA.pem` (la página de confianza la sirve y los demás
   stacks la montan). Ver `docs/operations.md`.
4. Arranca `stacks/ops` y `stacks/ntfy` (`make up` hace toda la secuencia cuando
   existe la CA; `make up-ai` arranca además LiteLLM, que vive detrás del perfil
   opcional `ai`).
5. Emite el certificado `*.$DOMAIN` en OpenBao, súbelo a NPMplus como
   certificado personalizado y actívalo en cada host (force SSL).
6. Instala la CA raíz en tus dispositivos desde la página `ca.$DOMAIN`.
7. En Authentik, crea los clientes OIDC (`npmplus`, `dozzle-oidc`, `openbao`) y,
   opcionalmente, un proxy provider con forward-auth para Kuma y LiteLLM. Si
   usas Open WebUI, añade también un cliente `webui`.
8. Instala los planificadores de `contrib/` (launchd en macOS, timers de systemd
   en Linux) para copias, renovación y unseal.

## Operación

Las rutas siguen el esquema de Notas.

| Tarea | Comando |
|---|---|
| Crear los `.env` y los secretos | `make init` |
| Comprobar el entorno antes de arrancar | `make doctor` |
| Comprobar los placeholders tras adaptarlo | `make fork-check` |
| Copia de seguridad de todo | `make backup` |
| Verificar la última copia | `make restore-test` |
| Desellar OpenBao tras un reinicio | `make unseal` |
| Renovar el wildcard y subirlo a NPMplus | `make renew` |
| Actualizar un stack | `cd stacks/<name> && docker compose pull && docker compose up -d` |
| Validar los compose | `make config` |
| Lint de scripts y docs | `make lint` |
| Planificar copias y renovación | `contrib/` (launchd o systemd) |

## Documentación

- `docs/architecture.md`: componentes, red y flujo de una petición.
- `docs/decisions.md`: por qué NPMplus, OpenBao, OIDC en todo, ntfy.
- `docs/operations.md`: CA, emisión/renovación, copias, restauración, rotación.
- `docs/walkthrough.md`: puesta en marcha de principio a fin.
- `docs/platforms.md`: notas de macOS, Linux y Windows/WSL2.
- `docs/troubleshooting.md`: fallos habituales y cómo resolverlos.
- `docs/security.md`: exposición, secretos y endurecimiento.
- `docs/configuration.md`: variables de entorno por stack.
- `docs/backup-restore.md`: qué se copia y cómo restaurarlo.
- `docs/upgrade.md`: actualizar imágenes y volver atrás.
- `docs/roadmap.md`: huecos conocidos y qué ayudaría más.
- `docs/maintaining.md`: cómo se publicó, ajustes de GitHub y cómo sacar una versión.
- `docs/fork-checklist.md`: todos los placeholders a cambiar al adaptarlo.
- `docs/faq.md`: preguntas frecuentes.
- `scripts/README.md`: qué hace cada script y sus requisitos.
- `contrib/README.md`: unidades de launchd y systemd para copias y renovación.
- `Makefile`: atajos de compose (`make help`).
- `renovate.json`: cómo se proponen las actualizaciones de imágenes.
- `.github/workflows/ci.yml`: validación de compose y escaneo de secretos.
- `CHANGELOG.md`: historial de versiones.
- `CONTRIBUTING.md`: convenciones y cómo adaptar la plantilla.
- `SECURITY.md`: cómo reportar una vulnerabilidad.
- `CREDITS.md`: origen y licencia de las capturas.

## Contribuir

Esto es una plantilla de referencia, no un producto. Si la adaptas, mira
[`CONTRIBUTING.md`](CONTRIBUTING.md) para las convenciones y las piezas que hay
que cambiar. Problemas de seguridad: [`SECURITY.md`](SECURITY.md).

## Seguridad

El stack es local-first: solo 53/80/443 son alcanzables desde la LAN y las UIs de
administración están en loopback. Ver [`docs/security.md`](docs/security.md) para
el modelo de exposición y [`SECURITY.md`](SECURITY.md) para reportar una
vulnerabilidad.

## Licencia

El código y la documentación de este repositorio están bajo la licencia Apache
2.0 (ver [`LICENSE`](LICENSE)). Las capturas y logos de terceros mantienen sus
propias licencias (ver [`CREDITS.md`](CREDITS.md)).

## Notas

- Este repo **no** contiene secretos ni certificados. `.env`, `dockerdata/`,
  `backups/` y la CA están excluidos por `.gitignore`.
- Los tags de imagen están fijados a las versiones probadas aquí; actualízalos
  con `renovate.json` o a mano (ver `docs/upgrade.md`).
- Open WebUI es opcional y externo a los compose; el resto del stack funciona sin
  él.
- Los scripts asumen `$HOME/dev/stacks` y `$HOME/dev/homelab`; ajústalos si usas
  otra estructura.
- macOS: los agentes de copia corren bajo `launchd`; en Linux usa cron o timers
  de systemd.
