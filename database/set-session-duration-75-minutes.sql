-- Cambiar la duración predeterminada de las sesiones de Discretamente a 75 minutos.
-- Ejecutar una vez en Supabase > SQL Editor.
-- También actualiza las sesiones que todavía están en curso o pendientes y tenían 60 minutos.

BEGIN;

ALTER TABLE public.game_sessions
  ALTER COLUMN duration_seconds SET DEFAULT 4500;

UPDATE public.game_sessions
SET duration_seconds = 4500
WHERE duration_seconds = 3600
  AND status IN ('draft', 'waiting', 'active', 'paused');

COMMIT;
