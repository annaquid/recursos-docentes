-- Fijar 75 minutos (4500 segundos) en la creación de sesiones.
-- Actualiza también las sesiones existentes que aún tenían 60 minutos.

BEGIN;

CREATE OR REPLACE FUNCTION public.create_game_session(
    p_title text DEFAULT 'El último refugio'::text
)
RETURNS TABLE(new_session_id uuid, new_session_code text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_id UUID;
    v_code TEXT;
    v_teacher UUID;
BEGIN
    v_teacher := auth.uid();

    IF v_teacher IS NULL OR NOT public.is_teacher() THEN
        RAISE EXCEPTION 'No tienes permisos de profesor';
    END IF;

    -- Código de ocho caracteres hexadecimales.
    LOOP
        v_code := upper(
            encode(extensions.gen_random_bytes(4), 'hex')
        );

        EXIT WHEN NOT EXISTS (
            SELECT 1
            FROM public.game_sessions s
            WHERE s.session_code = v_code
        );
    END LOOP;

    INSERT INTO public.game_sessions (
        teacher_id,
        session_code,
        title,
        status,
        duration_seconds
    )
    VALUES (
        v_teacher,
        v_code,
        COALESCE(NULLIF(trim(p_title), ''), 'El último refugio'),
        'draft',
        4500
    )
    RETURNING id INTO v_id;

    RETURN QUERY SELECT v_id, v_code;
END;
$function$;

-- Cambiar las sesiones actuales que conservan la duración anterior.
UPDATE public.game_sessions
SET duration_seconds = 4500
WHERE duration_seconds = 3600
  AND status IN ('draft', 'waiting', 'active', 'paused');

COMMIT;
