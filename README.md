# CORPAC — Rol de Turnos AIS SPHI

Sistema de gestión de roles de turnos para el personal ARO AIS SPHI de CORPAC Chiclayo (Perú). Aplicación web progresiva (PWA) de una sola página, sin servidor backend — toda la lógica corre en el navegador con persistencia local (localStorage) y sincronización opcional en tiempo real vía Supabase.

**Archivo principal:** Rolturnos_v95.html (1.7 MB, todo incluido: HTML + CSS + JS + imágenes base64)

---

## 📁 Estructura del Proyecto

`
rolturnos-corpac/
├── Rolturnos_v95.html              ← Aplicación completa
├── manifest-corpac.json            ← Manifiesto PWA
├── sw-corpac.js                    ← Service Worker
├── rolturnos_setup_completo.sql    ← Setup completo (tablas + usuarios)
├── rolturnos_setup_limpio.sql      ← Setup solo tablas
├── rolturnos_tablas.sql            ← Solo estructura
├── supabase_auth_migration.sql     ← Migración SHA-256 a Supabase Auth
└── README.md                       ← Este archivo
`

---

## 🚀 Opciones de Despliegue

### Opción A: Archivo Local (sin servidor)
1. Abrir Rolturnos_v95.html directamente en cualquier navegador moderno.
2. Funciona offline sin internet — datos guardados en localStorage.
3. Sin sincronización en tiempo real ni chat entre usuarios.

### Opción B: Servidor Web Simple
1. Subir todo el contenido de la carpeta a cualquier servidor web estático (Apache, Nginx, IIS, GitHub Pages).
2. Acceder vía HTTPS (requerido para Service Worker y notificaciones push).
3. La sincronización Realtime se activa automáticamente al iniciar sesión.

### Opción C: Supabase + Servidor Web (funcionalidad completa)
1. Crear un proyecto en [Supabase](https://supabase.com).
2. Ejecutar olturnos_setup_completo.sql en el SQL Editor del proyecto.
3. Habilitar Realtime en el proyecto Supabase (Dashboard > Database > Replication).
4. Las credenciales de Supabase ya están incluidas en Rolturnos_v95.html (SB_URL y SB_KEY).
5. Subir el archivo a un servidor web con HTTPS.

---

## 🔧 Configuración de Supabase

### Tablas necesarias
| Tabla | Propósito |
|-------|-----------|
| estado_app | Estado completo de la app (JSONB), sincronizado en tiempo real |
| profiles | Perfiles de usuario vinculados a auth.users |
| chat_messages | Mensajes del chat del equipo |
| chat_reactions | Reacciones emoji a mensajes |

### Realtime (SQL Editor)
`sql
ALTER PUBLICATION supabase_realtime ADD TABLE public.estado_app;
ALTER PUBLICATION supabase_realtime ADD TABLE public.chat_messages;
ALTER PUBLICATION supabase_realtime ADD TABLE public.chat_reactions;
`

---

## 👥 Usuarios del Sistema

| Usuario | Rol | Contraseña |
|---------|-----|------------|
| M. KOO | user | 00000 |
| R. CACHO | user | 00000 |
| J. VILCHEZ | user | 00000 |
| F. ASIAN | user | 00000 |
| F. CHUMPITAZ | user | 00000 |
| Mkoo | admin | 00000 |
| JEOA | jeoa | 00000 |

---

## 🌐 Funcionalidades Principales

- **Rol de Turnos**: Tabla mensual con rotación 4x1/4x2, códigos de personal, filtro por grupo
- **Eventos**: Vacaciones, PIP, descansos médicos, faltas, compensaciones, cambios de turno (esCedente), papeletas de salida, coberturas
- **Mi Turno**: Vista personal del mes con tarjeta destacada del día actual
- **Dashboard**: Estadísticas, exportación PDF/Excel del período
- **Chat**: Mensajería en tiempo real con canales, mensajes privados, reacciones emoji
- **Solicitudes**: PDF/Word/Excel exportables para cambio de turno y compensación
- **BUHE**: Reporte de Boletín Único de Horas Extra
- **Admin**: Gestión de personal, grupos, turnos, feriados, copias de seguridad
- **Notificaciones Push**: Nativas para mensajes del chat (requiere HTTPS)
- **Tema Oscuro/Claro**: Tema ATC oscuro premium y modo claro corporativo
- **PWA**: Instalable en móvil y escritorio

---

## 🔒 Seguridad

- CSP (Content Security Policy) estricto en meta headers
- Autenticación local con contraseñas hasheadas SHA-256
- Aplicación completamente client-side — sin backend propio
- Respaldo automático en localStorage con resolución de conflictos por timestamp
- Exportación de copias de seguridad (archivos .json)

---

## 📱 Compatibilidad

- Navegadores: Chrome 80+, Edge 80+, Firefox 75+, Safari 13+
- Móvil: Diseño responsive con bottom nav
- Offline: Service Worker cachea recursos tras primer acceso HTTPS

---

## 🔄 Actualización

1. Reemplazar Rolturnos_v95.html con la nueva versión.
2. Los datos persisten en localStorage (clave corpac_bk).
3. Con Supabase, los datos se sincronizan automáticamente.
4. Migración automática de datos legacy (eventos viejos al nuevo modelo esCedente).

---

## 📝 Notas Técnicas

- **límite localStorage**: ~5-10 MB. PDFs adjuntos se marcan como [PDF_ATTACHED] en el backup local y se regeneran bajo demanda.
- **Dependencias CDN**: Supabase JS, jsPDF, ExcelJS, Google Fonts — se cargan al abrir la página.
- **Sin compilación**: El archivo HTML se edita directamente.
- **Chat offline**: El chat requiere conexión a Supabase.