# P3 · Conflicto de contenido en Git

Ejercicio de la práctica 3, asociado al issue #7 y a la [corrección docente en el PR #8](https://github.com/ArtemPanferov1/ASSIO_Artem_Carlos_Guillermo/pull/8#issuecomment-7673436579). La comparación de las ramas se hizo en el [PR #14](https://github.com/ArtemPanferov1/ASSIO_Artem_Carlos_Guillermo/pull/14).

## Cambios hechos en paralelo

Las dos ramas partieron del [mismo commit](https://github.com/ArtemPanferov1/ASSIO_Artem_Carlos_Guillermo/commit/ae278492ed75b7eb5e666270bff14867b895ee92) y cambiaron la única línea de `Pruebas/Prueba.txt`.

| Versión | Contenido |
| --- | --- |
| Base común | `esto es una prueba` |
| [Guillermo](https://github.com/ArtemPanferov1/ASSIO_Artem_Carlos_Guillermo/commit/9c66ba898943843e298d3902ce5e55dc17236ce8) | `Prueba P3: cambio de Guillermo.` |
| [Carlos](https://github.com/ArtemPanferov1/ASSIO_Artem_Carlos_Guillermo/commit/e8bfe327abb6899c157f229c57386c724e0da39a) | `Prueba P3: cambio de Carlos.` |

## Evidencia anterior a la resolución

La API de GitHub devolvió `mergeable: false` y `mergeable_state: dirty` para el PR #14 a las 2026-12-13 17:28:39 UTC. La comparación local de los dos commits devolvió código 1 con este mensaje:

```text
git merge-tree --write-tree 9c66ba898943843e298d3902ce5e55dc17236ce8 e8bfe327abb6899c157f229c57386c724e0da39a
Auto-merging Pruebas/Prueba.txt
CONFLICT (content): Merge conflict in Pruebas/Prueba.txt
```

## Resolución

El [commit de fusión](https://github.com/ArtemPanferov1/ASSIO_Artem_Carlos_Guillermo/commit/c43aa6b5325be629f6b91e017ae968d2d17641b5) conserva los dos commits como padres y deja la línea `Prueba P3: cambios de Guillermo y Carlos.`. Solo cambió `Pruebas/Prueba.txt`; el archivo `Pruebas/prueba.txt` conserva su contenido anterior.

Tras publicar la resolución, GitHub devolvió `mergeable: true` y `mergeable_state: clean` en el PR #14. La resolución se publicó en `p3-conflicto-guillermo` y `main` conservó el mismo commit.
