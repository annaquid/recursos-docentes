# Discretamente · El Atlas de lo Discreto

Aplicación web para una experiencia presencial e individual de Matemática Discreta (60 minutos).

## Identidad y narrativa

**Discretamente** es una misión de restauración del Atlas de lo Discreto, un archivo que conserva las estructuras matemáticas que conectan los sistemas de una ciudad. Un fallo ha bloqueado sus diez sellos. Cada participante debe superar diez salas para recuperar los fragmentos y reconstruir el Atlas.

El profesorado coordina la misión desde el Centro de control; los participantes acceden mediante código de sesión y alias.

## Recorrido

1. Relaciones y pares ordenados.
2. Propiedades de relaciones.
3. Relaciones de equivalencia.
4. Divisibilidad y orden.
5. Diagramas de Hasse.
6. Algoritmo de Euclides.
7. Aritmética modular.
8. Congruencias.
9. Inversos y operaciones modulares.
10. Relaciones en Z₄.

## Arquitectura

- **Frontend:** HTML, CSS y JavaScript.
- **Hosting:** Cloudflare Pages.
- **Backend y persistencia:** Supabase.
- **Repositorio:** GitHub.

## Estructura

- `index.html`: portada pública de Discretamente.
- `join.html`: acceso de participantes.
- `student-game.html`: experiencia de juego.
- `teacher.html`: Centro de control docente.
- `database/`: esquema SQL, funciones y políticas de seguridad.
- `docs/`: decisiones de diseño y documentación.

## Publicación y pruebas

Cloudflare Pages está conectado al repositorio. Los cambios en `main` deben desplegarse automáticamente. Antes de usar la actividad en una evaluación, probar acceso, permisos, validación de las diez salas y registro de resultados.

El dominio técnico actual sigue siendo `el-ultimo-refugio.pages.dev`; el nombre visible del producto es **Discretamente**. Para cambiar también el subdominio `.pages.dev`, hay que renombrar el proyecto en Cloudflare Pages o crear/configurar otro proyecto y ajustar el dominio.

## Respaldo

El repositorio anterior `annaquid/operacion-modular` se conserva como referencia y respaldo.
